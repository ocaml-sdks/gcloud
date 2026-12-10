(* Scenarios with Gcloud_eio, cancelling a wait, and a with_stream's read
   outside its function. *)

(* The calling conventions of the SDKs built on openapi-gen, with
   Gcloud_eio's client and pages: checked by the compiler. *)
module _ : Openapi_eio.CALLS with type client := Gcloud_eio.Client.t =
  Gcloud_eio

module _ :
  Openapi_eio.PAGES
    with type client := Gcloud_eio.Client.t
     and type ('r, 'i) page := ('r, 'i) Gcloud_runtime.Page.t =
  Gcloud_eio

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

let () =
  let server = Fake_api.start () in
  Eio_main.run (fun env ->
      let conn =
        Gcloud_eio.make ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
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

        let client_with ?allow_http ?log ?(retries = false) ?headers
            ?quota_project ~base_url auth =
          Gcloud_eio.Client.make ?allow_http ?log ?headers ?quota_project
            ~base_url ~timeout:10.
            ~retry:(if retries then retry else Openapi_runner.Retry.none)
            auth conn

        let provided ?headers ~base_url token =
          Gcloud_eio.Client.of_credentials ?headers ~base_url ~timeout:10.
            ~retry:Openapi_runner.Retry.none
            (Gcloud_eio.Auth.credentials ~now:Unix.gettimeofday ~describe:"test"
               (fun () -> Ok { Gcloud_auth.token = token (); expiry = None }))
            conn

        let default_with ~headers () = Gcloud_eio.Client.default ~headers conn

        let with_response_body ?deadline c op f =
          Gcloud_eio.with_response_body ?deadline c op f

        let return x = x
        let bind x f = f x
        let catch = Gcloud_eio.Io.catch
        let run ?idempotent c op = Gcloud_eio.run ?idempotent c op
        let run_with = Gcloud_eio.run

        let project_of ?project ?quota_project () =
          Gcloud_eio.Client.project
            (Gcloud_eio.Client.make ?project ?quota_project
               Gcloud_runtime.Anonymous conn)

        let bound_run ?headers c op = (Gcloud_eio.bound c).run ?headers op
        let bound_all ?headers c op = (Gcloud_eio.bound c).all ?headers op

        let cached_client ~base_url auth =
          Gcloud_eio.Client.make ~base_url ~timeout:10.
            ~retry:Openapi_runner.Retry.none
            ~cache:(Openapi_runner.Cache.lru ())
            auth conn

        let fold_pages = Gcloud_eio.fold_pages
        let all = Gcloud_eio.all

        let first_items ?timeout ?retry ?idempotent ?follow_redirects ?headers
            ?on_response ?on_retry ?verdict ?credentials client n op =
          List.of_seq
            (Seq.take n
               (Gcloud_eio.items ?timeout ?retry ?idempotent ?follow_redirects
                  ?headers ?on_response ?on_retry ?verdict ?credentials client
                  op))

        let wait = Gcloud_eio.Operation.wait
        let cancel = Gcloud_eio.Operation.cancel

        let poll ?credentials ?deadline ?min_timeout ?backoff ?first c ready op
            =
          Gcloud_eio.poll ?credentials ?deadline ?min_timeout ?backoff ?first c
            ready op

        let bound_poll c ready op = (Gcloud_eio.bound c).poll ready op

        let stream_with ?timeout ?credentials ?deadline ?count_pauses ?on_item
            ?whole c make op =
          Gcloud_eio.stream_with ?timeout ?credentials ?deadline ?count_pauses
            ?on_item ?whole c make op

        let bound_stream_with ?on_item c make op =
          (Gcloud_eio.bound c).stream_with ?on_item make op

        (* The stream's fiber cancelled (Fiber.first) once its first item
           has come; on_item sleeping 10 s. *)
        let stop_stream ~waiting c make op =
          let first, got_first = Eio.Promise.create () in
          match
            Eio.Fiber.first
              (fun () ->
                ignore
                  (Gcloud_eio.stream_with c make op ~on_item:(fun _ ->
                       if not (Eio.Promise.is_resolved first) then
                         Eio.Promise.resolve got_first ();
                       if waiting then Eio.Time.sleep (Eio.Stdenv.clock env) 10.));
                `Ended)
              (fun () ->
                Eio.Promise.await first;
                `Stopped)
          with
          | `Stopped -> "stopped"
          | `Ended -> "not stopped"
          | exception e -> Printexc.to_string e

        let sleep d = Eio.Time.sleep (Eio.Stdenv.clock env) d
        let cancels_on_item = true

        type ('i, 'r) reader = ('i, 'r) Gcloud_eio.reader

        let next (r : _ reader) = r.next ()
        let result (r : _ reader) = r.result ()

        let with_stream ?timeout ?on_retry ?verdict ?deadline ?count_pauses
            ?whole c make op f =
          Gcloud_eio.with_stream ?timeout ?on_retry ?verdict ?deadline
            ?count_pauses ?whole c make op f

        let bound_with_stream c make op f =
          (Gcloud_eio.bound c).with_stream make op f

        (* The second read in a fiber that Fiber.first cancels once the
           other has waited 0.1 s, as f returns: the read ends with
           Cancelled, without an item. *)
        let leave_waiting c make op =
          let clock = Eio.Stdenv.clock env in
          let got = ref "no read" in
          Eio.Fiber.first
            (fun () ->
              Gcloud_eio.with_stream c make op (fun r ->
                  ignore (r.next ());
                  Eio.Fiber.first
                    (fun () ->
                      match r.next () with
                      | None -> got := "gave no item"
                      | Some _ -> got := "gave an item"
                      | exception (Eio.Cancel.Cancelled _ as e) ->
                          got := "gave no item";
                          raise e
                      | exception e -> got := Printexc.to_string e)
                    (fun () -> Eio.Time.sleep clock 0.1));
              !got)
            (fun () ->
              Eio.Time.sleep clock 10.;
              "still waiting after 10 s")
      end) in
      S.main server;
      (* Cancelling the fiber of a wait stops the polling: while a poll is
         in flight (its answer held by the server until the client closes
         the connection), then between two polls (the next one at least 6 s
         away). The cancellation comes once the server has received the
         third poll: every request sent before it is then in the server's
         log, which is read again 0.2 s later. Bounded: each wait for the
         server 5 s at most. *)
      print_endline "== Eio: a wait cancelled";
      let name = "projects/p/locations/l/operations/op9" in
      let poll (r : Fake_api.request) =
        r.meth = "GET" && String.ends_with ~suffix:name r.target
      in
      let polls () =
        List.length (List.filter poll (Fake_api.requests server))
      in
      Fake_api.set_handler server (fun _ ->
          Fake_api.json (Printf.sprintf {|{"name":"%s","done":false}|} name));
      let c = client ~base_url:(Fake_api.base_url server) in
      let clock = Eio.Stdenv.clock env in
      let rec until n f =
        if f () || n = 0 then f ()
        else (
          Eio.Time.sleep clock 0.01;
          until (n - 1) f)
      in
      let case what ~held backoff =
        Fake_api.clear server;
        let gate = Fake_api.gate () in
        (* Called after the request is logged: the third poll is held. *)
        if held then
          Fake_api.set_streaming server (fun r ->
              if poll r && polls () = 3 then
                Some
                  ( 200,
                    [ ("Content-Type", "application/json") ],
                    [ Fake_api.Until_closed gate ] )
              else None);
        let op =
          Gcloud_eio.run c
            (Gcloud_run_v2.Projects.Locations.Services.delete
               ~name:"projects/p/locations/l/services/s" ())
        in
        let r =
          Eio.Fiber.first
            (fun () ->
              ignore (Gcloud_eio.Operation.wait ~backoff c op);
              `Done)
            (fun () ->
              ignore (until 500 (fun () -> polls () >= 3));
              `Cancelled)
        in
        let n = polls () in
        let closed = (not held) || until 500 (fun () -> Fake_api.opened gate) in
        Eio.Time.sleep clock 0.2;
        Fake_api.set_streaming server (fun _ -> None);
        Printf.printf "%s: cancelled: %b, polls before: %d%s, after: %d\n" what
          (r = `Cancelled) n
          (if held then Printf.sprintf ", its connection closed: %b" closed
           else "")
          (polls () - n)
      in
      case "during a poll" ~held:true
        { initial = 0.02; multiplier = 1.; max_delay = 0.02 };
      case "between polls" ~held:false
        { initial = 0.001; multiplier = 20.; max_delay = 10. };
      (* A next of with_stream waiting in a fiber outside f (forked in a
         switch around the call), which f does not cancel: once f has
         returned, that next gives None, and the server sees the connection
         closed, before it sends the next event (at most 5 s later).
         Bounded: 10 s. *)
      print_endline "== Eio: a next outside with_stream's function";
      Fake_api.clear server;
      let n_codec =
        Jsont.Object.map Fun.id
        |> Jsont.Object.mem "n" Jsont.int ~enc:Fun.id
        |> Jsont.Object.finish
      in
      let op =
        Gcloud_runtime.make ~meth:`GET ~path:"/v1/stream"
          ~response:(Gcloud_runtime.Json n_codec) ()
      in
      let decoder () =
        Openapi_runner.Stream.fold ( + ) 0
          (Openapi_runner.Stream.sse_json ~stop:"[DONE]" n_codec)
      in
      let closed = Fake_api.gate () in
      Fake_api.set_streaming server (fun _ ->
          Some
            ( 200,
              [ ("Content-Type", "text/event-stream") ],
              [
                Fake_api.Data "data: {\"n\":1}\n\n";
                Fake_api.Until_closed closed;
                Fake_api.Data "data: {\"n\":2}\n\n";
              ] ));
      let started = Eio.Time.now clock in
      let late =
        Eio.Fiber.first
          (fun () ->
            Eio.Switch.run (fun sw ->
                let late, set = Eio.Promise.create () in
                Gcloud_eio.with_stream c decoder op (fun r ->
                    ignore (r.next ());
                    Eio.Fiber.fork ~sw (fun () ->
                        Eio.Promise.resolve set
                          (match r.next () with
                          | Some _ -> "gave an item"
                          | None -> "gave None"
                          | exception e -> Printexc.to_string e));
                    Eio.Time.sleep clock 0.1);
                Eio.Promise.await late))
          (fun () ->
            Eio.Time.sleep clock 10.;
            "still waited after 10 s")
      in
      let took = Eio.Time.now clock -. started in
      let closed = until 500 (fun () -> Fake_api.opened closed) in
      Fake_api.set_streaming server (fun _ -> None);
      Printf.printf "that next %s%s, the connection closed: %b\n" late
        (if took < 3. then "" else " once the server went on")
        closed);
  Fake_api.stop server
