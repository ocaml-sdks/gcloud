module Runner = Gcloud_services_runner_eio
include Gcloud_datastore.Make (Runner)

let results ?read client q =
  let rec batch q () =
    let b = run_query_batch ?read client q in
    match Gcloud_datastore.next_query q b with
    | Error m -> failwith ("Gcloud_datastore: " ^ m)
    | Ok next ->
        let rest = match next with Some q -> batch q | None -> Seq.empty in
        Seq.append (List.to_seq b.results) rest ()
  in
  batch q
