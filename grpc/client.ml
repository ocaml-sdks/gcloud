(* The client over httpc: a channel is an httpc client limited to HTTP/2
   and one connection; a call's attempt is one httpc request whose body
   streams the call's messages, and whose response is read while the
   call's queue has room, so that HTTP/2's flow control holds the server
   back. *)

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
end

module type HTTP = sig
  type 'a io
  type scope

  module H : Httpc.Client.S with type 'a io = 'a io

  val create :
    scope ->
    tls:Httpc.Client.tls ->
    on_event:(Httpc.Client.event -> unit) ->
    Httpc.Client.config ->
    H.t

  val cancellable :
    scope -> ((unit -> unit) -> unit) -> (unit -> 'a io) -> 'a io
end

type transport = Tls of Tls_config.t | Plain

type config = {
  window : int;
  max_receive : int;
  max_send : int;
  max_queued : int;
  user_agent : string;
  keepalive : Keepalive.config option;
  backoff : Backoff.config;
  connect_timeout : float;
  transparent_retries : int;
  replay_limit : int;
  api_client : string list;
}

let default_config =
  {
    window = 4 * 1024 * 1024;
    max_receive = 4 * 1024 * 1024;
    max_send = max_int;
    max_queued = 4 * 1024 * 1024;
    user_agent = Google.user_agent;
    keepalive = Some Keepalive.default_config;
    backoff = Backoff.default_config;
    connect_timeout = 20.;
    transparent_retries = 2;
    replay_limit = 1024 * 1024;
    api_client = [];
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

type connection_info = {
  number : int;
  calls : int;
  age : float;
  leaving : bool;
}

type stats = {
  opened : int;
  connect_failures : int;
  failures : int;
  goaways : int;
  requests : int;
  reused : int;
  busy_pings : int;
  idle_pings : int;
  unanswered_pings : int;
  check_pings : int;
}

type call_stats = { received : int; queued_bytes : int; reading : bool }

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
      ?allow_http:bool ->
      ?on_event:(event -> unit) ->
      scope ->
      string ->
      t

    val host : t -> string
    val shutdown : ?grace:float -> t -> unit io
    val connections_opened : t -> int
    val connections : t -> connection_info list
    val stats : t -> stats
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
    val stats : t -> call_stats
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

(* Credentials in clear only to this machine, unless the channel allows
   it, as for REST ([Gcloud_runtime.check_plain_http]). *)
let check_plain_credentials transport ~host ~credentials ~allow_http =
  match transport with
  | Plain
    when credentials && (not allow_http)
         && not (Gcloud_runtime.is_loopback host || host = "::1") ->
      invalid_arg
        (Printf.sprintf
           "Gcloud_grpc.Client.Channel.create: credentials would go to %s over \
            plain http (a channel allows it with ~allow_http:true)"
           host)
  | _ -> ()

(* Callbacks waiting for an event, each removable. *)
module Waiters = struct
  type t = { mutable next : int; mutable waiting : (int * (unit -> unit)) list }

  let create () = { next = 0; waiting = [] }

  let add t k =
    let id = t.next in
    t.next <- id + 1;
    t.waiting <- (id, k) :: t.waiting;
    id

  let remove t id = t.waiting <- List.filter (fun (i, _) -> i <> id) t.waiting

  let wake t =
    let w = t.waiting in
    t.waiting <- [];
    List.iter (fun (_, k) -> k ()) (List.rev w)
end

let http_config (c : config) (transport : transport) =
  let busy, idle, ping_timeout =
    match c.keepalive with
    | None -> (infinity, infinity, 20.)
    | Some k ->
        ( k.interval,
          (if k.without_calls then k.interval else infinity),
          k.timeout )
  in
  {
    Httpc.Client.default_config with
    max_connections = 1;
    http2_idle_timeout = infinity;
    http2_idle_ping = idle;
    http2_idle_ping_interval = idle;
    http2_busy_ping = busy;
    (* httpc's connection window is 2^31 - 1, whatever the configuration. *)
    http2_stream_window = c.window;
    ping_timeout;
    connect_timeout = c.connect_timeout;
    protocols = [ `Http2; `Http2_cleartext ];
    max_lifetime = infinity;
    queue_timeout = infinity;
    response_timeout = infinity;
    read_timeout = infinity;
    cleartext =
      (match transport with
      | Plain -> Httpc.Client.Cleartext_anywhere
      | Tls _ -> Httpc.Client.Cleartext_local);
    (* Over TLS, the proxy of the environment, as httpc reads it (a tunnel
       for https); in clear, none: HTTP/2 with prior knowledge does not go
       through an http:// proxy. *)
    proxy =
      (match transport with
      | Plain -> Httpc.Client.No_proxy
      | Tls _ -> Httpc.Client.From_env);
  }

(* A connection that did not open within connect_timeout, and, from
   httpc's event, what it was doing then. *)
let connect_timeout_message ?phase after =
  Printf.sprintf "no connection within %g s%s" after
    (match phase with
    | None | Some `Tcp -> ""
    | Some `Proxy -> ", at the proxy"
    | Some `Tls -> ", during the TLS handshake"
    | Some `Http2 -> ", waiting for the server's HTTP/2 settings")

(* HTTP/2's error codes, by their names (RFC 9113, section 7). *)
let code_name = function
  | 0x0 -> "NO_ERROR"
  | 0x1 -> "PROTOCOL_ERROR"
  | 0x2 -> "INTERNAL_ERROR"
  | 0x3 -> "FLOW_CONTROL_ERROR"
  | 0x4 -> "SETTINGS_TIMEOUT"
  | 0x5 -> "STREAM_CLOSED"
  | 0x6 -> "FRAME_SIZE_ERROR"
  | 0x7 -> "REFUSED_STREAM"
  | 0x8 -> "CANCEL"
  | 0x9 -> "COMPRESSION_ERROR"
  | 0xa -> "CONNECT_ERROR"
  | 0xb -> "ENHANCE_YOUR_CALM"
  | 0xc -> "INADEQUATE_SECURITY"
  | 0xd -> "HTTP_1_1_REQUIRED"
  | n -> Printf.sprintf "0x%x" n

module Make
    (R : RUNNER)
    (N : HTTP with type 'a io = 'a R.io and type scope = R.scope) =
struct
  type 'a io = 'a R.io
  type scope = R.scope

  type credentials =
    ?rejected:(string * string) list -> unit -> (string * string) list io

  module H = N.H

  let ( let* ) = R.bind
  let return = R.return

  let local ?refused code message =
    Status.make ~origin:Client ?refused ~message code

  let fail_status s = R.fail (Gcloud_runtime.Error (Status.to_error s))

  (* [R.spawn] and [R.timer] raise when their scope cannot start anything
     more (an Eio switch that has ended): [undo] takes back what was set up
     for them. *)
  let undoing undo f =
    match f () with
    | v -> v
    | exception e ->
        undo ();
        raise e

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

  (* The status of an attempt that httpc failed. A request that httpc did
     not send ([e.sent] false), and that would not fail again, is refused:
     not processed, it may go again, whatever its method. A stream reset by
     the server gives its HTTP/2 code, mapped as gRPC's clients do. *)
  let status_of_error ?connect_timeout (e : Httpc.Client.error) =
    let not_sent = Httpc.Client.is_retryable_unsent e in
    match e.reason with
    | `Refused ->
        local ~refused:true Code.Unavailable
          "stream refused by the server (not processed)"
    | `Connect m ->
        local ~refused:not_sent Code.Unavailable ("connection failed: " ^ m)
    | `Timeout { Httpc.Client.limit = `Connect_timeout; _ } ->
        (* The channel describes its connect_timeout. *)
        let m =
          match connect_timeout with
          | Some m -> m
          | None -> Httpc.Client.error_to_string e
        in
        local ~refused:not_sent Code.Unavailable ("connection failed: " ^ m)
    | `Closed_before_response ->
        local ~refused:not_sent Code.Unavailable
          "connection closed before the response"
    | `Reset 0 ->
        Status.make ~origin:Response
          ~message:"stream reset by the server (NO_ERROR) without a status"
          Code.Internal
    | `Reset n ->
        let code : Code.t =
          match n with
          | 0x8 -> Cancelled
          | 0xb -> Resource_exhausted
          | 0xc -> Permission_denied
          | _ -> Internal
        in
        Status.make ~origin:Response
          ~message:("stream reset: " ^ code_name n)
          code
    | `Failed m ->
        local ~refused:not_sent Code.Unavailable ("connection lost: " ^ m)
    | `Timeout _ ->
        local ~refused:not_sent Code.Unavailable
          (Httpc.Client.error_to_string e)
    | `Aborted -> local Code.Cancelled "cancelled by the client"
    | `Client_closed -> local Code.Unavailable "channel shut down"
    | `Malformed_response m ->
        Status.make ~origin:Response
          ~message:("malformed response: " ^ m)
          Code.Internal
    | `Url m | `Invalid_request m | `Body m -> local Code.Internal m
    | _ -> local Code.Unknown (Httpc.Client.error_to_string e)

  type attempt = {
    a_ch : channel;
    (* The request's body: messages framed, each with what to call once
       httpc has written it (true) or will not (false). *)
    out : (string * (bool -> unit)) Queue.t;
    mutable out_closed : bool;
    mutable in_flight : (bool -> unit) option;
        (* taken by httpc, written once it asks for the next piece *)
    mutable pull : (string option -> unit) option;
    mutable pulled : bool; (* httpc asked for the body: the stream is open *)
    mutable unsent : bool;
        (* httpc failed the request as not sent, and it may go again *)
    mutable released : bool;
    (* The response. *)
    mutable headers : (int * (string * string) list) option;
    mutable body : H.Body.t option;
    mutable trailers : (string * string) list option;
    decoder : Frame.decoder;
    queue : string Queue.t;
    mutable queued_bytes : int;
    max_queued : int;
    mutable reading : bool;
    mutable body_done : bool;
    mutable final : Status.t option;
    mutable received : int;
    readers : Waiters.t;
    opened : Waiters.t; (* the stream opened, or the attempt ended *)
    headers_waiters : Waiters.t;
    mutable cancel_request : unit -> unit;
    mutable cancelled_early : bool;
    mutable on_final : unit -> unit; (* called once, with the status *)
  }

  and channel = {
    host : string;
    config : config;
    scope : R.scope;
    credentials : credentials option;
    client : H.t;
    base : string;
    backoff : Backoff.t;
    rng : Random.State.t;
    mutable failed : (float * string) option; (* until, error *)
    mutable shut : bool;
    mutable attempts : attempt list; (* those not ended *)
    change : Waiters.t;
    mutable last_error : string option;
    on_event : event -> unit;
    mutable failures_seen : int; (* httpc's connect failures backed off *)
    connected : (int, unit) Hashtbl.t; (* connections that were ready *)
    pings : (int, [ `Busy | `Idle | `Check ]) Hashtbl.t;
        (* why each connection's PING waiting for its answer was sent *)
    mutable check_pings : int;
        (* PINGs sent after a call that timed out or was cancelled *)
  }

  let changed ch = Waiters.wake ch.change
  let report ch e = try ch.on_event e with _ -> ()
  let opened ch = (H.stats ch.client).opened

  (* A connection that could not be opened: the next attempt waits for the
     backoff. httpc tells it twice, by an event and by the requests' error:
     whichever comes first counts, once per failed connection. *)
  let connect_failed ch ~connection error =
    let failures = (H.stats ch.client).connect_failures in
    if (not ch.shut) && failures > ch.failures_seen then (
      ch.failures_seen <- failures;
      let delay =
        Backoff.failed ch.backoff ~random:(Random.State.float ch.rng 1.)
      in
      ch.last_error <- Some error;
      ch.failed <- Some (R.now () +. delay, error);
      report ch (Connect_failed { connection; error; retry_in = delay });
      changed ch)

  (* httpc's events, as the channel's (httpc may add kinds of events). *)
  let on_http_event ch (e : Httpc.Client.event) =
    let connection = e.connection in
    match[@warning "-11"] e.what with
    | `Connected _ ->
        Hashtbl.replace ch.connected connection ();
        report ch (Connected { connection })
    | `Connect_failed m -> connect_failed ch ~connection m
    | `Connect_timeout { Httpc.Client.after; phase } ->
        connect_failed ch ~connection (connect_timeout_message ~phase after)
    | `Goaway { last_stream; code; debug } ->
        report ch (Goaway { connection; last_stream; code; debug })
    | `Ping_sent why -> (
        (* One PING at a time per connection: the next answer is this
           one's. Only keepalive PINGs are the channel's. *)
        Hashtbl.replace ch.pings connection why;
        match why with
        | `Busy | `Idle -> report ch (Ping_sent { connection })
        | `Check -> ch.check_pings <- ch.check_pings + 1)
    | `Ping_acked rtt -> (
        match Hashtbl.find_opt ch.pings connection with
        | Some `Check -> Hashtbl.remove ch.pings connection
        | _ ->
            Hashtbl.remove ch.pings connection;
            report ch (Ping_acked { connection; rtt }))
    | `Closed error ->
        Hashtbl.remove ch.pings connection;
        if Hashtbl.mem ch.connected connection then (
          Hashtbl.remove ch.connected connection;
          report ch (Closed { connection; error }))
        else
          connect_failed ch ~connection
            (Option.value error ~default:"closed before it was ready")
    | _ -> ()

  (* The end of an attempt: its status, once. Messages already queued are
     still taken before the end, unless [drop]. *)
  let finish a ?(drop = false) status =
    if a.final = None then (
      a.final <- Some status;
      a.a_ch.attempts <- List.filter (fun x -> x != a) a.a_ch.attempts;
      if drop then (
        Queue.clear a.queue;
        a.queued_bytes <- 0;
        a.body_done <- true);
      Waiters.wake a.readers;
      Waiters.wake a.opened;
      Waiters.wake a.headers_waiters;
      changed a.a_ch;
      let f = a.on_final in
      a.on_final <- ignore;
      f ())

  (* httpc will not write what is still queued. *)
  let release a =
    if not a.released then (
      a.released <- true;
      let ks =
        (match a.in_flight with Some k -> [ k ] | None -> [])
        @ List.map snd (List.of_seq (Queue.to_seq a.out))
      in
      a.in_flight <- None;
      Queue.clear a.out;
      (match a.pull with
      | Some k ->
          a.pull <- None;
          k None
      | None -> ());
      List.iter (fun k -> k false) ks)

  (* httpc asks for the body's next piece: the one before is written. *)
  let next_piece a () =
    if not a.pulled then (
      a.pulled <- true;
      Backoff.succeeded a.a_ch.backoff;
      a.a_ch.last_error <- None;
      Waiters.wake a.opened);
    (match a.in_flight with
    | Some k ->
        a.in_flight <- None;
        k true
    | None -> ());
    if a.released then return None
    else
      match Queue.take_opt a.out with
      | Some (m, k) ->
          a.in_flight <- Some k;
          return (Some m)
      | None when a.out_closed -> return None
      | None ->
          R.wait (fun k ->
              a.pull <- Some k;
              fun () -> a.pull <- None)

  let give a =
    match a.pull with
    | None -> ()
    | Some k -> (
        match Queue.take_opt a.out with
        | Some (m, k') ->
            a.pull <- None;
            a.in_flight <- Some k';
            k (Some m)
        | None when a.out_closed ->
            a.pull <- None;
            k None
        | None -> ())

  let end_status a =
    if Frame.pending a.decoder > 0 then
      Status.make ~origin:Response ~message:"truncated message" Code.Internal
    else
      match a.trailers with
      | Some tr -> (
          match Status.of_headers tr with
          | Some s -> s
          | None ->
              Status.make ~origin:Response
                ~message:"trailers without grpc-status" Code.Internal)
      | None ->
          Status.make ~origin:Response ~message:"stream ended without a status"
            Code.Internal

  (* Ends an attempt here: its status, its queue dropped, its stream reset
     (the request's wait undone before the response, the body aborted
     after). *)
  let cancel_attempt a status =
    if not (a.final <> None && a.body_done) then (
      finish a ~drop:true status;
      a.body_done <- true;
      match a.body with
      | Some b -> H.Body.abort b
      | None ->
          a.cancelled_early <- true;
          a.cancel_request ())

  (* The next read is scheduled once this one's [R.catch] has returned, not
     from inside it: with Async, a task spawned inside [Monitor.try_with]
     runs under its monitor, and each read would add one to a chain of
     monitors as long as the call. *)
  let rec schedule_read a =
    match a.body with
    | Some body
      when (not a.reading) && (not a.body_done) && a.queued_bytes < a.max_queued
      ->
        a.reading <- true;
        undoing (fun () -> a.reading <- false) @@ fun () ->
        R.spawn a.a_ch.scope (fun () ->
            let* again =
              R.catch
                (fun () ->
                  let* r = H.Body.next_slice body in
                  a.reading <- false;
                  if a.body_done then return false
                  else
                    match r with
                    | Ok (Some { buf; off; len }) -> (
                        match Frame.feed a.decoder buf ~off ~len with
                        | Ok msgs ->
                            List.iter
                              (fun m ->
                                a.received <- a.received + 1;
                                Queue.push m a.queue;
                                a.queued_bytes <-
                                  a.queued_bytes + String.length m)
                              msgs;
                            if msgs <> [] then Waiters.wake a.readers;
                            return true
                        | Error e ->
                            let code : Code.t =
                              match e with
                              | Too_large _ -> Resource_exhausted
                              | Compressed -> Internal
                            in
                            cancel_attempt a
                              (local code (Frame.error_to_string e));
                            return false)
                    | Ok None ->
                        a.body_done <- true;
                        let tr = H.Body.trailers body in
                        if tr <> [] then a.trailers <- Some tr;
                        finish a (end_status a);
                        return false
                    | Error e ->
                        a.body_done <- true;
                        a.unsent <- Httpc.Client.is_retryable_unsent e;
                        finish a (status_of_error e);
                        return false)
                (fun exn ->
                  a.reading <- false;
                  cancel_attempt a
                    (local Code.Internal ("reading: " ^ Printexc.to_string exn));
                  return false)
            in
            if again then schedule_read a;
            return ())
    | _ -> ()

  let on_response a (resp : H.response) =
    a.headers <- Some (resp.status, resp.headers);
    Waiters.wake a.headers_waiters;
    if a.final <> None then H.Body.abort resp.body
    else
      match
        Status.of_response ~http_status:resp.status ~end_stream:false
          resp.headers
      with
      | Some s ->
          (* A response that ends at once (its status in its headers), or
             that is not gRPC's: what remains of its body is read and
             dropped. *)
          a.body_done <- true;
          finish a s;
          R.spawn a.a_ch.scope (fun () ->
              R.catch
                (fun () ->
                  let* _ = H.Body.to_string_prefix ~max:4096 resp.body in
                  return ())
                (fun _ -> return ()))
      | None ->
          a.body <- Some resp.body;
          schedule_read a

  (* A connect timeout's event comes before the requests' errors, and
     says what the connection was doing: its message, as the channel's last
     error, is the requests' too. *)
  let request_failed a (e : Httpc.Client.error) =
    let ch = a.a_ch in
    let connect_timeout =
      match e.reason with
      | `Connect m ->
          connect_failed ch ~connection:(opened ch) m;
          None
      | `Timeout { Httpc.Client.limit = `Connect_timeout; _ } ->
          connect_failed ch ~connection:(opened ch)
            (connect_timeout_message ch.config.connect_timeout);
          Some
            (Option.value ch.last_error
               ~default:(connect_timeout_message ch.config.connect_timeout))
      | _ -> None
    in
    a.body_done <- true;
    a.unsent <- Httpc.Client.is_retryable_unsent e;
    finish a (status_of_error ?connect_timeout e)

  (* Starts an attempt: the request goes to httpc, which opens a connection
     if needed; the attempt's stream is open once httpc asks for its
     body. *)
  let start_attempt ch ~headers ~path ~replay ~closed ~max_receive ~max_queued =
    let a =
      {
        a_ch = ch;
        out = Queue.create ();
        out_closed = closed;
        in_flight = None;
        pull = None;
        pulled = false;
        unsent = false;
        released = false;
        headers = None;
        body = None;
        trailers = None;
        decoder = Frame.decoder ~max_size:max_receive;
        queue = Queue.create ();
        queued_bytes = 0;
        max_queued;
        reading = false;
        body_done = false;
        final = None;
        received = 0;
        readers = Waiters.create ();
        opened = Waiters.create ();
        headers_waiters = Waiters.create ();
        cancel_request = ignore;
        cancelled_early = false;
        on_final = ignore;
      }
    in
    List.iter (fun m -> Queue.push (Frame.encode m, ignore) a.out) replay;
    ch.attempts <- a :: ch.attempts;
    let body = H.stream ~release:(fun () -> release a) (next_piece a) in
    undoing (fun () -> ch.attempts <- List.filter (fun x -> x != a) ch.attempts)
    @@ fun () ->
    R.spawn ch.scope (fun () ->
        if a.cancelled_early then (
          release a;
          return ())
        else
          R.catch
            (fun () ->
              let* r =
                N.cancellable ch.scope
                  (fun cancel -> a.cancel_request <- cancel)
                  (fun () ->
                    H.send ch.client ~response_timeout:infinity
                      ~read_timeout:infinity ~headers ~body `POST
                      (ch.base ^ path))
              in
              (match r with
              | Ok resp -> on_response a resp
              | Error e -> request_failed a e);
              return ())
            (fun exn ->
              (* Cancelled by [cancel_attempt], whose status stands. *)
              release a;
              if a.final = None then
                finish a
                  (local Code.Internal ("request: " ^ Printexc.to_string exn));
              return ()));
    a

  module Channel = struct
    type t = channel

    let create ?(config = default_config) ?(port = 443) ?transport ?credentials
        ?(allow_http = false) ?(on_event = ignore) scope host =
      let transport =
        match transport with
        | Some t -> t
        | None -> (
            match Tls_config.system () with
            | Ok t -> Tls t
            | Error m -> invalid_arg ("Gcloud_grpc: " ^ m))
      in
      check_plain_credentials transport ~host
        ~credentials:(Option.is_some credentials)
        ~allow_http;
      let tls, scheme, default_port =
        match transport with
        | Plain -> (Httpc.Client.No_tls, "http", 80)
        | Tls t ->
            (Httpc.Client.Ocaml_tls (Tls_config.authenticator t), "https", 443)
      in
      let base =
        Printf.sprintf "%s://%s%s" scheme
          (if String.contains host ':' then "[" ^ host ^ "]" else host)
          (if port = default_port then "" else ":" ^ string_of_int port)
      in
      let self = ref None in
      let on_http e = Option.iter (fun ch -> on_http_event ch e) !self in
      let ch =
        {
          host;
          config;
          scope;
          credentials;
          client =
            N.create scope ~tls ~on_event:on_http (http_config config transport);
          base;
          backoff = Backoff.create config.backoff;
          rng = Random.State.make_self_init ();
          failed = None;
          shut = false;
          attempts = [];
          change = Waiters.create ();
          last_error = None;
          on_event;
          failures_seen = 0;
          connected = Hashtbl.create 4;
          pings = Hashtbl.create 4;
          check_pings = 0;
        }
      in
      self := Some ch;
      ch

    let host ch = ch.host
    let connections_opened ch = opened ch
    let last_error ch = ch.last_error

    let connections ch =
      List.map
        (fun (i : Httpc.Client.connection_info) ->
          {
            number = i.connection;
            calls = i.requests;
            age = i.age;
            leaving = i.leaving;
          })
        (H.connection_list ch.client)

    let stats ch =
      let s = H.stats ch.client in
      {
        opened = s.opened;
        connect_failures = s.connect_failures;
        failures = s.failures;
        goaways = s.goaways;
        requests = s.requests;
        reused = s.reused;
        busy_pings = s.busy_pings;
        idle_pings = s.idle_pings;
        unanswered_pings = s.unanswered_pings;
        check_pings = ch.check_pings;
      }

    let wait_change ch deadline =
      wait (fun k ->
          let id = Waiters.add ch.change (fun () -> k `Changed) in
          let t =
            match deadline with
            | Some d ->
                undoing (fun () -> Waiters.remove ch.change id) @@ fun () ->
                R.timer ch.scope
                  (Float.max 0. (d -. R.now ()))
                  (fun () -> k `Deadline)
            | None -> ignore
          in
          fun () ->
            Waiters.remove ch.change id;
            t ())

    let shutdown ?(grace = 5.) ch =
      ch.shut <- true;
      changed ch;
      let deadline = R.now () +. grace in
      let rec drained () =
        if ch.attempts = [] then return ()
        else
          let* r = wait_change ch (Some deadline) in
          match r with `Changed -> drained () | `Deadline -> return ()
      in
      let* () = drained () in
      List.iter
        (fun a -> cancel_attempt a (local Code.Unavailable "channel shut down"))
        ch.attempts;
      H.close ch.client;
      return ()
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
      mutable cur : attempt option;
      mutable replay : (string list * int) option;
      mutable retries : int;
      mutable closed_send : bool;
      mutable cancelled : Status.t option;
      mutable creds : (string * string) list;
      mutable auth_retried : bool;
      mutable cancel_deadline : unit -> unit;
      mutable ended : bool;
    }

    let stats c =
      match c.cur with
      | Some a ->
          {
            received = a.received;
            queued_bytes = a.queued_bytes;
            reading = (not a.body_done) && a.queued_bytes < a.max_queued;
          }
      | None -> { received = 0; queued_bytes = 0; reading = false }

    let attempt c =
      match c.cur with
      | Some x -> x
      | None -> invalid_arg "Gcloud_grpc: call not started"

    let retries c = c.retries
    let final c = match c.cur with Some a -> a.final | None -> c.cancelled

    let end_call c =
      if not c.ended then (
        c.ended <- true;
        c.cancel_deadline ())

    let cancel_with c status =
      if c.cancelled = None then (
        c.cancelled <- Some status;
        match c.cur with Some a -> cancel_attempt a status | None -> ());
      end_call c

    let cancel c =
      cancel_with c (local Code.Cancelled "cancelled by the client")

    let credentials c ?rejected () =
      match c.ch.credentials with None -> return [] | Some f -> f ?rejected ()

    let headers c creds =
      let timeout =
        Option.map (fun d -> Float.max 0. (d -. R.now ())) c.deadline
      in
      [ ("host", c.ch.host) ]
      @ (match timeout with
        | Some s -> [ ("grpc-timeout", Timeout.to_header s) ]
        | None -> [])
      @ [
          ("content-type", "application/grpc");
          ("te", "trailers");
          ("user-agent", c.ch.config.user_agent);
        ]
      @ Metadata.to_headers c.metadata
      @ c.extra
      @ List.map (fun (n, v) -> (String.lowercase_ascii n, v)) creds

    (* Waits until the channel may start an attempt: not shut, not
       waiting after a failed connection (unless the call waits for
       ready, within its deadline). *)
    let rec admitted c =
      let ch = c.ch in
      if ch.shut then
        return (Error (local Code.Unavailable "channel shut down"))
      else
        match ch.failed with
        | Some (until, _) when R.now () >= until ->
            ch.failed <- None;
            admitted c
        | Some (until, error) when c.wait_for_ready ->
            let* r =
              wait
                ~on_cancel:(fun () -> cancel c)
                (fun k ->
                  let t1 =
                    R.timer ch.scope (until -. R.now ()) (fun () -> k `Changed)
                  in
                  let t2 =
                    match c.deadline with
                    | Some d ->
                        undoing t1 @@ fun () ->
                        R.timer ch.scope
                          (Float.max 0. (d -. R.now ()))
                          (fun () -> k `Deadline)
                    | None -> ignore
                  in
                  fun () ->
                    t1 ();
                    t2 ())
            in
            begin match r with
            | `Changed -> admitted c
            | `Deadline ->
                return
                  (Error
                     (local Code.Deadline_exceeded
                        ("deadline exceeded waiting for a connection: " ^ error)))
            end
        | Some (until, error) ->
            return
              (Error
                 (local Code.Unavailable
                    (Printf.sprintf "%s (next attempt in %.1f s)" error
                       (until -. R.now ()))))
        | None -> return (Ok ())

    let retry_kind c =
      match (c.cancelled, c.replay, c.cur) with
      | None, Some _, Some a -> (
          match a.final with
          | Some s
            when s.refused
                 && c.retries < c.ch.config.transparent_retries
                 && a.headers = None ->
              Some `Refused
          | Some s
            when s.code = Code.Unauthenticated
                 && s.origin = Status.Server && (not c.auth_retried)
                 && c.ch.credentials <> None && a.received = 0
                 && Option.is_some c.replay ->
              Some `Unauthenticated
          | _ -> None)
      | _ -> None

    (* Once the attempt has its status and is not sent again (a refused
       call, a call refused UNAUTHENTICATED, a call that waits for ready
       and was not sent), the call has ended: its deadline's timer, which
       keeps the call, its attempt and their buffers, is cancelled. *)
    let watch_end c a =
      let check () =
        match c.cur with
        | Some x
          when x == a
               && retry_kind c = None
               && not (a.unsent && c.wait_for_ready && c.cancelled = None) ->
            end_call c
        | _ -> ()
      in
      if a.final <> None then check () else a.on_final <- check

    (* Opens the call's stream: an attempt, with what was sent before;
       returns once httpc has opened its stream, or it has ended. *)
    let rec open_stream ?rejected c =
      let* creds = credentials c ?rejected () in
      c.creds <- creds;
      let* ok = admitted c in
      match (c.cancelled, ok) with
      | Some _, _ -> return ()
      | None, Error s ->
          cancel_with c s;
          return ()
      | None, Ok () -> (
          let a =
            start_attempt c.ch ~headers:(headers c creds) ~path:c.path
              ~replay:
                (match c.replay with
                | Some (msgs, _) -> List.rev msgs
                | None -> [])
              ~closed:c.closed_send
              ~max_receive:
                (Option.value c.max_receive ~default:c.ch.config.max_receive)
              ~max_queued:
                (max 1
                   (Option.value c.max_queued ~default:c.ch.config.max_queued))
          in
          c.cur <- Some a;
          watch_end c a;
          let* () =
            if a.pulled || a.final <> None then return ()
            else
              wait
                ~on_cancel:(fun () -> cancel c)
                (fun k ->
                  let id = Waiters.add a.opened k in
                  fun () -> Waiters.remove a.opened id)
          in
          match a.final with
          | Some s
            when a.unsent && c.cancelled = None && c.wait_for_ready
                 && s.code = Code.Unavailable && c.ch.failed <> None ->
              (* The connection failed before the call was sent: a call
                 that waits for ready tries again after the backoff. *)
              open_stream c
          | _ -> return ())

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
                (* A call that never had a stream says why: the channel's
                   last connection error, if any. *)
                let message =
                  match (c.cur, ch.last_error) with
                  | Some a, _ when a.pulled || a.headers <> None ->
                      "deadline exceeded"
                  | _, Some e ->
                      "deadline exceeded waiting for a connection: " ^ e
                  | _, None -> "deadline exceeded"
                in
                cancel_with c (local Code.Deadline_exceeded message))
      | None -> ());
      let* () =
        R.catch
          (fun () ->
            let* () = open_stream c in
            settle c)
          (fun exn ->
            end_call c;
            R.fail exn)
      in
      match c.cur with
      | Some a when a.pulled || a.headers <> None -> return c
      | Some { final = Some s; _ } when c.cancelled = None ->
          (* No stream was opened (no connection): the status is the
             call's. *)
          end_call c;
          fail_status s
      | _ -> (
          match c.cancelled with
          | Some s ->
              end_call c;
              fail_status s
          | None -> return c)

    let rec next ?timeout c =
      let* () = settle c in
      let a = attempt c in
      if not (Queue.is_empty a.queue) then (
        let m = Queue.pop a.queue in
        a.queued_bytes <- a.queued_bytes - String.length m;
        schedule_read a;
        c.replay <- None;
        return (`Message m))
      else
        match a.final with
        | Some s when a.body_done ->
            end_call c;
            return (`End s)
        | _ -> (
            schedule_read a;
            let* r =
              wait
                ~on_cancel:(fun () -> cancel c)
                (fun k ->
                  let id = Waiters.add a.readers (fun () -> k `Ready) in
                  let t =
                    match timeout with
                    | Some d ->
                        undoing (fun () -> Waiters.remove a.readers id)
                        @@ fun () -> R.timer c.ch.scope d (fun () -> k `Timeout)
                    | None -> ignore
                  in
                  fun () ->
                    Waiters.remove a.readers id;
                    t ())
            in
            match r with
            | `Ready -> next ?timeout c
            | `Timeout -> return `Timeout)

    let recv c =
      let* r = next c in
      match r with
      | `Message m -> return (Some m)
      | `End s when Status.is_ok s -> return None
      | `End s -> fail_status s
      | `Timeout -> assert false

    let rec status c =
      let* () = settle c in
      let a = attempt c in
      match a.final with
      | Some s when retry_kind c = None -> return s
      | _ ->
          let* () =
            wait
              ~on_cancel:(fun () -> cancel c)
              (fun k ->
                let id = Waiters.add a.readers (fun () -> k ()) in
                fun () -> Waiters.remove a.readers id)
          in
          status c

    let rec response_metadata c =
      let* () = settle c in
      let a = attempt c in
      match (a.headers, a.final) with
      | Some (_, h), _ -> return (Metadata.of_headers h)
      | None, Some _ when retry_kind c = None -> return Metadata.empty
      | _ ->
          let* () =
            wait
              ~on_cancel:(fun () -> cancel c)
              (fun k ->
                let id = Waiters.add a.headers_waiters (fun () -> k ()) in
                let id2 = Waiters.add a.readers (fun () -> k ()) in
                fun () ->
                  Waiters.remove a.headers_waiters id;
                  Waiters.remove a.readers id2)
          in
          response_metadata c

    let trailing_metadata c =
      match c.cur with
      | Some a -> Option.map Metadata.of_headers a.trailers
      | None -> None

    let remember c msg =
      match c.replay with
      | Some (l, n) ->
          let n = n + String.length msg in
          c.replay <-
            (if n > c.ch.config.replay_limit then None else Some (msg :: l, n))
      | None -> ()

    let ended_error c =
      match (attempt c).final with
      | Some s when not (Status.is_ok s) -> fail_status s
      | _ -> return ()

    let send c msg =
      if c.closed_send then invalid_arg "Gcloud_grpc: send after close_send";
      let* () = settle c in
      let a = attempt c in
      remember c msg;
      let max_send = c.ch.config.max_send in
      if String.length msg > max_send then (
        cancel_with c
          (local Code.Resource_exhausted
             (Printf.sprintf
                "a message of %d bytes to send, over the limit of %d"
                (String.length msg) max_send));
        ended_error c)
      else
        let* written =
          wait
            ~on_cancel:(fun () -> cancel c)
            (fun k ->
              if a.released || a.final <> None || a.out_closed then k false
              else (
                Queue.push (Frame.encode msg, k) a.out;
                give a);
              ignore)
        in
        if written then return ()
        else
          let* () = settle c in
          ended_error c

    let close_send c =
      if c.closed_send then return ()
      else (
        c.closed_send <- true;
        let* () = settle c in
        let a = attempt c in
        a.out_closed <- true;
        give a;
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
