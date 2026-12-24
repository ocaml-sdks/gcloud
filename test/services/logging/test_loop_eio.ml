(* The reporter and the writer's own requests, with Gcloud_logging_eio. *)

let () =
  Eio_main.run (fun env ->
      Eio.Switch.run @@ fun sw ->
      let clock = Eio.Stdenv.clock env in
      let conn = Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock () in
      let module S = Loop_scenarios.Make (struct
        type 'a io = 'a
        type client = Gcloud_eio.Client.t
        type switch = Eio.Switch.t

        let name = "Eio"
        let all_sources = false

        let client ?log ~base_url () =
          Gcloud_eio.Client.make ?log ~base_url ~timeout:10.
            ~retry:Gcloud_runtime.Retry.none
            (Gcloud_runtime.Bearer Loop_scenarios.token) conn

        let return x = x
        let bind x f = f x
        let sleep d = Eio.Time.sleep clock d

        module Lg = Gcloud_logging_eio

        let with_switch f = Eio.Switch.run f
      end) in
      S.main ())
