(* What reaches stderr while a runner's token client (http) exchanges a
   consent code and refreshes, and an API client sends a GET and a
   PATCH: with GCLOUD_LOG=trace from the environment (the test's action
   sets it) and no ~log, then with a ~log of the test's own that prints
   every event's body. The token endpoints' secrets must be in no line,
   the token requests' lines must be there, and so must the API
   bodies. *)

(* The scenarios' names: the environment's level, the test's logger. *)
let from_env name =
  Printf.sprintf "%s, GCLOUD_LOG=%s" name
    (Option.value (Sys.getenv_opt "GCLOUD_LOG") ~default:"(unset)")

let own name = name ^ ", a ~log printing every body"

let own_log : (Openapi_runner.Log.event -> unit) option =
  Some (Openapi_runner.Log.to_stderr ~name:"own" ~bodies:true)

(* stderr into a file while [f] runs. *)
let capture f =
  let file = Filename.temp_file "gcloud-trace" ".err" in
  flush stderr;
  let saved = Unix.dup Unix.stderr in
  let fd = Unix.openfile file [ O_WRONLY; O_TRUNC ] 0o600 in
  Unix.dup2 fd Unix.stderr;
  Unix.close fd;
  let restore () =
    flush stderr;
    Unix.dup2 saved Unix.stderr;
    Unix.close saved
  in
  (match f () with
  | () -> restore ()
  | exception e ->
      restore ();
      raise e);
  let ic = open_in_bin file in
  (* Bounded: a few events of a few short bodies. *)
  let n = min (in_channel_length ic) 65536 in
  let s = really_input_string ic n in
  close_in ic;
  Sys.remove file;
  s

let replace_all ~sub ~by s =
  let n = String.length sub in
  let b = Buffer.create (String.length s) in
  let rec go i =
    if i > String.length s - n then
      Buffer.add_string b (String.sub s i (String.length s - i))
    else if String.sub s i n = sub then (
      Buffer.add_string b by;
      go (i + n))
    else (
      Buffer.add_char b s.[i];
      go (i + 1))
  in
  if n = 0 then s
  else (
    go 0;
    Buffer.contents b)

(* The fake's URL as <fake>, durations as <t>. *)
let normalize ~base line =
  let line = replace_all ~sub:base ~by:"<fake>" line in
  String.concat " "
    (List.map
       (fun w ->
         let l = String.length w in
         if
           l > 1
           && w.[l - 1] = 's'
           && String.for_all
                (fun c -> (c >= '0' && c <= '9') || c = '.')
                (String.sub w 0 (l - 1))
         then "<t>"
         else w)
       (String.split_on_char ' ' line))

(* Each secret as it is, and form-encoded ('/' as %2F); the PKCE
   verifier as the session makes it (Logs_check.consent_random: 'B'
   bytes, in base64url). *)
let secrets =
  let both s = [ s; replace_all ~sub:"/" ~by:"%2F" s ] in
  [
    ("authorization code", both Logs_check.consent_code);
    ("PKCE verifier", [ "QkJCQkJCQkJCQkJC" ]);
    ("client secret", both Logs_check.consent_secret);
    ("refresh token", both Logs_check.consent_refresh);
    ("first access token", both Logs_check.consent_first);
    ("refreshed access token", both Logs_check.consent_refreshed);
  ]

let report name ~base err =
  let lines =
    List.filter (( <> ) "") (String.split_on_char '\n' err)
    |> List.filteri (fun i _ -> i < 100)
  in
  let count_any subs =
    List.length
      (List.filter
         (fun l -> List.exists (fun sub -> Logs_check.contains l sub) subs)
         lines)
  in
  let count sub = count_any [ sub ] in
  Printf.printf "%s: %d lines on stderr\n" name (List.length lines);
  List.iter
    (fun (what, s) ->
      match count_any s with
      | 0 -> Printf.printf "  %s: in no line\n" what
      | n -> Printf.printf "  %s: in %d lines\n" what n)
    secrets;
  Printf.printf "  token requests: %d lines\n" (count "/token");
  Printf.printf "  API request body: in %d lines\n"
    (count Logs_check.request_marker);
  Printf.printf "  API response body: in %d lines\n"
    (count Logs_check.response_marker);
  List.iter (fun l -> Printf.printf "  | %s\n" (normalize ~base l)) lines

(* Logs at Debug, every source, while [f] runs (Logs_check's recording
   reporter): the token endpoints' secrets, the Authorization header and
   the API bodies must be in no message, whatever the source (the runner,
   httpc, TLS, certificates). Counts only, and no source names: which
   sources speak depends on the machine (its CA certificates). The result
   of [f], and what to print once the scenario's lines are. *)
let default_groups =
  secrets
  @ [
      ("Authorization header", [ "uthorization"; "Bearer " ]);
      ("API request body", [ Logs_check.request_marker ]);
      ("API response body", [ Logs_check.response_marker ]);
    ]

let with_logs ?(groups = default_groups) f =
  let flat =
    List.concat_map (fun (l, ms) -> List.map (fun m -> (l, m)) ms) groups
  in
  Logs_check.record ~markers:(Array.of_list (List.map snd flat)) ();
  let finally () =
    Logs.set_reporter Logs.nop_reporter;
    Logs.set_level None
  in
  let r = Fun.protect ~finally f in
  let hits = Array.copy !Logs_check.hits in
  let print () =
    print_endline "  Logs at Debug, every source:";
    List.iter
      (fun (label, _) ->
        let n = ref 0 in
        List.iteri (fun i (l, _) -> if l = label then n := !n + hits.(i)) flat;
        match !n with
        | 0 -> Printf.printf "    %s: in no message\n" label
        | n -> Printf.printf "    %s: in %d messages\n" label n)
      groups
  in
  (r, print)

(* Whether httpc sent a scenario's requests: [requests ()] is the count of
   requests its client handed to a connection. *)
let httpc_sent requests f =
  let before = requests () in
  let r = f () in
  let sent = requests () > before in
  ( r,
    fun () ->
      Printf.printf "  httpc: %s\n"
        (if sent then "sent the requests" else "sent none") )
