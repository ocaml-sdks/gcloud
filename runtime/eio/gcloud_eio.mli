(** Run Google API operations with Eio (natively).

    A thin layer over [Cloudflare_eio] (cohttp-eio, TLS from tls-eio): the
    client holds Google credentials and a connection context, and failures
    raise {!Gcloud_runtime.Error}. Retries follow {!Gcloud_runtime.retry}. *)

type conn = Cloudflare_eio.t
(** The network, clock and TLS configuration. *)

val conn :
  ?authenticator:X509.Authenticator.t ->
  net:_ Eio.Net.t ->
  clock:_ Eio.Time.clock ->
  unit ->
  conn
(** [Cloudflare_eio.make]: [authenticator] defaults to the system's CA
    certificates. *)

(** {1 Credentials} *)

module Io : Gcloud_auth.IO with type 'a t = 'a
(** Refreshes are serialised with an [Eio.Mutex]: one in flight. *)

module Auth : Gcloud_auth.S with type 'a io = 'a
(** {!Gcloud_auth} over Eio, in direct style. *)

val http :
  ?timeout:float ->
  ?log:(Cloudflare_runtime.Log.event -> unit) ->
  ?user_agent:string ->
  ?now:(unit -> float) ->
  conn ->
  Auth.http
(** How providers reach token endpoints: [Cloudflare_eio.run], with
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
    conn ->
    t
  (** As {!Gcloud_lwt.Client.make}, with a connection context. *)

  val of_credentials :
    ?base_url:string ->
    ?timeout:float ->
    ?retry:Cloudflare_runtime.Retry.t ->
    ?log:(Cloudflare_runtime.Log.event -> unit) ->
    ?user_agent:string ->
    Auth.credentials ->
    conn ->
    t
  (** As {!Gcloud_lwt.Client.of_credentials}. *)

  val default :
    ?base_url:string ->
    ?timeout:float ->
    ?retry:Cloudflare_runtime.Retry.t ->
    ?log:(Cloudflare_runtime.Log.event -> unit) ->
    ?user_agent:string ->
    ?scopes:string list ->
    ?quota_project:string ->
    ?signer_of_pem:(string -> (Gcloud_auth.Jwt.signer, string) result) ->
    conn ->
    t
  (** As {!Gcloud_lwt.Client.default}; raises [Gcloud_runtime.Error (Auth _)]
      without credentials. *)

  val credentials : t -> Auth.credentials option
end

val run : ?timeout:float -> Client.t -> 'a Gcloud_runtime.op -> 'a
(** Send the request and decode the response; raises
    {!Gcloud_runtime.Error}. *)
