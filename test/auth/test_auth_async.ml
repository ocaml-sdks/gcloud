(* Auth_scenarios with Gcloud_async. *)

open Async_kernel

module S = Auth_scenarios.Make (struct
  module Io = Gcloud_async.Io
  module Auth = Gcloud_async.Auth

  let http ~now = Gcloud_async.http ~timeout:10. ~now ()

  let call c ~base =
    let client =
      Gcloud_async.Client.of_credentials ~retry:Openapi_runtime.Retry.none c
    in
    Deferred.map
      (Monitor.try_with ~extract_exn:true (fun () ->
           Gcloud_async.run client
             (Gcloud_runtime.make ~meth:`GET ~base_url:base ~path:"/api"
                ~response:Gcloud_runtime.Text ())))
      ~f:(function
        | Ok v -> Ok v
        | Error (Gcloud_runtime.Error e) -> Error e
        | Error e -> raise e)

  let post c ~base body =
    let client =
      Gcloud_async.Client.of_credentials ~retry:Openapi_runtime.Retry.none c
    in
    Deferred.map
      (Monitor.try_with ~extract_exn:true (fun () ->
           Gcloud_async.run client
             (Gcloud_runtime.make ~meth:`POST ~base_url:base ~path:"/api"
                ~body:
                  (Raw_body { content_type = "application/json"; data = body })
                ~response:Gcloud_runtime.Text ())))
      ~f:(function
        | Ok v -> Ok v
        | Error (Gcloud_runtime.Error e) -> Error e
        | Error e -> raise e)

  let all l = Deferred.all (List.map (fun f -> f ()) l)
end)

let () =
  let server = Fake_server.start () in
  Async_unix.Thread_safe.block_on_async_exn (fun () -> S.main server);
  Fake_server.stop server
