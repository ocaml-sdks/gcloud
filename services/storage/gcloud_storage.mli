(** Cloud Storage: buckets, objects, resumable uploads and V4 signed URLs,
    for the common tasks, over the generated API ([Gcloud_storage_v1], with
    the same client).

    The operations are in {!module-type-S}, written once over a runner
    ({!Make}); [Gcloud_storage_lwt], [Gcloud_storage_eio] and
    [Gcloud_storage_async] are its instances, with each runner's own
    streams. This module also has what needs no I/O: names and URIs, error
    recognisers, the resource types, and the construction of signed URLs.

    Failures are {!Gcloud_runtime.Error}, as with the generated API. An
    absent object or bucket is [None] where reading it is the point
    ([stat], [get_string], {!S.Buckets.get}), an error elsewhere
    ({!is_not_found}).

    {b Retries} follow Google's rules for Storage (its client libraries'
    conformance tests, [googleapis/conformance-tests],
    [storage/v1/retry_tests.json]): reads, bucket creation and deletion are
    always retried; a write that could apply twice (an object written,
    copied, composed, rewritten, updated or deleted; a bucket updated) only
    when a precondition makes the second attempt harmless
    ([if_generation_match], [if_metageneration_match], or a [generation]
    for a delete). Uploads in chunks and downloads resume from where they
    broke off ({!Gcloud_media}). What is retried and how often is the
    client's policy ({!Gcloud_runtime.retry_rules}).

    {b Dropping down.} Anything else is in [Gcloud_storage_v1], run with the
    same client ([Gcloud_lwt.run client (Gcloud_storage_v1.Objects.get_iam_policy
    ~bucket ~object_ ())]); the records here keep the generated ones
    ([raw]). *)

(** {1 Names and URIs} *)

val parse_uri : string -> (string * string, string) result
(** [parse_uri "gs://bucket/a/b.txt"] is [Ok ("bucket", "a/b.txt")];
    ["gs://bucket"] and ["gs://bucket/"] give an empty object name. The
    bucket name is checked ({!check_bucket_name}), the object name is
    taken as it is (not percent-decoded). *)

val uri : bucket:string -> string -> string
(** [uri ~bucket name]: ["gs://bucket/name"]. *)

val check_bucket_name : string -> (unit, string) result
(** Storage's rules for bucket names: 3 to 63 characters (222 with dots,
    63 between dots), lowercase letters, digits, [-], [_] and [.], starting
    and ending with a letter or a digit, not an IPv4 address, not starting
    with [goog] nor containing [google] (or a close misspelling, which only
    the server knows). [Error] says why. *)

val check_object_name : string -> (unit, string) result
(** Storage's rules for object names: 1 to 1024 bytes of valid UTF-8,
    without CR or LF, not [.] nor [..], not starting with
    [.well-known/acme-challenge/]. (Storage also advises against control
    characters and [#], [\[], [\]], [*], [?]: accepted here.) The
    operations on objects ({!S.Objects}, resumable uploads), {!public_url}
    and signed URLs check names with it and fail with [Invalid_argument]
    before any request: an object named [.] or [..] (invalid for Storage)
    would otherwise be sent as a dot segment, which curl and fetch resolve,
    [%2E%2E] too, against the bucket's path ([DELETE /storage/v1/b/B/]). *)

val public_url : ?host:string -> bucket:string -> string -> string
(** Raises [Invalid_argument] if [bucket] fails {!check_bucket_name} or
    [name] {!check_object_name}. [public_url ~bucket name]: [https://storage.googleapis.com/bucket/name]
    (or on [host]), the name percent-encoded, [/] kept. It serves the object
    only if it is readable by [allUsers]; otherwise use {!S.signed_url}. *)

val encode_path : string -> string
(** An object name in a URL path: percent-encoded but for letters, digits,
    [-._~] and [/] (as signed URLs require). *)

(** {1 Errors} *)

val status : exn -> int option
(** The HTTP status of a {!Gcloud_runtime.Error} that has one: an answer of
    the API (in its JSON form or not, as on media paths and session URIs). *)

val is_not_found : exn -> bool
(** 404: no such bucket or object (or generation), or an upload session
    unknown or expired. *)

val is_precondition_failed : exn -> bool
(** 412: an [if_generation_match], [if_metageneration_match] (or their
    [_not_] forms) did not hold; e.g. an object written with
    [~if_generation_match:0L] (create only if absent) that exists. *)

val is_conflict : exn -> bool
(** 409: a bucket name already taken (by anyone), or a concurrent change. *)

(** {1 Resources} *)

type bucket = {
  name : string;
  location : string;  (** [US], [EUROPE-WEST1], ... (upper case). *)
  location_type : string option;
      (** [multi-region], [region], [dual-region]. *)
  storage_class : string;  (** The default for new objects: [STANDARD], ... *)
  created : Ptime.t;
  updated : Ptime.t;
  metageneration : int64;
  labels : (string * string) list;  (** Sorted by key. *)
  versioning : bool;
  uniform_access : bool;
      (** Uniform bucket-level access (IAM only, no ACLs). *)
  soft_delete_retention : Ptime.Span.t option;
      (** How long deleted objects are kept, restorable; [None] or zero:
          not kept. *)
  requester_pays : bool;
  raw : Gcloud_storage_v1.Bucket.t;  (** Everything the response has. *)
}
(** A bucket, as the API describes it. Members the API always sends are
    plain values ([""], [0], [Ptime.epoch] if a response lacked them). *)

val bucket_of_raw : Gcloud_storage_v1.Bucket.t -> bucket

type obj = {
  bucket : string;
  name : string;
  generation : int64;  (** The version of the data. *)
  metageneration : int64;  (** The version of the metadata of [generation]. *)
  size : int64;
  content_type : string option;
  content_encoding : string option;
  content_disposition : string option;
  content_language : string option;
  cache_control : string option;
  crc32c : Gcloud_media.Crc32c.t option;
  md5 : string option;
      (** Base64 of the MD5 of the data; absent for composite objects. *)
  etag : string option;
  storage_class : string option;
  created : Ptime.t;
  updated : Ptime.t;  (** Last change of the data or the metadata. *)
  deleted : Ptime.t option;
      (** When this version stopped being the live one (listings with
          versions). *)
  metadata : (string * string) list;  (** Custom metadata, sorted by key. *)
  raw : Gcloud_storage_v1.Object.t;  (** Everything the response has. *)
}
(** An object (one generation of it), as the API describes it. *)

val obj_of_raw : Gcloud_storage_v1.Object.t -> obj

(** An item of an object listing. *)
type entry =
  | Object of obj
  | Prefix of string
      (** With a delimiter: a "directory", the common prefix of the names
          below it, delimiter included ([photos/2024/]). *)

(** {1 V4 signed URLs}

    The construction ([https://cloud.google.com/storage/docs/access-control/signing-urls-manually]),
    without I/O: the URL and the string to sign, which a signer turns into
    the signature ({!S.signed_url} does both). Checked against Google's
    conformance vectors ([storage/v1/v4_signatures.json]). *)
module Signed_url : sig
  type style =
    | Path  (** [https://storage.googleapis.com/BUCKET/NAME]. *)
    | Virtual_hosted  (** [https://BUCKET.storage.googleapis.com/NAME]. *)
    | Bucket_bound of string
        (** [https://HOST/NAME]: a domain (a CNAME, a load balancer) bound to
            the bucket. *)

  type prepared = {
    url : string;  (** Without [X-Goog-Signature]. *)
    canonical_request : string;
    string_to_sign : string;
  }

  val max_expires : int
  (** 604800 (seven days), the longest validity Storage accepts. *)

  val prepare :
    ?meth:[ `GET | `HEAD | `PUT | `POST | `DELETE ] ->
    ?scheme:string ->
    ?host:string ->
    ?universe_domain:string ->
    ?style:style ->
    ?headers:(string * string) list ->
    ?query:(string * string) list ->
    email:string ->
    now:Ptime.t ->
    expires:int ->
    bucket:string ->
    ?name:string ->
    unit ->
    prepared
  (** [prepare ~email ~now ~expires ~bucket ~name ()]: a URL valid
      [expires] seconds from [now] (1 to {!max_expires}, else
      [Invalid_argument]) for the request [meth] (default [GET]) on the
      object [name], or on the bucket if [name] is absent (a listing).
      [email] is the signing service account's. The request will have to
      carry [headers] (they are signed: e.g. [Content-Type] for a [PUT],
      [X-Goog-Resumable: start] for a [POST] starting a resumable upload);
      [query] adds parameters to the URL (signed). The host is [host] if
      given (a port in it is not signed, as Google's libraries do), else
      [storage.UNIVERSE_DOMAIN] ([universe_domain] defaults to
      [googleapis.com]), prefixed by the bucket for [Virtual_hosted];
      [scheme] defaults to [https]. The payload is not signed
      ([UNSIGNED-PAYLOAD]) unless [headers] has [X-Goog-Content-SHA256]. *)

  val finish : prepared -> signature:string -> string
  (** The signed URL: [url] and [X-Goog-Signature], the signature (its raw
      bytes, RSA with SHA-256 of [string_to_sign]) in hexadecimal. *)

  val sha256 : string -> string
  (** SHA-256 (FIPS 180-4) of a string: 32 raw bytes. *)

  val hex : string -> string
  (** Lowercase hexadecimal. *)
end

(** {1 The operations} *)

(** What the operations need from a runner: {!Gcloud_runtime.RUNNER} (the
    runners' [Runner]: [Gcloud_lwt.Runner], ...), its media protocols
    (their [Media]), and the project to create buckets in by default. *)
module type RUNNER = sig
  type 'a io
  type client

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  val run :
    ?timeout:float ->
    ?retry:Openapi_runner.Retry.t ->
    ?idempotent:bool ->
    client ->
    'a Gcloud_runtime.op ->
    'a io
  (** Fails with {!Gcloud_runtime.Error}. *)

  val sleep : client -> float -> unit io
  val now : client -> float

  module Media : Gcloud_media.S with type 'a io = 'a io and type client = client

  val default_project : client -> string option io
  (** The client's project: the instances give
      [Gcloud_lwt.Client.project] and the like (its [~project], else the
      credentials', else their quota project). *)
end

module type S = sig
  type 'a io
  type client

  (** {1 Streams}

      Listings are pulled, one item at a time, in the runner's I/O; the
      instances give them as their own streams ([Lwt_stream], [Seq],
      [Pipe]). *)

  type 'a stream = unit -> 'a option io
  (** The next item, [None] at the end. A page is fetched when the
      previous one is used up; failing to fetch it fails the call (with
      {!Gcloud_runtime.Error}). Pull from one fiber at a time. *)

  val fold : ('acc -> 'a -> 'acc io) -> 'acc -> 'a stream -> 'acc io
  val iter : ('a -> unit io) -> 'a stream -> unit io

  val to_list : 'a stream -> 'a list io
  (** Every item, in memory. *)

  (** {1 Data to upload} *)

  (** As {!Gcloud_media.S.data} (the same type in the instances). *)
  type data =
    | String of string
    | Stream of { read : unit -> string option io; length : int64 option }
        (** Bytes as they come ([None] at the end), and how many there will
            be, if known. *)

  (** {1 Buckets} *)

  module Buckets : sig
    val create :
      ?project:string ->
      ?location:string ->
      ?storage_class:string ->
      ?uniform_access:bool ->
      ?soft_delete_retention:Ptime.Span.t ->
      ?versioning:bool ->
      ?labels:(string * string) list ->
      ?user_project:string ->
      client ->
      string ->
      bucket io
    (** [create client name]: a new bucket in [project] (default: the
        client's, {!Gcloud_storage.RUNNER.default_project}; [Invalid_argument] if there is
        none), in [location] (default [US]), with the default
        [storage_class] (default [STANDARD]) of its objects.
        [uniform_access]: IAM only, no ACLs (default: Storage's, which an
        organisation policy may impose). [soft_delete_retention]: how
        long deleted objects are kept, restorable (zero: not kept;
        default: Storage's, 7 days). Fails with 409 ({!Gcloud_storage.is_conflict}) if the
        name is taken, by anyone. Retried (Google's rules count it
        idempotent): a 409 after a retry can be this call's own success. *)

    val get : ?user_project:string -> client -> string -> bucket option io
    (** The bucket's metadata; [None] if it does not exist. Retried. *)

    val exists : ?user_project:string -> client -> string -> bool io
    (** Whether the bucket exists. A bucket that exists but which the
        caller cannot read fails with 403. *)

    val list :
      ?project:string ->
      ?prefix:string ->
      ?page_size:int ->
      ?user_project:string ->
      client ->
      bucket stream
    (** The buckets of [project] (default: the client's), whose name
        starts with [prefix], in name order. [page_size]: buckets per
        request (default: Storage's, 1000). Retried. *)

    val update :
      ?labels:(string * string option) list ->
      ?versioning:bool ->
      ?soft_delete_retention:Ptime.Span.t ->
      ?if_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      string ->
      bucket io
    (** Change some of a bucket's settings, leaving the others: labels set
        ([Some v]) or removed ([None]), versioning, soft-delete retention.
        Retried only with [if_metageneration_match]. *)

    val delete :
      ?contents:bool ->
      ?if_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      string ->
      unit io
    (** Delete an empty bucket; fails with 409 if it has objects, unless
        [contents] (default [false]): then every object version is deleted
        first (each by its generation), one request each. Retried: a 404
        after a retry can be this call's own success. *)
  end

  (** {1 Objects} *)

  module Objects : sig
    val put :
      ?content_type:string ->
      ?content_encoding:string ->
      ?content_disposition:string ->
      ?content_language:string ->
      ?cache_control:string ->
      ?metadata:(string * string) list ->
      ?storage_class:string ->
      ?kms_key_name:string ->
      ?crc32c:Gcloud_media.Crc32c.t ->
      ?if_generation_match:int64 ->
      ?if_generation_not_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_metageneration_not_match:int64 ->
      ?resumable_threshold:int ->
      ?chunk_size:int ->
      ?progress:(int64 -> unit) ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      data ->
      obj io
    (** Store [data] as object [name] of [bucket], replacing any live
        version, and return its metadata.
        - [content_type] defaults to [application/octet-stream];
          [metadata] is custom metadata; [kms_key_name] a Cloud KMS key to
          encrypt the data with (default: the bucket's).
        - Preconditions: the write happens only if the live version's
          generation is [if_generation_match] ([0L]: only if there is no
          live version, i.e. create only), and so on; else 412
          ({!Gcloud_storage.is_precondition_failed}).
        - Data of known length up to [resumable_threshold] bytes (default
          8 MiB) is sent in one request, held in memory (a stream is read
          first); longer data or a
          stream of unknown length is sent in a resumable session, in
          chunks of [chunk_size] bytes (default 8 MiB, a multiple of
          256 KiB), each held in memory until the server has it; after a
          failure the session goes on from what the server has.
          [progress] is called with the bytes the server has.
        - Checksums: the CRC32C of the data is sent with it, the server
          refuses data that does not match (400), and the CRC32C of the
          object stored is compared with the data's (a mismatch fails, see
          {!Gcloud_media.checksum_mismatch}; the object is then stored,
          wrong). [crc32c]: the expected CRC32C of the whole data, if known
          in advance (sent at the start, checked by the server at the
          end).
        - Retries: a session's chunks always; a request with all the data
          only with [if_generation_match]. *)

    val put_string :
      ?content_type:string ->
      ?content_encoding:string ->
      ?content_disposition:string ->
      ?content_language:string ->
      ?cache_control:string ->
      ?metadata:(string * string) list ->
      ?storage_class:string ->
      ?kms_key_name:string ->
      ?if_generation_match:int64 ->
      ?if_generation_not_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_metageneration_not_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      string ->
      obj io
    (** {!put} of a string. *)

    val get_string :
      ?range:int64 * int64 option ->
      ?generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_generation_not_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_metageneration_not_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      string option io
    (** The object's data (of its live version, or of [generation]), in
        memory; [None] if there is no such object (or the bucket does not
        exist). [range]: [(first, last)] bytes, inclusive, [last]
        defaulting to the end. A transfer broken off is resumed from the
        next byte, on the same generation; the CRC32C is checked when the
        whole object is read (not for a range, nor for an object stored
        gzip-compressed and served decompressed). *)

    val get_to :
      ?range:int64 * int64 option ->
      ?generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_generation_not_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_metageneration_not_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      (string -> unit io) ->
      Gcloud_media.media option io
    (** [get_to client ~bucket ~name write]: as {!get_string}, the data
        given to [write] piece by piece as it arrives (nothing held), then
        what the response said about it (generation, size, type, CRC32C).
        A failure after the first bytes (checksum mismatch included) fails
        the call after some of the data was written. *)

    val download :
      ?generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_generation_not_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_metageneration_not_match:int64 ->
      ?user_project:string ->
      bucket:string ->
      name:string ->
      unit ->
      Gcloud_media.download
    (** The download {!get_to} runs, for the runners' own [Media.download]
        (a 404 there is an error). *)

    val stat :
      ?generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      obj option io
    (** The object's metadata; [None] if there is no such object. *)

    val exists :
      ?generation:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      bool io

    val update :
      ?content_type:string ->
      ?content_encoding:string ->
      ?content_disposition:string ->
      ?content_language:string ->
      ?cache_control:string ->
      ?metadata:(string * string option) list ->
      ?generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      unit ->
      obj io
    (** Change some of the object's metadata, leaving the rest: a member
        given as [""] is removed, a custom metadata key set ([Some v]) or
        removed ([None]). The data and generation stay; the metageneration
        grows. Retried only with [if_metageneration_match]. *)

    val delete :
      ?generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      unit io
    (** Delete the live version (with versioning, it becomes noncurrent),
        or version [generation] for good. Fails with 404 if there is none.
        Retried only with [generation] or [if_generation_match]. *)

    val copy :
      ?src_generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_source_generation_match:int64 ->
      ?if_source_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      src_bucket:string ->
      src_name:string ->
      bucket:string ->
      name:string ->
      unit ->
      obj io
    (** Copy an object (its data and metadata) in one request
        ([objects.copy]). Storage may refuse a large copy across locations
        or storage classes; {!rewrite} always works. Preconditions apply to
        the destination, [if_source_] ones to the source. Retried only with
        [if_generation_match]. *)

    type rewrite_progress = {
      bytes_rewritten : int64;
      object_size : int64;
      token : string;
          (** Continues the rewrite ([~token]), from another process too. *)
    }

    val rewrite :
      ?storage_class:string ->
      ?kms_key_name:string ->
      ?content_type:string ->
      ?metadata:(string * string) list ->
      ?src_generation:int64 ->
      ?if_generation_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_source_generation_match:int64 ->
      ?if_source_metageneration_match:int64 ->
      ?max_bytes_per_call:int64 ->
      ?token:string ->
      ?progress:(rewrite_progress -> unit) ->
      ?user_project:string ->
      client ->
      src_bucket:string ->
      src_name:string ->
      bucket:string ->
      name:string ->
      unit ->
      obj io
    (** Copy an object server-side with [objects.rewrite], in as many
        requests as Storage needs (across locations or storage classes,
        large objects): each answers the bytes done so far and a token for
        the next, until done. [storage_class], [kms_key_name],
        [content_type] and [metadata] (all of it) set the destination's
        (default: the source's; the storage class otherwise is the
        bucket's default). With [storage_class], [content_type] or
        [metadata], the source's metadata is read first (one more request)
        and sent with the changes, since metadata in a rewrite request
        replaces all of the source's (checked live), and the generation
        read is the one rewritten. [max_bytes_per_call] (a multiple of
        1 MiB) bounds each request. [progress] after each request that is
        not the last. [token] continues an interrupted rewrite, with the
        same arguments. Each request is retried only with
        [if_generation_match]. *)

    val compose :
      ?content_type:string ->
      ?metadata:(string * string) list ->
      ?if_generation_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      (string * int64 option) list ->
      obj io
    (** [compose client ~bucket ~name sources]: object [name] made of the
        data of [sources] (names in [bucket], each with the generation to
        use, if not the live one), in order: 1 to 32 of them, else
        [Invalid_argument]. A composite object has a CRC32C but no MD5.
        Retried only with [if_generation_match]. *)

    val list :
      ?prefix:string ->
      ?delimiter:string ->
      ?versions:bool ->
      ?start_offset:string ->
      ?end_offset:string ->
      ?match_glob:string ->
      ?include_trailing_delimiter:bool ->
      ?page_size:int ->
      ?user_project:string ->
      client ->
      bucket:string ->
      entry stream
    (** The objects of [bucket] whose name starts with [prefix], in name
        order. With [delimiter] (usually ["/"]), the names with it after
        [prefix] are grouped as {!Gcloud_storage.Prefix} entries (in name order with the
        objects), as directories. [versions]: every version of each object,
        noncurrent ones included (in generation order). [start_offset]
        (inclusive) and [end_offset] (exclusive) bound the names;
        [match_glob] filters them ([**/*.txt]). [page_size]: entries per
        request (default: Storage's, 1000). Retried. *)
  end

  (** {1 Resumable upload sessions}

      For long uploads that must survive the process: start a session, keep
      its description ({!Uploads.to_string}) somewhere safe, and send the
      data; after a crash, another process rebuilds the session from the
      string, asks the server what it has, and sends the rest. Sessions
      last a week. *)

  module Uploads : sig
    type session

    val start :
      ?content_type:string ->
      ?content_encoding:string ->
      ?content_disposition:string ->
      ?content_language:string ->
      ?cache_control:string ->
      ?metadata:(string * string) list ->
      ?storage_class:string ->
      ?kms_key_name:string ->
      ?crc32c:Gcloud_media.Crc32c.t ->
      ?if_generation_match:int64 ->
      ?if_generation_not_match:int64 ->
      ?if_metageneration_match:int64 ->
      ?if_metageneration_not_match:int64 ->
      ?length:int64 ->
      ?user_project:string ->
      client ->
      bucket:string ->
      name:string ->
      unit ->
      session io
    (** A session for object [name] of [bucket], with its metadata and
        preconditions (as {!Objects.put}, checked when the upload
        completes). [length]: the total size, if known. [crc32c]: the
        expected CRC32C of the whole data, which the server checks at the
        end; give it when the data may be sent by several processes, since
        a session resumed from an offset cannot compute it. *)

    val to_string : session -> string
    (** What {!of_string} needs: the session URI, the bucket, the name and
        the session's settings. The URI authorises the upload by itself:
        keep the string as secret as a credential. *)

    val of_string : string -> (session, string) result

    val send :
      ?chunk_size:int ->
      ?offset:int64 ->
      ?progress:(int64 -> unit) ->
      client ->
      session ->
      data ->
      obj io
    (** Send the data from [offset] (default 0) to the end, in chunks of
        [chunk_size] bytes (default 8 MiB, a multiple of 256 KiB), resuming
        after failures from what the server has, and return the object.
        From offset 0 the CRC32C of the data is sent with the last chunk
        and compared with the object's; from another offset it is compared
        only with the session's [crc32c], if given at {!start}. *)

    type status =
      | Committed of int64  (** The bytes the server has, from the start. *)
      | Done of obj  (** The upload is complete. *)

    val status : client -> session -> status io

    val resume :
      ?chunk_size:int ->
      ?progress:(int64 -> unit) ->
      client ->
      session ->
      (int64 -> data io) ->
      obj io
    (** [resume client session from]: {!val-status}, then, unless done,
        {!send} of [from n], the data from offset [n], the bytes the server
        has. *)

    val cancel : client -> session -> unit io
    (** End the session, dropping what was sent. *)
  end

  (** {1 Signed URLs} *)

  type signer = {
    email : string;  (** The service account signing. *)
    sign : string -> string io;
        (** RSA PKCS#1 v1.5 with SHA-256 of the bytes given, by its key. *)
  }

  val key_signer :
    signer_of_pem:(string -> (Gcloud_auth.Jwt.signer, string) result) ->
    string ->
    (signer, string) result
  (** [key_signer ~signer_of_pem json]: a signer with the private key of a
      service-account key file (its JSON text), with
      [~signer_of_pem:Gcloud_auth_service_account.signer]. Nothing is sent
      anywhere. *)

  val iam_signer : ?delegates:string list -> client -> email:string -> signer
  (** A signer calling IAM Credentials' [signBlob] for service account
      [email] with the client's credentials, which need
      [iam.serviceAccounts.signBlob] on it (role
      [roles/iam.serviceAccountTokenCreator]): for user credentials,
      impersonated credentials (the target's email) or the metadata server
      (the instance's account), which hold no key. [delegates]: a chain of
      service accounts ([projects/-/serviceAccounts/EMAIL]), as
      [signBlob] takes it. Retried (it changes nothing). *)

  val signed_url :
    ?meth:[ `GET | `HEAD | `PUT | `POST | `DELETE ] ->
    ?expires:int ->
    ?headers:(string * string) list ->
    ?query:(string * string) list ->
    ?style:Signed_url.style ->
    ?scheme:string ->
    ?host:string ->
    ?now:Ptime.t ->
    client ->
    signer ->
    bucket:string ->
    ?name:string ->
    unit ->
    string io
  (** A V4 signed URL ({!Gcloud_storage.Signed_url.prepare}), valid [expires] seconds
      (default 900, at most 7 days) from [now] (default: the client's
      clock): whoever has it can make that request without credentials. *)
end

module Make (R : RUNNER) :
  S
    with type 'a io = 'a R.io
     and type client = R.client
     and type data = R.Media.data
