(* The Compute live check (scenario.ml) with Gcloud_lwt (curl backend). *)

let events = ref []

let () =
  let client =
    Lwt_main.run
      (Gcloud_lwt.Client.default ~log:(fun e -> events := e :: !events) ())
  in
  let module S = Compute_live_scenario.Scenario.Make (struct
    type 'a io = 'a Lwt.t

    let name = "lwt"
    let return = Lwt.return
    let bind = Lwt.bind
    let catch = Lwt.catch
    let fail = Lwt.fail
    let run op = Gcloud_lwt.run client op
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

    let wait op = Gcloud_lwt.Operation.wait ~deadline:600. client op
    let now = Unix.gettimeofday

    let events () =
      let l = !events in
      events := [];
      List.rev l
  end) in
  exit (Lwt_main.run (S.main ()))
