(* The live check (scenario.ml) with Gcloud_pubsub_eio. *)

let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let conn =
    Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
      ()
  in
  let client = Gcloud_eio.Client.default conn in
  let clock = Eio.Stdenv.clock env in
  let module S = Ps_live_scenario.Scenario.Make (struct
    include Gcloud_pubsub_eio

    let name = "eio"
    let client = client
    let return x = x
    let bind x f = f x
    let catch = Gcloud_eio.Io.catch
    let sleep = Eio.Time.sleep clock
    let now () = Eio.Time.now clock
    let in_scope f = Eio.Switch.run (fun sw -> f (fun x -> x ~sw))

    let topic_names ~project c =
      List.of_seq
        (Seq.map
           (fun (t : Gcloud_pubsub_v1.Topic.t) -> t.name)
           (topics ~project ~page_size:50 c))
  end) in
  exit (S.main ())
