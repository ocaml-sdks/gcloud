(* The scenarios with Gcloud_logging_lwt (curl backend). *)

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

(* A clock that moves only when the test advances it. *)
module Clock = struct
  let now = ref 1_800_000_000.
  let sleeping = ref []

  let sleep d =
    if d <= 0. then Lwt.return ()
    else
      let p, r = Lwt.wait () in
      sleeping := (!now +. d, r) :: !sleeping;
      p

  let advance d =
    now := !now +. d;
    let due, later = List.partition (fun (t, _) -> t <= !now) !sleeping in
    sleeping := later;
    List.iter (fun (_, r) -> Lwt.wakeup r ()) due;
    Lwt.pause ()
end

module S = Logging_scenarios.Scenarios.Make (struct
  type 'a io = 'a Lwt.t
  type client = Gcloud_lwt.Client.t
  type switch = unit

  let name = "Lwt"

  let client ~base_url =
    Gcloud_lwt.Client.make ~base_url ~timeout:10. ~retry
      Gcloud_runtime.Anonymous

  let return = Lwt.return
  let bind = Lwt.bind
  let sleep = Lwt_unix.sleep

  module Lg = Gcloud_logging_lwt

  module Lc = Gcloud_logging.Make (struct
    include Gcloud_logging_lwt.Runner

    let now _ = !Clock.now
    let sleep _ d = Clock.sleep d
  end)

  let advance = Clock.advance
  let with_switch f = f ()
  let spawn () f = Lwt.async f

  let entries lg ~filter =
    Lwt_seq.to_list (Gcloud_logging_lwt.entries ~filter ~page_size:1 lg)
end)

let () =
  let server = Fake_api.start () in
  Lwt_main.run (S.main server);
  Fake_api.stop server
