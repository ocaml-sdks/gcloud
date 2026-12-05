(** Media upload and download (Google's [mediaUpload] and
    [supportsMediaDownload] methods).

    Generated code describes a media method as data, without I/O: an
    {!type-upload} or a {!type-download}, made from the method's metadata request
    (the same {!Gcloud_runtime.op} as the method without media) and its
    Discovery declarations. The protocols are written once here, over a
    runner ({!Make}); [Gcloud_lwt.Media], [Gcloud_eio.Media] and
    [Gcloud_async.Media] give them in each runner's idiom.

    Uploads ([dev/notes/media.md] has the sources):
    - {b simple} ([uploadType=media]): the bytes alone, metadata in the
      query only;
    - {b multipart} ([uploadType=multipart]): a [multipart/related] body,
      the metadata as JSON then the bytes;
    - {b resumable} ([uploadType=resumable]): a session started with the
      metadata, then the bytes in chunks (multiples of 256 KiB), resumed
      from what the server has committed after a failure.

    Downloads ([alt=media]) are streamed, ranged on request, and resumed
    after a failure in the middle of the body with a [Range] request (for
    Storage, pinned to the generation first served). Checksums (CRC32C)
    are verified when the server gives one for the whole data. *)

(** {1 CRC32C} *)

(** CRC-32C (Castagnoli), as Cloud Storage reports it (the [crc32c] of an
    object, [x-goog-hash: crc32c=...]). *)
module Crc32c : sig
  type t

  val empty : t
  (** The CRC of no data. *)

  val update : t -> string -> int -> int -> t
  (** [update c s off len]: the CRC of the data of [c] followed by [len]
      bytes of [s] from [off]. *)

  val string : string -> t
  val equal : t -> t -> bool

  val to_int32 : t -> int32
  (** The CRC (unsigned, in an [int32]). *)

  val to_base64 : t -> string
  (** Its 4 bytes (big-endian) in base64: Storage's form ([yZRlqg==]). *)

  val of_base64 : string -> t option
end

(** {1 Descriptions of media methods (for generated code)} *)

type 'a upload
(** A media upload method with its arguments, answering ['a]. *)

val upload :
  simple_path:string ->
  ?resumable_path:string ->
  ?accept:string list ->
  ?max_size:int64 ->
  ?crc32c_header:bool ->
  'a Gcloud_runtime.op ->
  'a upload
(** [upload ~simple_path ?resumable_path op]: the media variant of the
    method whose metadata request is [op] (generated as for the method
    without media; its body, if any, is the metadata, and may be absent).
    [op]'s root URL, method, query, headers and response are kept; its
    path is replaced by [simple_path] (simple and multipart uploads) or
    [resumable_path] (resumable uploads), Discovery's
    [mediaUpload.protocols.simple.path] and [protocols.resumable.path],
    expanded and percent-encoded as method paths are. [accept] (media
    types, with wildcards) and [max_size] (bytes) are
    [mediaUpload.accept] and [maxSize]: data longer than [max_size] is
    refused before anything is sent; [accept] is documentation only.
    With [crc32c_header] (Storage), the last chunk of a resumable upload
    carries [X-Goog-Hash: crc32c=...] when the CRC of the whole data is
    known, so that the server refuses corrupted data. *)

val upload_op : 'a upload -> 'a Gcloud_runtime.op
(** The metadata request given to {!val-upload}. *)

val resumable : _ upload -> bool
(** Whether the method accepts resumable uploads. *)

val accept : _ upload -> string list
(** The media types the method accepts ([mediaUpload.accept]). *)

val max_size : _ upload -> int64 option
(** The largest upload the method accepts, in bytes. *)

type pin
(** How a resumed download stays on the version of the data it started
    with: query parameters set from the first response's headers. *)

val pin : header:string -> param:string -> pin
(** [pin ~header ~param]: [param] set to the value of [header] in the first
    response, unless the request already sets [param]. *)

val storage_generation : pin
(** Storage: [generation] set to [x-goog-generation], so that a resumed
    download reads the same generation of the object (or fails with 404
    if it is gone), never a mix of two. *)

type download
(** A media download method with its arguments. *)

val download : ?pin:pin -> 'a Gcloud_runtime.op -> download
(** [download op]: the media variant of the method whose metadata request
    is [op] (a [supportsMediaDownload] method): the same request with
    [alt=media]. *)

val download_op : download -> Gcloud_runtime.raw Gcloud_runtime.op
(** The request of the first attempt (with [alt=media]). *)

(** {1 Requests and responses} *)

type protocol = [ `Simple | `Multipart | `Resumable ]

val multipart_body :
  boundary:string -> metadata:string -> content_type:string -> string -> string
(** [multipart_body ~boundary ~metadata ~content_type data]: the
    [multipart/related] body of a multipart upload: the metadata part
    (JSON, [application/json; charset=UTF-8]), then the media part, lines
    ending with CRLF. The request's [Content-Type] is
    [multipart/related; boundary=BOUNDARY]. Raises [Invalid_argument] if
    [content_type] has CR, LF or NUL. *)

type media = {
  status : int;  (** Of the first response: 200, or 206 for a range. *)
  headers : (string * string) list;
      (** Of the first response (names in lowercase). *)
  content_type : string option;
  content_encoding : string option;
      (** Of the response ([gzip] when asked for with [Accept-Encoding]). *)
  size : int64 option;
      (** The size of the whole data, if the response says
          ([Content-Range] total, or [Content-Length] of a whole response
          neither transcoded nor encoded: the [Content-Length] of a
          [gzip] response is the stored size, and a backend may decode
          the body, as fetch does). *)
  crc32c : Crc32c.t option;  (** [x-goog-hash: crc32c=...]. *)
  md5 : string option;  (** [x-goog-hash: md5=...] (base64). *)
  generation : string option;  (** [x-goog-generation] (Storage). *)
  transcoded : bool;
      (** The server decompresses the data it serves ([gzip] stored,
          [x-goog-stored-content-encoding], served without
          [Content-Encoding]): ranges are ignored and hashes are those of
          the stored, compressed bytes, so they are not checked. *)
}
(** What the response of a download says about the data. *)

val media_of_response : status:int -> (string * string) list -> media
(** From a response's status and headers. *)

val checksum_mismatch : Gcloud_runtime.error -> bool
(** Whether an error is a CRC32C mismatch detected by this module
    ([Other (Unexpected _)], reason starting with ["crc32c mismatch"]). *)

(** {1 Resumable sessions} *)

type 'a session
(** A resumable upload session: its URI, which is all that is needed to
    resume it (for a week, Storage says), from another process too. The
    URI authorises the upload by itself: keep it as secret as a token. *)

val session_uri : _ session -> string

val session_of_uri :
  ?content_type:string -> ?length:int64 -> 'a upload -> string -> 'a session
(** A session started earlier (e.g. by another process), from its URI and
    the method it uploads to. *)

type 'a progress =
  | Committed of int64  (** The bytes the server has, from the start. *)
  | Done of 'a  (** The upload is complete: the method's response. *)

(** {1 Runners} *)

(** What the protocols need from a runner. *)
module type RUNNER = sig
  type 'a io
  type client

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  val run :
    ?timeout:float ->
    ?idempotent:bool ->
    client ->
    'a Gcloud_runtime.op ->
    'a io
  (** The runner's [run]: fails with {!Gcloud_runtime.Error}. *)

  val sleep : client -> float -> unit io
  val now : client -> float

  val retry_policy : client -> Openapi_runner.Retry.t
  (** The client's retry policy (backoff, attempts); which statuses are
      retried is {!Gcloud_runtime.classify}'s. *)

  val exchange :
    ?timeout:float ->
    credentials:bool ->
    client ->
    'a Gcloud_runtime.op ->
    Gcloud_runtime.raw io
  (** One attempt, its response whatever its status, sent to the
      operation's own base URL (a session URI: no base URL override). With
      [credentials], the client's [Authorization] and quota project (not an
      API key), and a 401 renews the token once (the runner's client:
      its credentials provider); without, neither. The client's headers
      ([Client.make ~headers]) in any case. Fails with
      {!Gcloud_runtime.Error} without a response. *)

  val with_body :
    ?timeout:float ->
    client ->
    'a Gcloud_runtime.op ->
    (int -> (string * string) list -> (unit -> string option io) -> 'b io) ->
    'b io
  (** [with_body client op f]: one attempt (no retry), authorised as
      [run]; [f status headers read] with a 2xx response (header names in
      lowercase), [read ()] giving the body's next bytes ([None] at its
      end, failing with {!Gcloud_runtime.Error} if the transfer breaks
      off). The transfer is released when [f]'s result is determined.
      Other statuses fail with {!Gcloud_runtime.Error}. *)
end

(** The protocols over a runner. *)
module type S = sig
  type 'a io
  type client

  type data =
    | String of string
    | Stream of { read : unit -> string option io; length : int64 option }
        (** Bytes as they come ([None] at the end), and how many there will
            be if known. *)

  val upload :
    ?protocol:protocol ->
    ?content_type:string ->
    ?chunk_size:int ->
    ?idempotent:bool ->
    ?progress:(int64 -> unit) ->
    client ->
    'a upload ->
    data ->
    'a io
  (** Upload [data] (of type [content_type], default
      [application/octet-stream]) and return the method's response. The
      protocol is, unless given: resumable if the method has it and the
      data is larger than [chunk_size] or of unknown length; else
      multipart if there is metadata, simple otherwise. Simple and
      multipart uploads hold the data in memory, and are retried only if
      [idempotent] (default [false]; e.g. Storage with
      [ifGenerationMatch]). Resumable uploads: see {!start} and {!send}.
      Raises [Invalid_argument] for data longer than the method's
      [max_size], metadata with [`Simple], or [`Resumable] where the
      method has no resumable protocol. *)

  val start :
    ?content_type:string ->
    ?length:int64 ->
    client ->
    'a upload ->
    'a session io
  (** Start a resumable upload session, sending the metadata. [length]:
      the total size, if known ([X-Upload-Content-Length]). *)

  val send :
    ?chunk_size:int ->
    ?offset:int64 ->
    ?progress:(int64 -> unit) ->
    client ->
    'a session ->
    data ->
    'a io
  (** [send client session data]: upload [data], the bytes from [offset]
      (default 0) to the end, in chunks of [chunk_size] bytes (default
      8 MiB; a positive multiple of 256 KiB, else [Invalid_argument]),
      and return the method's response. The chunk being sent is held in
      memory: when the server commits less than was sent, the rest is sent
      again. On a transport error, a timeout or a retryable status (408,
      429, 5xx: {!Gcloud_runtime.classify}), it waits (backoff, or the
      server's delay: [Retry-After], [RetryInfo]; with the client's retry
      policy), asks the server what it has, and goes on from there;
      the count of attempts restarts when the server makes progress. A
      final response lost on the way is found by that query. [progress]
      is called with the committed offset after each chunk. With
      [offset = 0], the CRC32C of the data is checked against the [crc32c]
      member of the response, if it has one. An expired or unknown session
      fails with 404 or 410 (start another), a cancelled one with 499. *)

  val status : client -> 'a session -> 'a progress io
  (** What the server has of the upload. *)

  val resume :
    ?chunk_size:int ->
    ?progress:(int64 -> unit) ->
    client ->
    'a session ->
    (int64 -> data io) ->
    'a io
  (** [resume client session from]: {!val-status}, then, unless done,
      {!send} of [from offset], the data from the offset the server has. *)

  val cancel : client -> _ session -> unit io
  (** End the session; the data sent is dropped. (Storage answers 499,
      which is success here.) *)

  val download_to :
    ?range:int64 * int64 option ->
    ?retry:Openapi_runner.Retry.t ->
    ?timeout:float ->
    ?on_head:(media -> unit io) ->
    client ->
    download ->
    (string -> unit io) ->
    media io
  (** [download_to client d write]: [on_head] with the first
      response's {!Gcloud_media.media}, then [write] with the bytes, in order, then the
      {!Gcloud_media.media}. [range]: [(first, last)] (inclusive), [last] defaulting to
      the end. A transfer that breaks off (or a retryable status) is
      resumed from the next byte with a [Range] request, pinned as the
      download says (Storage: the generation), after [retry]'s delays
      (default: the client's policy; attempts restart with progress); a
      body shorter than its announced length counts as broken off, and a
      response ending before the end asked for or announced (a 206
      shorter than the range) is followed by a request for the rest. Fails
      on a CRC32C mismatch ({!Gcloud_media.checksum_mismatch}) at the end, when the
      response announced a CRC for the whole data and the whole data was
      asked for (not transcoded; served [gzip] as stored, only when the
      bytes received are as many as [x-goog-stored-content-length], i.e.
      the backend did not decode them). *)
end

module Make (R : RUNNER) :
  S with type 'a io = 'a R.io and type client = R.client
