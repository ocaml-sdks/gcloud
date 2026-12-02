(** Run Google API operations with Async: a thin layer over
    [Cloudflare_async] (libcurl), with {!Gcloud_auth} over Async. Compiled,
    not tested (the tests run Lwt and Eio). Failures raise
    {!Gcloud_runtime.Error} to the current monitor. *)

module Io : Gcloud_auth.IO with type 'a t = 'a Async_kernel.Deferred.t
module Auth : Gcloud_auth.S with type 'a io = 'a Async_kernel.Deferred.t

val http :
  ?timeout:float ->
  ?log:(Cloudflare_runtime.Log.event -> unit) ->
  ?user_agent:string ->
  ?now:(unit -> float) ->
  unit ->
  Auth.http
(** As {!Gcloud_lwt.http}. *)

module Client : sig
  type t

  val make :
    ?base_url:string ->
    ?timeout:float ->
    ?retry:Cloudflare_runtime.Retry.t ->
    ?log:(Cloudflare_runtime.Log.event -> unit) ->
    ?user_agent:string ->
    Gcloud_runtime.auth ->
    t

  val of_credentials :
    ?base_url:string ->
    ?timeout:float ->
    ?retry:Cloudflare_runtime.Retry.t ->
    ?log:(Cloudflare_runtime.Log.event -> unit) ->
    ?user_agent:string ->
    Auth.credentials ->
    t
  (** As {!Gcloud_lwt.Client.of_credentials}. *)
end

val run :
  ?timeout:float ->
  ?idempotent:bool ->
  Client.t ->
  'a Gcloud_runtime.op ->
  'a Async_kernel.Deferred.t
(** As {!Gcloud_lwt.run}. *)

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
