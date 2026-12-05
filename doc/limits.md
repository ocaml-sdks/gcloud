# Limits

## REST only: no gRPC

Everything here goes through Google's REST (HTTP/JSON) interfaces, from
their Discovery documents. What exists only over gRPC is out of reach:

- BigQuery Storage Read and Write (Arrow/Avro reads of large results,
  exactly-once streaming writes): query results come page by page as JSON;
- Pub/Sub `StreamingPull`: subscribers pull, one request at a time;
- Cloud Logging `entries.tail`, Firestore `Listen` and other server or
  bidirectional streams, Speech streaming recognition;
- Spanner sessions at scale, Bigtable's data API (not in the Discovery
  directory).

Server-sent events over REST (`alt=sse`, e.g. Vertex AI's
`streamGenerateContent`) are not wired either: Discovery does not mark
which methods stream.

## Not tested, or not supported

- **The metadata server, workload identity federation and federated
  users**: tested offline only. (Service-account keys and impersonation
  were checked live with Lwt and Eio, signed URLs with Lwt.)
- **Async** live: through the service layers (all seven were checked
  live with Async, as with Lwt and Eio); the generated APIs' own live
  checks (`live_api`, Compute, media) ran with Lwt and Eio only.
- **mTLS endpoints** (and certificate-bound tokens): not supported; the
  endpoints are listed (`mtls_root_url`), not used.
- **Universe domains** other than `googleapis.com`: offline only.
- **API versions** (Compute's dated interfaces, `x-goog-api-version`):
  chosen per call (an operation's polls then keep the version of the
  method that started it) or per client (a client header, which reaches
  every request, polls included); a client's version replaces
  `with_headers`' too, only a call's `run ~headers` replaces it
  ([API versions](generated-api.md#api-versions)).
- **Batch requests** (`batchPath`): not supported (concurrency does the
  same job; a design: `dev/notes/workspace.md`).
- **Domain-wide delegation** (`~subject`): offline only (a fake token
  endpoint); never run against Google. (A user's consent,
  `gcloud-auth-consent`, was checked live once with Lwt on Linux: Gmail,
  Sheets and Drive.)
- **Executable and AWS subject tokens** of `external_account` files:
  refused (`Unsupported`).
- **Emulators**: the Pub/Sub and Datastore emulators were not tried.
- **`Logs` at `Debug`** with Eio over TLS (`tls.tracing`): the transport's
  messages carry access tokens and bodies (Lwt's cohttp backend over TLS:
  not measured)
  ([Tokens in logs](authentication.md#tokens-in-logs)).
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

23 APIs are packaged; the others are generated in your project
([Generating other APIs](generating.md)). Versions other than the
preferred one of each API are not annotated (their members are options,
their operations' results JSON) unless their annotations are given.
