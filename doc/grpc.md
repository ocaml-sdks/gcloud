# gRPC

Some of Google's methods exist only over gRPC: Pub/Sub's
`StreamingPull`, BigQuery Storage's reads and writes, Firestore's
listeners. The gRPC packages call them, with the same credentials and
errors as the REST runners:

| Package | Contents |
|---|---|
| `gcloud-grpc` | `Gcloud_grpc`: statuses and errors, framing, metadata, deadlines, TLS trust anchors, keepalive and reconnection, typed method descriptors, and the client written once over a small runner signature and httpc's driver for that runner (`Gcloud_grpc.Client.Make`) |
| `gcloud-grpc-lwt` | `Gcloud_grpc_lwt`: with Lwt (OCaml 4.14 or later) |
| `gcloud-grpc-eio` | `Gcloud_grpc_eio`: with Eio (OCaml 5.1 or later) |
| `gcloud-grpc-async` | `Gcloud_grpc_async`: with Async (OCaml 5.1 or later) |
| `gcloud-proto-pubsub` | `Gcloud_proto_pubsub`: Pub/Sub's protobuf messages (`V1`, by [ocaml-protoc-plugin](https://github.com/andersfugmann/ocaml-protoc-plugin)) and a typed descriptor of each of its methods (`Rpc`) |
| `gcloud-proto-bigquery-storage` | `Gcloud_proto_bigquery_storage`: BigQuery Storage's messages, the Read and Write APIs' (`V1`, the package `google.cloud.bigquery.storage.v1`), and a typed descriptor of each method (`Rpc.Big_query_read`, `Rpc.Big_query_write`) |
| `gcloud-services-grpc` | Service layers over gRPC, functors over `Gcloud_grpc.Client.S`: `gcloud-services-grpc.pubsub` (`Gcloud_pubsub_grpc`), Pub/Sub's streaming subscriber ([Pub/Sub](services/pubsub.md#the-streaming-subscriber)) |
| `gcloud-services-grpc-lwt`, `-eio`, `-async` | Their instances: `Gcloud_pubsub_grpc_lwt`, `_eio`, `_async` (Lwt: OCaml 4.14 or later; Eio and Async: 5.1) |
| `gcloud-bigquery-storage` | `Gcloud_bigquery_storage`: the BigQuery Storage Read API's reader, a functor over `Gcloud_grpc.Client.S`, its Avro rows decoded into the REST layer's rows by avro-simple ([BigQuery](services/bigquery.md#the-storage-read-api)); a package of its own, so that the other layers need neither avro-simple nor zarith |
| `gcloud-bigquery-storage-lwt`, `-eio`, `-async` | Its instances: `Gcloud_bigquery_storage_lwt`, `_eio`, `_async` (Lwt: OCaml 4.14 or later; Eio and Async: 5.1) |

HTTP/2 is httpc's ([navette](https://github.com/ocaml-sdks/navette)),
the HTTP client of the REST runners too, with its driver for each runner
(`navette-lwt`, `navette-eio`, `navette-async`). TLS is
[ocaml-tls](https://github.com/mirleft/ocaml-tls) with the system's CA
certificates; the server must choose HTTP/2 (ALPN `h2`).
`gcloud-bigquery-storage`'s opam file pins
[avro-simple](https://github.com/tmcgilchrist/avro-simple), which decodes
BigQuery Storage's Avro rows, to a fork that builds it on OCaml 4.14,
[ocaml-sdks/avro-simple](https://github.com/ocaml-sdks/avro-simple).

## A call

A unary call with Lwt (`dune`: `(libraries gcloud-grpc-lwt
gcloud-proto-pubsub lwt.unix)`; openapi-lwt's backend, httpc, fetches
the tokens):

<!-- example: grpc.ml lwt-unary -->
```ocaml
let ( let* ) = Lwt.bind

let show_topic ~project ~topic =
  let* ch = Gcloud_grpc_lwt.default_channel "pubsub.googleapis.com" in
  let name = Printf.sprintf "projects/%s/topics/%s" project topic in
  let* (t : V1.Topic.t) =
    Gcloud_grpc_lwt.unary ~timeout:30.
      ~request_params:[ ("topic", name) ]
      ch Rpc.Publisher.get_topic
      (V1.GetTopicRequest.make ~topic:name ())
  in
  print_endline t.name;
  Gcloud_grpc_lwt.Channel.shutdown ch
```

`V1` is `Gcloud_proto_pubsub.V1`, `Rpc` is `Gcloud_proto_pubsub.Rpc`. A
channel is an httpc client of its own, with one HTTP/2 connection to a
host at a time, opened at its first call and shared by the calls that
follow; `default_channel` gives it
application default credentials (the token is asked for at each call,
renewed when it is near its expiry, with the quota project as
`x-goog-user-project`). `Gcloud_grpc_lwt.channel ~credentials host`
takes credentials of your own (`Gcloud_lwt.Auth.credentials`).

The descriptor's kind selects the function: `unary`,
`server_streaming`, `client_streaming`, `bidi_streaming`. `timeout`
is the call's deadline in seconds (sent as `grpc-timeout`; the call ends
`DEADLINE_EXCEEDED` here when it passes). `request_params` are the
request's routing fields (`x-goog-request-params`, percent-encoded), as
Google's client libraries send them; `metadata`
(`Gcloud_grpc.Metadata.t`) adds headers (`-bin` names carry bytes).
Messages are encoded and decoded by the descriptor:

<!-- example: grpc.ml lwt-publish -->
```ocaml
let publish ch ~topic messages =
  let messages =
    List.map
      (fun s -> V1.PubsubMessage.make ~data:(Bytes.of_string s) ())
      messages
  in
  Gcloud_grpc_lwt.unary ~timeout:30.
    ~request_params:[ ("topic", topic) ]
    ch Rpc.Publisher.publish
    (V1.PublishRequest.make ~topic ~messages ())
```

## Streams

For Pub/Sub, the streaming subscriber
([Pub/Sub](services/pubsub.md#the-streaming-subscriber)) does what follows
for you: leases, acknowledgements, flow control, reopening; for BigQuery
Storage, the reader ([BigQuery](services/bigquery.md#the-storage-read-api))
reads a session's streams (`ReadRows`, a server stream each) and resumes
them after a failure. The calls
themselves: a bidirectional stream with Eio, `StreamingPull` receives a
subscription's messages, and takes their acknowledgements on the same
stream. Its fibres and connections belong to the switch `sw`:

<!-- example: grpc.ml eio-pull -->
```ocaml
(* Receives messages of a subscription for [seconds], acknowledging
   each. *)
let pull ~sw ~net ~clock ~subscription ~seconds =
  let ch =
    Gcloud_grpc_eio.default_channel ~sw ~net ~clock "pubsub.googleapis.com"
  in
  let stream =
    Gcloud_grpc_eio.bidi_streaming ~timeout:seconds
      ~request_params:[ ("subscription", subscription) ]
      ch Rpc.Subscriber.streaming_pull
  in
  Gcloud_grpc_eio.Stream.send stream
    (V1.StreamingPullRequest.make ~subscription
       ~stream_ack_deadline_seconds:60 ());
  let rec loop () =
    match Gcloud_grpc_eio.Stream.next stream with
    | `Message (r : V1.StreamingPullResponse.t) ->
        List.iter
          (fun (m : V1.ReceivedMessage.t) ->
            Option.iter
              (fun (p : V1.PubsubMessage.t) ->
                print_endline (Bytes.to_string p.data))
              m.message)
          r.received_messages;
        let ack_ids =
          List.map
            (fun (m : V1.ReceivedMessage.t) -> m.ack_id)
            r.received_messages
        in
        Gcloud_grpc_eio.Stream.send stream
          (V1.StreamingPullRequest.make ~ack_ids ());
        loop ()
    | `End (s : Gcloud_grpc.Status.t) ->
        Format.printf "stream ended: %a@." Gcloud_grpc.Status.pp s
    | `Timeout -> loop ()
  in
  loop ()
```

`Stream.send` returns once httpc has written the message: HTTP/2's flow
control makes it wait while the server reads slowly. `Stream.recv` gives
the next message, `None` at the end with `OK`, and raises for another
status; `Stream.next` gives the status as a value, and with `~timeout`
gives up waiting (`Timeout`) without ending the call. `Stream.close_send`
half-closes (Pub/Sub then ends `StreamingPull` with `OK`).

Messages received and not taken wait in the call's queue, up to
`max_queued` bytes (4 MiB by default); beyond, the call stops reading,
HTTP/2 gives the server no more credit, and the server waits: a slow
consumer holds back its stream, not the program's memory. Each call has
its own HTTP/2 window (`window`, 4 MiB); the connection's is 2^31 - 1
bytes, so that a call whose messages are not taken does not hold back
the other calls of its connection. A call then holds at most
`max_queued` bytes of messages, a partial message (`max_receive`) and
its window, and a connection that much per call open on it.

Two behaviours follow from a call's reading only what it has room for:

- A stream reset by the server, or a connection lost, is seen when the
  call reads that far: the messages received before it come first, and
  until then the call's final status is unknown (`Call.final` is
  `None`) and its stream keeps its place on the connection.
- A connection whose server is gone is not noticed while the only call
  open is one whose queue is full: no PING is sent for it until it reads
  again. What the call has received is delivered before the error, so
  a smaller `window` bounds what is read before a dead connection is
  seen; this matters for BigQuery Storage's reader, read slowly.

### Memory

A call read slowly holds its window: the server sends up to `window`
bytes the call has not asked for, kept in memory until it takes them,
whatever `max_queued` is. A process reading two streams from a local
server, a 70 KB message a second each, had 10.8 MiB in use in malloc's
heap with the default window (4 MiB), 4.5 MiB with a window of 1 MiB.
The window of a call read as fast as the server sends stays nearly
empty. The window belongs to the channel: a program that reads some
calls slowly can make their channel with a smaller one, e.g.
`~config:{ Gcloud_grpc.Client.default_config with window = 1 lsl 20 }`
for 1 MiB.

Beyond the calls' buffers, a long-running client's resident memory
follows its live data, with the garbage collector's slack on top. The
major GC frees garbage once per cycle, and a cycle comes after an
allocation proportional to the heap: the garbage between two cycles
grows with the live data. Much of it lives in malloc's heap (blocks over
1 KiB, such as TLS records and messages, and the buffers outside the
OCaml heap), which the process keeps once it has grown. `OCAMLRUNPARAM`
trades collections for memory: `o` (`space_overhead`, 120 by default)
and, on OCaml 5, `M` (`custom_major_ratio`, 44 by default, for the
buffers outside the OCaml heap). As an example, not a bound: a client
of unary calls, bidirectional streams and two slow server streams, its
live data growing to 7 MiB in 15 minutes, ended with 42 MiB of anonymous
resident memory with the defaults (OCaml 5.4), 38 MiB with `o=80`,
35 MiB with `M=10`, and 32 MiB with `M=10,o=80`, the last with 2.4
times as many major collections. With its live data constant, its
memory levelled off within minutes.

## Errors

A status other than `OK` is raised as `Gcloud_runtime.Error`, as the
REST runners raise theirs: the server's as `Api` (the gRPC code mapped
to its HTTP status, `NOT_FOUND`: 404; the details of
`grpc-status-details-bin` decoded as REST errors' details:
`Gcloud_runtime.Details`), this client's (deadline, cancellation,
connection lost) as `Other (Transport "gRPC CODE: message")`.
`Gcloud_grpc.Status.code_of_error` gives the gRPC code of either:

<!-- example: grpc.ml lwt-errors -->
```ocaml
let topic_exists ch ~topic =
  Lwt.catch
    (fun () ->
      let* _ =
        Gcloud_grpc_lwt.unary ch Rpc.Publisher.get_topic
          (V1.GetTopicRequest.make ~topic ())
      in
      Lwt.return true)
    (function
      | Gcloud_runtime.Error e
        when Gcloud_grpc.Status.code_of_error e
             = Some Gcloud_grpc.Code.Not_found ->
          Lwt.return false
      | e -> Lwt.fail e)
```

Calls are not retried, but for two cases where the server did not
process them: a stream the server refused (RST_STREAM REFUSED_STREAM,
or beyond the last stream of a GOAWAY) is sent again, at most twice,
with the messages sent so far (until the first response, up to 1 MiB);
a call refused `UNAUTHENTICATED` before any response is sent once more
with a renewed token. Retrying other failures is the caller's decision,
by method and code.

## Cancellation

- Lwt: cancelling a promise that waits on a call (`Lwt.cancel`, or
  `Lwt.pick`) cancels the call.
- Eio: cancelling a fibre that waits on a call cancels it; when the
  channel's switch ends, its calls and connections end, and a call
  started on the channel afterwards raises `Invalid_argument`.
- Async: `Call.cancel` or `Stream.cancel`; `Call.next ~timeout` waits at
  most that long.

A cancelled call ends `CANCELLED`, and the server gets RST_STREAM
CANCEL. With Lwt:

<!-- example: grpc.ml lwt-cancel -->
```ocaml
(* The next message within [seconds], or the call is cancelled. *)
let next_or_cancel stream seconds =
  let* r =
    Lwt.pick
      [
        Lwt.map Option.some (Gcloud_grpc_lwt.Stream.recv stream);
        Lwt.map (fun () -> None) (Lwt_unix.sleep seconds);
      ]
  in
  Lwt.return (Option.join r)
```

With Async (`Deferred`s; `Gcloud_grpc_async.unary` raises a failed
status to the monitor):

<!-- example: grpc.ml async-unary -->
```ocaml
let topic_names ~project =
  let project = "projects/" ^ project in
  Deferred.bind (Gcloud_grpc_async.default_channel "pubsub.googleapis.com")
    ~f:(fun ch ->
      Deferred.map
        (Gcloud_grpc_async.unary
           ~request_params:[ ("project", project) ]
           ch Rpc.Publisher.list_topics
           (V1.ListTopicsRequest.make ~project ()))
        ~f:(fun (r : V1.ListTopicsResponse.t) ->
          List.map (fun (t : V1.Topic.t) -> t.name) r.topics))
```

## Channels

A channel opens its connection at the first call, and another when it
goes away: the server's GOAWAY (calls started go on to their end), a
failure, the end of the input. Failed attempts wait 1 s, then 1.6 times
longer each time, up to 120 s (±20 %); meanwhile a call fails at once
with `UNAVAILABLE`, unless started with `~wait_for_ready:true`, which
waits (within its deadline). Calls beyond the server's
`SETTINGS_MAX_CONCURRENT_STREAMS` wait for one to end. While calls are
open, a PING follows 30 s without input; without its answer within 20 s
the connection is taken as dead and its calls end `UNAVAILABLE`.
After a call that timed out or was cancelled before its response, a
PING follows too (httpc's), unless the server sent something since the
call went: at most three without a response from the server in between,
after which new calls go to another connection.
`Channel.shutdown ~grace` refuses new calls, lets those open end within
`grace` seconds, then closes the connection. In runs of 75 minutes,
Google's front ends sent GOAWAY to connections an hour old or more
(debug data `max_age`) and when shedding load (`load_shed`); the calls
open went on to their end, a long stream for many minutes more, and
streams went on about 15 minutes past the expiry of the token they were
opened with.

`~on_event` (of `Channel.create`, and of each runner's `channel` and
`default_channel`) reports what happens to the connections
(`Gcloud_grpc.Client.event`): ready, an attempt failed and the delay
before the next, each GOAWAY with its error code and debug data, closed
and why (`None` for an orderly end), keepalive PINGs and their
acknowledgements. `Channel.connections` gives those not closed yet,
with their number, calls in progress, age and whether they are leaving;
`Channel.stats` counts connections opened and failed, GOAWAYs, requests
and PINGs (those after cancels apart); `Call.stats`, a call's messages
received and queued, and whether it reads.

`Gcloud_grpc.Client.config` sets these, and the sizes of calls (the
largest message received, 4 MiB by default as in gRPC, and sent, the
bytes queued per call, each call's HTTP/2 window):

<!-- example: grpc.ml config -->
```ocaml
let config =
  {
    Gcloud_grpc.Client.default_config with
    max_receive = 16 * 1024 * 1024;
    max_queued = 1024 * 1024;
    keepalive = Some { interval = 60.; timeout = 20.; without_calls = false };
  }
```

An emulator speaks HTTP/2 in clear. Credentials go in clear only to this
machine (`localhost`, `127.x.x.x`, `::1`): `Channel.create` raises
`Invalid_argument` otherwise, unless `~allow_http:true`, as the REST
runners do. For Pub/Sub, `Gcloud_pubsub_grpc_lwt.emulator_channel ()`
(and Eio's, Async's) reads `PUBSUB_EMULATOR_HOST` as the official
clients do. By hand:

<!-- example: grpc.ml emulator -->
```ocaml
(* The Pub/Sub emulator (gcloud beta emulators pubsub start): HTTP/2 in
   clear, no credentials. *)
let emulator () =
  Gcloud_grpc_lwt.channel ~transport:Gcloud_grpc.Client.Plain ~port:8085
    "localhost"
```

## Below the typed calls

`Gcloud_grpc_lwt.Call` (and Eio's, Async's) is the same on serialized
messages: `Call.start ch "/google.pubsub.v1.Publisher/Publish"`, then
`send`, `close_send`, `next`, `status`. `Gcloud_grpc.Client.Make` builds
the client over any runner given as `Gcloud_grpc.Client.RUNNER` (a
monad, a callback to wait on, timers) and httpc's driver for it
(`Gcloud_grpc.Client.HTTP`); code written over `Gcloud_grpc.Client.S`
runs on the three.

## Other APIs

The messages of an API come from its `.proto` files in
[googleapis](https://github.com/googleapis/googleapis), compiled by
`protoc` and `ocaml-protoc-plugin` (`gen/gen-proto.sh`, for Pub/Sub and
BigQuery Storage);
the generated code is committed, so building needs neither. A method
descriptor (`Gcloud_grpc.Method.make`) names the service and method and
the codecs of the request and response; with it, any of Google's gRPC
methods can be called. [Limits](limits.md#grpc) lists what is not
supported.
