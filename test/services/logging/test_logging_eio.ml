(* The scenarios with Gcloud_logging_eio. *)

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

let () =
  let server = Fake_api.start () in
  Eio_main.run (fun env ->
      let clock = Eio.Stdenv.clock env in
      let conn = Gcloud_eio.conn ~net:(Eio.Stdenv.net env) ~clock () in
      let module S = Logging_scenarios.Scenarios.Make (struct
        type 'a io = 'a
        type client = Gcloud_eio.Client.t
        type switch = Eio.Switch.t

        let name = "Eio"

        let client ~base_url =
          Gcloud_eio.Client.make ~base_url ~timeout:10. ~retry
            Gcloud_runtime.Anonymous conn

        let return x = x
        let bind x f = f x
        let sleep d = Eio.Time.sleep clock d

        module Lg = Gcloud_logging_eio

        let with_switch f = Eio.Switch.run f
        let spawn sw f = Eio.Fiber.fork ~sw f

        let entries lg ~filter =
          List.of_seq (Gcloud_logging_eio.entries ~filter ~page_size:1 lg)
      end) in
      S.main server);
  Fake_api.stop server
