(* Logs at Debug with Gcloud_async: no message carries a token or a body. *)

open Async_kernel

let () =
  let server = Fake_api.start () in
  Fake_api.set_handler server Logs_check.handler;
  let c =
    Gcloud_async.Client.make ~base_url:(Fake_api.base_url server)
      (Gcloud_runtime.Bearer Logs_check.token)
  in
  Logs_check.record ();
  Async_unix.Thread_safe.block_on_async_exn (fun () ->
      Deferred.bind (Gcloud_async.run c Logs_check.get) ~f:(fun _ ->
          Deferred.ignore_m (Gcloud_async.run c Logs_check.post)));
  Logs_check.report "async";
  Fake_api.stop server
