(* What gcloud-auth-consent adds to openapi-oauth2-loopback, offline: the
   authorized_user file (0600, atomic, bounded reads), the browser for
   Google's authorization page only, and the loopback flow with Google's
   client (Gcloud_oauth) against a browser simulated in a thread. The
   listener's own protections are openapi-oauth2-loopback's tests. Every
   wait is bounded: the listener's deadline, the browser's socket
   timeouts. *)

module A = Gcloud_auth
module G = Gcloud_oauth
module L = Gcloud_auth_consent
module Loopback = Openapi_oauth2_loopback

let hex s =
  String.concat ""
    (List.init (String.length s) (fun i ->
         Printf.sprintf "%02x" (Char.code s.[i])))

let pp_error e = Format.asprintf "%a" A.pp_error e

(* A timing assertion; with GCLOUD_TEST_TIMING set, the time measured
   goes to stderr (not compared), for the margins. *)
let within what limit dt =
  if Sys.getenv_opt "GCLOUD_TEST_TIMING" <> None then
    Printf.eprintf "timing %s: %.3f s (limit %g s)\n%!" what dt limit;
  dt < limit

let secret = "GOCSPX-test-secret"

let client_json =
  Printf.sprintf
    {|{"installed":{"client_id":"123-abc.apps.googleusercontent.com","project_id":"proj","auth_uri":"https://accounts.google.com/o/oauth2/auth","token_uri":"https://oauth2.googleapis.com/token","client_secret":"%s","redirect_uris":["http://localhost"]}}|}
    secret

let client () =
  match G.client_of_string ~getenv:(fun _ -> None) client_json with
  | Ok c -> c
  | Error e -> failwith (pp_error e)

let check_no_secret what s =
  List.iter
    (fun x ->
      let n = String.length x and m = String.length s in
      let rec has i = i + n <= m && (String.sub s i n = x || has (i + 1)) in
      if has 0 then Printf.printf "LEAK in %s: %s\n" what x)
    [ secret; "4/0Atest-code"; "1//refresh" ]

let pct_decode s =
  let b = Buffer.create (String.length s) in
  let rec go i =
    if i < String.length s then
      match s.[i] with
      | '%' when i + 2 < String.length s ->
          Buffer.add_char b
            (Char.chr (int_of_string ("0x" ^ String.sub s (i + 1) 2)));
          go (i + 3)
      | c ->
          Buffer.add_char b c;
          go (i + 1)
  in
  go 0;
  Buffer.contents b

let query_of url =
  match String.index_opt url '?' with
  | None -> []
  | Some i ->
      List.map
        (fun kv ->
          match String.index_opt kv '=' with
          | Some j ->
              ( String.sub kv 0 j,
                pct_decode (String.sub kv (j + 1) (String.length kv - j - 1)) )
          | None -> (kv, ""))
        (String.split_on_char '&'
           (String.sub url (i + 1) (String.length url - i - 1)))

(* A browser in a thread: raw requests on fresh connections, the
   responses read until the server closes (5 s at most each). *)
let connect port =
  let fd = Unix.socket ~cloexec:true Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt_float fd Unix.SO_RCVTIMEO 5.;
  Unix.setsockopt_float fd Unix.SO_SNDTIMEO 5.;
  match Unix.connect fd (Unix.ADDR_INET (Unix.inet_addr_loopback, port)) with
  | () -> fd
  | exception e ->
      Unix.close fd;
      raise e

let exchange port raw =
  let fd = connect port in
  Fun.protect
    ~finally:(fun () -> Unix.close fd)
    (fun () ->
      (try ignore (Unix.write_substring fd raw 0 (String.length raw))
       with Unix.Unix_error _ -> ());
      let b = Buffer.create 512 and chunk = Bytes.create 1024 in
      let rec read () =
        match Unix.read fd chunk 0 1024 with
        | 0 -> ()
        | n ->
            Buffer.add_subbytes b chunk 0 n;
            if Buffer.length b < 65536 then read ()
        | exception Unix.Unix_error _ -> ()
      in
      read ();
      Buffer.contents b)

(* The loopback flow with Google's client: the URL Google's, the redirect
   to http://127.0.0.1:PORT/, the parameters of Gcloud_oauth.params. The
   browser is a thread started by [show], with the port and state read
   from the URL. *)
let authorize () =
  print_endline "== authorize with Google's client";
  let browser = ref None and seen = ref "" in
  let show url =
    seen := url;
    let q = query_of url in
    let r = List.assoc "redirect_uri" q in
    (* http://127.0.0.1:PORT/ *)
    let port = int_of_string (String.sub r 17 (String.length r - 18)) in
    browser :=
      Some
        (Thread.create
           (fun () ->
             ignore
               (exchange port
                  (Printf.sprintf
                     "GET /?state=%s&code=4%%2F0Atest-code&scope=openid+email \
                      HTTP/1.1\r\n\
                      Host: 127.0.0.1:%d\r\n\
                      \r\n"
                     (List.assoc "state" q) port)))
           ())
  in
  let r =
    Loopback.authorize ~timeout:20. ~show ~scope:[ "openid"; "email" ]
      ~params:(G.params ~login_hint:"user@example.com" ~prompt:[ "consent" ] ())
      (G.oauth_client (client ()))
  in
  Option.iter Thread.join !browser;
  let url = !seen in
  check_no_secret "URL" url;
  print_endline (List.hd (String.split_on_char '?' url));
  List.iter
    (fun (k, v) ->
      Printf.printf "  %s = %s\n" k
        (match k with
        | "state" | "code_challenge" ->
            Printf.sprintf "(%d chars)" (String.length v)
        | "redirect_uri"
          when String.starts_with ~prefix:"http://127.0.0.1:" v
               && String.ends_with ~suffix:"/" v ->
            "http://127.0.0.1:PORT/"
        | _ -> v))
    (query_of url);
  match r with
  | Ok (_, code) ->
      Printf.printf "a code; the scopes granted: %s\n"
        (Option.value ~default:"-" (Openapi_oauth2.code_scope code))
  | Error e -> print_endline (pp_error (G.error e))

let tmp_dir () =
  let d =
    Filename.concat
      (Filename.get_temp_dir_name ())
      ("gcloud-consent-" ^ hex (Loopback.random 6))
  in
  Unix.mkdir d 0o700;
  d

let files () =
  print_endline "== the credential file";
  let d = tmp_dir () in
  let path = Filename.concat d "user.json" in
  let u : A.File.authorized_user =
    {
      client_id = "123-abc.apps.googleusercontent.com";
      client_secret = secret;
      refresh_token = "1//refresh";
      quota_project_id = Some "billing";
      universe_domain = None;
    }
  in
  (* An existing file readable by all, and a link to another file. *)
  let oc = open_out path in
  output_string oc "old";
  close_out oc;
  Unix.chmod path 0o644;
  let mode p = (Unix.lstat p).st_perm in
  (match L.save path u with
  | Ok () -> Printf.printf "saved over a 0644 file: mode %o\n" (mode path)
  | Error m -> print_endline m);
  (match L.load path with
  | Ok v -> Printf.printf "loaded back: same: %b\n" (v = u)
  | Error m -> print_endline m);
  (match A.File.of_string (A.File.authorized_user_to_string u) with
  | Ok (A.File.Authorized_user v) ->
      Printf.printf "of_string: same: %b\n" (v = u)
  | _ -> print_endline "of_string: not read back");
  let other = Filename.concat d "other"
  and link = Filename.concat d "link.json" in
  let oc = open_out other in
  output_string oc "other";
  close_out oc;
  Unix.symlink other link;
  (match L.save link u with
  | Ok () ->
      Printf.printf
        "saved over a link: a link still: %b, its target untouched: %b, mode %o\n"
        ((Unix.lstat link).st_kind = Unix.S_LNK)
        (In_channel.with_open_bin other In_channel.input_all = "other")
        (mode link)
  | Error m -> print_endline m);
  let missing = Filename.concat d "no/such/dir/user.json" in
  (match L.save missing u with
  | Ok () -> print_endline "saved in a missing directory"
  | Error m ->
      check_no_secret "save error" m;
      print_endline "missing directory: an error");
  Printf.printf "files left: %s\n"
    (String.concat " " (List.sort compare (Array.to_list (Sys.readdir d))));
  List.iter
    (fun f -> Sys.remove (Filename.concat d f))
    (Array.to_list (Sys.readdir d));
  (* load: what is not a small regular file (a directory, a FIFO, a large
     file) is an Error, without blocking. *)
  let show what path =
    let t0 = Unix.gettimeofday () in
    let r =
      match L.load path with
      | Ok _ -> "loaded"
      | Error m -> "error: " ^ m
      | exception e -> "raised " ^ Printexc.to_string e
    in
    let r =
      (* The path, of a random directory, as PATH. *)
      let n = String.length path in
      let b = Buffer.create (String.length r) in
      let rec go i =
        if i < String.length r then
          if i + n <= String.length r && String.sub r i n = path then (
            Buffer.add_string b "PATH";
            go (i + n))
          else (
            Buffer.add_char b r.[i];
            go (i + 1))
      in
      go 0;
      Buffer.contents b
    in
    Printf.printf "load, %s: %s (within 0.5 s: %b)\n" what r
      (within ("load, " ^ what) 0.5 (Unix.gettimeofday () -. t0))
  in
  show "a directory" d;
  let sa = Filename.concat d "sa.json" in
  Out_channel.with_open_bin sa (fun oc ->
      output_string oc
        {|{"type":"service_account","client_email":"sa@p.iam.gserviceaccount.com","private_key":"k","token_uri":"https://oauth2.googleapis.com/token"}|});
  show "a service_account file" sa;
  let bad = Filename.concat d "bad.json" in
  Out_channel.with_open_bin bad (fun oc -> output_string oc "not JSON");
  show "not JSON" bad;
  show "a missing file" (Filename.concat d "missing.json");
  let fifo = Filename.concat d "fifo" in
  Unix.mkfifo fifo 0o600;
  (* A writer for 2 s at most, should load wait for one (it must not). *)
  let writer =
    Thread.create
      (fun () ->
        let rec go n =
          match
            Unix.openfile fifo
              [ Unix.O_WRONLY; Unix.O_NONBLOCK; Unix.O_CLOEXEC ]
              0
          with
          | fd -> Unix.close fd
          | exception Unix.Unix_error _ when n > 0 ->
              Thread.delay 0.05;
              go (n - 1)
          | exception Unix.Unix_error _ -> ()
        in
        go 40)
      ()
  in
  show "a FIFO" fifo;
  Thread.join writer;
  let big = Filename.concat d "big.json" in
  Out_channel.with_open_bin big (fun oc ->
      Printf.fprintf oc
        {|{"type":"authorized_user","client_id":"c","client_secret":"s","refresh_token":"r","x":"%s"}|}
        (String.make 100_000 'a'));
  show "100 kB" big;
  let unreadable = Filename.concat d "unreadable.json" in
  Out_channel.with_open_bin unreadable (fun oc -> output_string oc "{}");
  Unix.chmod unreadable 0;
  if Unix.geteuid () <> 0 then show "unreadable" unreadable
  else
    print_endline
      "load, unreadable: error: PATH: Permission denied (within 0.5 s: true)";
  List.iter
    (fun f -> Sys.remove (Filename.concat d f))
    (Array.to_list (Sys.readdir d));
  Unix.rmdir d

let browser () =
  print_endline
    "== open_browser, Google's authorization page only (with a fake xdg-open)";
  let d = tmp_dir () in
  let old_path = Sys.getenv_opt "PATH" in
  Unix.putenv "PATH" d;
  let arg = Filename.concat d "arg" in
  let p = Filename.concat d "xdg-open" in
  Out_channel.with_open_bin p (fun oc ->
      Printf.fprintf oc "#!/bin/sh\necho \"$1\" > %s\nexit 0\n" arg);
  Unix.chmod p 0o700;
  let run what url =
    let t0 = Unix.gettimeofday () in
    let r = L.open_browser url in
    let elapsed = Unix.gettimeofday () -. t0 in
    (* The script may still be writing: 1 s at most. *)
    let rec seen n =
      Sys.file_exists arg
      && In_channel.with_open_bin arg In_channel.input_all = url ^ "\n"
      || n > 0
         &&
         (Unix.sleepf 0.05;
          seen (n - 1))
    in
    let called =
      match r with Ok () -> seen 20 | Error _ -> Sys.file_exists arg
    in
    Printf.printf
      "%s: %s (within 3 s: %b; the command called with the URL: %b)\n" what
      (match r with Ok () -> "Ok" | Error m -> m)
      (within ("open_browser, " ^ what) 3. elapsed)
      called;
    try Sys.remove arg with Sys_error _ -> ()
  in
  let url =
    Openapi_oauth2.url
      (Openapi_oauth2.start ~random:Loopback.random
         ~redirect_uri:"http://127.0.0.1:43210/" ~scope:[ "openid" ]
         ~params:(G.params ())
         (G.oauth_client (client ())))
  in
  run "Google's authorization URL" url;
  run "another site" "https://evil.example/";
  run "a host that starts as Google's"
    (G.authorization_endpoint ^ ".evil.example/?a=b");
  run "Google's endpoint without a query" G.authorization_endpoint;
  run "Google's endpoint with a fragment" (G.authorization_endpoint ^ "#x");
  run "Google's endpoint with a longer path"
    (G.authorization_endpoint ^ "/x?a=b");
  run "file:" "file:///etc/passwd";
  run "a space" (G.authorization_endpoint ^ "?a=b c");
  Unix.putenv "PATH" (Option.value ~default:"" old_path);
  List.iter
    (fun f -> Sys.remove (Filename.concat d f))
    (Array.to_list (Sys.readdir d));
  Unix.rmdir d

(* Cases that openapi-oauth2's own tests lack, against its module: the
   verifier's alphabet, a short random, the system's randomness, the
   parameters start keeps for itself; and what start refuses with
   Google's parameters: one of them given again, a scope that is empty
   or has a space. *)
let upstream () =
  print_endline "== openapi-oauth2's PKCE and start";
  let v = Openapi_oauth2.Pkce.verifier ~random:Loopback.random in
  Printf.printf "verifier: %d chars, unreserved: %b\n" (String.length v)
    (String.for_all
       (function
         | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '-' | '_' -> true | _ -> false)
       v);
  (match Openapi_oauth2.Pkce.verifier ~random:(fun _ -> "short") with
  | _ -> print_endline "short random: accepted"
  | exception Invalid_argument m -> print_endline ("short random: " ^ m));
  let a = Loopback.random 32 and b = Loopback.random 32 in
  Printf.printf "Openapi_oauth2_loopback.random: %d and %d bytes, equal: %b\n"
    (String.length a) (String.length b) (a = b);
  let start ?scope ?(params = []) () =
    Openapi_oauth2.start ~random:Loopback.random
      ~redirect_uri:"http://127.0.0.1:43210/" ?scope ~params
      (G.oauth_client (client ()))
  in
  let st s = List.assoc "state" (query_of (Openapi_oauth2.url s)) in
  Printf.printf "two sessions, same state: %b\n" (st (start ()) = st (start ()));
  Printf.printf "no scope: %s\n"
    (match
       List.assoc_opt "scope" (query_of (Openapi_oauth2.url (start ())))
     with
    | None -> "no scope parameter (Google refuses the authorization)"
    | Some s -> s);
  List.iter
    (fun k ->
      match start ~params:[ (k, "x") ] () with
      | _ -> Printf.printf "params setting %s: accepted\n" k
      | exception Invalid_argument m ->
          Printf.printf "params setting %s: %s\n" k m)
    [
      "state";
      "response_mode";
      "client_secret";
      "code_challenge_method";
      "include_granted_scopes";
    ];
  let refused what f =
    match f () with
    | _ -> Printf.printf "%s: accepted\n" what
    | exception Invalid_argument m -> Printf.printf "%s: %s\n" what m
  in
  refused "login_hint given again" (fun () ->
      start
        ~params:
          (G.params ~login_hint:"user@example.com" ()
          @ [ ("login_hint", "other@example.com") ])
        ());
  refused "access_type given again" (fun () ->
      start ~params:(G.params () @ [ ("access_type", "online") ]) ());
  refused "an empty scope" (fun () -> start ~scope:[ "openid"; "" ] ());
  refused "a scope with a space" (fun () -> start ~scope:[ "openid email" ] ());
  Printf.printf "~scope:[]: %s\n"
    (match
       List.assoc_opt "scope"
         (query_of (Openapi_oauth2.url (start ~scope:[] ())))
     with
    | None -> "no scope parameter"
    | Some s -> s)

let () =
  (* This program's own writes to the listener (a browser's) may meet a
     closed connection. *)
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  upstream ();
  authorize ();
  files ();
  browser ()
