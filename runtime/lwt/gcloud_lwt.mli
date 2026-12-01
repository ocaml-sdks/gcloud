(** Run Google API operations with Lwt.

    A thin layer over [Cloudflare_lwt] (link one of its backends, e.g.
    [cloudflare-api-lwt-curl]): the client holds Google credentials, and
    failures are {!Gcloud_runtime.Error}. Retries follow
    {!Gcloud_runtime.retry}. *)

(** {1 Credentials} *)

module Io : Gcloud_auth.IO with type 'a t = 'a Lwt.t
(** Concurrent callers share the refresh in flight ([with_lock] does
    nothing). *)

module Auth : Gcloud_auth.S with type 'a io = 'a Lwt.t
(** {!Gcloud_auth} over Lwt: application default credentials and their
    sources. *)

val http :
  ?timeout:float ->
  ?log:(Cloudflare_runtime.Log.event -> unit) ->
  ?user_agent:string ->
  ?now:(unit -> float) ->
  unit ->
  Auth.http
(** How providers reach token endpoints: [Cloudflare_lwt.run], with
    [timeout] per attempt (default 60 s) and [now] (default
    [Unix.gettimeofday]). *)

(** {1 Clients} *)

module Client : sig
  type t

  val make :
    ?base_url:string ->
    ?timeout:float ->
    ?retry:Cloudflare_runtime.Retry.t ->
    ?log:(Cloudflare_runtime.Log.event -> unit) ->
    ?user_agent:string ->
    ?quota_project:string ->
    Gcloud_runtime.auth ->
    t
  (** [base_url] replaces the root URL of every operation (e.g. an emulator's,
      [http://localhost:8085/]). [timeout]: per attempt, in seconds (default
      60). [user_agent] is prepended to {!Gcloud_runtime.user_agent}.
      [quota_project] is sent as [x-goog-user-project]. Logs ([log], or
      [CLOUDFLARE_LOG=debug|info] by default) report URLs, API key
      included. *)

  val of_credentials :
    ?base_url:string ->
    ?timeout:float ->
    ?retry:Cloudflare_runtime.Retry.t ->
    ?log:(Cloudflare_runtime.Log.event -> unit) ->
    ?user_agent:string ->
    Auth.credentials ->
    t
  (** A client whose requests carry the credentials' token (renewed as
      needed) and quota project. A request refused with 401 is sent once
      more with a new token. *)

  val default :
    ?base_url:string ->
    ?timeout:float ->
    ?retry:Cloudflare_runtime.Retry.t ->
    ?log:(Cloudflare_runtime.Log.event -> unit) ->
    ?user_agent:string ->
    ?scopes:string list ->
    ?quota_project:string ->
    ?signer_of_pem:(string -> (Gcloud_auth.Jwt.signer, string) result) ->
    unit ->
    t Lwt.t
  (** A client with application default credentials ({!Auth.default}). Fails
      with [Gcloud_runtime.Error (Auth _)] if there are none. Service-account
      keys need [signer_of_pem] ([Gcloud_auth_service_account.signer]). *)

  val credentials : t -> Auth.credentials option
  (** The credentials of {!of_credentials} and {!default}. *)
end

val run : ?timeout:float -> Client.t -> 'a Gcloud_runtime.op -> 'a Lwt.t
(** Send the request and decode the response; fails with
    {!Gcloud_runtime.Error}. *)
