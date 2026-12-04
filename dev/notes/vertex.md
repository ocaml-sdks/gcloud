# Vertex AI (Gemini): feasibility (2026-12-04)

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
project), model calls only.

## Summary

- The binding generates and builds without trouble (170,000 formatted
  lines, 18 s wall). The generation types are usable as they are: `Part`
  is a record whose `data` is a variant (`Text`, `Inline_data`,
  `Function_call`, ...), the enums have `Other of string`, `Struct` is
  `Jsont.json String_map.t`, bytes are decoded strings.
- `generateContent` worked live with Lwt, on the global endpoint and on
  the `eu` multi-region endpoint. `countTokens` and
  `publishers.models.get` worked with Lwt and Eio, `countTokens` also on
  `us`. Every response decoded, and re-encoding it gave back the same JSON
  (no member dropped or changed).
- **Blocker for live work:** generation is refused for this project.
  After six successful generations, every `generateContent` and
  `streamGenerateContent` is refused with 403 `PERMISSION_DENIED` "Access
  requires an eligible paid billing account in a supported region, subject
  to our terms and policies", with no details. Some were refused at random
  before that, between successes. `countTokens` and
  `publishers.models.get` still work. Streaming, function calling and
  multi-turn could therefore not be checked live. The cause was not
  determined: the message points at the billing account (its kind or its
  country), but the successes in between do not fit a plain "not
  eligible". The maintainer should check the project's billing account.
- Server streaming without `alt=sse` is one JSON array. Live, only the
  error envelope `[{"error": ...}]` was seen; a local fake showed the
  timing. A `"streaming"` annotation (added here, as Firestore's) makes
  the generated operation return a list, read whole. It is correct, but
  not incremental: on the fake, the first element arrived at 0.4 s and the
  list at 2.0 s.
- Incremental streaming needs a body hook in the runners, not SSE as such.
  Each runner already has a hook (`with_body`, used by media), but it is
  not exposed. With such a hook, a JSON-array splitter (about 40 lines)
  and openapi-gen's `Openapi_runtime.Sse` both gave elements as they came,
  with Lwt and Eio.
- The Gemini Developer API (`generativelanguage`) has the same JSON model.
  Its generated OCaml types differ: no annotations, so every member is an
  option and there are no unions.
- Packaging: a binding of only the methods a layer needs is 14,800 lines
  and 6.4 MB of build artifacts, against 170,000 lines and 75 MB for the
  whole API. `gcloud-gen` has no way to generate such a subset; pruning
  the Discovery document first works.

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

  The runtime handles `global` and `eu`/`us`. **Single regions are
  unresolved:** every model gave 404 on the `L-aiplatform` hosts, so no
  call was seen to succeed there, and the only 200 for a
  `locations/europe-west1` path came from the global host. The documented
  rule is the locational host. If that holds, a layer would call
  `Endpoint.at ~kind:Locational` itself, or the runtime would pick the
  host from the path for Vertex AI (Secret Manager's `by_name`, but
  `Locational`, with `global` on the root and the multi-regions on `rep`).
  That is an open decision, to settle live.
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
- **Not checked live** (403, see the summary):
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

- **Live:** only errors could be read. `streamGenerateContent`'s error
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
  own chunk, then `]`. That is the fake's format, an assumption about
  Google's: Google's own bytes were not seen. In the error case, the
  element's codec decodes `{"error": ...}` as an empty response
  (`candidates = []`), so a layer must check each element for `error`
  itself, as Firestore's `run_stream` does.
- A safety block mid-stream (a final chunk with `finishReason: SAFETY`, or
  `promptFeedback` in the first chunk) needs no special decoding: it is an
  ordinary element. It was not seen live, and no prompt was written to
  provoke one.
- **Async:** not run. `Gcloud_async` builds the same media `with_body` on
  openapi-gen's Async `download` (read in `runtime/async`). Skipped for
  time, since Lwt and Eio behaved the same.

### (b) With `alt=sse`

- **Live:** a 404 with `alt=sse` answers a plain JSON object
  `{"error": ...}`, not an array, and the runtime decodes it the same.
  Successful SSE bytes were not seen (403).
- **On the fake** (Lwt and Eio): `data: {json}\r\n\r\n` events, cut by
  `Openapi_runtime.Sse.feed` and each decoded with the element's codec
  (`Sse.decode`). The events and their timing were the same as the
  array's.
- **What exists:** upstream, `Openapi_runtime.Sse` (parser, `decode`) and
  each runner's `download`, which streams the body of any operation
  (POST included) with retries until the headers arrive and an
  inactivity timeout for the body. In this repository, each runner's
  media module builds `with_body ?timeout client op f`: the operation
  prepared as `run` does it (endpoint, universe, credentials, quota
  project, a 401 renewing the token once), one attempt, and `f status
  headers read`. It is the `Gcloud_media.IO` argument of
  `Gcloud_media.Make` and is not exposed. What a layer needs:
  - `with_body`, or a `stream` built on it, in the runners' public
    interface. Through `Gcloud_runtime.RUNNER`, or a `STREAM` signature
    beside it, it would reach the functor layers (`services/runner`);
  - a JSON-array splitter in `Gcloud_runtime`, unless SSE is chosen.
- **Conclusion.** For a first layer, a `generate_stream` that returns the
  list at the end is enough to be correct. It is not what streaming is
  for, though: time to first token. The incremental version needs the
  body hook either way; the choice between the array and SSE is secondary.
  - SSE is, from memory (not checked), what Google's SDKs use for Vertex,
    and its parser exists already.
  - The array is the default and errors are elements in it (seen on
    Firestore); with SSE, a mid-stream error was not seen.
  
  Recommendation: expose the body hook, use SSE with `Openapi_runtime.Sse`,
  and keep the array (annotation plus splitter) as the documented
  fallback. Before deciding, check both live with a paid billing account
  (time to first element, mid-stream errors).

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

1. The body hook in the runners (3b): expose `with_body` (or `stream`) in
   `Gcloud_lwt`, `Gcloud_eio`, `Gcloud_async`, and in the runner
   signature the layers take. Then an SSE or array decoder in
   `Gcloud_runtime`, tested against a fake in each runner, as the media
   tests do.
2. Endpoints for Vertex (2): in the layer, or `by_name` with
   `Locational` in the runtime.
3. A paid billing account on the test project, for the live checks.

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

1. **Billing:** whether the test project gets a paid billing account, or
   Vertex AI's live checks run elsewhere. Without one, no generation can
   be checked live.
2. **Streaming:** SSE (recommended) or the JSON array for the incremental
   path. Whether the body hook becomes part of `Gcloud_runtime.RUNNER`,
   which changes every layer's functor argument, or a separate signature.
3. **Packaging:** a subset inside the layer, or a full
   `gcloud-api-aiplatform`.
4. **Endpoints:** Vertex's location-to-host rule in the runtime (`by_name`
   with `Locational`) or in the layer.
5. **Unknown members:** keep raw JSON in the layer (chat history), or ask
   openapi-gen to keep unknown members in records.
6. **The Developer API:** one layer with two backends at the JSON level,
   or Vertex only. API keys exist in the runtime; generating
   `generativelanguage` needs its own document source (not in the
   directory) and annotations.

## Committed here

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
