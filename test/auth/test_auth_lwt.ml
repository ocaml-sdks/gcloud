(* Auth_scenarios with Gcloud_lwt (curl backend). *)

module S = Auth_scenarios.Make (struct
  module Io = Gcloud_lwt.Io
  module Auth = Gcloud_lwt.Auth

  let http ~now = Gcloud_lwt.http ~timeout:10. ~now ()

  let call c ~base =
    let client =
      Gcloud_lwt.Client.of_credentials ~retry:Openapi_runtime.Retry.none c
    in
    Lwt.catch
      (fun () ->
        Lwt.map Result.ok
          (Gcloud_lwt.run client
             (Gcloud_runtime.make ~meth:`GET ~base_url:base ~path:"/api"
                ~response:Gcloud_runtime.Text ())))
      (function
        | Gcloud_runtime.Error e -> Lwt.return (Error e) | e -> Lwt.fail e)

  let post c ~base body =
    let client =
      Gcloud_lwt.Client.of_credentials ~retry:Openapi_runtime.Retry.none c
    in
    Lwt.catch
      (fun () ->
        Lwt.map Result.ok
          (Gcloud_lwt.run client
             (Gcloud_runtime.make ~meth:`POST ~base_url:base ~path:"/api"
                ~body:
                  (Raw_body { content_type = "application/json"; data = body })
                ~response:Gcloud_runtime.Text ())))
      (function
        | Gcloud_runtime.Error e -> Lwt.return (Error e) | e -> Lwt.fail e)

  let all l = Lwt.all (List.map (fun f -> f ()) l)
end)

(* A caller giving up (cancelling its wait) does not cancel the refresh
   other callers share. *)
let cancellation () =
  print_endline "== Lwt: a cancelled waiter";
  let p, w = Lwt.task () in
  let calls = ref 0 in
  let c =
    Gcloud_lwt.Auth.credentials
      ~now:(fun () -> 0.)
      ~describe:"test"
      (fun () ->
        incr calls;
        p)
  in
  let a = Gcloud_lwt.Auth.token c and b = Gcloud_lwt.Auth.token c in
  Lwt.cancel a;
  Lwt.wakeup w (Ok { Gcloud_auth.token = "shared"; expiry = None });
  Lwt.bind b (fun r ->
      Printf.printf "first: %s; second: %s; refreshes: %d\n"
        (match Lwt.state a with Fail Lwt.Canceled -> "cancelled" | _ -> "?")
        (match r with Ok t -> t.token | Error _ -> "error")
        !calls;
      Lwt.return ())

let () =
  let server = Fake_server.start () in
  Lwt_main.run (Lwt.bind (S.main server) cancellation);
  Fake_server.stop server
