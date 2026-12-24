(* The client, written once over a runner: channels (connections opened,
   reopened, drained), calls (deadlines, cancellation, transparent retries)
   and typed calls. *)

module type RUNNER = sig
  type 'a io

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val wait : (('a -> unit) -> unit -> unit) -> 'a io
  val now : unit -> float

  type scope

  val spawn : scope -> (unit -> unit io) -> unit
  val timer : scope -> float -> (unit -> unit) -> unit -> unit

  type socket

  val connect : scope -> host:string -> port:int -> socket io
  val read : socket -> Bigstringaf.t -> off:int -> len:int -> int io
  val write : socket -> string list -> unit io
  val close : socket -> unit
end

type transport = Tls of Tls_config.t | Plain

type config = {
  connection : Connection.config;
  keepalive : Keepalive.config option;
  backoff : Backoff.config;
  connect_timeout : float;
  transparent_retries : int;
  replay_limit : int;
  api_client : string list;
}

type event =
  | Connected of { connection : int }
  | Connect_failed of { connection : int; error : string; retry_in : float }
  | Goaway of {
      connection : int;
      last_stream : int;
      code : int;
      debug : string;
    }
  | Closed of { connection : int; error : string option }
  | Ping_sent of { connection : int }
  | Ping_acked of { connection : int; rtt : float }

let default_config =
  {
    connection = Connection.default_config;
    keepalive = Some Keepalive.default_config;
    backoff = Backoff.default_config;
    connect_timeout = 20.;
    transparent_retries = 2;
    replay_limit = 1024 * 1024;
    api_client = [];
  }

module type S = sig
  type 'a io
  type scope

  type credentials =
    ?rejected:(string * string) list -> unit -> (string * string) list io

  module Channel : sig
    type t

    val create :
      ?config:config ->
      ?port:int ->
      ?transport:transport ->
      ?credentials:credentials ->
      ?on_event:(event -> unit) ->
      scope ->
      string ->
      t

    val host : t -> string
    val shutdown : ?grace:float -> t -> unit io
    val connections_opened : t -> int
    val connection : t -> Connection.t option
    val connections : t -> Connection.t list
    val last_error : t -> string option
  end

  module Call : sig
    type t

    val start :
      ?timeout:float ->
      ?metadata:Metadata.t ->
      ?request_params:(string * string) list ->
      ?max_receive:int ->
      ?max_queued:int ->
      ?wait_for_ready:bool ->
      Channel.t ->
      string ->
      t io

    val send : t -> string -> unit io
    val close_send : t -> unit io

    val next :
      ?timeout:float ->
      t ->
      [ `Message of string | `End of Status.t | `Timeout ] io

    val recv : t -> string option io
    val status : t -> Status.t io
    val response_metadata : t -> Metadata.t io
    val trailing_metadata : t -> Metadata.t option
    val cancel : t -> unit
    val final : t -> Status.t option
    val current : t -> Connection.call
    val retries : t -> int
  end

  type ('req, 'resp) stream

  val unary :
    ?timeout:float ->
    ?metadata:Metadata.t ->
    ?request_params:(string * string) list ->
    ?max_receive:int ->
    ?wait_for_ready:bool ->
    Channel.t ->
    ('req, 'resp, Method.unary) Method.t ->
    'req ->
    'resp io

  val server_streaming :
    ?timeout:float ->
    ?metadata:Metadata.t ->
    ?request_params:(string * string) list ->
    ?max_receive:int ->
    ?max_queued:int ->
    ?wait_for_ready:bool ->
    Channel.t ->
    ('req, 'resp, Method.server_streaming) Method.t ->
    'req ->
    ('req, 'resp) stream io

  val client_streaming :
    ?timeout:float ->
    ?metadata:Metadata.t ->
    ?request_params:(string * string) list ->
    ?max_receive:int ->
    ?wait_for_ready:bool ->
    Channel.t ->
    ('req, 'resp, Method.client_streaming) Method.t ->
    ('req, 'resp) stream io

  val bidi_streaming :
    ?timeout:float ->
    ?metadata:Metadata.t ->
    ?request_params:(string * string) list ->
    ?max_receive:int ->
    ?max_queued:int ->
    ?wait_for_ready:bool ->
    Channel.t ->
    ('req, 'resp, Method.bidi_streaming) Method.t ->
    ('req, 'resp) stream io

  module Stream : sig
    val send : ('req, _) stream -> 'req -> unit io
    val close_send : _ stream -> unit io
    val recv : (_, 'resp) stream -> 'resp option io

    val next :
      ?timeout:float ->
      (_, 'resp) stream ->
      [ `Message of 'resp | `End of Status.t | `Timeout ] io

    val finish : (_, 'resp) stream -> 'resp io
    val status : _ stream -> Status.t io
    val response_metadata : _ stream -> Metadata.t io
    val cancel : _ stream -> unit
    val call : _ stream -> Call.t
  end
end

module Make (R : RUNNER) = struct
  type 'a io = 'a R.io
  type scope = R.scope

  type credentials =
    ?rejected:(string * string) list -> unit -> (string * string) list io

  let ( let* ) = R.bind
  let return = R.return

  let local ?refused code message =
    Status.make ~origin:Client ?refused ~message code

  let fail_status s = R.fail (Gcloud_runtime.Error (Status.to_error s))

  (* [register k] registers [k] with one or more sources and returns what
     unregisters them; the first value given to [k] is the result, and the
     sources are then unregistered. If the wait is cancelled (Lwt, Eio), they
     are unregistered and [on_cancel] runs. *)
  let wait ?(on_cancel = ignore) register =
    R.wait (fun k ->
        let fired = ref false in
        let cleanup = ref ignore in
        let k v =
          if not !fired then (
            fired := true;
            !cleanup ();
            k v)
        in
        let c = register k in
        if !fired then c () else cleanup := c;
        fun () ->
          if not !fired then (
            fired := true;
            c ();
            on_cancel ()))

  (* {1 Channels} *)

  type conn = {
    id : int; (* the attempt's number, from 1 *)
    c : Connection.t;
    sock : R.socket;
    mutable ready : bool;
    mutable loops : int;
    mutable sock_closed : bool;
    mutable keepalive_cancel : unit -> unit;
    mutable ka : Keepalive.t option;
    mutable goaways : int; (* GOAWAY frames reported *)
  }

  type state =
    | Idle
    | Connecting
    | Ready of conn
    | Failed of { until : float; error : string }

  type channel = {
    host : string;
    port : int;
    transport : transport;
    config : config;
    scope : R.scope;
    credentials : credentials option;
    mutable state : state;
    backoff : Backoff.t;
    rng : Random.State.t;
    mutable shut : bool;
    mutable conns : conn list;
    change : Waiters.t;
    mutable opened : int;
    mutable last_error : string option;
    on_event : event -> unit;
  }

  let changed ch = Waiters.wake ch.change
  let report ch e = try ch.on_event e with _ -> ()

  let close_sock e =
    if not e.sock_closed then (
      e.sock_closed <- true;
      e.keepalive_cancel ();
      R.close e.sock)

  let loop_ended ch e =
    e.loops <- e.loops - 1;
    if e.loops = 0 then (
      close_sock e;
      ch.conns <- List.filter (fun x -> x != e) ch.conns;
      if e.ready then
        report ch (Closed { connection = e.id; error = Connection.failure e.c });
      changed ch)

  let read_loop e =
    let rec loop () =
      match Connection.next_read e.c with
      | `Close -> return ()
      | `Read (buf, off, len) ->
          let* n =
            R.catch
              (fun () -> R.read e.sock buf ~off ~len)
              (fun exn ->
                Connection.read_failed e.c (Printexc.to_string exn);
                return (-1))
          in
          if n >= 0 then (
            Connection.read_done e.c n;
            Option.iter (fun ka -> Keepalive.activity ka ~now:(R.now ())) e.ka);
          loop ()
    in
    R.catch loop (fun exn ->
        Connection.abort e.c ("read loop: " ^ Printexc.to_string exn);
        return ())

  let write_loop e =
    let rec loop () =
      match Connection.next_write e.c with
      | `Close -> return ()
      | `Write strings ->
          let* () =
            R.catch
              (fun () ->
                let* () = R.write e.sock strings in
                Connection.write_done e.c;
                return ())
              (fun exn ->
                Connection.write_failed e.c (Printexc.to_string exn);
                return ())
          in
          loop ()
      | `Yield ->
          let* () =
            wait (fun k ->
                Connection.on_writable e.c k;
                ignore)
          in
          loop ()
    in
    R.catch loop (fun exn ->
        Connection.abort e.c ("write loop: " ^ Printexc.to_string exn);
        return ())

  let rec schedule_keepalive ch e ka =
    let delay = Float.max 0. (Keepalive.next_deadline ka -. R.now ()) in
    e.keepalive_cancel <-
      R.timer ch.scope delay (fun () ->
          if not (Connection.is_closed e.c) then (
            (match
               Keepalive.tick ka ~now:(R.now ()) ~calls:(Connection.active e.c)
             with
            | `Ping ->
                let sent = R.now () in
                report ch (Ping_sent { connection = e.id });
                Connection.ping e.c (fun ok ->
                    if ok then (
                      let now = R.now () in
                      Keepalive.acked ka ~now;
                      report ch
                        (Ping_acked { connection = e.id; rtt = now -. sent })))
            | `Dead ->
                Connection.abort e.c
                  (Printf.sprintf
                     "keepalive: no PING acknowledgement within %g s"
                     (match ch.config.keepalive with
                     | Some k -> k.timeout
                     | None -> 0.));
                close_sock e
            | `Nothing -> ());
            if not (Connection.is_closed e.c) then schedule_keepalive ch e ka))

  let failed ch ~connection error =
    let delay =
      Backoff.failed ch.backoff ~random:(Random.State.float ch.rng 1.)
    in
    ch.last_error <- Some error;
    ch.state <- Failed { until = R.now () +. delay; error };
    report ch (Connect_failed { connection; error; retry_in = delay });
    changed ch

  let connect ch =
    ch.state <- Connecting;
    ch.opened <- ch.opened + 1;
    let id = ch.opened in
    let failed = failed ~connection:id in
    let settled = ref false in
    let made = ref None in
    let settle f =
      if not !settled then (
        settled := true;
        f ())
    in
    let cancel_timeout =
      R.timer ch.scope ch.config.connect_timeout (fun () ->
          settle (fun () ->
              failed ch
                (Printf.sprintf "no connection within %g s"
                   ch.config.connect_timeout);
              (* A connection whose handshake did not end in time. *)
              Option.iter
                (fun e ->
                  Connection.abort e.c "connection timed out";
                  close_sock e)
                !made))
    in
    let tls =
      match ch.transport with
      | Plain -> Ok None
      | Tls t -> Result.map Option.some (Tls_config.client t ~host:ch.host)
    in
    match tls with
    | Error m ->
        cancel_timeout ();
        settle (fun () -> failed ch m)
    | Ok tls ->
        R.spawn ch.scope (fun () ->
            R.catch
              (fun () ->
                let* sock = R.connect ch.scope ~host:ch.host ~port:ch.port in
                if !settled then (
                  R.close sock;
                  return ())
                else
                  let c =
                    Connection.create ~config:ch.config.connection ?tls
                      ~authority:ch.host ()
                  in
                  let e =
                    {
                      id;
                      c;
                      sock;
                      ready = false;
                      loops = 2;
                      sock_closed = false;
                      keepalive_cancel = ignore;
                      ka = None;
                      goaways = 0;
                    }
                  in
                  made := Some e;
                  ch.conns <- e :: ch.conns;
                  Connection.set_on_change c (fun () ->
                      if (not e.ready) && Connection.is_ready c then (
                        e.ready <- true;
                        settle (fun () ->
                            cancel_timeout ();
                            Backoff.succeeded ch.backoff;
                            ch.last_error <- None;
                            ch.state <- Ready e;
                            report ch (Connected { connection = id });
                            match ch.config.keepalive with
                            | Some k ->
                                let ka = Keepalive.create k ~now:(R.now ()) in
                                e.ka <- Some ka;
                                schedule_keepalive ch e ka
                            | None -> ()));
                      if
                        (not e.ready)
                        && (Connection.failure c <> None
                           || Connection.is_closed c)
                      then
                        settle (fun () ->
                            cancel_timeout ();
                            failed ch
                              (Option.value (Connection.failure c)
                                 ~default:
                                   "connection closed before it was ready"));
                      (* Called after each GOAWAY frame: each is reported. *)
                      if e.goaways < Connection.goaways c then (
                        e.goaways <- Connection.goaways c;
                        match Connection.goaway c with
                        | Some (last_stream, code) ->
                            report ch
                              (Goaway
                                 {
                                   connection = id;
                                   last_stream;
                                   code;
                                   debug =
                                     Option.value ~default:""
                                       (Connection.goaway_debug c);
                                 })
                        | None -> ());
                      (match ch.state with
                      | Ready r
                        when r == e
                             && (Connection.is_going_away c
                               || Connection.is_closed c) ->
                          ch.state <- Idle
                      | _ -> ());
                      changed ch);
                  R.spawn ch.scope (fun () ->
                      let* () = read_loop e in
                      (* h2 writes its GOAWAY, then stops; if it does not
                         within 2 s, the socket is closed. *)
                      Connection.shutdown c;
                      let cancel =
                        R.timer ch.scope 2. (fun () -> close_sock e)
                      in
                      if e.loops = 1 then cancel ();
                      loop_ended ch e;
                      return ());
                  R.spawn ch.scope (fun () ->
                      let* () = write_loop e in
                      (* h2 has closed the connection: a pending read is
                         ended by closing the socket. *)
                      close_sock e;
                      loop_ended ch e;
                      return ());
                  return ())
              (fun exn ->
                settle (fun () ->
                    cancel_timeout ();
                    failed ch
                      (match exn with
                      | Failure m -> m
                      | Unix.Unix_error (err, f, _) ->
                          Printf.sprintf "%s: %s" f (Unix.error_message err)
                      | exn -> Printexc.to_string exn));
                return ()))

  (* Waits for a change of the channel (or the deadline). *)
  let wait_change ?on_cancel ch deadline =
    wait ?on_cancel (fun k ->
        let id = Waiters.add ch.change (fun () -> k `Changed) in
        let t =
          match deadline with
          | Some d ->
              R.timer ch.scope
                (Float.max 0. (d -. R.now ()))
                (fun () -> k `Deadline)
          | None -> ignore
        in
        fun () ->
          Waiters.remove ch.change id;
          t ())

  let rec get_connection ?on_cancel ~wait_for_ready ~deadline ch =
    let again = function
      | `Changed -> get_connection ?on_cancel ~wait_for_ready ~deadline ch
      | `Deadline ->
          R.return
            (Error
               (local Code.Deadline_exceeded
                  "deadline exceeded waiting for a connection"))
    in
    if ch.shut then
      R.return (Error (local Code.Unavailable "channel shut down"))
    else
      match ch.state with
      | Ready e when Connection.is_going_away e.c || Connection.is_closed e.c ->
          ch.state <- Idle;
          get_connection ?on_cancel ~wait_for_ready ~deadline ch
      | Ready e -> (
          match Connection.max_concurrent e.c with
          | Some m when Connection.active e.c >= m ->
              let* r = wait_change ?on_cancel ch deadline in
              again r
          | _ -> return (Ok e))
      | Idle ->
          connect ch;
          get_connection ?on_cancel ~wait_for_ready ~deadline ch
      | Connecting ->
          let* r = wait_change ?on_cancel ch deadline in
          again r
      | Failed { until; error } ->
          if R.now () >= until then (
            ch.state <- Idle;
            get_connection ?on_cancel ~wait_for_ready ~deadline ch)
          else if wait_for_ready then
            let* r =
              wait ?on_cancel (fun k ->
                  let t1 =
                    R.timer ch.scope (until -. R.now ()) (fun () -> k `Changed)
                  in
                  let t2 =
                    match deadline with
                    | Some d ->
                        R.timer ch.scope
                          (Float.max 0. (d -. R.now ()))
                          (fun () -> k `Deadline)
                    | None -> ignore
                  in
                  fun () ->
                    t1 ();
                    t2 ())
            in
            again r
          else
            return
              (Error
                 (local Code.Unavailable
                    (Printf.sprintf
                       "connection failed: %s (next attempt in %.1f s)" error
                       (until -. R.now ()))))

  module Channel = struct
    type t = channel

    let create ?(config = default_config) ?(port = 443) ?transport ?credentials
        ?(on_event = ignore) scope host =
      let transport =
        match transport with
        | Some t -> t
        | None -> (
            match Tls_config.system () with
            | Ok t -> Tls t
            | Error m -> invalid_arg ("Gcloud_grpc: " ^ m))
      in
      {
        host;
        port;
        transport;
        config;
        scope;
        credentials;
        state = Idle;
        backoff = Backoff.create config.backoff;
        rng = Random.State.make_self_init ();
        shut = false;
        conns = [];
        change = Waiters.create ();
        opened = 0;
        last_error = None;
        on_event;
      }

    let host ch = ch.host
    let connections_opened ch = ch.opened
    let last_error ch = ch.last_error
    let connection ch = match ch.state with Ready e -> Some e.c | _ -> None
    let connections ch = List.rev_map (fun e -> e.c) ch.conns

    let shutdown ?(grace = 5.) ch =
      ch.shut <- true;
      changed ch;
      List.iter (fun e -> Connection.drain e.c) ch.conns;
      let deadline = R.now () +. grace in
      let rec drained () =
        if List.for_all (fun e -> Connection.active e.c = 0) ch.conns then
          return ()
        else
          let* r = wait_change ch (Some deadline) in
          match r with `Changed -> drained () | `Deadline -> return ()
      in
      let* () = drained () in
      List.iter (fun e -> Connection.shutdown e.c) ch.conns;
      let deadline = R.now () +. 2. in
      let rec closed () =
        if ch.conns = [] then return ()
        else
          let* r = wait_change ch (Some deadline) in
          match r with
          | `Changed -> closed ()
          | `Deadline ->
              List.iter
                (fun e ->
                  Connection.abort e.c "channel shut down";
                  close_sock e)
                ch.conns;
              return ()
      in
      closed ()
  end

  (* {1 Calls} *)

  module Call = struct
    type t = {
      ch : channel;
      path : string;
      deadline : float option;
      metadata : Metadata.t;
      extra : (string * string) list;
      max_receive : int option;
      max_queued : int option;
      wait_for_ready : bool;
      mutable cur : Connection.call option;
      mutable replay : (string list * int) option;
          (* messages sent (newest first) and their bytes, while the call may
             be sent again: until a response arrives, within replay_limit *)
      mutable retries : int;
      mutable closed_send : bool;
      mutable cancelled : Status.t option;
      mutable creds : (string * string) list;
      mutable auth_retried : bool;
      mutable cancel_deadline : unit -> unit;
      mutable ended : bool;
    }

    let current c =
      match c.cur with
      | Some x -> x
      | None -> invalid_arg "Gcloud_grpc: call not started"

    let retries c = c.retries

    let final c =
      match c.cur with Some x -> Connection.final x | None -> c.cancelled

    let end_call c =
      if not c.ended then (
        c.ended <- true;
        c.cancel_deadline ())

    let cancel_with c status =
      if c.cancelled = None then (
        c.cancelled <- Some status;
        match c.cur with Some x -> Connection.cancel ~status x | None -> ());
      end_call c

    let cancel c =
      cancel_with c (local Code.Cancelled "cancelled by the client")

    let credentials c ?rejected () =
      match c.ch.credentials with None -> return [] | Some f -> f ?rejected ()

    (* Opens the call's stream on a connection, and sends what was sent
       before. *)
    let open_stream ?rejected c =
      let on_cancel () = cancel c in
      let* creds = credentials c ?rejected () in
      c.creds <- creds;
      let* conn =
        get_connection ~on_cancel ~wait_for_ready:c.wait_for_ready
          ~deadline:c.deadline c.ch
      in
      match (c.cancelled, conn) with
      | Some _, Ok _ -> return ()
      | Some _, Error _ -> return ()
      | None, Error s ->
          cancel_with c s;
          return ()
      | None, Ok e ->
          let timeout =
            Option.map (fun d -> Float.max 0. (d -. R.now ())) c.deadline
          in
          let x =
            Connection.start e.c ?timeout ~metadata:c.metadata ~extra:c.extra
              ~sensitive:creds ?max_receive:c.max_receive
              ?max_queued:c.max_queued c.path
          in
          c.cur <- Some x;
          (match c.replay with
          | Some (msgs, _) ->
              List.iter
                (fun m -> ignore (Connection.send x m ignore))
                (List.rev msgs)
          | None -> ());
          if c.closed_send then Connection.close_send x;
          return ()

    (* The call's status if it ended in a way that allows sending it again:
       refused by the server (not processed), or refused credentials. *)
    let retry_kind c =
      match (c.cancelled, c.replay, c.cur) with
      | None, Some _, Some x -> (
          match Connection.final x with
          | Some s
            when s.refused
                 && c.retries < c.ch.config.transparent_retries
                 && Connection.response_headers x = None ->
              Some `Refused
          | Some s
            when s.code = Code.Unauthenticated
                 && s.origin = Status.Server && (not c.auth_retried)
                 && c.ch.credentials <> None
                 && Connection.received x = 0
                 && Option.is_some c.replay ->
              Some `Unauthenticated
          | _ -> None)
      | _ -> None

    let rec settle c =
      match retry_kind c with
      | Some `Refused ->
          c.retries <- c.retries + 1;
          let* () = open_stream c in
          settle c
      | Some `Unauthenticated ->
          c.auth_retried <- true;
          let* () = open_stream ~rejected:c.creds c in
          settle c
      | None -> return ()

    let start ?timeout ?(metadata = Metadata.empty) ?request_params ?max_receive
        ?max_queued ?(wait_for_ready = false) ch path =
      let deadline = Option.map (fun t -> R.now () +. t) timeout in
      let extra =
        Google.api_client ~extra:ch.config.api_client ()
        ::
        (match request_params with
        | Some p -> [ Google.request_params p ]
        | None -> [])
      in
      let c =
        {
          ch;
          path;
          deadline;
          metadata;
          extra;
          max_receive;
          max_queued;
          wait_for_ready;
          cur = None;
          replay = Some ([], 0);
          retries = 0;
          closed_send = false;
          cancelled = None;
          creds = [];
          auth_retried = false;
          cancel_deadline = ignore;
          ended = false;
        }
      in
      (match deadline with
      | Some d ->
          c.cancel_deadline <-
            R.timer ch.scope
              (Float.max 0. (d -. R.now ()))
              (fun () ->
                cancel_with c (local Code.Deadline_exceeded "deadline exceeded"))
      | None -> ());
      let* () =
        R.catch
          (fun () -> open_stream c)
          (fun exn ->
            end_call c;
            R.fail exn)
      in
      match c.cur with
      | Some _ -> return c
      | None ->
          (* Cancelled, or no connection: the status is the call's. *)
          end_call c;
          fail_status (Option.get c.cancelled)

    let rec next ?timeout c =
      let* () = settle c in
      let x = current c in
      match Connection.next x with
      | `Message m ->
          c.replay <- None;
          return (`Message m)
      | `End s ->
          end_call c;
          return (`End s)
      | `Wait -> (
          let* r =
            wait
              ~on_cancel:(fun () -> cancel c)
              (fun k ->
                let id = Connection.on_readable x (fun () -> k `Ready) in
                let t =
                  match timeout with
                  | Some d -> R.timer c.ch.scope d (fun () -> k `Timeout)
                  | None -> ignore
                in
                fun () ->
                  Connection.remove_readable x id;
                  t ())
          in
          match r with `Ready -> next ?timeout c | `Timeout -> return `Timeout)

    let recv c =
      let* r = next c in
      match r with
      | `Message m -> return (Some m)
      | `End s when Status.is_ok s -> return None
      | `End s -> fail_status s
      | `Timeout -> assert false

    let rec status c =
      let* () = settle c in
      let x = current c in
      match Connection.final x with
      | Some s when retry_kind c = None -> return s
      | _ ->
          let* () =
            wait
              ~on_cancel:(fun () -> cancel c)
              (fun k ->
                let id = Connection.on_readable x (fun () -> k ()) in
                fun () -> Connection.remove_readable x id)
          in
          status c

    let rec response_metadata c =
      let* () = settle c in
      let x = current c in
      match (Connection.response_headers x, Connection.final x) with
      | Some (_, h), _ -> return (Metadata.of_headers h)
      | None, Some _ when retry_kind c = None -> return Metadata.empty
      | _ ->
          let* () =
            wait
              ~on_cancel:(fun () -> cancel c)
              (fun k ->
                let id = Connection.on_headers x (fun () -> k ()) in
                let id2 = Connection.on_readable x (fun () -> k ()) in
                fun () ->
                  Connection.remove_headers x id;
                  Connection.remove_readable x id2)
          in
          response_metadata c

    let trailing_metadata c =
      match c.cur with
      | Some x -> Option.map Metadata.of_headers (Connection.trailers x)
      | None -> None

    let remember c msg =
      match c.replay with
      | Some (l, n) ->
          let n = n + String.length msg in
          c.replay <-
            (if n > c.ch.config.replay_limit then None else Some (msg :: l, n))
      | None -> ()

    let ended_error c =
      match Connection.final (current c) with
      | Some s when not (Status.is_ok s) -> fail_status s
      | _ -> return ()

    let send c msg =
      if c.closed_send then invalid_arg "Gcloud_grpc: send after close_send";
      let* () = settle c in
      let x = current c in
      remember c msg;
      let result = ref `Closed in
      let* written =
        wait
          ~on_cancel:(fun () -> cancel c)
          (fun k ->
            result := Connection.send x msg k;
            if !result <> `Queued then k false;
            ignore)
      in
      if written then return ()
      else
        (* The stream closed before the message was written: if the call
           is sent again, the message is too. *)
        let* () = settle c in
        ended_error c

    let close_send c =
      if c.closed_send then return ()
      else (
        c.closed_send <- true;
        let* () = settle c in
        Connection.close_send (current c);
        return ())
  end

  (* {1 Typed calls} *)

  type ('req, 'resp) stream = {
    call : Call.t;
    encode : 'req -> string;
    decode : string -> ('resp, string) result;
  }

  let typed (type k) call (m : (_, _, k) Method.t) =
    { call; encode = Method.encode m; decode = Method.decode m }

  module Stream = struct
    let call s = s.call
    let send s v = Call.send s.call (s.encode v)
    let close_send s = Call.close_send s.call
    let cancel s = Call.cancel s.call
    let status s = Call.status s.call
    let response_metadata s = Call.response_metadata s.call

    let decoded s m =
      match s.decode m with
      | Ok v -> return v
      | Error e ->
          let st =
            local Code.Internal ("a response that does not decode: " ^ e)
          in
          Call.cancel_with s.call st;
          fail_status st

    let next ?timeout s =
      let* r = Call.next ?timeout s.call in
      match r with
      | `Message m ->
          let* v = decoded s m in
          return (`Message v)
      | (`End _ | `Timeout) as r -> return r

    let recv s =
      let* r = Call.recv s.call in
      match r with
      | Some m ->
          let* v = decoded s m in
          return (Some v)
      | None -> return None

    (* One response, then the status. *)
    let finish s =
      let* () = close_send s in
      let* r = recv s in
      match r with
      | None ->
          fail_status
            (Status.make ~origin:Response ~message:"no response message"
               Code.Unimplemented)
      | Some v ->
          let* st = status s in
          if Status.is_ok st then return v else fail_status st
  end

  let start_typed ?timeout ?metadata ?request_params ?max_receive ?max_queued
      ?wait_for_ready ch m =
    let* call =
      Call.start ?timeout ?metadata ?request_params ?max_receive ?max_queued
        ?wait_for_ready ch (Method.path m)
    in
    return (typed call m)

  let unary ?timeout ?metadata ?request_params ?max_receive ?wait_for_ready ch m
      req =
    let* s =
      start_typed ?timeout ?metadata ?request_params ?max_receive
        ?wait_for_ready ch m
    in
    let* () = Stream.send s req in
    Stream.finish s

  let server_streaming ?timeout ?metadata ?request_params ?max_receive
      ?max_queued ?wait_for_ready ch m req =
    let* s =
      start_typed ?timeout ?metadata ?request_params ?max_receive ?max_queued
        ?wait_for_ready ch m
    in
    let* () = Stream.send s req in
    let* () = Stream.close_send s in
    return s

  let client_streaming ?timeout ?metadata ?request_params ?max_receive
      ?wait_for_ready ch m =
    start_typed ?timeout ?metadata ?request_params ?max_receive ?wait_for_ready
      ch m

  let bidi_streaming ?timeout ?metadata ?request_params ?max_receive ?max_queued
      ?wait_for_ready ch m =
    start_typed ?timeout ?metadata ?request_params ?max_receive ?max_queued
      ?wait_for_ready ch m
end
