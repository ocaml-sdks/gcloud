(* Scenarios with Gcloud_lwt (curl backend), and cancelling a wait. *)

(* The calling conventions of the SDKs built on openapi-gen, with
   Gcloud_lwt's client and pages: checked by the compiler. *)
module _ : Openapi_lwt.CALLS with type client := Gcloud_lwt.Client.t =
  Gcloud_lwt

module _ :
  Openapi_lwt.PAGES
    with type client := Gcloud_lwt.Client.t
     and type ('r, 'i) page := ('r, 'i) Gcloud_runtime.Page.t =
  Gcloud_lwt

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

module S = Scenarios.Make (struct
  type 'a io = 'a Lwt.t
  type client = Gcloud_lwt.Client.t

  let client ~base_url =
    Gcloud_lwt.Client.make ~base_url ~timeout:10. ~retry
      Gcloud_runtime.Anonymous

  let client_with ?allow_http ?log ?(retries = false) ?headers ?quota_project
      ~base_url auth =
    Gcloud_lwt.Client.make ?allow_http ?log ?headers ?quota_project ~base_url
      ~timeout:10.
      ~retry:(if retries then retry else Openapi_runner.Retry.none)
      auth

  let provided ?headers ~base_url token =
    Gcloud_lwt.Client.of_credentials ?headers ~base_url ~timeout:10.
      ~retry:Openapi_runner.Retry.none
      (Gcloud_lwt.Auth.credentials ~now:Unix.gettimeofday ~describe:"test"
         (fun () ->
           Lwt.return (Ok { Gcloud_auth.token = token (); expiry = None })))

  let default_with ~headers () = Gcloud_lwt.Client.default ~headers ()
  let with_response_body c op f = Gcloud_lwt.with_response_body c op f
  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch
  let run ?idempotent c op = Gcloud_lwt.run ?idempotent c op
  let run_with = Gcloud_lwt.run

  let project_of ?project ?quota_project () =
    Gcloud_lwt.Client.project
      (Gcloud_lwt.Client.make ?project ?quota_project Gcloud_runtime.Anonymous)

  let bound_run ?headers c op = (Gcloud_lwt.bound c).run ?headers op
  let bound_all ?headers c op = (Gcloud_lwt.bound c).all ?headers op

  let cached_client ~base_url auth =
    Gcloud_lwt.Client.make ~base_url ~timeout:10.
      ~retry:Openapi_runner.Retry.none
      ~cache:(Openapi_runner.Cache.lru ())
      auth

  let fold_pages = Gcloud_lwt.fold_pages
  let all = Gcloud_lwt.all

  let first_items ?timeout ?retry ?idempotent ?follow_redirects ?headers
      ?on_response ?on_retry ?credentials client n op =
    let rec take n s acc =
      if n = 0 then Lwt.return (List.rev acc)
      else
        Lwt.bind (s ()) (function
          | Lwt_seq.Nil -> Lwt.return (List.rev acc)
          | Lwt_seq.Cons (x, s) -> take (n - 1) s (x :: acc))
    in
    take n
      (Gcloud_lwt.items ?timeout ?retry ?idempotent ?follow_redirects ?headers
         ?on_response ?on_retry ?credentials client op)
      []

  let wait = Gcloud_lwt.Operation.wait
  let cancel = Gcloud_lwt.Operation.cancel
end)

(* Cancelling the promise of a wait stops the polling. *)
let cancelled_wait server =
  print_endline "== Lwt: a wait cancelled";
  let name = "projects/p/locations/l/operations/op9" in
  Fake_api.set_handler server (fun _ ->
      Fake_api.json (Printf.sprintf {|{"name":"%s","done":false}|} name));
  let client =
    Gcloud_lwt.Client.make ~base_url:(Fake_api.base_url server) ~retry
      Gcloud_runtime.Anonymous
  in
  Lwt.bind
    (Gcloud_lwt.run client
       (Gcloud_run_v2.Projects.Locations.Services.delete
          ~name:"projects/p/locations/l/services/s" ()))
    (fun op ->
      let w =
        Gcloud_lwt.Operation.wait
          ~backoff:{ initial = 0.02; multiplier = 1.; max_delay = 0.02 }
          client op
      in
      Lwt.bind (Lwt_unix.sleep 0.2) (fun () ->
          Lwt.cancel w;
          let n = List.length (Fake_api.requests server) in
          Lwt.bind (Lwt_unix.sleep 0.2) (fun () ->
              Printf.printf "cancelled: %b, polled before: %b, after: %d\n"
                (Lwt.state w = Lwt.Fail Lwt.Canceled)
                (n > 2)
                (List.length (Fake_api.requests server) - n);
              Lwt.return ())))

let () =
  let server = Fake_api.start () in
  Lwt_main.run (Lwt.bind (S.main server) (fun () -> cancelled_wait server));
  Fake_api.stop server
