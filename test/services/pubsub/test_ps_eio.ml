(* Http_scenarios with Gcloud_pubsub_eio. *)

module Ps = Gcloud_pubsub_eio

let () =
  let server = Fake_api.start () in
  Eio_main.run (fun env ->
      let conn =
        Gcloud_eio.conn ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
          ()
      in
      Eio.Switch.run @@ fun sw ->
      let module S = Ps_http.Http_scenarios.Make (struct
        include Ps

        let client ~base_url =
          Gcloud_eio.Client.make ~base_url ~timeout:10. Gcloud_runtime.Anonymous
            conn

        let return x = x
        let bind x f = f x
        let catch = Gcloud_eio.Io.catch
        let sleep = Eio.Time.sleep (Eio.Stdenv.clock env)
        let use x = x ~sw

        let topic_names ~project ~page_size c =
          List.of_seq
            (Seq.map
               (fun (t : Gcloud_pubsub_v1.Topic.t) -> t.name)
               (Ps.topics ~project ~page_size c))
      end) in
      S.main server);
  Fake_api.stop server
