(* The reporter and the writer's own requests, with Gcloud_logging_lwt:
   with the reporter's default filter; then with every source kept and a
   transport that logs each request, the token in its message, at Debug
   (a source of its own, logging from the client's log function, within
   the request), where the writer's mark alone keeps its own work out. *)

let transport = Logs.Src.create "test.transport"

module Runner (N : sig
  val name : string
  val all_sources : bool
end) =
struct
  type 'a io = 'a Lwt.t
  type client = Gcloud_lwt.Client.t
  type switch = unit

  let name = N.name
  let all_sources = N.all_sources

  let client ?log ~base_url () =
    let log =
      if not all_sources then log
      else
        Some
          (fun e ->
            Logs.debug ~src:transport (fun m ->
                m "> authorization: Bearer %s" Loop_scenarios.token);
            Option.iter (fun f -> f e) log)
    in
    Gcloud_lwt.Client.make ?log ~base_url ~timeout:10.
      ~retry:Gcloud_runtime.Retry.none
      (Gcloud_runtime.Bearer Loop_scenarios.token)

  let return = Lwt.return
  let bind = Lwt.bind
  let sleep = Lwt_unix.sleep

  module Lg = Gcloud_logging_lwt

  let with_switch f = f ()
end

module S = Loop_scenarios.Make (Runner (struct
  let name = "Lwt"
  let all_sources = false
end))

module All = Loop_scenarios.Make (Runner (struct
  let name = "Lwt, every source kept"
  let all_sources = true
end))

let () =
  Lwt_main.run (S.main ());
  Lwt_main.run (All.main ())
