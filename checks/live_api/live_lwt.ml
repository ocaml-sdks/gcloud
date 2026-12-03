(* The live checks (scenarios.ml) with Gcloud_lwt (curl backend). *)

let () =
  let client = Lwt_main.run (Gcloud_lwt.Client.default ()) in
  let module S = Live_api_scenarios.Scenarios.Make (struct
    type 'a io = 'a Lwt.t

    let name = "lwt"
    let return = Lwt.return
    let bind = Lwt.bind
    let catch = Lwt.catch
    let fail = Lwt.fail
    let run ?idempotent op = Gcloud_lwt.run ?idempotent client op
    let all op = Gcloud_lwt.all client op
    let fold_pages f acc op = Gcloud_lwt.fold_pages client f acc op

    let first_items n op =
      let rec take n s acc =
        if n = 0 then Lwt.return (List.rev acc)
        else
          Lwt.bind (s ()) (function
            | Lwt_seq.Nil -> Lwt.return (List.rev acc)
            | Lwt_seq.Cons (x, s) -> take (n - 1) s (x :: acc))
      in
      take n (Gcloud_lwt.items client op) []

    let wait op = Gcloud_lwt.Operation.wait ~deadline:300. client op
    let sleep = Lwt_unix.sleep

    let run_in ~location op =
      Gcloud_lwt.run
        (Gcloud_lwt.Client.of_credentials ~location
           (Option.get (Gcloud_lwt.Client.credentials client)))
        op

    let upload u data = Gcloud_lwt.Media.upload client u (String data)
  end) in
  exit (Lwt_main.run (S.main ()))
