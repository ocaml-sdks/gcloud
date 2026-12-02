(** Run Google API operations with Async: a thin layer over
    [Openapi_async.Make (Gcloud_runtime.Api)] (libcurl), with {!Gcloud_auth}
    over Async. Compiled,
    not tested (the tests run Lwt and Eio). Failures raise
    [Gcloud_runtime.Error] to the current monitor. *)

module Io : Gcloud_auth.IO with type 'a t = 'a Async_kernel.Deferred.t
module Auth : Gcloud_auth.S with type 'a io = 'a Async_kernel.Deferred.t

val http :
  ?timeout:float ->
  ?log:(Openapi_runtime.Log.event -> unit) ->
  ?user_agent:string ->
  ?now:(unit -> float) ->
  unit ->
  Auth.http
(** As [Gcloud_lwt.http]. *)

module Client : sig
  type t

  val make :
    ?base_url:string ->
    ?timeout:float ->
    ?retry:Openapi_runtime.Retry.t ->
    ?log:(Openapi_runtime.Log.event -> unit) ->
    ?user_agent:string ->
    Gcloud_runtime.auth ->
    t

  val of_credentials :
    ?base_url:string ->
    ?timeout:float ->
    ?retry:Openapi_runtime.Retry.t ->
    ?log:(Openapi_runtime.Log.event -> unit) ->
    ?user_agent:string ->
    Auth.credentials ->
    t
  (** As [Gcloud_lwt.Client.of_credentials]. *)
end

val run :
  ?timeout:float ->
  ?retry:Openapi_runtime.Retry.t ->
  ?idempotent:bool ->
  Client.t ->
  'a Gcloud_runtime.op ->
  'a Async_kernel.Deferred.t
(** As [Gcloud_lwt.run]. *)

val fold_pages :
  Client.t ->
  ('acc -> ('r, 'i) Gcloud_runtime.Page.t -> 'acc Async_kernel.Deferred.t) ->
  'acc ->
  ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
  'acc Async_kernel.Deferred.t

val all :
  Client.t ->
  ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
  'i list Async_kernel.Deferred.t

val items :
  Client.t ->
  ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
  'i Async_kernel.Pipe.Reader.t
(** The items, fetching pages as the pipe is read. A failure is raised to
    the current monitor. *)

module Operation : sig
  val wait :
    ?deadline:float ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    ?cancel_on_timeout:bool ->
    Client.t ->
    'a Gcloud_runtime.Operation.t ->
    'a Async_kernel.Deferred.t

  val poll :
    Client.t ->
    'a Gcloud_runtime.Operation.t ->
    'a Gcloud_runtime.Operation.t Async_kernel.Deferred.t

  val cancel :
    Client.t -> _ Gcloud_runtime.Operation.t -> unit Async_kernel.Deferred.t

  val run_and_wait :
    ?timeout:float ->
    ?deadline:float ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    ?cancel_on_timeout:bool ->
    Client.t ->
    'a Gcloud_runtime.Operation.t Gcloud_runtime.op ->
    'a Async_kernel.Deferred.t
end

(** {1 Media}

    Uploads and downloads of media methods ({!Gcloud_media}). Failures are
    [Gcloud_runtime.Error]. *)

module Media : sig
  (** @inline *)
  include
    Gcloud_media.S
      with type 'a io = 'a Async_kernel.Deferred.t
       and type client = Client.t

  val of_pipe : ?length:int64 -> string Async_kernel.Pipe.Reader.t -> data
  (** Data read from a pipe ([length]: how many bytes it gives, if
      known). *)

  val download :
    ?range:int64 * int64 option ->
    ?retry:Openapi_runtime.Retry.t ->
    ?timeout:float ->
    Client.t ->
    Gcloud_media.download ->
    (Gcloud_media.media * string Async_kernel.Pipe.Reader.t)
    Async_kernel.Deferred.t
  (** The first response's {!Gcloud_media.media} and the body as a pipe,
      resumed after failures as {!download_to} does. An error after the
      first response (including a CRC32C mismatch, at the end) closes the
      pipe and is raised to the monitor current at the call: use
      {!download_to} to handle it in place. *)

  val download_string :
    ?range:int64 * int64 option ->
    ?retry:Openapi_runtime.Retry.t ->
    ?timeout:float ->
    Client.t ->
    Gcloud_media.download ->
    (Gcloud_media.media * string) Async_kernel.Deferred.t
  (** The whole body, in memory. *)
end
