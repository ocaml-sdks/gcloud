(* Structured logging with Logs:

     main.exe stdout          JSON lines on stdout, as Cloud Run, Cloud
                              Functions and GKE's agents read them
     main.exe write LOG       entries sent to Cloud Logging (log LOG of the
                              credentials' project), through a writer
     main.exe read LOG        the entries of the last hour, read back
     main.exe delete LOG      the log *)

let ( let* ) = Lwt.bind

module Lg = Gcloud_logging_lwt

let log_some () =
  Logs.info (fun m -> m "started");
  Logs.warn (fun m ->
      m "disk almost full"
        ~tags:
          Logs.Tag.(
            empty |> add Gcloud_logging_logs.labels [ ("disk", "sda1") ]));
  Logs.err (fun m ->
      m "request failed"
        ~tags:
          (Gcloud_logging_logs.with_trace "4bf92f3577b34da6a3ce929d0e0e4736"))

let main = function
  | [ "stdout" ] ->
      Logs.set_reporter (Gcloud_logging_logs.stdout_reporter ());
      Logs.set_level (Some Logs.Info);
      Gcloud_runtime.quiet_tls_tracing ();
      log_some ();
      Lwt.return ()
  | [ "write"; log_name ] ->
      let* client = Gcloud_lwt.Client.default () in
      let lg = Lg.v client in
      let w =
        Lg.writer ~log_name
          ~on_error:(fun f -> Format.eprintf "%a@." Gcloud_logging.pp_failure f)
          lg ()
      in
      Logs.set_reporter (Gcloud_logging_logs.reporter (Lg.add w));
      Logs.set_level (Some Logs.Info);
      Gcloud_runtime.quiet_tls_tracing ();
      log_some ();
      let* () = Lg.close w in
      Lwt_io.printl "written"
  | [ "read"; log_name ] ->
      let* client = Gcloud_lwt.Client.default () in
      let lg = Lg.v client in
      let* project = Lg.project lg in
      let since =
        Option.get (Ptime.of_float_s (Unix.gettimeofday () -. 3600.))
      in
      let* entries =
        Lg.list_entries lg ~since
          ~filter:
            (Printf.sprintf "logName=%S"
               (Gcloud_logging.log_name ~project log_name))
      in
      Lwt_list.iter_s
        (fun (e : Gcloud_logging.Entry.t) ->
          Lwt_io.printlf "%s %s"
            (Gcloud_logging.Severity.to_string e.severity)
            (Option.value (Gcloud_logging.Entry.message e) ~default:"-"))
        entries
  | [ "delete"; log_name ] ->
      let* client = Gcloud_lwt.Client.default () in
      let* () = Lg.delete_log (Lg.v client) log_name in
      Lwt_io.printl ("deleted " ^ log_name)
  | _ ->
      prerr_endline "usage: main.exe stdout | write LOG | read LOG | delete LOG";
      exit 2

let () =
  try Lwt_main.run (main (List.tl (Array.to_list Sys.argv)))
  with Gcloud_runtime.Error e ->
    Format.eprintf "%a@." Gcloud_runtime.pp_error e;
    exit 1
