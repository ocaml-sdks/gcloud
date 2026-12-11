# Pub/Sub's streaming subscriber

The subscriber over `StreamingPull` (`gcloud-services-grpc.pubsub`,
`Gcloud_pubsub_grpc`): its packaging, its design, how it was tested, and
what Pub/Sub did in the live checks.

## Packages

- `gcloud-services-grpc`: the gRPC service layers as functors, one
  library per service (`gcloud-services-grpc.pubsub`), over
  `gcloud-grpc` and the services' protobuf packages
  (`gcloud-proto-pubsub`). OCaml 4.14.
- `gcloud-services-grpc-lwt` (4.14), `-eio`, `-async` (5.1): the
  instances, one library per service (`gcloud-services-grpc-lwt.pubsub`).

The REST layers (`gcloud-services*`) stay without gRPC, h2, TLS or
protobuf: their opam files did not change (checked byte for byte), and
whoever uses only REST installs nothing of gRPC. The gRPC layers depend on
the REST layer of their service where they share types (messages, ack
failures, names: `gcloud-services.pubsub`), never the other way.

The scheme for the gRPC-only layers: a `gcloud-proto-<service>` package
for the messages (Pub/Sub, BigQuery Storage; Logging and Firestore
would follow), and a library in `gcloud-services-grpc` with its
instances (`.logging` for `TailLogEntries`, `.firestore` for `Listen`).
Four packages in all for those layers, whatever their number; the price
is that `gcloud-services-grpc` depends on every `gcloud-proto-*` package
it has a layer for (Pub/Sub's alone, for now). One package per service
(`gcloud-services-grpc-pubsub`, ...) would avoid that at the cost of four
packages per service; the REST layers made the same choice (one
`gcloud-services` package, one library per service). A service whose
gRPC layer brings dependencies of its own, beyond gRPC, protobuf and the
REST layers, gets its own packages, so that the users of the others do
not install them: BigQuery Storage's reader, whose Avro decoder needs
avro-simple and zarith, is `gcloud-bigquery-storage`, with
`gcloud-bigquery-storage-lwt`, `-eio`, `-async`
(`bigquery-storage.md`).

## Design

Written once, as `Make (R : RUNNER) (C : Gcloud_grpc.Client.S)`. The
runner signature is what a scripted runner provides: the monad,
`wait` (a callback registration), `now`, `spawn` and `timer` within a
`scope`, and `'a scoped` for the Eio instance's `~sw`. The offline tests
use test/grpc's Vrun (a virtual clock).

The primary form is the handler (`Subscriber.start`): it is what
Google's clients offer, and it lets the subscriber own concurrency,
ordering keys and the ack; the pull form (`create`, `next`, `ack` with
its outcome) is there for programs that own their loop, and for
exactly-once outcomes (a handler can call `ack` too).

State, per subscriber: the leases held (by ack id), a queue of messages
ready, a queue per ordering key being handled, the operations pending
(acks, nacks, extensions; flushed after `ack_delay`, or at 2,500 ids or
512 KiB), the exactly-once acks awaiting their call's answer (their
leases still extended), and per stream its call, its outbox (requests not
written), and the requests written in the last 5 s (sent again by unary
calls when the stream ends; nacks excepted, see below).

Defaults, and where they come from:

- 1,000 messages, 100 MiB, 10 handlers, an hour of extension, leases
  between 10 s and 600 s (60 s with exactly-once): Google's clients (Go,
  Java, Python) and the REST layer's subscriber.
- Heartbeats every 30 s: Google's clients (Pub/Sub may close a stream idle
  for 60 s).
- Acks every 100 ms, 2,500 ids per request, 512 KiB: the values of
  Google's clients.
- Reopening: 0.1 s doubling to 10 s, ±20 %; at once after a stream that
  worked and ended `OK`. The statuses: those Google's clients retry on
  `StreamingPull`, `UNKNOWN` only when it is not the server's.
- Unary calls: 5 attempts, 0.5 s doubling.
- 5 s: how long a request written on a stream is kept, to be sent again
  by unary calls if the stream ends (an internal constant).

A lease that ends (its `max_extension`, or a refused extension) is
reported (`Lease_expired`); the handler's ack is still sent, and `ack`
returns `Expired` (without exactly-once, it may well take effect: Pub/Sub
accepts an ack of an earlier delivery's id). After `stop`, acks are not
sent.

## Exactly-once delivery: unary calls

With exactly-once delivery, acks, nacks and lease extensions go by unary
`Acknowledge` and `ModifyAckDeadline` calls from the start, never on a
stream, as Google's Go client does. The first version wrote acks on the
stream and waited `confirm_timeout` (5 s) for an
`acknowledge_confirmation` before falling back to a unary `Acknowledge`,
and after one unconfirmed ack sent the next ones by unary calls until a
stream opened. Live, Pub/Sub never sent a confirmation on the stream (see
below), so the first ack of each stream waited 5 s for nothing. The
owner decided on unary calls from the start; `confirm_timeout`, the
`confirmations` stat and the handling of the streams' confirmations went
away (a confirmation that arrives is ignored).

Lease extensions go by unary calls too: their refusals
(`PERMANENT_FAILURE_INVALID_ACK_ID` in the error's details) are then
known, and end the lease (`Lease_expired`; a message not handed out yet
is dropped instead of being handled for an ack that would be refused).
On a stream, a refusal would come only in a
`modify_ack_deadline_confirmation` (the live checks did not record
whether Pub/Sub sends them).
Nacks follow the acks (one rule: everything by unary calls). Heartbeats
and the stream's ack deadline stay on the stream.

There is no window before the properties are known: they come in a
response's `subscription_properties`, which the subscriber reads before
that response's messages, and a message cannot be settled before it is
received. Acks settled before a change of the properties (exactly-once
enabled on a running subscription, told on a reopened stream) are sent
as decided when they are flushed: by unary calls if the change came
first, except those already in another stream's outbox (with several
streams), which are written there and reported `Acked` once written.

## Eio: stopping on a cancellation

Two forms. `Subscriber.start ~sw` puts every fibre of the subscriber
(daemons: streams, timers, unary calls, handlers) in the caller's switch:
cancelling it ends the subscriber at once, as Eio's structure wants
(handlers cancelled, nothing more sent, the messages back after their
deadline). `Gcloud_pubsub_grpc_eio.subscribe` stops gracefully on a
cancellation, as `Gcloud_pubsub_grpc_lwt.subscribe` does: it blocks the
calling fibre, which forks a fibre holding `Switch.run_protected`, the
subscriber's own switch, so that the caller's cancellation does not reach
the handlers; the caller waits for the subscriber's end and, when
cancelled, runs `Subscriber.stop ?grace` under `Cancel.protect`, waits for
the end, then raises the cancellation again. When the protected switch's
body returns, its daemon fibres still running (handlers past the grace)
are cancelled. Eio cancels a context once (a cancelling context ignores
another cancellation, and a protected one is not reached from above), so
a second cancellation cannot cut the stop short: the grace and the
stop's own limits on its last requests bound it. The channel must live in
a switch the cancellation does not reach (`Eio.Fiber.first` cancels only
its fibre); otherwise its connection's fibres are cancelled and the stop
sends nothing.

## Tests

- `test/grpc/services/pubsub/fake_pubsub_grpc.ml`: Pub/Sub's subscriber
  service in memory over `gcloud-grpc.fake`, timed by the test's clock,
  no I/O.
- `test_subscriber.ml`: the functor over Vrun against it, every
  behaviour of the guide (about 220 checks, 0.1 s).
- `runners/`: each runner over localhost TLS (the fake server in a
  thread; the fake's timers are threads taking the server's lock).
- `checks/grpc/subscriber`: live, nine scenarios at once, about two
  minutes per runner, most of it creating and deleting the eighteen
  topics and subscriptions (about 2 s each).

## What Pub/Sub did live

- Exactly-once delivery: `subscription_properties` comes with the first
  response; no `acknowledge_confirmation` ever came on the stream (as in
  the proof of concept). With acks written on the stream and a 5 s wait
  for their confirmation, the first ack took about 6 s; the unary calls
  that followed about 1.1 s each from this machine. With unary calls from
  the start, every ack took 1.04 to 1.18 s (two runs per runner, four
  acks each), the first included, and nothing was written on the stream
  but its opening and heartbeats. A unary `Acknowledge`
  of an id already
  acknowledged on the stream succeeds: the fallback gives no false
  `INVALID_ACK_ID`. A unary `Acknowledge` of an id nacked answers
  `INVALID_ARGUMENT` with `EXACTLY_ONCE_ACKID_FAILURE` (the id as
  `PERMANENT_FAILURE_INVALID_ACK_ID`).
- Nacks: a message nacked comes again about 0.6 s later, on the same
  stream, with an ack id of its own. Yet a `ModifyAckDeadline` of 0 s
  with the first delivery's ack id, sent while the second delivery was
  held, made the message come a third time: a nack of an earlier
  delivery reaches the next one. So a nack written on a stream that ends
  is not sent again by a unary call (sent twice, it could nack a later
  delivery, maybe another subscriber's); it is lost at worst, and the
  message comes back after its deadline.
- Stopping: the first version nacked the waiting messages on the open
  stream, then drained it; Pub/Sub delivered them again at once on that
  stream, and the subscriber nacked them again, for the whole grace
  period (26 deliveries for 10 messages in 3 s), each counting as a
  delivery attempt (towards a dead-letter policy's limit). Stopping now
  half-closes the streams first and sends what follows by unary calls:
  10 deliveries, 10 nacks.
- After a half-close, Pub/Sub ends the stream with `OK` about 2 s later;
  `stop` takes that long.
- Flow control: with `max_outstanding_messages` 2, Pub/Sub never had
  more than 2 outstanding; the ordered subscription received each key's
  messages in order, the handler one at a time per key.
- Leases: a 25 s handler on a 10 s subscription: four extensions of 10
  s, no redelivery.
- Idle streams: with heartbeats, one stream for 75 s; without (a heartbeat
  of 1000 s), Pub/Sub did not end an idle stream within 75 s either (the
  60 s is from Google's clients' comments).
- Eio's `subscribe` cancelled with a handler running (2 s handlers, one at
  a time, four messages): the handler finished, the stop took 2.0 s, the
  three messages waiting reached a second subscriber within 0.4 to 0.8 s,
  and the acknowledged one did not come back (two runs).
- A missing subscription: the stream ends `NOT_FOUND` (from the server)
  within 0.3 s.
- Ordering and exactly-once subscriptions were created with the
  project's existing permissions.

In the soak check (`checks/grpc/soak`, 75 minutes, `grpc.md`, the soak
check): Pub/Sub ended every stream `UNAVAILABLE` after 1,715 to 1,760 s,
and the subscriber opened the next 0.09 to 0.12 s later, nothing lost;
a stream outlived its token by 882 s; the connection's GOAWAY (`max_age`
at an hour, or `load_shed`) left the streams going on the old connection;
messages held 360 s kept their leases, and the one held past
`max_extension` (585 s) came again once let go. The stream's ack deadline
goes with the next request written on it: with heartbeats only, a stream
acknowledging every 2 s kept its first deadline, and every message after
a change of the 99th percentile was extended at once on receipt (77
extensions for 84 messages in a 3-minute run with Eio).

Not seen live: a lost connection, a server sending past the flow-control
limits. They are tested offline only.
