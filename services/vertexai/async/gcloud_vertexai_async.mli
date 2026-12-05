(** Vertex AI with Async ({!Gcloud_vertexai}): e.g.
    [Gcloud_vertexai_async.generate client model (Gcloud_vertexai.prompt "...")].
    Failures raise {!Gcloud_runtime.exception-Error} to the current
    monitor; pipes carry them as their last element. Async has no
    cancellation: closing a stream's pipe releases its transfer. *)

include
  Gcloud_vertexai.S
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t

(** The runner this is {!Gcloud_vertexai.Make} of. *)
module Runner :
  Gcloud_vertexai.RUNNER
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t

val stream :
  ?system:string ->
  ?config:Gcloud_vertexai.Api.Generation_config.t ->
  ?tools:Gcloud_vertexai.Api.Tool.t list ->
  ?tool_config:Gcloud_vertexai.Api.Tool_config.t ->
  ?safety:Gcloud_vertexai.Api.Safety_setting.t list ->
  client ->
  Gcloud_vertexai.model ->
  Gcloud_vertexai.Api.Content.t list ->
  (Gcloud_vertexai.Response.t, exn) result Async_kernel.Pipe.Reader.t
(** {!with_stream} as a pipe: [Ok] chunks, each read from the transfer
    once the reader has taken the previous one, then [Error e] as the last
    element if the transfer fails. Closing the pipe releases the
    transfer. *)

val chat_stream :
  client ->
  Gcloud_vertexai.Chat.t ->
  Gcloud_vertexai.Api.Part.t list ->
  (Gcloud_vertexai.Response.t, exn) result Async_kernel.Pipe.Reader.t
(** {!send_stream} as {!stream}: the turns are added once the pipe has
    given its last chunk. *)
