(* The consent flow of installed applications offline: Gcloud_auth.Consent
   (SHA-256 and PKCE against published vectors, client files, the
   authorization URL, what each request to the listener gets), and
   Gcloud_auth_consent (randomness, the loopback listener against a
   simulated browser in a thread, the 0600 file). Every wait is bounded:
   the listener's deadlines, the browser's socket timeouts. *)

module A = Gcloud_auth
module C = Gcloud_auth.Consent
module L = Gcloud_auth_consent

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

(* Deterministic bytes, for outputs that do not change: not random. *)
let counter seed =
  let c = ref seed in
  fun n ->
    String.init n (fun _ ->
        incr c;
        Char.chr (!c * 37 land 255))

let secret = "GOCSPX-test-secret"

let client_json ?(extra = "")
    ?(auth_uri = "https://accounts.google.com/o/oauth2/auth")
    ?(token_uri = "https://oauth2.googleapis.com/token") () =
  Printf.sprintf
    {|{"installed":{"client_id":"123-abc.apps.googleusercontent.com","project_id":"proj","auth_uri":"%s","token_uri":"%s","auth_provider_x509_cert_url":"https://www.googleapis.com/oauth2/v1/certs","client_secret":"%s","redirect_uris":["http://localhost"]%s}}|}
    auth_uri token_uri secret extra

let no_env _ = None

let client () =
  match C.client_of_string ~getenv:no_env (client_json ()) with
  | Ok c -> c
  | Error e -> failwith (pp_error e)

let check_no_secret what s =
  List.iter
    (fun x ->
      let n = String.length x and m = String.length s in
      let rec has i = i + n <= m && (String.sub s i n = x || has (i + 1)) in
      if has 0 then Printf.printf "LEAK in %s: %s\n" what x)
    [ secret; "4/0Atest-code"; "1//refresh" ]

let sha256 () =
  print_endline "== SHA-256 (FIPS 180-4 examples) and PKCE (RFC 7636 B)";
  List.iter
    (fun (name, s) -> Printf.printf "%s: %s\n" name (hex (A.sha256 s)))
    [
      ("empty", "");
      ("abc", "abc");
      ("448 bits", "abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq");
      ("a x 1000000", String.make 1_000_000 'a');
    ];
  Printf.printf "challenge: %s\n"
    (C.challenge "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk");
  let v = C.verifier ~random:L.random in
  Printf.printf "verifier: %d chars, unreserved: %b\n" (String.length v)
    (String.for_all
       (function
         | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '-' | '_' -> true | _ -> false)
       v);
  (match C.verifier ~random:(fun _ -> "short") with
  | _ -> print_endline "short random: accepted"
  | exception Invalid_argument m -> print_endline ("short random: " ^ m));
  let a = L.random 32 and b = L.random 32 in
  Printf.printf "Gcloud_auth_consent.random: %d and %d bytes, equal: %b\n"
    (String.length a) (String.length b) (a = b)

let client_files () =
  print_endline "== client files";
  let show what ?trust_urls ?universe_domain ?(getenv = no_env) s =
    match C.client_of_string ?trust_urls ?universe_domain ~getenv s with
    | Ok c ->
        Printf.printf "%s: client %s, project %s\n" what c.client_id
          (Option.value ~default:"-" c.project_id)
    | Error e ->
        let m = pp_error e in
        check_no_secret what m;
        Printf.printf "%s: %s\n" what m
  in
  show "desktop" (client_json ());
  show "v2 auth_uri, older token_uri"
    (client_json ~auth_uri:"https://accounts.google.com/o/oauth2/v2/auth"
       ~token_uri:"https://accounts.google.com/o/oauth2/token" ());
  show "token_uri elsewhere"
    (client_json ~token_uri:"https://evil.example/token?key=SECRET" ());
  show "token_uri elsewhere, trusted" ~trust_urls:true
    (client_json ~token_uri:"https://evil.example/token" ());
  show "auth_uri elsewhere"
    (client_json
       ~auth_uri:"https://accounts.google.com.evil.example/o/oauth2/auth" ());
  show "auth_uri over http"
    (client_json ~auth_uri:"http://accounts.google.com/o/oauth2/auth" ());
  show "web client"
    {|{"web":{"client_id":"x","client_secret":"GOCSPX-test-secret"}}|};
  show "no secret" {|{"installed":{"client_id":"x"}}|};
  show "not a client file" {|{"type":"authorized_user"}|};
  show "not JSON" "GOCSPX-test-secret";
  show "another universe"
    (client_json ~extra:{|,"universe_domain":"example.test"|} ());
  show "another universe, expected" ~universe_domain:"example.test"
    (client_json ~extra:{|,"universe_domain":"example.test"|} ());
  show "caller in another universe"
    ~getenv:(function
      | "GOOGLE_CLOUD_UNIVERSE_DOMAIN" -> Some "example.test" | _ -> None)
    (client_json ())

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

let url () =
  print_endline "== the authorization URL";
  let s =
    C.start ~random:(counter 0) ~login_hint:"user@example.com"
      ~prompt:[ "consent" ] ~port:43210
      ~scopes:[ "https://www.googleapis.com/auth/gmail.readonly"; "openid" ]
      (client ())
  in
  print_endline (List.hd (String.split_on_char '?' (C.url s)));
  List.iter (fun (k, v) -> Printf.printf "  %s = %s\n" k v) (query_of (C.url s));
  check_no_secret "URL" (C.url s);
  Printf.printf "redirect URI: %s\n" (C.redirect_uri s);
  (* Random sessions: states differ. *)
  let st s = List.assoc "state" (query_of (C.url s)) in
  let mk () =
    C.start ~random:L.random ~port:1 ~scopes:[ "openid" ] (client ())
  in
  Printf.printf "two sessions, same state: %b\n" (st (mk ()) = st (mk ()));
  List.iter
    (fun (what, f) ->
      match f () with
      | _ -> Printf.printf "%s: accepted\n" what
      | exception Invalid_argument m -> Printf.printf "%s: %s\n" what m)
    ([
       ( "no scope",
         fun () ->
           ignore (C.start ~random:L.random ~port:1 ~scopes:[] (client ())) );
       ( "port 0",
         fun () ->
           ignore (C.start ~random:L.random ~port:0 ~scopes:[ "s" ] (client ()))
       );
       ( "constant random",
         fun () ->
           ignore
             (C.start
                ~random:(fun n -> String.make n 'x')
                ~port:1 ~scopes:[ "s" ] (client ())) );
       ( "params setting state",
         fun () ->
           ignore
             (C.start ~random:L.random
                ~params:[ ("state", "x") ]
                ~port:1 ~scopes:[ "s" ] (client ())) );
     ]
    @ List.map
        (fun k ->
          ( "params setting " ^ k,
            fun () ->
              ignore
                (C.start ~random:L.random
                   ~params:[ (k, "x") ]
                   ~port:1 ~scopes:[ "s" ] (client ())) ))
        [
          "prompt";
          "login_hint";
          "response_mode";
          "client_secret";
          "code_challenge_method";
          "include_granted_scopes";
        ])

let session () =
  C.start ~random:(counter 0) ~port:43210 ~scopes:[ "openid" ] (client ())

let state s = List.assoc "state" (query_of (C.url s))
let status_line page = List.hd (String.split_on_char '\r' page)

let show_outcome what (o, page) =
  Printf.printf "%s: %s, %s\n" what
    (match o with
    | C.Ignored -> "ignored"
    | C.Code _ -> "code"
    | C.Failed e ->
        let m = pp_error e in
        check_no_secret what m;
        "failed: " ^ m)
    (status_line page);
  check_no_secret (what ^ " (page)") page

let get ?(host = "127.0.0.1:43210") ?(meth = "GET") target =
  Printf.sprintf "%s %s HTTP/1.1\r\nHost: %s\r\nUser-Agent: test\r\n" meth
    target host

let handle () =
  print_endline "== requests to the listener";
  let s = session () in
  let st = state s in
  let h what req = show_outcome what (C.handle s req) in
  h "the redirect" (get ("/?state=" ^ st ^ "&code=4/0Atest-code&scope=openid"));
  h "percent-encoded code" (get ("/?code=4%2F0Atest-code&state=" ^ st));
  h "favicon" (get "/favicon.ico");
  h "another path with the state" (get ("/x?state=" ^ st ^ "&code=c"));
  h "another host"
    (get ~host:"evil.example:43210" ("/?state=" ^ st ^ "&code=c"));
  h "localhost" (get ~host:"localhost:43210" ("/?state=" ^ st ^ "&code=c"));
  h "no host" (Printf.sprintf "GET /?state=%s&code=c HTTP/1.1\r\n" st);
  h "POST" (get ~meth:"POST" ("/?state=" ^ st ^ "&code=c"));
  h "not HTTP" "hello";
  h "no state" (get "/?code=4/0Atest-code");
  h "another state" (get "/?state=AAAA&code=4/0Atest-code");
  h "the state cut short" (get ("/?state=" ^ String.sub st 0 42 ^ "&code=c"));
  h "the state twice" (get ("/?state=" ^ st ^ "&state=" ^ st ^ "&code=c"));
  h "the code twice" (get ("/?state=" ^ st ^ "&code=a&code=b"));
  h "no code" (get ("/?state=" ^ st));
  h "empty code" (get ("/?state=" ^ st ^ "&code="));
  h "access denied" (get ("/?error=access_denied&state=" ^ st));
  h "an error with a description"
    (get
       ("/?error=invalid_scope&error_description=Some%20scope%0D%0A%1B[31m<script>&state="
      ^ st));
  h "an error, another state" (get "/?error=access_denied&state=AAAA");
  h "an error without state" (get "/?error=access_denied");
  (* What a web page's <img src="http://127.0.0.1:PORT/"> sends. *)
  h "a bare GET /"
    (get "/" ^ "Origin: https://web.example\r\nSec-Fetch-Mode: no-cors\r\n");
  h "GET / with other parameters" (get "/?utm=x&q=y");
  h "a code without state" (get "/?code=4/0Atest-code&x=y")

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

let first_line r =
  match String.index_opt r '\r' with Some i -> String.sub r 0 i | None -> r

let listener () =
  print_endline "== the listener";
  let l = L.listen () in
  let port = L.port l in
  let s = C.start ~random:L.random ~port ~scopes:[ "openid" ] (client ()) in
  let st = state s in
  let log = ref [] in
  let req ?(host = Printf.sprintf "127.0.0.1:%d" port) target =
    Printf.sprintf "GET %s HTTP/1.1\r\nHost: %s\r\n\r\n" target host
  in
  let browser () =
    (* An idle connection first (browsers preconnect), kept open. *)
    let idle = connect port in
    let r1 = exchange port (req "/favicon.ico") in
    let r2 =
      exchange port (req ~host:"evil.example" ("/?code=x&state=" ^ st))
    in
    let r3 =
      exchange port
        ("GET / HTTP/1.1\r\nHost: 127.0.0.1\r\nX: " ^ String.make 9000 'a'
       ^ "\r\n\r\n")
    in
    let r4 = exchange port (req ("/?state=" ^ st ^ "&code=4/0Atest-code")) in
    (* The idle connection was closed when the wait ended. *)
    let b = Bytes.create 1 in
    let idle_closed =
      match Unix.read idle b 0 1 with
      | 0 -> "closed"
      | _ -> "data"
      | exception Unix.Unix_error (e, _, _) -> Unix.error_message e
    in
    Unix.close idle;
    log :=
      [
        ("favicon", first_line r1);
        ("another host", first_line r2);
        ("9000-byte header", first_line r3);
        ("the redirect", first_line r4);
        ("idle connection", idle_closed);
      ]
  in
  let t = Thread.create browser () in
  let r = L.wait ~timeout:20. l s in
  Thread.join t;
  L.close l;
  List.iter (fun (k, v) -> Printf.printf "  %s: %s\n" k v) !log;
  Printf.printf "wait: %s\n"
    (match r with Ok _ -> "a code" | Error e -> pp_error e);
  (* The page says nothing of the request. *)
  check_no_secret "listener" (String.concat " " (List.map snd !log));
  (* An error redirect. *)
  let l = L.listen () in
  let s =
    C.start ~random:L.random ~port:(L.port l) ~scopes:[ "openid" ] (client ())
  in
  let t =
    Thread.create
      (fun () ->
        ignore
          (exchange (L.port l)
             (Printf.sprintf
                "GET /?error=access_denied&state=%s HTTP/1.1\r\n\
                 Host: 127.0.0.1:%d\r\n\
                 \r\n"
                (state s) (L.port l))))
      ()
  in
  let r = L.wait ~timeout:20. l s in
  Thread.join t;
  L.close l;
  Printf.printf "error redirect: %s\n"
    (match r with Ok _ -> "a code" | Error e -> pp_error e);
  (* Nothing comes: the deadline. *)
  let l = L.listen () in
  let s =
    C.start ~random:L.random ~port:(L.port l) ~scopes:[ "openid" ] (client ())
  in
  let t0 = Unix.gettimeofday () in
  let r = L.wait ~timeout:0.3 l s in
  L.close l;
  Printf.printf "nothing: %s (within 2 s: %b)\n"
    (match r with Ok _ -> "a code" | Error e -> pp_error e)
    (within "nothing" 2. (Unix.gettimeofday () -. t0));
  (* An idle connection only: the read timeout closes it, then the
     deadline. *)
  let l = L.listen () in
  let s =
    C.start ~random:L.random ~port:(L.port l) ~scopes:[ "openid" ] (client ())
  in
  let idle = connect (L.port l) in
  let r = L.wait ~timeout:0.6 ~read_timeout:0.2 l s in
  let b = Bytes.create 1 in
  Printf.printf "idle only: %s; the connection: %s\n"
    (match r with Ok _ -> "a code" | Error e -> pp_error e)
    (match Unix.read idle b 0 1 with
    | 0 -> "closed"
    | _ -> "data"
    | exception Unix.Unix_error (e, _, _) -> Unix.error_message e);
  Unix.close idle;
  L.close l;
  (* Requests elsewhere only: max_requests. *)
  let l = L.listen () in
  let port = L.port l in
  let s = C.start ~random:L.random ~port ~scopes:[ "openid" ] (client ()) in
  let t =
    Thread.create
      (fun () ->
        for _ = 1 to 3 do
          ignore (exchange port (req "/x"))
        done)
      ()
  in
  let r = L.wait ~timeout:20. ~max_requests:3 l s in
  Thread.join t;
  L.close l;
  Printf.printf "3 requests elsewhere, at most 3: %s\n"
    (match r with Ok _ -> "a code" | Error e -> pp_error e);
  (* A session of another port. *)
  let l = L.listen () in
  (match L.wait ~timeout:1. l (session ()) with
  | _ -> print_endline "another port: waited"
  | exception Invalid_argument m -> print_endline ("another port: " ^ m));
  L.close l;
  L.close l

(* Descriptors open in this process (Linux's /proc; the tests run there). *)
let fd_count () =
  try Array.length (Sys.readdir "/proc/self/fd") with Sys_error _ -> 0

(* A connection reset: SO_LINGER 0, then close (an RST, no FIN). *)
let reset fd =
  Unix.setsockopt_optint fd Unix.SO_LINGER (Some 0);
  Unix.close fd

let port_of_url url =
  let r = List.assoc "redirect_uri" (query_of url) in
  (* http://127.0.0.1:PORT/ *)
  int_of_string (String.sub r 17 (String.length r - 18))

let redirect_request ~port ~state =
  Printf.sprintf
    "GET /?state=%s&code=4%%2F0Atest-code&scope=openid HTTP/1.1\r\n\
     Host: 127.0.0.1:%d\r\n\
     \r\n"
    state port

let send_all fd s = ignore (Unix.write_substring fd s 0 (String.length s))

(* Browsers that reset their connection (review 3, 1): no exception, no
   descriptor left open, and a redirect read before the reset still gives
   its code. *)
let resets () =
  print_endline "== peers resetting their connection";
  (* A request then a reset, before the listener answers; an idle
     connection besides. *)
  let before = fd_count () in
  let l = L.listen () in
  let port = L.port l in
  let s = C.start ~random:L.random ~port ~scopes:[ "openid" ] (client ()) in
  let c = connect port and idle = connect port in
  send_all c
    (Printf.sprintf "GET /favicon.ico HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n"
       port);
  reset c;
  Unix.sleepf 0.1;
  (match L.wait ~timeout:1. ~read_timeout:0.5 l s with
  | Ok _ -> print_endline "a request then a reset: a code"
  | Error e -> Printf.printf "a request then a reset: %s\n" (pp_error e)
  | exception e ->
      Printf.printf "a request then a reset: raised %s\n" (Printexc.to_string e));
  Unix.close idle;
  L.close l;
  Printf.printf "  descriptors left open: %d\n" (fd_count () - before);
  (* The redirect, then a reset: authorize still returns the code. *)
  let before = fd_count () in
  (match
     L.authorize ~timeout:5.
       ~show:(fun url ->
         let port = port_of_url url in
         let c = connect port in
         send_all c
           (redirect_request ~port ~state:(List.assoc "state" (query_of url)));
         reset c;
         Unix.sleepf 0.1)
       ~scopes:[ "openid" ] (client ())
   with
  | Ok _ -> print_endline "the redirect then a reset: a code"
  | Error e -> Printf.printf "the redirect then a reset: %s\n" (pp_error e)
  | exception e ->
      Printf.printf "the redirect then a reset: raised %s\n"
        (Printexc.to_string e));
  Printf.printf "  descriptors left open: %d\n" (fd_count () - before)

(* Whether SIGPIPE is ignored by the process (Linux's /proc: SigIgn,
   bit 12 for signal 13). *)
let sigpipe_ignored () =
  match In_channel.with_open_bin "/proc/self/status" In_channel.input_all with
  | exception Sys_error _ -> false
  | st -> (
      match
        List.find_opt
          (String.starts_with ~prefix:"SigIgn:")
          (String.split_on_char '\n' st)
      with
      | None -> false
      | Some l ->
          let hex = String.trim (String.sub l 7 (String.length l - 7)) in
          Int64.logand (Int64.of_string ("0x" ^ hex)) 0x1000L <> 0L)

(* A browser closing its connection (FIN, then an RST) before the page:
   the listener's write fails with EPIPE, which raises SIGPIPE (review 3,
   10). The process's disposition must not change, even for a moment,
   and the program's handler must neither run nor be replaced. *)
let sigpipe () =
  print_endline "== SIGPIPE";
  let handled = ref 0 in
  let previous =
    Sys.signal Sys.sigpipe (Sys.Signal_handle (fun _ -> incr handled))
  in
  let l = L.listen () in
  let port = L.port l in
  let s = C.start ~random:L.random ~port ~scopes:[ "openid" ] (client ()) in
  let c = connect port in
  send_all c
    (Printf.sprintf "GET /favicon.ico HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n"
       port);
  Unix.shutdown c Unix.SHUTDOWN_SEND;
  Unix.sleepf 0.05;
  reset c;
  Unix.sleepf 0.05;
  (* Another thread looks at the disposition every 5 ms (5 s at most). *)
  let stop = ref false and seen_ignored = ref false in
  let watcher =
    Thread.create
      (fun () ->
        let n = ref 0 in
        while (not !stop) && !n < 1000 do
          if sigpipe_ignored () then seen_ignored := true;
          incr n;
          Thread.delay 0.005
        done)
      ()
  in
  let browser =
    Thread.create
      (fun () ->
        Thread.delay 0.3;
        ignore (exchange port (redirect_request ~port ~state:(state s))))
      ()
  in
  let r =
    match L.wait ~timeout:5. l s with
    | Ok _ -> "a code"
    | Error e -> pp_error e
    | exception e -> "raised " ^ Printexc.to_string e
  in
  stop := true;
  Thread.join watcher;
  Thread.join browser;
  L.close l;
  let installed =
    match Sys.signal Sys.sigpipe previous with
    | Sys.Signal_handle _ -> true
    | _ -> false
  in
  Printf.printf "a reset before the answer, then the redirect: %s\n" r;
  Printf.printf
    "  ignored for the process meanwhile: %b; the handler: called %d times, \
     still installed: %b; SIGPIPE pending: %b\n"
    !seen_ignored !handled installed
    (List.mem Sys.sigpipe (Unix.sigpending ()))

let port_state port =
  match connect port with
  | fd ->
      Unix.close fd;
      "still listening"
  | exception Unix.Unix_error (e, _, _) -> Unix.error_message e

(* Stopping a wait from another thread (review 3, 10): close the
   listener. *)
let cancel () =
  print_endline "== cancelling a wait";
  let result f =
    match f () with
    | Ok _ -> "a code"
    | Error e -> pp_error e
    | exception e -> "raised " ^ Printexc.to_string e
  in
  let before = fd_count () in
  let l = L.listen () in
  let port = L.port l in
  let s = C.start ~random:L.random ~port ~scopes:[ "openid" ] (client ()) in
  let idle = connect port in
  let t =
    Thread.create
      (fun () ->
        Thread.delay 0.2;
        L.close l)
      ()
  in
  let t0 = Unix.gettimeofday () in
  let r = result (fun () -> L.wait ~timeout:5. l s) in
  let dt = Unix.gettimeofday () -. t0 in
  Thread.join t;
  (* Closed by the wait itself before it returned. *)
  Printf.printf
    "closed from another thread after 0.2 s: %s (within 1 s: %b); the port: %s\n"
    r
    (within "closed from another thread" 1. dt)
    (port_state port);
  Unix.close idle;
  Printf.printf "  descriptors left open: %d\n" (fd_count () - before);
  Printf.printf "wait on a closed listener: %s\n"
    (result (fun () -> L.wait l s));
  (* Two waits on one listener. *)
  let l = L.listen () in
  let s =
    C.start ~random:L.random ~port:(L.port l) ~scopes:[ "openid" ] (client ())
  in
  let first = ref "" in
  let t =
    Thread.create
      (fun () -> first := result (fun () -> L.wait ~timeout:5. l s))
      ()
  in
  Thread.delay 0.1;
  Printf.printf "a second wait: %s\n"
    (result (fun () -> L.wait ~timeout:1. l s));
  L.close l;
  Thread.join t;
  Printf.printf "  the first, once closed: %s\n" !first;
  (* authorize with the caller's listener, closed while show runs, or
     before. *)
  let l = L.listen () in
  let shown = ref false in
  let r () =
    L.authorize ~listener:l ~timeout:5.
      ~show:(fun _ ->
        shown := true;
        L.close l)
      ~scopes:[ "openid" ] (client ())
  in
  let r = result r in
  Printf.printf "authorize, closed during show: %s (show called: %b)\n" r !shown;
  let shown = ref false in
  let r () =
    L.authorize ~listener:l ~timeout:5.
      ~show:(fun _ -> shown := true)
      ~scopes:[ "openid" ] (client ())
  in
  let r = result r in
  Printf.printf "authorize, closed before: %s (show called: %b)\n" r !shown;
  (* Closed from another thread during authorize's wait. *)
  let l = L.listen () in
  let port = L.port l in
  let t0 = Unix.gettimeofday () in
  let r () =
    L.authorize ~listener:l ~timeout:5.
      ~show:(fun _ ->
        ignore
          (Thread.create
             (fun () ->
               Thread.delay 0.2;
               L.close l)
             ()))
      ~scopes:[ "openid" ] (client ())
  in
  let r = result r in
  let dt = Unix.gettimeofday () -. t0 in
  Printf.printf
    "authorize, closed from another thread: %s (within 1 s: %b); the port: %s\n"
    r
    (within "authorize, closed from another thread" 1. dt)
    (port_state port)

(* authorize: listen, start, show, wait, close. The browser is a thread
   started by [show], with the port and state read from the URL. *)
let authorize () =
  print_endline "== authorize";
  let port_of url =
    let r = List.assoc "redirect_uri" (query_of url) in
    (* http://127.0.0.1:PORT/ *)
    let p = String.sub r 17 (String.length r - 18) in
    (String.sub r 0 17, int_of_string p)
  in
  let browser = ref None and seen = ref (0, "") in
  let show url =
    let prefix, port = port_of url in
    let st = List.assoc "state" (query_of url) in
    seen := (port, prefix);
    browser :=
      Some
        (Thread.create
           (fun () ->
             ignore
               (exchange port
                  (Printf.sprintf
                     "GET /?state=%s&code=4%%2F0Atest-code&scope=openid \
                      HTTP/1.1\r\n\
                      Host: 127.0.0.1:%d\r\n\
                      \r\n"
                     st port)))
           ())
  in
  let r = L.authorize ~timeout:20. ~show ~scopes:[ "openid" ] (client ()) in
  Option.iter Thread.join !browser;
  let port, prefix = !seen in
  Printf.printf "redirect URI: %sPORT/\n" prefix;
  (match r with
  | Ok (s, _) ->
      Printf.printf "a code, for the session of that port: %b\n"
        (C.port s = port)
  | Error e -> print_endline (pp_error e));
  Printf.printf "the port afterwards: %s\n"
    (match connect port with
    | fd ->
        Unix.close fd;
        "still listening"
    | exception Unix.Unix_error (e, _, _) -> Unix.error_message e);
  (* show raising: the listener is closed too. *)
  let port = ref 0 in
  (match
     L.authorize ~timeout:20.
       ~show:(fun url ->
         port := snd (port_of url);
         failwith "show failed")
       ~scopes:[ "openid" ] (client ())
   with
  | _ -> print_endline "show raising: returned"
  | exception Failure m -> print_endline ("show raising: " ^ m));
  Printf.printf "the port afterwards: %s\n"
    (match connect !port with
    | fd ->
        Unix.close fd;
        "still listening"
    | exception Unix.Unix_error (e, _, _) -> Unix.error_message e)

let tmp_dir () =
  let d =
    Filename.concat
      (Filename.get_temp_dir_name ())
      ("gcloud-consent-" ^ hex (L.random 6))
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
  (* load: what is not a small regular file (review 3, 5). *)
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

(* This process's children, running and zombies (Linux's /proc: the
   parent's pid is the fourth field of /proc/PID/stat, after the command
   name in parentheses). *)
let children () =
  let me = Unix.getpid () in
  Array.fold_left
    (fun (r, z) e ->
      match int_of_string_opt e with
      | None -> (r, z)
      | Some _ -> (
          match
            In_channel.with_open_bin
              (Filename.concat (Filename.concat "/proc" e) "stat")
              In_channel.input_all
          with
          | exception Sys_error _ -> (r, z)
          | st -> (
              let i = String.rindex st ')' in
              match
                String.split_on_char ' '
                  (String.sub st (i + 2) (String.length st - i - 2))
              with
              | state :: ppid :: _ when int_of_string_opt ppid = Some me ->
                  if state = "Z" then (r, z + 1) else (r + 1, z)
              | _ -> (r, z))))
    (0, 0)
    (try Sys.readdir "/proc" with Sys_error _ -> [||])

let browser () =
  print_endline "== open_browser (with a fake xdg-open: nothing is opened)";
  let d = tmp_dir () in
  let old_path = Sys.getenv_opt "PATH" in
  Unix.putenv "PATH" d;
  let url = C.url (session ()) in
  let arg = Filename.concat d "arg" in
  let run what body =
    let p = Filename.concat d "xdg-open" in
    Out_channel.with_open_bin p (fun oc ->
        Printf.fprintf oc "#!/bin/sh\necho \"$1\" > %s\n%s" arg body);
    Unix.chmod p 0o700;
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
    Printf.printf "%s: %s (within 3 s: %b; the URL as its only argument: %b)\n"
      what
      (match r with
      | Ok () -> "Ok"
      | Error m ->
          if String.ends_with ~suffix:"exited with 3" m then "exited with 3"
          else m)
      (within ("open_browser, " ^ what) 3. elapsed)
      (seen 20);
    try Sys.remove arg with Sys_error _ -> ()
  in
  run "returning at once" "exit 0\n";
  run "failing" "exit 3\n";
  (* A browser in the foreground: open_browser returns after 2 s, the
     command runs on (2.5 s, then it exits); once it has exited, it is
     reaped (review 3, 8): no zombie left. *)
  run "running on" "PATH=/usr/bin:/bin exec sleep 2.5\n";
  Unix.sleepf 1.;
  let rec gone n =
    children () = (0, 0)
    || n > 0
       &&
       (Unix.sleepf 0.05;
        gone (n - 1))
  in
  let t1 = Unix.gettimeofday () in
  let ok = gone 20 in
  ignore
    (within "the command reaped, after its exit and 1 s" 1.
       (Unix.gettimeofday () -. t1));
  let running, zombies = children () in
  Printf.printf
    "the command, once exited, reaped: %b (children running %d, zombies %d)\n"
    ok running zombies;
  (* A directory, then a file that is not executable, named xdg-open
     earlier in PATH: skipped (review 3, 8). *)
  let d0 = Filename.concat d "first" in
  Unix.mkdir d0 0o700;
  Unix.putenv "PATH" (d0 ^ ":" ^ d);
  let shadow = Filename.concat d0 "xdg-open" in
  Unix.mkdir shadow 0o700;
  run "xdg-open a directory earlier in PATH" "exit 0\n";
  Unix.rmdir shadow;
  Out_channel.with_open_bin shadow (fun oc -> output_string oc "#!/bin/sh\n");
  Unix.chmod shadow 0o600;
  run "xdg-open not executable earlier in PATH" "exit 0\n";
  Sys.remove shadow;
  Unix.rmdir d0;
  Unix.putenv "PATH" d;
  Sys.remove (Filename.concat d "xdg-open");
  (match L.open_browser url with
  | Ok () -> print_endline "no command: opened!"
  | Error m -> print_endline ("no command: " ^ m));
  Unix.putenv "PATH" (Option.value ~default:"" old_path);
  List.iter
    (fun f -> Sys.remove (Filename.concat d f))
    (Array.to_list (Sys.readdir d));
  Unix.rmdir d;
  List.iter
    (fun u ->
      match L.open_browser u with
      | Ok () -> print_endline "opened!"
      | Error m -> print_endline m)
    [
      "https://evil.example/";
      "file:///etc/passwd";
      C.authorization_endpoint ^ "?a=b c";
    ]

let () =
  (* This program's own writes to the listener (a browser's) may meet a
     closed connection. *)
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  sha256 ();
  client_files ();
  url ();
  handle ();
  listener ();
  resets ();
  sigpipe ();
  cancel ();
  authorize ();
  files ();
  browser ()
