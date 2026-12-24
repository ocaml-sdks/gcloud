(* Examples of doc/services/logging.md. *)

module Lwt_example = struct
  (* BEGIN lwt *)
  let ( let* ) = Lwt.bind

  module Lg = Gcloud_logging_lwt

  let main () =
    let* client = Gcloud_lwt.Client.default () in
    let lg = Lg.v client in
    let* resource = Lg.detect_resource ~metadata:(Lg.metadata ()) lg in
    let w =
      Lg.writer ~log_name:"my-app" ~resource
        ~on_error:(fun f -> Format.eprintf "%a@." Gcloud_logging.pp_failure f)
        lg ()
    in
    Logs.set_reporter (Gcloud_logging_logs.reporter (Lg.add w));
    Logs.set_level (Some Logs.Info);
    Gcloud_runtime.quiet_tls_tracing ();
    Logs.info (fun m -> m "started");
    let* () =
      Lg.write w
        (Gcloud_logging.Entry.json ~severity:Warning
           [ ("message", Jsont.Json.string "disk"); ("free", Jsont.Json.int 3) ])
    in
    Lg.close w

  let () = Lwt_main.run (main ())
  (* END lwt *)
end

module Eio_example = struct
  (* BEGIN eio *)
  let () =
    Eio_main.run @@ fun env ->
    Eio.Switch.run @@ fun sw ->
    let clock = Eio.Stdenv.clock env in
    let conn = Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock () in
    let lg = Gcloud_logging_eio.v (Gcloud_eio.Client.default conn) in
    let since = Option.get (Ptime.of_float_s (Eio.Time.now clock -. 3600.)) in
    Seq.iter
      (fun (e : Gcloud_logging.Entry.t) ->
        print_endline
          (Option.value (Gcloud_logging.Entry.message e) ~default:"-"))
      (Gcloud_logging_eio.entries ~filter:"severity>=ERROR" ~since ~order:`Desc
         lg)
  (* END eio *)
end

module Stdout_example = struct
  (* BEGIN stdout *)
  let () =
    Logs.set_reporter
      (Gcloud_logging_logs.stdout_reporter ~project:"my-project" ());
    Logs.err (fun m ->
        m "request failed" ~tags:(Gcloud_logging_logs.with_trace "4bf92f35"))
  (* END stdout *)
end
