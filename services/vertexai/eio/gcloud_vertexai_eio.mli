(** Vertex AI with Eio ({!Gcloud_vertexai}), in direct style: e.g.
    [Gcloud_vertexai_eio.generate client model (Gcloud_vertexai.prompt "...")].
    Failures raise {!Gcloud_runtime.exception-Error}. Cancelling the fiber
    reading a stream releases its transfer. *)

include
  Gcloud_vertexai.S with type 'a io = 'a and type client = Gcloud_eio.Client.t

(** The runner this is {!Gcloud_vertexai.Make} of. *)
module Runner :
  Gcloud_vertexai.RUNNER
    with type 'a io = 'a
     and type client = Gcloud_eio.Client.t

val stream :
  ?system:string ->
  ?config:Gcloud_vertexai.Api.Generation_config.t ->
  ?tools:Gcloud_vertexai.Api.Tool.t list ->
  ?tool_config:Gcloud_vertexai.Api.Tool_config.t ->
  ?safety:Gcloud_vertexai.Api.Safety_setting.t list ->
  client ->
  Gcloud_vertexai.model ->
  Gcloud_vertexai.Api.Content.t list ->
  (Gcloud_vertexai.Response.t Seq.t -> 'a) ->
  'a
(** [stream client model contents f]: {!with_stream}, the chunks as a
    sequence, each read from the transfer when it is forced (in the fiber
    forcing it, which gets the exceptions); the transfer is released when
    [f] returns or raises: consume the sequence in [f]. *)

val chat_stream :
  client ->
  Gcloud_vertexai.Chat.t ->
  Gcloud_vertexai.Api.Part.t list ->
  (Gcloud_vertexai.Response.t Seq.t -> 'a) ->
  'a
(** {!send_stream} as {!stream}: the turns are added once the sequence has
    been consumed to its end. *)
