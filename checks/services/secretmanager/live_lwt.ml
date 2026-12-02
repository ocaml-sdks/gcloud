(* The live check (scenario.ml) with Gcloud_secretmanager_lwt. *)

let () =
  let client = Lwt_main.run (Gcloud_lwt.Client.default ()) in
  let module S = Sm_live_scenario.Scenario.Make (struct
    include Gcloud_secretmanager_lwt

    let name = "lwt"
    let client = client
    let return = Lwt.return
    let bind = Lwt.bind
    let catch = Lwt.catch
    let now = Unix.gettimeofday
    let run_op op = Gcloud_lwt.run client op

    let secret_names ?location ~project ~filter () =
      Lwt.map
        (List.map (fun (s : Gcloud_secretmanager_v1.Secret.t) -> s.name))
        (Lwt_seq.to_list (secrets ?location ~project ~filter client))
  end) in
  exit (Lwt_main.run (S.main ()))
