module Runner = Gcloud_services_runner_lwt
include Gcloud_datastore.Make (Runner)

let results ?read client q =
  let open Lwt.Syntax in
  let rec batch q () =
    let* b = run_query_batch ?read client q in
    match Gcloud_datastore.next_query q b with
    | Error m -> Lwt.fail (Failure ("Gcloud_datastore: " ^ m))
    | Ok next ->
        let rest =
          match next with
          | Some q -> batch q
          | None -> fun () -> Lwt.return Lwt_seq.Nil
        in
        Lwt_seq.append (Lwt_seq.of_list b.results) rest ()
  in
  batch q
