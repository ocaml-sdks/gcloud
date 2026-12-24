(* The Compute live check (scenario.ml) with Gcloud_eio. *)

let events = ref []

let () =
  let failures =
    Eio_main.run @@ fun env ->
    Eio.Switch.run @@ fun sw ->
    let clock = Eio.Stdenv.clock env in
    let conn = Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock () in
    let client =
      Gcloud_eio.Client.default ~log:(fun e -> events := e :: !events) conn
    in
    let module S = Compute_live_scenario.Scenario.Make (struct
      type 'a io = 'a

      let name = "eio"
      let return x = x
      let bind x f = f x
      let catch = Gcloud_eio.Io.catch
      let fail = raise
      let run op = Gcloud_eio.run client op

      let v1 =
        Gcloud_eio.Client.of_credentials
          ~log:(fun e -> events := e :: !events)
          ~headers:[ ("x-goog-api-version", "v1") ]
          (Option.get (Gcloud_eio.Client.credentials client))
          conn

      let run_v1 op = Gcloud_eio.run v1 op
      let all op = Gcloud_eio.all client op
      let fold_pages f acc op = Gcloud_eio.fold_pages client f acc op

      let first_items n op =
        List.of_seq (Seq.take n (Gcloud_eio.items client op))

      let wait op = Gcloud_eio.Operation.wait ~deadline:600. client op
      let now () = Eio.Time.now clock

      let events () =
        let l = !events in
        events := [];
        List.rev l
    end) in
    S.main ()
  in
  exit failures
