(* The scenarios with Gcloud_logging_lwt (curl backend). *)

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

module S = Logging_scenarios.Scenarios.Make (struct
  type 'a io = 'a Lwt.t
  type client = Gcloud_lwt.Client.t
  type switch = unit

  let name = "Lwt"

  let client ~base_url =
    Gcloud_lwt.Client.make ~base_url ~timeout:10. ~retry
      Gcloud_runtime.Anonymous

  let return = Lwt.return
  let bind = Lwt.bind
  let sleep = Lwt_unix.sleep

  module Lg = Gcloud_logging_lwt

  let with_switch f = f ()
  let spawn () f = Lwt.async f

  let entries lg ~filter =
    Lwt_seq.to_list (Gcloud_logging_lwt.entries ~filter ~page_size:1 lg)
end)

let () =
  let server = Fake_api.start () in
  Lwt_main.run (S.main server);
  Fake_api.stop server
