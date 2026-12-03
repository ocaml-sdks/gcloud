(* The scenarios with Gcloud_bigquery_lwt (curl backend). *)

let retry =
  { Openapi_runtime.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

module S = Bigquery_scenarios.Scenarios.Make (struct
  type 'a io = 'a Lwt.t
  type client = Gcloud_lwt.Client.t

  let name = "Lwt"

  let client ~base_url =
    Gcloud_lwt.Client.make ~base_url ~timeout:10. ~retry
      Gcloud_runtime.Anonymous

  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch

  module Bq = Gcloud_bigquery_lwt

  let rows bq page = Lwt_seq.to_list (Gcloud_bigquery_lwt.rows bq page)
end)

let () =
  let server = Fake_api.start () in
  Lwt_main.run (S.main server);
  Fake_api.stop server
