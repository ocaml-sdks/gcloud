# Google Cloud APIs from OCaml

- **Google's REST APIs**, generated from their Discovery documents, with
  their documentation: any of them (Compute Engine, Cloud Run, Gmail,
  Drive, Sheets, ...) generated in your own project by `gcloud-gen`,
  normally only the methods you call; packaged, the eight the service
  layers use (Cloud Storage, Pub/Sub, BigQuery, Secret Manager, IAM
  Credentials, Logging, Firestore, Datastore).
- **One API to run them**, with Lwt (natively, and under js_of_ocaml and
  wasm_of_ocaml), Eio or Async: application default credentials, retries,
  pagination, long-running operations, resumable uploads and streamed
  downloads, regional endpoints.
- **gRPC**, for the methods Google serves only over gRPC, with the same
  three runners: Pub/Sub's and BigQuery Storage's messages generated, a
  streaming subscriber over Pub/Sub's `StreamingPull`, and a reader of
  BigQuery Storage's Read API (a table's rows in parallel streams).
- **Service layers** for Cloud Storage, Pub/Sub, Secret Manager, BigQuery,
  Cloud Logging, Firestore, Datastore and Vertex AI: streams, a batching
  publisher and a subscriber loop, typed query rows, a `Logs` reporter,
  typed documents and entities, transactions, and Gemini's generation,
  streamed answers, conversations, function calling and embeddings.

## Status

First release in preparation (0.1.0, not published): the packages are
pinned from this repository. What works was checked against fakes with
the three runners and live in a test project with Lwt and Eio (the
service layers with Async too); [Coverage](doc/coverage.md) says
which APIs are supported and how far each was checked, the
[limits](doc/limits.md) what was not. In short: REST, and gRPC with
Pub/Sub's and BigQuery Storage's messages generated (StreamingPull and a
subscriber over it; the Storage Read API's reader; no layer over the
Storage Write API); server-sent events in the Vertex AI layer only;
the metadata server, workload identity federation and domain-wide
delegation are tested offline only; no mTLS endpoints. The generator,
runtime and runners are [openapi-gen](https://github.com/ocaml-sdks/openapi-gen),
and proto3's JSON codecs [protojson-jsont](https://github.com/ocaml-sdks/protojson-jsont),
not released yet either.

## Install

```sh
opam pin add -n git+https://github.com/ocaml-sdks/gcloud.git
opam install gcloud-lwt openapi-lwt-curl gcloud-api-storage
```

For an API that is not packaged, install `gcloud-gen` and generate the
methods you call in your project ([Generating the APIs you
use](doc/generating.md)): a methods file, the pruned Discovery document
`gcloud-gen --fetch API VERSION --methods FILE` writes, and a dune rule.
The opam files pin the `openapi-*` packages and `protojson-jsont` to the
commits this repository is tested with, the packages of
[navette](https://github.com/ocaml-sdks/navette) (`navette-kit`, which
`openapi-runtime` depends on, and httpc with its drivers, with which the
runners send their requests) as version 0.1 at a commit, for the gRPC
packages `h2` and
`hpack` to a fork, and for `gcloud-bigquery-storage` `avro-simple` to a
fork. OCaml 4.14 or later for `gcloud`, `gcloud-lwt`,
`gcloud-auth-service-account`, `gcloud-auth-consent`, `gcloud-gen`,
`gcloud-services`, `gcloud-services-lwt`, the `gcloud-api-*` packages,
`gcloud-grpc`, `gcloud-grpc-lwt`, `gcloud-proto-pubsub`,
`gcloud-proto-bigquery-storage`, `gcloud-services-grpc`,
`gcloud-services-grpc-lwt`, `gcloud-bigquery-storage` and
`gcloud-bigquery-storage-lwt`; OCaml 5.1 or later for `gcloud-eio`,
`gcloud-async`, `gcloud-services-eio`, `gcloud-services-async`,
`gcloud-grpc-eio`, `gcloud-grpc-async`, `gcloud-services-grpc-eio`,
`gcloud-services-grpc-async`, `gcloud-bigquery-storage-eio` and
`gcloud-bigquery-storage-async`.

Credentials, on a development machine:

```sh
gcloud auth application-default login
gcloud auth application-default set-quota-project PROJECT
```

## A first call

The buckets of the credentials' project, with Lwt (`dune`: `(libraries
gcloud-lwt openapi-lwt-curl gcloud-api-storage.v1 lwt.unix)`;
`openapi-lwt-curl` makes libcurl send the requests, and without a
backend of its own a program gets openapi-lwt's default, httpc):

<!-- example: readme.ml lwt -->
```ocaml
let main () =
  let open Lwt.Syntax in
  let* client = Gcloud_lwt.Client.default () in
  let* project = Gcloud_lwt.Client.project client in
  let project = Option.get project in
  let* buckets =
    Gcloud_lwt.all client (Gcloud_storage_v1.Buckets.list ~project ())
  in
  List.iter
    (fun (b : Gcloud_storage_v1.Bucket.t) ->
      print_endline (Option.value b.name ~default:"?"))
    buckets;
  Lwt.return ()

let () = Lwt_main.run (main ())
```

With Eio (`gcloud-eio`, `eio_main`):

<!-- example: readme.ml eio -->
```ocaml
let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let conn =
    Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
      ~clock:(Eio.Stdenv.clock env) ()
  in
  let client = Gcloud_eio.Client.default conn in
  let project = Option.get (Gcloud_eio.Client.project client) in
  Seq.iter
    (fun (b : Gcloud_storage_v1.Bucket.t) ->
      print_endline (Option.value b.name ~default:"?"))
    (Gcloud_eio.items client (Gcloud_storage_v1.Buckets.list ~project ()))
```

With a service layer (`gcloud-services-lwt`):

<!-- example: readme.ml services -->
```ocaml
let main () =
  let open Lwt.Syntax in
  let* client = Gcloud_lwt.Client.default () in
  let* key = Gcloud_secretmanager_lwt.get client "signing-key" in
  let* _ =
    Gcloud_storage_lwt.Objects.put_string client ~bucket:"my-bucket"
      ~name:"notes/a.txt" "hello"
  in
  let* text =
    Gcloud_storage_lwt.Objects.get_string client ~bucket:"my-bucket"
      ~name:"notes/a.txt"
  in
  let* id =
    Gcloud_pubsub_lwt.publish_one client "events"
      ~attributes:[ ("key-length", string_of_int (String.length key)) ]
      (Option.value text ~default:"")
  in
  Lwt_io.printl id
```

## Documentation

- [Getting started](doc/getting-started.md)
- [Coverage](doc/coverage.md): which Google APIs are supported, by tier,
  and what was checked for each.
- [Authentication](doc/authentication.md): credential sources and what
  was checked live, the checks on credential files, impersonation, ID
  tokens, emulators.
- [Calling the generated API](doc/generated-api.md): names, options and
  plain members, types, pages, long-running operations, errors and
  retries, patches, endpoints, client settings.
- [Uploads and downloads](doc/media.md).
- [Service layers](doc/services.md): [Cloud Storage](doc/services/storage.md),
  [Pub/Sub](doc/services/pubsub.md), [Secret Manager](doc/services/secretmanager.md),
  [BigQuery](doc/services/bigquery.md), [Cloud Logging](doc/services/logging.md),
  [Firestore](doc/services/firestore.md), [Datastore](doc/services/datastore.md),
  [Vertex AI](doc/services/vertexai.md).
- [Generating the APIs you use](doc/generating.md).
- [js_of_ocaml and wasm_of_ocaml](doc/javascript.md).
- [gRPC](doc/grpc.md): the methods Google serves only over gRPC
  (Pub/Sub's StreamingPull, the streaming subscriber of
  [Pub/Sub](doc/services/pubsub.md#the-streaming-subscriber), and the
  Storage Read API's reader of
  [BigQuery](doc/services/bigquery.md#the-storage-read-api)).
- [Limits](doc/limits.md).
- [Examples](examples/): complete programs, which build outside this
  repository.

The documentation site, <https://ocaml-sdks.github.io/gcloud/>, has the
guides and the API documentation of every package (`dune build @doc`
builds it locally).

## Packages

| Package | Contents |
|---|---|
| `gcloud` | `Gcloud_runtime` (what generated code calls), `Gcloud_auth` (credentials), `Gcloud_oauth` (Google's endpoints and checks for `openapi-oauth2`'s consent flow, in `gcloud.oauth`), `Gcloud_media` (uploads and downloads) |
| `gcloud-lwt` | `Gcloud_lwt`: the runner with Lwt; its backend is httpc unless the program links another: `openapi-lwt-curl`, `openapi-lwt-cohttp` (native), `openapi-lwt-js` (fetch) |
| `gcloud-eio` | `Gcloud_eio`: with Eio (httpc) |
| `gcloud-async` | `Gcloud_async`: the runner with Async; its backend is httpc unless the program links `openapi-async-curl` (libcurl) |
| `gcloud-auth-service-account` | RS256 signing for service-account keys, by `openapi-jwt` (mirage-crypto, x509) |
| `gcloud-auth-consent` | The credentials of a user's consent for a program with its own OAuth client (Gmail, Drive, Sheets): the 0600 `authorized_user` file, the browser for Google's authorization page (native; the listener is `openapi-oauth2-loopback`'s) |
| `gcloud-api-<api>` | `gcloud-api-<api>.<version>` (`Gcloud_<api>_<version>`), the APIs the service layers use, one package each: `bigquery` (v2), `datastore` (v1), `firestore` (v1), `iamcredentials` (v1), `logging` (v2), `pubsub` (v1), `secretmanager` (v1), `storage` (v1) |
| `gcloud-services` | The service layers, as functors over a runner: `gcloud-services.storage`, `.pubsub`, `.secretmanager`, `.bigquery`, `.logging`, `.logging-logs`, `.firestore`, `.datastore`, `.vertexai` (with `.vertexai.api`, the part of Vertex AI's API it uses) |
| `gcloud-services-lwt`, `-eio`, `-async` | Their instances (`gcloud-services-lwt.storage`: `Gcloud_storage_lwt`, ...) |
| `gcloud-grpc` | `Gcloud_grpc`: gRPC without I/O (statuses and errors as `Gcloud_runtime`'s, framing, metadata, deadlines, TLS, HTTP/2 connections over the `h2` fork, keepalive, reconnection, typed method descriptors, the client over a runner signature); `gcloud-grpc.fake`, a gRPC server for tests ([gRPC](doc/grpc.md)) |
| `gcloud-grpc-lwt`, `-eio`, `-async` | `Gcloud_grpc_lwt`, `Gcloud_grpc_eio`, `Gcloud_grpc_async`: gRPC channels and calls with each runner, credentials from `gcloud-lwt`, `-eio`, `-async` |
| `gcloud-proto-pubsub` | `Gcloud_proto_pubsub`: Pub/Sub's protobuf messages (`ocaml-protoc-plugin`) and a typed descriptor of each method |
| `gcloud-proto-bigquery-storage` | `Gcloud_proto_bigquery_storage`: BigQuery Storage's protobuf messages (`google.cloud.bigquery.storage.v1`, the Read and Write APIs) and a typed descriptor of each method |
| `gcloud-services-grpc` | The service layers over gRPC, as functors over a gRPC client and a runner: `gcloud-services-grpc.pubsub` (`Gcloud_pubsub_grpc`, Pub/Sub's streaming subscriber over `StreamingPull`) |
| `gcloud-services-grpc-lwt`, `-eio`, `-async` | Their instances (`gcloud-services-grpc-lwt.pubsub`: `Gcloud_pubsub_grpc_lwt`, ...) |
| `gcloud-bigquery-storage` | `Gcloud_bigquery_storage`: the BigQuery Storage Read API's reader, as a functor over a gRPC client and a runner: sessions, streams read in parallel and resumed, Avro rows decoded by `avro-simple` into `Gcloud_bigquery`'s rows |
| `gcloud-bigquery-storage-lwt`, `-eio`, `-async` | Its instances: `Gcloud_bigquery_storage_lwt`, `Gcloud_bigquery_storage_eio`, `Gcloud_bigquery_storage_async` |
| `gcloud-gen` | The generator and its data (the pagination overrides and the annotations made for the 311 preferred API versions: 201 files, for the 200 with long-running operations or proto3 presence to annotate, and `iam` v1): in your project, the methods you call of any API version, or a whole one |

All are released together, with one version.

## Development

How the repository is organised, built, tested and regenerated:
[dev/README.md](dev/README.md); the plan and the decisions:
[PLAN.md](PLAN.md); releasing: [dev/RELEASE.md](dev/RELEASE.md); what is
open: [TODO.md](TODO.md).

## License

ISC ([LICENSE.md](LICENSE.md)). The Discovery documents in `gen/spec`, and
the pruned ones in `examples/generate_subset` and `examples/workspace`,
are Google's, from
[discovery-artifact-manager](https://github.com/googleapis/discovery-artifact-manager)
(Apache-2.0); those of `gen/spec` that `gen/subsets` lists (AI Platform,
Compute Engine, Cloud Run, ...) are pruned to the methods of
`gen/methods/` and the schemas they use (`gcloud-gen --methods`).
