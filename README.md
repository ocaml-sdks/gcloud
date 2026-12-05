# Google Cloud APIs from OCaml

- **Google's REST APIs**, generated from their Discovery documents, with
  their documentation: 23 APIs packaged (Cloud Storage, Pub/Sub, BigQuery,
  Compute Engine, Secret Manager, Cloud Run, Logging, Firestore, Gmail,
  Drive, Sheets, ...), and
  any of the others generated in your own project by `gcloud-gen`.
- **One API to run them**, with Lwt (natively, and under js_of_ocaml and
  wasm_of_ocaml), Eio or Async: application default credentials, retries,
  pagination, long-running operations, resumable uploads and streamed
  downloads, regional endpoints.
- **Service layers** for Cloud Storage, Pub/Sub, Secret Manager, BigQuery,
  Cloud Logging, Firestore, Datastore and Vertex AI: streams, a batching
  publisher and a subscriber loop, typed query rows, a `Logs` reporter,
  typed documents and entities, transactions, and Gemini's generation,
  streamed answers, conversations, function calling and embeddings.

## Status

First release in preparation (0.1.0, not published): the packages are
pinned from this repository. What works was checked against fakes with
the three runners and live in a test project with Lwt and Eio (the
service layers with Async too); the
[limits](doc/limits.md) say what was not. In short: REST only (no gRPC:
no BigQuery Storage API, no Pub/Sub StreamingPull, no streaming RPCs;
server-sent events in the Vertex AI layer only);
the metadata server, workload identity federation and domain-wide
delegation are tested offline only; no mTLS endpoints. The generator,
runtime and runners are [openapi-gen](https://github.com/ocaml-sdks/openapi-gen),
not released yet either.

## Install

```sh
opam pin add -n git+https://github.com/ocaml-sdks/gcloud.git
opam install gcloud-lwt openapi-lwt-curl gcloud-api-storage
```

The opam files pin the `openapi-*` packages to the commit this repository
is tested with. OCaml 4.14 or later for `gcloud`, `gcloud-lwt`,
`gcloud-auth-service-account`, `gcloud-auth-consent`, `gcloud-gen`,
`gcloud-services`, `gcloud-services-lwt` and the `gcloud-api-*` packages; OCaml 5.1 or later
for `gcloud-eio`, `gcloud-async`, `gcloud-services-eio` and
`gcloud-services-async`.

Credentials, on a development machine:

```sh
gcloud auth application-default login
gcloud auth application-default set-quota-project PROJECT
```

## A first call

The buckets of the credentials' project, with Lwt (`dune`: `(libraries
gcloud-lwt openapi-lwt-curl gcloud-api-storage.v1 lwt.unix)`):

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
  let conn =
    Gcloud_eio.conn ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env) ()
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
- [Authentication](doc/authentication.md): credential sources and what
  was checked live, the checks on credential files, impersonation, ID
  tokens, emulators.
- [Calling the generated API](doc/generated-api.md): names, options and
  plain members, types, pages, long-running operations, errors and
  retries, patches, endpoints, per-call settings.
- [Uploads and downloads](doc/media.md).
- [Service layers](doc/services.md): [Cloud Storage](doc/services/storage.md),
  [Pub/Sub](doc/services/pubsub.md), [Secret Manager](doc/services/secretmanager.md),
  [BigQuery](doc/services/bigquery.md), [Cloud Logging](doc/services/logging.md),
  [Firestore](doc/services/firestore.md), [Datastore](doc/services/datastore.md),
  [Vertex AI](doc/services/vertexai.md).
- [Generating the APIs you use](doc/generating.md).
- [js_of_ocaml and wasm_of_ocaml](doc/javascript.md).
- [Limits](doc/limits.md).
- [Examples](examples/): complete programs, which build outside this
  repository.

The API documentation is in the code (`dune build @doc`), the guides
included.

## Packages

| Package | Contents |
|---|---|
| `gcloud` | `Gcloud_runtime` (what generated code calls), `Gcloud_auth` (credentials), `Gcloud_media` (uploads and downloads) |
| `gcloud-lwt` | `Gcloud_lwt`: the runner with Lwt; link a backend: `openapi-lwt-curl`, `openapi-lwt-cohttp` (native), `openapi-lwt-js` (fetch) |
| `gcloud-eio` | `Gcloud_eio`: with Eio (cohttp-eio, tls-eio) |
| `gcloud-async` | `Gcloud_async`: with Async (libcurl) |
| `gcloud-auth-service-account` | RS256 signing for service-account keys (mirage-crypto, x509) |
| `gcloud-auth-consent` | A user's consent for a program with its own OAuth client (Gmail, Drive, Sheets): the loopback listener, the system's randomness, the 0600 credential file (native) |
| `gcloud-api-<api>` | `gcloud-api-<api>.<version>` (`Gcloud_<api>_<version>`), one package per API: `artifactregistry` (v1), `bigquery` (v2), `cloudfunctions` (v2), `cloudkms` (v1), `cloudresourcemanager` (v3), `cloudscheduler` (v1), `cloudtasks` (v2), `compute` (v1), `datastore` (v1), `discovery` (v1), `drive` (v3), `firestore` (v1), `gmail` (v1), `iam` (v1), `iamcredentials` (v1), `logging` (v2), `monitoring` (v3), `pubsub` (v1), `run` (v2), `secretmanager` (v1), `sheets` (v4), `storage` (v1), `sts` (v1) |
| `gcloud-services` | The service layers, as functors over a runner: `gcloud-services.storage`, `.pubsub`, `.secretmanager`, `.bigquery`, `.logging`, `.logging-logs`, `.firestore`, `.datastore`, `.vertexai` (with `.vertexai.api`, the part of Vertex AI's API it uses) |
| `gcloud-services-lwt`, `-eio`, `-async` | Their instances (`gcloud-services-lwt.storage`: `Gcloud_storage_lwt`, ...) |
| `gcloud-gen` | The generator, its data, and `gcloud-gen-fetch`: bindings to any API version in your project |

All are released together, with one version.

## Development

How the repository is organised, built, tested and regenerated:
[dev/README.md](dev/README.md); the plan and the decisions:
[PLAN.md](PLAN.md); releasing: [dev/RELEASE.md](dev/RELEASE.md).

## License

ISC ([LICENSE.md](LICENSE.md)). The Discovery documents in `gen/spec`, and
the pruned one in `examples/generate_subset`, are Google's, from
[discovery-artifact-manager](https://github.com/googleapis/discovery-artifact-manager)
(Apache-2.0); `gen/spec/aiplatform.v1.json` is Vertex AI's, pruned to the
methods of `gen/methods/aiplatform.v1` and the schemas they use
(`gcloud-gen --methods`).
