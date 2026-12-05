(** Vertex AI: Gemini models (Google's publisher models), over a subset of
    the generated [aiplatform:v1] binding ({!Gcloud_vertexai_api}).

    Instances: [Gcloud_vertexai_lwt], [Gcloud_vertexai_eio],
    [Gcloud_vertexai_async] ({!Make} applied to a runner, with each
    runner's streams). Failures are {!Gcloud_runtime.exception-Error}, in
    the runner's I/O; a call given an invalid name fails with
    [Invalid_argument] before any request.

    {b Models.} A {!type-model} is a model id ([gemini-3.1-flash-lite]) in
    a project and a location. Its requests go to the location's endpoint:
    [global] to [aiplatform.googleapis.com], the multi-regions [eu] and
    [us] to [aiplatform.{eu,us}.rep.googleapis.com], a region [L] to
    [L-aiplatform.googleapis.com] (the runners do it for every request of
    {!Api} naming a location: {!Gcloud_runtime.Endpoint.resolve}). Which
    models a project may use where varies: in December 2026, the newest
    Gemini models were served on [global], [eu] and [us] only, and the
    embedding models on regions only (the guide's table).

    {b Retries.} {!S.generate}, {!S.count_tokens} and the embeddings are
    retried as idempotent requests (408, 429, 5xx, transport errors: with
    the client's policy): they change nothing, and Gemini's [503
    UNAVAILABLE] (overloaded) passes; a retried generation may be billed
    twice. A stream is retried likewise until its first chunk has been
    delivered, never after. A [403 PERMISSION_DENIED] is never retried
    (projects whose billing account was just made a paid one get "Access
    requires an eligible paid billing account" on some calls for a while).

    {b History.} The generated decoder drops what it does not know (a new
    kind of part), and Gemini wants some parts sent back unchanged (a
    [thoughtSignature]): a conversation ({!Chat}) keeps the model's turns
    as the JSON received ({!Turn}), and sends them back as they are.

    {b Generated layer.} Anything else of these methods (labels, cached
    contents, [computeTokens], [publishers.models.get]) is in {!Api}, run
    with the same client and the runner's [run]; {!S.resolve} gives a
    model's resource name. Other parts of Vertex AI (tuning, batch
    prediction, endpoints, caches) are not covered: generate the whole
    [aiplatform:v1] binding ([doc/generating.md]). *)

module Api = Gcloud_vertexai_api
(** The generated subset: [publishers.models.{generateContent,
    streamGenerateContent, countTokens, computeTokens, embedContent,
    predict}] in a project and location, the same without them (with an
    API key), and [publishers.models.get]; their schemas. *)

(** {1 Models} *)

type model
(** A publisher model in a location. *)

val model :
  ?project:string -> ?location:string -> ?publisher:string -> string -> model
(** [model "gemini-3.1-flash-lite"]: [location] defaults to [global],
    [publisher] to [google], [project] to the client's
    ({!RUNNER.default_project}). A full name
    ([projects/P/locations/L/publishers/G/models/M]) gives all four (the
    optional arguments are then ignored), and [publishers/G/models/M] the
    publisher and the id. Raises [Invalid_argument] if an id is empty, has
    a [/] or is [.] or [..]. *)

val model_id : model -> string
val location : model -> string

val model_name : project:string -> model -> string
(** [projects/P/locations/L/publishers/G/models/M] (the model's project,
    if it has one, rather than [project]). *)

val endpoint : model -> string
(** The root URL the runners send the model's requests to (a client's
    [base_url] still replaces it). *)

(** {1 Requests} *)

val text : string -> Api.Part.t

val inline_data : mime_type:string -> string -> Api.Part.t
(** Bytes (an image, a PDF, audio), sent in base64. *)

val file_data : mime_type:string -> string -> Api.Part.t
(** A file by URI ([gs://bucket/object], a public URL). *)

val function_response :
  ?id:string ->
  name:string ->
  Jsont.json Gcloud_runtime.String_map.t ->
  Api.Part.t
(** The answer to a function call ({!Response.function_calls}): its
    [name], its [id] if it had one, and the result (Google's convention:
    [output] for a result, [error] for a failure). *)

val user : Api.Part.t list -> Api.Content.t
(** A user turn. *)

val prompt : string -> Api.Content.t list
(** [[user [text s]]]: a one-turn conversation. *)

val function_tool : Api.Function_declaration.t list -> Api.Tool.t
(** A tool of functions ([Api.Function_declaration.make ~name ~description
    ~parameters ()]: [parameters] an {!Api.Schema.t} of type [OBJECT]). *)

val json_config :
  ?schema:Api.Schema.t ->
  ?config:Api.Generation_config.t ->
  unit ->
  Api.Generation_config.t
(** JSON mode: [config] (default: none) with [responseMimeType]
    [application/json] and, if given, the schema the answer follows. *)

(** {1 Responses} *)

module Response : sig
  type t = Api.Generate_content_response.t
  (** A response, or a chunk of a stream (a part of the answer). *)

  val text : t -> string
  (** The text parts of the first candidate, joined (thoughts left out);
      [""] if there is none (a blocked prompt, a function call). *)

  val thoughts : t -> string
  (** The thought summaries, if asked ([thinkingConfig.includeThoughts]). *)

  val function_calls : t -> Api.Function_call.t list
  (** The first candidate's function calls, in order. *)

  val finish_reason : t -> Api.Candidate_finish_reason.t option
  (** Why the first candidate ended ([STOP], [MAX_TOKENS], [SAFETY],
      ...); [None] without a candidate, or in a stream's chunks but the
      last. *)

  val usage : t -> Api.Generate_content_response_usage_metadata.t option
  (** Token counts (in a stream, the last chunk's). *)

  val blocked :
    t ->
    (Api.Generate_content_response_prompt_feedback_block_reason.t * string)
    option
  (** The reason and message if the prompt was blocked (then there is no
      candidate). Not an error: the response is returned. *)
end

(** {1 Conversations} *)

(** A turn of a conversation, as sent: a user turn, made from the
    generated types, or a model's turn, as received (its JSON, kept as it
    was decoded by [Jsont]: strings byte for byte, members in order;
    numbers as [float]s). *)
module Turn : sig
  type t

  val user : Api.Part.t list -> t
  val of_content : Api.Content.t -> t

  val role : t -> string
  (** [user] or [model]. *)

  val content : t -> Api.Content.t
  (** The turn decoded: a part of an unknown kind reads as [data = None];
      [Invalid_argument] if it does not decode. *)

  val text : t -> string
  val to_json : t -> Jsont.json

  val of_json : Jsont.json -> (t, string) result
  (** A turn saved with {!to_json}: an object with [parts]. *)
end

(** A conversation: a model, its settings, and the history, which a
    {!S.send} extends. *)
module Chat : sig
  type t

  val create :
    ?system:string ->
    ?config:Api.Generation_config.t ->
    ?tools:Api.Tool.t list ->
    ?tool_config:Api.Tool_config.t ->
    ?safety:Api.Safety_setting.t list ->
    ?history:Turn.t list ->
    model ->
    t
  (** A conversation with [model], the settings sent with each turn (as
      {!S.generate}'s), and [history] (default none: a new one). *)

  val history : t -> Turn.t list
  (** The turns so far, oldest first. *)

  val model : t -> model

  val pending_calls : t -> Api.Function_call.t list
  (** The function calls of the last turn, if it is the model's: they
      await answers ({!S.send_with_functions} with no parts, or
      {!S.send} of {!function_response}s). *)
end

(** {1 Embeddings} *)

type embedding = {
  values : float array;
  truncated : bool;  (** The input was longer than the model takes. *)
  token_count : int option;  (** The input's tokens, if given. *)
}

type task =
  | Retrieval_query
  | Retrieval_document
  | Semantic_similarity
  | Classification
  | Clustering
  | Question_answering
  | Fact_verification
  | Code_retrieval_query  (** What the embedding is for ([taskType]). *)

(** {1 Runners} *)

(** What the layer needs from a runner: [Gcloud_lwt.Runner] and the like,
    the client's default project and its retry policy. *)
module type RUNNER = sig
  include Gcloud_runtime.RUNNER

  val default_project : client -> string option io
  (** The project of models given without one: the instances give the
      client's ([Gcloud_lwt.Client.project] and the like). *)

  val retry_policy : client -> Openapi_runner.Retry.t
  (** The client's ([Gcloud_lwt.Client.retry_policy] and the like), for
      the streams' retries before their first chunk. *)
end

module type S = sig
  type 'a io
  type client

  (** {1 Generation} *)

  val generate :
    ?system:string ->
    ?config:Api.Generation_config.t ->
    ?tools:Api.Tool.t list ->
    ?tool_config:Api.Tool_config.t ->
    ?safety:Api.Safety_setting.t list ->
    client ->
    model ->
    Api.Content.t list ->
    Response.t io
  (** [generate client model (prompt "...")]: the model's answer to the
      conversation, with a system instruction, generation settings
      ([temperature], [maxOutputTokens], JSON mode: {!Gcloud_vertexai.json_config}, ...),
      tools and safety settings. A blocked prompt is a response
      ({!Gcloud_vertexai.Response.blocked}), not an error. *)

  val with_stream :
    ?system:string ->
    ?config:Api.Generation_config.t ->
    ?tools:Api.Tool.t list ->
    ?tool_config:Api.Tool_config.t ->
    ?safety:Api.Safety_setting.t list ->
    client ->
    model ->
    Api.Content.t list ->
    ((unit -> Response.t option io) -> 'a io) ->
    'a io
  (** [with_stream client model contents f]: the answer as it is
      generated ([streamGenerateContent] with [alt=sse]): [f next], each
      [next ()] giving the next chunk as soon as it has arrived, [None]
      at the end. The transfer is released when [f]'s result is
      determined, the stream read to the end or not (to stop early,
      return), and if [f] fails or is cancelled. [next] fails with
      {!Gcloud_runtime.exception-Error}: [Api] for an error the stream
      ends with (an event with an [error] member, answered 200), [Other]
      for a transfer broken off or an undecodable event; it must not be
      called after [f]'s result is determined. Retried before the first
      chunk ([f] is called once it has arrived), never after. *)

  val fold_stream :
    ?system:string ->
    ?config:Api.Generation_config.t ->
    ?tools:Api.Tool.t list ->
    ?tool_config:Api.Tool_config.t ->
    ?safety:Api.Safety_setting.t list ->
    client ->
    model ->
    Api.Content.t list ->
    ('acc -> Response.t -> 'acc io) ->
    'acc ->
    'acc io
  (** The chunks of {!with_stream}, folded as they come. *)

  val count_tokens :
    ?system:string ->
    ?tools:Api.Tool.t list ->
    client ->
    model ->
    Api.Content.t list ->
    Api.Count_tokens_response.t io
  (** The tokens of a request ([total_tokens]; free, not billed). *)

  (** {1 Conversations} *)

  val send : client -> Chat.t -> Api.Part.t list -> Response.t io
  (** [send client chat parts]: a user turn of [parts] and the model's
      answer, both added to the history once the answer has come, if it
      has a content (not after a failure, nor for a blocked prompt). The
      model's turn is kept as received. One send at a time per
      conversation: another fails with [Invalid_argument]. *)

  val send_stream :
    client ->
    Chat.t ->
    Api.Part.t list ->
    ((unit -> Response.t option io) -> 'a io) ->
    'a io
  (** {!send}, streamed as {!with_stream}: the turns are added once the
      stream has been read to its end (the model's turn: the parts of
      every chunk, as received, in order). *)

  type handler =
    Api.Function_call.t ->
    (Jsont.json Gcloud_runtime.String_map.t, string) result io
  (** A function's implementation: [Ok] its result ([output] by Google's
      convention, or any object), [Error] a message, which the model gets
      as [{"error": message}]. An exception it raises is not caught: it
      ends {!send_with_functions} (the history then ends with the calls
      unanswered, {!Gcloud_vertexai.Chat.pending_calls}). *)

  val send_with_functions :
    ?max_rounds:int ->
    client ->
    Chat.t ->
    (string * handler) list ->
    Api.Part.t list ->
    Response.t io
  (** [send_with_functions client chat handlers parts]: {!send}, then, while
      the model calls functions, their answers (each call by its [name],
      in order; its [id] repeated), until it answers without calls or
      after [max_rounds] (default 10) rounds of answers: then the last
      response, whose calls are pending. A call of a function without
      handler is answered [{"error": "unknown function: NAME"}]. With no
      [parts], the pending calls of the history are answered first. The
      conversation is held throughout, handlers included: a {!send} of it
      meanwhile fails with [Invalid_argument].
      Raises [Invalid_argument] if a function declared in the
      conversation's tools has no handler, or if there is nothing to
      send. *)

  (** {1 Embeddings} *)

  val embed :
    ?task:task ->
    ?title:string ->
    ?dimensions:int ->
    ?auto_truncate:bool ->
    client ->
    model ->
    string ->
    embedding io
  (** The embedding of a text ([embedContent]: the Gemini embedding models,
      [gemini-embedding-001]; several texts: {!embed_texts}). [title]: a document's
      ([Retrieval_document]); [dimensions]: fewer values than the model's
      (truncated); [auto_truncate] (the model's default: [true]): [false]
      makes a text too long an error. *)

  val embed_texts :
    ?task:task ->
    ?title:string ->
    ?dimensions:int ->
    ?auto_truncate:bool ->
    client ->
    model ->
    string list ->
    embedding list io
  (** The embeddings of texts, in order, in one request ([predict], with
      the instances and predictions Google documents for its text
      embedding models: [text-embedding-005],
      [text-multilingual-embedding-002]). [gemini-embedding-001] answered
      two texts in one request too (December 2026), though Google
      documents one per request for it: how many a request may carry is
      the model's limit, not checked here. A prediction of another shape fails with
      [Other (Unexpected _)]. *)

  (** {1 The generated layer} *)

  val resolve : client -> model -> string io
  (** The model's resource name ({!Gcloud_vertexai.model_name} with the client's project if
      it has none). Fails with [Invalid_argument] if no project is given or
      known. *)
end

module Make (R : RUNNER) :
  S with type 'a io = 'a R.io and type client = R.client
