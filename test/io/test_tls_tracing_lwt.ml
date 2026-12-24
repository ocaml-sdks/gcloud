(* Logs at Debug, every source, while Gcloud_lwt sends a GET and a PATCH
   with a bearer token over TLS (HTTP/1.1, to a local httpd with a CA made
   here): without Gcloud_runtime.quiet_tls_tracing, the tls library's
   source tls.tracing dumps the decrypted records (the token, the
   Authorization header, the bodies) and the session's secrets; with it,
   after Logs.set_level, no message has any of them, and tls.tracing says
   nothing. The dumps are hexadecimal: each message is searched as written
   and as the bytes of its hex dump. A fake token, a local server; the
   whole run is bounded by an alarm. *)

let ( let* ) = Lwt.bind

(* A certificate authority, and a certificate it signs for localhost. *)
let tls_pair () =
  let get = function Ok x -> x | Error (`Msg m) -> failwith m in
  let dn cn =
    [
      X509.Distinguished_name.Relative_distinguished_name.singleton
        (CN (X509.Distinguished_name.Common_name.v cn));
    ]
  in
  let now = Unix.gettimeofday () in
  let time f = Option.get (Ptime.of_float_s f) in
  let valid_from = time (now -. 60.) and valid_until = time (now +. 3600.) in
  let ca_key = X509.Private_key.generate `P256 in
  let ca_dn = dn "gcloud test CA" in
  let ca =
    get
      (Result.map_error
         (fun _ -> `Msg "signing the CA")
         (X509.Signing_request.sign
            (get (X509.Signing_request.create ca_dn ca_key))
            ~valid_from ~valid_until
            ~extensions:
              X509.Extension.(
                add Basic_constraints
                  (true, (true, None))
                  (singleton Key_usage (true, [ `Key_cert_sign ])))
            ca_key ca_dn))
  in
  let key = X509.Private_key.generate `P256 in
  let cert =
    get
      (Result.map_error
         (fun _ -> `Msg "signing the certificate")
         (X509.Signing_request.sign
            (get (X509.Signing_request.create (dn "localhost") key))
            ~valid_from ~valid_until
            ~extensions:
              X509.Extension.(
                add Subject_alt_name
                  (false, X509.General_name.(singleton DNS [ "localhost" ]))
                  (singleton Ext_key_usage (false, [ `Server_auth ])))
            ca_key ca_dn))
  in
  let server =
    get
      (Tls.Config.server
         ~certificates:(`Single ([ cert ], key))
         ~alpn_protocols:[ "http/1.1" ] ())
  in
  let authenticator =
    X509.Authenticator.chain_of_trust
      ~time:(fun () -> Ptime.of_float_s (Unix.gettimeofday ()))
      [ ca ]
  in
  (server, authenticator)

(* Every message, its source's name and its text (at most 5000 kept: a
   few hundred are expected). *)
let messages = ref []

let reporter =
  {
    Logs.report =
      (fun src _level ~over k msgf ->
        msgf (fun ?header:_ ?tags:_ fmt ->
            Format.kasprintf
              (fun s ->
                if List.length !messages < 5000 then
                  messages := (Logs.Src.name src, s) :: !messages;
                over ();
                k ())
              fmt));
  }

let contains s sub =
  let n = String.length sub in
  let rec go i =
    i + n <= String.length s && (String.sub s i n = sub || go (i + 1))
  in
  n > 0 && go 0

let hex s =
  String.concat ""
    (List.map
       (fun c -> Printf.sprintf "%02x" (Char.code c))
       (List.of_seq (String.to_seq s)))

(* The bytes of a hex dump's lines ("000010  4854 5450 ...  HTTP..."), as
   hexadecimal digits, the lines joined: a string split across lines is
   found whole. *)
let dumped s =
  let b = Buffer.create 256 in
  List.iter
    (fun line ->
      let n = String.length line in
      let is_hex c = (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') in
      if n > 8 && String.for_all is_hex (String.sub line 0 6) && line.[6] = ' '
      then
        String.iter
          (fun c -> if is_hex c then Buffer.add_char b c)
          (String.sub line 8 (min 40 (n - 8))))
    (String.split_on_char '\n' s);
  Buffer.contents b

let found s sub = contains s sub || contains (dumped s) (hex sub)

(* The tags of tls.tracing's dumps of secrets. *)
let secret_tags = [ "master-secret"; "hs secret"; "hs ctx with sec"; "crypto " ]

let is_secret_dump s =
  List.exists (fun t -> String.starts_with ~prefix:t s) secret_tags

let report name =
  let all = !messages in
  let tracing = List.filter (fun (src, _) -> src = "tls.tracing") all in
  let count what = function
    | 0 -> Printf.printf "  %s: in no message\n" what
    | _ -> Printf.printf "  %s: in some messages\n" what
  in
  Printf.printf "%s:\n" name;
  Printf.printf "  tls.tracing: %s\n"
    (if tracing = [] then "no message" else "some messages");
  List.iter
    (fun (what, sub) ->
      count what (List.length (List.filter (fun (_, s) -> found s sub) all)))
    [
      ("access token", Logs_check.token);
      ("Authorization header", "uthorization");
      ("request body", Logs_check.request_marker);
      ("response body", Logs_check.response_marker);
    ];
  count "TLS secrets (master-secret, ...)"
    (List.length (List.filter (fun (_, s) -> is_secret_dump s) all))

let json =
  Printf.sprintf {|{"name":"projects/p/topics/t","labels":{"k":"%s"}}|}
    Logs_check.response_marker

let scenario ~server_tls ~authenticator name ~quiet =
  messages := [];
  let server =
    Httpd_lwt.create ~tls:server_tls
      ~on_error:(fun _ _ _ -> ())
      (fun req ->
        let* _ = Httpd_lwt.Body.to_string req.Httpd_lwt.body in
        Lwt.return
          (Httpd_lwt.response
             ~headers:[ ("content-type", "application/json") ]
             200 (String json)))
  in
  let sock = Lwt_unix.socket ~cloexec:true Unix.PF_INET Unix.SOCK_STREAM 0 in
  Lwt_unix.setsockopt sock Unix.SO_REUSEADDR true;
  Lwt_main.run
    (let* () =
       Lwt_unix.bind sock (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
     in
     Lwt_unix.listen sock 16;
     let port =
       match Lwt_unix.getsockname sock with
       | Unix.ADDR_INET (_, p) -> p
       | _ -> assert false
     in
     let listening = Httpd_lwt.listen server sock in
     (* A new client each time, so that each scenario has its handshake. *)
     let http =
       Httpc_lwt.create ~tls:(Ocaml_tls authenticator)
         ~config:
           {
             Httpc.Client.default_config with
             protocols = [ `Http1 ];
             proxy = No_proxy;
           }
         ()
     in
     Openapi_lwt_navette.set_client http;
     let c =
       Gcloud_lwt.Client.make
         ~base_url:(Printf.sprintf "https://localhost:%d/" port)
         ~timeout:10. ~retry:Gcloud_runtime.Retry.none
         (Gcloud_runtime.Bearer Logs_check.token)
     in
     Logs.set_reporter reporter;
     Logs.set_level (Some Logs.Debug);
     if quiet then Gcloud_runtime.quiet_tls_tracing ();
     let* r =
       Lwt.catch
         (fun () ->
           let* _ = Gcloud_lwt.run c Logs_check.get in
           let* _ = Gcloud_lwt.run c Logs_check.post in
           Lwt.return "both requests answered")
         (fun e -> Lwt.return ("failed: " ^ Printexc.to_string e))
     in
     Logs.set_level None;
     Logs.set_reporter Logs.nop_reporter;
     Httpc_lwt.close http;
     Httpd_lwt.close server;
     let* () = listening in
     let* () = Lwt_unix.close sock in
     print_endline (name ^ ": " ^ r);
     Lwt.return ());
  report name

let () =
  ignore (Unix.alarm 60);
  Httpd_lwt.seed_rng ();
  let server_tls, authenticator = tls_pair () in
  scenario ~server_tls ~authenticator "Logs at Debug" ~quiet:false;
  scenario ~server_tls ~authenticator
    "Logs at Debug, then Gcloud_runtime.quiet_tls_tracing" ~quiet:true;
  (* Idempotent; and a level above Debug is left as it is. *)
  Gcloud_runtime.quiet_tls_tracing ();
  Logs.set_level (Some Logs.Warning);
  Gcloud_runtime.quiet_tls_tracing ();
  List.iter
    (fun src ->
      if Logs.Src.name src = "tls.tracing" then
        Printf.printf "tls.tracing at Warning, then quiet_tls_tracing: %s\n"
          (Logs.level_to_string (Logs.Src.level src)))
    (Logs.Src.list ())
