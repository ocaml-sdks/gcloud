(** The consent flow of installed applications, natively: randomness, the
    loopback listener, the credential file ({!Gcloud_auth.Consent} is the
    pure part; the code exchange is a runner's [Auth.exchange_code]).

    The listener is blocking and runner-independent: one copy of the code
    that faces the browser. With a runner, call it in a thread
    ([Lwt_preemptive.detach], [Eio_unix.run_in_systhread],
    [Async.In_thread.run]); it serves no one else meanwhile, and stops at
    its deadline. Then exchange the code with the runner:

    {[
      let* r =
        Lwt_preemptive.detach
          (fun () ->
            Gcloud_auth_consent.authorize ~show:print_endline ~scopes client)
          ()
      in
      match r with
      | Error e -> ...
      | Ok (session, code) -> Gcloud_lwt.Auth.exchange_code http session code
    ]} *)

val random : int -> string
(** [random n]: [n] bytes of the system's cryptographically secure
    generator ([getrandom(2)], [getentropy(3)] or [BCryptGenRandom], through
    [Mirage_crypto_rng_unix.getrandom], as [gcloud-auth-service-account]
    seeds its generator): what {!Gcloud_auth.Consent.start} takes. *)

(** {1 The loopback listener} *)

type listener
(** A TCP socket on [127.0.0.1], on a port chosen by the system, closed
    on [exec]. *)

val listen : unit -> listener
val port : listener -> int

val close : listener -> unit
(** Idempotent. *)

val wait :
  ?timeout:float ->
  ?read_timeout:float ->
  ?max_connections:int ->
  ?max_requests:int ->
  listener ->
  Gcloud_auth.Consent.session ->
  (Gcloud_auth.Consent.code, Gcloud_auth.error) result
(** Wait for the redirect of [session] (whose port is the listener's, else
    [Invalid_argument]): accept connections from loopback addresses only,
    at most [max_connections] (default 8) at once (browsers open idle
    ones), read each request's head (at most
    {!Gcloud_auth.Consent.max_request} bytes, within [read_timeout] seconds,
    default 10), answer it with the page {!Gcloud_auth.Consent.handle}
    gives and close it. Other requests (another path, host or method) are
    answered and ignored; the redirect ends the wait, with its code or its
    error. [No_credentials] after [timeout] seconds (default 300) or
    [max_requests] (default 64) requests. The wait runs in a thread of
    its own, which blocks [SIGPIPE] (a browser closing early: the write
    fails with [EPIPE], and the signal, generated for the writing thread,
    is discarded with it on Linux); the process's disposition of
    [SIGPIPE] is left as it is. The connections are closed when it
    returns; the listener is not. *)

val authorize :
  ?timeout:float ->
  ?random:(int -> string) ->
  ?login_hint:string ->
  ?prompt:string list ->
  ?params:(string * string) list ->
  show:(string -> unit) ->
  scopes:string list ->
  Gcloud_auth.Consent.client ->
  ( Gcloud_auth.Consent.session * Gcloud_auth.Consent.code,
    Gcloud_auth.error )
  result
(** {!listen}, {!Gcloud_auth.Consent.start} ([random] defaults to {!random}),
    [show] the authorization URL (print it, or {!open_browser} it: the
    caller's choice), {!wait}, {!close}. *)

(** {1 The credentials} *)

val save : string -> Gcloud_auth.File.authorized_user -> (unit, string) result
(** Write an [authorized_user] file ({!Gcloud_auth.File.authorized_user_to_string})
    readable and writable by its owner only (mode 0600): a new file
    created exclusively in the same directory (not following links),
    then renamed over [path], so that an existing file of another mode is
    replaced, never rewritten in place. Errors name the path, not the
    contents. *)

val load : string -> (Gcloud_auth.File.authorized_user, string) result
(** Read an [authorized_user] file (e.g. one {!save}d): a regular file of
    64 KiB at most (a directory, a FIFO, a device are refused, without
    waiting for a FIFO's writer). Other types are errors; every failure is
    an [Error] naming the path, never an exception.
    [Gcloud_auth.File.of_string] and the runners' [Auth.of_file] take any
    type. *)

(** {1 Browsers} *)

val open_browser : string -> (unit, string) result
(** Open an authorization URL ({!Gcloud_auth.Consent.url}; any other is
    refused) with [xdg-open], else [open] (macOS): the first of [PATH]
    that is a regular file this process may execute, given the URL as its
    only argument (no shell). Wait for that command 2 seconds at most (it
    may run the browser in the foreground: then it is left running, and
    a thread reaps it when it exits). [Error]
    elsewhere (Windows), or when the command fails: print the URL
    instead. Call it from [show], which {!authorize} calls before it
    listens for the redirect. *)
