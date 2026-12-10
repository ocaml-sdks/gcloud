# Media upload and download (Phase 3, item 3), 2026-12-02

PLAN §3, Phase 3, item 3. Everything below was run unless it says
otherwise:
- offline tests (`test/media`, Lwt with the curl and cohttp backends, and
  Eio; identical output);
- live checks (`checks/media`, both runners) in project
  `<test-project>`, with user credentials;
- three curl spikes against Cloud Storage before the code was written.

## Result

| Item | State |
|---|---|
| Simple, multipart, resumable uploads; downloads (ranges, resumption, generation pin); CRC32C | done; offline and live, Lwt and Eio |
| Resumable: 308 + `Range`, short commits, status query, lost final response, unknown length, cancel, expired sessions, resuming from another process | done; offline (fault injection) and live (except expiry and faults, offline only) |
| Transcoding of gzip objects | done; offline and live (served decompressed, ranges ignored, hash not checked) |
| Async | compiled (`test/media/compile_async.ml` instantiates the scenarios), not run |
| Generator | wired 2026-12-02 (below, "Generator"): every media method of the 523 documents has its variant; `test/media` and `checks/media` use Storage's generated ones |
| Another enabled API with media upload | none: of the enabled APIs (Storage, Pub/Sub, Secret Manager, Service Usage, Logging), only Storage has media methods; how the others differ is counted below |

## Design

`runtime/media/gcloud_media.{ml,mli}` (library `gcloud.media`) holds two
things:

- **descriptions**, made by generated code without I/O:
  - `'a Gcloud_media.upload` and `Gcloud_media.download`;
  - CRC32C;
  - the `multipart/related` body;
  - response headers (`media`).
- **the protocols**, written once: `Gcloud_media.Make (R : RUNNER)`.

The runners wrap the protocols in their own idiom, as `Media` modules:

| | upload data | download |
|---|---|---|
| `Gcloud_lwt.Media` | `String`, `of_stream` (`Lwt_stream`) | `download` (`media * string Lwt_stream.t`), `download_to` (callback), `download_string` |
| `Gcloud_eio.Media` | `String`, `of_flow` | `download c d (fun media flow -> ...)`, `download_into` (a sink), `download_to`, `download_string` |
| `Gcloud_async.Media` | `String`, `of_pipe` | `download` (`media * string Pipe.Reader.t`), `download_to`, `download_string` |

What a runner supplies to `Make`:
- `run`, `sleep`, `now`, and its retry policy;
- `exchange`: one attempt whose response is returned whatever its status,
  sent to the operation's own URL;
- `with_response_body` (its `Runner`'s, `Gcloud_runtime.RUNNER`, also
  exported since 2026-12-05; `with_body` before): one streamed 2xx
  response. `Gcloud_media.RUNNER` is `Gcloud_runtime.RUNNER` with
  `retry_policy` and `exchange`; each runner gives `include Runner` and
  those two.

Credentials go through the same paths as `run`: a provider's token is
renewed, a 401 is retried once, and the quota project is sent.

### Public API (`Gcloud_media.S`, included in each runner's `Media`)

```ocaml
type data = String of string | Stream of { read : unit -> string option io; length : int64 option }

val upload : ?protocol:[ `Simple | `Multipart | `Resumable ] -> ?content_type:string -> ?chunk_size:int ->
  ?idempotent:bool -> ?progress:(int64 -> unit) -> client -> 'a Gcloud_media.upload -> data -> 'a io
val start : ?content_type:string -> ?length:int64 -> client -> 'a Gcloud_media.upload -> 'a Gcloud_media.session io
val send : ?chunk_size:int -> ?offset:int64 -> ?progress:(int64 -> unit) -> client -> 'a session -> data -> 'a io
val status : client -> 'a session -> 'a Gcloud_media.progress io      (* Committed n | Done v *)
val resume : ?chunk_size:int -> ?progress:(int64 -> unit) -> client -> 'a session -> (int64 -> data io) -> 'a io
val cancel : client -> _ session -> unit io
val download_to : ?range:int64 * int64 option -> ?retry:Cloudflare_runtime.Retry.t -> ?timeout:float ->
  ?on_head:(Gcloud_media.media -> unit io) -> client -> Gcloud_media.download -> (string -> unit io) -> Gcloud_media.media io
```

Plus:
- `Gcloud_media.session_uri` and `session_of_uri` (to resume from another
  process);
- `Crc32c` (`string`, `update`, `to_base64`, `of_base64`, `to_int32`);
- `multipart_body`, `media_of_response`;
- `checksum_mismatch : Gcloud_runtime.error -> bool`.

Failures are `Gcloud_runtime.Error`. A CRC mismatch is
`Other (Unexpected {reason = "crc32c mismatch ..."})`.

### Choices

- **Protocol by default:**
  - resumable if the method has it and the data is larger than one
    chunk, or of unknown length;
  - otherwise multipart if there is metadata, else simple.

  Simple and multipart hold the data in memory. A stream sent to a method
  without the resumable protocol (21 methods) is read into memory, up to
  `maxSize`.
- **Chunk size:** 8 MiB by default, which is the documented
  recommendation. It must be a positive multiple of 256 KiB
  (`Invalid_argument` otherwise). Go uses 16 MiB.
- **Read-ahead for streams:** a chunk is sent only once the byte after it
  has been read, or the end reached. The last chunk therefore always
  carries the total (`bytes a-b/N`); `bytes a-b/*` is used before that. A
  stream ending exactly on a chunk boundary still ends with a data chunk,
  not with an empty `bytes */N` request. An empty stream sends
  `bytes */0`.
- **The 308 problem:** both forms are handled.
  - Chunk and status requests carry `X-GUploader-No-308: yes`, so Google
    answers 200 with `X-HTTP-Status-Code-Override: 308`. Fetch in
    `redirect: "manual"` mode makes a 308's headers unreadable, and the
    Go client sends this header for the same reason.
  - A real 308 also works, through the runners' new `exchange`.
- **After a failure** (transport error, timeout, 408/429/5xx, or a 308
  committing nothing):
  - wait (backoff or `Retry-After`, using the client's retry policy);
  - query the status (`bytes */*`) and continue from the committed
    offset;
  - the attempt count restarts whenever the offset moves.

  The attempts at a chunk are an `Openapi_runner.Retry_loop.run` (since
  openapi-gen `9c248f6`): attempt 1 sends the chunk, a later one asks
  the server first; progress ends the run and starts another, so that
  the count and the policy's `max_elapsed` start again. Only the
  failures the attempt marks are retried (with the server's delay, as
  `Retry { safe = true }`, so that `Retry.decide` gives what
  `Retry.delay` did); the data's reads, `advance` and `finish` fail as
  they did. Downloads are a `Retry_loop.run ~progress` (openapi-gen
  `48d60e9`): a failure after bytes arrived waits `delay ~attempt:1`,
  then counts as attempt 2, with `max_elapsed` started again; a
  response ending short of the end after bytes arrived starts another
  run. Before, they kept their own loop, which did not apply
  `max_elapsed`.

  Go and Python resend the same chunk instead. Both are documented ("you
  should either resend the interrupted chunk in its entirety or resume
  the interrupted upload from where it left off"). The query also finds a
  final response that was lost (200 with the object).
- **Unacknowledged data:** the chunk in flight stays in memory until it is
  committed. When fewer bytes are committed than were sent, the rest is
  sent again from the committed offset.
- **Credentials to the session URI:** sent only when the URI is on the
  API's own host (the origin of the operation's root URL).
  - The URI authorises the upload by itself, documented and checked
    live.
  - A `Location` naming another host (an emulator behind a base URL
    override, a proxy) must not receive the token.
  - The session request ignores the client's base URL override. An API
    key is never added to it.
- **Checksums:**
  - Uploads from offset 0: the CRC32C of the data is compared with the
    `crc32c` member of the response. With `crc32c_header` (Storage),
    the last chunk also carries `X-Goog-Hash: crc32c=...` for the whole
    data, and the server then refuses corrupted data (400, checked live).
  - Simple uploads ignore that header (checked live), so they are
    verified after the fact. On a mismatch the object is stored anyway,
    and the error says so.
  - Downloads: checked when the whole data was asked for and the
    response is not transcoded nor content-encoded. MD5 is not checked.
- **Downloads:**
  - Pull the body and stop once the requested range is delivered.
  - A body shorter than its `Content-Length` or `Content-Range` counts
    as broken off.
  - Resume with `Range: bytes=N-[last]` and the pin (Storage:
    `generation=G`, from the first response's `x-goog-generation`).
  - A 206 must start at most at N. A 200 (range ignored) is skipped up
    to N.
  - A 416 at the known end is the end.
- **CRC32C** is written in OCaml, table-driven. No installed opam library
  has it (`checkseum` is not installed; `digestif` has no CRC). The
  arithmetic is on native ints where they have at least 32 bits, and on
  `Int32` otherwise (wasm_of_ocaml).

### Runner changes (cloudflare worktree, branch `gcloud-support`, uncommitted)

- **`exchange`** is new in `Cloudflare_lwt`, `Cloudflare_eio` and
  `Cloudflare_async`, at top level and in `Client`. It returns the whole
  response whatever its status (`Cloudflare_runtime.raw`, header names in
  lowercase), and retries only transport errors and timeouts. It is
  additive.
- **Request framing sent explicitly** (a bug fix, not additive):
  `Content-Length`, or `Transfer-Encoding: chunked` for streamed bodies of
  unknown length. `Http.Header` (http 6.3) takes a request's
  `Content-Range` for the body's length, so cohttp sent neither header,
  and Google's chunk requests arrived with an empty body, which the fake
  server showed. Fixed in:
  - `Cloudflare_eio`: string bodies and streamed uploads. The string body
    code also moved into `send_request`, which `run` and `exchange`
    share;
  - the cohttp backend of `Cloudflare_lwt` (`lwt/cohttp`).

  curl was not affected. Requests without `Content-Range` send the same
  headers as before.

No change to `runtime/gcloud_runtime.*`.

## Protocol points: sources and live observations

The sources are listed at the end.

| Point | Source | Live (curl spikes, then the checks) |
|---|---|---|
| Initiation `POST ...?uploadType=resumable`, `X-Upload-Content-Type`, optional `X-Upload-Content-Length`, metadata JSON or empty body, 200 + `Location` | PRU, objects/insert, Python | yes |
| Chunks a multiple of 256 KiB except the last; at least 8 MiB recommended | PRU | yes: a 713-byte non-final chunk gets 400 "required to be equal or greater than 262144, except for the final request" |
| `Content-Range: bytes a-b/N`, `bytes a-b/*` | PRU, streaming-uploads | yes |
| Empty finalizer `bytes */N` | Go and Python code only, not documented | yes: 200 with the object (not used for data: read-ahead) |
| 308 + `Range: bytes=0-L`; no `Range` = nothing committed; the server may keep fewer bytes than sent | PRU, status-codes | 308 + Range yes; short commits not provoked live |
| Status query `PUT`, `Content-Length: 0`, `bytes */N` or `*/*`; 200/201 once complete | PRU, Python `recover` | yes: `*/*` gives 308 + Range, and on a finished session 200 + the object |
| Overlapping data ignored (same data only) | PRU, RU | yes: chunk 0-524287 resent after 0-262143 committed, 308 |
| A gap (offset beyond the committed bytes) | none | 503. The later requests of that session got 400, but a malformed 713-byte chunk came in between: the two were not separated. Gaps are never sent |
| Expiry: 410 within a week, 404 after; restart | RU | 404 "Not Found" (text) for an unknown `upload_id`; 410 not observed |
| Cancel: `DELETE` → 499; later requests 4xx | PRU, status-codes | 499, and 499 for every later request |
| No authorisation needed on the session URI | RU ("acts as an authentication token") | yes: a status query and a chunk without `Authorization` succeed |
| `X-GUploader-No-308: yes` → 200 + `X-HTTP-Status-Code-Override: 308` | Go `gensupport/resumable.go` only, not documented | yes |
| `X-Goog-Hash` on the final request, for the whole object | data-validation, Go, Python | resumable: a wrong hash gets 400 "Provided CRC32C ... doesn't match"; simple upload: ignored (200) |
| `crc32c` base64, big-endian | objects resource, Go | yes: equal to ours for every object |
| Multipart layout (`multipart/related; boundary=`, metadata part `application/json; charset=UTF-8`, CRLF, `--b--`) | uploading-objects (LF in the example), Python (CRLF, no final CRLF), Go | yes (CRLF, with a final CRLF) |
| Multipart size limit | none for Storage (5 MB is Drive's guidance) | 5000 bytes only |
| `alt=media`, `Range` → 206 + `Content-Range`; 416 past the end | objects/get | yes |
| `x-goog-hash: crc32c=...,md5=...` (one header; several possible) | XML header reference, Python | one header; absent from 206 responses here (present in the research agent's probe of a public object: not relied on) |
| `x-goog-generation`, `x-goog-stored-content-length`, `x-goog-stored-content-encoding` | streaming-reads | yes |
| Resume on the same generation: `generation=G` | streaming-reads, sliced downloads, Python, Go | yes; a wrong `generation` gives 404, `ifGenerationMatch` 412, `If-Match` with a wrong ETag 412 |
| Transcoding: no `Content-Encoding` or `Content-Length`, `Range` ignored (200, whole), hash of the stored gzip bytes; `Accept-Encoding: gzip` gives the stored bytes (and 206) | transcoding, data-validation | yes, all of it; weak ETag `W/...` when transcoded |
| `/download/` prefix (`useMediaDownloadService`) | Discovery's own schema; Java inserts it, Go and Python do not | both paths work (200) |
| `/resumable/upload/...` (Storage's `protocols.resumable.path`) | Discovery document; Go uses `/upload/` for both | yes: both paths work |

Not verified:
- 410 for an expired session;
- that crc32c/md5Hash in the initiation metadata are checked (not used);
- `Origin` with CORS (PRU says to send it in every request when CORS
  matters: browser only, not done);
- the fetch backend (js_of_ocaml) with media, not run;
- whether other APIs (Drive, YouTube...) accept the same headers. They
  share the upload service (`x-guploader-uploadid` in the responses), but
  that is an assumption.

Note: responses carry `x-guploader-uploadid`. In the spike it had the
same value on every request of a session, and a different value for
another session and for each download. Treat it as the session's upload
ID, a secret like the session URI. The checks print neither (the runners'
logs carry URLs, not headers; the checks mask `upload_id`).

## Emission (for the generator)

The spec as written before the generator was wired; what was done differs
in two points (see "Generator").

The generator keeps emitting the metadata request of each media method as
it does now. It adds a `NAME_media` function for each method with
`mediaUpload` and for each with `supportsMediaDownload`. Both kinds are
built from the metadata request, so the generator only adds Discovery
data.

### Upload: a method with `mediaUpload`

```ocaml
val insert_media :
  bucket:string -> ?content_encoding:string -> ... (the method's parameters, as for insert) ->
  ?body:Schemas_15.Object.t ->      (* the request body, made optional *)
  unit -> Schemas_15.Object.t Gcloud_media.upload
```

Generated code (Storage's `objects.insert`):

```ocaml
let insert_media ~bucket ?content_encoding ?if_generation_match ?if_generation_not_match
    ?if_metageneration_match ?if_metageneration_not_match ?kms_key_name ?name ?predefined_acl
    ?projection ?user_project ?body () =
  Gcloud_media.upload
    ~simple_path:
      (Stdlib.String.concat "" [ "/upload/storage/v1/b/"; Gcloud_runtime.path_segment (Stdlib.Fun.id bucket); "/o" ])
    ~resumable_path:
      (Stdlib.String.concat ""
         [ "/resumable/upload/storage/v1/b/"; Gcloud_runtime.path_segment (Stdlib.Fun.id bucket); "/o" ])
    ~accept:[ "*/*" ] ~crc32c_header:true
    (Gcloud_runtime.make ~meth:`POST ~base_url:"https://storage.googleapis.com/"
       ~path:"" (* replaced; any value *)
       ~query:(Stdlib.List.concat [ (* exactly as in insert *) ])
       ?body:(Stdlib.Option.map (fun b -> Gcloud_runtime.Json_body (Schemas_15.Object.jsont, b)) body)
       ~response:(Gcloud_runtime.Json Schemas_15.Object.jsont) ())
```

Discovery fields:

| Field | Emission |
|---|---|
| `mediaUpload.protocols.simple.path` (all 54: absolute, from the root URL, `/upload/...`) | `~simple_path`, a template expanded like `path` (`{x}` with `path_segment`, `{+x}` with `path_reserved`); joined to `rootUrl`, not to `servicePath` |
| `mediaUpload.protocols.resumable.path` (33) | `~resumable_path`, the same way; absent means no resumable uploads |
| `mediaUpload.accept` | `~accept` (documentation; not enforced) |
| `mediaUpload.maxSize` (36 of 54; digits, or the documented `"1MB"`/`"2GB"`/`"3TB"` form) | `~max_size` in bytes, as `int64`. Suffixes are powers of 1024, as I remember the Python client's `_media_size_to_long` doing (not checked) |
| `protocols.*.multipart` | nothing: true for all 54 |
| `httpMethod` | the metadata request's method (POST 50, PUT 3, PATCH 1), used for initiation and simple/multipart |
| `request` (absent for 9) | `?body` of the request schema, or no body parameter at all |
| `response` (absent for 1, `youtube.watermarks.set`) | `~response:Gcloud_runtime.Empty`; the type is `unit Gcloud_media.upload` |
| API = `storage`, method `objects.insert` | `~crc32c_header:true` (a one-line profile table) |

The doc comment should say which protocols the method has and its
`maxSize`.

### Download: a method with `supportsMediaDownload`

```ocaml
val get_media : bucket:string -> object_:string -> ?generation:int64 -> ... -> unit -> Gcloud_media.download
let get_media ~bucket ~object_ ?generation ... () =
  Gcloud_media.download ~pin:Gcloud_media.storage_generation
    (get ~bucket ~object_ ?generation ... ())        (* the generated metadata request *)
```

- `Gcloud_media.download` adds `alt=media` and ignores the response
  codec. It takes any `'a op`, including the methods whose metadata
  response is absent (5).
- `~pin:Gcloud_media.storage_generation` only for Storage methods with a
  `generation` parameter (`objects.get`). There is no pin elsewhere: a
  resumed download there could mix versions. Storage honours `If-Match`
  (checked live), so an ETag-based pin could cover other APIs; it is not
  done.
- `useMediaDownloadService` (19 of 23): ignored. The plain path works for
  Storage (checked live), and Go ignores it too. Java inserts `/download/`
  after the root URL. If another API needs it, emit the metadata request
  with `rootUrl ^ "download/" ^ servicePath` as the path prefix.
- Discovery marks `storage.objects.insert` with `supportsMediaDownload`
  wrongly (Go's generator notes it). That flag is absent from the preferred
  document of 2026-12-01: "upload+download: []" below.

### All media methods (preferred versions, 2026-12-01)

Computed from `gcloud-scratch/disc/docs` (the preferred versions of
`apis.json`) with a one-off Python script, not kept. The counts:

- **54 upload methods**, in 22 APIs: androidpublisher 10, youtube 8,
  artifactregistry 7, gmail 6, displayvideo 3, aiplatform, dfareporting
  and drive 2 each, and 14 others 1 each. Storage is the only enabled API
  among them.
- **21 without the resumable protocol:**
  - artifactregistry 5 of 7;
  - the `media.upload` methods of aiplatform, checks, chromepolicy,
    chromewebstore, cloudsearch, cloudsupport, displayvideo,
    firebaseappdistribution, walletobjects;
  - dfareporting 2, displayvideo 2, groupsmigration, run
    `sourceUploads.upload`, aiplatform `publishers.files.upload`.
- **36 with `maxSize`:** from 6 MiB (`youtube.channelBanners.insert`) to
  5 TiB (Drive). Storage has none.
- **Root:** every `simple.path` starts with `/upload/`, so 0 differ.
  Every `resumable.path` (33) is `/resumable` followed by the simple path
  (counted). Go uses the simple path for both; both work for Storage
  (checked live).
- **`accept`:** `*/*` 29, `message/*` 6 (Gmail), image types 7,
  `application/octet-stream` (and APK) 7, others 5.
- **Upload methods also marked `supportsMediaDownload`:** 0.
- **Without a request body:** 9 (androidpublisher 7,
  `groupsmigration.archive.insert`, `youtube.thumbnails.set`). Only
  simple uploads apply; metadata is impossible.
- **Without a response:** 1. **Initiated with PUT or PATCH:** 4
  (`gmail.users.drafts.update`, `youtube.playlistImages.update`,
  `youtube.captions.update`, `drive.files.update` PATCH).
- **23 download methods**, in 17 APIs. 19 have `useMediaDownloadService`.
  Only `storage.objects.get` has a `generation` parameter. 5 have no
  response type (download only: `drive.files.export`,
  `androidpublisher.*.download` (2), `youtube.captions.download`,
  `doubleclicksearch.reports.getFile`).

The design covers all of these:
- `resumable_path` is optional;
- `max_size` is optional;
- the metadata body is optional;
- the response can be `Empty`;
- initiation uses the method's own HTTP method;
- the paths are absolute from the root URL.

## Tests (`test/media`, under `dune test`)

`Fake_gcs` is a small Cloud Storage written from what was observed live.
It covers simple, multipart and resumable uploads, `alt=media` with
ranges, and generations.

**Faults** injected per request:
- a dropped connection mid-chunk (part kept);
- 503 on a chunk;
- a 308 with a shorter `Range`;
- a lost final response;
- a wrong `crc32c` answered;
- a truncated download, and a truncated download followed by a new
  generation;
- a flipped byte;
- a transcoded gzip object;
- sessions expired (404, 410);
- `X-GUploader-No-308` honoured or not.

**Scenarios** (`scenarios.ml`), run with Lwt (curl and cohttp backends)
and Eio, with identical expected output:
- CRC32C test vectors (RFC 3720), incremental use, base64;
- the exact multipart body;
- the exact requests of each upload (`Content-Range`, `X-Goog-Hash`,
  `X-Upload-Content-Length`);
- unknown lengths (600 KiB, 512 KiB = 2 chunks, empty);
- cancel;
- resuming in a "new process" from the session URI;
- checksum mismatches (upload and download, also through each runner's
  stream);
- whether credentials are sent to the session URI (emulator: no; same
  host: yes);
- ranged and interrupted downloads (resumed twice, `generation` pinned);
- a replaced object (404 instead of mixed data);
- `maxSize` and argument checks.

`compile_async.ml` instantiates the scenarios with `Gcloud_async`; it is
compiled, not run.

## Live checks (`checks/media`, opt-in)

Run with `GCLOUD_CHECK_PROJECT=... _build/default/checks/media/live_{lwt,eio}.exe`.

1. Create a bucket `gcloud-ocaml-check-media-RUNNER-RANDOM` with soft
   delete off (retention 0, as the response confirms).
2. Upload:
   - simple, 1000 bytes;
   - multipart with metadata, 5000 bytes;
   - resumable, 2 MiB + 12345 bytes in 9 chunks of 256 KiB;
   - resumable, broken after the first chunk and resumed from the session
     URI;
   - unknown length (600 KiB + 7, and 512 KiB on a chunk boundary).
3. Cancel a session (499).
4. Download every object:
   - whole (`download_to` and the runner's stream), comparing bytes and
     CRC32C;
   - one range.
5. A download interrupted by its writer after 1 MiB and resumed
   (`&generation=G` in the second request).
6. Preconditions: 412 and 404.
7. A gzip object (hand-made with stored deflate blocks): served
   decompressed, range ignored and cut client-side.
8. Delete everything, then list `gcloud-ocaml-check-*` buckets, live and
   soft-deleted.

About 4 MiB uploaded per run. The output of 2026-12-02 is in the report of
this task. Both runners: "all checks passed", 0 buckets left.

## Limits and to do

- Not run:
  - the fetch backend: browsers need the `Origin` header and CORS
    allowing `X-GUploader-No-308`;
  - Async.
- The live interruptions are client-side: a source that fails, a writer
  that fails. Network faults (dropped connections, 503, short commits,
  lost responses, truncated bodies) are exercised offline only.
- Each request has the client's timeout (60 s by default), chunk
  included. Large chunks on slow links need `Client.make ~timeout`. The
  timeout is not per byte.
- Not implemented:
  - parallel composite uploads;
  - sliced downloads;
  - MD5 checks;
  - an ETag pin for non-Storage downloads.
- `Gcloud_lwt.Media.download`: a stream left unread holds its producer
  until the transfer's idle timeout.

## Generator (2026-12-02)

Everything below was run.

- **Where.** In the driver only (`gen/src/main.ml`, `media`), no change to
  the vendored generator. `Discovery` keeps each method's `mediaUpload`
  and `supportsMediaDownload` in its `extra`, also for a method it skips
  (HTTP method), so that its variant is reported. The variants are
  appended to the resource's module, after its operations, under
  "Media upload and download", and listed in its header.
- **Upload.** The metadata request is the one `Emit.emit_op` writes for
  the method with the body removed, plus `?body:(Option.map ...)`: the
  same query and header code, enums included. Response: the method's,
  `Custom_response` included (`checks.media.upload` and
  `firebaseappdistribution.media.upload` answer an `Operation.t`, so
  their type is `X Gcloud_runtime.Operation.t Gcloud_media.upload`).
  Paths: `Emit.path_code` on the media template, `{+x}` reserved as in it.
- **Download.** `Gcloud_media.download [~pin] (NAME args ())`, calling
  the generated function.
- **Differences from the spec.** `~path` is the method's own path, not
  `""`: `Gcloud_media.upload_op` is then the method's metadata request,
  as its doc says (the hand-written `Storage_media` did the same). The
  name is `NAME_media` with a trailing `_` of `NAME` dropped.
- **Profile table** (`Profile_google`): `media_crc32c_header`
  (`storage.objects.insert`), `media_pins` (`storage.objects.get`:
  `Gcloud_media.storage_generation`).
- **`maxSize`:** digits, or `KB`/`MB`/`GB`/`TB` (powers of 1024); all 36
  are digits. Not understood: the variant is not generated, with the
  reason.
- **Not generated, with a reason** in the header and the report: the
  method not generated, `NAME_media` taken, a non-JSON body, a media path
  not absolute or with an undeclared variable, no simple path, `maxSize`
  not understood. None occurs in the 523 documents.
- **Docs:** each variant says which protocols it has (and their paths),
  that a non-resumable upload holds the data in memory, the accepted media
  types, the maximum size, Storage's CRC32C header, whether a resumed
  download is pinned, and repeats the method's parameters. `dune build
  @doc`: 0 warnings.
- **Report line:** `media variants: U uploads, D downloads, N not
  generated` replaces `N media variants not generated`.
- **Library:** `gcloud.media` in the `dune` of an API with variants.

Counts (generation only of all 523 documents with
`gcloud-scratch/presence/ann311`; output not kept): 523 generated, **71 uploads and 36
downloads** (107, every media method), 0 not generated; the 311 preferred:
54 and 23. In `api/` (12 versions, `gen/gen-api.sh` twice, identical):
Storage `objects.insert_media` and `get_media`, BigQuery
`jobs.insert_media`, Run `projects.locations.sourceUploads.upload_media`;
the "Not generated" lists of the media variants are gone from their
headers.

Compiled (`.cma` and `.cmxa`): the 311 preferred versions and the 11
other documents with media methods (agentregistry v1alpha, aiplatform
v1beta1, artifactregistry v1beta2, chromewebstore v1.1, cloudsupport
v2beta, dfareporting v3.5, displayvideo v2 to v4, drive v2, health
v4beta): 322 generated, 0 failed, every media method among them (71 and
36), 25 min wall at a load of 50 to 60 on 8 cores. Not compiled: the 201
other documents, which have no media method (the machine was loaded). The
run used `gcloud-scratch/presence/scripts/genall_par.sh` (dev/genall.sh
with generation in parallel), not `dev/genall.sh`, whose sequential
generation, niced, did 27 documents in 20 min. Scratch output not kept.

`gen/test`: uploads with and without resumable (`insert`, `update`),
`maxSize` in bytes and in KB, not understood (`archive`), without request
body (`attach`), without response (`stamp`, `unit Gcloud_media.upload`),
initiated with PUT (`update`); downloads with and without response type
(`get`, `export`), and one of a method not generated (`watch`, HEAD). The
generated interface and code are printed, and the requests made through
`Gcloud_media.Make` over a synchronous runner that prints them.

`test/media/storage_media.ml` deleted: `test/media` and `checks/media` use
`Gcloud_storage_v1.Objects.insert_media` and `get_media`. The offline
expected outputs are unchanged. Live (`checks/media`, both runners,
project `<test-project>`): all checks passed, 0 buckets
left (live and soft-deleted), output as before but for bucket names and
generations.

## For the README (in README.md since 2026-12-02)

> **Uploads and downloads.** Media methods have a `_media` variant
> returning a `Gcloud_media.upload` or `Gcloud_media.download`, run by
> each runner's `Media` module:
>
> ```ocaml
> let* obj = Gcloud_lwt.Media.upload client
>     (Gcloud_storage_v1.Objects.insert_media ~bucket ~name:"a.bin" ()) (String data) in
> let* media, body = Gcloud_lwt.Media.download client
>     (Gcloud_storage_v1.Objects.get_media ~bucket ~object_:"a.bin" ())
> ```
>
> Uploads choose simple, multipart or resumable uploads by size. Resumable
> sessions recover from failures from what the server has committed, and
> can be resumed by another process from `Gcloud_media.session_uri`.
> Downloads stream (Lwt stream, Eio flow, Async pipe), take ranges, and
> resume after a broken transfer (on the same generation for Storage).
> CRC32C is checked both ways when the server reports one.

## Sources

Fetched 2026-12-02 by a research agent. The quotes are in its report.
`cloud.google.com/storage/docs` now redirects to
`docs.cloud.google.com/storage/docs`.

- PRU: https://docs.cloud.google.com/storage/docs/performing-resumable-uploads
- RU: https://docs.cloud.google.com/storage/docs/resumable-uploads
- https://docs.cloud.google.com/storage/docs/streaming-uploads
- https://docs.cloud.google.com/storage/docs/uploading-objects
- https://docs.cloud.google.com/storage/docs/json_api/v1/objects/insert
- https://docs.cloud.google.com/storage/docs/json_api/v1/objects/get
- https://docs.cloud.google.com/storage/docs/json_api/v1/status-codes
- https://docs.cloud.google.com/storage/docs/data-validation
- https://docs.cloud.google.com/storage/docs/transcoding
- https://docs.cloud.google.com/storage/docs/streaming-reads
- https://docs.cloud.google.com/storage/docs/sliced-object-downloads
- https://docs.cloud.google.com/storage/docs/retry-strategy
- https://docs.cloud.google.com/storage/docs/xml-api/reference-headers
- https://developers.google.com/workspace/drive/api/guides/manage-uploads
- https://developers.google.com/discovery/v1/reference/apis, and the
  Discovery service's own document (`useMediaDownloadService`)
- Go: `googleapis/google-api-go-client`:
  - `internal/gensupport/resumable.go`, `media.go`;
  - `googleapi/googleapi.go`;
  - `storage/v1/storage-gen.go`.
- Python: `googleapis/google-resumable-media-python` (archived) and
  `googleapis/python-storage` (`google/cloud/storage/_media/`,
  `blob.py`).
- Java: `google-api-java-client-services`, `Storage.java`
  (`Objects.Get`, `/download/`).
