(lang dune 3.18)
(name gcloud)
(generate_opam_files false)
(license ISC)
(authors "Jérôme Vouillon")
(maintainers "Jérôme Vouillon <jerome.vouillon@gmail.com>")

; As the Cloudflare project's: the runtime and credentials in one package,
; a package per runner, and what needs more dependencies apart. The
; cloudflare-api* packages are the vendored ones (vendor/cloudflare).

(package
 (name gcloud)
 (synopsis "Google Cloud APIs from OCaml: runtime, credentials, media")
 (description "Gcloud_runtime (what generated code calls: operations, Google's errors and their details, pages, long-running operations), Gcloud_auth (application default credentials, over any runner) and Gcloud_media (uploads and downloads). Run operations with gcloud-lwt, gcloud-eio or gcloud-async.")
 (depends (ocaml (>= 5.1)) dune (jsont (>= 0.4.0)) (bytesrw (>= 0.1.0))
  cloudflare-api))

(package
 (name gcloud-lwt)
 (synopsis "Run Google API operations with Lwt")
 (description "Cloudflare_lwt's runner (a dune virtual library: link a backend, e.g. cloudflare-api-lwt-curl) with Google's credentials, pages, operations and media.")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) cloudflare-api
  cloudflare-api-lwt (lwt (>= 5.7.0))
  (cloudflare-api-lwt-curl :with-test)
  (gcloud-auth-service-account (and (= :version) :with-test))))

(package
 (name gcloud-eio)
 (synopsis "Run Google API operations with Eio")
 (description "Cloudflare_eio's runner (cohttp-eio, tls-eio) with Google's credentials, pages, operations and media.")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) cloudflare-api
  cloudflare-api-eio (eio (>= 1.0)) x509
  (eio_main :with-test)
  (gcloud-auth-service-account (and (= :version) :with-test))))

(package
 (name gcloud-async)
 (synopsis "Run Google API operations with Async")
 (description "Cloudflare_async's runner (libcurl in Async's thread pool) with Google's credentials, pages, operations and media.")
 (depends (ocaml (>= 5.1)) dune (gcloud (= :version)) cloudflare-api
  cloudflare-api-async (async_kernel (>= v0.16)) (core (>= v0.16))))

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
 (depends (ocaml (>= 5.1)) dune (jsont (>= 0.4.0)) (gcloud (= :version))
  (bytesrw (and (>= 0.1.0) :with-test))
  (cloudflare-api :with-test)
  (gcloud-lwt (and (= :version) :with-test))
  (gcloud-eio (and (= :version) :with-test))
  (cloudflare-api-lwt-curl :with-test)
  (lwt (and (>= 5.7.0) :with-test)) (eio (and (>= 1.0) :with-test))
  (eio_main :with-test)))

(package
 (name gcloud-gen)
 (synopsis "Generator of the gcloud-api bindings, from Discovery documents (development tool)")
 (depends (ocaml (>= 5.1)) dune (yojson (>= 2.0.0)) cloudflare-gen
  (gcloud (and (= :version) :with-test)) (cloudflare-api :with-test)
  (jsont (and (>= 0.4.0) :with-test)) (bytesrw (and (>= 0.1.0) :with-test))))
