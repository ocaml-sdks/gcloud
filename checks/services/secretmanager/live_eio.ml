(* The live check (scenario.ml) with Gcloud_secretmanager_eio. *)

let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let conn =
    Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
      ()
  in
  let client = Gcloud_eio.Client.default conn in
  let module S = Sm_live_scenario.Scenario.Make (struct
    include Gcloud_secretmanager_eio

    let name = "eio"
    let client = client
    let return x = x
    let bind x f = f x
    let catch = Gcloud_eio.Io.catch
    let now () = Eio.Time.now (Eio.Stdenv.clock env)
    let run_op op = Gcloud_eio.run client op

    let secret_names ?location ~project ~filter () =
      List.of_seq
        (Seq.map
           (fun (s : Gcloud_secretmanager_v1.Secret.t) -> s.name)
           (secrets ?location ~project ~filter client))
  end) in
  exit (S.main ())
