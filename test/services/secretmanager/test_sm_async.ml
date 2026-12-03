(* Scenarios with Gcloud_secretmanager_async. *)

open Async_kernel
module Sm = Gcloud_secretmanager_async

module S = Sm_scenarios.Scenarios.Make (struct
  include Sm

  let client ~base_url =
    Gcloud_async.Client.make ~base_url ~timeout:10. Gcloud_runtime.Anonymous

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let catch = Gcloud_async.Io.catch

  let names p name =
    Deferred.map (Pipe.to_list p)
      ~f:(List.map (function Ok x -> name x | Error e -> raise e))

  let secret_names c =
    names (Sm.secrets ~project:"p" c)
      (fun (s : Gcloud_secretmanager_v1.Secret.t) -> s.name)

  let version_names c s =
    names (Sm.versions c s)
      (fun (v : Gcloud_secretmanager_v1.Secret_version.t) -> v.name)
end)

let () =
  let server = Fake_api.start () in
  Async_unix.Thread_safe.block_on_async_exn (fun () -> S.main server);
  Fake_api.stop server
