(* The consent flow's I/O, runner-independent and blocking: run it in a
   thread of its own under Lwt, Eio or Async (dev/notes/workspace.md). *)

module C = Gcloud_auth.Consent

(* getrandom(2), getentropy(3), BCryptGenRandom: the system's generator,
   as mirage-crypto-rng's Unix seeding (gcloud-auth-service-account). *)
let random n = Mirage_crypto_rng_unix.getrandom n

(* The listener *)

(* Who owns the socket: [Waiting], the thread in [wait], which closes it
   itself when [close] (from any thread) has made it [Closing]; otherwise
   [close]. Never closed under a thread using it (no EBADF, no number
   reused for another file meanwhile). *)
type state = Idle | Waiting | Closing | Closed
type listener = { fd : Unix.file_descr; port : int; state : state Atomic.t }

let listen () =
  let fd = Unix.socket ~cloexec:true Unix.PF_INET Unix.SOCK_STREAM 0 in
  match
    Unix.bind fd (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
    Unix.listen fd 8;
    Unix.set_nonblock fd;
    Unix.getsockname fd
  with
  | Unix.ADDR_INET (_, port) -> { fd; port; state = Atomic.make Idle }
  | Unix.ADDR_UNIX _ ->
      Unix.close fd;
      failwith "Gcloud_auth_consent.listen: not an inet socket"
  | exception e ->
      Unix.close fd;
      raise e

let port l = l.port
let close_fd fd = try Unix.close fd with Unix.Unix_error _ -> ()

let rec close l =
  match Atomic.get l.state with
  | Idle ->
      if Atomic.compare_and_set l.state Idle Closed then close_fd l.fd
      else close l
  | Waiting ->
      if not (Atomic.compare_and_set l.state Waiting Closing) then close l
  | Closing | Closed -> ()

let closed l =
  match Atomic.get l.state with
  | Closing | Closed -> true
  | Idle | Waiting -> false

let cancelled =
  Error
    (Gcloud_auth.No_credentials
       "consent: the listener was closed (the wait was cancelled)")

let is_loopback = function
  | Unix.ADDR_INET (a, _) ->
      String.starts_with ~prefix:"127." (Unix.string_of_inet_addr a)
  | Unix.ADDR_UNIX _ -> false

type conn = {
  cfd : Unix.file_descr;
  buf : Buffer.t;
  until : float;  (** Its read deadline. *)
}

(* No select(2), which cannot watch a descriptor numbered 1024 or more
   (FD_SETSIZE), nor poll(2), which OCaml's Unix lacks: nonblocking
   sockets tried in turn, and a pause when none had anything, from 1 ms
   after activity, doubled while idle, up to 50 ms (dev/notes/workspace.md,
   "The listener's loop"). *)
let min_pause = 0.001
let max_pause = 0.05

let pause d =
  if d > 0. then
    try Unix.sleepf d with Unix.Unix_error (Unix.EINTR, _, _) -> ()

(* The whole page, or as much as the peer takes within [timeout]: a
   browser that went away is not an error. Any error but EAGAIN and EINTR
   means the peer is gone (ECONNRESET, EPIPE: SIGPIPE is blocked in the
   thread that writes, [without_sigpipe]). *)
let send fd page ~timeout =
  let until = Unix.gettimeofday () +. timeout in
  let rec go off p =
    if off < String.length page then
      match Unix.write_substring fd page off (String.length page - off) with
      | n -> go (off + n) min_pause
      | exception Unix.Unix_error (Unix.EINTR, _, _) -> go off p
      | exception Unix.Unix_error ((Unix.EAGAIN | Unix.EWOULDBLOCK), _, _) ->
          let left = until -. Unix.gettimeofday () in
          if left > 0. then (
            pause (Float.min p left);
            go off (Float.min max_pause (2. *. p)))
      | exception Unix.Unix_error _ -> ()
  in
  go 0 min_pause

(* The head of a request, once its blank line has come: [`Too_large] if
   it is longer than Consent.max_request, even when complete. *)
let head b =
  let n = Buffer.length b in
  let rec go i =
    if i + 4 > n then if n > C.max_request then `Too_large else `Partial
    else if
      Buffer.nth b i = '\r'
      && Buffer.nth b (i + 1) = '\n'
      && Buffer.nth b (i + 2) = '\r'
      && Buffer.nth b (i + 3) = '\n'
    then if i > C.max_request then `Too_large else `Head (Buffer.sub b 0 i)
    else go (i + 1)
  in
  go 0

(* [f ()] in a thread of its own where SIGPIPE is blocked, the caller
   waiting for it. A write to a peer that went away fails with EPIPE and
   raises SIGPIPE for the writing thread (POSIX send(): "generated to the
   calling thread"): blocked there, it stays pending on that thread, and
   is discarded when the thread ends (Linux). The process's disposition
   is not touched: ignoring SIGPIPE while waiting changed it for every
   thread, and restoring it could undo another thread's change (review
   3, 10). Not a sigwait in the caller's thread instead: a SIGPIPE pending
   for the process, or one the runtime has recorded but not handled, can
   make it wait forever. *)
let without_sigpipe f =
  let result = ref None in
  let run () =
    (try ignore (Thread.sigmask Unix.SIG_BLOCK [ Sys.sigpipe ])
     with Invalid_argument _ | Unix.Unix_error _ -> ());
    result :=
      Some
        (match f () with
        | v -> Ok v
        | exception e -> Error (e, Printexc.get_raw_backtrace ()))
  in
  Thread.join (Thread.create run ());
  match !result with
  | Some (Ok v) -> v
  | Some (Error (e, bt)) -> Printexc.raise_with_backtrace e bt
  | None -> failwith "Gcloud_auth_consent.wait: its thread ended early"

let timed_out timeout =
  Error
    (Gcloud_auth.No_credentials
       (Printf.sprintf "consent: no redirect reached the listener within %gs"
          timeout))

let wait ?(timeout = 300.) ?(read_timeout = 10.) ?(max_connections = 8)
    ?(max_requests = 64) l session =
  if C.port session <> l.port then
    invalid_arg "Gcloud_auth_consent.wait: the session is for another port";
  if closed l then cancelled
  else if not (Atomic.compare_and_set l.state Idle Waiting) then
    if closed l then cancelled
    else invalid_arg "Gcloud_auth_consent.wait: already waiting"
  else
    let deadline = Unix.gettimeofday () +. timeout in
    let conns = ref [] and served = ref 0 in
    let drop c =
      close_fd c.cfd;
      conns := List.filter (fun x -> x != c) !conns
    in
    (* Every accepted connection is closed on every path (exceptions too:
     the [finally] below). *)
    let close_all () =
      List.iter (fun c -> close_fd c.cfd) !conns;
      conns := []
    in
    (* A complete head (or one too large): answered, then closed. The
     outcome stands whether or not the page could be sent (a redirect
     whose browser went away still gives its code). *)
    let answer c head =
      let outcome, page =
        match head with
        | Some h -> C.handle session h
        | None -> (C.Ignored, C.page_too_large)
      in
      send c.cfd page ~timeout:read_timeout;
      drop c;
      incr served;
      outcome
    in
    let accept now =
      match Unix.accept ~cloexec:true l.fd with
      | cfd, peer when is_loopback peer -> (
          match Unix.set_nonblock cfd with
          | () ->
              conns :=
                { cfd; buf = Buffer.create 1024; until = now +. read_timeout }
                :: !conns;
              true
          | exception Unix.Unix_error _ ->
              close_fd cfd;
              true)
      | cfd, _ ->
          close_fd cfd;
          true
      | exception Unix.Unix_error _ -> false
    in
    let chunk = Bytes.create 2048 in
    (* One read on a connection: [`Idle] (nothing yet), [`Busy] (bytes, a
     close, an error, a request answered), or the redirect's outcome. *)
    let read c =
      match Unix.read c.cfd chunk 0 2048 with
      | 0 ->
          drop c;
          `Busy
      | n -> (
          Buffer.add_subbytes c.buf chunk 0 n;
          match head c.buf with
          | `Head h -> (
              match answer c (Some h) with
              | C.Ignored -> `Busy
              | C.Code code -> `Done (Ok code)
              | C.Failed e -> `Done (Error e))
          | `Too_large ->
              ignore (answer c None);
              `Busy
          | `Partial -> `Busy)
      | exception
          Unix.Unix_error ((Unix.EAGAIN | Unix.EWOULDBLOCK | Unix.EINTR), _, _)
        ->
          `Idle
      | exception Unix.Unix_error _ ->
          drop c;
          `Busy
    in
    let rec loop p =
      let now = Unix.gettimeofday () in
      if Atomic.get l.state <> Waiting then cancelled
      else if now >= deadline then timed_out timeout
      else if !served >= max_requests then
        Error
          (Gcloud_auth.No_credentials
             (Printf.sprintf
                "consent: %d requests reached the listener, none the redirect"
                !served))
      else (
        List.iter (fun c -> if now >= c.until then drop c) !conns;
        let accepted = List.length !conns < max_connections && accept now in
        let rec read_all busy = function
          | [] -> `Next busy
          | c :: rest -> (
              match read c with
              | `Done r -> `Done r
              | `Busy -> read_all true rest
              | `Idle -> read_all busy rest)
        in
        match read_all accepted (List.rev !conns) with
        | `Done r -> r
        | `Next true -> loop min_pause
        | `Next false ->
            let wake =
              List.fold_left (fun m c -> Float.min m c.until) deadline !conns
            in
            pause (Float.min p (wake -. now));
            loop (Float.min max_pause (2. *. p)))
    in
    (* Back to [Idle], or, if [close] came meanwhile, closed here. *)
    let release () =
      if not (Atomic.compare_and_set l.state Waiting Idle) then (
        Atomic.set l.state Closed;
        close_fd l.fd)
    in
    Fun.protect ~finally:release (fun () ->
        without_sigpipe (fun () ->
            Fun.protect ~finally:close_all (fun () -> loop min_pause)))

let authorize ?timeout ?(random = random) ?listener ?login_hint ?prompt ?params
    ~show ~scopes client =
  let l = match listener with Some l -> l | None -> listen () in
  Fun.protect
    ~finally:(fun () -> close l)
    (fun () ->
      if closed l then cancelled
      else
        let session =
          C.start ~random ?login_hint ?prompt ?params ~port:l.port ~scopes
            client
        in
        show (C.url session);
        Result.map (fun code -> (session, code)) (wait ?timeout l session))

(* Files *)

let hex s =
  String.concat ""
    (List.init (String.length s) (fun i ->
         Printf.sprintf "%02x" (Char.code s.[i])))

let save path (u : Gcloud_auth.File.authorized_user) =
  let data = Gcloud_auth.File.authorized_user_to_string u in
  let dir = Filename.dirname path and base = Filename.basename path in
  let rec create n =
    let tmp =
      Filename.concat dir (Printf.sprintf ".%s.%s.tmp" base (hex (random 6)))
    in
    match
      Unix.openfile tmp
        [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_EXCL; Unix.O_CLOEXEC ]
        0o600
    with
    | fd -> Ok (tmp, fd)
    | exception Unix.Unix_error (Unix.EEXIST, _, _) when n < 10 -> create (n + 1)
    | exception Unix.Unix_error (e, _, _) ->
        Error (Printf.sprintf "%s: %s" dir (Unix.error_message e))
  in
  match create 0 with
  | Error _ as e -> e
  | Ok (tmp, fd) -> (
      match
        Fun.protect
          ~finally:(fun () -> close_fd fd)
          (fun () ->
            (* Exactly 0600, whatever the umask. *)
            (try Unix.fchmod fd 0o600
             with Unix.Unix_error (Unix.ENOSYS, _, _) -> ());
            let rec write off =
              if off < String.length data then
                write
                  (off
                  + Unix.write_substring fd data off (String.length data - off)
                  )
            in
            write 0;
            try Unix.fsync fd with Unix.Unix_error (Unix.EINVAL, _, _) -> ());
        Unix.rename tmp path
      with
      | () -> Ok ()
      | exception Unix.Unix_error (e, _, _) ->
          (try Unix.unlink tmp with Unix.Unix_error _ -> ());
          Error (Printf.sprintf "%s: %s" path (Unix.error_message e)))

(* A credential file is a few hundred bytes. *)
let max_file = 65536

(* The file's bytes: a regular file of [max_file] bytes at most (not a
   directory, a FIFO, whose opening does not wait for a writer, or a
   device); every error an [Error]. *)
let read_small path =
  let err m = Error (path ^ ": " ^ m) in
  match
    Unix.openfile path [ Unix.O_RDONLY; Unix.O_NONBLOCK; Unix.O_CLOEXEC ] 0
  with
  | exception Unix.Unix_error (e, _, _) -> err (Unix.error_message e)
  | fd ->
      Fun.protect
        ~finally:(fun () -> close_fd fd)
        (fun () ->
          match Unix.fstat fd with
          | exception Unix.Unix_error (e, _, _) -> err (Unix.error_message e)
          | { Unix.st_kind = Unix.S_REG; st_size; _ } when st_size > max_file ->
              err (Printf.sprintf "larger than %d bytes" max_file)
          | { Unix.st_kind = Unix.S_REG; _ } -> (
              let b = Bytes.create (max_file + 1) in
              let rec go off =
                if off > max_file then Ok off
                else
                  match Unix.read fd b off (max_file + 1 - off) with
                  | 0 -> Ok off
                  | n -> go (off + n)
                  | exception Unix.Unix_error (Unix.EINTR, _, _) -> go off
                  | exception Unix.Unix_error (e, _, _) ->
                      Error (Unix.error_message e)
              in
              match go 0 with
              | Error m -> err m
              | Ok n when n > max_file ->
                  err (Printf.sprintf "larger than %d bytes" max_file)
              | Ok n -> Ok (Bytes.sub_string b 0 n))
          | _ -> err "not a regular file")

let load path =
  match read_small path with
  | Error _ as e -> e
  | Ok s -> (
      match Gcloud_auth.File.of_string s with
      | Ok (Gcloud_auth.File.Authorized_user u) -> Ok u
      | Ok f ->
          Error
            (path ^ ": a " ^ Gcloud_auth.File.kind f
           ^ " file, not authorized_user")
      | Error m -> Error (path ^ ": " ^ m))

(* Browsers *)

(* A regular file this process may execute (not a directory or a file
   without the permission: the search goes on, as a shell's). *)
let executable f =
  match Unix.stat f with
  | { Unix.st_kind = Unix.S_REG; _ } -> (
      match Unix.access f [ Unix.X_OK ] with
      | () -> true
      | exception Unix.Unix_error _ -> false)
  | _ -> false
  | exception Unix.Unix_error _ -> false

(* A command still running when open_browser returns is reaped when it
   exits, by a thread waiting for it (no zombie left; ECHILD if the
   program reaps its children itself). *)
let reap_later pid =
  let rec go () =
    match Unix.waitpid [] pid with
    | _ -> ()
    | exception Unix.Unix_error (Unix.EINTR, _, _) -> go ()
    | exception Unix.Unix_error _ -> ()
  in
  ignore (Thread.create go ())

let in_path prog =
  match Sys.getenv_opt "PATH" with
  | None -> None
  | Some p ->
      List.find_map
        (fun d ->
          let f = Filename.concat d prog in
          if d <> "" && executable f then Some f else None)
        (String.split_on_char ':' p)

let open_browser url =
  if not (String.starts_with ~prefix:(C.authorization_endpoint ^ "?") url) then
    Error
      "Gcloud_auth_consent.open_browser: not an authorization URL of Google's"
  else if String.exists (fun c -> c <= ' ' || c > '~') url then
    Error "Gcloud_auth_consent.open_browser: not a URL"
  else
    match
      if Sys.os_type <> "Unix" then None
      else
        match in_path "xdg-open" with
        | Some p -> Some p
        | None -> in_path "open"
    with
    | None -> Error "no xdg-open or open: open the URL yourself"
    | Some prog -> (
        let null =
          Unix.openfile "/dev/null" [ Unix.O_RDWR; Unix.O_CLOEXEC ] 0
        in
        match
          Fun.protect
            ~finally:(fun () -> close_fd null)
            (fun () -> Unix.create_process prog [| prog; url |] null null null)
        with
        | exception Unix.Unix_error (e, _, _) ->
            Error (prog ^ ": " ^ Unix.error_message e)
        | pid ->
            (* xdg-open returns at once when a browser is running, but may
               run one in the foreground: 2 s at most, then the listener
               must be served (the command is left running, and reaped
               when it exits). *)
            let rec poll n =
              match Unix.waitpid [ Unix.WNOHANG ] pid with
              | 0, _ when n = 0 ->
                  reap_later pid;
                  Ok ()
              | 0, _ ->
                  Unix.sleepf 0.05;
                  poll (n - 1)
              | _, Unix.WEXITED 0 -> Ok ()
              | _, Unix.WEXITED n ->
                  Error (Printf.sprintf "%s exited with %d" prog n)
              | _, _ -> Error (prog ^ " was killed")
              | exception Unix.Unix_error (Unix.EINTR, _, _) -> poll n
              | exception Unix.Unix_error (e, _, _) ->
                  Error (prog ^ ": " ^ Unix.error_message e)
            in
            poll 40)
