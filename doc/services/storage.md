# Cloud Storage: `Gcloud_storage`

A small interface for the common Cloud Storage tasks, over the generated
API (`gcloud-api-storage.v1`) and the same clients:

| Library | Module | Streams |
|---|---|---|
| `gcloud-services.storage` | `Gcloud_storage`: types, names, errors, signed URLs, `Make` | pull functions (`'a stream = unit -> 'a option io`), writer callbacks |
| `gcloud-services-lwt.storage` | `Gcloud_storage_lwt` | `Lwt_stream` (listings, uploads, downloads) |
| `gcloud-services-eio.storage` | `Gcloud_storage_eio` | `Seq` (listings), flows (uploads, downloads), sinks |
| `gcloud-services-async.storage` | `Gcloud_storage_async` | pipes of results |

Each instance is `Gcloud_storage.Make` applied to the runner
(`Gcloud_lwt.Runner`, `Gcloud_lwt.Media`, and the credentials' project),
with that runner's streams added.

## What it offers

- **Buckets** (`Buckets`): `create` (location, storage class, uniform
  access, soft-delete retention, versioning, labels), `get` (`None` if
  absent), `exists`, `list` (a stream), `update` (labels set or removed,
  versioning, soft delete), `delete` (`~contents:true`: every object
  version first).
- **Objects** (`Objects`): `put` (a string, or a stream of known or
  unknown length: one request up to `resumable_threshold`, 8 MiB, a
  resumable session in chunks beyond, with `progress`), `put_string`;
  `get_string`, `get_to` (a writer), with `range` and `generation`;
  `stat` (`None` if absent), `exists`; `update` (metadata: `""` removes a
  member, `None` a custom key); `delete`; `copy` (one request); `rewrite`
  (the loop of `objects.rewrite` requests and their token, for large or
  cross-location or cross-class copies, with `progress` and resumable from
  a token); `compose` (up to 32 sources); `list` (prefix, delimiter:
  objects and `Prefix` "directories" in name order; versions; offsets;
  glob).
- **Preconditions** on every write and read: `if_generation_match`
  (`0L`: create only, if absent), `if_generation_not_match`,
  `if_metageneration_match`, `if_metageneration_not_match`; a failed one is
  `Gcloud_storage.is_precondition_failed`.
- **Checksums**: the CRC32C of uploaded data goes with it (in the
  metadata of a one-request upload, as `X-Goog-Hash` on a session's last
  chunk), the server refuses a mismatch (400, checked live), and the
  stored object's CRC32C is compared with the data's. Whole downloads are
  checked against `x-goog-hash`.
- **Resumable sessions** (`Uploads`): `start`, `to_string` (a description
  to keep: as secret as a credential), `of_string` (in another process),
  `status`, `send`, `resume`, `cancel`. Give `~crc32c` at `start` when
  the data may be sent by several processes: the server checks it.
- **Signed URLs (V4)**: `Gcloud_storage.Signed_url` builds the canonical
  request and the string to sign (no I/O; Google's conformance vectors
  pass); `signed_url` signs with a `signer`: `key_signer` (a
  service-account key file, with `Gcloud_auth_service_account.signer`) or
  `iam_signer` (IAM Credentials' `signBlob`, for credentials without a
  key: user, impersonated, metadata server; needs
  `iam.serviceAccounts.signBlob` on the account). `signBlob` is a secret
  operation: its bodies, the signature's, are in no log event.
- **Helpers**: `parse_uri "gs://b/o"`, `uri`, `check_bucket_name`,
  `check_object_name`, `public_url`, `encode_path`; `status`,
  `is_not_found`, `is_precondition_failed`, `is_conflict`;
  `?user_project` (requester pays) on every operation (the client's quota
  project goes as `x-goog-user-project` anyway).

Failures are `Gcloud_runtime.Error`, as with the generated API.

## Retries

As Google's client libraries do (`googleapis/conformance-tests`,
`storage/v1/retry_tests.json`): reads, `buckets.insert` and
`buckets.delete` are retried; `objects.insert` (one request), `copy`,
`rewrite`, `compose` only with `if_generation_match`; `objects.patch` and
`buckets.patch` only with `if_metageneration_match`; `objects.delete`
only with `generation` or `if_generation_match`. A resumable session's
chunks are always retried, from what the server has; a download broken
off resumes on the same generation. `signBlob` is retried. Rate limits
(429) are retried whatever the operation. A retried bucket creation can
answer 409 for its own earlier success, a retried deletion 404.

## Examples

Lwt (httpc, or a backend that the program links, e.g. `openapi-lwt-curl`; `openapi-lwt-js` under
js_of_ocaml):

<!-- example: storage.ml lwt -->
```ocaml
let ( let* ) = Lwt.bind

module St = Gcloud_storage_lwt

let main ~project ~bucket ~chunks =
  let* c = Gcloud_lwt.Client.default () in
  let* _ = St.Buckets.create ~project ~location:"US-EAST1" c bucket in
  let* _ =
    St.Objects.put_string ~content_type:"text/plain" ~if_generation_match:0L c
      ~bucket ~name:"notes/a.txt" "hello"
  in
  let* _ = St.Objects.put c ~bucket ~name:"big.bin" (St.of_stream chunks) in
  let* s = St.Objects.get_string c ~bucket ~name:"notes/a.txt" in
  let* entries =
    Lwt_stream.to_list
      (St.to_stream (St.Objects.list ~delimiter:"/" c ~bucket))
  in
  List.iter
    (function
      | Gcloud_storage.Object o -> print_endline o.name
      | Prefix p -> print_endline p)
    entries;
  let* () = St.Buckets.delete ~contents:true c bucket in
  Lwt.return s
```

Eio (direct style):

<!-- example: storage.ml eio -->
```ocaml
module St = Gcloud_storage_eio

let main env ~project ~bucket =
  Eio.Switch.run @@ fun sw ->
  let conn =
    Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
      ~clock:(Eio.Stdenv.clock env) ()
  in
  let c = Gcloud_eio.Client.default conn in
  ignore (St.Buckets.create ~project c bucket);
  Eio.Path.with_open_in
    Eio.Path.(Eio.Stdenv.fs env / "big.bin")
    (fun src ->
      ignore (St.Objects.put c ~bucket ~name:"big.bin" (St.of_flow src)));
  Eio.Path.with_open_out ~create:(`Or_truncate 0o644)
    Eio.Path.(Eio.Stdenv.fs env / "copy.bin")
    (fun sink -> ignore (St.get_into c ~bucket ~name:"big.bin" sink));
  St.to_seq (St.Objects.list ~prefix:"logs/" c ~bucket)
  |> Seq.iter (function
    | Gcloud_storage.Object o -> print_endline o.name
    | Prefix _ -> ());
  St.Buckets.delete ~contents:true c bucket
```

Async:

<!-- example: storage.ml async -->
```ocaml
open Async
module St = Gcloud_storage_async

let main ~project ~bucket =
  Gcloud_async.Client.default () >>= fun c ->
  St.Buckets.create ~project c bucket >>= fun _ ->
  St.Objects.put_string c ~bucket ~name:"a.txt" "hello" >>= fun _ ->
  St.get_pipe c ~bucket ~name:"a.txt" >>= fun body ->
  (match body with
    | Some (_, pipe) ->
        Pipe.iter_without_pushback pipe ~f:(function
          | Ok s -> print_string s
          | Error e -> raise e)
    | None -> return ())
  >>= fun () -> St.Buckets.delete ~contents:true c bucket
```

A resumable upload that survives the process:

<!-- example: storage.ml session -->
```ocaml
let* s =
  St.Uploads.start
    ~crc32c:(Gcloud_media.Crc32c.string data)
    c ~bucket ~name ()
in
let* () = save (St.Uploads.to_string s) (* as secret as a token *) in
(* ... later, maybe elsewhere ... *)
let* saved = load () in
let s = Result.get_ok (St.Uploads.of_string saved) in
St.Uploads.resume c s (fun offset ->
    let off = Int64.to_int offset in
    Lwt.return (St.String (String.sub data off (String.length data - off))))
```

A signed URL:

<!-- example: storage.ml signed -->
```ocaml
let signer =
  Result.get_ok
    (St.key_signer ~signer_of_pem:Gcloud_auth_service_account.signer
       key_json)
  (* or: St.iam_signer c ~email:"signer@project.iam.gserviceaccount.com" *)
in
St.signed_url ~expires:600 c signer ~bucket:"b" ~name:"a.txt" ()
```

## Dropping down to the generated API

The records keep the generated ones (`obj.raw : Gcloud_storage_v1.Object.t`,
`bucket.raw`), `Objects.download` gives the `Gcloud_media.download` that
`get_to` runs (for `Gcloud_lwt.Media.download` and the like), and anything
else is a generated operation run with the same client:

<!-- example: storage.ml generated -->
```ocaml
let* policy =
  Gcloud_lwt.run c (Gcloud_storage_v1.Buckets.get_iam_policy ~bucket ())
in
let* _ =
  Gcloud_lwt.run c
    (Gcloud_storage_v1.Objects.restore ~bucket ~object_:"a.txt" ~generation
       ())
in
```

## Limits

- Not covered here (use the generated API): ACLs and IAM, holds and
  retention, soft-deleted objects (listing, restore), `objects.move`,
  managed folders and hierarchical namespace folders, notifications, HMAC
  keys, lifecycle and the other bucket settings, customer-supplied
  encryption keys (headers), POST policies.
- Downloads: no suffix range (the last N bytes), no "served compressed"
  download of a gzip object (it is decompressed by the server, ranges
  ignored, as `Gcloud_media` says); no parallel (sliced) downloads nor
  parallel composite uploads.
- `get_string`, `get_to` and `stat` answer `None` for a missing object and
  also for a missing bucket (as Go's and Python's clients do; the server's
  messages differ, its reasons do not).
- A one-request upload of data whose CRC32C the server reports wrong
  fails, but the object is stored (as in `Gcloud_media`).
- `signed_url` signs for `storage.googleapis.com` (or `~host`); the
  universe domain is `Signed_url.prepare`'s.
- js_of_ocaml (`openapi-lwt-js`): the layer builds and a small scenario
  ran live under node (buckets, strings, a resumable stream, ranges, an
  update, a 412, compose, a listing, a resumed session), and the signing
  vectors' strings to sign. `key_signer` needs a PEM signer:
  `gcloud-auth-service-account` (mirage-crypto) was not built for js.
