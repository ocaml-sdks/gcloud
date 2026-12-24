(* Scenarios with Gcloud_secretmanager_eio. *)

module Sm = Gcloud_secretmanager_eio

let () =
  let server = Fake_api.start () in
  Eio_main.run (fun env ->
      Eio.Switch.run @@ fun sw ->
      let conn =
        Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
          ~clock:(Eio.Stdenv.clock env) ()
      in
      let module S = Sm_scenarios.Scenarios.Make (struct
        include Sm

        let client ~base_url =
          Gcloud_eio.Client.make ~base_url ~timeout:10. Gcloud_runtime.Anonymous
            conn

        let return x = x
        let bind x f = f x
        let catch = Gcloud_eio.Io.catch

        let secret_names c =
          List.of_seq
            (Seq.map
               (fun (s : Gcloud_secretmanager_v1.Secret.t) -> s.name)
               (Sm.secrets ~project:"p" c))

        let version_names c s =
          List.of_seq
            (Seq.map
               (fun (v : Gcloud_secretmanager_v1.Secret_version.t) -> v.name)
               (Sm.versions c s))
      end) in
      S.main server);
  Fake_api.stop server
