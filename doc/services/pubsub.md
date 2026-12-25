# Pub/Sub

`gcloud-services.pubsub` (`Gcloud_pubsub`): topics and subscriptions,
publishing with a batching publisher, pulling with a subscriber loop, over
Pub/Sub's REST API. A streaming subscriber over gRPC's `StreamingPull`
is in `gcloud-services-grpc` ([below](#the-streaming-subscriber)). Written once as a functor (`Gcloud_pubsub.Make`), with
an instance per runner: `Gcloud_pubsub_lwt` (`gcloud-services-lwt.pubsub`),
`Gcloud_pubsub_eio` (`gcloud-services-eio.pubsub`), `Gcloud_pubsub_async`
(`gcloud-services-async.pubsub`).

## What it offers

- **Names**: an id (`orders`) with `~project` (default: the client's
  project, `Gcloud_lwt.Client.project`: its `~project`, else the
  credentials', else their quota project) or a full name
  (`projects/P/topics/orders`).
- **Admin**: `create_topic` (labels, message retention, any other member
  through `~config:Topic.t`), `get_topic`, `topic_exists`, `delete_topic`,
  `fold_topics` and the instances' `topics` stream; `create_subscription`
  (pull or push, ack deadline, retention, retain acked, filter, dead-letter
  topic, retry backoff, exactly-once, ordering, expiration, labels,
  `~config`), `get_subscription`, `subscription_exists`,
  `delete_subscription`, `fold_subscriptions`, `subscriptions`;
  `seek_to_time`, `create_snapshot`, `seek_to_snapshot`, `delete_snapshot`,
  `fold_snapshots`.
- **Publishing**: `publish` (one request, one ordering key), `publish_one`,
  and `Publisher`: batches per ordering key cut at a count (100), a size (1
  MB) or a delay (10 ms), at most 10 requests in flight, each `publish`
  giving a promise of the message id (`Lwt.t`, `Eio.Promise.or_exn`,
  `('a, exn) result Deferred.t`). With an ordering key, one batch at a time
  and in order; a failure pauses the key (its waiting messages and new ones
  fail with `Gcloud_pubsub.Paused`) until `Publisher.resume`. `flush`,
  `close`; `Overflow` past 100 MB held. The batching rules are a pure module
  (`Gcloud_pubsub.Batching`).
- **Receiving**: `pull` (waits on the server, about 20 s, when there are no
  messages), `ack`, `nack`, `modify_ack_deadline`, returning the ack ids an
  exactly-once subscription refused (`Invalid_ack_id`, `Transient`,
  `Other_failure`). `Subscriber.start`: a loop pulling with flow control
  (1,000 messages, 100 MiB outstanding), running handlers concurrently (10
  at once), one at a time per ordering key (a failure does not hold the
  key back: the messages after the failed one are handled before it comes
  again, with them; to keep the order, retry within the handler),
  extending leases (60 s at a
  time, for at most an hour), acking on success and nacking on failure,
  reporting events (`Handler_failed`, `Ack_failed`, `Lease_ended`,
  `Pull_failed`, ...); `stop` is graceful (waits for running handlers,
  nacks the others, flushes acks); `wait`, `stats`.
- **Delivery**: at least once. Duplicates happen (redelivery after a nack,
  an expired lease, a lost ack; publish retried after a 5xx or a transport
  error).

## Examples

Lwt (httpc, or a backend that the program links, e.g. `openapi-lwt-cohttp`):

<!-- example: pubsub.ml lwt -->
```ocaml
let ( let* ) = Lwt.bind

module Ps = Gcloud_pubsub_lwt

let main () =
  let* client = Gcloud_lwt.Client.default () in
  let* _ = Ps.create_topic client "orders" in
  let* _ = Ps.create_subscription client ~topic:"orders" "orders-worker" in
  let p = Ps.Publisher.create client "orders" in
  let ids =
    List.init 100 (fun i ->
        Ps.Publisher.publish p (Gcloud_pubsub.outgoing (string_of_int i)))
  in
  let* () = Ps.Publisher.close p in
  let* _ids = Lwt.all ids in
  let s =
    Ps.Subscriber.start client "orders-worker" (fun m ->
        Lwt_io.printlf "%s: %s" m.id m.data)
  in
  let* () = Lwt_unix.sleep 30. in
  Ps.Subscriber.stop s
```

Eio (publishers and subscribers run in a switch):

<!-- example: pubsub.ml eio -->
```ocaml
module Ps = Gcloud_pubsub_eio

let main env =
  Eio.Switch.run @@ fun sw ->
  let conn = Gcloud_eio.make ~sw ~net:env#net ~clock:env#clock () in
  let client = Gcloud_eio.Client.default conn in
  let p = Ps.Publisher.create client "orders" ~sw in
  let id =
    Ps.Publisher.publish p
      (Gcloud_pubsub.outgoing ~ordering_key:"user-1" "hello")
  in
  Ps.Publisher.close p;
  print_endline (Eio.Promise.await_exn id);
  let s =
    Ps.Subscriber.start client "orders-worker" ~sw (fun m ->
        print_endline m.data)
  in
  Eio.Time.sleep env#clock 30.;
  Ps.Subscriber.stop s
```

Async:

<!-- example: pubsub.ml async -->
```ocaml
open Async
module Ps = Gcloud_pubsub_async

let main client =
  let p = Ps.Publisher.create client "orders" in
  let id = Ps.Publisher.publish p (Gcloud_pubsub.outgoing "hello") in
  Ps.Publisher.close p >>= fun () ->
  Ps.await id >>= fun id ->
  print_endline id;
  let s =
    Ps.Subscriber.start client "orders-worker" (fun m ->
        print_endline m.data;
        return ())
  in
  after (Core.Time_float.Span.of_sec 30.) >>= fun () -> Ps.Subscriber.stop s
```

## The streaming subscriber

`gcloud-services-grpc.pubsub` (`Gcloud_pubsub_grpc`): a subscriber over
`StreamingPull`, Pub/Sub's gRPC stream, written once as a functor
(`Gcloud_pubsub_grpc.Make`) with an instance per runner:
`Gcloud_pubsub_grpc_lwt` (`gcloud-services-grpc-lwt.pubsub`),
`Gcloud_pubsub_grpc_eio` (`gcloud-services-grpc-eio.pubsub`),
`Gcloud_pubsub_grpc_async` (`gcloud-services-grpc-async.pubsub`). It
takes a gRPC channel ([gRPC](../grpc.md)) and gives the same
`Gcloud_pubsub.message`s as the REST layer. Compared with the REST
subscriber: messages arrive as they are published, without a request per
batch, and acks and lease extensions travel on the stream (by unary calls
with exactly-once delivery).

- **Two forms**: `Subscriber.start` runs a handler on each message (at
  most `max_concurrency`, 10, at once), acknowledging it when the handler
  returns and nacking it when it fails; `Subscriber.create` and `next`
  give the messages one by one, settled with `ack` and `nack`. `ack`
  returns the outcome: `Acked`, `Failed` (with exactly-once delivery, the
  server refused it: `Invalid_ack_id`, `Transient` after retries, ...), or
  `Expired` (its lease had been let go).
- **Streams**: `streams` (1) streams on the channel's connection, all with
  the subscriber's client id; an empty request every 30 s without one;
  reopened when they end: at once after a stream that worked and ended
  `OK`, otherwise after a delay (0.1 s, doubling, at most 10 s), for
  `UNAVAILABLE`, `DEADLINE_EXCEEDED`, `INTERNAL`, `RESOURCE_EXHAUSTED`,
  `ABORTED`, `CANCELLED`, a lost connection or a reset stream; `NOT_FOUND`,
  `PERMISSION_DENIED`, `INVALID_ARGUMENT`, `FAILED_PRECONDITION` and
  `UNAUTHENTICATED` on a new stream stop the subscriber with that error.
- **Leases**: extended before they end, in batches, for at most
  `max_extension` (an hour) per message; the deadline is the 99th
  percentile of the time messages took, from 10 s (60 s with exactly-once
  delivery) to 600 s.
- **Acks and nacks**: gathered for 100 ms, in requests of at most 2,500
  ids and 512 KiB, on a stream (by unary `Acknowledge` and
  `ModifyAckDeadline` while none is open); a stream's last acks are sent
  again by unary calls when it ends. With exactly-once delivery
  (Pub/Sub tells it with the first response, before any message), acks,
  nacks and lease extensions go by unary `Acknowledge` and
  `ModifyAckDeadline`, batched the same way, never on a stream: an ack's
  outcome is its call's answer (the ids refused, transient refusals
  retried), and an extension refused lets the lease go.
- **Flow control**: at most `max_outstanding` messages (1,000) and
  `max_outstanding_bytes` (100 MiB) held, asked of the server and enforced
  by reading the stream no further.
- **Ordering keys**: one message of a key at a time, in order; other keys
  in parallel.
- **Stopping**: `Subscriber.stop ?grace` (30 s) half-closes the streams,
  nacks the messages waiting, gives the running handlers `grace` seconds,
  nacks the rest, and waits for its last requests. A cancellation does
  the same with `subscribe`: with Lwt, `Gcloud_pubsub_grpc_lwt.subscribe`
  is a promise whose cancellation rejects it at once and stops the
  subscriber in the background; with Eio,
  `Gcloud_pubsub_grpc_eio.subscribe` runs in the calling fibre, whose
  cancellation stops the subscriber (its handlers, in a switch of its
  own, are not cancelled during the grace) and raises once it has
  stopped. A subscriber started with Eio's `~sw` instead ends at once
  when that switch is cancelled (handlers cancelled, acks not sent: its
  messages come back after their deadline). With Async, `stop`.
- **Observing**: `~on_event` (streams opened and ended, the
  subscription's properties, handler failures, refused acks, leases let
  go), `stats`, `running`, `held`.

Lwt:

<!-- example: pubsub.ml streaming-lwt -->
```ocaml
let ( let* ) = Lwt.bind

module Sub = Gcloud_pubsub_grpc_lwt.Subscriber

let main ~project =
  let* ch = Gcloud_grpc_lwt.default_channel "pubsub.googleapis.com" in
  let settings =
    { Gcloud_pubsub_grpc.default with max_outstanding = 200; streams = 2 }
  in
  let s =
    Sub.start ~settings ch ~project "orders-worker" (fun m ->
        Lwt_io.printlf "%s: %s" m.id m.data)
  in
  let* () = Lwt_unix.sleep 30. in
  let* () = Sub.stop ~grace:10. s in
  Gcloud_grpc_lwt.Channel.shutdown ch
```

The pull form, with an exactly-once subscription:

<!-- example: pubsub.ml streaming-pull -->
```ocaml
(* One message of an exactly-once subscription, and its ack's outcome. *)
let take_one ch ~project =
  let s = Sub.create ch ~project "payments-worker" in
  let* m = Sub.next s in
  let* () =
    match m with
    | None -> Lwt.return_unit
    | Some m -> (
        let* r = Sub.ack s m in
        match r with
        | Gcloud_pubsub_grpc.Acked -> Lwt_io.printl "acknowledged"
        | Failed Gcloud_pubsub.Invalid_ack_id ->
            Lwt_io.printl "too late: it will be delivered again"
        | Failed _ | Expired -> Lwt_io.printl "not acknowledged")
  in
  Sub.stop s
```

Eio:

<!-- example: pubsub.ml streaming-eio -->
```ocaml
module Sub = Gcloud_pubsub_grpc_eio.Subscriber

let main ~net ~clock ~project =
  Eio.Switch.run @@ fun sw ->
  let ch =
    Gcloud_grpc_eio.default_channel ~sw ~net ~clock "pubsub.googleapis.com"
  in
  let s =
    Sub.start ~sw ch ~project "orders-worker" (fun m -> print_endline m.data)
  in
  Eio.Time.sleep clock 30.;
  Sub.stop s;
  Gcloud_grpc_eio.Channel.shutdown ch
```

Eio, stopped by a cancellation (the channel's switch is not the one
cancelled, so the stop can still send):

<!-- example: pubsub.ml streaming-eio-subscribe -->
```ocaml
(* Runs until the program is told to end ([stop] resolved): the handlers
   running then have 10 s to finish, their acks are sent. *)
let worker ~net ~clock ~project ~stop =
  Eio.Switch.run @@ fun sw ->
  let ch =
    Gcloud_grpc_eio.default_channel ~sw ~net ~clock "pubsub.googleapis.com"
  in
  Eio.Fiber.first
    (fun () ->
      Gcloud_pubsub_grpc_eio.subscribe ~grace:10. ch ~project "orders-worker"
        (fun m -> print_endline m.data))
    (fun () -> Eio.Promise.await stop);
  Gcloud_grpc_eio.Channel.shutdown ch
```

Async:

<!-- example: pubsub.ml streaming-async -->
```ocaml
open Async
module Sub = Gcloud_pubsub_grpc_async.Subscriber

let main ~project =
  Gcloud_grpc_async.default_channel "pubsub.googleapis.com" >>= fun ch ->
  let s =
    Sub.start ch ~project "orders-worker" (fun m ->
        print_endline m.data;
        return ())
  in
  after (Core.Time_float.Span.of_sec 30.) >>= fun () ->
  Sub.stop s >>= fun () -> Gcloud_grpc_async.Channel.shutdown ch
```

The packages `gcloud-services-grpc`, `-lwt` need OCaml 4.14 or later,
`-eio` and `-async` 5.1. The REST layers do not depend on them (nor on
gRPC, HTTP/2, TLS or protobuf).

## The emulator

`Gcloud_pubsub.emulator_base_url ()` reads `PUBSUB_EMULATOR_HOST`
(`localhost:8085`, `[::1]:8432`: host and port, no scheme), as the official
clients do; `Gcloud_pubsub_lwt.emulator_client ()` (Eio: with a `conn`) is
an anonymous client with that base URL. It knows no project: pass
`~project`. Whether the emulator answers the REST API is not verified here
(it was not installed); its documentation does not say (its samples
are a Java gRPC client and a Rust one given an `http://` endpoint), and
lists its limits (no IAM, no `UpdateTopic`, no configurable retention, no
expiry). For the streaming subscriber, `Gcloud_pubsub_grpc_lwt.emulator_channel
()` (and Eio's, Async's) is a gRPC channel to the same host, in clear and
without credentials; it was not run against the emulator either.

## Limits

- **REST pulls**: this layer pulls over REST (`StreamingPull` is gRPC
  only: the streaming subscriber [above](#the-streaming-subscriber) uses
  it). Each pull is a request; an empty
  subscription answers after about 20 s; leases, acks and nacks are
  separate requests (batched every 100 ms, 1,000 ids each). One pull in
  flight per loop: run several loops for more throughput. A pull in flight
  when `stop` is called is not waited for: its messages are nacked when it
  answers (Lwt, Async) or, cancelled with the switch (Eio), delivered again
  after the ack deadline.
- Pulls in the loop take up to `pull_timeout` (90 s), whatever the
  client's timeout.
- Flow control counts messages exactly, bytes approximately (a pull can
  exceed the byte limit: the API limits counts only).
- Exactly-once: acks are confirmed; transient refusals are retried 3 times,
  then reported with the permanent ones (`Ack_failed`).
- A publisher's or subscriber's state is not protected against parallelism:
  use each from one domain (Eio).
- Retries: reads, `PUT`/`DELETE` and pull, ack, modack, seek and publish are
  retried after 5xx and transport errors (the client's policy); a retried
  create or delete whose first attempt went through answers
  `ALREADY_EXISTS` or `NOT_FOUND`.
- js_of_ocaml: the functor and the Lwt instance build and run (with
  `openapi-lwt-js`); not checked against the service from a browser.

## The generated layer

IAM, schemas, snapshot updates, BigQuery and Cloud Storage subscriptions,
detaching: `Gcloud_pubsub_v1`, run with the same client:

<!-- example: pubsub.ml generated -->
```ocaml
let* policy =
  Gcloud_lwt.run client
    (Gcloud_pubsub_v1.Projects.Topics.get_iam_policy
       ~resource:(Gcloud_pubsub.topic_name ~project "orders")
       ())
in
```

Messages keep the generated value (`m.raw : Received_message.t`), and
`list_topics_op`, `list_subscriptions_op` give the requests the streams run.

### The streaming subscriber's limits

- Messages are handed out before their first deadline is confirmed
  (Google's clients wait for it with exactly-once delivery);
  `protocol_version` is not sent; the flow-control limits cannot change
  while it runs.
- A nack written on a stream that ends is not sent again: the message
  comes back after its deadline (a nack sent with an earlier delivery's
  ack id reaches the next delivery).
- With Eio, the switch of a subscriber started with `~sw`, when
  cancelled, ends it at once: acks not yet sent are lost, and their
  messages are delivered again (`subscribe` stops gracefully instead).
  `subscribe`'s stop is bounded by its grace and the time its last
  requests and the streams' ends are given (about 80 s at most); a
  second cancellation has no effect (Eio cancels a fibre once).
- Not checked against the emulator.
