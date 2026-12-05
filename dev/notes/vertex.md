# Vertex AI (Gemini): feasibility (2026-12-04, live part 2026-12-05)

**Superseded in part (2026-12-05)**: the layer exists
(`services-vertexai.md`, `doc/services/vertexai.md`). Section 5 (the
sketch), the open decisions and "Committed here" describe the state
before it; the measurements and findings stay valid.

PLAN Phase 4 lists Vertex AI (generation, streaming) as the last service
layer not started. This note is the experiment before one: the generated
`aiplatform:v1` binding, Gemini calls through it with the Lwt and Eio
runners, server streaming, the Gemini Developer API's binding, and a
sketch of the layer. Each item says whether it was **run** (live or
against a local fake) or **read** (code, documents).

Setup: a scratch dune workspace (the binding generated there, never
committed), this repository at `main` (10953ed) with openapi-gen a8b2fe4,
OCaml 5.4.0, dune 3.24.0. Live calls: the test project (`<test-project>`)
with application default credentials (user credentials with a quota
project), model calls only. The live part was completed on 2026-12-05
(section "Live, 2026-12-05"), once the project's billing account had been
made a paid one; where it contradicts the 2026-12-04 text, it wins.

## Summary

- The binding generates and builds without trouble (170,000 formatted
  lines, 18 s wall). The generation types are usable as they are: `Part`
  is a record whose `data` is a variant (`Text`, `Inline_data`,
  `Function_call`, ...), the enums have `Other of string`, `Struct` is
  `Jsont.json String_map.t`, bytes are decoded strings.
- Live (2026-12-05), with Lwt, Eio and Async, everything a first layer
  needs works: generation, a system instruction, multi-turn, JSON mode,
  a function-calling round trip, a 400, `countTokens`, embeddings, and
  `streamGenerateContent` with and without `alt=sse`. Every response
  decoded, and re-encoding it gave back the same JSON (no member dropped
  or changed).
- **Refusals:** on 2026-12-04, before the billing account was made a paid
  one, generation was refused with 403 `PERMISSION_DENIED` "Access
  requires an eligible paid billing account in a supported region, subject
  to our terms and policies" (no details), at first now and then, then
  always. After the upgrade (Individual account, France) it was still
  refused for a while (two calls, 5 minutes apart), then allowed, with
  three random refusals of the same 403 in 25 calls. A layer should not
  retry it (it is a permission error), but its documentation should say
  that new or just-upgraded accounts get it for a while.
- Streaming: without `alt=sse` the answer is one JSON array whose
  elements arrive one per chunk as they are generated; with `alt=sse`,
  one `data: {...}\r\n\r\n` event per chunk. The same timing either way
  (first element at 0.4 to 0.7 s, the end at 1.7 to 2.0 s for 240
  tokens). The generated operation, with the `"streaming"` annotation,
  decodes the array live as a list, read whole.
- Incremental streaming needs a body hook in gcloud's runners. openapi-gen
  already has it (`Client.download` in each runner); what is missing is
  exporting the `with_body` that each of gcloud's three runners builds on
  it for media. With it, a JSON-array splitter (about 40 lines) and
  openapi-gen's `Openapi_runtime.Sse` both gave elements as they came,
  live with Lwt, Eio and Async. Recommendation: SSE (section 3).
- The Gemini Developer API (`generativelanguage`) has the same JSON model.
  Its generated OCaml types differ: no annotations, so every member is an
  option and there are no unions.
- Packaging: a binding of only the methods a layer needs is 14,800 lines
  and 6.4 MB of build artifacts, against 170,000 lines and 75 MB for the
  whole API. `gcloud-gen` has no way to generate such a subset; pruning
  the Discovery document first works.

## Live, 2026-12-05 (run)

Model `gemini-3.1-flash-lite` on `eu` (`aiplatform.eu.rep.googleapis.com`)
unless said; 28 requests in all, about 1,700 tokens (the two long
answers 266 tokens each, per runner and framing: 4 of them).

**What a project in the EEA with an individual paid account got:**

| Model | `global` | `eu` / `us` (`rep`) | `europe-west1`, `us-central1` (`L-aiplatform`) |
|---|---|---|---|
| `gemini-3.1-flash-lite` (GA) | generates (12-04) | generates | 404 "not found or your project does not have access to it" |
| `gemini-2.5-flash-lite`, `gemini-2.5-flash` | 404 (12-04) | not tried | 404 (`europe-west1`, also after the upgrade) |
| `gemini-4-carbon` | `get`: GA (not called) | not tried | not tried |
| `gemini-embedding-001` (`embedContent`) | 404 (12-04) | 404 | `europe-west1`: works (after one 403) |
| `text-embedding-005` (`predict`) | 404 (12-04) | 404 (12-04) | `europe-west1`: works; through the global host too |

So the newest Gemini models are served on `global` and the multi-regions
only, the 2.5 models not at all to this project, and the embedding
models on single regions only.

**Generation** (each decoded, round trip identical):

- Eio and Async: the text prompt ("Red, yellow, blue", 13 tokens).
- Multi-turn (Lwt): turn 1 "7", then turn 2 sent with the model's
  `Content` as decoded (its `thoughtSignature` re-encoded from bytes):
  "14", 28 tokens.
- Function calling (Lwt): the answer is a part `{"functionCall":
  {"name": "get_temperature", "args": {"city": "Lyon"}, "id":
  "call_..."}, "thoughtSignature": "..."}`, `finishReason: STOP`, no text.
  Sent back: the user turn, the model's `Content` unchanged, and a user
  turn with `Function_response (make ~name ~id ~response:{"celsius":17}
  ())`; the final text was "The temperature in Lyon right now is 17°C."
  (52 + 69 tokens). The function call carries an `id`, which the response
  repeats.
- A 400: `temperature` 9 gave `Api`, HTTP 400 `INVALID_ARGUMENT`, "Unable
  to submit request because it has a temperature value of 9 but the
  supported range is from 0 (inclusive) to 2.0001 (exclusive)...", no
  details.
- Embeddings:
  - `embedContent` on `gemini-embedding-001` (`europe-west1`): request
    `{"content": {"parts": [{"text": "a short sentence"}]}}`, response
    `{"embedding": {"values": [3072 floats]}, ...}`, decoded as
    `Embed_content_response` (`embedding.values : float list`);
  - `predict` on `text-embedding-005` (`europe-west1`): request
    `{"instances": [{"content": "a short sentence"}]}`, response
    `{"predictions": [{"embeddings": {"statistics": {"truncated": false,
    "token_count": 4}, "values": [768 floats]}}], ...}`: `Predict_response`
    with `predictions : Jsont.json list`, untyped;
  - `embedContent` on `text-embedding-005`: 400 "is not supported in the
    embedContent API".

**Single regions:** `L-aiplatform.googleapis.com` works
(`europe-west1-aiplatform.googleapis.com`: `embedContent` and `predict`,
0.22 s). The 404s for generation there are the model's availability, not
the host. The global host also served `predict` with a
`locations/europe-west1` path (0.86 s). Rule for the SDK: `global` on
`aiplatform.googleapis.com`; `eu` and `us` on
`aiplatform.{eu,us}.rep.googleapis.com` (what a client `~location`
does); a single region `L` on `L-aiplatform.googleapis.com`
(`Endpoint.at ~kind:Locational`; the documented host, and the fast one).

**Streaming, without `alt=sse`** (prompt: a story of about 200 words,
`maxOutputTokens` 400; 240 tokens in 12 elements):

- Lwt (curl, HTTP/2): the first element at 0.60 s, the last at 1.86 s,
  the end at 1.88 s; Eio (HTTP/1.1, chunked): 0.41 s, 1.66 s, 1.67 s;
  Async (a shorter answer, 110 tokens, 7 elements): 0.46 s and 0.64 s.
- Framing, one element per chunk: the first chunk is `[{\n  "candidates":
  ...\n}\n` (the `[` comes with the first element), each next one
  `,\r\n{\n ...\n}\n`, and the last chunk is `]` alone. Elements are
  indented JSON (2 spaces). `content-type: application/json;
  charset=UTF-8`. 5,972 bytes.
- The annotated generated operation (`stream_generate_content`, a list)
  decoded the array live: 7 responses, all at 0.78 s (Eio) and 0.81 s
  (Lwt), the whole time of the stream.

**Streaming, with `alt=sse`** (the same prompt):

- Lwt: first element 0.66 s, end 1.97 s; Eio: 0.42 s and 1.71 s.
- Framing: `content-type: text/event-stream`; each chunk is one event
  `data: {...}\r\n\r\n`, the JSON on one line (with spaces after `:`
  and `,`); no `event:`, `id:` or comment lines, no final marker (the
  stream ends after the last event). 4,570 bytes, a quarter less than the
  array. `Openapi_runtime.Sse.feed` cut every event, and the element's
  codec decoded each.

**The chunks** (both framings): `usageMetadata` is in every chunk, but
only `{"trafficType": "ON_DEMAND"}` until the last, which alone has the
token counts. The last chunk has `finishReason` and an empty text part
carrying the `thoughtSignature`. With `maxOutputTokens` 20 (SSE), the
last of 3 chunks has `finishReason: MAX_TOKENS` and the counts (16
candidate tokens). No safety block and no mid-stream error were provoked:
both are still unseen, and an error before the stream is a plain
`{"error": ...}` with `alt=sse`, `[{"error": ...}]` without.

## 1. The binding (run)

`gcloud-gen-fetch aiplatform v1 57da9a3e…` (the snapshot of `gen/spec`,
2026-12-01; the document's revision is 20261114 and its title "Agent
Platform API"), then `gcloud-gen --pages gen/pages.json --annotations
gen/annotations`.

- **Generator:** 2.1 s and 70 MB. It reports 1,956 schemas (1,507
  renamed), 224 resources, 1,159 methods, 0 skipped, 204 paginated (202
  resolved), 1,979 of 5,334 members plain, and 96 oneof unions (313
  members). Two warnings:
  `projects.locations.{memoryBanks,reasoningEngines}.memories.retrieve`,
  "pages unresolved: no pageToken parameter or request member". Their
  responses do have `nextPageToken`, but the request has no way to send it
  back, so they stay single calls.
- **Output:** 801 files. 122,964 lines before ocamlformat, 170,486 after.
  `doc/generating.md` says 190,000 lines, and `size.md` 119,265 unformatted
  on 2026-12-01; the generator now emits unions, hence a little more.
- **Build:** cold (dune cache off, runtime built first, `-j 4`,
  `.cma`/`.cmxa`/`.cmxs`) took 17.6 s wall and 65 s CPU (49 user, 16
  system). The largest compiler process used 125 MB, and the build's
  cgroup peaked at 342 MB (`memory.peak`, page cache included). The
  build artifacts plus formatted sources come to 75 MB (`.a` 20.5, `.cmxs`
  16.4, `.cmt` 14.3, `.cma` 7.6, `.cmti` 6.4, sources 7.1); `size.md`
  measured an install at 68 MB. A probe executable using generation,
  tokens, embeddings and `publishers.models.get` is 10 MB with Lwt and
  22 MB with Eio, so a program links only the schemas it uses.
- **Names:** the prefix goes. `GoogleCloudAiplatformV1GenerateContentRequest`
  becomes `Gcloud_aiplatform_v1.Generate_content_request`, defined in a
  shared unit (`Schemas_729fcddf`) and aliased in the main module. Enums
  are named after their schema and member:
  `Generate_content_response_prompt_feedback_block_reason`,
  `Candidate_finish_reason`, `Safety_setting_threshold`. The methods are
  `Projects.Locations.Publishers.Models.generate_content ~model ~body ()`,
  and the same for `stream_generate_content`, `count_tokens`,
  `embed_content`, `predict`, `compute_tokens`, and
  `Publishers.Models.get ~name`. The Discovery name of the publisher model
  argument varies: `model` for generation, `endpoint` for `countTokens`
  and `predict`.
- **Types** (read, then checked live and offline):
  - `Part.t`: `data : data option` with `Text of string |
    Inline_data of Blob.t | File_data of File_data.t | Function_call of
    Function_call.t | Function_response of Function_response.t |
    Executable_code | Code_execution_result`. Beside it are `thought :
    bool` and `thought_signature : string` (bytes), and the options
    `video_metadata`, `media_resolution`, `tool_call` and `tool_response`.
    `Part.make ~data:(Text "...") ()` reads well.
  - `Content.t = { parts; role : string }`: a plain `role` (`""` is left
    out of the JSON, so a system instruction carries no role).
  - `Tool.t`: `function_declarations` and the built-in tools, each an
    option (`google_search`, `code_execution`, `url_context`,
    `retrieval`, ...). These are not a union: in the proto they are
    separate fields.
  - `Generation_config.t`: 25 members. The numbers are options
    (`temperature : float option`, so `0.` is sent), `response_mime_type
    : string` is plain, `response_schema : Schema.t option` (recursive:
    `properties : t String_map.t`, `items : t option`, `type_ :
    Schema_type.t`), `response_json_schema : Jsont.json option`, and
    `thinking_config` (`thinking_budget`, `thinking_level`).
  - `Function_call.args` and `Function_response.response` are
    `Jsont.json String_map.t option` (proto `Struct`).
  - `Blob.data` holds the decoded bytes, sent in base64 (`"\x89PNG\r\n"`
    became `"iVBORw0K"`). `thoughtSignature`, also bytes, came back
    identical in base64 after decoding and re-encoding, in every live
    response.
  - `Candidate.finish_reason` is plain; a stream chunk without it reads as
    `FINISH_REASON_UNSPECIFIED`. `usage_metadata` (`prompt_token_count`,
    `candidates_token_count`, `thoughts_token_count`, `total_token_count`,
    the per-modality details, `traffic_type`) decoded live.

## 2. Non-streaming calls (run, live)

Live calls go through the generated operation with its response replaced
by raw JSON. The JSON was then decoded with the generated codec,
re-encoded, and compared recursively to the raw JSON.

- **Models:** `publishers.models.get` costs nothing and needs no project.
  It found `gemini-2.5-flash-lite`, `gemini-2.5-flash`,
  `gemini-3.1-flash-lite` (GA) and `gemini-3-flash-preview`, and gave 404
  for `gemini-3-flash`, `gemini-2.0-flash-lite`, `gemini-embedding-001` and
  `text-embedding-005`. Many of these models were not usable from this
  project:
  - `gemini-2.5-flash-lite` gave 404 "not found or your project does not
    have access to it" in `global`, `europe-west1` and `us-central1`, and
    `gemini-2.5-flash` the same in `europe-west1`, the only location tried
    for it;
  - `gemini-3.1-flash-lite` and `gemini-3-flash-preview` answered in
    `global`, `gemini-3.1-flash-lite` also in `eu` and `us`, but every
    single region (`europe-west1`, `europe-west4`, `us-central1`) gave
    404.
  
  Model used: `gemini-3.1-flash-lite`.
- **Endpoints:** the runtime's choice was checked offline (`Endpoint.resolve`
  and `at` on the generated operations), and each host live.

  | Location | Host | Runtime |
  |---|---|---|
  | `global` | `aiplatform.googleapis.com` | the operation's root URL, by default: works. `Endpoint.at ~kind:Locational "global"` raises `Invalid_argument` |
  | `eu`, `us` | `aiplatform.{eu,us}.rep.googleapis.com` (listed `Regional`) | a client with `~location:"eu"` goes there; works live. (`eu-aiplatform.googleapis.com`, listed `Locational` for `eu`, answers 404 in HTML) |
  | `europe-west1` and 47 others | `europe-west1-aiplatform.googleapis.com` (listed `Locational`) | only through `Endpoint.at ~kind:Locational`. A client with `~location:"europe-west1"` raises `Invalid_argument` (the API lists Regional endpoints only for `eu` and `us`). Without either, a `locations/europe-west1` path goes to the global host, which answered (`countTokens`: 200) |

  The runtime handles `global` and `eu`/`us`. Single regions, settled on
  2026-12-05: the `L-aiplatform` host works (embeddings); a layer calls
  `Endpoint.at ~kind:Locational` itself, or the runtime picks the host
  from the path for Vertex AI (Secret Manager's `by_name`, but
  `Locational`, with `global` on the root and the multi-regions on `rep`).
  That choice is an open decision.
- **Calls that succeeded live** (Lwt unless noted; on `global` and `eu`):
  - a text prompt: "Red, yellow, blue", 13 tokens;
  - a system instruction: the answer came in French as instructed;
  - the first turn of a multi-turn conversation;
  - JSON mode with `responseMimeType` and a `responseSchema` built from
    `Schema.make ~type_:OBJECT ~properties ~required`, which encoded
    cleanly with no empty or zero members: the answer was `{"name":
    "spider", "legs": 8}`;
  - `countTokens`, Lwt and Eio: `{"totalTokens":7,
    "totalBillableCharacters":28, "promptTokensDetails":[...]}`. An empty
    request answers `{}`, not 400;
  - `publishers.models.get`, Lwt and Eio.
  
  In every response, decoding and re-encoding gave back the same JSON:
  the generated types dropped or changed nothing in these responses.
- **Not checked live on 2026-12-04** (403), all checked on 2026-12-05
  (section "Live, 2026-12-05"):
  - the second turn (the model's `Content` sent back unchanged, with its
    `thoughtSignature`);
  - the function-calling round trip (the request encodes as the API
    documents: `tools[0].functionDeclarations[0].parameters` with
    `type`, `properties` and `required`);
  - an `invalid argument` 400 (the 403 comes before validation);
  - `generateContent` with Eio. Eio's `run` was checked live on
    `countTokens` and `get`; the generation request is the same operation.
  - **Embeddings:** `embedContent` exists in v1 (`Embed_content_request`
    with `content`, `task_type`, `output_dimensionality`; the response's
    `embedding.values : float list`). Every embedding model tried
    (`gemini-embedding-001` and `text-embedding-005`, through
    `embedContent` or `predict`, on `global` and `eu`) gave 404 "not found
    or your project does not have access to it".
- **Unknown values** (offline, synthetic responses):
  - an unknown `finishReason`, safety category or `trafficType` decodes
    as `Other "..."` and is encoded back unchanged;
  - an unknown member (`newCandidateMember`) is dropped without error;
  - **an unknown `Part` kind is dropped too**: the part reads as `data =
    None`, and the member is lost when the part is encoded again. Gemini
    adds part kinds often (thoughts, tool calls, media metadata). A chat
    layer that sends history back through the generated types would lose
    them, so it should keep the model's turns as raw JSON, or the
    generated codecs should keep unknown members (not an option in
    openapi-gen today).
- **Errors:**
  - a 404 (unknown model) decodes as `Api` with status `NOT_FOUND` and
    Google's message;
  - the billing refusal is 403 `PERMISSION_DENIED`, with no details, and
    is not retried (correct);
  - a prompt blocked for safety (`promptFeedback.blockReason: SAFETY`,
    synthetic) decodes with the reason, and with `candidates = []`. A
    layer should report it as an error. (The Python SDK does, from
    memory; not checked.)

**Usage:** 6 successful generations, 184 tokens in all (the longest
answer was 97 tokens). After the first refusals the probes retried a
403 up to twice, 3 s apart; that and the later attempts made about 90
HTTP requests in all, more than planned: model `get`s,
`countTokens` (free), and 404 and 403 refusals (no tokens).

## 3. Streaming

### (a) Without `alt=sse`: one JSON array

- **Live** (2026-12-05: see "Live, 2026-12-05" for the bytes, the
  timing and the annotated operation, which match what follows). On
  2026-12-04 only errors could be read. `streamGenerateContent`'s error
  body is `[{"error": {...}}]`: the stream's JSON array, as with
  Firestore's `runQuery`. Both the 404 and the 403 came like this. The
  runtime's `of_runner_error` reads it as `Api`, with the status.
- **The generated operation as it is** (no annotation; run against a local
  fake that sends the array chunked, one element every 0.4 s): HTTP 200,
  then `unexpected response: Expected Generate_content_response object but
  found array`, with Lwt and Eio. Every successful call would fail this
  way.
- **With the annotation** (`"streaming"` in
  `gen/annotations/aiplatform.v1.json`, the four `streamGenerateContent`
  methods, one RPC; committed separately): the operations return
  `Generate_content_response.t list Gcloud_runtime.op`. Regenerating
  changed only those four operations and their documentation. On the
  fake, with Lwt and Eio, the 5 responses arrived all at once, at the end
  (2.0 s; the first element was sent at 0.4 s). An `{"error": ...}` element
  after two responses (HTTP 200) fails the call with `Api` (500
  `INTERNAL`, the element's status), through `Gcloud_runtime.stream`. So
  the generated operation is correct but not incremental, as Firestore's
  are. `serverStreamingPredict` (the same kind of stream, not checked) and
  `streamRawPredict`/`streamQuery` (`HttpBody`) are not annotated.
- **Incremental** (run on the fake, Lwt and Eio): the operation was sent
  through openapi-gen's `download` (`Openapi_lwt.Make
  (Gcloud_runtime.Api).download`, Eio's with a callback) with the
  credentials' headers (`Auth.token` and `Auth.headers`), and its body
  went through a splitter that tracks depth, strings and escapes. Each
  element was decoded as it completed: elements at 0.40, 0.80, 1.20, 1.60
  and 2.00 s, the first 0.4 s after the request, the same timing for both
  runners. The bytes: `[`, then `{...}`, then `,\r\n{...}`, each in its
  own chunk, then `]`. Google's (2026-12-05): the `[` comes with the first
  element, the elements are indented, the rest as the fake. In the error case, the
  element's codec decodes `{"error": ...}` as an empty response
  (`candidates = []`), so a layer must check each element for `error`
  itself, as Firestore's `run_stream` does.
- A safety block mid-stream (a final chunk with `finishReason: SAFETY`, or
  `promptFeedback` in the first chunk) needs no special decoding: it is an
  ordinary element. It was not seen live, and no prompt was written to
  provoke one. A `MAX_TOKENS` stop is the same: the last element.
- **Async** (2026-12-05): the same reader over openapi-gen's Async
  `download`, live: incremental.

### (b) With `alt=sse`

- **Live:** a 404 with `alt=sse` answers a plain JSON object
  `{"error": ...}`, not an array, and the runtime decodes it the same.
  Successful SSE bytes: section "Live, 2026-12-05".
- **On the fake** (Lwt and Eio): `data: {json}\r\n\r\n` events, cut by
  `Openapi_runtime.Sse.feed` and each decoded with the element's codec
  (`Sse.decode`). The events and their timing were the same as the
  array's.
- **What exists:** upstream, `Openapi_runtime.Sse` (parser, `decode`) and
  each runner's public `Client.download` (openapi-gen f1b292b:
  `lwt/openapi_lwt.mli:507`, `eio/openapi_eio.mli:537`,
  `async/openapi_async.mli:497`), which streams the body of any operation
  (POST included) with retries until the headers arrive and an
  inactivity timeout for the body. **So openapi-gen needs no change.** In
  this repository, each runner's media module builds `with_body ?timeout
  client op f` on it (`runtime/lwt/gcloud_lwt.ml:249`,
  `runtime/eio/gcloud_eio.ml:290`, `runtime/async/gcloud_async.ml:261`;
  specified at `runtime/media/gcloud_media.mli:217`): the operation
  prepared as `run` does it (endpoint, universe, credentials, quota
  project, a 401 renewing the token once), one attempt, and `f status
  headers read`. It is the `Gcloud_media.IO` argument of
  `Gcloud_media.Make` and is not exported. (Since exported, as
  `with_response_body`, from the three runners and in
  `Gcloud_runtime.RUNNER`: `port.md`, "Client headers and the body
  reader".) What a layer needs:
  - `with_body` exported from `Gcloud_lwt`, `Gcloud_eio` and
    `Gcloud_async`, with the type it has there:

    ```ocaml
    val with_body :
      ?timeout:float -> Client.t -> 'a Gcloud_runtime.op ->
      (int -> (string * string) list -> (unit -> string option io) -> 'b io) ->
      'b io
    (* io = Lwt.t; the identity for Eio; Deferred.t for Async *)
    ```

    and through `Gcloud_runtime.RUNNER`, or a `STREAM` signature beside
    it, to the functor layers (`services/runner`). The probes went around
    it (openapi-gen's `download` with `Auth.token` and `Auth.headers`),
    which skips the endpoint, universe and 401 handling: a layer should
    not;
  - nothing else for SSE (`Openapi_runtime.Sse`); a JSON-array splitter in
    `Gcloud_runtime` for the array.
- **Conclusion** (with the live evidence of 2026-12-05). A
  `generate_stream` that returns the list at the end (the annotated
  operation) is correct but gives no time to first token: the list came
  at the end of the stream, 0.8 s where the first element was there at
  0.4 s, 2 s against 0.6 s for a 240-token answer. Both framings are
  equally incremental live (one element per chunk, the same timing).
  **Recommendation: SSE** for `generate_stream`:
  - each event is one complete JSON document, cut by openapi-gen's
    `Openapi_runtime.Sse`, already there and tested: nothing to write in
    gcloud, where the array needs a splitter (strings, escapes, depth);
  - a quarter fewer bytes (one-line JSON against indented);
  - what Google's SDKs use for Vertex (from memory, not checked).
  
  Against it: a mid-stream error's shape with SSE is unknown (not seen
  with either framing), where the array's is known from Firestore
  (`{"error": ...}` as an element). The layer should handle an event
  whose JSON has an `error` member as `Api`, as `run_stream` does. The
  array stays as the generated operations' list (the annotation), for
  code without the layer.

## 4. The Gemini Developer API (run: generation and build; read: auth)

- **Documents:** `generativelanguage` is not in
  `googleapis/discovery-artifact-manager`, nor in the Discovery service's
  directory (`gcloud-gen-fetch … live` fails). Its documents come from the
  API itself: `https://generativelanguage.googleapis.com/$discovery/rest?version=v1beta`
  (and `v1`), revision 20261204.
  - v1beta: 86 methods, 253 schemas, generated 23,088 lines (formatted),
    build 2.3 s wall and 7.9 s CPU, 10.2 MB of artifacts.
  - v1: 47 methods, 147 schemas, 13,963 lines.
  - There are no annotations for it (`gen/annotations` covers the
    directory's 311 preferred versions), so every member is an option (0
    of 903 plain) and there are no unions: `Part` is a record of 20
    options (`text`, `inline_data`, `function_call`, ...), not Vertex's
    `data` variant. Names have no prefix (`Part`, `Content`), with oddities
    such as `V1main_media_resolution`.
- **Shapes:** the JSON model is the same. Member names of `Part`,
  `Content`, `GenerationConfig`, `Tool`, `FunctionDeclaration`,
  `FunctionCall`, `FunctionResponse`, `Schema`, `Blob`, `Candidate` and
  `UsageMetadata` coincide (Discovery documents compared), with a few
  extras on each side:
  - Vertex only: `cachedContent` in v1, `labels`, `modelArmorConfig`,
    `trafficType`, the `retrieval` and enterprise search tools;
  - Gemini only: `serviceTier`, `store`, `fileSearch` and `mcpServers`
    tools, Part metadata.
  - The differences: models are `models/{model}` (no project or
    location, one global host), and `countTokens` takes `contents` or a
    whole `generateContentRequest` (Vertex: `contents`, `tools`,
    `systemInstruction`...).
  - One layer could serve both at the JSON level: one set of OCaml types
    (Vertex's, or the layer's own), with the path and host per backend.
    Two generated bindings would give two incompatible type families.
- **Auth:**
  - an API key: `x-goog-api-key`, or `key=`, which the runtime's
    `Api_key` sends. Not tried: the API is not enabled and has no key;
  - or OAuth: Discovery lists only the `devstorage.read_only` scope. That
    the service accepts the `cloud-platform` or `generative-language`
    scopes is from memory, not checked.
  
  Not called, as asked.

## 5. Sketch: `Gcloud_vertexai`

**Superseded** by the layer (`services/vertexai/`,
`services-vertexai.md`): its interface differs (a scoped `with_stream`
and the runners' stream types instead of `generate_stream`, raw JSON
turns, `embed` and `embed_texts`), and the endpoint rule went into the
runtime.

The layer follows the pattern of the others: a library without I/O, a
functor over the runner, and instances for Lwt, Eio and Async
(`gcloud-services-{lwt,eio,async}`).

```ocaml
(* gcloud-services.vertexai: no I/O *)
module Api = Gcloud_aiplatform_v1  (* or the subset, below *)

type model
(** A publisher model in a location: project, location, model id. *)

val model : ?project:string -> ?location:string -> string -> model
(** [location] defaults to ["global"]. The host follows from it:
    [global] on aiplatform.googleapis.com, [eu]/[us] on their [rep]
    endpoints, others on L-aiplatform.googleapis.com
    (Endpoint.at ~kind:Locational). [project] defaults to the client's. *)

val name : model -> string  (* projects/P/locations/L/publishers/google/models/M *)

(* Exposed as they are: Api.Content, Part, Generation_config, Tool,
   Function_declaration, Schema, Safety_setting, Generate_content_response;
   plus helpers: *)
val user : Api.Part.t list -> Api.Content.t
val text : string -> Api.Part.t
val inline : mime:string -> string -> Api.Part.t
val response_text : Api.Generate_content_response.t -> string
val function_calls :
  Api.Generate_content_response.t -> Api.Function_call.t list

exception Blocked of { reason : string; message : string }
(* promptFeedback; or Gcloud_runtime.Error (Other (Unexpected ...)) as
   Firestore reports its layer's failures: Gcloud_runtime.error is
   closed *)
exception Finished of { reason : Api.Candidate_finish_reason.t }
(* SAFETY, RECITATION... with no text *)

module type S = sig
  type 'a io
  type client

  val generate :
    client -> ?system:string -> ?config:Api.Generation_config.t ->
    ?tools:Api.Tool.t list -> ?tool_config:Api.Tool_config.t ->
    ?safety:Api.Safety_setting.t list -> model -> Api.Content.t list ->
    Api.Generate_content_response.t io

  val generate_stream :
    client -> (* same optional arguments *) model -> Api.Content.t list ->
    init:'acc -> ('acc -> Api.Generate_content_response.t -> 'acc io) ->
    'acc io
  (* Each chunk as it arrives (needs the body hook); an error element ends
     it with Gcloud_runtime.Error. *)

  val count_tokens : client -> model -> Api.Content.t list -> int io
  val embed :
    client -> ?task:Api.Embed_content_request_task_type.t ->
    ?dimensions:int -> model -> string -> float array io

  module Chat : sig
    type t
    val start : ?system:string -> ?tools:Api.Tool.t list -> ?history:Jsont.json list -> model -> t
    val send : client -> t -> Api.Part.t list -> Api.Generate_content_response.t io
    val send_stream : client -> t -> Api.Part.t list -> init:'acc -> (...) -> 'acc io
    val history : t -> Jsont.json list
    (* The model's turns kept as raw JSON (unknown part kinds and thought
       signatures sent back as received). *)
  end

  val with_functions :
    client -> ?max_rounds:int -> model ->
    (Api.Function_declaration.t * (Jsont.json Gcloud_runtime.String_map.t ->
       Jsont.json Gcloud_runtime.String_map.t io)) list ->
    Api.Content.t list -> Api.Generate_content_response.t io
  (* The function-calling loop: call, answer with functionResponse parts
     (ids kept), until text or max_rounds. *)
end

module Make (R : Gcloud_services_runner.RUNNER (* + a STREAM hook *)) :
  S with type 'a io = 'a R.io and type client = R.client
```

The instances add native streams (`Lwt_stream`, `Eio` callbacks, `Pipe`),
as Firestore's instances add `documents`.

**What it needs below it:**

1. The body hook in the runners (3b; done: `with_response_body`, in
   `Gcloud_runtime.RUNNER`): export gcloud's `with_body` (or a
   `stream` on it) from `Gcloud_lwt`, `Gcloud_eio`, `Gcloud_async`, and
   in the runner signature the layers take; openapi-gen already has
   what it needs (`Client.download`). Then an SSE or array decoder in
   `Gcloud_runtime`, tested against a fake in each runner, as the media
   tests do.
2. Endpoints for Vertex (2): in the layer, or `by_name` with
   `Locational` in the runtime.
3. A paid billing account on the test project, for the live checks: done
   (2026-12-05); its random 403s for a while after the upgrade.

**Packaging** (the binding's size, section 1):

- A `gcloud-api-aiplatform` package: about 68 MB installed, 18 s to
  build. The layer and every user of it pay that for 12 of the 1,159
  methods. The other services layers depend on packaged APIs, but none
  this large.
- A subset generated for the layer: `publishers.models.{generateContent,
  streamGenerateContent, countTokens, computeTokens, embedContent,
  predict}` and `publishers.models.get` gives 12 methods and 159 schemas,
  which make 213 types. That is 14,838 lines, 1.0 s wall and 3.2 s CPU,
  and 6.4 MB of artifacts. It was made here by pruning the Discovery
  document (resources and the schemas reachable from them) before
  `gcloud-gen`; the result built and its unions are there (12 groups).
  `gcloud-gen` has no such option: `--names` writes a names file and
  `--chunk` sizes the units. A `--methods FILE` (method ids or prefixes)
  doing the same pruning would make it regenerable (`gen/apis` lists
  whole APIs). The cost: the subset's types are not the full binding's
  (`Gcloud_vertexai.Api.Content.t` versus
  `Gcloud_aiplatform_v1.Content.t`), so a user of both converts through
  JSON.
- Hand-written codecs: not worth it, since the subset is generated, with
  its unions and enums.

**Recommendation:** the subset, as a library inside the layer's package
(`gcloud-services.vertexai` with its `api` sub-library), plus the
`--methods` option in `gcloud-gen`. The full API stays generatable
(`doc/generating.md`) for the rest of Vertex AI.

**Effort** (rough, with live checks once billing allows):

| Work | Days |
|---|---:|
| The body hook in three runners, with a fake in each, and the SSE and array decoders in the runtime | 1.5 to 2 |
| `--methods` in `gcloud-gen`, and the subset's regeneration in `gen/` | 0.5 to 1 |
| Endpoint choice | 0.5 |
| The layer: `generate`, `generate_stream`, `Chat`, the function loop, `count_tokens`, `embed`, errors | 2 to 3 |
| Offline tests against a fake Vertex, and live checks with three runners | 1 to 1.5 |
| Guide and `limits.md` | 0.5 |

About 6 to 8 days.

## Open decisions for the maintainer

**Decided (2026-12-05, `services-vertexai.md`):** 2. SSE, the body hook
in `Gcloud_runtime.RUNNER`; 3. a subset inside `gcloud-services`
(`gcloud-services.vertexai.api`), pruned by an interim script until
`gcloud-gen --methods`; 4. the endpoint rule in the runtime (`by_name`,
regional else locational); 5. raw JSON in the layer; 6. Vertex only, the
Developer API not precluded.

1. **Billing:** settled (2026-12-05: the test project's account is a paid
   one). Live checks of a layer should expect the occasional 403 seen
   after the upgrade and report it, not retry it.
2. **Streaming:** SSE (recommended, with the live evidence) or the JSON
   array for the incremental path. Whether the body hook becomes part of `Gcloud_runtime.RUNNER`,
   which changes every layer's functor argument, or a separate signature
   (decided: `Gcloud_runtime.RUNNER`, `port.md`).
3. **Packaging:** a subset inside the layer, or a full
   `gcloud-api-aiplatform`.
4. **Endpoints:** Vertex's location-to-host rule (`global` on the root,
   `eu`/`us` on `rep`, a single region on `L-aiplatform`, checked live) in
   the runtime (`by_name` with `Locational`) or in the layer.
5. **Unknown members:** keep raw JSON in the layer (chat history), or ask
   openapi-gen to keep unknown members in records.
6. **The Developer API:** one layer with two backends at the JSON level,
   or Vertex only. API keys exist in the runtime; generating
   `generativelanguage` needs its own document source (not in the
   directory) and annotations.

## Committed here

(At the time of this note; since then the layer, its subset of the
binding and `checks/services/vertexai` were committed.)

- `gen/annotations/aiplatform.v1.json` (its own commit, which can be
  dropped): a `"streaming"` section with the four `streamGenerateContent`
  methods, written by hand as Firestore's. The evidence: the proto
  (`returns (stream ...)`) and the live error envelope, `[{"error":
  ...}]`; no successful stream body was seen live. The binding
  regenerated with it differs only in those four operations (a list, and
  the note in their documentation). No packaged API changes.
- This note. No check under `checks/`: the live part that matters
  (generation, streaming) is refused for this project, and the probes
  depend on the 170,000-line binding, which is not in the repository. Its
  scenarios (raw JSON against decoded JSON, the stream splitter, the fake
  server) are a starting point for the layer's own checks.
