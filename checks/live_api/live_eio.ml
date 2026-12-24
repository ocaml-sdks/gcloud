(* The live checks (scenarios.ml) with Gcloud_eio. *)

let () =
  let failures =
    Eio_main.run @@ fun env ->
    Eio.Switch.run @@ fun sw ->
    let conn =
      Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
        ~clock:(Eio.Stdenv.clock env) ()
    in
    let client = Gcloud_eio.Client.default conn in
    let module S = Live_api_scenarios.Scenarios.Make (struct
      type 'a io = 'a

      let name = "eio"
      let return x = x
      let bind x f = f x
      let catch = Gcloud_eio.Io.catch
      let fail = raise
      let run op = Gcloud_eio.run client op
      let all op = Gcloud_eio.all client op
      let fold_pages f acc op = Gcloud_eio.fold_pages client f acc op

      let first_items n op =
        List.of_seq (Seq.take n (Gcloud_eio.items client op))

      let wait op = Gcloud_eio.Operation.wait ~deadline:300. client op
      let sleep d = Eio.Time.sleep (Eio.Stdenv.clock env) d

      let run_in ~location op =
        Gcloud_eio.run
          (Gcloud_eio.Client.of_credentials ~location
             (Option.get (Gcloud_eio.Client.credentials client))
             conn)
          op

      let upload u data = Gcloud_eio.Media.upload client u (String data)
    end) in
    S.main ()
  in
  exit failures
