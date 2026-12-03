(* The reporter and the writer's own requests, with Gcloud_logging_lwt
   over the cohttp backend, whose IO logs every line at Debug: every source
   kept, the writer's mark alone keeps them out. *)

module S = Loop_scenarios.Make (struct
  type 'a io = 'a Lwt.t
  type client = Gcloud_lwt.Client.t
  type switch = unit

  let name = "Lwt cohttp"
  let all_sources = true

  let client ?log ~base_url () =
    Gcloud_lwt.Client.make ?log ~base_url ~timeout:10.
      ~retry:Gcloud_runtime.Retry.none
      (Gcloud_runtime.Bearer Loop_scenarios.token)

  let return = Lwt.return
  let bind = Lwt.bind
  let sleep = Lwt_unix.sleep

  module Lg = Gcloud_logging_lwt

  let with_switch f = f ()
end)

let () = Lwt_main.run (S.main ())
