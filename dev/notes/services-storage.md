# Cloud Storage service layer (Phase 4), 2026-12-03

PLAN §3 Phase 4, the first service. `services/storage/` (`Gcloud_storage`,
instances `Gcloud_storage_lwt`, `_eio`, `_async`), guide
`doc/services/storage.md`. Everything below was run unless it says
otherwise: offline tests (`test/services/storage`, Lwt with curl, Eio,
Async: identical outputs), live checks (`checks/services/storage`, the
three runners, and `js/` under node) in project
`<test-project>` with user credentials.

## Result

| Item | State |
|---|---|
| Buckets: create, get/exists, list, update (labels, versioning, soft delete), delete (with contents) | offline and live, 3 runners |
| Objects: put (string, streams of known and unknown length, resumable above a threshold, progress, CRC32C), get (string, writer, runner streams, ranges, generation), stat/exists, update, delete (also by generation), copy, rewrite loop, compose, list (prefix, delimiter, pages, versions, offsets) | offline and live, 3 runners; `match_glob` passed through, not run |
| Names with `+`, space, `&`, `#`, `%`, `?`, `=`, non-ASCII; a `+` prefix and delimiter | offline and live, 3 runners (paths and queries: curl, cohttp-eio and Async's curl agree with the server) |
| Buckets: update of versioning and soft delete, plain delete of an empty bucket; sessions cancelled (499) | live, 3 runners |
| Preconditions (412), `is_not_found`, `is_precondition_failed`, `is_conflict` | offline and live (412 on put, get, delete, update, bucket update) |
| Retries by precondition | offline only (fault injection: 503 then success, or no retry) |
| Resumable sessions described by a string, resumed by another client | offline and live (two client instances in one process) |
| V4 signed URLs: canonical request, string to sign, URL | offline: 28 of Google's 29 vectors, natively (whole URL, signed with the dummy key) and under js_of_ocaml (without signatures) |
| Signers: service-account key, IAM Credentials `signBlob` | offline only: no key may be created, the IAM Credentials API is not enabled |
| js_of_ocaml (`openapi-lwt-js`, node) | live: a small scenario (`checks/services/storage/js`) |

## Design

- One functor, `Gcloud_storage.Make (R : RUNNER)`. `RUNNER` is
  `Gcloud_runtime.RUNNER`'s members written out (see "Runtime change"),
  the runner's `Media : Gcloud_media.S`, and `default_project` (the
  credentials' project id, else their quota project). Instances apply it to
  `Gcloud_lwt.Runner` and `Gcloud_lwt.Media` (and Eio's, Async's) and add
  their streams. `S` constrains `data` to be the runner's
  `Media.data`, so `Gcloud_lwt.Media.of_stream` and the like feed `put`.
- Runner-neutral streams: listings are pull functions
  (`unit -> 'a option io`, a page fetched when the previous is used up),
  uploads take `Gcloud_media`'s `data`, downloads push into a writer
  (`get_to`). The instances: `to_stream` (`Lwt_stream`), `to_seq`,
  `to_pipe` (`Ok`/`Error`); `of_stream`, `of_flow`, `of_pipe`;
  `get_stream`, `get_flow`/`get_into`, `get_pipe`.
- Own records (`bucket`, `obj`, `entry`) with `raw` (the generated
  record). Times are `Ptime.t`; members the API always sends are plain
  (`Ptime.epoch`, `0L`, `""` if a response lacked them).
- Absent: `None` from `Buckets.get`, `Objects.stat`, `get_string`,
  `get_to` and the instances' streaming gets; an error elsewhere. A missing
  bucket is also `None` there, as in Go and Python: the server's two 404s
  differ only by message (live: "The specified bucket does not exist." and
  "No such object: B/O"). A 404 after the first bytes of a download (a
  resumption whose generation is gone) is an error, not `None`.
- Retries (`~idempotent` passed on every call, because the runtime's
  default by HTTP method disagrees with Storage's rules both ways: DELETE
  and PUT would be retried, `buckets.insert` POST would not): as
  `googleapis/conformance-tests` `storage/v1/retry_tests.json` (fetched
  2026-12-03, `bd81c30`): always idempotent: gets, lists,
  `buckets.insert`, `buckets.delete`; conditionally (precondition
  present): `objects.insert`, `copy`, `rewrite`, `compose` with
  `if_generation_match`, `objects.patch` and `buckets.patch` with
  `if_metageneration_match`, `objects.delete` with `generation` or
  `if_generation_match`. Session chunks and downloads: `Gcloud_media`'s.
  Session start: retried (creates nothing). `signBlob`: retried.
- Uploads: up to `resumable_threshold` (8 MiB) bytes of known length, one
  multipart request with the metadata (a stream of known length is read
  into memory first); the CRC32C of the data is put in the metadata
  (`crc32c`), which the server checks before storing (400, live). Beyond, or of unknown length, a resumable session (`X-Goog-Hash`
  on the last chunk). `~crc32c` puts an expected CRC in the metadata of
  either: the server checks it (live, also for a session), which covers a
  session resumed from an offset, where the data's CRC cannot be computed;
  `Uploads.send` from an offset also compares the object's CRC with it.
- `Objects.update` and `Buckets.update` send `null` for removals
  (`metadata.k: null`, `cacheControl: null`): the generated record and
  `Gcloud_runtime.with_nulls` (since `generator-pass-2`; the generated
  `patch` operation with its body replaced by JSON before).
- `Objects.rewrite`: metadata in a rewrite request body replaces all of
  the source's (live: `{"storageClass":"NEARLINE"}` alone gave an object
  with no content type nor custom metadata). With `storage_class`,
  `content_type` or `metadata`, the source is read first, its writable
  metadata sent with the changes, its generation pinned. With none of them
  the body is `{}` and the server copies the metadata (live, for `copy`).
- Sessions: `Uploads.to_string` is JSON (`v`, `uri`, `bucket`, `name`,
  `contentType`, `length`, `crc32c`, `userProject`); `of_string` rebuilds
  `Objects.insert_media ~bucket` and `Gcloud_media.session_of_uri`
  (credentials go to the session URI only on the API's own host).
- Signed URLs: `Signed_url.prepare` is pure; SHA-256 is
  `Openapi_runtime.Sha256`, in OCaml on `Int32` (no hash library is a
  dependency; native ints have 31 bits under wasm_of_ocaml). A port in the host is left out of the signed host
  header and kept in the URL, as the vectors expect. `signed_url` takes
  the time from the runner's clock (`Runner.now`) unless `~now`.
  `key_signer` reads a key file (`Gcloud_auth.File`) and takes
  `~signer_of_pem`, so that `gcloud-services` does not depend on
  mirage-crypto. `iam_signer` needs the service account's email: user
  credentials have none to offer.
- Names: `check_bucket_name` and `check_object_name` follow Storage's
  documented rules as remembered (not fetched again); the misspellings of
  "google" are left to the server.

## Parity with Go's and Python's clients

From their reference pages, fetched 2026-12-03 (pkg.go.dev
`cloud.google.com/go/storage` v1.71.1; docs.cloud.google.com, Python
`google-cloud-storage` 3.12.0, `Blob` and `Bucket`):

- Covered: Go's `Writer` (`ChunkSize`, `ProgressFunc`, `SendCRC32C`, the
  embedded attributes), `NewRangeReader` with a non-negative offset,
  `Attrs`, `Update`, `Delete`, `Generation`, `If` (`Conditions`:
  `DoesNotExist` is `~if_generation_match:0L`), `CopierFrom` (the rewrite
  loop, `ProgressFunc`, `RewriteToken`, `DestinationKMSKeyName`),
  `ComposerFrom`, `Objects` (`Query`: prefix, delimiter, versions, offsets,
  trailing delimiter, glob), `UserProject`, bucket `Create`, `Attrs`,
  `Update`, `Delete`, `SignedURL` (method, expiry, headers, query, path /
  virtual-hosted / bucket-bound, a key or `SignBytes`). Python's
  `upload_from_*` (`checksum`, `crc32c_checksum_value`: here `~crc32c`),
  `download_as_bytes` (`start`, `end` inclusive), `rewrite` (Python leaves
  the loop to the caller), `compose`, `generate_signed_url`,
  `create_resumable_upload_session` (here with resumption from a
  description), `list_blobs`, `copy_blob`, `Bucket.delete(force=True)`
  (Python refuses beyond 256 objects; here no cap, one request per
  version).
- Missing (generated API, or not done): suffix ranges (Go's negative
  offset), `ReadCompressed` / `raw_download`, `Key` (CSEK), `Move` /
  `move_blob`, `rename_blob`, `Restore` and `SoftDeleted`, retention,
  ACLs and IAM, notifications, POST policies (Go's
  `GenerateSignedPostPolicyV4`), `NewMultiRangeDownloader`, appendable
  objects, parallel uploads, `ChunkRetryDeadline` /
  `ChunkTransferTimeout`, `include_folders_as_prefixes`, `soft_deleted`
  and `filter` in listings, Python's `open()` file objects and
  `response_disposition`/`response_type` in signed URLs (reachable
  through `~query`: `response-content-disposition`), MD5 sent with
  uploads.

## Live (2026-12-03)

Second round, after review: the same checks plus a first version
deleted by its generation, start/end offsets, reserved characters in
names, prefixes and a delimiter, versioning and soft delete updated, an
empty bucket deleted plainly, a session cancelled (status then 499):
all checks passed with the three runners, 0 buckets left; js again:
all passed. The first round's output (Eio):

`GCLOUD_CHECK_PROJECT=<test-project>
_build/default/checks/services/storage/live_{lwt,eio,async}.exe`: the three
outputs are identical but for the runner's name and the random bucket
suffix and generations. About 7 MiB stored per run (3 KiB objects, a
3 MiB object, its 3 MiB NEARLINE rewrite, a 768 KiB session object), all
deleted. Eio, bucket suffix and generations masked:

```
== eio, project <test-project>, bucket gcloud-ocaml-check-svc-st-eio-*
== buckets
  created (the name asked): US-EAST1 STANDARD, uniform true, versioning true, soft delete 0s, labels env=test,purpose=gcloud-ocaml-check
  soft delete off: ok
  get: ok
  exists, and not for another name: ok
  listed: ok
  labels after update: checked=yes,purpose=gcloud-ocaml-check, metageneration 2
  labels updated: ok
  update, stale metageneration: HTTP 412 (At least one of the pre-conditions you specified did not hold.): ok
== objects: put, stat, get
  dir/a.bin: 3072 bytes, application/x-check, crc32c fdEYTw==, md5 present, class STANDARD, meta 1, updated recent, metadata a=b,k=v
    POST /upload/storage/v1/b/gcloud-ocaml-check-svc-st-eio-XXXXXXXX/o
  size, crc32c: ok
  stat: ok
  get_string: ok
  get_string 1000-1999: ok
  runner stream: ok
  stat of a missing object: None: ok
  get_string of a missing object: None: ok
  exists of a missing object: false: ok
  objects.get in a missing bucket: HTTP 404 (The specified bucket does not exist.)
  objects.get of a missing object: HTTP 404 (No such object: gcloud-ocaml-check-svc-st-eio-XXXXXXXX/none)
  get_to in a missing bucket: None
== preconditions
  create only, the object exists: HTTP 412 (At least one of the pre-conditions you specified did not hold.): ok
  create only, absent: ok
  metageneration 7: HTTP 412 (At least one of the pre-conditions you specified did not hold.): ok
  read if generation + 1: HTTP 412 (At least one of the pre-conditions you specified did not hold.): ok
  delete if generation + 1: HTTP 412 (At least one of the pre-conditions you specified did not hold.): ok
  deleted with its generation: ok
== checksums
  a wrong crc32c given (one request): HTTP 400 (Provided CRC32C "uTja5A==" doesn't match calculated CRC32C "rPZE1w==".): ok
  nothing stored: ok
  a wrong crc32c given (session): HTTP 400 (Provided CRC32C "uTja5A==" doesn't match calculated CRC32C "rPZE1w==".): ok
  nothing stored: ok
== 3 MiB, streamed
  big.bin: 3158073 bytes, application/x-big, crc32c /XAaaQ==, md5 present, class STANDARD, meta 1, updated recent, metadata size=big
    5 requests: start, then chunks
  progress: 1048576 2097152 3145728 3158073
  size, crc32c: ok
  read whole: ok
  range 3000000-: ok
  runner stream: ok
== update
  dir/a.bin: 3072 bytes, text/plain, crc32c fdEYTw==, md5 present, class STANDARD, meta 2, updated recent, metadata k=v,n=1
  updated: ok
  update, stale metageneration: HTTP 412 (At least one of the pre-conditions you specified did not hold.): ok
== copy, rewrite, compose
  copy (metadata kept): ok
  rewrite: 1048576 of 3158073 bytes
  rewrite: 2097152 of 3158073 bytes
  rewrite: 3145728 of 3158073 bytes
  big-nearline.bin: 3158073 bytes, application/x-big, crc32c /XAaaQ==, md5 present, class NEARLINE, meta 1, updated recent, metadata size=big
  rewrite in 4 calls: ok
  class NEARLINE, crc32c: ok
  content type and metadata kept (sent from the source's): ok
  composed.txt: 13 bytes, text/plain, crc32c SSJLYg==, md5 none, class STANDARD, meta 1, updated recent
  component count: 3
  composed: ok
== listings
  delimiter /: big-nearline.bin#G big.bin#G composed.txt#G copy.bin#G dir/(prefix) p1#G p2#G p3#G
  pages of 2: 4 requests
  same entries by pages: ok
  prefix dir/, delimiter /: dir/a.bin#G dir/sub/(prefix) dir/x#G dir/y#G
  prefix dir/: ok
== versions
  version: 5 bytes, deleted true
  version: 6 bytes, deleted true
  two noncurrent versions, none live: ok
  read the first version: ok
== a resumable session, resumed by another client
  first client: Failure("the source broke (on purpose)")
  second client: the server has 262144 bytes
  session.bin: 786432 bytes, application/x-session, crc32c gQV9WA==, md5 present, class STANDARD, meta 1, updated recent
  resumed, size and crc32c: ok
  read back: ok
== cleanup
  bucket deleted with its contents (Buckets.delete ~contents:true)
  buckets named gcloud-ocaml-check-*: 0 live, 0 soft-deleted
== eio: all checks passed
```

(The request list of the rewrite, a copy then `GET` of the source then 4
`rewriteTo`, is cut here.) The first run, before the rewrite fix, showed
the metadata lost. Under node (`node
_build/default/checks/services/storage/js/storage_js.bc.js`, same
project): all checks passed, a 600 KiB stream in a 3-chunk session
through fetch, the session resumed by a second client, 0 buckets left;
`signing_js.bc.js test/services/storage/v4_signatures.json`: 28 vectors
ok, SHA-256 of a million `a` right.

## Signed URLs live (2026-12-04)

`checks/services/storage/signed_lwt.exe` writes the URLs to files, curl
uses them without credentials, on a bucket of the test project where the
signing account has `roles/storage.objectAdmin`. With a key file's signer
(key creation allowed for the time of the check) and with `iam_signer`
(`signBlob`, user credentials with Token Creator on the account): PUT
(`content-type` signed) 200, GET 200, the body equal; the same signature
for another object name 403 `SignatureDoesNotMatch`; with a key, the PUT
URL with another content type 403 `SignatureDoesNotMatch`, the URL
without its query 403. Bucket, key and account deleted afterwards.

## Not verified live

- Retries (503, rate limits): offline only. Session expiry: offline only
  (`Gcloud_media`'s tests).
- `match_glob`, `kms_key_name`, `user_project` against a requester-pays
  bucket (offline: `userProject` in the query), `soft_delete_retention`
  other than 0 (soft delete stays off in every check bucket), the default
  of `uniform_access` (always given).
- `default_project`: never used live (every call names the project, to
  stay in the one allowed). Since `generator-pass-2`: `Client.project`.
- Bucket deletion with soft-deleted objects (the check's bucket has soft
  delete off).
- After the interruption of 2026-12-02/03 (a usage limit), leftovers were
  listed with curl (`storage/v1/b?project=...&prefix=gcloud-ocaml-check-`,
  `softDeleted` false and true), an ADC token held in a shell variable,
  never printed: none.

## Vectors

`test/services/storage/v4_signatures.json` and
`test_service_account.not-a-test.json`: copied unchanged from
`github.com/googleapis/conformance-tests`, `storage/v1` (Apache-2.0;
last commits `905d67f`, 2024-03-05, and `f415fdc`, 2019-05-08). The key
file says: "This is a dummy service account JSON file that is inactive.
It's fine for it to be public." 28 of the 29 signing cases run:

- "Universe domain with virtual hosted style" is skipped: its canonical
  request signs `/test-bucket/test-object` while its URL is
  `https://test-bucket.storage.domain.com/test-object` (the virtual-hosted
  path); the plain "Virtual Hosted Style" case signs `/test-object`, as
  done here.
- The cases about a client's configuration (hostname, endpoint, emulator,
  their precedence, universe domain) are mapped to `~host`, `~scheme` and
  `~universe_domain` by the test, taking the winner as Go's precedence
  says: the precedence itself is not this library's to test.
- The 11 POST policy cases: out of scope (no POST policies here).

## Problems found

- Generated API, `api/storage/v1/schemas_objects.mli` (and
  `schemas_buckets.mli`): map members (`metadata`, `labels`) are
  `string String_map.t option`, and string members plain options, so a
  patch cannot say "remove" (`null`). Worked around here (the generated
  `patch` op with a `Jsont.json` body). Fixed (2026-12-03,
  `generator-pass-2.md`): `Gcloud_runtime.with_nulls`.
- Generated API, `api/iamcredentials/v1/schemas_projects_service_accounts.ml`:
  `signedBlob` is decoded with `lenient ""`, so a malformed or absent
  signature becomes `""` silently. Checked here (an empty signature
  fails). Fix: none needed in general (presence rules), but a generated
  doc line saying that `""` can mean "malformed" would help. Done
  (`generator-pass-2.md`): plain string members' docs say that absent or
  null reads as `""`; a malformed value fails decoding (not `""`).
- Runtime, `runtime/gcloud_runtime.mli` (`RUNNER.run`'s doc): `{!Error}`
  does not resolve once the signature is included elsewhere (odoc warning
  in the includer). Worked around by writing the signature out. Fix:
  `{!Gcloud_runtime.Error}` there.
- Runtime: nothing reached a runner's `sleep` and clock from outside it
  (Eio's are in the client's connection context): see below.
- Storage: rewrite request metadata replaces the source's (above); not a
  bug, but Discovery's description ("Optionally overrides metadata")
  suggests a merge.

## Runtime change

`eea388b`: `Gcloud_lwt.Runner`, `Gcloud_eio.Runner`,
`Gcloud_async.Runner : Gcloud_runtime.RUNNER` (run, sleep, the clock), the
module each runner already built for `Gcloud_runtime.Helpers`, now named
in the interface. Additive.

## Tests (`test/services/storage`, `dune test`)

- `test_storage_pure`: the vectors, names, URIs, error recognisers
  (SHA-256's own vectors are openapi-runtime's).
- `test_storage_{lwt,eio,async}`: `storage_scenarios.ml` against
  `Fake_gcs`, extended (`test/media/fake_gcs.ml`, `4f437d7`: buckets,
  object metadata routes, copy, rewrite by steps, compose, listings,
  versions, preconditions, a metadata `crc32c` checked, `signBlob`,
  `Api_fail`); `test/media`'s expected outputs are unchanged. The three
  outputs are identical (queries printed decoded: curl and cohttp-eio
  encode `/` and `:` differently).

## Limits and to do

As `doc/services/storage.md`, "Limits". Also: a listing stream is
single-consumer; a session's chunk is held in memory (`chunk_size`); the
"directory" merge assumes each page's items and prefixes are consecutive
in name order (they are: `maxResults` counts both).
