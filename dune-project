(lang dune 3.18)
(name gcloud)
(generate_opam_files true)
(license ISC)
(authors "Jérôme Vouillon")
(maintainers "Jérôme Vouillon <jerome.vouillon@gmail.com>")
(source (github ocaml-sdks/gcloud))
(maintenance_intent "(latest)")

; As openapi-gen's: the runtime and credentials in one package, a package
; per runner, and what needs more dependencies apart; one package per API
; (generated, below). The openapi-* packages are not released: their
; commit is vendor/OPENAPI_GEN_VERSION, pinned by the opam files' templates
; (dev/openapi-gen-pin.sh). Tests are in the most downstream package they
; link.

(package
 (name gcloud)
 (synopsis "Google Cloud APIs from OCaml: runtime, credentials, media")
 (description "Gcloud_runtime (what generated code calls: Google's errors and their details, pages, long-running operations, endpoints), Gcloud_auth (application default credentials, over any runner) and Gcloud_media (uploads and downloads). The APIs are the gcloud-api-* packages; run their operations with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (jsont (>= 0.4.0)) (bytesrw (>= 0.1.0))
  (ptime (>= 1.1.0)) openapi-runtime))

(package
 (name gcloud-lwt)
 (synopsis "Run Google API operations with Lwt, natively and in JavaScript")
 (description "openapi-lwt's runner with Google's credentials, endpoints, pages, operations and media. openapi-lwt is a dune virtual library: link one of openapi-lwt-curl, openapi-lwt-cohttp (native) or openapi-lwt-js (js_of_ocaml / wasm_of_ocaml).")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) openapi-runtime
  openapi-lwt (lwt (>= 5.7.0))
  (openapi-lwt-curl :with-test) (openapi-lwt-cohttp :with-test) (logs :with-test)
  (gcloud-auth-service-account (and (= :version) :with-test))
  (gcloud-api-compute (and (= :version) :with-test))
  (gcloud-api-drive (and (= :version) :with-test))
  (gcloud-api-gmail (and (= :version) :with-test))
  (gcloud-api-logging (and (= :version) :with-test))
  (gcloud-api-pubsub (and (= :version) :with-test))
  (gcloud-api-run (and (= :version) :with-test))
  (gcloud-api-sheets (and (= :version) :with-test))
  (gcloud-api-storage (and (= :version) :with-test))))

(package
 (name gcloud-eio)
 (synopsis "Run Google API operations with Eio")
 (description "openapi-eio's runner (cohttp-eio, tls-eio) with Google's credentials, endpoints, pages, operations and media.")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) openapi-runtime
  openapi-eio (eio (>= 1.0)) (x509 (>= 1.0.0))
  (eio_main :with-test) (logs :with-test)
  (gcloud-auth-service-account (and (= :version) :with-test))
  (gcloud-api-compute (and (= :version) :with-test))
  (gcloud-api-logging (and (= :version) :with-test))
  (gcloud-api-pubsub (and (= :version) :with-test))
  (gcloud-api-run (and (= :version) :with-test))
  (gcloud-api-storage (and (= :version) :with-test))))

(package
 (name gcloud-async)
 (synopsis "Run Google API operations with Async")
 (description "openapi-async's runner (libcurl in Async's thread pool) with Google's credentials, endpoints, pages, operations and media.")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) openapi-runtime
  openapi-async (async_kernel (>= v0.16)) (core (>= v0.16))
  (async_unix (and (>= v0.16) :with-test)) (logs :with-test)
  (gcloud-auth-service-account (and (= :version) :with-test))
  (gcloud-api-compute (and (= :version) :with-test))
  (gcloud-api-logging (and (= :version) :with-test))
  (gcloud-api-pubsub (and (= :version) :with-test))
  (gcloud-api-run (and (= :version) :with-test))
  (gcloud-api-storage (and (= :version) :with-test))))

(package
 (name gcloud-auth-service-account)
 (synopsis "RS256 signing of service-account keys for gcloud's credentials")
 (description "Gcloud_auth_service_account.signer, for ~signer_of_pem: PEM (PKCS#8 or PKCS#1) keys, with mirage-crypto and x509. Apart so that programs without keys do not link them.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version))
  (mirage-crypto-pk (>= 1.0.0)) (mirage-crypto-rng (>= 1.2.0)) (x509 (>= 1.0.0))
  (jsont (and (>= 0.4.0) :with-test))))

(package
 (name gcloud-auth-consent)
 (synopsis "The OAuth 2.0 consent flow of installed applications, for gcloud's credentials")
 (description "Gcloud_auth_consent: a user's consent for a command-line or desktop program with its own OAuth client (Gmail, Drive, Sheets...), natively: a loopback listener on 127.0.0.1, randomness from the system (mirage-crypto-rng), the credential file written with mode 0600. Gcloud_auth.Consent (in gcloud) is the pure part; the code exchange is the runners'.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version))
  (mirage-crypto-rng (>= 1.2.0))))

(package
 (name gcloud-services)
 (synopsis "Hand-written layers over Google APIs for the common tasks")
 (description "One library per service, as a functor over a runner: gcloud-services.storage (Cloud Storage), gcloud-services.pubsub, gcloud-services.secretmanager, gcloud-services.bigquery, gcloud-services.logging, gcloud-services.firestore, gcloud-services.datastore, gcloud-services.vertexai (Gemini on Vertex AI, with its subset binding gcloud-services.vertexai.api), and gcloud-services.logging-logs (a Logs reporter, where logs is installed). Instances: gcloud-services-lwt, gcloud-services-eio, gcloud-services-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version))
  (gcloud-api-bigquery (= :version)) (gcloud-api-datastore (= :version))
  (gcloud-api-firestore (= :version))
  (gcloud-api-iamcredentials (= :version)) (gcloud-api-logging (= :version)) (gcloud-api-pubsub (= :version))
  (gcloud-api-secretmanager (= :version)) (gcloud-api-storage (= :version))
  (jsont (>= 0.4.0)) (bytesrw (>= 0.1.0)) (ptime (>= 1.1.0)) openapi-runtime
  (gcloud-auth-service-account (and (= :version) :with-test))
  (gcloud-api-run (and (= :version) :with-test)))
 (depopts logs))

(package
 (name gcloud-services-lwt)
 (synopsis "Google service layers with Lwt")
 (description "The service layers over gcloud-lwt, with Lwt streams (gcloud-services-lwt.storage, gcloud-services-lwt.pubsub, ...).")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (gcloud-lwt (= :version)) (logs :with-test)
  (gcloud-services (= :version)) (gcloud-api-datastore (= :version))
  (gcloud-api-firestore (= :version))
  (gcloud-api-pubsub (= :version))
  (gcloud-api-secretmanager (= :version)) (lwt (>= 5.7.0))
  (openapi-runtime :with-test) (openapi-lwt-curl :with-test) (openapi-lwt-cohttp :with-test)
  (gcloud-api-bigquery (and (= :version) :with-test))
  (gcloud-api-logging (and (= :version) :with-test))
  (gcloud-api-storage (and (= :version) :with-test))
  (gcloud-auth-service-account (and (= :version) :with-test))))

(package
 (name gcloud-services-eio)
 (synopsis "Google service layers with Eio")
 (description "The service layers over gcloud-eio, with Eio flows (gcloud-services-eio.storage, gcloud-services-eio.pubsub, ...).")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) (gcloud-eio (= :version)) (logs :with-test)
  (gcloud-services (= :version)) (gcloud-api-datastore (= :version))
  (gcloud-api-firestore (= :version))
  (gcloud-api-pubsub (= :version))
  (gcloud-api-secretmanager (= :version)) (eio (>= 1.0))
  (eio_main :with-test) (openapi-runtime :with-test)
  (gcloud-api-bigquery (and (= :version) :with-test))
  (gcloud-api-logging (and (= :version) :with-test))
  (gcloud-api-storage (and (= :version) :with-test))
  (gcloud-auth-service-account (and (= :version) :with-test))))

(package
 (name gcloud-services-async)
 (synopsis "Google service layers with Async")
 (description "The service layers over gcloud-async, with Async pipes (gcloud-services-async.storage, gcloud-services-async.pubsub, ...).")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) (gcloud-async (= :version)) (logs :with-test)
  (gcloud-services (= :version)) (gcloud-api-datastore (= :version))
  (gcloud-api-firestore (= :version))
  (gcloud-api-pubsub (= :version))
  (gcloud-api-secretmanager (= :version)) (async_kernel (>= v0.16))
  (core (>= v0.16))
  (async_unix (and (>= v0.16) :with-test)) (openapi-runtime :with-test)
  (gcloud-api-bigquery (and (= :version) :with-test))
  (gcloud-api-logging (and (= :version) :with-test))
  (gcloud-api-storage (and (= :version) :with-test))
  (gcloud-auth-service-account (and (= :version) :with-test))))

(package
 (name gcloud-gen)
 (synopsis "Generate OCaml bindings to any Google API from its Discovery document")
 (description "gcloud-gen, the generator of the gcloud-api-* packages, for the APIs they do not cover: a dune rule in a project generates the methods it calls as one module, from the Discovery document pruned to them (gcloud-gen --methods, -o), or a whole API version (gcloud-gen --dune-inc). Installed with it: the pagination overrides and the proto3 presence and long-running operation annotations of the preferred versions of the Discovery directory, and gcloud-gen-fetch, which fetches a Discovery document.")
 (depends (ocaml (>= 4.14)) dune (yojson (>= 2.0.0)) openapi-gen
  (gcloud (and (= :version) :with-test)) (openapi-runtime :with-test)
  (jsont (and (>= 0.4.0) :with-test)) (bytesrw (and (>= 0.1.0) :with-test))
  (ptime (and (>= 1.1.0) :with-test))))

; BEGIN generated by gen/gen-api.sh (gen/apis): one package per API.
(package
 (name gcloud-api-artifactregistry)
 (synopsis "Artifact Registry API (artifactregistry:v1), generated from its Discovery document")
 (description "Store and manage build artifacts in a scalable and integrated service built on Google infrastructure. Bindings generated by gcloud-gen: one library per API version, Gcloud_artifactregistry_v1 (gcloud-api-artifactregistry.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-bigquery)
 (synopsis "BigQuery API (bigquery:v2), generated from its Discovery document")
 (description "A data platform for customers to create, manage, share and query data. Bindings generated by gcloud-gen: one library per API version, Gcloud_bigquery_v2 (gcloud-api-bigquery.v2). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-cloudfunctions)
 (synopsis "Cloud Functions API (cloudfunctions:v2), generated from its Discovery document")
 (description "Manages lightweight user-provided functions executed in response to events. Bindings generated by gcloud-gen: one library per API version, Gcloud_cloudfunctions_v2 (gcloud-api-cloudfunctions.v2). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-cloudkms)
 (synopsis "Cloud Key Management Service (KMS) API (cloudkms:v1), generated from its Discovery document")
 (description "Manages keys and performs cryptographic operations in a central cloud service, for direct use by other cloud resources and applications. Bindings generated by gcloud-gen: one library per API version, Gcloud_cloudkms_v1 (gcloud-api-cloudkms.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-cloudresourcemanager)
 (synopsis "Cloud Resource Manager API (cloudresourcemanager:v3), generated from its Discovery document")
 (description "Creates, reads, and updates metadata for Google Cloud Platform resource containers. Bindings generated by gcloud-gen: one library per API version, Gcloud_cloudresourcemanager_v3 (gcloud-api-cloudresourcemanager.v3). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-cloudscheduler)
 (synopsis "Cloud Scheduler API (cloudscheduler:v1), generated from its Discovery document")
 (description "Creates and manages jobs run on a regular recurring schedule. Bindings generated by gcloud-gen: one library per API version, Gcloud_cloudscheduler_v1 (gcloud-api-cloudscheduler.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-cloudtasks)
 (synopsis "Cloud Tasks API (cloudtasks:v2), generated from its Discovery document")
 (description "Manages the execution of large numbers of distributed requests. Bindings generated by gcloud-gen: one library per API version, Gcloud_cloudtasks_v2 (gcloud-api-cloudtasks.v2). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-compute)
 (synopsis "Compute Engine API (compute:v1), generated from its Discovery document")
 (description "Creates and runs virtual machines on Google Cloud Platform. Bindings generated by gcloud-gen: one library per API version, Gcloud_compute_v1 (gcloud-api-compute.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-datastore)
 (synopsis "Cloud Datastore API (datastore:v1), generated from its Discovery document")
 (description "Accesses the schemaless NoSQL database to provide fully managed, robust, scalable storage for your application. Bindings generated by gcloud-gen: one library per API version, Gcloud_datastore_v1 (gcloud-api-datastore.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-discovery)
 (synopsis "API Discovery Service (discovery:v1), generated from its Discovery document")
 (description "Provides information about other Google APIs, such as what APIs are available, the resource, and method details for each API. Bindings generated by gcloud-gen: one library per API version, Gcloud_discovery_v1 (gcloud-api-discovery.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-drive)
 (synopsis "Google Drive API (drive:v3), generated from its Discovery document")
 (description "The Google Drive API allows clients to access resources from Google Drive. Bindings generated by gcloud-gen: one library per API version, Gcloud_drive_v3 (gcloud-api-drive.v3). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-firestore)
 (synopsis "Cloud Firestore API (firestore:v1), generated from its Discovery document")
 (description "Accesses the NoSQL document database built for automatic scaling, high performance, and ease of application development. Bindings generated by gcloud-gen: one library per API version, Gcloud_firestore_v1 (gcloud-api-firestore.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-gmail)
 (synopsis "Gmail API (gmail:v1), generated from its Discovery document")
 (description "The Gmail API lets you view and manage Gmail mailbox data like threads, messages, and labels. Bindings generated by gcloud-gen: one library per API version, Gcloud_gmail_v1 (gcloud-api-gmail.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-iam)
 (synopsis "Identity and Access Management (IAM) API (iam:v1), generated from its Discovery document")
 (description "Manages identity and access control for Google Cloud resources, including the creation of service accounts, which you can use to authenticate to Google and make API calls. Enabling this API also enables the IAM Service Account Credentials API (iamcredentials.googleapis.com). However, disabling this API doesn't disable the IAM Service Account Credentials API. Bindings generated by gcloud-gen: one library per API version, Gcloud_iam_v1 (gcloud-api-iam.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-iamcredentials)
 (synopsis "IAM Service Account Credentials API (iamcredentials:v1), generated from its Discovery document")
 (description "Creates short-lived credentials for impersonating IAM service accounts. Disabling this API also disables the IAM API (iam.googleapis.com). However, enabling this API doesn't enable the IAM API. Bindings generated by gcloud-gen: one library per API version, Gcloud_iamcredentials_v1 (gcloud-api-iamcredentials.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-logging)
 (synopsis "Cloud Logging API (logging:v2), generated from its Discovery document")
 (description "Writes log entries and manages your Cloud Logging configuration. Bindings generated by gcloud-gen: one library per API version, Gcloud_logging_v2 (gcloud-api-logging.v2). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-monitoring)
 (synopsis "Cloud Monitoring API (monitoring:v3), generated from its Discovery document")
 (description "Manages your Cloud Monitoring data and configurations. Bindings generated by gcloud-gen: one library per API version, Gcloud_monitoring_v3 (gcloud-api-monitoring.v3). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-pubsub)
 (synopsis "Cloud Pub/Sub API (pubsub:v1), generated from its Discovery document")
 (description "Provides reliable, many-to-many, asynchronous messaging between applications. Bindings generated by gcloud-gen: one library per API version, Gcloud_pubsub_v1 (gcloud-api-pubsub.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-run)
 (synopsis "Cloud Run Admin API (run:v2), generated from its Discovery document")
 (description "Deploy and manage user provided container images that scale automatically based on incoming requests. The Cloud Run Admin API v1 follows the Knative Serving API specification, while v2 is aligned with Google Cloud AIP-based API standards, as described in https://google.aip.dev/. Bindings generated by gcloud-gen: one library per API version, Gcloud_run_v2 (gcloud-api-run.v2). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-secretmanager)
 (synopsis "Secret Manager API (secretmanager:v1), generated from its Discovery document")
 (description "Stores sensitive data such as API keys, passwords, and certificates. Provides convenience while improving security. Bindings generated by gcloud-gen: one library per API version, Gcloud_secretmanager_v1 (gcloud-api-secretmanager.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-sheets)
 (synopsis "Google Sheets API (sheets:v4), generated from its Discovery document")
 (description "Reads and writes Google Sheets. Bindings generated by gcloud-gen: one library per API version, Gcloud_sheets_v4 (gcloud-api-sheets.v4). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-storage)
 (synopsis "Cloud Storage JSON API (storage:v1), generated from its Discovery document")
 (description "Stores and retrieves potentially large, immutable data objects. Bindings generated by gcloud-gen: one library per API version, Gcloud_storage_v1 (gcloud-api-storage.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-sts)
 (synopsis "Security Token Service API (sts:v1), generated from its Discovery document")
 (description "The Security Token Service exchanges Google or third-party credentials for a short-lived access token to Google Cloud resources. Bindings generated by gcloud-gen: one library per API version, Gcloud_sts_v1 (gcloud-api-sts.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

; END generated by gen/gen-api.sh
