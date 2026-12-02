(* Scenarios with Gcloud_secretmanager_lwt (curl backend). *)

module Sm = Gcloud_secretmanager_lwt

module S = Sm_scenarios.Scenarios.Make (struct
  include Sm

  let client ~base_url =
    Gcloud_lwt.Client.make ~base_url ~timeout:10. Gcloud_runtime.Anonymous

  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch

  let names (seq : _ Lwt_seq.t) name =
    Lwt.map (List.map name) (Lwt_seq.to_list seq)

  let secret_names c =
    names (Sm.secrets ~project:"p" c)
      (fun (s : Gcloud_secretmanager_v1.Secret.t) -> s.name)

  let version_names c s =
    names (Sm.versions c s)
      (fun (v : Gcloud_secretmanager_v1.Secret_version.t) -> v.name)
end)

let () =
  let server = Fake_api.start () in
  Lwt_main.run (S.main server);
  Fake_api.stop server
