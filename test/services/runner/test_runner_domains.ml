(* The jitter's random state, each domain's own, used from 4 domains at
   once, 10,000 delays each (bounded). *)

let backoff =
  { Gcloud_runtime.Operation.initial = 1.; multiplier = 2.; max_delay = 30. }

let () =
  let work () =
    let bad = ref 0 in
    for i = 1 to 10_000 do
      let attempt = 1 + (i mod 6) in
      let d = Gcloud_services_runner.delay backoff attempt in
      let bound = Float.min 30. (2. ** float (attempt - 1)) in
      if not (d >= 0. && d <= bound) then incr bad
    done;
    !bad
  in
  let domains = List.init 4 (fun _ -> Domain.spawn work) in
  let results =
    List.map
      (fun d ->
        match Domain.join d with
        | n -> Printf.sprintf "%d out of bounds" n
        | exception e -> Printexc.to_string e)
      domains
  in
  List.iter print_endline results
