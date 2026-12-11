# gRPC, HTTP/2 and protobuf in OCaml (survey of 2026-12-09)

**Bottom line:** no maintained, released OCaml gRPC client is ready to use against Google
today, for any of Lwt, Eio or Async.

- **What exists:**
  - `h2` 0.13.0 is a usable HTTP/2 core: it is sans-IO and has response trailers, PING
    and large receive windows.
  - `ocaml-protoc-plugin` 6.3.0 can generate the message types for googleapis.
- **What is missing:** a small gRPC client layer, written per runner. It is a few hundred
  lines per runner plus a shared core, and it has to work around known `h2` client gaps:
  - no way to cancel or reset a single stream;
  - a GOAWAY from the server ends the whole connection;
  - a request body over the flow-control window is truncated when closed;
  - the provided TLS helpers have defects.
- **The REST alternative covers only part of the list.** Spanner and Bigtable server
  streams are served over REST, as a streamed JSON array. None of the bidirectional
  methods are.

**How the evidence was gathered:**

- **opam metadata:** versions, publication dates and dependency bounds from
  opam-repository (master as of 2026-12-09).
- **Build status:** check.ci.ocaml.org run `1796305086-efadabaa…`, dated 2026-12-03,
  covering compilers 4.11, 4.14, 5.2, 5.4 and 5.5.
- **Repositories:** issues, pull requests, commit logs and sources of the libraries
  below, read at the commits named in the tables.
- **One typecheck:** whether a `tls-eio` flow fits `h2-eio`'s client (eio 1.7,
  tls-eio 2.1.5, OCaml 5.4.0).
- **Google:** the googleapis protos, Google's client libraries (Go, Python, Java, Node),
  the AIPs, the discovery documents and Google's documentation pages.
- **Probes:** items marked [probe] are unauthenticated requests to live
  `*.googleapis.com` endpoints, sent with no credentials. They only show how Google's
  front end parses a request before it checks credentials.
- **Nothing was run end to end:** no gRPC call, h2 connection or bidirectional stream.

---

## 1. HTTP/2 clients

| Candidate | Latest release (date) | Activity | Runners / OCaml | Client-relevant facts | Source |
|---|---|---|---|---|---|
| **h2** (`hpack`, `h2-lwt`, `h2-lwt-unix`, `h2-eio`, `h2-async`, `h2-mirage`) | 0.13.0 (2024-09-05). Earlier: 0.12.0 (2024-06-24), 0.11.0 (2023-11-03) | See note A | ocaml ≥ 4.08. CI good on 4.11, 4.14, 5.2, 5.4, 5.5 | See note A | opam; anmonteiro/ocaml-h2 issues; `lib/client_connection.ml` @ 0.13.0 |
| **gluten** / `gluten-lwt-unix` / `gluten-eio` / `gluten-async` | 0.5.2 (2024-09-05) | Last commit 2024-09-05. Open PRs, unmerged: #87 Async TLS (2026-03-19), #89 async SSL SNI + ALPN (2026-09-16), #88, #90 (2026-10-03), #86 | TLS libraries are optional dependencies (`tls-lwt`/`lwt_ssl`, `tls-async`/`async_ssl`) | See note B | anmonteiro/gluten @ `ea5b353`; its open PRs |
| **piaf** | 0.2.0 (2024-09-07). 0.1.0 was 2021-02-05 | Last commit 2025-10-01 | Eio only; ocaml ≥ 5.1. CI good on 5.2–5.5 | Uses `eio-ssl`, which handles ALPN. **Exposes no trailers** (none in its sources), so it cannot carry gRPC. Depends on `eio-ssl ≥ 0.3.0`, which requires `eio < 1.4` (see the eio-ssl row) | piaf.opam; anmonteiro/piaf @ `c7428ec` |
| **eio-ssl** | 0.3.0 (2024-06-29) | Master commit 2026-07-25 adds Eio 1.4 support but is unreleased | `eio ≥ 0.12 & < 1.4`; latest Eio is 1.7 (2026-11-17) | OpenSSL binding for Eio. It is how piaf gets an SSL socket into `H2_eio` | opam-repository; anmonteiro/eio-ssl commits |
| **httpun**, `httpun-eio` | 0.2.0 (2024-09-05) | Last commit 2024-11-30 | — | HTTP/1.1 only. It is the successor to httpaf by h2's author (that relationship is from memory). h2 uses its `httpun-types` | opam; h2 dependencies |
| **httpcats** (robur) | 0.3.5 (2026-12-03). Roughly monthly releases in 2026 | Very active | **Miou** scheduler only (not Lwt, Eio or Async); ocaml ≥ 5.0 | Uses `h2 ≥ 0.13`, `h1` and `tls-miou-unix`. ALPN `h2` with ocaml-tls works (`Tls.Config.client ~alpn_protocols`). No gluten: its own driver is about 330 lines (`runtime.ml`) plus about 210 (`http_miou_client.ml`), a useful size reference for per-runner glue. Its API has no trailers | robur-coop/httpcats @ `1427e4e` |
| **h1** (robur fork of httpaf) | 1.1.2 (2026-11-07) | Active | — | HTTP/1.1 only | opam |
| **cohttp** (all backends) | 6.3.0 (opam). Repository active (commits 2026-12-08) | Active | — | **No HTTP/2.** The README lists HTTP/1.1 backends and the `http` parser. `cohttp-curl` could negotiate HTTP/2 through libcurl but exposes no trailers or duplex stream | mirage/ocaml-cohttp README; cohttp 6.3.0 sources |
| **curl** (ocurl) + `curl_lwt` | 0.10.1 (2026-10-25). 0.10.0 was 2025-05-15 | Commits 2026-12-01 (use-after-free and segfault fixes in Multi) | ocaml ≥ 4.11; Lwt via `curl_lwt`; no Eio or Async integration package | See note C | `curl.mli` (0.10.1); ygrek/ocurl commits |
| **hyper** / **dream-httpaf** | hyper 1.0.0~alpha2 (2023-03-29); dream-httpaf 1.0.0~alpha4 | Dormant | Lwt | dream-httpaf pins `h2 < 0.13.0` and uses `ssl` ALPN. Alpha client, no gRPC use | opam-repository |
| **paf** | 0.8.0 (2025-02-18) | — | Mirage | Wraps h2 ≥ 0.10 and `tls-mirage` for MirageOS | opam |
| **haha** (dialohq) | Not on opam | Last push 2025-11-26 | Eio | New HTTP/2 implementation by ocaml-grpc's maintainers. README: "Implementation under construction". Its library depends only on `eio_main`, `angstrom`, `faraday`, `hpack` and `h2kit`, with no TLS library | dialohq/haha `lib/dune` |
| nghttp2 bindings | none | — | — | No opam package; a GitHub search for nghttp2 in OCaml returns nothing | opam-repository; GitHub search |
| Jane Street | none | — | — | No public gRPC or HTTP/2 repository (repository names only, about 300 repositories). `async_ssl` v0.17.0 CHANGES: "Added basic support for using ALPN on the client and server side" | janestreet organisation; async_ssl CHANGES.md |
| `ssl` (ocaml-ssl) | 0.8.1 (2026-11-02) | — | — | Has ALPN: `Ssl.set_context_alpn_protos` and `get_negotiated_alpn_protocol`. Dream's opam file notes this for `ssl ≥ 0.5.8` | opam; gluten `ssl_io.real.ml` |
| `tls`, `tls-lwt`, `tls-eio`, `tls-async` | 2.1.5 (2026-11-05) | Active | `tls`/`tls-lwt`: ocaml ≥ 4.13; `tls-async`: ≥ 4.14 | `Tls.Config.client ~alpn_protocols:["h2"]` | opam |

**Note A: h2.**

- **Maintenance:**
  - Master has seven commits since 0.13.0, all dated 2026-03-08 (performance work, ping
    callbacks cleared on EOF), and none of them is released.
  - The maintainer agreed to "latest release is what I maintain" (#255, 2025-05-30).
  - Roughly 32 open issues and pull requests combined.
- **Open client bugs and gaps:**
  - **#278 (2026-09-22):** a request body larger than the peer's flow-control window,
    closed straight after writing, is cut at the window and END_STREAM is sent early.
    This applies to client request bodies too. Workaround from the issue:
    `Body.Writer.flush w (fun _ -> Body.Writer.close w)`.
  - **#279 (2026-10-18):** no public way to reset one stream. `request` returns only a
    `Body.Writer.t`, and `Body.Reader.close` sends no RST_STREAM. PR #224 "request
    cancelation" has been open since 2023-10-11. Confirmed in the 0.13.0 code.
  - **#240:** a client cannot handle GOAWAY gracefully.
  - **h2-async ALPN:** the `h2-async` TLS/SSL helpers advertise `http/1.1` (PR #276,
    2026-09-16, open).
  - **#252:** a full `dune build` on OCaml ≥ 5.3 fails in hpack's generator. Install is
    not affected (CI good); the fix is PR #274, open.
  - **#275:** the HPACK Huffman decoder drops NUL bytes in header values. This is
    harmless for `-bin` headers, which are base64.
- **Behaviour read in 0.13.0** (`lib/client_connection.ml`):
  - **GOAWAY:** any GOAWAY received goes to `report_connection_error`. h2 then sends its
    own GOAWAY, calls `error_handler` **only if the error code is not NO_ERROR**, and
    shuts the reader and writer down after a flush. This path does not iterate over open
    streams. **Inference, not run:** in-flight streams may get no notification after a
    graceful GOAWAY. The unexpected-EOF path does notify each stream.
  - **Trailers:** a `trailers_handler` is supported per request.
  - **PING:** `ping` is supported.
  - **Receive window:** the default `initial_window_size` is 2^27.
- **TLS per runner:**
  - **Lwt:** `H2_lwt_unix.Client.TLS.create_connection` accepts a `Tls_lwt.Unix.t` built
    by the caller, so a proper authenticator and `alpn_protocols:["h2"]` work.
  - **Eio:** `H2_eio.Client.create_connection` requires `_ Eio.Net.stream_socket`.
    **Checked: a `Tls_eio.t` does not typecheck there** (eio 1.7, tls-eio 2.1.5; the
    missing tags are `Stream`, `Socket` and `Platform`). Options: wrap the TLS flow in a
    custom resource, use `eio-ssl` (capped below Eio 1.4), or write a driver over
    `H2.Client_connection`.
  - **Async:** a `Tls_async` session built by the caller can be passed as
    `(Reader, Writer, closed)` to `H2_async.Client.TLS.create_connection`. The type was
    read in the source but not compiled.

**Note B: gluten.**

- **Lwt and Async TLS defaults do not verify certificates.** The `*_default` TLS clients
  use `~authenticator:null_auth`, i.e. **no certificate verification**.
- **OpenSSL defaults do not verify either.** The SSL default clients create an OpenSSL
  context without loading CAs or setting verification (that this means no verification
  is from memory of OpenSSL's defaults).
- **gluten-async drops ALPN on SSL.** Its SSL client ignores `alpn_protocols`; the code
  comment says "Async_ssl doesn't seem to support configuring the ALPN protocols".
- **gluten-eio only accepts sockets.** Its client takes `_ Eio.Net.stream_socket`.

**Note C: curl and gRPC.**

- **The needed API is present in the binding:**
  - `HTTP_VERSION_2TLS`;
  - a streaming request body through `CURLOPT_READFUNCTION2` returning
    `Proceed | Pause | Abort`, with `Curl.pause` to resume;
  - response trailers through `get_headers [CURLH_TRAILER]` (`curl_easy_nextheader`,
    libcurl ≥ 7.83);
  - the Multi socket and timer API.
- **libcurl's duplex HTTP/2 history:** curl#10433 (2023-02) reported uploads stalling
  once response headers arrived, fixed by curl PR #10443 (2023-02-08).
- **Not tested:** a gRPC-style bidirectional stream through the OCaml binding, end to
  end.
- **Reference system:** libcurl 8.20.0 with nghttp2 1.70.0.

---

## 2. gRPC

| Candidate | Latest release (date) | Activity | Runners / OCaml | Client features and gaps | Source |
|---|---|---|---|---|---|
| **grpc**, `grpc-lwt`, `grpc-eio`, `grpc-async`, `grpc-examples`, `grpc-bench` (dialohq/ocaml-grpc) | 0.2.0 (2023-10-25). 0.1.0 was 2022-10-28; `grpc-eio` exists only at 0.2.0 | See note D | `grpc` ≥ 4.08. CI: `grpc-lwt` good 4.11–5.5; `grpc-eio` good 5.2–5.5; `grpc-async` good 4.14–5.5 | See note E | dialohq/ocaml-grpc @ `b629b55` and tag 0.2.0 |
| **Eio rewrite** (`dialo` branch, package `arpaca`) | Unreleased | Last commit 2026-09-15 | Eio only | See note F | `lib/{client,channel}.mli`, `lib/dune` @ `dialo` |
| Nymphium/grpc-ocaml | Not on opam | Last commit 2022-10-18; 3 stars | — | Wrapper around gRPC C core. Stale | GitHub |
| jeong-sik/grpc-direct | Not on opam | Created 2026-01-18; 0 stars | Eio | Personal gRPC + HTTP/2 ("h2_lite") | GitHub |
| reuna-labs/ocaml-grpc | Not on opam | 2026-08; 0 stars | — | Mirror of ocaml-grpc carrying patches | GitHub |
| mbarbin/eio-rpc | — | Archived 2025-10-17 | Eio | Wrappers over ocaml-grpc | GitHub |
| Twirp (`twirp_core`, `twirp_ezcurl`, `twirp_cohttp_lwt_unix`, `twirp_tiny_httpd`) | 0.2 (2025-04-18) | — | — | Twirp is not gRPC, and Google does not speak it | opam; c-cube/ocaml-twirp README |
| `ocaml-protoc --services` (`pbrt_services`) | 4.1 | — | — | Generates RPC descriptors with unary/stream modes. **No opam gRPC transport uses them**: the only reverse dependencies are `ocaml-protoc` and `twirp_core` | opam reverse dependencies |
| gRPC-Web, Connect, `eio-grpc` | — | — | — | No such opam packages. The search covered package names and descriptions for grpc, http2, protobuf, connect and twirp | opam-repository |

**Note D: ocaml-grpc maintenance.**

- **Last commit on `main`:** `b629b55`, 2025-07-28.
- **Main has moved past the release:** it builds with h2 0.13 (2025-07-11), but the
  released 0.2.0 requires `h2 < 0.13.0`. That conflicts with piaf and httpcats, which
  need `h2 ≥ 0.13`.
- **Open PRs, none merged:**
  - #75 (2026-09-09): Eio flush.
  - #70 (2026-02-21): Eio deadlock against grpc-go, grpcio and grpc-core servers.
  - #69: Async unary race.
  - #68 (2025-11-27): Eio ignores h2 errors; approved but not merged.
  - #56 (2024-04): reimplementation.
- **Open issues:**
  - #74 (2026-03-24): the Eio client hangs forever when the connection drops.
  - #64: hang against a Go server.
  - #57: no client connection reuse, because "ocaml-h2 does not implement goaway".
  - #46: compression.
  - #45: interop tests.
- **A maintainer comment on #56 (2025-03-12):** "the situation escalated and we are
  reimplementing http 2".

**Note E: ocaml-grpc client features and gaps.**

- **Size:** the library is small. The Lwt client is 106 lines and the framing core about
  200.
- **Supported:** unary, server, client and bidi streaming. The caller passes a
  `do_request`, and so owns the connection: TLS and reuse are up to the caller.
- **Not supported:**
  - `grpc-timeout` and deadlines;
  - compression (receiving a compressed message calls `failwith`);
  - `grpc-status-details-bin`, and percent-decoding of `grpc-message`;
  - keepalive, retries, cancellation and message-size limits;
  - any metadata API beyond raw headers.
- **0.2.0 Lwt bug:** on the trailers-only path, 0.2.0 `grpc-lwt` reads `grpc-status`
  from the **request** headers (a variable shadowing slip; fixed on main by PR #58,
  2024-05-17). An error response sent as trailers-only, such as an auth failure, would
  probably leave the status promise unresolved. Read in the code, not run.
- **Eio ordering bug:** `grpc-eio` (0.2.0 and main) awaits the response HEADERS before
  running the handler that writes the request. Per PR #70, that deadlocks against
  servers that hold back HEADERS. Whether Google's front end holds them back for
  StreamingPull is untested.
- **Google:** no report found of anyone using it against Google APIs (web search, and
  the 2020 discuss.ocaml.org thread on gRPC in OCaml).

**Note F: the `dialo` branch rewrite.**

- It builds on `haha` (unreleased) and `pbrt`.
- The API is `Unary`, `ServerStreaming`, `ClientStreaming` and `BidirectionalStreaming`
  over a `Channel` with a connection pool.
- `Channel.create ~sw ~net string` has no TLS parameter.
- It is not a usable dependency yet.

---

## 3. Protobuf

| Package | Latest (date) | OCaml / 4.14 | Maintenance | Fit for googleapis | Source |
|---|---|---|---|---|---|
| **ocaml-protoc-plugin** | 6.3.0 (2026-09-28). 6.2.0 was 2025-09-17 | ≥ 4.08; CI good 4.11–5.5 | Last commit 2026-10-31 | **Best fit.** See note G | Changelog; `emit.ml`; `service.ml`; `deserialize.ml` |
| **ocaml-protoc** + `pbrt`, `pbrt_services`, `pbrt_yojson` | 4.1 (2026-03-29). 4.0 was 2025-11-23 | ≥ 4.08; 4.14 good | Last commit 2026-07-31 | **Its own parser has grammar gaps that googleapis hits.** See note H | `src/compilerlib/pb_parsing_parser.mly` l.196, 253–255 |
| `ppx_deriving_protobuf` | 3.0.0 (2021) | — | Dormant | OCaml types to proto2 only; cannot read `.proto` files | opam; README |
| `pb` / `pb-plugin` | 1.0.0 (2019) | `pb-plugin` not available on 5.x | Dormant | — | opam |
| `protocell` | 1.0.0 (2019) | `base < v0.17` | Dormant | No services, no JSON | opam; README |
| `piqi`, `dtc-pb`, `ocaml-protoc-yojson` | — | — | Obsolete | Not relevant | opam |

**Note G: ocaml-protoc-plugin.**

- **Parsing:** done by `protoc`, so custom options and `google/api` imports are fine.
  This needs a system `protoc` at install time (`conf-protoc`).
- **Supported:** proto3 `optional` (as `option`), `oneof` (as a polymorphic variant),
  maps (as assoc lists), packed repeated fields, proto2 extensions.
- **Well-known types:** bundled as `ocaml-protoc-plugin.google_types`, with JSON mapping
  for all except `Any`. The Timestamp JSON mapping loses nanoseconds (#64).
- **Gaps:**
  - Unknown fields are dropped.
  - No editions support. googleapis is all `proto3` today (Pub/Sub, BigQuery Storage,
    Firestore and `google/api/*`, checked 2026-12-09).
  - Custom options (`http`, `routing`, `field_behavior`) are ignored.
- **Services:** per method, a module with `Request`, `Response` and
  `name = "/pkg.Svc/Method"`, but **no streaming flags**.
- **Code style:** recursive modules.
- **Runtime:** pure OCaml with no C stubs. It pulls in `ppx_expect`, `ppx_inline_test`,
  `omd` and `ptime` (#38 and #44 are open about this).
- **Generated-code size and compile time on googleapis:** unverified; no report found.

**Note H: ocaml-protoc.**

- **Confirmed grammar gaps:**
  - option message literals must be comma-separated, and googleapis writes
    `{ post: "…" body: "*" }` without commas (#254);
  - `reserved "name";` is not accepted (#252), and current `descriptor.proto` uses it;
  - a qualified name split across lines is not accepted (#255).
- **Fixes:** only in open PRs #270, #272 and #268 (2026-07/08).
- **Unverified:** that whole files fail. Whether `descriptor.proto` is rejected is an
  inference from the grammar, not a run. PR #270's author claims 6 of 11 googleapis
  files fail on master; that claim is unreviewed.
- **Otherwise:** proto3 `optional` with presence bits since 4.0.
- **Gaps:** extensions are ignored, unknown fields are dropped, and the well-known types
  are neither bundled nor JSON-mapped (#115, open since 2017).
- **C stubs:** `pbrt` has C stubs and no JS stubs.

---

## 4. Arrow and Avro

| Package | State | OCaml | Usable for BigQuery Storage Read? |
|---|---|---|---|
| `arrow` (LaurentMazare/ocaml-arrow, C++ bindings) | Never on opam, nor in opam-repository-archive. Last commit 2022-07-16 | — | No |
| `talon.arrow` (raven-ml/raven) | Pure-OCaml Arrow IPC reader and writer, added on main 2026-11-08 and **unreleased** | ocaml ≥ **5.5** | Not today, but a good ISC-licensed reference |
| **avro-simple** | 0.1 (2025-11-23). Last commit 2026-10-16 | ≥ 5.0 (4.14 not available) | **Yes on 5.x.** The schema is parsed at runtime (`Schema_json`) and `Decoder` returns a generic `Value.t` over concatenated records. Decimal precision and scale are not kept |
| `avro` / `avro-compiler` (c-cube) | 0.1 (2021-12-12); the repository marks itself DEPRECATED | 4.14 good | Only its primitive readers (`Avro.Input`), on top of which an interpreter would have to be hand-written |
| OCaml FlatBuffers library | None on opam | — | — |

- **4.14 has neither decoder.** Both would have to be written.
- **A minimal Arrow IPC reader for BigQuery's types:** estimated at about 800–1500
  lines, including a hand-written FlatBuffers table reader.
- **Avro:** requesting Avro and decoding with avro-simple is the cheaper path on 5.x.

---

## 5. What Google requires, and the non-gRPC alternatives

Sources: googleapis `c31bac38` (2026-12-08), google-cloud-go `b0744280`, the
google-cloud-python monorepo `c6554042`, the google-cloud-node gax `cae2efd2`,
google-cloud-java `5ccf781e`, the AIPs, and docs pages updated 2026-12-03/07.

**Requirements:**

- **Endpoint:** `SERVICE.googleapis.com:443`, from `google.api.default_host`; the Go
  clients use `…:443`.
- **Regional endpoints:**
  - Pub/Sub: `pubsub.REGION.rep.googleapis.com`.
  - BigQuery Storage: `bigquerystorage.LOCATION.rep.googleapis.com`. The
    regional-endpoints page lists this API as "RPC" only.
- **ALPN:** no Google page states an ALPN requirement. grpc-go ≥ v1.67.0 (2024-09-20)
  rejects TLS without ALPN. [probe] curl negotiated h2 on every host tried, with
  `server: ESF`.
- **Auth headers:**
  - `authorization: Bearer <token>` is added per call, i.e. once per stream at open (Go
    `PerRPCCredentials`). Cached tokens are refreshed 225 s before expiry.
  - Long streams are reopened rather than re-authenticated; Firestore's watch treats
    Unauthenticated as retryable.
  - `x-goog-user-project` carries the quota project.
- **`x-goog-request-params`:** AIP-4222 generates it only for unary and server-streaming
  methods. Bidi routing is handwritten.

| Method | Routing header sent |
|---|---|
| ReadRows (BigQuery Storage) | `read_stream=` |
| AppendRows | `write_stream=` (Python, handwritten); Go currently sends none |
| StreamingPull | `subscription=` (handwritten) |
| Firestore Listen / Write | `google-cloud-resource-prefix: projects/P/databases/D` instead of a routing header |
| Logging tail, Speech | none |
| Bigtable | explicit `google.api.routing` with `table_name` and `app_profile_id` |
| Spanner | `session=` |

- **`x-goog-api-client`:** space-separated tokens, e.g. `gl-go/… gapic/… gax/… grpc/…`.
  Python notes that the order matters.
- **Message sizes:**
  - The gRPC default receive limit is 4 MiB.
  - BigQuery ReadRows sends up to 128 MB per response, and clients lift the limit
    entirely (Go `MaxInt32`, Python `-1`).
  - Java Pub/Sub uses a 20 MB inbound limit and 4 MiB of metadata.
- **Keepalive and stream lifetime:**
  - Pub/Sub docs: "StreamingPull streams always close with a non-OK status". UNAVAILABLE
    means re-establish the stream.
  - Clients send heartbeats every 30 s (an empty `StreamingPullRequest`), because the
    server closes inactive streams at 60 s.
  - Docs recommend `grpc.keepalive_time_ms` 30000.
  - `stream_ack_deadline_seconds` (10–600) goes in the first request.
  - Speech allows 25 KB of audio per request and 5 minutes per stream.
  - Google's maximum connection age, GOAWAY policy and minimum ping interval are not
    documented.
- **Error details:** the `grpc-status-details-bin` trailer is a base64 `google.rpc.Status`
  (gRPC `PROTOCOL-HTTP2.md`). AIP-193 requires an `ErrorInfo` in it.

**Alternatives** (checked in the official clients' sources):

| Method | gRPC kind | REST available? |
|---|---|---|
| Spanner ExecuteStreamingSql / StreamingRead | server streaming | **Yes**, streamed as a JSON array (Go `ProtoJSONStreamReader`, Python REST `ResponseIterator`) |
| Bigtable ReadRows / MutateRows | server streaming | **Yes**, same JSON-array streaming |
| BigQuery Storage ReadRows | server streaming | **No**: no discovery document, no REST transport, listed as "RPC" only. [probe] HTTP/2 GET was reset |
| StreamingPull, AppendRows, Firestore Listen/Write, TailLogEntries, Speech StreamingRecognize | bidi | **No** official client streams them over REST (Python `NotImplementedError`, Go "not yet supported", Node "does not support … bidi") |

- **Firestore** discovery says listen and write are "only available via gRPC or
  WebChannel (not REST)".
- **Logging** `entries:tail` is in discovery. [probe] It accepts a JSON array of
  requests, i.e. half-duplex; that it works after auth is unverified.
- **"gRPC fallback"** (proto over HTTP: `$rpc/…`, `application/x-protobuf`) was removed
  from Node gax in 4.0.1 (2023-07-21) and never supported streaming. [probe] Unary
  `$rpc` still answers.
- **gRPC-Web** on `*.googleapis.com`: no documentation found, and one negative probe.

---

## 6. Synthesis

**Per runner: is there a maintained path to a bidi gRPC client over TLS today?**

- **Lwt (4.14+): closest.** `grpc-lwt` 0.2.0 plus `h2-lwt-unix` 0.12 builds on 4.14.
  - Inputs: a `Tls_lwt.Unix.t` built by the caller (ca-certs authenticator, ALPN h2) and
    `ocaml-protoc-plugin`.
  - Snags: the trailers-only bug above, and none of deadlines, status details,
    cancellation or GOAWAY handling.
  - **Verdict:** a path exists but is unmaintained, and it needs fixes.
- **Eio (5.1+): no.**
  - `grpc-eio` has the response-before-request ordering bug (PR #70), the hang on
    connection drop (#74), and the swallowed h2 errors (#68). None of these is merged.
  - `h2-eio` does not accept a `tls-eio` flow.
  - `eio-ssl` 0.3.0 caps Eio below 1.4.
  - The Eio-first rewrite (`dialo` branch on `haha`) is unreleased and has no TLS.
- **Async (5.1+): no, without work.**
  - `grpc-async` 0.2.0 builds.
  - But `h2-async`'s TLS helpers advertise `http/1.1` and skip certificate verification,
    and gluten's SSL path drops ALPN. The `Tls_async` session has to be built by the
    caller.
  - The client has the same feature gaps as on Lwt.
  - This SDK's Async runner uses libcurl, which makes strategy (iii) natural there.

**What a thin client over `h2` needs:**

- **What `h2` gives:** HTTP/2 framing, HPACK, flow control, a 128 MiB receive window,
  response trailers, trailers-only responses (status in the response headers), PING, a
  sans-IO core with Lwt/Async/Eio drivers, and `H2.Client_connection` for a custom
  driver.
- **What has to be written:**
  - A shared sans-IO core, about 300–500 lines:
    - the 5-byte length-prefixed framing (the compressed flag set to 0, gzip optional);
    - request headers: `:path /pkg.Svc/Method`, `content-type: application/grpc`,
      `te: trailers`, `grpc-timeout`, auth, `x-goog-*`;
    - parsing `grpc-status` and `grpc-message` (percent-decoded) and decoding
      `grpc-status-details-bin` into `google.rpc.Status`, which needs its generated
      proto;
    - mapping HTTP errors to codes;
    - a client-side message-size cap.
  - Per runner, about 150–400 lines:
    - TLS connect with ALPN h2 and a real authenticator;
    - the h2 connection;
    - a deadline timer;
    - keepalive PINGs;
    - message streams in each direction;
    - reconnection.
  - On Eio, add a small adapter, or a driver modelled on httpcats' `runtime.ml` (about
    330 lines).
  - Per service on top: the StreamingPull layer (heartbeats, ack/modack, reconnect on the
    non-OK close), and so on.
- **What has to be worked around in h2:**
  - **No per-stream RST.** Cancel by half-closing or abandoning the stream, rely on the
    server enforcing `grpc-timeout`, or give each long stream its own connection and
    close it.
  - **GOAWAY.** Treat it as UNAVAILABLE plus reconnect, and add a watchdog, because a
    NO_ERROR GOAWAY may leave streams unnotified (inference).
  - **#278.** Flush before close.
  - **Maintenance.** h2's own maintenance is "latest release only", so vendoring or
    forking h2 is a real possibility.

**Ranking:**

1. **(ii) A minimal gRPC client over `h2`, with ocaml-protoc-plugin messages.
   Recommended.**
   - Why: small and under the SDK's control, it fits all three runners, and it reuses
     h2's tested HTTP/2 core.
   - Risks:
     - h2 maintenance;
     - the client gaps listed above;
     - flow-control bugs in large BigQuery reads (#278 and possibly others);
     - Eio TLS glue;
     - a `protoc` build dependency for code generation. That falls only on the
       generator side if the generated `.ml` files are checked in.
   - OCaml 4.14 is fine: h2, tls-lwt and the plugin all build there.
2. **(iii) Bind to a C implementation.**
   - **libcurl:**
     - Pros: available now; the binding is maintained (0.10.1, 2026-10-25, with fixes on
       2026-12-01); it already powers this SDK's Async runner; ALPN and TLS come from
       OpenSSL and are robust.
     - Risks:
       - duplex HTTP/2 through callbacks and pause/unpause has a history of stalls
         (curl#10433), and it has not been tested end to end in OCaml;
       - the gRPC framing still has to be written;
       - integrating with Eio and Async means Multi socket callbacks or a thread pool;
       - libcurl cannot send RST_STREAM except by removing the handle (from memory).
     - It is a good fallback for Async, and a cross-check for (ii).
   - **gRPC C core or nghttp2:** no maintained OCaml binding exists (one stale gRPC-core
     wrapper, from 2022), and it would mean heavy native dependencies. Not recommended.
3. **(i) Depend on `grpc` (ocaml-grpc) as it is. Not recommended.**
   - The last release is 2023-10-25 and pins `h2 < 0.13`.
   - `main` was last committed 2025-07-28; Eio deadlock and hang fixes sit unmerged in
     open PRs; the trailers-only Lwt bug is in the release.
   - It has no deadlines, status details, compression or cancellation.
   - The maintainers' effort has moved to an unreleased Eio-only rewrite on a new
     HTTP/2 library without TLS.
   - Its framing code (about 200 lines) is a fine reference for (ii).

- **js_of_ocaml:** irrelevant here. Browsers cannot do native gRPC, Google offers no
  documented gRPC-Web, and `pbrt` has C stubs anyway.
- **The ranking is untested.** No bidi stream was run on any path. The proof of concept
  below is what would settle (ii) against (iii).

**Minimal proof of concept: Pub/Sub StreamingPull receiving one message (Lwt first).**

1. Generate `google/pubsub/v1/pubsub.proto` with `protoc --ocaml_out`
   (ocaml-protoc-plugin), with `google/api/*.proto` on the include path; the well-known
   types come from `google_types`. Also generate `google/rpc/status.proto`.
2. Open a TCP connection to `pubsub.googleapis.com:443`, then TLS via `tls-lwt` with
   `ca-certs` and `alpn_protocols:["h2"]`. Check that h2 was negotiated, then call
   `H2_lwt_unix.Client.TLS.create_connection`.
3. `POST /google.pubsub.v1.Subscriber/StreamingPull` with these headers:
   - `content-type: application/grpc`
   - `te: trailers`
   - `authorization: Bearer <token from the SDK's existing auth>`
   - `x-goog-request-params: subscription=projects%2FP%2Fsubscriptions%2FS`
   - `x-goog-api-client`
   - optionally `grpc-timeout`
4. Write one framed `StreamingPullRequest{subscription; stream_ack_deadline_seconds=60}`
   and keep the body open, flushing after each write.
5. Read frames until a `StreamingPullResponse` holding `received_messages` arrives.
6. Send a framed request with `ack_ids`, half-close, and read the trailers
   (`grpc-status`, `grpc-status-details-bin`).
7. Publish the test message with the existing REST client, in a test project.

What it validates: ALPN/TLS, framing, trailers, auth, and whether Google's front end
sends HEADERS before the first request. That last point is the deadlock question raised
by ocaml-grpc PR #70. Repeating the run on Eio (with a TLS adapter) and on Async (with a
`Tls_async` session built by the caller) measures the per-runner glue. A libcurl version
of the same run tests (iii).

---

## Could not verify, or taken from memory or inference

- **Never run:** no gRPC call, h2 connection or bidi stream was made on any path. This
  covers:
  - libcurl duplex through the OCaml binding;
  - grpc-lwt's trailers-only hang (code reading only);
  - h2's NO_ERROR GOAWAY leaving streams unnotified (code reading only);
  - whether `Tls_io.descriptor` in gluten-async can be built from outside (read, not
    compiled).
- **Google server behaviour:**
  - whether Google's front end sends response HEADERS before receiving the first
    StreamingPull request;
  - its maximum connection age, GOAWAY policy and minimum ping interval;
  - whether tokens expire mid-stream.
- **Protobuf generators:**
  - generated-code size and compile time for pubsub, BigQuery Storage and Firestore with
    either generator;
  - whether ocaml-protoc-plugin compiles the full googleapis import closure;
  - whether ocaml-protoc fails on whole googleapis files (inferred from its grammar).
- **Possible gRPC transports:** gRPC-Web on `*.googleapis.com`, and whether
  authenticated REST `entries:tail`, `:listen` or `:write` actually stream. Not tested
  with credentials.
- **Memory or inference:**
  - httpun as the httpaf successor;
  - OpenSSL contexts not verifying by default;
  - libcurl being unable to RST a single stream except by removing the handle;
  - the BigQuery Arrow/Avro per-type mapping and the separate schema and batch framing;
  - Speech v2 needing a regional endpoint;
  - the line-count estimates in section 6, a judgement from the sizes of ocaml-grpc and
    httpcats.
- **Search scope:**
  - the Jane Street check covered repository names only;
  - the opam description search used an index dated 2026-05-06;
  - the package-name listing is opam-repository master as of 2026-12-09.

## Proof of concept (2026-12-09)

Run: Pub/Sub's `StreamingPull` over a gRPC layer of our own on `h2` 0.13.0, with
Lwt and `tls-lwt` (certificates checked, ALPN `h2`), on OCaml 4.14, messages from
`ocaml-protoc-plugin` 6.3.0, credentials from `Gcloud_lwt`. The code is on the branch
`grpc-poc`, under `poc/grpc/` (not merged). It received a published message,
acknowledged it on the stream, half-closed and read `grpc-status: 0` in the trailers.
Six live runs; a unit test of the framing; an offline test of `h2`'s GOAWAY handling.

What it settles:

- **The strategy works.** `h2`'s framing, HPACK and flow control worked against Google
  as they are. Sizes: a pure core of 333 lines (framing, headers, statuses), an Lwt
  driver of 459 lines over `H2.Client_connection`, 156 lines reading frame headers.
- **Google sends the response HEADERS with the first response message or with the
  trailers, never before**: not within 2 s of the request HEADERS, nor within 10 s of
  the first request message. A client that waits for them before writing deadlocks
  (ocaml-grpc's Eio client does).
- **Errors are not trailers-only**: response HEADERS (200, `application/grpc`), then
  trailers with END_STREAM, then RST_STREAM NO_ERROR. Seen: NOT_FOUND for a missing
  subscription, DEADLINE_EXCEEDED at the `grpc-timeout`. No
  `grpc-status-details-bin` in any run.
- **After a half-close the stream ends OK**, about 2 s later.
- **`h2-lwt-unix` and gluten are not needed**, and were not used: a driver of our own
  gives the end-of-input and frame-level control they lack. It uses no Lwt-specific
  `h2` API, so Eio (over a `tls-eio` flow) and Async (over a `tls-async` session)
  would be the same loop; neither was built.

`h2`'s gaps, as observed:

- **GOAWAY** (offline test): after any GOAWAY, `h2` stops reading and notifies no
  stream, so streams the server would let finish cannot. The driver reads frame
  headers itself to fail the streams above the last stream id and to end the others
  when input ends.
- **No reset of one stream**: a call can only be abandoned; the server keeps leasing
  messages to it until the connection closes. A deadline of the client is local.
- **Shutdown** sends GOAWAY but does not interrupt a pending read: the driver closes
  TLS after a delay.
- A RST_STREAM with an error code does reach the stream's error handler.

`ocaml-protoc-plugin` on googleapis: `pubsub.proto` and its imports give 52,872 lines
(2.0 MB, mostly doc comments, each three times); `pubsub.ml` compiles in about 6 s
with 474 MB. One generated comment does not lex (`{get|put|...}` in `http.proto`),
patched after generation. Unknown fields are dropped. Services carry no streaming
flags.

A production version needs, beyond this: cancellation of one stream and GOAWAY
draining (a patched or forked `h2`); connections pooled and reopened, with a backoff
on UNAVAILABLE; a token per stream opened; keepalive PINGs with a deadline;
`grpc-status-details-bin` decoded into the SDK's errors; a size cap per method; the
generated code trimmed; then each service's own layer (for `StreamingPull`: leases,
deadline extensions, heartbeats, reopening).

Not verified: a GOAWAY or an error RST_STREAM from Google; streams longer than a
minute; token expiry during a stream; large messages (`h2` issue #278, messages over
several DATA frames); `grpc-status-details-bin`; other methods and endpoints; why the
exactly-once subscription sent no acknowledgement confirmation (the acknowledgement
was checked by the absence of redelivery); Eio and Async.

## A fork of h2 (2026-12-09)

`ocaml-sdks/ocaml-h2`, branch `grpc-client`, on h2's master: four commits, with tests
in h2's own suite (52 client tests), all additive to its API.

- `Client_connection.cancel_request : t -> ?error_code:Error_code.t -> Body.Writer.t ->
  unit`: RST_STREAM (CANCEL by default) for one request; its body is closed, unread
  response bytes are credited back to the connection's window, later frames for it are
  decoded for HPACK and dropped; the other streams go on.
- GOAWAY: the streams above the last stream id fail with REFUSED_STREAM (safe to send
  again), the others go on to their end when the code is NO_ERROR, then the connection
  closes; `request` refuses new streams; `is_going_away`.
- A stream whose response ends before its request is closed when the request ends (it
  stayed half-closed until the connection closed).
- A body closed with bytes held back by flow control no longer ends early (h2's issue
  278), for clients and servers.

The proof of concept builds on it (`vendor/ocaml-h2`): its driver no longer handles
GOAWAY frames itself and cancels for real. Live, on one connection with two
`StreamingPull` streams: after one is cancelled, three messages published afterwards
all reach the other, none the cancelled one; a message published after a lone cancel is
got by a REST pull; a call after shutdown ends UNAVAILABLE at once. Eleven live runs.

Against h2's open pull request 224 (cancellation): that one changes what `request`
returns; this adds a function and handles the frames that arrive after the reset.
Before proposing it upstream: ocamlformat, the Eio and Async wrappers built, the
stream found without a linear scan, the fixes for late frames in a commit of their own.

Still not verified: a GOAWAY or an error RST_STREAM sent by Google (offline tests
only); PUSH_PROMISE on a reset stream; trailers split over CONTINUATION frames (h2
loses them).

## The three runners (2026-12-10)

The proof of concept (`grpc-poc`) now has one core without I/O and a driver per runner,
all run against Pub/Sub: the two live scenarios passed four times each with Eio and
with Async, twice each with Lwt.

- **Shared**: `grpc_core` (333 lines: framing, headers, statuses), `grpc_h2` (474: the
  steps of the read and write loops over `H2.Client_connection`, calls, cancel,
  deadlines, PING, shutdown, and the signature `S` each runner implements), `grpc_tls`
  (24: roots from ca-certs, ALPN `h2`), `wire` (164).
- **Per runner**, about 250 lines each: the TLS connection (`tls-lwt`; `tls-eio` over
  the socket's flow; `tls-async`'s session on the TCP reader and writer), the two loops,
  the call API in the runner's idiom. `h2` needs no socket: its own Eio and Async
  wrappers are not used.
- **Cancellation**: with Eio, a fiber cancelled while it waits on a call resets the
  call, and the connection's fibers belong to the caller's switch; with Lwt and Async, an
  explicit `cancel`, and a deadline on the status.
- **Tests without the network**: the shared core against a fake gRPC server in memory;
  each driver over a socket pair.
- No difference between runners in what is sent or received.

Found on the way: a use of `Lazy.is_val` that fails on OCaml 5; a call open when the
connection ends reported INTERNAL, now UNAVAILABLE.

Not done: back-pressure (received messages queue without bound); reconnection; a token
per stream; ALPN or certificate failures; large messages against Google.

The shape this suggests for packages: a `gcloud-grpc` without a runner (codes, framing,
statuses and their details, the connection and call machine, the TLS configuration,
keepalive and backoff as pure state, a fake server for tests); `gcloud-grpc-lwt`,
`-eio`, `-async` (the connection, the loops, the calls, a channel that reconnects, a
token per stream); the generated messages in packages per API, trimmed; each service's
layer written once over the signature `S`, as the REST layers are over theirs.

The service layers' packages: a library per service in
`gcloud-services-grpc`, with its instances in `gcloud-services-grpc-lwt`,
`-eio`, `-async`; a service whose gRPC layer brings dependencies of its
own gets packages of its own, so that the others' users do not install
them (BigQuery Storage's reader and its Avro decoder, on avro-simple and
zarith: `gcloud-bigquery-storage`, `-lwt`, `-eio`, `-async`). See
`pubsub-subscriber.md` and `bigquery-storage.md`.

## The packages (2026-12-10)

Branch `grpc`: the proof of concept turned into `gcloud-grpc` (the core,
without I/O, 2,900 lines with the fake server), `gcloud-grpc-lwt`, `-eio`,
`-async` (110 to 150 lines each), `gcloud-proto-pubsub` (generated), offline
tests and live checks.

What changed from the proof of concept:

- **TLS without a runner**: `Tls.Engine` under h2, in the core, instead of
  `tls-lwt`, `tls-eio` and `tls-async`. The runners only move bytes over TCP;
  the TLS tests run in memory with a test CA; no runner package depends on a
  TLS wrapper (`tls-lwt` in the 5.4 switch would also have rebuilt conduit,
  cohttp and ocsigenserver).
- **The client written once**: `Client.Make (R : RUNNER)`, where `RUNNER` is a
  monad, a callback to wait on (cancellable), timers and sockets. Channels,
  calls, retries, keepalive and shutdown are in the core, and tested under a
  deterministic runner (virtual clock, sockets in memory) against the fake
  server; the proof of concept had a driver per runner.
- **Errors**: a status is `Gcloud_runtime.Error` (the server's as `Api`
  through `Gcloud_runtime.of_status`, its details decoded by a small protobuf
  reader rather than generated code, so that `gcloud-grpc` does not depend on
  ocaml-protoc-plugin; the client's as `Other (Transport "gRPC CODE: ...")`).
- **Back-pressure**: the proof of concept read h2's body without bound; each
  call now reads only while its queue has room.
- **Typed methods**: `Method.t` with the kind as a phantom type; the proto
  package generates one descriptor per method.
- Kept: the framing, the statuses' mapping, the `RST_STREAM`/GOAWAY tap on
  the bytes read, the use of the h2 fork's `cancel_request`.

h2's server (used by the fake server only) had two bugs found on the way:
a DATA frame larger than half the space left in the connection's window
was reset FLOW_CONTROL_ERROR (`process_data_frame` deducted the frame from
the connection's window before checking it against that window, so a frame
that fills the window exactly was refused); a response that ends with its
headers (`respond_with_string` of an empty body) left the stream counted
against `max_concurrent_streams`. Until they were fixed in the fork
(`pr/server-data-window`, `pr/server-empty-response`, in
`grpc-client-next2`), the fake server withheld the client's bytes at the
connection (`hold_input`) instead of pausing a stream's reader, and tests
of concurrency sent a message first. The fake server now pauses one call's
reader (`Stream.pause_reading`), the blocked-send test fills the server's
window exactly, and `test_max_concurrent`'s first call ends with its
headers.

**The connection's receive window.** h2 gave the connection's receive
window the size of each stream's (`initial_window_size`), so a call whose
messages are not taken used up the connection's window once its own was
used, and the other calls of the connection waited (`test_starvation`,
offline). The fork's `pr/connection-window` adds
`H2.Config.initial_connection_window_size`; `Connection.config` has
`connection_window` next to `window`. Its default is 2^31 - 1, the
largest, rather than a multiple of `window`: per-call flow control is what
holds a slow consumer's server back, and the memory a call can hold is
already bounded per call (`max_queued`, a partial message of `max_receive`
bytes, and `window` in h2, 4 MiB each by default), the calls of a
connection being bounded by the server's SETTINGS_MAX_CONCURRENT_STREAMS
(the client waits beyond it) or by what the program starts. A multiple
`k * window` would cap only the `window` part, at `k * window` per
connection, and let `k` stalled calls stop the others again; the queues
(`max_queued` per call) would still grow with the calls. With the window at
2^31 - 1 there is no room above it: any byte credited back without having
been deducted first fails an assertion in h2 (`send_window_update`). On
`master`, late DATA frames on a reset stream were credited that way;
`pr/late-frames` deducts them first, and `grpc-client-next2` has a test
(`late frames with the largest connection window`) of late frames and of a
cancelled call's unread body at 2^31 - 1. `test_stalled_call` shows another
call going on next to a stalled one, and the stalled call's server held
back; `test_starvation` keeps the stall with `connection_window = window`.

Live (Pub/Sub, `checks/grpc`), with each runner: CreateTopic, GetTopic,
CreateSubscription, Publish, StreamingPull (3 messages received, acknowledged,
half-close answered `OK` by the server; a deadline of 15 s ends the stream
with no redelivery; a cancel; `NOT_FOUND` on a missing subscription),
GetTopic's `NOT_FOUND` (no details sent by Pub/Sub), deletions, a listing of
what is left. One connection per run; no GOAWAY nor REFUSED_STREAM seen.

## The soak check (2026-12-11)

`checks/grpc/soak`: Pub/Sub (a publisher every 2 s, an ordinary and an
exactly-once subscription with the streaming subscriber, holds of 360 s,
one message held past `max_extension`, nacks, a probe subscription opened
just before the first token's refresh) and BigQuery Storage (a slow read
of `samples.natality`, two streams, a block every 20 s, read again at the
end to compare), one channel each, the channels' events logged. A run of
75 minutes with the three runners at once, each its own process
(`systemd-run`, 1 GiB, no swap), then 30 minutes of Async after the fix
below; 3-minute smoke runs and SIGTERM runs before.

What Google did, the same for the three runners unless said:

- **GOAWAY.** Pub/Sub's front end sends two GOAWAY frames, both
  `NO_ERROR`, at once: the first with a last stream 200 above the second
  (`3387` then `3187`; `7667` then `7467`). The debug data says why:
  `max_age` at a connection's age of 3,601 s (Lwt, Async), `load_shed` at
  1,527 s (Eio, whose connection was then younger than an hour at the end).
  The channel opened the next connection in 0.3 to 1.8 s; the streams
  open went on on the old connection to their end (a Pub/Sub connection
  of Lwt closed at 4,483 s, 882 s after its GOAWAY, when the check
  stopped). BigQuery Storage's connection got its `max_age` GOAWAY only
  when the check ended the two read streams, at an age of 4,460 s: 860 s
  past the hour, its two streams going on meanwhile (no other call on
  that connection to end). Inferred: the front end sends `max_age` when a
  stream of a connection older than an hour ends, not at the hour.
- **Streams ended by Pub/Sub.** Every `StreamingPull` stream ended
  `UNAVAILABLE` from the server after 1,715 to 1,760 s ("The
  StreamingPull stream closed for an expected reason and should be
  recreated"), 4 per run (2 per subscription); the subscriber opened the
  next one 0.09 to 0.12 s later. No message lost across the ends.
- **Tokens.** One token per hour (3,599 s); the next fetched at 3,375 s
  (`refresh_margin` 225 s). Streams opened before the expiry outlive it:
  the probe subscription's stream (opened at 3,288 s with the first
  token) ran 882 s past it, the two BigQuery streams (opened at 11 s) 871
  s past it, rows still coming, until the check ended them. No call was
  refused `UNAUTHENTICATED` (the next token came before the expiry).
  Inferred: Google checks the token when a call starts, not during it
  (seen for about 15 minutes past the expiry).
- **Keepalive.** One PING per runner in 75 minutes (each connection gets
  input more often than every 30 s while calls are open), acknowledged
  in 4 to 5 ms. No keepalive timeout, no failed connection attempt, no
  REFUSED_STREAM, no RST_STREAM from the server.
- **Pub/Sub.** 2,215 messages, none lost on any subscription; 2,245
  deliveries each: 29 after a nack, 1 after the lease let go past
  `max_extension` (585 s), none unexplained; exactly-once: no message
  acknowledged twice, the one ack after its lease was let go refused
  (`invalid ack id`). Latency from publish to handler (s): ordinary
  median 0.030 to 0.033, p99 0.10 to 0.16, max 1.8 to 2.1; exactly-once
  median 0.149 to 0.155, p99 0.27 to 0.35, max 2.0 to 3.0; longest gap
  between deliveries 3.6 to 4.8 s (around a stream's end). Exactly-once:
  2,370 unary calls (acks, nacks, extensions, about one a second).
- **BigQuery Storage.** 223 blocks of 4,096 rows (about 70 KB each),
  15.96 MB received per runner for the slow read; no retry, the
  reader's offsets equal to the rows taken, and the rows read again at
  the end equal to the slow read's at every block's end.
- **Memory (RSS).** Lwt 52 MiB (first third's median) then 53 MiB (last
  third); Eio 47 then 45; Async 93 then 116, growing about 0.5 MiB a
  minute: a handler per write left on the writer's `consumer_left` and
  `close_started` (`Deferred.map` of deferreds determined at the
  connection's end), 24 words per write until the connection closes,
  fixed with `Deferred.choose` (`test_grpc_async`). After the fix, 30
  minutes of Async (one connection to Pub/Sub for the whole run, 937
  unary calls and 4 streams on it): 69.3 then 67.8 MiB, against 83 to 96
  MiB and growing over the same minutes before it. The check's margin of 32 MiB passed
  the leaking run (+23.8 MiB); it is 10 MiB for runs of 30 minutes or
  more. Descriptors: constant (10 to 15).
- **The subscriber's stream deadline.** The 3-minute runs showed Eio's
  ordinary subscription extending 77 of its 84 messages at once on
  receipt: the stream's deadline went only with heartbeats, which a
  stream acknowledging every 2 s never sends, so that each message came
  with the old deadline. It now goes with the next request written
  (`test_busy_deadline`); 5 to 7 extensions per runner in the same runs
  after the fix.
- **Extensions in the long run.** The ordinary subscription's
  `extensions` stat was 969 (Eio), 330 (Lwt) and 116 (Async) for the same
  schedule, the exactly-once one's 139 to 141: the check held 13, 4 and 1
  of the ordinary subscription's 20 messages to hold (and the 20 of the
  exactly-once one), since it decided from the time `Publish` answered,
  which often comes after the message (30 ms from publish to handler).
  It decides from the time of sending in the message now. About 72
  extensions per message held 360 s with the 10 s deadline (every 5 s)
  account for the counts; no lease was lost.
- **Cleanup.** Each run deleted its topic and subscriptions; the listing
  at the end found none of its own. SIGTERM during a smoke run (at 45 s)
  stopped each runner within 33 s, cleaned up, and reported the
  interruption.
