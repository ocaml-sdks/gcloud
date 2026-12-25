# Vertex AI (Gemini)

`gcloud-services.vertexai` (`Gcloud_vertexai`): Gemini models on Vertex
AI: generation, streaming, conversations, function calling, JSON mode,
token counts and embeddings. A functor (`Gcloud_vertexai.Make`) with an
instance per runner: `Gcloud_vertexai_lwt`, `Gcloud_vertexai_eio`,
`Gcloud_vertexai_async` (`gcloud-services-{lwt,eio,async}.vertexai`). It
runs over the part of the `aiplatform:v1` binding it needs, generated
into the library: `Gcloud_vertexai.Api` (`gcloud-services.vertexai.api`).

## A first call

The project needs the Vertex AI API (`aiplatform.googleapis.com`)
enabled, a billing account, and the caller the right to use models
(`roles/aiplatform.user`, in Google's documentation). With application
default credentials and the Lwt instance:

<!-- example: vertexai.ml first -->
```ocaml
let* client = Gcloud_lwt.Client.default () in
let model = Gcloud_vertexai.model ~location:"eu" "gemini-3.1-flash-lite" in
let* r =
  Gcloud_vertexai_lwt.generate client model
    (Gcloud_vertexai.prompt "Name the three primary colours.")
in
print_endline (Gcloud_vertexai.Response.text r);
```

A model is a model id in a project and a location
(`Gcloud_vertexai.model`): the location defaults to `global`, the project
to the client's, the publisher to `google`; a full name
(`projects/P/locations/L/publishers/G/models/M`) gives them all. The
system instruction, the generation settings (`Api.Generation_config`:
`temperature`, `maxOutputTokens`, `thinkingConfig`, ...), tools and
safety settings are optional arguments; `Response` reads the answer:
`text` (the first candidate's text parts, thoughts left out), `thoughts`,
`function_calls`, `finish_reason`, `usage`, `blocked`.

<!-- example: vertexai.ml options -->
```ocaml
let config =
  Gcloud_vertexai.Api.Generation_config.make ~temperature:0.2
    ~max_output_tokens:200 ()
in
let* r =
  Gcloud_vertexai_lwt.generate ~system:"Answer in French." ~config client
    model
    (Gcloud_vertexai.prompt "What colour is the sky?")
in
(match Gcloud_vertexai.Response.usage r with
| Some u -> Printf.printf "%d tokens\n" u.total_token_count
| None -> ());
```

A prompt of several parts (`text`, `inline_data ~mime_type` for bytes
sent in base64, `file_data ~mime_type` for a `gs://` or public URL) is
`[user [part; part]]`; `prompt s` is `[user [text s]]`.

## Streaming

`streamGenerateContent` with `alt=sse`: each chunk of the answer is
decoded as soon as its event has arrived, and read when the program asks
for the next. Each runner has its stream type (Lwt streams, Eio
sequences, Async pipes), the functor a scoped `with_stream` (a `next`
function) and `fold_stream`, which every instance has too.

Lwt: the chunks as an `Lwt_stream.t`, inside a function; the transfer is
released when its promise is determined, read to the end or not, or
cancelled.

<!-- example: vertexai.ml lwt-stream -->
```ocaml
Gcloud_vertexai_lwt.stream client model
  (Gcloud_vertexai.prompt "Explain the tides in 150 words.") (fun chunks ->
    Lwt_stream.iter
      (fun r -> print_string (Gcloud_vertexai.Response.text r))
      chunks)
```

Eio: a `Seq.t`, forced in the fiber reading it; the transfer is released
when the function returns or raises (or the fiber is cancelled). The
sequence is memoised: it can be traversed again (`Seq.is_empty`, then
`Seq.iter`), and keeps the chunks it has read while it is reachable;
one fiber at a time forces it.

<!-- example: vertexai.ml eio-stream -->
```ocaml
Gcloud_vertexai_eio.stream client model
  (Gcloud_vertexai.prompt "Explain the tides in 150 words.")
  (Seq.iter (fun r -> print_string (Gcloud_vertexai.Response.text r)))
```

Async: a pipe of results, each chunk read from the transfer once the
reader has taken the previous one; an error ends it as its last element;
closing the pipe releases the transfer.

<!-- example: vertexai.ml async-stream -->
```ocaml
let chunks =
  Gcloud_vertexai_async.stream client model
    (Gcloud_vertexai.prompt "Explain the tides in 150 words.")
in
Pipe.iter_without_pushback chunks ~f:(function
  | Ok r -> print_string (Gcloud_vertexai.Response.text r)
  | Error e -> raise e)
```

With any runner, a fold:

<!-- example: vertexai.ml fold -->
```ocaml
Gcloud_vertexai_lwt.fold_stream client model
  (Gcloud_vertexai.prompt "Explain the tides in 150 words.")
  (fun n r ->
    print_string (Gcloud_vertexai.Response.text r);
    Lwt.return (n + 1))
  0
```

A stream is retried as `generate` is (below, "Errors and retries"), also
for an error event of the same codes, until its first chunk has arrived,
never after: a transfer broken after that fails with `Other`, the chunks
delivered staying delivered. An error the stream ends with (an event with
an `error` member, the HTTP status being 200 by then) is an `Api` error.
A failure is final: every later read fails the same way (the Lwt stream
is not closed, so that a reader who catches the error does not take the
end of the stream for the answer's). Each read waits at most the
generation's timeout (600 s by default, `?timeout`), the time the
program takes between two reads included: a reader slower than that
loses the transfer.
Measured live (`gemini-3.1-flash-lite` on `eu`, about 200 tokens): the first chunk after 0.5 s, the end after 1.05 to 1.3 s, in
9 or 10 chunks.

## Conversations

`Chat` keeps a conversation: the model, its settings, and the history,
which `send` extends with the user's turn and the model's once the answer
has come (not after a failure, nor for a blocked prompt). `send_stream`
(the instances' `chat_stream`) streams the answer and adds the two turns
once the reader has had the chunk with the finish reason (or the end of
the stream) and stops, whatever stops it (its function returning or
raising, a cancellation, the Async pipe closed); a reader stopping
before, or reading past a failure, adds nothing.

<!-- example: vertexai.ml chat -->
```ocaml
let chat = Gcloud_vertexai.Chat.create ~system:"Be brief." model in
let* _ =
  Gcloud_vertexai_lwt.send client chat
    [ Gcloud_vertexai.text "My name is Ada." ]
in
let* () =
  Gcloud_vertexai_lwt.chat_stream client chat
    [ Gcloud_vertexai.text "Explain the tides." ]
    (Lwt_stream.iter (fun r ->
         print_string (Gcloud_vertexai.Response.text r)))
in
let* r =
  Gcloud_vertexai_lwt.send client chat
    [ Gcloud_vertexai.text "What is my name?" ]
in
print_endline (Gcloud_vertexai.Response.text r);
```

The model's turns are kept as the JSON received, and sent back as they
are: Gemini wants its `thoughtSignature`s back unchanged, and a kind of
part the generated decoder does not know would otherwise be dropped.
`Turn.content` decodes a turn, `Turn.to_json` and `Turn.of_json` save
and restore one (strings byte for byte, members in order; numbers as
`float`s):

<!-- example: vertexai.ml save -->
```ocaml
let saved =
  List.map Gcloud_vertexai.Turn.to_json (Gcloud_vertexai.Chat.history chat)
in
let history =
  List.map
    (fun j ->
      match Gcloud_vertexai.Turn.of_json j with
      | Ok t -> t
      | Error e -> failwith e)
    saved
in
let chat = Gcloud_vertexai.Chat.create ~system:"Be brief." ~history model in
```

One exchange at a time per conversation: a second `send` while one is in
flight (a `send_stream`, or a whole `send_with_functions`, handlers
included) fails with `Invalid_argument`. The conversation is released
however the exchange ends, cancellation included; with Async, closing
`chat_stream`'s pipe releases it a little later (the transfer is closed
first): `chat_stream'` also returns a deferred determined once it is
released. A `Chat.t` is mutable: use it from one domain at a time.

## Function calling

`send_with_functions` sends a turn, then, while the model calls
functions, runs the handler of each call (by its name, in the order of
the calls) and sends the answers back in one turn, at most `max_rounds`
(10) times; it returns the answer without calls, or the last response
after the last round (its calls are then pending: `Chat.pending_calls`).

<!-- example: vertexai.ml functions -->
```ocaml
let module Api = Gcloud_vertexai.Api in
let weather =
  Api.Function_declaration.make ~name:"get_weather"
    ~description:"The current weather in a city."
    ~parameters:
      (Api.Schema.make ~type_:OBJECT
         ~properties:
           (Gcloud_runtime.String_map.singleton "city"
              (Api.Schema.make ~type_:STRING ()))
         ~required:[ "city" ] ())
    ()
in
let chat =
  Gcloud_vertexai.Chat.create
    ~tools:[ Gcloud_vertexai.function_tool [ weather ] ]
    model
in
let get_weather (call : Api.Function_call.t) =
  match
    Option.bind call.args (Gcloud_runtime.String_map.find_opt "city")
  with
  | Some (Jsont.String (city, _)) ->
      Lwt.return
        (Ok
           (Gcloud_runtime.String_map.singleton "output"
              (Jsont.Json.string (city ^ ": 21 °C, clear"))))
  | _ -> Lwt.return (Error "no city given")
in
let* r =
  Gcloud_vertexai_lwt.send_with_functions client chat
    [ ("get_weather", get_weather) ]
    [ Gcloud_vertexai.text "What is the weather in Lyon?" ]
in
print_endline (Gcloud_vertexai.Response.text r);
```

- A handler's `Ok m` is the function's result, sent as
  `functionResponse.response` (by Google's convention `output` for a
  result); `Error msg` is sent as `{"error": msg}`, for the model to
  deal with.
- A call of a function without a handler is answered `{"error":
  "unknown function: NAME"}`; a function declared in the conversation's
  tools without a handler is an `Invalid_argument` before any request.
- An exception a handler raises (or a failed request, or a cancellation)
  ends the call: the history then ends with the model's calls,
  unanswered, and the answers already computed are kept in the
  conversation (not in its history). `send_with_functions client chat
  handlers []` sends the answers kept, runs the handlers of the calls
  without one, and goes on. A handler runs twice for the same call only
  if it did not return the first time (it raised, or was cancelled), or
  if the conversation was restored from its saved history; a `send` of
  other parts drops the answers kept.
- The turn of answers is added to the history once the server has
  accepted it, even if the model's reply has no parts (a safety stop,
  `MAX_TOKENS` spent thinking): the response then has no text and no
  calls (`Response.finish_reason` says why), `Chat.pending_calls` is
  empty, and the next turn follows the answers.
- Handlers run one after the other, not concurrently; a call's `id`, when
  the model gives one, is repeated in its answer.

## JSON mode

`json_config` sets `responseMimeType` to `application/json` and, if
given, the schema the answer follows (`Api.Schema`, OpenAPI's subset);
the answer is the response's text:

<!-- example: vertexai.ml json -->
```ocaml
let module Api = Gcloud_vertexai.Api in
let schema =
  Api.Schema.make ~type_:OBJECT
    ~properties:
      Gcloud_runtime.String_map.(
        empty
        |> add "name" (Api.Schema.make ~type_:STRING ())
        |> add "year" (Api.Schema.make ~type_:INTEGER ()))
    ~required:[ "name"; "year" ] ()
in
let* r =
  Gcloud_vertexai_lwt.generate
    ~config:(Gcloud_vertexai.json_config ~schema ())
    client model
    (Gcloud_vertexai.prompt "Who first walked on the Moon, and when?")
in
let answer =
  Jsont_bytesrw.decode_string Jsont.json (Gcloud_vertexai.Response.text r)
in
```

## Tokens

`count_tokens` counts a request's tokens (`countTokens`: not billed);
`Response.usage` gives a response's (in a stream, the last chunk's).

## Embeddings

Two methods, for two families of models:

- `embed`: one text, by `embedContent`, for the Gemini embedding models
  (`gemini-embedding-001`; `text-embedding-005` refuses it with 400);
- `embed_texts`: several texts in one request, by `predict` with the
  instances and predictions Google documents for its text embedding
  models (`text-embedding-005`, `text-multilingual-embedding-002`);
  `gemini-embedding-001` answered two texts in one request too, though
  Google documents one per request for it.

Both take the task (`Retrieval_query`, `Retrieval_document`, ...), a
document's title, the number of values (`dimensions`) and whether a text
too long is truncated (`auto_truncate`, the model's default `true`).

<!-- example: vertexai.ml embed -->
```ocaml
let gemini =
  Gcloud_vertexai.model ~location:"europe-west1" "gemini-embedding-001"
in
let* e =
  Gcloud_vertexai_lwt.embed ~task:Retrieval_query ~dimensions:256 client
    gemini "How do tides work?"
in
Printf.printf "%d values\n" (Array.length e.values);
let text =
  Gcloud_vertexai.model ~location:"europe-west1" "text-embedding-005"
in
let* l =
  Gcloud_vertexai_lwt.embed_texts ~task:Retrieval_document client text
    [ "The Moon pulls the oceans."; "The Sun does too, less." ]
in
```

## Locations and endpoints

Requests go to the model's location's endpoint: `global` to
`aiplatform.googleapis.com`, the multi-regions `eu` and `us` to
`aiplatform.{eu,us}.rep.googleapis.com`, a region `L` to
`L-aiplatform.googleapis.com`. The runners do it for every request of
`Api` naming a location, whatever the client's `~location`
(`Gcloud_runtime.Endpoint.resolve`); a client's `~base_url` still
replaces it. A region the API's document does not list yet (a name of
the form `europe-west12`) goes to `L-aiplatform.googleapis.com` too;
any other location (an unknown multi-region such as `asia`, a typo such
as `Europe-west1`) is refused by `Gcloud_vertexai.model` with
`Invalid_argument`, before any request.

Which models a project may call where depends on Google and on the
project. What a test project in the EEA, with an individual paid billing
account, got in December 2026:

| Model | `global` | `eu` | `europe-west1` |
|---|---|---|---|
| `gemini-3.1-flash-lite` | generates | generates | 404 |
| `gemini-2.5-flash`, `gemini-2.5-flash-lite` | 404 | not tried | 404 |
| `gemini-embedding-001` | 404 | 404 | `embedContent`, `predict` |
| `text-embedding-005` | 404 | 404 | `predict` |

A 404 ("... not found or your project does not have access to it") is
the model not served there, to this project, not a wrong endpoint.

## Errors and retries

Failures are `Gcloud_runtime.Error`, in the runner's I/O: `Api` for
Google's errors (400 `INVALID_ARGUMENT` for a request out of range, 404
for a model not served, 429 `RESOURCE_EXHAUSTED`, 503 `UNAVAILABLE` when
the model is overloaded), `Other` for transport and decoding. A blocked
prompt is not an error: the response says so (`Response.blocked`), and a
candidate stopped by the safety filters has `finish_reason` `SAFETY`.

A generation (`generate`, the streams, the conversations' sends) is
billed once the model has run, and may have run when the request fails
on the way back. It is sent again (with the client's policy: its delays,
the server's `Retry-After` or `RetryInfo`, at most `max_retries` times,
and, if the policy has a `max_elapsed`, only when the delay ends within
it, counted from the first attempt) only when the server answered that
it did not do the work: 429 `RESOURCE_EXHAUSTED`, a 403 whose reason is
a rate limit's, 503 `UNAVAILABLE`, 408; or when the request never left
the machine (`Other (Not_sent _)`: its connection refused, for example,
as httpc, the runners' default HTTP client, tells; the libcurl, cohttp
and `fetch` backends cannot, and give a transport error). It is not sent
again after a transport error or a timeout (`Transport`), nor a 500, 502
or 504: the
program decides
(and may be billed for each attempt). `count_tokens` and the embeddings
change nothing and are retried as idempotent requests (408, 429, 5xx,
transport errors, timeouts).

Timeouts: a generation waits at most 600 s (`?timeout`, whatever the
client's timeout) for its whole answer (`generate`, `send`: Gemini
answers once it has generated it), or for a stream's headers, then for
each chunk (above); with a policy's `max_elapsed`, an attempt's timeout
is cut to what is left of it when the attempt starts (for a stream, the
wait for each chunk too). Nothing bounds a whole stream that keeps
moving. `count_tokens` and the embeddings take the client's timeout
(60 s by default; `Client.with_ ~timeout` for another). A timeout is `Other (Transport "timed
out after ...")`; one that ran out before the request left the machine
(while connecting, for example) is `Other (Not_sent _)` with httpc, the
runners' default HTTP client, and a generation is then sent again; the
libcurl, cohttp and `fetch` backends give a transport error.

**403 `PERMISSION_DENIED`, "Access requires an eligible paid billing
account in a supported region, subject to our terms and policies"**: it
is not retried (no 403 is, but a rate limit's): it is a permission
error, and retrying it would hide a project that cannot call models. A
project whose billing account has just become a paid one may get it on
some calls for a while; a program that sees it on a project known to be
set up may retry it itself, after a few seconds.

## Limits

- Vertex AI only: the Gemini Developer API (`generativelanguage`, with
  API keys) has the same JSON, and the layer builds its requests at that
  level, but no backend for it is written.
- Not covered: tuning, batch prediction, context caches, files,
  endpoints and deployed models, Imagen and Veo, the Live API.
  `computeTokens`, `publishers.models.get` and the request members the
  layer does not take (labels, cached contents) are in `Api` (below);
  the rest of Vertex AI needs the whole `aiplatform:v1` binding
  ([Generating other APIs](../generating.md)).
- `Response.text` and the conversations read the first candidate
  (`candidateCount` above 1: the response's `candidates`).
- Numbers in a model's turn are kept as `float`s: an integer beyond 2^53
  in a function call's arguments would not come back exact.
- An event of a stream is at most 16 MiB (a longer one fails the stream
  with `Other`); Gemini's are a few KiB, an image's some MiB. Decoding
  one takes about six times its size at its peak: 93 MiB of heap for an
  event of 15 MiB of text (OCaml 5.4).
- Checked live: `gemini-3.1-flash-lite` (generation, streaming, chat,
  function calling, JSON mode, token counts), `gemini-embedding-001` and
  `text-embedding-005`, with Lwt, Eio and Async. Thoughts
  (`thinkingConfig.includeThoughts`), safety blocks, an error in the
  middle of a stream and media parts were checked against a fake only.

## The generated layer

`Gcloud_vertexai.Api` has the methods the layer uses
(`publishers.models.{generateContent, streamGenerateContent, countTokens,
computeTokens, embedContent, predict}`, in a project and location or
without, and `publishers.models.get`) and their types; they run with the
same client. `resolve` gives a model's resource name:

<!-- example: vertexai.ml generated -->
```ocaml
let module Api = Gcloud_vertexai.Api in
let* endpoint = Gcloud_vertexai_lwt.resolve client model in
let* t =
  Gcloud_lwt.run client
    (Api.Projects.Locations.Publishers.Models.compute_tokens ~endpoint
       ~body:
         (Api.Compute_tokens_request.make ~model:endpoint
            ~contents:(Gcloud_vertexai.prompt "Hello, world")
            ())
       ())
in
```
