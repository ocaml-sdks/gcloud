(lang dune 3.18)
(name gcloud)
(generate_opam_files false)
(license ISC)
(authors "Jérôme Vouillon")
(maintainers "Jérôme Vouillon <jerome.vouillon@gmail.com>")

; As openapi-gen's: the runtime and credentials in one package, a package
; per runner, and what needs more dependencies apart. The openapi-*
; packages are the vendored ones (vendor/openapi-gen, branch
; gcloud-support).

(package
 (name gcloud)
 (synopsis "Google Cloud APIs from OCaml: runtime, credentials, media")
 (description "Gcloud_runtime (what generated code calls: operations, Google's errors and their details, pages, long-running operations), Gcloud_auth (application default credentials, over any runner) and Gcloud_media (uploads and downloads). Run operations with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 5.1)) dune (jsont (>= 0.4.0)) (bytesrw (>= 0.1.0))
  (ptime (>= 1.1.0)) openapi-runtime))

(package
 (name gcloud-lwt)
 (synopsis "Run Google API operations with Lwt")
 (description "Openapi_lwt's runner (a dune virtual library: link a backend, e.g. openapi-lwt-curl) with Google's credentials, pages, operations and media.")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) openapi-runtime
  openapi-lwt (lwt (>= 5.7.0))
  (openapi-lwt-curl :with-test)
  (gcloud-auth-service-account (and (= :version) :with-test))))

(package
 (name gcloud-eio)
 (synopsis "Run Google API operations with Eio")
 (description "Openapi_eio's runner (cohttp-eio, tls-eio) with Google's credentials, pages, operations and media.")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) openapi-runtime
  openapi-eio (eio (>= 1.0)) x509
  (eio_main :with-test)
  (gcloud-auth-service-account (and (= :version) :with-test))))

(package
 (name gcloud-async)
 (synopsis "Run Google API operations with Async")
 (description "Openapi_async's runner (libcurl in Async's thread pool) with Google's credentials, pages, operations and media.")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) openapi-runtime
  openapi-async (async_kernel (>= v0.16)) (core (>= v0.16))))

(package
 (name gcloud-auth-service-account)
 (synopsis "RS256 signing of service-account keys for gcloud's credentials")
 (description "Gcloud_auth_service_account.signer, for ~signer_of_pem: PEM (PKCS#8 or PKCS#1) keys, with mirage-crypto and x509. Apart so that programs without keys do not link them.")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) mirage-crypto-pk
  mirage-crypto-rng x509 (jsont (and (>= 0.4.0) :with-test))))

(package
 (name gcloud-api)
 (synopsis "Bindings to Google APIs, generated from their Discovery documents")
 (description "One library per API version (gcloud-api.storage.v1, gcloud-api.pubsub.v1, ...): operations as values, run with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 5.1)) dune (jsont (>= 0.4.0)) (ptime (>= 1.1.0))
  (gcloud (= :version))
  (bytesrw (and (>= 0.1.0) :with-test))
  (openapi-runtime :with-test)
  (gcloud-lwt (and (= :version) :with-test))
  (gcloud-eio (and (= :version) :with-test))
  (openapi-lwt-curl :with-test)
  (openapi-lwt-cohttp :with-test)
  (lwt (and (>= 5.7.0) :with-test)) (eio (and (>= 1.0) :with-test))
  (eio_main :with-test)))

(package
 (name gcloud-services)
 (synopsis "Hand-written layers over Google APIs for the common tasks")
 (description "One library per service (gcloud-services.storage, gcloud-services.pubsub, gcloud-services.secretmanager, gcloud-services.bigquery, gcloud-services.logging; gcloud-services.logging-logs, a Logs reporter, where logs is installed): a small interface for the common tasks, as a functor over a runner; instances in gcloud-services-lwt, gcloud-services-eio and gcloud-services-async.")
 (depends (bytesrw (>= 0.1.0)) dune (gcloud (= :version))
  (gcloud-api (= :version))
  (gcloud-auth-service-account (and (= :version) :with-test))
  (jsont (>= 0.4.0)) (ocaml (>= 5.1)) openapi-runtime (ptime (>= 1.1.0)))
 (depopts logs))

(package
 (name gcloud-services-async)
 (synopsis "Google service layers with Async")
 (description "The service layers over gcloud-async, with Async pipes (gcloud-services-async.storage, ...).")
 (depends (async_kernel (>= v0.16)) (async_unix :with-test) (core (>= v0.16)) dune
  (gcloud (= :version)) (gcloud-api (= :version)) (gcloud-async (= :version))
  (gcloud-auth-service-account (and (= :version) :with-test))
  (gcloud-services (= :version)) (ocaml (>= 5.1))))

(package
 (name gcloud-services-eio)
 (synopsis "Google service layers with Eio")
 (description "The service layers over gcloud-eio, with Eio flows (gcloud-services-eio.storage, ...).")
 (depends dune (eio (>= 1.0)) (eio_main :with-test) (gcloud (= :version))
  (gcloud-api (= :version))
  (gcloud-auth-service-account (and (= :version) :with-test))
  (gcloud-eio (= :version)) (gcloud-services (= :version)) (ocaml (>= 5.1))))

(package
 (name gcloud-services-lwt)
 (synopsis "Google service layers with Lwt")
 (description "The service layers over gcloud-lwt, with Lwt streams (gcloud-services-lwt.storage, ...).")
 (depends dune (gcloud (= :version)) (gcloud-api (= :version))
  (gcloud-auth-service-account (and (= :version) :with-test))
  (gcloud-lwt (= :version)) (gcloud-services (= :version)) (lwt (>= 5.7.0))
  (ocaml (>= 5.1)) (openapi-lwt-curl :with-test)))

(package
 (name gcloud-gen)
 (synopsis "Generator of the gcloud-api bindings, from Discovery documents (development tool)")
 (depends (ocaml (>= 5.1)) dune (yojson (>= 2.0.0)) openapi-gen
  (gcloud (and (= :version) :with-test)) (openapi-runtime :with-test)
  (jsont (and (>= 0.4.0) :with-test)) (bytesrw (and (>= 0.1.0) :with-test))))
