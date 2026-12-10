module V1 = Gcloud_proto_pubsub.V1
module Rpc = Gcloud_proto_pubsub.Rpc
module Code = Gcloud_grpc.Code
module Status = Gcloud_grpc.Status
module Backoff = Gcloud_grpc.Backoff
module G = Gcloud_runtime
module Rest = Gcloud_pubsub_v1

type settings = {
  streams : int;
  max_outstanding : int;
  max_outstanding_bytes : int;
  max_concurrency : int;
  min_deadline : int;
  max_deadline : int;
  max_extension : float;
  ack_delay : float;
  max_ack_batch : int;
  confirm_timeout : float;
  heartbeat : float;
  reopen_backoff : Backoff.config;
  max_receive : int;
  nack_on_error : bool;
  client_id : string option;
}

let default =
  {
    streams = 1;
    max_outstanding = 1000;
    max_outstanding_bytes = 100 * 1024 * 1024;
    max_concurrency = 10;
    min_deadline = 10;
    max_deadline = 600;
    max_extension = 3600.;
    ack_delay = 0.1;
    max_ack_batch = 2500;
    confirm_timeout = 5.;
    heartbeat = 30.;
    reopen_backoff = { initial = 0.1; multiplier = 2.; jitter = 0.2; max = 10. };
    max_receive = 20 * 1024 * 1024;
    nack_on_error = true;
    client_id = None;
  }

type event =
  | Stream_opened of int
  | Stream_ended of {
      stream : int;
      status : Status.t;
      reopen_in : float option;
    }
  | Properties of { exactly_once : bool; ordering : bool }
  | Handler_failed of Gcloud_pubsub.message * exn
  | Ack_failed of Gcloud_pubsub.message * Gcloud_pubsub.ack_failure
  | Ack_request_failed of exn
  | Lease_expired of Gcloud_pubsub.message

type stats = {
  received : int;
  acked : int;
  nacked : int;
  handled : int;
  failed : int;
  extensions : int;
  expired : int;
  streams_opened : int;
  stream_requests : int;
  unary_requests : int;
  confirmations : int;
  max_running : int;
  max_held : int;
}

type ack_result = Acked | Failed of Gcloud_pubsub.ack_failure | Expired

module Distribution = struct
  type t = { counts : int array; mutable total : int }

  let create () = { counts = Array.make 601 0; total = 0 }

  let record t seconds =
    let i =
      if Float.is_nan seconds then 0
      else int_of_float (Float.min 600. (Float.max 0. (Float.ceil seconds)))
    in
    t.counts.(i) <- t.counts.(i) + 1;
    t.total <- t.total + 1

  let percentile t p =
    if t.total = 0 then None
    else
      let target = max 1 (int_of_float (Float.ceil (p *. float t.total))) in
      let rec go i acc =
        let acc = acc + t.counts.(i) in
        if acc >= target || i = 600 then i else go (i + 1) acc
      in
      Some (go 0 0)

  let count t = t.total
end

let deadline s ~exactly_once dist =
  let lo = max 10 s.min_deadline in
  let lo = if exactly_once then max 60 lo else lo in
  let hi = max lo (min 600 s.max_deadline) in
  let p = Option.value (Distribution.percentile dist 0.99) ~default:lo in
  max lo (min hi p)

let retryable (st : Status.t) ~responded =
  match st.code with
  | Ok | Unavailable | Deadline_exceeded | Internal | Resource_exhausted
  | Aborted | Cancelled ->
      true
  | Unknown -> st.origin <> Server
  | Unauthenticated -> responded
  | _ -> false

(* A unary call worth sending again. *)
let transient_code = function
  | Code.Unavailable | Deadline_exceeded | Internal | Resource_exhausted
  | Aborted | Unknown | Cancelled ->
      true
  | _ -> false

let ptime_of_timestamp seconds nanos =
  if seconds >= 0 && nanos >= 0 && nanos < 1_000_000_000 then
    let d = seconds / 86400 and r = seconds mod 86400 in
    let ps =
      Int64.add
        (Int64.mul (Int64.of_int r) 1_000_000_000_000L)
        (Int64.mul (Int64.of_int nanos) 1000L)
    in
    Option.bind (Ptime.Span.of_d_ps (d, ps)) Ptime.of_span
  else Ptime.of_float_s (float seconds +. (float nanos *. 1e-9))

let message_of_proto (r : V1.ReceivedMessage.t) =
  let m = Option.value r.message ~default:(V1.PubsubMessage.make ()) in
  let publish_time =
    Option.bind m.publish_time
      (fun (ts : Google_types.Timestamp.Google.Protobuf.Timestamp.t) ->
        ptime_of_timestamp ts.seconds ts.nanos)
  in
  Gcloud_pubsub.message_of_raw
    (Rest.Received_message.make ~ack_id:r.ack_id
       ~delivery_attempt:r.delivery_attempt
       ~message:
         (Rest.Pubsub_message.make
            ~attributes:(G.String_map.of_seq (List.to_seq m.attributes))
            ~data:(Bytes.to_string m.data) ~message_id:m.message_id
            ~ordering_key:m.ordering_key ?publish_time ())
       ())

(* The status of a failed call (its start, or a unary call). *)
let status_of_exn = function
  | G.Error e -> (
      let message = Format.asprintf "%a" G.pp_error e in
      match (Status.code_of_error e, e) with
      | Some code, Api _ -> Status.make ~origin:Server ~message code
      | Some code, _ -> Status.make ~message code
      | None, _ -> Status.make ~message Code.Unknown)
  | e -> Status.make ~message:(Printexc.to_string e) Code.Unknown

(* Bytes of an id in a request, with the field's overhead. *)
let id_bytes id = String.length id + 4
let max_request_bytes = 512 * 1024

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

  type 'a scoped

  val scoped : (scope -> 'a) -> 'a scoped
end

module type S = sig
  type 'a io
  type 'a scoped
  type channel

  module Subscriber : sig
    type t

    val start :
      ?settings:settings ->
      ?project:string ->
      ?on_event:(event -> unit) ->
      channel ->
      string ->
      (Gcloud_pubsub.message -> unit io) ->
      t scoped

    val create :
      ?settings:settings ->
      ?project:string ->
      ?on_event:(event -> unit) ->
      channel ->
      string ->
      t scoped

    val next : t -> Gcloud_pubsub.message option io
    val ack : t -> Gcloud_pubsub.message -> ack_result io
    val nack : t -> Gcloud_pubsub.message -> unit
    val stop : ?grace:float -> t -> unit io
    val wait : t -> unit io
    val stats : t -> stats
    val running : t -> int
    val held : t -> int * int
    val properties : t -> (bool * bool) option
    val client_id : t -> string
  end
end

module Make (R : RUNNER) (C : Gcloud_grpc.Client.S with type 'a io = 'a R.io) =
struct
  type 'a io = 'a R.io
  type 'a scoped = 'a R.scoped
  type channel = C.Channel.t

  let ( let* ) = R.bind
  let return = R.return

  (* Waiting for a change: every waiter is woken. *)
  type cond = { mutable waiters : (unit -> unit) list }

  let cond () = { waiters = [] }

  let broadcast c =
    let ws = c.waiters in
    c.waiters <- [];
    List.iter (fun k -> k ()) (List.rev ws)

  let remove_waiter c k = c.waiters <- List.filter (fun k' -> k' != k) c.waiters

  (* The next change, or [d] seconds (if given). *)
  let wait_cond ?timeout scope c =
    R.wait (fun k ->
        let fired = ref false in
        let cancel_timer = ref ignore in
        let rec k' () =
          if not !fired then (
            fired := true;
            remove_waiter c k';
            !cancel_timer ();
            k ())
        in
        c.waiters <- k' :: c.waiters;
        (match timeout with
        | Some d -> cancel_timer := R.timer scope (Float.max 0. d) k'
        | None -> ());
        fun () ->
          fired := true;
          remove_waiter c k';
          !cancel_timer ())

  (* A value set once, waited for. *)
  type 'a ivar = { mutable v : 'a option; mutable ks : ('a -> unit) list }

  let ivar () = { v = None; ks = [] }

  let fill iv x =
    match iv.v with
    | Some _ -> ()
    | None ->
        iv.v <- Some x;
        let ks = iv.ks in
        iv.ks <- [];
        List.iter (fun k -> k x) (List.rev ks)

  let read iv =
    match iv.v with
    | Some x -> return x
    | None ->
        R.wait (fun k ->
            let k' x = k x in
            iv.ks <- k' :: iv.ks;
            fun () -> iv.ks <- List.filter (fun x -> x != k') iv.ks)

  module Subscriber = struct
    type lease = {
      m : Gcloud_pubsub.message;
      bytes : int;
      received_at : float;
      keyed : bool;  (** Handed one at a time with its ordering key. *)
      mutable expires : float;
      mutable extend_at : float;
      mutable handed : bool;
      mutable lost : bool;  (** No longer extended. *)
      mutable dropped : bool;  (** Let go before it was handed out. *)
    }

    type ack = { lease : lease; result : ack_result ivar }

    (* What a request carries for an ack id. *)
    type op = Ack of ack | Nack of lease | Extend of lease * int

    let op_id = function
      | Ack a -> a.lease.m.ack_id
      | Nack l | Extend (l, _) -> l.m.ack_id

    type request = {
      ops : op list;
      stream_deadline : int option;  (** A new [stream_ack_deadline_seconds]. *)
    }

    type stream = {
      index : int;
      mutable gen : int;  (** Incremented at each opening and end. *)
      mutable call :
        (V1.StreamingPullRequest.t, V1.StreamingPullResponse.t) C.stream option;
      mutable half_closed : bool;
      mutable broken : bool;  (** A send found it ended. *)
      mutable opened_at : float;
      mutable responded : bool;
      mutable last_sent : float;
      mutable deadline_sent : int;
      outbox : request Queue.t;
      mutable writing : bool;
      mutable sent : (int * op list) list;
          (** Requests written, kept [confirm_timeout] seconds. *)
      backoff : Backoff.t;
      mutable loop_done : bool;  (** Its loop has ended. *)
    }

    type phase =
      | Running
      | Draining  (** Stopping: handlers finish, acks are flushed. *)
      | Closing  (** Streams half-closed and drained. *)
      | Stopped

    type t = {
      s : settings;
      ch : channel;
      name : string;
      cid : string;
      scope : R.scope;
      on_event : event -> unit;
      held : (string, lease) Hashtbl.t;  (** By ack id. *)
      mutable bytes : int;
      ready : lease Queue.t;  (** To hand out, in order. *)
      keys : (string, lease Queue.t) Hashtbl.t;
          (** Ordering keys with a message ready or handed out: the
              messages of the key received after it. *)
      mutable running : int;
      mutable handed_out : int;
      mutable pending : op list;  (** Newest first. *)
      mutable pending_count : int;
      mutable pending_bytes : int;
      mutable flush_timer : bool;
      acking : (string, lease) Hashtbl.t;
          (** Exactly-once acks not answered yet: their leases are still
              extended, so that the ack ids stay valid. *)
      awaiting : (string, ack) Hashtbl.t;
          (** Exactly-once acks written on a stream, unconfirmed. *)
      mutable requests : int;  (** Unary calls in progress. *)
      streams : stream array;
      mutable next_stream : int;
      mutable batch_id : int;
      mutable unconfirmed : bool;
          (** With exactly-once delivery, acks written on streams went
              unconfirmed, none ever confirmed, and no stream opened since:
              acks go by unary calls. *)
      dist : Distribution.t;
      mutable props : (bool * bool) option;
      mutable lease_timer : (float * (unit -> unit)) option;
      mutable phase : phase;
      mutable fatal : exn option;
      changed : cond;  (** Messages, room, phases, streams, requests. *)
      finished : (unit, exn) result ivar;
      mutable st : stats;
      random : Random.State.t;
    }

    let report t e = try t.on_event e with _ -> ()
    let exactly_once t = match t.props with Some (e, _) -> e | None -> false
    let ordering t = match t.props with Some (_, o) -> o | None -> false
    let current_deadline t = deadline t.s ~exactly_once:(exactly_once t) t.dist
    let margin d = Float.min 5. (float d /. 2.)
    let changed t = broadcast t.changed
    let spawn t f = R.spawn t.scope (fun () -> R.catch f (fun _ -> return ()))

    (* [d] seconds, or less if the subscriber starts stopping. *)
    let pause t d =
      let until = R.now () +. d in
      let rec go () =
        let left = until -. R.now () in
        if left <= 0. || t.phase <> Running then return ()
        else
          let* () = wait_cond ~timeout:left t.scope t.changed in
          go ()
      in
      go ()

    (* Until [pred], or [d] seconds. *)
    let wait_until ?timeout t pred =
      let until = Option.map (fun d -> R.now () +. d) timeout in
      let rec go () =
        if pred () then return ()
        else
          match until with
          | Some u when R.now () >= u -> return ()
          | Some u ->
              let* () = wait_cond ~timeout:(u -. R.now ()) t.scope t.changed in
              go ()
          | None ->
              let* () = wait_cond t.scope t.changed in
              go ()
      in
      go ()

    let bump t f = t.st <- f t.st

    let room t =
      Hashtbl.length t.held < t.s.max_outstanding
      && t.bytes < t.s.max_outstanding_bytes

    let is_held t l =
      match Hashtbl.find_opt t.held l.m.ack_id with
      | Some l' -> l' == l
      | None -> false

    let remove_held t l =
      if is_held t l then (
        Hashtbl.remove t.held l.m.ack_id;
        t.bytes <- t.bytes - l.bytes;
        if l.handed then t.handed_out <- t.handed_out - 1)

    (* {2 Outcomes} *)

    let resolve_ack t a r =
      Hashtbl.remove t.acking a.lease.m.ack_id;
      if a.result.v = None then (
        let r =
          match r with
          | Acked when a.lease.lost && not (exactly_once t) -> Expired
          | r -> r
        in
        (match r with
        | Acked | Expired -> bump t (fun s -> { s with acked = s.acked + 1 })
        | Failed f -> report t (Ack_failed (a.lease.m, f)));
        fill a.result r)

    let lose t l =
      if not l.lost then (
        l.lost <- true;
        bump t (fun s -> { s with expired = s.expired + 1 });
        report t (Lease_expired l.m);
        if (not l.handed) && is_held t l then (
          l.dropped <- true;
          remove_held t l;
          changed t))

    (* {2 Unary calls} *)

    let chunks n l =
      let rec go acc cur k = function
        | [] -> List.rev (if cur = [] then acc else List.rev cur :: acc)
        | x :: l when k >= n -> go (List.rev cur :: acc) [ x ] 1 l
        | x :: l -> go acc (x :: cur) (k + 1) l
      in
      go [] [] 0 l

    let max_attempts = 5

    (* Sleeps [d] seconds whatever the phase (retries during a stop). *)
    let pause_any t d = R.wait (fun k -> R.timer t.scope d k)

    (* A unary call with its retries: [Ok failures] (exactly-once refusals,
       by ack id), or the last error. *)
    let unary_call t call =
      let rec go attempt =
        bump t (fun s -> { s with unary_requests = s.unary_requests + 1 });
        let* r =
          R.catch
            (fun () ->
              let* () = call () in
              return (Ok []))
            (function
              | G.Error (Api e) as x -> (
                  match Gcloud_pubsub.ack_failures e with
                  | Some l -> return (Ok l)
                  | None -> return (Error x))
              | x -> return (Error x))
        in
        match r with
        | Error (G.Error e as x) -> (
            match Status.code_of_error e with
            | Some c when transient_code c && attempt < max_attempts ->
                let* () = pause_any t (0.5 *. (2. ** float (attempt - 1))) in
                go (attempt + 1)
            | _ ->
                report t (Ack_request_failed x);
                return (Error x))
        | Error x ->
            report t (Ack_request_failed x);
            return (Error x)
        | Ok l -> return (Ok l)
      in
      go 1

    let request_params t = [ ("subscription", t.name) ]

    let rec unary_acks t ?(attempt = 1) acks =
      t.requests <- t.requests + 1;
      spawn t (fun () ->
          let ids = List.map (fun a -> a.lease.m.ack_id) acks in
          let* r =
            unary_call t (fun () ->
                let* _ =
                  C.unary ~timeout:60. ~request_params:(request_params t) t.ch
                    Rpc.Subscriber.acknowledge
                    (V1.AcknowledgeRequest.make ~subscription:t.name
                       ~ack_ids:ids ())
                in
                return ())
          in
          (match r with
          | Ok failures ->
              let retry = ref [] in
              List.iter
                (fun a ->
                  match List.assoc_opt a.lease.m.ack_id failures with
                  | None -> resolve_ack t a Acked
                  | Some (Gcloud_pubsub.Transient _ as f) ->
                      if attempt < max_attempts then retry := a :: !retry
                      else resolve_ack t a (Failed f)
                  | Some f -> resolve_ack t a (Failed f))
                acks;
              if !retry <> [] then
                spawn t (fun () ->
                    let* () =
                      pause_any t (0.5 *. (2. ** float (attempt - 1)))
                    in
                    unary_acks t ~attempt:(attempt + 1) (List.rev !retry);
                    return ())
          | Error e ->
              let f =
                match e with
                | G.Error e
                  when Option.fold ~none:false ~some:transient_code
                         (Status.code_of_error e) ->
                    Gcloud_pubsub.Transient (Format.asprintf "%a" G.pp_error e)
                | e -> Gcloud_pubsub.Other_failure (Printexc.to_string e)
              in
              List.iter (fun a -> resolve_ack t a (Failed f)) acks);
          t.requests <- t.requests - 1;
          changed t;
          return ())

    let unary_modacks t seconds leases =
      t.requests <- t.requests + 1;
      spawn t (fun () ->
          let ids = List.map (fun l -> l.m.ack_id) leases in
          let* r =
            unary_call t (fun () ->
                let* _ =
                  C.unary ~timeout:60. ~request_params:(request_params t) t.ch
                    Rpc.Subscriber.modify_ack_deadline
                    (V1.ModifyAckDeadlineRequest.make ~subscription:t.name
                       ~ack_ids:ids ~ack_deadline_seconds:seconds ())
                in
                return ())
          in
          (match r with
          | Ok failures when seconds > 0 ->
              List.iter
                (fun (id, f) ->
                  let l =
                    match Hashtbl.find_opt t.held id with
                    | Some l -> Some l
                    | None -> Hashtbl.find_opt t.acking id
                  in
                  match (f, l) with
                  | Gcloud_pubsub.Invalid_ack_id, Some l -> lose t l
                  | _ -> ())
                failures
          | _ -> ());
          t.requests <- t.requests - 1;
          changed t;
          return ())

    (* Ops sent by unary calls: acks, nacks, extensions (of leases still
       held), grouped. *)
    let unary t ops =
      let acks = List.filter_map (function Ack a -> Some a | _ -> None) ops in
      let acks =
        List.filter (fun a -> a.result.v = None || not (exactly_once t)) acks
      in
      List.iter (unary_acks t) (chunks t.s.max_ack_batch acks);
      let nacks =
        List.filter_map (function Nack l -> Some l | _ -> None) ops
      in
      List.iter (unary_modacks t 0) (chunks t.s.max_ack_batch nacks);
      let by_seconds = Hashtbl.create 7 in
      List.iter
        (function
          | Extend (l, secs)
            when (is_held t l || Hashtbl.mem t.acking l.m.ack_id) && not l.lost
            ->
              Hashtbl.replace by_seconds secs
                (l
                :: Option.value ~default:[] (Hashtbl.find_opt by_seconds secs))
          | _ -> ())
        ops;
      Hashtbl.iter
        (fun secs ls ->
          List.iter (unary_modacks t secs)
            (chunks t.s.max_ack_batch (List.rev ls)))
        by_seconds

    (* {2 Streams: writing} *)

    let request_of r =
      let acks, mods =
        List.fold_left
          (fun (a, m) -> function
            | Ack x -> (x.lease.m.ack_id :: a, m)
            | Nack l -> (a, (l.m.ack_id, 0) :: m)
            | Extend (l, s) -> (a, (l.m.ack_id, s) :: m))
          ([], []) r.ops
      in
      let mods = List.rev mods in
      V1.StreamingPullRequest.make ~ack_ids:(List.rev acks)
        ~modify_deadline_ack_ids:(List.map fst mods)
        ~modify_deadline_seconds:(List.map snd mods)
        ?stream_ack_deadline_seconds:r.stream_deadline ()

    let call_ended call =
      match
        Gcloud_grpc.Connection.final (C.Call.current (C.Stream.call call))
      with
      | Some _ -> true
      | None -> false
      | exception Invalid_argument _ -> true

    (* What a stream was given and may not have processed: sent again by
       unary calls, apart from nacks written (sent again, a nack could
       reach the message's next delivery; not sent, the message comes back
       after its deadline). *)
    let reroute t s =
      let outbox =
        Queue.fold (fun acc r -> List.rev_append r.ops acc) [] s.outbox
      in
      Queue.clear s.outbox;
      let sent =
        List.filter
          (function Nack _ -> false | Ack _ | Extend _ -> true)
          (List.concat_map snd s.sent)
      in
      s.sent <- [];
      List.iter
        (function
          | Ack a -> Hashtbl.remove t.awaiting a.lease.m.ack_id | _ -> ())
        sent;
      unary t (sent @ List.rev outbox)

    let written t s (r : request) =
      s.last_sent <- R.now ();
      Option.iter (fun d -> s.deadline_sent <- d) r.stream_deadline;
      bump t (fun st -> { st with stream_requests = st.stream_requests + 1 });
      if r.ops <> [] then begin
        List.iter
          (function
            | Ack a when exactly_once t ->
                Hashtbl.replace t.awaiting a.lease.m.ack_id a
            | Ack a -> resolve_ack t a Acked
            | Nack _ | Extend _ -> ())
          r.ops;
        t.batch_id <- t.batch_id + 1;
        let id = t.batch_id in
        s.sent <- (id, r.ops) :: s.sent;
        ignore
          (R.timer t.scope t.s.confirm_timeout (fun () ->
               match List.assoc_opt id s.sent with
               | None -> ()
               | Some ops ->
                   s.sent <- List.remove_assoc id s.sent;
                   (* Exactly-once acks still unconfirmed: by unary
                      calls. *)
                   let late =
                     List.filter_map
                       (function
                         | Ack a when Hashtbl.mem t.awaiting a.lease.m.ack_id ->
                             Hashtbl.remove t.awaiting a.lease.m.ack_id;
                             Some (Ack a)
                         | _ -> None)
                       ops
                   in
                   if late <> [] then (
                     if t.st.confirmations = 0 then t.unconfirmed <- true;
                     unary t late);
                   changed t)
            : unit -> unit)
      end

    let rec write_loop t s gen call =
      match Queue.take_opt s.outbox with
      | None ->
          s.writing <- false;
          changed t;
          return ()
      | Some r ->
          let* ok =
            R.catch
              (fun () ->
                let* () = C.Stream.send call (request_of r) in
                return (not (call_ended call)))
              (fun _ -> return false)
          in
          if ok && s.gen = gen then (
            written t s r;
            write_loop t s gen call)
          else (
            (* The stream has ended: this request and those after it go by
               unary calls, and its reader reads the end. *)
            s.writing <- false;
            s.broken <- true;
            Queue.push r s.outbox;
            (if s.gen = gen then reroute t s
             else
               let ops =
                 Queue.fold (fun acc r -> List.rev_append r.ops acc) [] s.outbox
               in
               Queue.clear s.outbox;
               unary t (List.rev ops));
            changed t;
            return ())

    let usable s = s.call <> None && (not s.half_closed) && not s.broken

    let enqueue t s r =
      Queue.push r s.outbox;
      if not s.writing then
        match s.call with
        | Some call ->
            s.writing <- true;
            let gen = s.gen in
            spawn t (fun () -> write_loop t s gen call)
        | None -> ()

    let pick_stream t =
      let n = Array.length t.streams in
      let rec go i =
        if i >= n then None
        else
          let s = t.streams.((t.next_stream + i) mod n) in
          if usable s then (
            t.next_stream <- (t.next_stream + i + 1) mod n;
            Some s)
          else go (i + 1)
      in
      if t.phase = Closing || t.phase = Stopped then None else go 0

    (* {2 Batching} *)

    let route t ops =
      let acks, ops =
        if t.unconfirmed && exactly_once t then
          List.partition (function Ack _ -> true | _ -> false) ops
        else ([], ops)
      in
      if acks <> [] then unary t acks;
      if ops <> [] then
        match pick_stream t with
        | Some s -> enqueue t s { ops; stream_deadline = None }
        | None -> unary t ops

    let flush t =
      let ops = List.rev t.pending in
      t.pending <- [];
      t.pending_count <- 0;
      t.pending_bytes <- 0;
      (* Requests of at most max_ack_batch ids and max_request_bytes. *)
      let rec cut acc cur n b = function
        | [] -> List.rev (if cur = [] then acc else List.rev cur :: acc)
        | op :: rest ->
            let ob = id_bytes (op_id op) in
            if
              cur <> [] && (n >= t.s.max_ack_batch || b + ob > max_request_bytes)
            then cut (List.rev cur :: acc) [ op ] 1 ob rest
            else cut acc (op :: cur) (n + 1) (b + ob) rest
      in
      List.iter (route t) (cut [] [] 0 0 ops)

    let queue_op t op =
      let ob = id_bytes (op_id op) in
      if t.pending <> [] && t.pending_bytes + ob > max_request_bytes then
        flush t;
      t.pending <- op :: t.pending;
      t.pending_count <- t.pending_count + 1;
      t.pending_bytes <- t.pending_bytes + ob;
      if
        t.pending_count >= t.s.max_ack_batch
        || t.pending_bytes >= max_request_bytes
      then flush t
      else if not t.flush_timer then (
        t.flush_timer <- true;
        ignore
          (R.timer t.scope t.s.ack_delay (fun () ->
               t.flush_timer <- false;
               flush t)
            : unit -> unit))

    (* {2 Leases} *)

    let fold_leases t f acc =
      Hashtbl.fold f t.acking (Hashtbl.fold f t.held acc)

    let rec schedule_leases t =
      if t.phase <> Stopped then
        let next =
          fold_leases t
            (fun _ l acc -> if l.lost then acc else Float.min acc l.extend_at)
            infinity
        in
        if next < infinity then
          match t.lease_timer with
          | Some (at, _) when at <= next -> ()
          | other ->
              Option.iter (fun (_, cancel) -> cancel ()) other;
              let cancel =
                R.timer t.scope
                  (Float.max 0. (next -. R.now ()))
                  (fun () ->
                    t.lease_timer <- None;
                    extend t)
              in
              t.lease_timer <- Some (next, cancel)

    and extend t =
      if t.phase <> Stopped then begin
        let now = R.now () in
        let d = current_deadline t in
        let due =
          fold_leases t
            (fun _ l acc ->
              if (not l.lost) && l.extend_at <= now +. 1. then l :: acc else acc)
            []
        in
        let due =
          List.sort (fun a b -> compare a.received_at b.received_at) due
        in
        List.iter
          (fun l ->
            let left = l.received_at +. t.s.max_extension -. now in
            if left <= 0.5 then lose t l
            else
              let secs = min d (int_of_float (Float.ceil left)) in
              l.expires <- now +. float secs;
              l.extend_at <-
                (if secs < d then l.received_at +. t.s.max_extension
                 else l.expires -. margin secs);
              bump t (fun s -> { s with extensions = s.extensions + 1 });
              queue_op t (Extend (l, secs)))
          due;
        if due <> [] then flush t;
        schedule_leases t
      end

    (* {2 Handing out} *)

    (* The message after [l] of its ordering key, if any, becomes ready. *)
    let advance_key t l =
      if l.keyed then
        let key = l.m.ordering_key in
        match Hashtbl.find_opt t.keys key with
        | None -> ()
        | Some q ->
            let rec next () =
              match Queue.take_opt q with
              | Some l' when l'.dropped -> next ()
              | Some l' -> Queue.push l' t.ready
              | None -> Hashtbl.remove t.keys key
            in
            next ()

    let rec pop_ready t =
      match Queue.take_opt t.ready with
      | None -> None
      | Some l when l.dropped || not (is_held t l) ->
          advance_key t l;
          pop_ready t
      | Some l -> Some l

    let enqueue_ready t l =
      if not l.keyed then Queue.push l t.ready
      else
        match Hashtbl.find_opt t.keys l.m.ordering_key with
        | Some q -> Queue.push l q
        | None ->
            Hashtbl.replace t.keys l.m.ordering_key (Queue.create ());
            Queue.push l t.ready

    let hand t l =
      l.handed <- true;
      t.handed_out <- t.handed_out + 1

    let nack_lease t l =
      remove_held t l;
      bump t (fun s -> { s with nacked = s.nacked + 1 });
      queue_op t (Nack l)

    (* Settles a message held: [`Ack], [`Nack], or [`Drop] (its lease let
       go). *)
    let settle t l how =
      if is_held t l then begin
        let now = R.now () in
        remove_held t l;
        (match how with
        | `Ack result ->
            Distribution.record t.dist (now -. l.received_at);
            if exactly_once t then Hashtbl.replace t.acking l.m.ack_id l;
            queue_op t (Ack { lease = l; result })
        | `Nack ->
            bump t (fun s -> { s with nacked = s.nacked + 1 });
            queue_op t (Nack l)
        | `Drop -> l.lost <- true);
        (match how with
        | (`Nack | `Drop) when l.keyed -> (
            (* The messages of its key received after it: nacked, so that
               they come again after it. *)
            match Hashtbl.find_opt t.keys l.m.ordering_key with
            | Some q ->
                Hashtbl.remove t.keys l.m.ordering_key;
                Queue.iter (fun l' -> if not l'.dropped then nack_lease t l') q
            | None -> ())
        | _ -> advance_key t l);
        changed t
      end
      else match how with `Ack result -> fill result Expired | _ -> ()

    (* {2 Streams: reading} *)

    let receive t s (r : V1.StreamingPullResponse.t) =
      s.responded <- true;
      (match r.subscription_properties with
      | Some p ->
          let props =
            (p.exactly_once_delivery_enabled, p.message_ordering_enabled)
          in
          if t.props <> Some props then (
            let was_eod = exactly_once t in
            t.props <- Some props;
            report t
              (Properties { exactly_once = fst props; ordering = snd props });
            if fst props && not was_eod then
              (* Leases of 60 s at least: extended at once. *)
              let now = R.now () in
              Hashtbl.iter
                (fun _ l -> l.extend_at <- Float.min l.extend_at now)
                t.held)
      | None -> ());
      (match r.acknowledge_confirmation with
      | Some c ->
          let confirm ids r =
            List.iter
              (fun id ->
                match Hashtbl.find_opt t.awaiting id with
                | Some a -> (
                    Hashtbl.remove t.awaiting id;
                    t.unconfirmed <- false;
                    bump t (fun s ->
                        { s with confirmations = s.confirmations + 1 });
                    match r with
                    | `Done x -> resolve_ack t a x
                    | `Retry -> unary t [ Ack a ])
                | None -> ())
              ids
          in
          confirm c.ack_ids (`Done Acked);
          confirm c.invalid_ack_ids
            (`Done (Failed Gcloud_pubsub.Invalid_ack_id));
          confirm c.unordered_ack_ids
            (`Done (Failed (Gcloud_pubsub.Other_failure "UNORDERED_ACK_ID")));
          confirm c.temporary_failed_ack_ids `Retry
      | None -> ());
      (match r.modify_ack_deadline_confirmation with
      | Some c ->
          List.iter
            (fun id -> Option.iter (lose t) (Hashtbl.find_opt t.held id))
            c.invalid_ack_ids
      | None -> ());
      if r.received_messages <> [] then begin
        let now = R.now () in
        let d = s.deadline_sent in
        let want = current_deadline t in
        List.iter
          (fun rm ->
            let m = message_of_proto rm in
            let bytes =
              List.fold_left
                (fun n (k, v) -> n + String.length k + String.length v)
                (String.length m.data) m.attributes
            in
            let l =
              {
                m;
                bytes;
                received_at = now;
                keyed = ordering t && m.ordering_key <> "";
                expires = now +. float d;
                extend_at =
                  (if want <> d then now else now +. float d -. margin d);
                handed = false;
                lost = false;
                dropped = false;
              }
            in
            bump t (fun s -> { s with received = s.received + 1 });
            if t.phase <> Running then (
              bump t (fun s -> { s with nacked = s.nacked + 1 });
              queue_op t (Nack l))
            else (
              Hashtbl.replace t.held m.ack_id l;
              t.bytes <- t.bytes + bytes;
              let n = Hashtbl.length t.held in
              if n > t.st.max_held then
                bump t (fun s -> { s with max_held = n });
              enqueue_ready t l))
          r.received_messages;
        schedule_leases t
      end;
      changed t

    let per_stream t total =
      if total <= 0 then 0
      else
        let n = Array.length t.streams in
        max 1 ((total + n - 1) / n)

    let rec heartbeat t s gen () =
      if s.gen = gen && usable s && t.phase <> Stopped then begin
        let now = R.now () in
        let quiet = now -. s.last_sent in
        if quiet >= t.s.heartbeat -. 1e-6 then (
          let d = current_deadline t in
          let stream_deadline =
            if d <> s.deadline_sent then (
              s.deadline_sent <- min s.deadline_sent d;
              Some d)
            else None
          in
          s.last_sent <- now;
          enqueue t s { ops = []; stream_deadline });
        let next = Float.max 0.01 (s.last_sent +. t.s.heartbeat -. now) in
        ignore (R.timer t.scope next (heartbeat t s gen) : unit -> unit)
      end

    let fatal_error t e = if t.fatal = None then t.fatal <- Some e

    let rec stream_loop t s =
      if t.phase <> Running then (
        s.loop_done <- true;
        changed t;
        return ())
      else
        let d = current_deadline t in
        let init =
          V1.StreamingPullRequest.make ~subscription:t.name
            ~stream_ack_deadline_seconds:d ~client_id:t.cid
            ~max_outstanding_messages:(per_stream t t.s.max_outstanding)
            ~max_outstanding_bytes:(per_stream t t.s.max_outstanding_bytes)
            ()
        in
        let* r =
          R.catch
            (fun () ->
              let* call =
                C.bidi_streaming ~request_params:(request_params t)
                  ~max_receive:t.s.max_receive t.ch
                  Rpc.Subscriber.streaming_pull
              in
              R.catch
                (fun () ->
                  let* () = C.Stream.send call init in
                  return (Ok call))
                (fun e ->
                  C.Stream.cancel call;
                  return (Error e)))
            (fun e -> return (Error e))
        in
        match r with
        | Error e -> ended t s ~opened:false (status_of_exn e)
        | Ok call when t.phase <> Running ->
            C.Stream.cancel call;
            s.loop_done <- true;
            changed t;
            return ()
        | Ok call ->
            let now = R.now () in
            s.gen <- s.gen + 1;
            s.call <- Some call;
            s.half_closed <- false;
            s.broken <- false;
            s.opened_at <- now;
            s.responded <- false;
            s.last_sent <- now;
            (* Exactly-once acks try the streams again. *)
            t.unconfirmed <- false;
            s.deadline_sent <- d;
            bump t (fun st ->
                { st with streams_opened = st.streams_opened + 1 });
            report t (Stream_opened s.index);
            ignore
              (R.timer t.scope t.s.heartbeat (heartbeat t s s.gen)
                : unit -> unit);
            changed t;
            read_loop t s call

    and read_loop t s call =
      let* () =
        wait_until t (fun () ->
            s.broken || s.half_closed || t.phase = Closing || t.phase = Stopped
            || (t.phase = Running && room t))
      in
      let* r =
        R.catch
          (fun () -> C.Stream.next call)
          (fun e -> return (`End (status_of_exn e)))
      in
      match r with
      | `Message resp ->
          receive t s resp;
          read_loop t s call
      | `Timeout -> read_loop t s call
      | `End st -> ended t s ~opened:true st

    and ended t s ~opened (st : Status.t) =
      let responded = opened && s.responded in
      let worked =
        opened && (s.responded || R.now () -. s.opened_at >= t.s.heartbeat)
      in
      s.gen <- s.gen + 1;
      s.call <- None;
      s.broken <- false;
      reroute t s;
      changed t;
      if t.phase <> Running then (
        s.loop_done <- true;
        changed t;
        return ())
      else if retryable st ~responded then (
        if worked then Backoff.succeeded s.backoff;
        let delay =
          if worked && st.code = Code.Ok then 0.
          else Backoff.failed s.backoff ~random:(Random.State.float t.random 1.)
        in
        report t
          (Stream_ended
             { stream = s.index; status = st; reopen_in = Some delay });
        let* () = if delay > 0. then pause t delay else return () in
        stream_loop t s)
      else (
        report t
          (Stream_ended { stream = s.index; status = st; reopen_in = None });
        fatal_error t (G.Error (Status.to_error st));
        s.loop_done <- true;
        changed t;
        shutdown t ~grace:0.)

    (* {2 Stopping} *)

    and half_close t =
      Array.iter
        (fun s ->
          match s.call with
          | Some call when not s.half_closed ->
              s.half_closed <- true;
              spawn t (fun () ->
                  R.catch
                    (fun () -> C.Stream.close_send call)
                    (fun _ -> return ()))
          | _ -> ())
        t.streams

    and shutdown t ~grace =
      if t.phase <> Running then
        let* _ = read t.finished in
        return ()
      else begin
        t.phase <- Draining;
        (* Nothing more received: the streams are half-closed (the server
           ends them), what is sent goes by unary calls. *)
        half_close t;
        (* Messages not handed out: nacked. *)
        let rec drain () =
          match Queue.take_opt t.ready with
          | Some l ->
              if is_held t l && not l.handed then settle t l `Nack;
              drain ()
          | None -> ()
        in
        drain ();
        Hashtbl.iter
          (fun _ q ->
            Queue.iter (fun l -> if is_held t l then nack_lease t l) q)
          t.keys;
        Hashtbl.reset t.keys;
        changed t;
        let* () = wait_until ~timeout:grace t (fun () -> t.handed_out = 0) in
        (* Messages still handed out: nacked. *)
        let rest = Hashtbl.fold (fun _ l acc -> l :: acc) t.held [] in
        List.iter (fun l -> nack_lease t l) rest;
        flush t;
        let idle () =
          t.pending = []
          && Array.for_all
               (fun s -> Queue.is_empty s.outbox && not s.writing)
               t.streams
          && Hashtbl.length t.awaiting = 0
          && t.requests = 0
        in
        let* () = wait_until ~timeout:(t.s.confirm_timeout +. 30.) t idle in
        t.phase <- Closing;
        changed t;
        half_close t;
        let* () =
          wait_until ~timeout:10. t (fun () ->
              Array.for_all (fun s -> s.loop_done) t.streams)
        in
        Array.iter (fun s -> Option.iter C.Stream.cancel s.call) t.streams;
        let* () =
          wait_until ~timeout:1. t (fun () ->
              Array.for_all (fun s -> s.loop_done) t.streams)
        in
        flush t;
        let* () = wait_until ~timeout:30. t (fun () -> t.requests = 0) in
        t.phase <- Stopped;
        Option.iter (fun (_, cancel) -> cancel ()) t.lease_timer;
        t.lease_timer <- None;
        (* Acks after the stop: not sent. *)
        Hashtbl.iter (fun _ a -> fill a.result Expired) t.awaiting;
        Hashtbl.reset t.awaiting;
        Hashtbl.reset t.acking;
        changed t;
        fill t.finished (match t.fatal with Some e -> Error e | None -> Ok ());
        return ()
      end

    (* {2 Handlers} *)

    let run_handler t handler l =
      hand t l;
      t.running <- t.running + 1;
      if t.running > t.st.max_running then
        bump t (fun s -> { s with max_running = t.running });
      spawn t (fun () ->
          let* r =
            R.catch
              (fun () ->
                let* () = handler l.m in
                return None)
              (fun e -> return (Some e))
          in
          t.running <- t.running - 1;
          (match r with
          | None ->
              bump t (fun s -> { s with handled = s.handled + 1 });
              settle t l (`Ack (ivar ()))
          | Some e ->
              bump t (fun s -> { s with failed = s.failed + 1 });
              report t (Handler_failed (l.m, e));
              settle t l (if t.s.nack_on_error then `Nack else `Drop));
          changed t;
          return ())

    let rec dispatch t handler =
      if t.phase <> Running then return ()
      else if t.running < t.s.max_concurrency then
        match pop_ready t with
        | Some l ->
            run_handler t handler l;
            dispatch t handler
        | None ->
            let* () = wait_cond t.scope t.changed in
            dispatch t handler
      else
        let* () = wait_cond t.scope t.changed in
        dispatch t handler

    (* {2 Creation} *)

    let random_id st =
      String.concat ""
        (List.init 4 (fun _ ->
             Printf.sprintf "%06x" (Random.State.bits st land 0xffffff)))

    let make ?(settings = default) ?project ?(on_event = ignore) ch id scope =
      let name =
        match project with
        | Some project -> Gcloud_pubsub.subscription_name ~project id
        | None when String.starts_with ~prefix:"projects/" id ->
            Gcloud_pubsub.subscription_name ~project:"" id
        | None ->
            invalid_arg
              "Gcloud_pubsub_grpc: a subscription id needs ~project (or give \
               its full name)"
      in
      let s =
        {
          settings with
          streams = max 1 settings.streams;
          max_concurrency = max 1 settings.max_concurrency;
          max_outstanding = max 1 settings.max_outstanding;
          max_outstanding_bytes = max 1 settings.max_outstanding_bytes;
          max_ack_batch = max 1 settings.max_ack_batch;
        }
      in
      let random = Random.State.make_self_init () in
      let t =
        {
          s;
          ch;
          name;
          cid =
            (match s.client_id with Some c -> c | None -> random_id random);
          scope;
          on_event;
          held = Hashtbl.create 64;
          bytes = 0;
          ready = Queue.create ();
          keys = Hashtbl.create 7;
          running = 0;
          handed_out = 0;
          pending = [];
          pending_count = 0;
          pending_bytes = 0;
          flush_timer = false;
          acking = Hashtbl.create 16;
          awaiting = Hashtbl.create 16;
          requests = 0;
          streams =
            Array.init s.streams (fun index ->
                {
                  index;
                  gen = 0;
                  call = None;
                  half_closed = false;
                  broken = false;
                  opened_at = 0.;
                  responded = false;
                  last_sent = 0.;
                  deadline_sent = 10;
                  outbox = Queue.create ();
                  writing = false;
                  sent = [];
                  backoff = Backoff.create s.reopen_backoff;
                  loop_done = false;
                });
          next_stream = 0;
          batch_id = 0;
          unconfirmed = false;
          dist = Distribution.create ();
          props = None;
          lease_timer = None;
          phase = Running;
          fatal = None;
          changed = cond ();
          finished = ivar ();
          st =
            {
              received = 0;
              acked = 0;
              nacked = 0;
              handled = 0;
              failed = 0;
              extensions = 0;
              expired = 0;
              streams_opened = 0;
              stream_requests = 0;
              unary_requests = 0;
              confirmations = 0;
              max_running = 0;
              max_held = 0;
            };
          random;
        }
      in
      Array.iter (fun s -> spawn t (fun () -> stream_loop t s)) t.streams;
      t

    let create ?settings ?project ?on_event ch id =
      R.scoped (fun scope -> make ?settings ?project ?on_event ch id scope)

    let start ?settings ?project ?on_event ch id handler =
      R.scoped (fun scope ->
          let t = make ?settings ?project ?on_event ch id scope in
          spawn t (fun () -> dispatch t handler);
          t)

    let rec next t =
      match t.phase with
      | Running -> (
          match pop_ready t with
          | Some l ->
              hand t l;
              return (Some l.m)
          | None ->
              let* () = wait_cond t.scope t.changed in
              next t)
      | _ -> ( match t.fatal with Some e -> R.fail e | None -> return None)

    let ack t (m : Gcloud_pubsub.message) =
      match Hashtbl.find_opt t.held m.ack_id with
      | Some l when t.phase <> Stopped ->
          let result = ivar () in
          settle t l (`Ack result);
          read result
      | _ -> return Expired

    let nack t (m : Gcloud_pubsub.message) =
      match Hashtbl.find_opt t.held m.ack_id with
      | Some l when t.phase <> Stopped -> settle t l `Nack
      | _ -> ()

    let stop ?(grace = 30.) t = shutdown t ~grace

    let wait t =
      let* r = read t.finished in
      match r with Ok () -> return () | Error e -> R.fail e

    let stats t = t.st
    let running t = t.running
    let held t = (Hashtbl.length t.held, t.bytes)
    let properties t = t.props
    let client_id t = t.cid
  end
end
