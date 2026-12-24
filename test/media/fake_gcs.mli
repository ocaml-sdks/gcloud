(** A local stand-in for Cloud Storage's media endpoints, in tests: simple,
    multipart and resumable uploads, and [alt=media] downloads with
    ranges, as observed live (dev/notes/media.md), with faults injected on
    request. Also, for the service layer (test/services/storage), the JSON
    API's buckets (insert, get, list, patch, delete), objects (get, patch,
    delete, copyTo, rewriteTo by steps, compose, list with prefixes,
    delimiters, offsets and versions, pages), preconditions on all of
    them, versioning, a [crc32c] in the metadata checked, and IAM
    Credentials' signBlob (the "signature" is the MD5 of the base64
    payload). One connection at a time, each closed after its response, on
    an ephemeral port of 127.0.0.1, in a thread of its own. *)

type t

val start : unit -> t
val stop : t -> unit

val base_url : t -> string
(** [http://127.0.0.1:PORT]. *)

(** Faults, each used by the first request it applies to. A download
    takes one of [Gzip_stored], [Gzip_as_stored], and one of the others
    ([Truncate] of a transcoded download is chunked, without its
    terminating chunk). *)
type fault =
  | Drop of int
      (** A chunk: keep its first [n] bytes, close without answering. *)
  | Fail of int  (** A chunk: answer this status, keep nothing. *)
  | Short of int  (** A chunk: keep its first [n] bytes, answer 308. *)
  | Lose_final
      (** The chunk completing an upload: complete it, close without
          answering. *)
  | Wrong_crc  (** A completed upload: answer a wrong [crc32c]. *)
  | Truncate of int  (** A download: send [n] bytes of the body, then close. *)
  | Truncate_and_replace of int
      (** As [Truncate], then the object gets new data and a new
          generation. *)
  | Corrupt  (** A download: flip the first byte served. *)
  | Gzip_stored
      (** A download: the object is served as Cloud Storage transcodes a
          gzip object: whole (ranges ignored), chunked, without
          Content-Length, with the hash of other bytes. *)
  | Gzip_as_stored of { good_hash : bool }
      (** A download: the object's data served as the bytes of a gzip
          object, as stored ([Content-Encoding: gzip], whole), with their
          hash, or another's. *)
  | Short_206 of int
      (** A ranged download: at most [n] bytes, the [Content-Range]
          saying so. *)
  | Api_fail of int
      (** A request of the JSON API (metadata, not media): answer this
          status, do nothing. *)

val inject : t -> fault -> unit

val faults : t -> fault list
(** Those not used yet. *)

val stall : t -> int option -> unit
(** [stall t (Some n)]: every download without a [Range] header (from the
    start) sends [n] bytes of the body, then nothing until the client
    drops the connection (the rest after 30 s, if it is still there).
    [None] (the default): no stall. *)

val honour_no_308 : t -> bool -> unit
(** Whether [X-GUploader-No-308: yes] turns 308s into 200 with
    [X-Http-Status-Code-Override: 308] (default [true]). *)

val expire : t -> int -> unit
(** Every open session answers this status (404, 410) from now on. *)

type request = {
  meth : string;
  target : string;
  headers : (string * string) list;  (** Names in lowercase. *)
  body : string;
}

val requests : t -> request list
(** Received since the last {!clear}, in order. *)

val dropped : t -> int
(** How many connections the client dropped while an answer was being
    sent, since the last {!clear}. *)

val clear : t -> unit

val put_object :
  t -> bucket:string -> name:string -> ?content_type:string -> string -> unit

val object_data : t -> bucket:string -> name:string -> string option

val object_count : t -> int
(** Live objects. *)

val noncurrent_count : t -> int
(** Noncurrent versions (in versioned buckets). *)

val bucket_count : t -> int
