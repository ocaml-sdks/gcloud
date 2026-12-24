# js_of_ocaml and wasm_of_ocaml

`gcloud-lwt` runs under js_of_ocaml and wasm_of_ocaml with the `fetch`
backend, `openapi-lwt-js` (js_of_ocaml ≥ 6.4.0): the generated APIs, the
credentials and the Lwt service layers are the same code as natively.
The program links `openapi-lwt-js`: without it, it gets the native
backend, httpc, and stops at startup with a message saying so. Eio and
Async do not apply. No package depends on `openapi-lwt-js`, so
the opam files do not pin it: pin openapi-gen at the commit this
repository records (`vendor/OPENAPI_GEN_VERSION`) before installing it:

```sh
opam pin add -n git+https://github.com/ocaml-sdks/openapi-gen.git#COMMIT
opam install openapi-lwt-js
```

```dune
(executable
 (name main)
 (modes js wasm)
 (libraries gcloud-lwt openapi-lwt-js gcloud-api-storage.v1 lwt))
```

The program is the same as natively, e.g. the anonymous listing of
[Getting started](getting-started.md#a-first-call).

## What was run

- Under node: an anonymous listing of a public bucket and an error decoded
  (built by CI); a gzip object downloaded with `fetch` (live); the
  storage layer's scenario (buckets, strings, a resumable stream, ranges,
  an update, a 412, compose, a listing, a resumed session; live); application default credentials from the well-known file and a
  Pub/Sub call, in `js` and `wasm` modes (a throwaway program).
- The pure parts of the BigQuery and Logging layers (values, rows,
  parameters, the stdout format, batching) give the same results under
  node as natively; the Pub/Sub publisher's batching and CRC32C ran under
  node. None of these was run in a browser or a Worker.

## Differences

- Integers: an OCaml `int` has 32 bits under js_of_ocaml and 31 under
  wasm_of_ocaml. 64-bit members are `int64` and `uint32` members
  `Gcloud_runtime.Uint32.t`, so values decode the same everywhere;
  `uint32` parameters are `int`s, checked when the request is made, which
  cannot be given beyond 2^31-1 (2^30-1) there (no Google parameter needs
  it).
- Credentials: in a browser or a Worker there are no environment
  variables or files, so application default credentials end at the
  metadata probe and fail with `No_credentials` (not tried): pass a
  token (`Gcloud_runtime.Bearer`), an API key, or credentials made with
  `Auth.credentials`. Service-account keys (`gcloud-auth-service-account`)
  do not work: mirage-crypto and zarith have no JavaScript primitives;
  Web Crypto would be needed. Storage's `iam_signer` signs URLs without a
  key. A user's consent: `Gcloud_oauth` and `openapi-oauth2` are pure,
  and `Gcloud_lwt.Oauth` exchanges a code under js_of_ocaml too, but the
  loopback listener and its randomness (`openapi-oauth2-loopback`) and
  the credential file (`gcloud-auth-consent`) are native only.
- `fetch` decides some things itself: redirects, compressed bodies, and
  in a browser CORS (not checked here).
