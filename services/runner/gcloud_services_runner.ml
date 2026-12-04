module G = Gcloud_runtime

module type RUNNER = sig
  include G.RUNNER

  val default_project : client -> string option io
  val on_failure : (unit -> 'a io) -> (exn -> unit io) -> 'a io
end

let default_backoff =
  { G.Operation.initial = 1.; multiplier = 2.; max_delay = 30. }

(* The jitter's random state: the domain's own (Gcloud_runtime.rng, seeded
   in each domain on first use), not a shared one, which a lazy value
   would force from several domains at once. *)
let delay (b : G.Operation.backoff) attempt =
  let d =
    Float.min b.max_delay (b.initial *. (b.multiplier ** float (attempt - 1)))
  in
  Random.State.float (G.rng ()) (Float.max 0. d)

module Transaction (R : RUNNER) = struct
  let ( let* ) = R.bind

  let attempt ~begin_ ~began ~rollback body =
    let* id = begin_ () in
    began id;
    R.on_failure
      (fun () -> body id)
      (fun _ -> R.catch (fun () -> rollback id) (fun _ -> R.return ()))

  let run ~name ~max_attempts ~backoff ~retry client f =
    let rec go n previous =
      let last = ref previous in
      R.catch
        (fun () -> f ~previous ~began:(fun id -> last := Some id))
        (fun e ->
          if retry e && n < max_attempts then
            let* () = R.sleep client (delay backoff n) in
            go (n + 1) !last
          else R.fail e)
    in
    if max_attempts < 1 then
      R.fail (Invalid_argument (name ^ ": max_attempts < 1"))
    else go 1 None
end
