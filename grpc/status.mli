(** The status a gRPC call ends with, and its relation to
    {!Gcloud_runtime.type-error}.

    A call ends with one status: the server's ([grpc-status] and
    [grpc-message] in the trailers, or in the headers of a response that
    has no message; with [grpc-status-details-bin], a serialized
    [google.rpc.Status] whose details are decoded as the details of REST
    errors), or one this client makes (deadline, cancellation, connection
    lost, malformed response...). As an exception, a status is a
    {!Gcloud_runtime.exception-Error}: the server's as [Api], as Google's
    REST APIs and long-running operations report theirs (the same
    [NOT_FOUND], the same {!Gcloud_runtime.Details}), the client's as a
    transport error ([Other (Transport _)]), as the REST runners report a
    request that got no response. *)

(** Where a status comes from. *)
type origin =
  | Server  (** [grpc-status], from the server. *)
  | Response
      (** A response without [grpc-status]: an HTTP error status, a
          content type that is not gRPC's, a stream ended or reset without
          trailers. *)
  | Client
      (** Made by this client: its deadline, a cancellation, a connection
          lost or that could not be opened, a message too large or that
          does not decode. *)

type t = {
  code : Code.t;
  message : string;  (** [grpc-message], percent-decoded. *)
  details : Gcloud_runtime.Details.t list;
      (** The details of [grpc-status-details-bin], decoded as
          {!Gcloud_runtime.Details.of_error} decodes a REST error's. *)
  details_bin : string option;
      (** [grpc-status-details-bin] as sent (base64-decoded): a serialized
          [google.rpc.Status]. *)
  origin : origin;
  refused : bool;
      (** The server did not process the call: it refused its stream
          (RST_STREAM REFUSED_STREAM), or its connection was going away
          (GOAWAY with a lower last stream id, or before the stream was
          opened). It is safe to send it again on another connection. *)
}

val make :
  ?message:string ->
  ?details_bin:string ->
  ?origin:origin ->
  ?refused:bool ->
  Code.t ->
  t
(** Default: no message, no details, [Client], not refused. With
    [details_bin], the details are decoded from it. *)

val ok : t
(** [OK] from the server. *)

val is_ok : t -> bool

val of_headers : (string * string) list -> t option
(** The status that headers carry (trailers, or the headers of a response
    that ends at once): [None] without [grpc-status]. A [grpc-status] that
    is not a number is [Unknown]; [grpc-message] is percent-decoded,
    malformed escapes kept as they are. *)

val of_response :
  http_status:int -> end_stream:bool -> (string * string) list -> t option
(** The status implied by response headers that end the call: those with
    [grpc-status]; else an HTTP status other than 200
    ({!Code.of_http_status}), a content type that is not
    [application/grpc...] ([Unknown]), or the end of the stream
    ([Unknown]: no status). [None]: the call goes on. *)

(** {1 [google.rpc.Status]} *)

val decode_details : string -> (Jsont.json list, string) result
(** The details of a serialized [google.rpc.Status], in the JSON form of
    REST errors ([{"@type": "type.googleapis.com/google.rpc.ErrorInfo",
    "reason": ...}]): [google.rpc.ErrorInfo], [RetryInfo], [QuotaFailure],
    [BadRequest], [PreconditionFailure], [Help], [LocalizedMessage],
    [ResourceInfo], [RequestInfo] and [DebugInfo] with their members; any
    other type as [{"@type": ..., "value": BASE64}], its bytes. *)

val encode :
  code:Code.t -> message:string -> Gcloud_runtime.Details.t list -> string
(** A serialized [google.rpc.Status] with these details (each in a
    [google.protobuf.Any]; an [Other] detail is left out): what a server
    sends as [grpc-status-details-bin]. *)

(** {1 As errors} *)

val to_api_error : t -> Gcloud_runtime.api_error
(** The status as {!Gcloud_runtime.of_status} reads a [google.rpc.Status]:
    [code] the HTTP status Google maps the gRPC code to ([NOT_FOUND]:
    404), [status] the canonical name, [details] in their JSON form. *)

val to_error : t -> Gcloud_runtime.error
(** [Api (to_api_error t)] for a status from the server ([Server],
    [Response]); [Other (Transport m)] for the client's, [m] naming the
    code and the message ([gRPC DEADLINE_EXCEEDED: deadline exceeded]). *)

val code_of_error : Gcloud_runtime.error -> Code.t option
(** The gRPC code of an error: an [Api] error's canonical [status] (also
    for REST errors), the code of a client's status ({!to_error}), [None]
    for other errors. *)

val to_string : t -> string
(** [NOT_FOUND: message], or the code alone. *)

val pp : Format.formatter -> t -> unit
