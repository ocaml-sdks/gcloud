(* The Logs reporter: levels, sources, tags, and the stdout format. *)

module L = Gcloud_logging
module LL = Gcloud_logging_logs

let src = Logs.Src.create "my.lib"
let user = Logs.Tag.def "user" Format.pp_print_int

let () =
  let got = ref [] in
  Logs.set_reporter (LL.reporter (fun e -> got := e :: !got));
  Logs.set_level (Some Logs.Debug);
  Logs.app (fun m -> m "app %d" 1);
  Logs.err (fun m -> m "err");
  Logs.warn ~src (fun m -> m "from a source");
  Logs.info ~src (fun m ->
      m "tagged"
        ~tags:
          (LL.with_trace ~span_id:"0011223344556677" "abc"
          |> Logs.Tag.add user 42
          |> Logs.Tag.add LL.labels [ ("k", "v") ]));
  Logs.debug (fun m -> m ~header:"HDR" "with a header");
  List.iter
    (fun e -> print_endline (L.Structured.to_string ~project:"p" e))
    (List.rev !got);
  let out = Filename.temp_file "logs" ".txt" in
  let oc = open_out out in
  Logs.set_reporter (LL.stdout_reporter ~project:"p" ~out:oc ());
  Logs.err ~src (fun m -> m "on stdout %S" "quoted" ~tags:(LL.with_trace "t1"));
  close_out oc;
  print_string (In_channel.with_open_bin out In_channel.input_all);
  Sys.remove out
