(lang dune 3.18)
(name gcloud)
(generate_opam_files false)
(license ISC)
(authors "Jérôme Vouillon")
(maintainers "Jérôme Vouillon <jerome.vouillon@gmail.com>")

(package
 (name gcloud)
 (synopsis "Google Cloud APIs from OCaml: runtime, credentials and runners")
 (depends (ocaml (>= 5.1)) dune jsont (lwt (>= 5.7.0)) eio
  mirage-crypto-pk mirage-crypto-rng x509))

(package
 (name gcloud-api)
 (synopsis "Bindings to Google APIs, generated from their Discovery documents")
 (depends (ocaml (>= 5.1)) dune jsont (gcloud (= :version))))

(package
 (name gcloud-gen)
 (synopsis "Generator of the gcloud-api bindings, from Discovery documents")
 (depends (ocaml (>= 5.1)) dune yojson))
