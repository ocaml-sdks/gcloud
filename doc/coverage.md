# Coverage

Which Google APIs can be called, and how far each is checked. Every API
here is reached through its REST interface, described by its Discovery
document; the tiers go from the broadest (any such API, generated in
your project) to the narrowest (a hand-written layer over one service).

| Tier | APIs | What was checked |
|---|---|---|
| Any API with a Discovery document | Generated in your project by `gcloud-gen` ([Generating the APIs you use](generating.md)) | Every document of the Discovery directory, 523 API versions (the directory lists 528: five do not download), generates, and every generated library compiles (bytecode and native). Their codecs, pages, operations and errors are tested on synthetic documents, not against each API. |
| Large APIs generated whole | Compute Engine, Cloud Run, IAM, STS, Resource Manager, Cloud KMS, Cloud Tasks, Cloud Scheduler, Cloud Functions, Cloud Monitoring, Artifact Registry, Discovery, Gmail, Sheets, Drive, Vertex AI (`aiplatform`) | Generated whole by `gcloud-gen --dune-inc`, as in your project, and compiled, by continuous integration. |
| Packaged APIs | `gcloud-api-storage`, `-pubsub`, `-bigquery`, `-secretmanager`, `-iamcredentials`, `-logging`, `-firestore`, `-datastore` | Generated and built with the repository; called live (next tier); used by the service layers. |
| Called live | Cloud Storage, Pub/Sub, Secret Manager, BigQuery, Cloud Logging, Firestore, Datastore, Compute Engine, Cloud Run, IAM Credentials, Vertex AI, Gmail, Sheets, Drive, the Discovery API, Google's token endpoints | Methods called in a test project (or, for Gmail, Sheets and Drive, a user's account after consent), below. |
| Service layers | `gcloud-services`: Cloud Storage, Pub/Sub, Secret Manager, BigQuery, Cloud Logging, Firestore, Datastore, Vertex AI ([Service layers](services.md)) | Each checked live with Lwt, Eio and Async in a test project, and offline against fakes with the three runners. |
| Over gRPC | Pub/Sub, with `gcloud-grpc-lwt`, `-eio`, `-async` and `gcloud-proto-pubsub` ([gRPC](grpc.md)); its streaming subscriber (`gcloud-services-grpc`) | Called live with the three runners, unary calls, `StreamingPull` and the subscriber ([below](#over-grpc)); the client and the subscriber tested offline against a fake gRPC server. |

## Called live

What the checks call, roughly; the runners they ran with in brackets.
The service layers' guides give the details of each.

- **Cloud Storage** (Lwt, Eio; the layer with Async too; under node with
  `fetch`): buckets and objects, labels and merge patches, folders and
  their long-running operations, preconditions, listings, copy, rewrite
  and compose; simple, multipart and resumable uploads (interrupted and
  resumed), whole, ranged, resumed and gzip downloads; signed URLs (Lwt),
  signed with a key and with IAM Credentials' `signBlob`; anonymous
  reads of a public bucket.
- **Pub/Sub** (Lwt, Eio, Async): topics, subscriptions, snapshots and
  seeks; publishing and pulling, acks, lease extensions, ordering keys,
  exactly-once delivery, dead-lettering; regional endpoints.
- **Secret Manager** (Lwt, Eio, Async): secrets and versions, checksums,
  etags, disabling and destroying versions; a regional secret.
- **BigQuery** (Lwt, Eio, Async): queries with parameters and typed rows,
  dry runs, jobs (polled, failed, cancelled), `insertAll`, a multipart
  load job, `tabledata.list`, dataset patches.
- **Cloud Logging** (Lwt, Eio, Async): entries written directly and by
  the batching writer, read back, listed and polled; logs listed and
  deleted.
- **Firestore** (Lwt, Eio, Async): documents of every value kind,
  writes with preconditions, transforms and masks, queries,
  aggregations, batched writes, transactions; databases created and
  deleted through the same API.
- **Datastore** (Lwt, Eio, Async): entities, lookups, mutations,
  queries, GQL, aggregations, transactions, in named databases.
- **Compute Engine** (Lwt, Eio): about 25 methods: zones, regions,
  machine types, aggregated lists, a network, a disk and an `e2-micro`
  instance created and deleted, their operations, errors, dated API
  versions.
- **Cloud Run** (Lwt, Eio): services created, patched, listed and
  deleted, as long-running operations; regional endpoints.
- **IAM Credentials** (Lwt, Eio): access and ID tokens of an
  impersonated service account; `signBlob` (Lwt).
- **Vertex AI** (Lwt, Eio, Async): Gemini's `generateContent` and
  `streamGenerateContent`, conversations, function calling, JSON mode,
  `countTokens`; embeddings by `embedContent` and `predict`.
- **Gmail, Sheets, Drive** (Lwt, after a user's consent): Gmail's
  profile and messages (read only); a spreadsheet created, updated and
  read; Drive files created (multipart), listed, downloaded, exported and
  deleted.
- **Credentials**: user credentials, service-account keys (the JWT grant
  and self-signed JWTs), impersonation, and the consent flow, against
  Google's token endpoints (Lwt, Eio; the consent flow with Lwt).

Tested offline only, against fakes: the metadata server, workload
identity federation and federated users, domain-wide delegation, and
whatever [Limits](limits.md) lists. Resource Manager was called only to
decode its errors (the API was disabled); the other APIs of the
directory were not called.

## Over gRPC

Pub/Sub over gRPC ([gRPC](grpc.md)): `CreateTopic`, `GetTopic`,
`Publish`, `CreateSubscription`, `ListTopics`, `ListSubscriptions`,
`DeleteSubscription`, `DeleteTopic`, and `StreamingPull` (receiving,
acknowledging, the half-close and its status, a cancellation, a
deadline, a missing subscription), called live with Lwt, Eio and Async
(`checks/grpc`); the client offline against a fake server with the
three runners (TLS with a test CA). The streaming subscriber
(`gcloud-services-grpc`, [Pub/Sub](services/pubsub.md#the-streaming-subscriber)),
live with the three runners (`checks/grpc/subscriber`): messages
acknowledged once each, a nack and the redelivery, a lease extended past
a 10 s deadline, two messages outstanding at most, an ordered
subscription, exactly-once outcomes, a stop with handlers running, idle
streams kept open, a missing subscription; offline on a virtual clock
against Pub/Sub in memory (statuses, GOAWAY, lost connections, backoff,
exactly-once refusals), and with each runner over TLS. What Google offers only over gRPC
for other APIs (BigQuery Storage reads and writes, Cloud Logging's
tail, Firestore's listeners) needs their messages generated first
([gRPC](limits.md#grpc)).

## Outside the Discovery directory

An API outside the Discovery directory that serves its own document, as
Bigtable's data API does, can be generated from that file.
