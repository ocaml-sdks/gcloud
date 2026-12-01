(* Auth_scenarios with Gcloud_eio. *)

let conn = ref None

module S = Auth_scenarios.Make (struct
  module Io = Gcloud_eio.Io
  module Auth = Gcloud_eio.Auth

  let http ~now = Gcloud_eio.http ~timeout:10. ~now (Option.get !conn)

  let call c ~base =
    let client =
      Gcloud_eio.Client.of_credentials ~retry:Cloudflare_runtime.Retry.none c
        (Option.get !conn)
    in
    try
      Ok
        (Gcloud_eio.run client
           (Gcloud_runtime.make ~meth:`GET ~base_url:base ~path:"/api"
              ~response:Gcloud_runtime.Text ()))
    with Gcloud_runtime.Error e -> Error e

  let all l = Eio.Fiber.List.map (fun f -> f ()) l
end)

let () =
  let server = Fake_server.start () in
  Eio_main.run (fun env ->
      conn :=
        Some
          (Gcloud_eio.conn ~net:(Eio.Stdenv.net env)
             ~clock:(Eio.Stdenv.clock env) ());
      S.main server);
  Fake_server.stop server
