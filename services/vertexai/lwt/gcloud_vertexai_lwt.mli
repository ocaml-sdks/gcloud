(** Vertex AI with Lwt ({!Gcloud_vertexai}).

    For example, [Gcloud_vertexai_lwt.generate client model (Gcloud_vertexai.prompt "...")].
    Failures are Lwt failures with {!Gcloud_runtime.exception-Error}.
    Cancelling the promise of a stream releases its transfer. *)

include
  Gcloud_vertexai.S
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t

(** The runner this is {!Gcloud_vertexai.Make} of. *)
module Runner :
  Gcloud_vertexai.RUNNER
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t

val stream :
  ?system:string ->
  ?config:Gcloud_vertexai.Api.Generation_config.t ->
  ?tools:Gcloud_vertexai.Api.Tool.t list ->
  ?tool_config:Gcloud_vertexai.Api.Tool_config.t ->
  ?safety:Gcloud_vertexai.Api.Safety_setting.t list ->
  ?timeout:float ->
  client ->
  Gcloud_vertexai.model ->
  Gcloud_vertexai.Api.Content.t list ->
  (Gcloud_vertexai.Response.t Lwt_stream.t -> 'a Lwt.t) ->
  'a Lwt.t
(** [stream client model contents f]: {!with_stream}, the chunks as a
    stream, each read from the transfer when [f] asks for it; reading it
    fails with the error that ends the transfer, and every read after it
    fails with the same error (the stream is not closed: a consumer that
    catches the failure does not take what follows for the end). The
    transfer is released when [f]'s promise is determined (or cancelled):
    read the stream in [f]. A read must come within [timeout] of the
    previous one ({!with_stream}). *)

val chat_stream :
  ?timeout:float ->
  client ->
  Gcloud_vertexai.Chat.t ->
  Gcloud_vertexai.Api.Part.t list ->
  (Gcloud_vertexai.Response.t Lwt_stream.t -> 'a Lwt.t) ->
  'a Lwt.t
(** {!send_stream} as {!stream}: the turns are added when [f]'s promise is
    determined (or cancelled) if the chunk with the finish reason, or the
    stream's end, was read, and no read failed. *)
