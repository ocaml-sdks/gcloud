(* The live check (scenario.ml) with Gcloud_vertexai_eio. *)

let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let clock = Eio.Stdenv.clock env in
  let conn = Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock () in
  let client =
    Gcloud_eio.Client.default ~log:Vx_live_scenario.Scenario.log conn
  in
  let module S = Vx_live_scenario.Scenario.Make (struct
    include Gcloud_vertexai_eio

    let name = "eio"
    let client = client
    let return x = x
    let bind x f = f x
    let catch = Gcloud_eio.Io.catch
    let fail = raise
    let now () = Eio.Time.now clock
    let sleep d = Eio.Time.sleep clock d

    let chat_stream_iter c ch parts f =
      chat_stream c ch parts (fun s -> Seq.iter f s)
  end) in
  exit (S.main ())
