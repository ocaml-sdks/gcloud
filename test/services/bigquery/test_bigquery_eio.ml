(* The scenarios with Gcloud_bigquery_eio. *)

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

let () =
  let server = Fake_api.start () in
  Eio_main.run (fun env ->
      Eio.Switch.run @@ fun sw ->
      let conn =
        Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
          ~clock:(Eio.Stdenv.clock env) ()
      in
      let module S = Bigquery_scenarios.Scenarios.Make (struct
        type 'a io = 'a
        type client = Gcloud_eio.Client.t

        let name = "Eio"

        let client ~base_url =
          Gcloud_eio.Client.make ~base_url ~timeout:10. ~retry
            Gcloud_runtime.Anonymous conn

        let return x = x
        let bind x f = f x
        let catch f h = try f () with e -> h e

        module Bq = Gcloud_bigquery_eio

        let rows bq page = List.of_seq (Gcloud_bigquery_eio.rows bq page)
      end) in
      S.main server);
  Fake_api.stop server
