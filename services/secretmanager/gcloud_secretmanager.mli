(** Secret Manager: secrets and their versions, over the generated API
    ([gcloud-api-secretmanager.v1], {!Gcloud_secretmanager_v1}).

    Instances: [Gcloud_secretmanager_lwt], [Gcloud_secretmanager_eio],
    [Gcloud_secretmanager_async] ({!Make} applied to a runner, with streams
    of secrets and versions). Failures are {!Gcloud_runtime.exception-Error}, in the
    runner's I/O.

    {b Names.} A secret is named by its id ([db-password]) with
    [~project] (default: the client's project, {!RUNNER.default_project})
    and, for a regional secret, [~location]; or by its full name
    ([projects/P/secrets/S], [projects/P/locations/L/secrets/S]), in which
    case [~project] and [~location] are ignored. Regional secrets are
    reached through their location's endpoint
    ([https://secretmanager.L.rep.googleapis.com/]), as every request of
    {!Gcloud_secretmanager_v1} naming a location: the runners send them
    there ({!Gcloud_runtime.Endpoint.resolve}; the global endpoint refuses
    them, checked 2026-12-03); a client's [base_url] (an emulator, a fake)
    still takes precedence. A version is a number, [latest], an
    alias, or a full version name.

    {b Retries.} Reads ([GET]: get, access, list), [delete] and the version
    state changes (enable, disable, destroy: setting a state twice is
    harmless) are retried after transport errors and 5xx; [create],
    [add_version] and [update_labels] are not (a retried [add_version]
    could add two versions), only after rate limits. A retried [delete]
    whose first attempt went through fails with [NOT_FOUND].

    {b Generated layer.} Anything else (IAM, rotation, annotations, aliases,
    customer-managed keys) is in {!Gcloud_secretmanager_v1}, run with the
    same client and the runner's [run]; {!secret_name} gives the names it
    needs. *)

module V1 = Gcloud_secretmanager_v1

(** {1 Names} *)

val secret_name : ?location:string -> project:string -> string -> string
(** [projects/P/secrets/S], or [projects/P/locations/L/secrets/S] with
    [location]. A full name is returned as is. Raises [Invalid_argument]
    if an id (project, location, secret) is empty, has a [/] or is [.] or
    [..], or a full name has a [.] or [..] segment: it would name another
    resource once the request's path is resolved (the operations fail with
    it, before any request; versions likewise). *)

val version_name : string -> string -> string
(** [version_name secret v]: [SECRET/versions/V]; a full version name [v]
    is returned as is. *)

val location_of_name : string -> string option
(** The location of a regional resource name ([projects/P/locations/L/...]). *)

(** {1 Values} *)

(** Where a (global) secret's data is replicated; immutable once created.
    Regional secrets have none. *)
type replication =
  | Automatic  (** Replicated where Google chooses (the default). *)
  | User_managed of string list
      (** In these locations ([["europe-west1"; "europe-west4"]]). *)

type payload = {
  name : string;
      (** The version's full name, a number in place of [latest] or an alias. *)
  data : string;  (** The secret's bytes. *)
  crc32c : int64 option;
      (** The CRC32C the server keeps for it (unsigned), checked against
          [data]. Versions added by this layer always have one. *)
}

val crc32c : string -> int64
(** The CRC32C (Castagnoli) of data, as the API takes it ([dataCrc32c]). *)

val is_not_found : exn -> bool
(** A [NOT_FOUND] error (404): no such secret, version or project. *)

val is_already_exists : exn -> bool
(** An [ALREADY_EXISTS] error (409): {!S.create} of a secret that exists. *)

val is_failed_precondition : exn -> bool
(** A [FAILED_PRECONDITION] error (400): accessing a disabled or destroyed
    version, or an etag that does not match. *)

(** {1 Runners} *)

(** What the layer needs from a runner: [Gcloud_lwt.Runner] and the like,
    and the client's default project. *)
module type RUNNER = sig
  include Gcloud_runtime.RUNNER

  val default_project : client -> string option io
  (** The project of names given without one: the instances give the
      client's ([Gcloud_lwt.Client.project] and the like: its [~project],
      else the credentials', else their quota project). *)
end

module type S = sig
  type 'a io
  type client

  (** {1 Secrets} *)

  val create :
    ?project:string ->
    ?location:string ->
    ?replication:replication ->
    ?labels:(string * string) list ->
    ?ttl:Ptime.Span.t ->
    ?expire_time:Ptime.t ->
    client ->
    string ->
    V1.Secret.t io
  (** [create client id]: a new secret, without versions. [replication]
      defaults to [Automatic] for a global secret and must be left out for
      a regional one. [ttl] and [expire_time]: when the secret and its
      versions are deleted; at most one (the alternatives of
      {!Gcloud_secretmanager_v1.Secret.type-expiration}), both fail with
      [Invalid_argument]. Fails with [ALREADY_EXISTS]
      ({!Gcloud_secretmanager.is_already_exists}) if it exists. Not retried. *)

  val get_secret :
    ?project:string -> ?location:string -> client -> string -> V1.Secret.t io
  (** The secret's metadata (labels, replication, create and expire time,
      etag). *)

  val exists :
    ?project:string -> ?location:string -> client -> string -> bool io
  (** Whether the secret exists ({!get_secret} not failing with
      [NOT_FOUND]). *)

  val update_labels :
    ?project:string ->
    ?location:string ->
    ?etag:string ->
    client ->
    string ->
    (string * string) list ->
    V1.Secret.t io
  (** Replace the secret's labels (an empty list removes them all), with
      [updateMask=labels]; with [etag], only if the secret is unchanged
      since read ([FAILED_PRECONDITION] otherwise). *)

  val delete :
    ?project:string ->
    ?location:string ->
    ?etag:string ->
    client ->
    string ->
    unit io
  (** Delete the secret and all its versions. *)

  val fold_secrets :
    ?project:string ->
    ?location:string ->
    ?filter:string ->
    ?page_size:int ->
    client ->
    ('a -> V1.Secret.t -> 'a io) ->
    'a ->
    'a io
  (** Fold over the secrets of a project (of a location, with [location]),
      newest first, a page at a time; [filter] as the API's
      ([labels.env=prod], [name:db-]). *)

  val list_secrets_op :
    ?project:string ->
    ?location:string ->
    ?filter:string ->
    ?page_size:int ->
    client ->
    (V1.List_secrets_response.t, V1.Secret.t) Gcloud_runtime.Page.t
    Gcloud_runtime.op
    io
  (** The first page's request, for the runners' [items] (the instances'
      streams). *)

  (** {1 Versions} *)

  val add_version :
    ?project:string ->
    ?location:string ->
    client ->
    string ->
    string ->
    V1.Secret_version.t io
  (** [add_version client secret data]: a new version (at most 64 KiB),
      sent with its CRC32C, which the server checks (a corrupted request
      fails with [INVALID_ARGUMENT]) and keeps. Not retried. *)

  val access :
    ?project:string ->
    ?location:string ->
    ?version:string ->
    client ->
    string ->
    payload io
  (** A version's data ([version] defaults to [latest]: the most recently
      created version, whatever its state). If the server gives a CRC32C,
      a mismatch fails with [Other (Unexpected _)]
      ({!Gcloud_media.checksum_mismatch}). Fails with [NOT_FOUND] if there
      is no such secret or version, [FAILED_PRECONDITION] if the version is
      disabled or destroyed. *)

  val get :
    ?project:string ->
    ?location:string ->
    ?version:string ->
    client ->
    string ->
    string io
  (** [get client "db-password"]: the data of {!access}. *)

  val get_opt :
    ?project:string ->
    ?location:string ->
    ?version:string ->
    client ->
    string ->
    string option io
  (** As {!get}, [None] if the secret or the version does not exist (a
      disabled version is still an error). *)

  val get_version :
    ?project:string ->
    ?location:string ->
    ?version:string ->
    client ->
    string ->
    V1.Secret_version.t io
  (** A version's metadata (state, create and destroy time, etag), [latest]
      by default. *)

  val enable_version :
    ?project:string ->
    ?location:string ->
    ?etag:string ->
    client ->
    string ->
    string ->
    V1.Secret_version.t io
  (** [enable_version client secret version]: make it accessible again. *)

  val disable_version :
    ?project:string ->
    ?location:string ->
    ?etag:string ->
    client ->
    string ->
    string ->
    V1.Secret_version.t io
  (** Make it inaccessible, its data kept. *)

  val destroy_version :
    ?project:string ->
    ?location:string ->
    ?etag:string ->
    client ->
    string ->
    string ->
    V1.Secret_version.t io
  (** Destroy its data, irrevocably (or schedule it, if the secret has a
      [version_destroy_ttl]: the version is then disabled until then).
      Retried; a version found destroyed (or scheduled) is returned, read
      back: a retry whose first attempt went through, or a version destroyed
      before. *)

  val fold_versions :
    ?project:string ->
    ?location:string ->
    ?filter:string ->
    ?page_size:int ->
    client ->
    string ->
    ('a -> V1.Secret_version.t -> 'a io) ->
    'a ->
    'a io
  (** Fold over a secret's versions, newest first ([filter]:
      [state:ENABLED], ...). *)

  val list_versions_op :
    ?project:string ->
    ?location:string ->
    ?filter:string ->
    ?page_size:int ->
    client ->
    string ->
    ( V1.List_secret_versions_response.t,
      V1.Secret_version.t )
    Gcloud_runtime.Page.t
    Gcloud_runtime.op
    io
  (** The first page's request, for the runners' [items]. *)

  (** {1 The generated layer} *)

  val resolve :
    ?project:string -> ?location:string -> client -> string -> string io
  (** The full name of a secret as the functions above resolve it. Fails
      with [Invalid_argument] for a short name if no project is given or
      known. *)
end

module Make (R : RUNNER) :
  S with type 'a io = 'a R.io and type client = R.client
