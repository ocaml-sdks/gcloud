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
; a service layer uses (generated, below: gen/apis), the others generated
; by users with gcloud-gen. The openapi-* packages and protojson-jsont are
; not released: their commits are vendor/OPENAPI_GEN_VERSION and
; vendor/PROTOJSON_JSONT_VERSION, pinned by the opam files' templates
; (dev/openapi-gen-pin.sh, dev/protojson-jsont-pin.sh). Nor are navette's
; packages: navette-kit, which openapi-runtime depends on, and
; navette-httpc with its drivers, with which the runners send their
; requests. gcloud names navette-kit, and each runner's package the others
; its runner needs (navette-wire, navette-httpc, navette-httpd and the
; driver), so that their opam files pin
; them as version 0.1 at vendor/NAVETTE_VERSION (dev/navette-pin.sh);
; gcloud-eio names openapi-navette, on which openapi-eio is built, so that
; its opam file pins it with the other openapi-* packages.
; Tests are in the most downstream package they link.

(package
 (name gcloud)
 (synopsis "Google Cloud APIs from OCaml: runtime, credentials, media")
 (description "Gcloud_runtime (what generated code calls: Google's errors and their details, pages, long-running operations, endpoints), Gcloud_auth (application default credentials, over any runner), Gcloud_oauth (Google's endpoints and checks for openapi-oauth2's consent flow) and Gcloud_media (uploads and downloads). The APIs are generated in a project by gcloud-gen, the methods it calls (the eight the service layers use are also the gcloud-api-* packages); run their operations with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (jsont (>= 0.4.0)) (bytesrw (>= 0.1.0))
  (ptime (>= 1.1.0)) (logs (>= 0.7.0)) openapi-runtime (navette-kit (>= 0.1))
  openapi-oauth2 protojson-jsont))

(package
 (name gcloud-lwt)
 (synopsis "Run Google API operations with Lwt, natively and in JavaScript")
 (description "openapi-lwt's runner with Google's credentials, endpoints, pages, operations and media. openapi-lwt is a dune virtual library, whose default backend sends the requests with httpc (ocaml-sdks/navette), natively; a program may link another one instead: openapi-lwt-cohttp (native) or openapi-lwt-js (js_of_ocaml / wasm_of_ocaml).")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) openapi-runtime
  openapi-lwt openapi-oauth2 (lwt (>= 5.7.0))
  (navette-wire (>= 0.1)) (navette-httpc (>= 0.1)) (navette-httpd (>= 0.1)) (navette-lwt (>= 0.1))
  (openapi-lwt-cohttp :with-test) (tls-lwt (and (>= 2.1.5) :with-test))
  (conduit-lwt-unix :with-test) (logs :with-test)
  (tls (and (>= 2.1.5) :with-test)) (x509 (and (>= 1.2.0) :with-test))
  (gcloud-auth-consent (and (= :version) :with-test))
  (gcloud-auth-service-account (and (= :version) :with-test))
  (gcloud-api-logging (and (= :version) :with-test))
  (gcloud-api-pubsub (and (= :version) :with-test))
  (gcloud-api-storage (and (= :version) :with-test))))

(package
 (name gcloud-eio)
 (synopsis "Run Google API operations with Eio")
 (description "openapi-eio's runner (httpc, ocaml-sdks/navette, with its Eio driver) with Google's credentials, endpoints, pages, operations and media.")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) openapi-runtime
  openapi-eio openapi-navette openapi-oauth2 (eio (>= 1.1)) (x509 (>= 1.2.0))
  (navette-wire (>= 0.1)) (navette-httpc (>= 0.1)) (navette-httpd (>= 0.1)) (navette-eio (>= 0.1))
  (eio_main :with-test) (logs :with-test)
  (gcloud-auth-consent (and (= :version) :with-test))
  (gcloud-auth-service-account (and (= :version) :with-test))
  (gcloud-api-logging (and (= :version) :with-test))
  (gcloud-api-pubsub (and (= :version) :with-test))
  (gcloud-api-storage (and (= :version) :with-test))))

(package
 (name gcloud-async)
 (synopsis "Run Google API operations with Async")
 (description "openapi-async's runner with Google's credentials, endpoints, pages, operations and media. openapi-async is a dune virtual library, whose default backend sends the requests with httpc (ocaml-sdks/navette).")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) openapi-runtime
  openapi-async openapi-oauth2 (async_kernel (>= v0.16)) (core (>= v0.16))
  (navette-wire (>= 0.1)) (navette-httpc (>= 0.1)) (navette-httpd (>= 0.1)) (navette-async (>= 0.1))
  (async_unix (and (>= v0.16) :with-test)) (logs :with-test)
  (gcloud-auth-consent (and (= :version) :with-test))
  (gcloud-auth-service-account (and (= :version) :with-test))
  (gcloud-api-logging (and (= :version) :with-test))
  (gcloud-api-pubsub (and (= :version) :with-test))
  (gcloud-api-storage (and (= :version) :with-test))))

(package
 (name gcloud-auth-service-account)
 (synopsis "RS256 signing of service-account keys for gcloud's credentials")
 (description "Gcloud_auth_service_account.signer, for ~signer_of_pem: PEM (PKCS#8 or PKCS#1) keys, read and signed by openapi-jwt (mirage-crypto and x509). Apart so that programs without keys do not link them.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) openapi-oauth2 openapi-jwt
  (jsont (and (>= 0.4.0) :with-test)) (ptime (and (>= 1.1.0) :with-test))))

(package
 (name gcloud-auth-consent)
 (synopsis "The credential file of a user's consent, for gcloud's credentials")
 (description "Gcloud_auth_consent: the authorized_user file of a user's consent (Gmail, Drive, Sheets...), natively: written with mode 0600 and replaced atomically, read with bounds, in the format of gcloud auth application-default login; and the browser, for Google's authorization page. The consent flow is openapi-oauth2's, with the loopback listener of openapi-oauth2-loopback and Google's endpoints from Gcloud_oauth (in gcloud).")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) openapi-oauth2-loopback))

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
  openapi-oauth2 (gcloud-auth-service-account (and (= :version) :with-test)))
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
  (openapi-runtime :with-test) (openapi-lwt-cohttp :with-test)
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
  (gcloud-api-secretmanager (= :version)) (eio (>= 1.1))
  (eio_main :with-test) (openapi-runtime :with-test)
  (gcloud-api-bigquery (and (= :version) :with-test))
  (gcloud-api-logging (and (= :version) :with-test))
  (gcloud-api-storage (and (= :version) :with-test))
  (gcloud-auth-service-account (and (= :version) :with-test))))

(package
 (name gcloud-services-async)
 (synopsis "Google service layers with Async")
 (description "The service layers over gcloud-async, with Async pipes (gcloud-services-async.storage, gcloud-services-async.pubsub, ...). openapi-async sends the requests with httpc.")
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
 (description "gcloud-gen, the generator of the gcloud-api-* packages, for any Google API: a dune rule in a project generates the methods it calls as one module, from the Discovery document pruned to them (gcloud-gen --methods, -o), or a whole API version (gcloud-gen --dune-inc). Installed with it: the pagination overrides and the proto3 presence and long-running operation annotations of the preferred versions of the Discovery directory, and gcloud-gen-fetch, which fetches a Discovery document.")
 (depends (ocaml (>= 4.14)) dune (yojson (>= 2.0.0)) openapi-gen
  (gcloud (and (= :version) :with-test)) (openapi-runtime :with-test)
  (jsont (and (>= 0.4.0) :with-test)) (bytesrw (and (>= 0.1.0) :with-test))
  (ptime (and (>= 1.1.0) :with-test))))

; gRPC, for the methods Google serves only over gRPC: a core over httpc
; and a runner signature, a package per runner, and the generated messages
; of an API apart. The tests' fake server uses navette-wire's h2, which is
; for tests only (navette's packages are pinned at one commit).

(package
 (name gcloud-grpc)
 (synopsis "Google APIs over gRPC: statuses, framing, and the client over httpc")
 (description "Gcloud_grpc: gRPC over httpc's HTTP/2, for the runners gcloud-grpc-lwt, gcloud-grpc-eio and gcloud-grpc-async: status codes and errors (Google's details, as Gcloud_runtime's errors), message framing, metadata, deadlines, TLS trust anchors, keepalive and reconnection settings, method descriptors, and the client written once over a small runner signature and httpc's driver for it.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) openapi-runtime
  (jsont (>= 0.4.0)) (bigstringaf (>= 0.9.0)) (base64 (>= 3.1.0))
  (x509 (>= 1.2.0)) (ca-certs (>= 1.0.0))
  (mirage-crypto-rng (>= 2.0.0))
  (navette-httpc (>= 0.1))
  (navette-wire (and (>= 0.1) :with-test)) (tls (and (>= 2.1.5) :with-test))
  (ptime (and (>= 1.1.0) :with-test)) (ipaddr :with-test)))

(package
 (name gcloud-grpc-lwt)
 (synopsis "Google APIs over gRPC with Lwt")
 (description "Gcloud_grpc_lwt: channels to Google's gRPC endpoints (TLS, reconnection, keepalive, credentials from gcloud-lwt), unary and streaming calls as Lwt promises, cancellation.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (gcloud-lwt (= :version))
  (gcloud-grpc (= :version)) (lwt (>= 5.7.0)) (navette-httpc (>= 0.1))
  (navette-lwt (>= 0.1))
  (navette-wire (and (>= 0.1) :with-test)) (tls (and (>= 2.1.5) :with-test))
  (ptime (and (>= 1.1.0) :with-test))))

(package
 (name gcloud-grpc-eio)
 (synopsis "Google APIs over gRPC with Eio")
 (description "Gcloud_grpc_eio: channels to Google's gRPC endpoints (TLS, reconnection, keepalive, credentials from gcloud-eio) whose fibres belong to a switch, unary and streaming calls in direct style, a cancelled fibre cancelling its call.")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) (gcloud-eio (= :version))
  (gcloud-grpc (= :version)) (eio (>= 1.1)) (navette-httpc (>= 0.1))
  (navette-eio (>= 0.1)) (eio_main :with-test)
  (navette-wire (and (>= 0.1) :with-test)) (tls (and (>= 2.1.5) :with-test))
  (ptime (and (>= 1.1.0) :with-test))))

(package
 (name gcloud-grpc-async)
 (synopsis "Google APIs over gRPC with Async")
 (description "Gcloud_grpc_async: channels to Google's gRPC endpoints (TLS, reconnection, keepalive, credentials from gcloud-async), unary and streaming calls as Deferreds, cancellation. openapi-async sends the requests with httpc.")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) (gcloud-async (= :version))
  (gcloud-grpc (= :version)) (async_kernel (>= v0.16)) (async_unix (>= v0.16))
  (core (>= v0.16)) (navette-httpc (>= 0.1))
  (navette-async (>= 0.1))
  (navette-wire (and (>= 0.1) :with-test)) (tls (and (>= 2.1.5) :with-test))
  (ptime (and (>= 1.1.0) :with-test))))

(package
 (name gcloud-proto-pubsub)
 (synopsis "Pub/Sub's protobuf messages and gRPC methods (google.pubsub.v1)")
 (description "Gcloud_proto_pubsub: the messages of google/pubsub/v1 generated by ocaml-protoc-plugin from googleapis at a recorded commit (gen/gen-proto.sh), and a typed descriptor of each method of Publisher, Subscriber and SchemaService for gcloud-grpc's runners.")
 (depends (ocaml (>= 4.14)) dune (gcloud-grpc (= :version))
  (ocaml-protoc-plugin (and (>= 6.0.0) (< 7.0.0)))))

(package
 (name gcloud-proto-bigquery-storage)
 (synopsis "BigQuery Storage's protobuf messages and gRPC methods (google.cloud.bigquery.storage.v1)")
 (description "Gcloud_proto_bigquery_storage: the messages of google/cloud/bigquery/storage/v1 (the Read and Write APIs) generated by ocaml-protoc-plugin from googleapis at a recorded commit (gen/gen-proto.sh), and a typed descriptor of each method of BigQueryRead and BigQueryWrite for gcloud-grpc's runners.")
 (depends (ocaml (>= 4.14)) dune (gcloud-grpc (= :version))
  (ocaml-protoc-plugin (and (>= 6.0.0) (< 7.0.0)))))

; The service layers over gRPC-only methods, apart from gcloud-services so
; that the REST layers need neither gRPC, h2, TLS nor protobuf: one
; library per layer, written once as a functor over the gRPC client, and
; an instance per runner.
(package
 (name gcloud-services-grpc)
 (synopsis "Hand-written layers over Google's gRPC-only methods")
 (description "One library per layer, as a functor over gcloud-grpc's client: gcloud-services-grpc.pubsub (Pub/Sub's streaming subscriber over StreamingPull: leases, flow control, batched acknowledgements, ordering keys, exactly-once delivery). Instances: gcloud-services-grpc-lwt, gcloud-services-grpc-eio, gcloud-services-grpc-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version))
  (gcloud-services (= :version)) (gcloud-api-pubsub (= :version))
  (gcloud-grpc (= :version)) (gcloud-proto-pubsub (= :version))
  (ocaml-protoc-plugin (and (>= 6.0.0) (< 7.0.0))) (ptime (>= 1.1.0))
  (bigstringaf (and (>= 0.9.0) :with-test))
  (navette-wire (and (>= 0.1) :with-test)) (tls (and (>= 2.1.5) :with-test))))

(package
 (name gcloud-services-grpc-lwt)
 (synopsis "Google's gRPC service layers with Lwt")
 (description "The gRPC service layers over gcloud-grpc-lwt (gcloud-services-grpc-lwt.pubsub: Gcloud_pubsub_grpc_lwt, Pub/Sub's streaming subscriber).")
 (depends (ocaml (>= 4.14)) dune
  (gcloud-services (= :version)) (gcloud-services-grpc (= :version))
  (gcloud-grpc (= :version)) (gcloud-grpc-lwt (= :version))
  (gcloud-proto-pubsub (= :version)) (lwt (>= 5.7.0))
  (gcloud (and (= :version) :with-test))
  (navette-wire (and (>= 0.1) :with-test)) (tls (and (>= 2.1.5) :with-test))
  (ptime (and (>= 1.1.0) :with-test))))

(package
 (name gcloud-services-grpc-eio)
 (synopsis "Google's gRPC service layers with Eio")
 (description "The gRPC service layers over gcloud-grpc-eio, their fibres in a switch (gcloud-services-grpc-eio.pubsub: Gcloud_pubsub_grpc_eio, Pub/Sub's streaming subscriber).")
 (depends (ocaml (>= 5.1)) dune
  (gcloud-services (= :version)) (gcloud-services-grpc (= :version))
  (gcloud-grpc (= :version)) (gcloud-grpc-eio (= :version))
  (gcloud-proto-pubsub (= :version)) (eio (>= 1.1)) (eio_main :with-test)
  (gcloud (and (= :version) :with-test))
  (navette-wire (and (>= 0.1) :with-test)) (tls (and (>= 2.1.5) :with-test))
  (ptime (and (>= 1.1.0) :with-test))))

(package
 (name gcloud-services-grpc-async)
 (synopsis "Google's gRPC service layers with Async")
 (description "The gRPC service layers over gcloud-grpc-async (gcloud-services-grpc-async.pubsub: Gcloud_pubsub_grpc_async, Pub/Sub's streaming subscriber). openapi-async sends the requests with httpc.")
 (depends (ocaml (>= 5.1)) dune
  (gcloud-services (= :version)) (gcloud-services-grpc (= :version))
  (gcloud-grpc (= :version)) (gcloud-grpc-async (= :version))
  (gcloud-proto-pubsub (= :version)) (async_kernel (>= v0.16))
  (async_unix (and (>= v0.16) :with-test)) (core (and (>= v0.16) :with-test))
  (gcloud (and (= :version) :with-test))
  (navette-wire (and (>= 0.1) :with-test)) (tls (and (>= 2.1.5) :with-test))
  (ptime (and (>= 1.1.0) :with-test))))

; BigQuery Storage's Read API: its reader, written once as a functor over
; the gRPC client, with an instance per runner; a package of its own, as a
; gRPC layer that brings its own dependencies (avro-simple, zarith).
(package
 (name gcloud-bigquery-storage)
 (synopsis "BigQuery Storage Read API's reader over gRPC")
 (description "Gcloud_bigquery_storage: a functor over gcloud-grpc's client reading a table's rows with the BigQuery Storage Read API: read sessions, their streams read in parallel and resumed after a failure that may pass, Avro rows decoded by avro-simple into gcloud-services.bigquery's rows. Instances: gcloud-bigquery-storage-lwt, gcloud-bigquery-storage-eio, gcloud-bigquery-storage-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version))
  (gcloud-services (= :version)) (gcloud-grpc (= :version))
  (gcloud-proto-bigquery-storage (= :version))
  (ocaml-protoc-plugin (and (>= 6.0.0) (< 7.0.0))) (ptime (>= 1.1.0))
  (avro-simple (>= 0.1)) (zarith (>= 1.14)) (jsont (>= 0.4.0))
  (navette-wire (and (>= 0.1) :with-test)) (tls (and (>= 2.1.5) :with-test))))

(package
 (name gcloud-bigquery-storage-lwt)
 (synopsis "BigQuery Storage Read API's reader with Lwt")
 (description "Gcloud_bigquery_storage_lwt: the BigQuery Storage Read API's reader over gcloud-grpc-lwt.")
 (depends (ocaml (>= 4.14)) dune (gcloud-services (= :version))
  (gcloud-bigquery-storage (= :version)) (gcloud-grpc (= :version))
  (gcloud-grpc-lwt (= :version)) (lwt (>= 5.7.0))
  (navette-wire (and (>= 0.1) :with-test)) (tls (and (>= 2.1.5) :with-test))
  (ptime (and (>= 1.1.0) :with-test))))

(package
 (name gcloud-bigquery-storage-eio)
 (synopsis "BigQuery Storage Read API's reader with Eio")
 (description "Gcloud_bigquery_storage_eio: the BigQuery Storage Read API's reader over gcloud-grpc-eio, its fibres in a switch.")
 (depends (ocaml (>= 5.1)) dune (gcloud-services (= :version))
  (gcloud-bigquery-storage (= :version)) (gcloud-grpc (= :version))
  (gcloud-grpc-eio (= :version)) (eio (>= 1.1)) (eio_main :with-test)
  (navette-wire (and (>= 0.1) :with-test)) (tls (and (>= 2.1.5) :with-test))
  (ptime (and (>= 1.1.0) :with-test))))

(package
 (name gcloud-bigquery-storage-async)
 (synopsis "BigQuery Storage Read API's reader with Async")
 (description "Gcloud_bigquery_storage_async: the BigQuery Storage Read API's reader over gcloud-grpc-async, and its rows in a pipe. openapi-async sends the requests with httpc.")
 (depends (ocaml (>= 5.1)) dune (gcloud-services (= :version))
  (gcloud-bigquery-storage (= :version)) (gcloud-grpc (= :version))
  (gcloud-grpc-async (= :version)) (async_kernel (>= v0.16))
  (async_unix (and (>= v0.16) :with-test)) (core (and (>= v0.16) :with-test))
  (navette-wire (and (>= 0.1) :with-test)) (tls (and (>= 2.1.5) :with-test))
  (ptime (and (>= 1.1.0) :with-test))))

; BEGIN generated by gen/gen-api.sh (gen/apis): one package per API.
(package
 (name gcloud-api-bigquery)
 (synopsis "BigQuery API (bigquery:v2), generated from its Discovery document")
 (description "A data platform for customers to create, manage, share and query data. Bindings generated by gcloud-gen: one library per API version, Gcloud_bigquery_v2 (gcloud-api-bigquery.v2). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-datastore)
 (synopsis "Cloud Datastore API (datastore:v1), generated from its Discovery document")
 (description "Accesses the schemaless NoSQL database to provide fully managed, robust, scalable storage for your application. Bindings generated by gcloud-gen: one library per API version, Gcloud_datastore_v1 (gcloud-api-datastore.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-firestore)
 (synopsis "Cloud Firestore API (firestore:v1), generated from its Discovery document")
 (description "Accesses the NoSQL document database built for automatic scaling, high performance, and ease of application development. Bindings generated by gcloud-gen: one library per API version, Gcloud_firestore_v1 (gcloud-api-firestore.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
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
 (name gcloud-api-pubsub)
 (synopsis "Cloud Pub/Sub API (pubsub:v1), generated from its Discovery document")
 (description "Provides reliable, many-to-many, asynchronous messaging between applications. Bindings generated by gcloud-gen: one library per API version, Gcloud_pubsub_v1 (gcloud-api-pubsub.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-secretmanager)
 (synopsis "Secret Manager API (secretmanager:v1), generated from its Discovery document")
 (description "Stores sensitive data such as API keys, passwords, and certificates. Provides convenience while improving security. Bindings generated by gcloud-gen: one library per API version, Gcloud_secretmanager_v1 (gcloud-api-secretmanager.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

(package
 (name gcloud-api-storage)
 (synopsis "Cloud Storage JSON API (storage:v1), generated from its Discovery document")
 (description "Stores and retrieves potentially large, immutable data objects. Bindings generated by gcloud-gen: one library per API version, Gcloud_storage_v1 (gcloud-api-storage.v1). Operations are values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 4.14)) dune (gcloud (= :version)) (jsont (>= 0.4.0))
  (ptime (>= 1.1.0))))

; END generated by gen/gen-api.sh
