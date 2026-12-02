(* Http_scenarios with Gcloud_pubsub_lwt (curl backend). *)

module Ps = Gcloud_pubsub_lwt

module S = Ps_http.Http_scenarios.Make (struct
  include Ps

  let client ~base_url =
    Gcloud_lwt.Client.make ~base_url ~timeout:10. Gcloud_runtime.Anonymous

  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch
  let sleep = Lwt_unix.sleep
  let use x = x

  let topic_names ~project ~page_size c =
    Lwt.map
      (List.map (fun (t : Gcloud_pubsub_v1.Topic.t) -> t.name))
      (Lwt_seq.to_list (Ps.topics ~project ~page_size c))
end)

let () =
  let server = Fake_api.start () in
  Lwt_main.run (S.main server);
  Fake_api.stop server
