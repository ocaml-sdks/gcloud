# Uploads and downloads

Media methods have a `_media` variant returning a `Gcloud_media.upload` or
`Gcloud_media.download`, which each runner's `Media` module runs
(`Gcloud_lwt.Media`, `Gcloud_eio.Media`, `Gcloud_async.Media`); the
protocols are written once (`Gcloud_media`). In the packaged APIs:
Storage `objects.insert` and `objects.get`, BigQuery `jobs.insert`; in
generated ones, any method Discovery gives media, the library then
needing `gcloud.media` (Drive's `files.create`, `get` and `export`, checked
live; Gmail's `users.messages.send`, against a fake; Cloud Run's
`sourceUploads.upload`, Artifact Registry's uploads and download, not
checked).
Each variant's documentation gives its protocols, media types and maximum
size. For Cloud Storage, the [storage layer](services/storage.md) does
the same with less code.

## Uploads

`Media.upload` chooses the protocol by size: one request (simple, or
multipart with metadata, the optional `body`) up to a threshold, a
resumable session in chunks beyond, or when the length is unknown. Data
is a string or a stream (`of_stream` with Lwt, `of_flow` with Eio, a pipe
with Async).

<!-- example: media.ml upload -->
```ocaml
let upload_file client ~bucket ~name ~path =
  let* ic = Lwt_io.open_file ~mode:Input path in
  let* length = Lwt_io.length ic in
  let stream =
    Lwt_stream.from (fun () ->
        let* s = Lwt_io.read ~count:65536 ic in
        Lwt.return (if s = "" then None else Some s))
  in
  let* (obj : Gcloud_storage_v1.Object.t) =
    Gcloud_lwt.Media.upload ~content_type:"application/octet-stream" client
      (Gcloud_storage_v1.Objects.insert_media ~bucket ~name ())
      (Gcloud_lwt.Media.of_stream ~length stream)
  in
  let* () = Lwt_io.close ic in
  Lwt.return obj.size
```

A resumable session recovers from failures from what the server has
committed, with the client's retry policy (whose `max_elapsed` bounds
the retries of each chunk, counted again once the server makes
progress), and can be resumed by another process from its URI
(`Gcloud_media.session_uri`, as secret as a token: it authorises the
upload by itself):

<!-- example: media.ml session -->
```ocaml
(* A resumable session, resumed by another process from its URI. *)
let start client ~bucket ~name ~length =
  let* session =
    Gcloud_lwt.Media.start ~length client
      (Gcloud_storage_v1.Objects.insert_media ~bucket ~name ())
  in
  Lwt.return (Gcloud_media.session_uri session)
(* as secret as a token *)

let finish client ~bucket ~name ~length ~uri data =
  let upload = Gcloud_storage_v1.Objects.insert_media ~bucket ~name () in
  let session = Gcloud_media.session_of_uri ~length upload uri in
  Gcloud_lwt.Media.resume client session (fun offset ->
      (* the bytes from [offset] on: what the server has not got *)
      let off = Int64.to_int offset in
      Lwt.return
        (Gcloud_lwt.Media.String
           (String.sub data off (String.length data - off))))
```

## Downloads

Downloads stream (an Lwt stream, an Eio flow, an Async pipe), take
ranges, and resume after a broken transfer from the next byte (on the same
generation for Storage), with the client's retry policy or `?retry`
(whose `max_elapsed` bounds the retries, counted again once bytes
arrive). The CRC32C is checked when the server reports one and the
whole object is read.

<!-- example: media.ml download -->
```ocaml
let download_file client ~bucket ~name ~path =
  let* (media : Gcloud_media.media), body =
    Gcloud_lwt.Media.download client
      (Gcloud_storage_v1.Objects.get_media ~bucket ~object_:name ())
  in
  Printf.printf "generation %s\n" (Option.value media.generation ~default:"?");
  Lwt_io.with_file ~mode:Output path (fun oc ->
      Lwt_stream.iter_s (Lwt_io.write oc) body)
```

<!-- example: media.ml range -->
```ocaml
let first_kib client ~bucket ~name =
  let* _, data =
    Gcloud_lwt.Media.download_string ~range:(0L, Some 1023L) client
      (Gcloud_storage_v1.Objects.get_media ~bucket ~object_:name ())
  in
  Lwt.return data
```

With Eio, from and to files:

<!-- example: media.ml eio -->
```ocaml
let copy client fs ~bucket ~name =
  Eio.Path.with_open_in
    Eio.Path.(fs / "big.bin")
    (fun src ->
      ignore
        (Gcloud_eio.Media.upload client
           (Gcloud_storage_v1.Objects.insert_media ~bucket ~name ())
           (Gcloud_eio.Media.of_flow src)));
  Eio.Path.with_open_out ~create:(`Or_truncate 0o644)
    Eio.Path.(fs / "copy.bin")
    (fun sink ->
      ignore
        (Gcloud_eio.Media.download_into client
           (Gcloud_storage_v1.Objects.get_media ~bucket ~object_:name ())
           sink))
```

## Details

- The CRC32C of uploaded data is sent with it where the API checks it
  (Storage: in a one-request upload's metadata, as `X-Goog-Hash` on a
  session's last chunk).
- An object stored gzip-compressed is served decompressed (the server
  ignores ranges then, and no CRC32C is checked).
- Downloads get the bytes as the server sent them, with every backend:
  httpc's (Eio's, and Lwt's and Async's by default) and libcurl's
  (`openapi-lwt-curl`, `openapi-async-curl`) ask for compressed
  responses only in `run` (so `fold_pages`, `all`, one-request uploads
  and a session's start too), whose JSON is decoded, not in downloads nor
  a session's chunks, so that a download's ranges and checksums are those of the
  bytes stored.
- Checked live on Cloud Storage: simple, multipart and
  resumable uploads (interrupted and resumed, unknown length), whole,
  ranged, interrupted and transcoded downloads, with Lwt and Eio, and a
  gzip object downloaded with `fetch` under node.
