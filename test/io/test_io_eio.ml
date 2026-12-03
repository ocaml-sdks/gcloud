(* Scenarios with Gcloud_eio, and cancelling a wait. *)

let retry =
  { Openapi_runtime.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

let () =
  let server = Fake_api.start () in
  Eio_main.run (fun env ->
      let conn =
        Gcloud_eio.conn ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
          ()
      in
      let client ~base_url =
        Gcloud_eio.Client.make ~base_url ~timeout:10. ~retry
          Gcloud_runtime.Anonymous conn
      in
      let module S = Scenarios.Make (struct
        type 'a io = 'a
        type nonrec client = Gcloud_eio.Client.t

        let client = client

        let client_with ?allow_http ?log ?(retries = false) ~base_url auth =
          Gcloud_eio.Client.make ?allow_http ?log ~base_url ~timeout:10.
            ~retry:(if retries then retry else Openapi_runtime.Retry.none)
            auth conn

        let return x = x
        let bind x f = f x
        let catch = Gcloud_eio.Io.catch
        let run ?idempotent c op = Gcloud_eio.run ?idempotent c op

        let run_with ?headers ?on_response c op =
          Gcloud_eio.run ?headers ?on_response c op

        let project_of ?project ?quota_project () =
          Gcloud_eio.Client.project
            (Gcloud_eio.Client.make ?project ?quota_project
               Gcloud_runtime.Anonymous conn)

        let cached_client ~base_url auth =
          Gcloud_eio.Client.make ~base_url ~timeout:10.
            ~retry:Openapi_runtime.Retry.none
            ~cache:(Openapi_runtime.Cache.lru ())
            auth conn

        let fold_pages = Gcloud_eio.fold_pages
        let all = Gcloud_eio.all

        let first_items client n op =
          List.of_seq (Seq.take n (Gcloud_eio.items client op))

        let wait = Gcloud_eio.Operation.wait
        let cancel = Gcloud_eio.Operation.cancel
      end) in
      S.main server;
      (* Cancelling the fiber of a wait stops the polling. *)
      print_endline "== Eio: a wait cancelled";
      let name = "projects/p/locations/l/operations/op9" in
      Fake_api.set_handler server (fun _ ->
          Fake_api.json (Printf.sprintf {|{"name":"%s","done":false}|} name));
      let c = client ~base_url:(Fake_api.base_url server) in
      let op =
        Gcloud_eio.run c
          (Gcloud_run_v2.Projects.Locations.Services.delete
             ~name:"projects/p/locations/l/services/s" ())
      in
      let clock = Eio.Stdenv.clock env in
      let r =
        Eio.Fiber.first
          (fun () ->
            ignore
              (Gcloud_eio.Operation.wait
                 ~backoff:{ initial = 0.02; multiplier = 1.; max_delay = 0.02 }
                 c op);
            `Done)
          (fun () ->
            Eio.Time.sleep clock 0.2;
            `Cancelled)
      in
      let n = List.length (Fake_api.requests server) in
      Eio.Time.sleep clock 0.2;
      Printf.printf "cancelled: %b, polled before: %b, after: %d\n"
        (r = `Cancelled) (n > 2)
        (List.length (Fake_api.requests server) - n));
  Fake_api.stop server
