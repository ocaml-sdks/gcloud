# Service layers

For the common tasks of seven services, a small interface over the
generated API, written once as a functor over a runner, with an instance
per runner. Anything the layers do not cover is the generated API, run
with the same client.

| Service | Guide | Library (functor) | Instances | Generated API it uses |
|---|---|---|---|---|
| Cloud Storage | [storage.md](services/storage.md) | `gcloud-services.storage` (`Gcloud_storage`) | `gcloud-services-{lwt,eio,async}.storage` | `gcloud-api-storage.v1`, `gcloud-api-iamcredentials.v1` (signed URLs without a key) |
| Pub/Sub | [pubsub.md](services/pubsub.md) | `gcloud-services.pubsub` (`Gcloud_pubsub`) | `gcloud-services-{lwt,eio,async}.pubsub` | `gcloud-api-pubsub.v1` |
| Secret Manager | [secretmanager.md](services/secretmanager.md) | `gcloud-services.secretmanager` (`Gcloud_secretmanager`) | `gcloud-services-{lwt,eio,async}.secretmanager` | `gcloud-api-secretmanager.v1` |
| BigQuery | [bigquery.md](services/bigquery.md) | `gcloud-services.bigquery` (`Gcloud_bigquery`) | `gcloud-services-{lwt,eio,async}.bigquery` | `gcloud-api-bigquery.v2` |
| Cloud Logging | [logging.md](services/logging.md) | `gcloud-services.logging` (`Gcloud_logging`), `gcloud-services.logging-logs` (a `Logs` reporter) | `gcloud-services-{lwt,eio,async}.logging` | `gcloud-api-logging.v2` |
| Firestore (Native mode) | [firestore.md](services/firestore.md) | `gcloud-services.firestore` (`Gcloud_firestore`) | `gcloud-services-{lwt,eio,async}.firestore` | `gcloud-api-firestore.v1` |
| Datastore (Firestore in Datastore mode) | [datastore.md](services/datastore.md) | `gcloud-services.datastore` (`Gcloud_datastore`) | `gcloud-services-{lwt,eio,async}.datastore` | `gcloud-api-datastore.v1` |

Packages: `gcloud-services` (the functors; depends on the eight API
packages above), `gcloud-services-lwt`, `gcloud-services-eio`,
`gcloud-services-async` (the instances, with the runner's streams: Lwt
streams, Eio flows and sequences, Async pipes). `gcloud-services.logging-logs`
is built where `logs` is installed.

Every layer was checked live with Lwt and Eio (Storage with Async too)
in a test project, and offline against fakes with the three runners
(`checks/services/`, `test/services/`).
