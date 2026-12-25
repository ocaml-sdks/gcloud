# Limits

## gRPC

The generated APIs go through Google's REST (HTTP/JSON) interfaces, from
their Discovery documents. The gRPC packages ([gRPC](grpc.md)) reach
what exists only over gRPC, with the messages of Pub/Sub and BigQuery
Storage generated (`gcloud-proto-pubsub`,
`gcloud-proto-bigquery-storage`); for another API, its messages are to
be generated from its `.proto` files (`gen/gen-proto.sh` does those
two). Not packaged, so out of reach without that step:

- Cloud Logging `entries.tail`, Firestore `Listen` and other server or
  bidirectional streams, Speech streaming recognition;
- Spanner sessions at scale.

Pub/Sub's `StreamingPull` has a subscriber, and BigQuery Storage's
`ReadRows` a reader (`gcloud-services-grpc`, `gcloud-bigquery-storage`;
[Pub/Sub](services/pubsub.md#the-streaming-subscribers-limits) and
[BigQuery](services/bigquery.md#the-storage-read-apis-limits) give their
limits); no other gRPC stream has a layer over it. BigQuery Storage's
Write API (exactly-once streaming writes) has its messages and method
descriptors, no layer.

The gRPC client itself:

- One HTTP/2 connection per channel at a time, made by httpc (the
  host's addresses tried as it does; over TLS, through the proxy of
  `https_proxy`): no pool, no load balancing, no name resolution beyond
  the system's, no mTLS endpoints.
- Calls are not retried, but for streams the server did not process
  (REFUSED_STREAM, GOAWAY) and a token refused once
  (`UNAUTHENTICATED`); no retry policy nor hedging from a service
  config.
- Messages are neither compressed nor accepted compressed.
- Memory for received messages is bounded per call, not per
  connection: a call whose messages are not taken holds up to
  `max_queued` bytes of messages, a partial message of up to
  `max_receive` bytes and its HTTP/2 window (4 MiB each by default)
  before its server stops, and the connection's window (2^31 - 1 bytes)
  does not cap the sum over its calls.
- A stream reset or a connection lost is seen when the call reads that
  far (its status unknown until then, its stream still counted on the
  connection); a connection whose server is gone is not noticed while
  the only call open has a full queue, until it reads again (a smaller
  `window` bounds what it reads first).
- httpc and its drivers (navette) are pinned at a commit, not a
  release; avro-simple, BigQuery Storage's Avro decoder, to a fork
  (`ocaml-sdks/avro-simple`).
- With Async, a Deferred cannot be cancelled: calls are cancelled with
  `Call.cancel`. With Lwt, creating a channel makes SIGPIPE ignored.
- 64-bit integers of the protobuf messages are OCaml `int`s (63 bits).
- Checked live on Pub/Sub (unary calls, `StreamingPull` and the
  streaming subscriber) and BigQuery Storage (the reader: sessions,
  `ReadRows`, `SplitReadStream`), with the three runners; no other API
  was called over gRPC. Over 75 minutes (`checks/grpc/soak`): Google's
  GOAWAY and the next connection, Pub/Sub's streams ended and reopened,
  streams outliving their token. A REFUSED_STREAM, a keepalive timeout, a
  lost connection and BigQuery Storage's retries were seen against the
  fake server only.

The BigQuery Storage Read API's limits, as Google documents them, and
what the reader ([BigQuery](services/bigquery.md#the-storage-read-api))
does about them:

- A `ReadRows` response holds at most 128 MB of rows: the reader's
  `max_receive` (128 MiB) admits it. BigQuery's blocks are much smaller
  in practice.
- A session expires 6 hours or more after its creation
  (`session.expire_time`): its streams then fail with the server's
  status, not retried; a new session is needed.
- A stream not read for an hour may be closed by the server: a reader
  whose blocks are not taken leaves its streams unread.
- Quotas, per project: concurrent `ReadRows` connections (2,000 in the
  US and EU multi-regions, 400 in the other regions), and
  `CreateReadSession` calls per minute and region (5,000), among others.
  A reader opens one `ReadRows` call per stream; `RESOURCE_EXHAUSTED`
  with a `RetryInfo` is retried after its delay, without it the read
  fails.
- Pricing: the Storage Read API's, by the bytes read from the table, not
  a query's; the billing project (`~billing_project`, the table's project
  by default) pays, also for a public table.
- Responses compressed with LZ4 are not asked for, and not read; Arrow
  blocks are handed out undecoded.

Bigtable's data API is not in the Discovery directory, so `gcloud-gen
--fetch` does not find it; the API serves its document itself
(`https://bigtable.googleapis.com/$discovery/rest?version=v2`), and
`gcloud-gen` generates from that file. Its reads (`readRows`) are server
streams (below). It was not called.

Server streams over REST: the Vertex AI layer reads Gemini's
`streamGenerateContent` with `alt=sse`, chunk by chunk as they arrive
([Vertex AI](services/vertexai.md#streaming)), through the runners'
`with_response_body` and openapi-gen's `Openapi_runner.Stream_reader`
and `Stream.sse`. Elsewhere, a generated
operation that streams (Firestore's `runQuery` and `batchGet`, the
annotated ones) reads the whole answer, one JSON array, before returning
it as a list; other APIs' streaming methods are not marked (Discovery
does not say which stream), so their answer, an array, may not decode.
Code that needs another stream incrementally, from a method that
answers server-sent events with `alt=sse`, reads it with the runners'
`stream_with` or `with_stream` and `Openapi_runner.Stream.sse_json`
([Streamed answers](generated-api.md#streamed-answers)).

## Not tested, or not supported

- **The metadata server, workload identity federation and federated
  users**: tested offline only. (Service-account keys and impersonation
  were checked live with Lwt and Eio, signed URLs with Lwt.)
- **Vertex AI**: Gemini on Vertex AI only (no Gemini Developer API
  backend); generation, streaming, conversations, function calling and
  JSON mode checked live with one model (`gemini-3.1-flash-lite`),
  embeddings with two; thoughts, safety blocks, an error in the middle of
  a stream and media parts against a fake only. Not covered by the layer
  (the whole `aiplatform:v1` binding is generated on demand): tuning,
  batch prediction, caches, files, endpoints, Imagen and Veo. 403
  "eligible paid billing account" refusals are not retried
  ([Errors](services/vertexai.md#errors-and-retries)).
- **Async** live: through the service layers (all eight were checked
  live with Async, as with Lwt and Eio); the generated APIs' own live
  checks (`live_api`, Compute, media) ran with Lwt and Eio only.
- **mTLS endpoints** (and certificate-bound tokens): not supported; the
  endpoints are listed (`mtls_root_url`), not used.
- **Universe domains** other than `googleapis.com`: offline only.
- **API versions** (Compute's dated interfaces, `x-goog-api-version`):
  chosen per call (an operation's polls then keep the version of the
  method that started it) or per client (a client header, which reaches
  every request, polls included); a client's version replaces
  `with_headers`' too, only `Client.with_ ~headers` replaces it
  ([API versions](generated-api.md#api-versions)).
- **Batch requests** (`batchPath`): not supported (concurrency does the
  same job).
- **Domain-wide delegation** (`~subject`): offline only (a fake token
  endpoint); never run against Google. (A user's consent:
  `openapi-oauth2`'s flow with Google's client not run against Google
  from gcloud; its `authorized_user` credentials, with Lwt on Linux,
  live: Gmail, Sheets and Drive.)
- **Executable and AWS subject tokens** of `external_account` files:
  refused (`Unsupported`).
- **Emulators**: the Pub/Sub and Datastore emulators were not tried.
- **`Logs` at `Debug`** over TLS with Lwt's cohttp backend, when
  conduit-lwt-unix uses the `tls` library (its default with `tls-lwt`
  installed): the `tls` library's source `tls.tracing` carries access
  tokens, bodies and TLS secrets unless
  `Gcloud_runtime.quiet_tls_tracing ()` follows `Logs.set_level`. httpc
  (Eio's runner, Lwt's and Async's default backend, the gRPC runners)
  keeps that source above `Debug` itself ([Tokens in logs](authentication.md#tokens-in-logs)).
- The APIs beyond those the checks call: generated, compiled and their
  codecs tested on synthetic documents; the APIs with hand-written protos
  are assumed to follow proto3 JSON as the ones checked do. (Compute
  Engine was checked live: its own operations, aggregated lists, errors.)
- **Non-finite doubles** in requests (`NaN`, `Infinity`, written as
  proto3 JSON's strings): stored and read back by Firestore and
  Datastore; parsed by BigQuery (a text that is not a double gives 400
  `TYPE_DOUBLE`), whose one member tried, a view's privacy budget,
  refuses them as values, with the 500 it gives `-1`. Elsewhere
  untried.
- Record members of REST-first APIs are all options; a member that a
  partial response (`fields`, a view) leaves out reads as zero in
  proto-backed APIs.

## Packages

Eight APIs are packaged, those the service layers use; the others are
generated in your project ([Generating the APIs you use](generating.md)),
normally the methods you call. Versions other than the
preferred one of each API are not annotated (their members are options,
their operations' results JSON) unless their annotations are given.
