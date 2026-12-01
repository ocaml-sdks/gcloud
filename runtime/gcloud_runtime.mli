(** Runtime of the Google API bindings ([gcloud-api]).

    Generated operations perform no I/O: they return an {!op}, which a
    runner executes ({!Gcloud_lwt}, {!Gcloud_eio}). Each operation carries
    its API's root URL ([base_url]), so one client serves every API. This
    module is [Openapi_runtime] (what generated code needs), with Google's
    credentials and errors. *)

include module type of struct
  include Openapi_runtime
end

(** {1 Credentials} *)

type auth =
  | Anonymous
      (** No credentials: public data (public buckets, the Discovery API). *)
  | Api_key of string
      (** An API key, sent as the [key] query parameter. (Storage ignores
          the [x-goog-api-key] header, checked 2026-12-01.) Logged URLs
          show it. *)
  | Bearer of string
      (** An OAuth 2.0 access token (e.g. from [gcloud auth print-access-token]).
          It is not refreshed. *)

val authorize : auth -> 'a op -> 'a op
(** The operation with the credentials' query parameter ([key]), if any. *)

val runner_auth : ?user_agent:string -> auth -> Cloudflare_runtime.auth
(** The headers of the credentials ([Authorization]) and the [User-Agent]
    ({!val-user_agent}, after [user_agent] if given), for the runners. *)

val with_headers : (string * string) list -> 'a op -> 'a op
(** The operation with these headers added, replacing any of the same name
    (case-insensitively): per-request credentials. *)

(** {1 Errors} *)

type error_item = {
  domain : string option;
  reason : string option;  (** [notFound], [required], ... *)
  message : string option;
  location : string option;
  location_type : string option;
}
(** An item of the older [errors] list (Storage, Compute, BigQuery). *)

type api_error = {
  code : int;  (** The HTTP status. *)
  message : string;
  status : string option;
      (** The canonical code ([NOT_FOUND], [INVALID_ARGUMENT], ...), if given. *)
  details : Jsont.json list;
      (** Typed details ([google.rpc.ErrorInfo], [BadRequest], ...), each with
          its [@type]; not decoded yet. *)
  errors : error_item list;  (** The older form's items ([[]] if none). *)
}
(** An error response: [{"error": {"code", "message", "status", "details"}}],
    with [errors] in the older form. *)

val api_error_jsont : api_error Jsont.t
(** The body of an error response. *)

val error_reason : api_error -> string option
(** The [reason] of the first [google.rpc.ErrorInfo] detail, else of the
    first item of [errors]. *)

(** Why credentials could not be obtained ({!Gcloud_auth}). *)
type auth_error =
  | No_credentials of string
      (** No source of the default chain applies; why, for each one. *)
  | Invalid_credentials of string
      (** A credential file or setting is malformed or inconsistent. *)
  | Unsupported of string
      (** Credentials of a kind not implemented here (e.g. an executable
          or AWS subject-token source). *)
  | Refused of {
      url : string;
      status : int;
      error : string option;
          (** OAuth's [error] ([invalid_grant], ...), or Google's [status]. *)
      message : string;
    }  (** A token endpoint answered with an error. *)
  | Unreachable of { url : string; message : string }
      (** No answer from a token endpoint (transport error, timeout), or one
          that is not a token. *)

val pp_auth_error : Format.formatter -> auth_error -> unit

type error =
  | Api of api_error  (** The API answered with an error. *)
  | Auth of auth_error  (** No access token could be obtained. *)
  | Other of Cloudflare_runtime.error
      (** Anything else the runner reports: a transport failure or timeout,
          an undecodable response, an error status whose body is not
          Google's. *)

exception Error of error
(** How {!Gcloud_lwt} and {!Gcloud_eio} report failures. *)

val of_runner_error : Cloudflare_runtime.error -> error
(** Google's error, from the body kept by the runner's error. *)

val pp_error : Format.formatter -> error -> unit

(** {1 Runner settings} *)

val retry : Cloudflare_runtime.Retry.t
(** Retries on transport errors and on statuses 408, 429 and 5xx (not 409,
    which Google uses for conflicts), 2 retries, honouring [Retry-After].
    Whether a method is idempotent is not considered yet. *)

val user_agent : string
(** ["gcloud-ocaml/VERSION (OCaml VERSION)"]. *)
