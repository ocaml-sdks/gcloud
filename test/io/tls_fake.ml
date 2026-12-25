(* A local HTTPS server for one test: HTTP/1.1 over ocaml-tls's engine,
   driven by hand, on an ephemeral port of 127.0.0.1, in a thread of its
   own, so that it serves Lwt, Eio and Async clients alike. Each
   connection gets one response, a JSON body, and is closed after it. The
   server never touches the level of tls.tracing: its engine logs whenever
   the source is at Debug. The thread stops on [stop], or after 60 s
   whatever happens. A certificate authority made by [create], and a
   certificate it signs for localhost: [authenticator] trusts it, and
   [ca_pem] is it in PEM, for a client that reads a file. *)

type t = {
  port : int;
  stopping : bool Atomic.t;
  thread : Thread.t;
  authenticator : X509.Authenticator.t;
  ca : X509.Certificate.t;
}

let get = function Ok x -> x | Error (`Msg m) -> failwith ("Tls_fake: " ^ m)

let dn cn =
  [
    X509.Distinguished_name.Relative_distinguished_name.singleton
      (CN (X509.Distinguished_name.Common_name.v cn));
  ]

let ensure_rng () =
  match Mirage_crypto_rng.generate 1 with
  | _ -> ()
  | exception _ -> Mirage_crypto_rng_unix.use_default ()

let tls_pair () =
  ensure_rng ();
  let now = Unix.gettimeofday () in
  let time f = Option.get (Ptime.of_float_s f) in
  let valid_from = time (now -. 60.) and valid_until = time (now +. 3600.) in
  let ca_key = X509.Private_key.generate `P256 in
  let ca_dn = dn "gcloud test CA" in
  let signed what r = match r with Ok c -> c | Error _ -> failwith what in
  let ca =
    signed "Tls_fake: signing the CA"
      (X509.Signing_request.sign
         (get (X509.Signing_request.create ca_dn ca_key))
         ~valid_from ~valid_until
         ~extensions:
           X509.Extension.(
             add Basic_constraints
               (true, (true, None))
               (singleton Key_usage (true, [ `Key_cert_sign ])))
         ca_key ca_dn)
  in
  let key = X509.Private_key.generate `P256 in
  let cert =
    signed "Tls_fake: signing the certificate"
      (X509.Signing_request.sign
         (get (X509.Signing_request.create (dn "localhost") key))
         ~valid_from ~valid_until
         ~extensions:
           X509.Extension.(
             add Subject_alt_name
               (false, X509.General_name.(singleton DNS [ "localhost" ]))
               (singleton Ext_key_usage (false, [ `Server_auth ])))
         ca_key ca_dn)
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
  (server, authenticator, ca)

let rec write_all fd s off =
  if off < String.length s then
    let n = Unix.write_substring fd s off (String.length s - off) in
    write_all fd s (off + n)

let index_of s sub =
  let n = String.length sub in
  let rec go i =
    if i + n > String.length s then None
    else if String.sub s i n = sub then Some i
    else go (i + 1)
  in
  go 0

(* The length of a complete request in [s], if it is complete. *)
let complete s =
  match index_of s "\r\n\r\n" with
  | None -> None
  | Some i ->
      let head = String.lowercase_ascii (String.sub s 0 i) in
      let length =
        List.fold_left
          (fun acc line ->
            match String.index_opt line ':' with
            | Some j when String.trim (String.sub line 0 j) = "content-length"
              ->
                int_of_string
                  (String.trim
                     (String.sub line (j + 1) (String.length line - j - 1)))
            | _ -> acc)
          0
          (String.split_on_char '\n' head)
      in
      if String.length s >= i + 4 + length then Some (i + 4 + length) else None

(* One connection: the handshake, a request, the response, close_notify. *)
let serve config body stopping fd =
  let buf = Bytes.create 16384 in
  let plain = Buffer.create 1024 in
  let state = ref (Tls.Engine.server config) in
  let deadline = Unix.gettimeofday () +. 10. in
  let answered = ref false in
  (try
     while
       (not !answered)
       && (not (Atomic.get stopping))
       && Unix.gettimeofday () < deadline
     do
       let ready, _, _ = Unix.select [ fd ] [] [] 0.05 in
       if ready <> [] then
         match Unix.read fd buf 0 (Bytes.length buf) with
         | 0 -> answered := true
         | n -> (
             match Tls.Engine.handle_tls !state (Bytes.sub_string buf 0 n) with
             | Error (_, `Response alert) ->
                 write_all fd alert 0;
                 answered := true
             | Ok (st, _eof, `Response resp, `Data data) -> (
                 state := st;
                 Option.iter (fun r -> write_all fd r 0) resp;
                 Option.iter (Buffer.add_string plain) data;
                 match complete (Buffer.contents plain) with
                 | None -> ()
                 | Some _ -> (
                     let response =
                       Printf.sprintf
                         "HTTP/1.1 200 OK\r\n\
                          content-type: application/json\r\n\
                          content-length: %d\r\n\
                          connection: close\r\n\
                          \r\n\
                          %s"
                         (String.length body) body
                     in
                     answered := true;
                     match
                       Tls.Engine.send_application_data !state [ response ]
                     with
                     | Some (st, out) ->
                         let st, close = Tls.Engine.send_close_notify st in
                         state := st;
                         write_all fd (out ^ close) 0
                     | None -> ()))
             | exception _ -> answered := true)
     done
   with Unix.Unix_error _ -> ());
  try Unix.close fd with Unix.Unix_error _ -> ()

let create ~body () =
  let config, authenticator, ca = tls_pair () in
  let listen = Unix.socket ~cloexec:true Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listen Unix.SO_REUSEADDR true;
  Unix.bind listen (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listen 16;
  let port =
    match Unix.getsockname listen with
    | Unix.ADDR_INET (_, p) -> p
    | _ -> assert false
  in
  let stopping = Atomic.make false in
  let loop () =
    let until = Unix.gettimeofday () +. 60. in
    while (not (Atomic.get stopping)) && Unix.gettimeofday () < until do
      match Unix.select [ listen ] [] [] 0.05 with
      | [], _, _ -> ()
      | _ ->
          let fd, _ = Unix.accept ~cloexec:true listen in
          serve config body stopping fd
      | exception Unix.Unix_error (Unix.EINTR, _, _) -> ()
    done;
    Unix.close listen
  in
  { port; stopping; thread = Thread.create loop (); authenticator; ca }

let port t = t.port
let authenticator t = t.authenticator
let ca_pem t = X509.Certificate.encode_pem t.ca

let stop t =
  Atomic.set t.stopping true;
  Thread.join t.thread
