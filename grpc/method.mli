(** A gRPC method: its path, its kind, and the codecs of its messages.

    Generated packages ([gcloud-proto-pubsub],
    [gcloud-proto-bigquery-storage]) give one per method; the
    runners' typed calls take them ([Gcloud_grpc_lwt.unary] and the like),
    and the kind in the type picks which call applies. *)

type unary = [ `Unary ]
type server_streaming = [ `Server_streaming ]
type client_streaming = [ `Client_streaming ]
type bidi_streaming = [ `Bidi_streaming ]

(** Whether each side sends one message or a stream of them. *)
type _ kind =
  | Unary : unary kind  (** One request, one response. *)
  | Server_streaming : server_streaming kind
      (** One request, a stream of responses. *)
  | Client_streaming : client_streaming kind
      (** A stream of requests, one response. *)
  | Bidi_streaming : bidi_streaming kind
      (** A stream each way, at the same time. *)

type ('req, 'resp, 'k) t

val make :
  service:string ->
  name:string ->
  kind:'k kind ->
  encode:('req -> string) ->
  decode:(string -> ('resp, string) result) ->
  ('req, 'resp, 'k) t
(** [make ~service ~name ~kind ~encode ~decode]: the method [name] of the
    service [service] (its full name, with its package:
    [google.pubsub.v1.Publisher]); [encode] serializes a request,
    [decode] reads a response ([Error] with why it cannot).
    Raises [Invalid_argument] if [service] or [name] is empty or has a
    [/]. *)

val service : _ t -> string
val name : _ t -> string

val path : _ t -> string
(** [/service/name], the request's [:path]
    ([/google.pubsub.v1.Publisher/Publish]). *)

val kind : (_, _, 'k) t -> 'k kind
val encode : ('req, _, _) t -> 'req -> string
val decode : (_, 'resp, _) t -> string -> ('resp, string) result

val kind_to_string : _ kind -> string
(** [unary], [server streaming], [client streaming], [bidi streaming]. *)
