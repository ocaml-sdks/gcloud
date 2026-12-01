(** Schemas (part 3): see {!Gcloud_run_v2}. *)

(** The [Status] type defines a logical error model that is suitable for different programming environments, including REST APIs and RPC APIs. It is used by {{:https://github.com/grpc} gRPC}. Each [Status] message contains three pieces of data: error code, error message, and error details. You can find out more about this error model and how to work with it in the {{:https://cloud.google.com/apis/design/errors} API Design Guide}.

@canonical Gcloud_run_v2.Status *)
module Status : sig
  type t = {
    code : int option;
        (** The status code, which should be an enum value of google.rpc.Code. *)
    details : Jsont.json Gcloud_runtime.String_map.t list option;
        (** A list of messages that carry the error details. There is a common set of message types for APIs to use. *)
    message : string option;
        (** A developer-facing error message, which should be in English. Any user-facing error message should be localized and sent in the google.rpc.Status.details field, or localized by the client. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:int ->
    ?details:Jsont.json Gcloud_runtime.String_map.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
