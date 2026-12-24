(* The Logging live checks (scenarios.ml) with Eio. *)

let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let clock = Eio.Stdenv.clock env in
  let conn = Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock () in
  let client = Gcloud_eio.Client.default conn in
  let module S =
    Logging_live_scenarios.Scenarios.Make
      (struct
        type 'a t = 'a
        type switch = Eio.Switch.t

        let name = "eio"
        let return x = x
        let bind x f = f x
        let catch f h = try f () with e -> h e
        let sleep d = Eio.Time.sleep clock d
        let now () = Eio.Time.now clock
        let with_switch f = Eio.Switch.run f
      end)
      (Gcloud_logging_eio)
      (struct
        let client = client
        let metadata = Gcloud_logging_eio.metadata conn

        let entries lg ~filter =
          List.of_seq (Gcloud_logging_eio.entries ~filter ~page_size:2 lg)
      end)
  in
  exit (S.main ())
