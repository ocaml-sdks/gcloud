(* The scenarios with Gcloud_logging_async. *)

open Async_kernel

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

(* A clock that moves only when the test advances it. *)
module Clock = struct
  let now = ref 1_800_000_000.
  let sleeping = ref []

  let sleep d =
    if d <= 0. then Deferred.unit
    else
      let i = Ivar.create () in
      sleeping := (!now +. d, i) :: !sleeping;
      Ivar.read i

  let advance d =
    now := !now +. d;
    let due, later = List.partition (fun (t, _) -> t <= !now) !sleeping in
    sleeping := later;
    List.iter (fun (_, i) -> Ivar.fill_if_empty i ()) due;
    Deferred.unit
end

module S = Logging_scenarios.Scenarios.Make (struct
  type 'a io = 'a Deferred.t
  type client = Gcloud_async.Client.t
  type switch = unit

  let name = "Async"

  let client ~base_url =
    Gcloud_async.Client.make ~base_url ~timeout:10. ~retry
      Gcloud_runtime.Anonymous

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let sleep d = Async_unix.after (Core.Time_float.Span.of_sec d)

  module Lg = Gcloud_logging_async

  module Lc = Gcloud_logging.Make (struct
    include Gcloud_logging_async.Runner

    let now _ = !Clock.now
    let sleep _ d = Clock.sleep d
  end)

  let advance = Clock.advance
  let with_switch f = f ()
  let spawn () f = don't_wait_for (f ())

  let entries lg ~filter =
    Deferred.map
      (Pipe.to_list (Gcloud_logging_async.entries ~filter ~page_size:1 lg))
      ~f:(List.map (function Ok e -> e | Error e -> raise e))
end)

let () =
  let server = Fake_api.start () in
  Async_unix.Thread_safe.block_on_async_exn (fun () -> S.main server);
  Fake_api.stop server
