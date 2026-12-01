# gapi-ocaml: what it is, what to reuse (2026-12-01)

Source: `astrada/gapi-ocaml`, default branch `beta`, HEAD `b6f3341` (2026-03-17, "Update to version
0.4.9"), read from a clone; nothing was built or run. Clone and history in
`/tmp/claude-1001/-home-jerome-tmp-gcloud/2a9710fa-fce5-4910-969f-6e68a975b641/scratchpad/study/clones/gapi-ocaml`.

## Summary

A synchronous, curl-based client with committed generated bindings for 18 versions of 16 mostly
consumer APIs (the opam description lists 17). Most have not been regenerated since 2015–2018; three were regenerated in 2025. Its
generator cannot handle current Cloud APIs. Nothing
is worth sharing as code. Contributing is not realistic: the I/O model, the dependencies and the
API shape all differ from ours. A few behaviours are worth copying (listed below).

## How the bindings are produced

- **Generator:** `tools/serviceGenerator.ml` and `serviceGeneratorState.ml` (about 2,900 lines).
  - It reads a Discovery document, fetched at run time through gapi's own `GapiDiscoveryV1Service`
    (`-api X -version Y`, with a local cache).
  - It writes `gapi<Api><Ver>Model.ml/.mli` (records with lenses, `render`/`parse` functions) and
    `...Service.ml/.mli` (one function per method).
  - `tools/README.md`: "still experimental, it has not yet been tested to generate correctly all
    the API bindings".
- **Generated output is committed.** The last regeneration of each API, from `git log` per
  file:
  - Discovery, Sheets v4, Drive v3: 2025-05.
  - Calendar: 2021-09.
  - Gmail models: 2018-08.
  - BigQuery v2 contents: 2016-10 (models 2015-12).
  - Most `*Service.ml` files were last touched on 2020-06-13 by a cleanup commit ("Remove
    obsolete gdata support"), not by a regeneration.
  - Whether any generated file was also edited by hand was not checked.
- **Seven of its 18 API versions** (16 APIs; AdSense and Drive in two versions) **no longer exist** in
  today's directory (`apis.json`): adsense v1.1 and v1.4, analytics v3, blogger v2,
  pagespeedonline v1, plus v1, urlshortener v1.
- **Not handled, from reading (none found by grep):**
  - reserved expansion `{+name}` (path segments are split on `/`, and `{id}` is looked up as a
    parameter name, so `+name` would not resolve);
  - `flatPath`;
  - schemas of a type other than object, array or scalar (`failwith "Unexpected ..."`);
  - only formats `date-time`, `date` and `int64` are typed. Everything else becomes `string`,
    including `google-datetime` (4,182 preferred members), `google-duration`, `uint64`, `byte`
    and type `any`;
  - `integer` becomes `int` whatever the format.

  Since 10,294 preferred methods use `{+name}`, current Cloud APIs are out of its reach without
  generator work.

## Runtime model

- **I/O:** blocking libcurl through `ocurl`. `GapiConversation.Session.t` holds the curl handle,
  configuration, auth context, cookies and etag.
  - Every call has the shape `... -> Session.t -> 'a * Session.t`.
  - `GapiMonad.SessionM` is a state monad over that pair, not an I/O monad.
  - There is no Lwt, Async or Eio support, and none is possible without a rewrite.
- **Dependencies:** `cryptokit`, `ocurl`, `yojson`, `camlp-streams`, `cppo`, plus vendored and
  patched copies of Ocamlnet's `netstring` and `netsys` (C stubs included).
  - opam marks it `available: [ os != "win32" & os != "macos" & os != "freebsd" ]`, i.e. Linux only.
- **Members:** every field is a plain, non-optional record member with an `empty` default (`""`,
  `0L`, `GapiDate.epoch`, `[]`).
  - `GapiJson.render_value` drops a member equal to its default.
  - So a member cannot be cleared or explicitly set to `false`, `0` or `""`, and absent and zero
    cannot be told apart.
  - Exception: `render_nullable_string_value` sends `null`.
  - Required method parameters become labelled arguments, the others optional arguments.
- **64-bit integers:** `string`/`int64` becomes `int64`, sent as a JSON string (`Int64.to_string`).
  - `uint64` stays `string`.
- **Dates:** `date-time` becomes `GapiDate.t = Netdate.t` (Ocamlnet), as RFC 3339 strings.
  - `google-datetime` stays `string`.
- **Pagination:** none beyond exposing `pageToken`/`maxResults` arguments and the `nextPageToken`
  member; the caller loops.
- **Media:**
  - Upload uses the resumable protocol (`uploadType=resumable`, chunked, 308 `ResumeIncomplete`
    handled in `GapiRequest`), from a file, string or bigarray.
  - Download goes to a file or buffer, with ranges.
- **Errors:** exceptions per HTTP status (`BadRequest`, `NotFound`, `Conflict`, `TooManyRequests`,
  ...), each carrying the session.
  - `GapiService.ServiceError` carries the decoded legacy error body (`errors[].domain`, `reason`,
    `message`).
  - The newer `error.status` and `details` are not modelled.
- **Retries:** 500, 502, 503 and 504 are retried up to 4 times with exponential backoff. 429 is
  not retried.

## Auth

- **Flows:** OAuth 2.0 authorization code (URL, exchange, refresh, revoke) and device flow
  (`GapiOAuth2Devices`). OAuth 1.0a and ClientLogin also remain.
- **Service accounts:** JWT bearer (`GapiOAuth2ServiceAccount`, with optional `sub` for domain-wide
  delegation), from the JSON key file.
  - **Crypto:** RSA via `Cryptokit.RSA.sign`. The EMSA-PKCS1-v1_5 encoding (SHA-256 DigestInfo)
    is hand-written, and the PKCS#8/PKCS#1 key is parsed with vendored `Netasn1`. So it does
    without `mirage-crypto`/`x509` at the cost of hand-rolled ASN.1 and padding.
- **Refresh is reactive only:**
  - on a 401, refresh once and retry;
  - before the first request if the token is empty.

  There is no use of `expires_in` and no proactive refresh. Callers can plug in their own refresh
  function (`refresh_access_token : (unit -> string) option`).
- **Not supported (none found by grep):** application default credentials,
  `GOOGLE_APPLICATION_CREDENTIALS`, the metadata server, workload identity federation and
  service-account impersonation (`iamcredentials`). Only domain-wide delegation (`sub`) is
  there.

## Activity

- 807 commits since 2011-10, one maintainer (with occasional outside PRs). Commits per year:
  - 2020: 40
  - 2021: 6
  - 2022: 7
  - 2023: 11
  - 2024: 2
  - 2025: 22
  - 2026: 8
- Recent work is maintenance: OCaml 5 support (2023, by vendoring Ocamlnet), the cryptokit 1.21
  bump, ocamlformat, adding Sheets v4 (2025-05), and exposing detailed OAuth2 exceptions
  (2026-03).
- 99 stars, 1 open issue (GitHub API, 2026-12-01).

## Conclusions

- **To learn from:**
  - resumable upload as a state machine (`GapiMediaResource.upload_state`);
  - retry on 5xx with backoff;
  - refresh-on-401 as a fallback in addition to expiry-based refresh;
  - the service-account JWT steps, as a checklist (claims, `aud`, `sub`).
- **To avoid:**
  - defaults instead of `option` without a way to send zero values (the problem 6.6 addresses);
  - committing generated code that drifts from the API;
  - a generator that needs the network and its own runtime to run;
  - blocking curl in the core;
  - an exception per status.
- **Sharing or contributing:** not realistic.
  - Different I/O model: synchronous session-passing, against our operations-as-values with
    runners.
  - Different dependencies: Ocamlnet vendored, cryptokit.
  - Different scope: consumer APIs, with users of its current signatures.
  - What could be offered later is a pointer from its README to a Discovery-complete library, if
    ours covers its APIs.
  - Its users (Drive, Gmail, Calendar, Sheets) are served by our "generate everything" scope
    (6.3).

## Not verified

- Behaviour at run time (nothing was built or run). Statements about unsupported `{+name}` and
  formats come from reading the generator, not from running it on a current document.
- Whether the generator still produces compilable code for today's Drive, Gmail or Calendar
  documents.
