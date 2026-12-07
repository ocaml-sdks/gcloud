(** Vertex AI with Eio ({!Gcloud_vertexai}), in direct style.

    For example, [Gcloud_vertexai_eio.generate client model (Gcloud_vertexai.prompt "...")].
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
  ?timeout:float ->
  client ->
  Gcloud_vertexai.model ->
  Gcloud_vertexai.Api.Content.t list ->
  (Gcloud_vertexai.Response.t Seq.t -> 'a) ->
  'a
(** [stream client model contents f]: {!with_stream}, the chunks as a
    sequence, each read from the transfer when it is first forced (in the
    fiber forcing it, which gets the exceptions); the transfer is released
    when [f] returns or raises: consume the sequence in [f], from one fibre
    at a time.

    The sequence is memoised ([Seq.memoize]): forced again, a node gives
    the same chunk, or raises the same exception, without reading again,
    so that [Seq.is_empty s] then [Seq.iter g s] sees every chunk. While
    [f] holds the sequence's head (or any node), the chunks from there
    are kept in memory (an answer's: some KiB of text, more with inline
    images); [Seq.iter], [Seq.fold_left] and the like hold nothing behind
    them. A node first forced after [f] has returned raises. A read must
    come within [timeout] of the previous one ({!with_stream}). *)

val chat_stream :
  ?timeout:float ->
  client ->
  Gcloud_vertexai.Chat.t ->
  Gcloud_vertexai.Api.Part.t list ->
  (Gcloud_vertexai.Response.t Seq.t -> 'a) ->
  'a
(** {!send_stream} as {!stream}: the turns are added when [f] returns,
    raises or is cancelled, if the chunk with the finish reason, or the
    end, was forced, and no node raised. *)
