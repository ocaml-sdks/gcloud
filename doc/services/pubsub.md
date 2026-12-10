# Pub/Sub

`gcloud-services.pubsub` (`Gcloud_pubsub`): topics and subscriptions,
publishing with a batching publisher, pulling with a subscriber loop, over
Pub/Sub's REST API. Written once as a functor (`Gcloud_pubsub.Make`), with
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

Lwt (link a backend, e.g. `openapi-lwt-curl`):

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
  let conn = Gcloud_eio.make ~net:env#net ~clock:env#clock () in
  let client = Gcloud_eio.Client.default conn in
  Eio.Switch.run @@ fun sw ->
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

## The emulator

`Gcloud_pubsub.emulator_base_url ()` reads `PUBSUB_EMULATOR_HOST`
(`localhost:8085`, `[::1]:8432`: host and port, no scheme), as the official
clients do; `Gcloud_pubsub_lwt.emulator_client ()` (Eio: with a `conn`) is
an anonymous client with that base URL. It knows no project: pass
`~project`. Whether the emulator answers the REST API is not verified here
(it was not installed); its documentation does not say (its samples
are a Java gRPC client and a Rust one given an `http://` endpoint), and
lists its limits (no IAM, no `UpdateTopic`, no configurable retention, no
expiry).

## Limits

- **No StreamingPull** (gRPC only): this layer pulls over REST.
  `StreamingPull` itself is callable with the gRPC packages
  ([gRPC](../grpc.md)), without a subscriber loop over it. Each pull is a request; an empty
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
