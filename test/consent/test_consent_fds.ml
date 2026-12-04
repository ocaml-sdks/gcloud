(* The loopback listener in a process with more than 1024 open descriptors
   (review 3, 2): its socket and the connections it accepts are numbered
   above FD_SETSIZE, which select(2) cannot watch. Run by the dune rule
   with a soft limit of at least 2048 descriptors (raised there if the
   hard limit allows; the test is skipped otherwise). Bounded: 1100
   descriptors, the listener's deadlines, socket timeouts on the browser's
   side. *)

module A = Gcloud_auth
module C = Gcloud_auth.Consent
module L = Gcloud_auth_consent

let pp_error e = Format.asprintf "%a" A.pp_error e

let client () =
  match
    C.client_of_string
      ~getenv:(fun _ -> None)
      {|{"installed":{"client_id":"123-abc.apps.googleusercontent.com","client_secret":"GOCSPX-test-secret","auth_uri":"https://accounts.google.com/o/oauth2/auth","token_uri":"https://oauth2.googleapis.com/token","redirect_uris":["http://localhost"]}}|}
  with
  | Ok c -> c
  | Error e -> failwith (pp_error e)

(* On Unix a descriptor is its number. *)
let number (fd : Unix.file_descr) : int = Obj.magic fd

let connect port =
  let fd = Unix.socket ~cloexec:true Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt_float fd Unix.SO_RCVTIMEO 5.;
  Unix.setsockopt_float fd Unix.SO_SNDTIMEO 5.;
  Unix.connect fd (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
  fd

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
      let r = Buffer.contents b in
      match String.index_opt r '\r' with
      | Some i -> String.sub r 0 i
      | None -> r)

let state s =
  let q = List.nth (String.split_on_char '?' (C.url s)) 1 in
  List.find_map
    (fun kv ->
      match String.split_on_char '=' kv with
      | [ "state"; v ] -> Some v
      | _ -> None)
    (String.split_on_char '&' q)
  |> Option.get

let result = function Ok _ -> "a code" | Error e -> pp_error e

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let null = Unix.openfile "/dev/null" [ Unix.O_RDONLY; Unix.O_CLOEXEC ] 0 in
  let held = ref [] in
  (try
     while number null + List.length !held < 1100 do
       held := Unix.dup ~cloexec:true null :: !held
     done
   with Unix.Unix_error (e, _, _) ->
     Printf.eprintf "test_consent_fds: dup: %s\n" (Unix.error_message e);
     exit 2);
  let probe = Unix.dup null in
  Printf.printf "the next descriptor is above 1024: %b\n" (number probe > 1024);
  Unix.close probe;
  (* A browser: an idle preconnect, a request elsewhere, the redirect. *)
  let l = L.listen () in
  let port = L.port l in
  let s = C.start ~random:L.random ~port ~scopes:[ "openid" ] (client ()) in
  let log = ref [] in
  let browser () =
    let idle = connect port in
    let req target =
      Printf.sprintf "GET %s HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n" target port
    in
    let r1 = exchange port (req "/favicon.ico") in
    let r2 = exchange port (req ("/?state=" ^ state s ^ "&code=4/0Atest")) in
    Unix.close idle;
    log := [ ("favicon", r1); ("the redirect", r2) ]
  in
  let t = Thread.create browser () in
  let r =
    match L.wait ~timeout:20. l s with
    | r -> result r
    | exception e -> "raised " ^ Printexc.to_string e
  in
  Thread.join t;
  L.close l;
  List.iter (fun (k, v) -> Printf.printf "  %s: %s\n" k v) !log;
  Printf.printf "wait: %s\n" r;
  (* Nothing comes: the deadline. *)
  let l = L.listen () in
  let s =
    C.start ~random:L.random ~port:(L.port l) ~scopes:[ "openid" ] (client ())
  in
  let t0 = Unix.gettimeofday () in
  let r =
    match L.wait ~timeout:0.3 l s with
    | r -> result r
    | exception e -> "raised " ^ Printexc.to_string e
  in
  L.close l;
  Printf.printf "nothing: %s (within 2 s: %b)\n" r
    (let dt = Unix.gettimeofday () -. t0 in
     if Sys.getenv_opt "GCLOUD_TEST_TIMING" <> None then
       Printf.eprintf "timing nothing (fds): %.3f s (limit 2 s)\n%!" dt;
     dt < 2.);
  List.iter Unix.close !held;
  Unix.close null
