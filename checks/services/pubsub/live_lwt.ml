(* The live check (scenario.ml) with Gcloud_pubsub_lwt. *)

let () =
  let client = Lwt_main.run (Gcloud_lwt.Client.default ()) in
  let module S = Ps_live_scenario.Scenario.Make (struct
    include Gcloud_pubsub_lwt

    let name = "lwt"
    let client = client
    let return = Lwt.return
    let bind = Lwt.bind
    let catch = Lwt.catch
    let sleep = Lwt_unix.sleep
    let now = Unix.gettimeofday
    let in_scope f = f (fun x -> x)

    let topic_names ~project c =
      Lwt.map
        (List.map (fun (t : Gcloud_pubsub_v1.Topic.t) -> t.name))
        (Lwt_seq.to_list (topics ~project ~page_size:50 c))
  end) in
  exit (Lwt_main.run (S.main ()))
