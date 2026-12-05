(* The live check (scenario.ml) with Gcloud_vertexai_lwt. *)

let () =
  let client =
    Lwt_main.run
      (Gcloud_lwt.Client.default ~log:Vx_live_scenario.Scenario.log ())
  in
  let module S = Vx_live_scenario.Scenario.Make (struct
    include Gcloud_vertexai_lwt

    let name = "lwt"
    let client = client
    let return = Lwt.return
    let bind = Lwt.bind
    let catch = Lwt.catch
    let fail = Lwt.fail
    let now = Unix.gettimeofday
    let sleep = Lwt_unix.sleep

    let chat_stream_iter c ch parts f =
      chat_stream c ch parts (fun s -> Lwt_stream.iter f s)
  end) in
  exit (Lwt_main.run (S.main ()))
