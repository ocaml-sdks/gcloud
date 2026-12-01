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
  Client.t ->
  'a Gcloud_runtime.op ->
  'a Async_kernel.Deferred.t
