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

(* The transport's details are not forwarded by default (tls.tracing
   would log tokens and bodies at Debug); a source whose name only starts
   like one of them is. *)
let () =
  let got = ref [] in
  let report ?filter () =
    got := [];
    Logs.set_reporter (LL.reporter ?filter (fun e -> got := e :: !got));
    List.iter
      (fun (name, level) ->
        let src = Logs.Src.create name in
        Logs.msg ~src level (fun m ->
            m "%s %s" name (Logs.level_to_string (Some level))))
      [
        ("tls.tracing", Logs.Debug);
        ("ca-certs", Logs.Debug);
        ("tls.config", Logs.Info);
        ("tls.tracing", Logs.Warning);
        ("tlsx", Logs.Debug);
        ("my.lib", Logs.Debug);
      ];
    List.iter
      (fun (e : L.Entry.t) ->
        match e.payload with Text s -> Printf.printf "  %s\n" s | _ -> ())
      (List.rev !got)
  in
  print_endline "default filter:";
  report ();
  print_endline "everything:";
  report ~filter:(fun _ _ -> true) ()
