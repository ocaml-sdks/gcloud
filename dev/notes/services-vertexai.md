# Vertex AI service layer (2026-12-05)

PLAN Phase 4, `services/vertexai/` (guide: `doc/services/vertexai.md`).
It follows the feasibility note `vertex.md`, whose sketch (section 5) and
open decisions it settles. Each item says whether it was checked
**live**, **offline** (tests against a fake or a scripted runner) or is
**assumed** (Google's documentation, not tried).

## Shape

- `Gcloud_vertexai` (`gcloud-services.vertexai`), without I/O: `model`
  (an id in a project and location; full names parsed; ids checked:
  `Invalid_argument` for empty, `/`, `.`, `..`), parts and contents
  (`text`, `inline_data`, `file_data`, `function_response`, `user`,
  `prompt`), `function_tool`, `json_config`, `Response` (accessors on
  the generated `Generate_content_response.t`), `Turn` and `Chat` (the
  conversation), `embedding`, `task`, `RUNNER`
  (`Gcloud_runtime.RUNNER` with `default_project` and `retry_policy`),
  `S`, `Make`. `Api` is the generated subset.
- `S`: `generate`, `with_stream` (a scoped pull), `fold_stream`,
  `count_tokens`, `send`, `send_stream`, `send_with_functions`, `embed`,
  `embed_texts`, `resolve`.
- Instances `Gcloud_vertexai_{lwt,eio,async}` add the runner's stream:
  `stream` and `chat_stream`, an `Lwt_stream.t` (`Lwt_stream.from`: one
  chunk read from the transfer per pull, nothing buffered), an Eio
  `Seq.t` (forced in the reading fiber, inside the scope), an Async
  `Pipe.Reader.t` of results (written with pushback; the producer waits
  for the next chunk or the pipe's closing, whichever comes first, so
  that closing it releases the transfer).

## Decisions

1. **The binding: a subset inside `gcloud-services`**, not a
   `gcloud-api-aiplatform` package. The whole `aiplatform:v1` is
   170,000 formatted lines and 75 MB of build artifacts; the twelve
   methods the layer uses (`gen/methods/aiplatform.v1`: the publisher
   models' `generateContent`, `streamGenerateContent`, `countTokens`,
   `computeTokens`, `embedContent`, `predict`, in a project and location
   and without, and `publishers.models.get`) are 14,858 lines, 213 types,
   and install as 6.2 MB (the layer itself 0.7 MB; `gcloud-services` 7.5
   MB in all, `lib` only, release profile). No new opam package and no
   new dependency. The library is `gcloud-services.vertexai.api`
   (`Gcloud_vertexai_api`, aliased as `Gcloud_vertexai.Api`), so that the
   generated layer is there for what the layer does not wrap. Its main
   module's documentation, generated, says "Agent Platform API
   (aiplatform:v1)" and does not say it is a subset: the layer's says so.
   Who needs more of Vertex AI generates the whole API
   (`doc/generating.md`).
2. **Pruning: one interim script, one call** (replaced by `gcloud-gen
   --methods` since: "Switching to `gcloud-gen --methods`", below). `gcloud-gen` has no way yet
   to generate some methods only (the `subset-gen` branch adds
   `--methods`). Until then, `gen/spec/aiplatform.v1.json` is the
   snapshot's document (57da9a3e, revision 20261114) pruned by
   `gen/prune.py` to the listed methods and the schemas they reach (276 KB
   against 4.2 MB); `gen/gen-api.sh` generates `gen/subsets`' entries from
   their pruned documents like any API (with `gen/pages.json` and
   `gen/annotations`: the two streaming methods are lists, unused by the
   layer), and `gen/update-spec.sh` fetches their whole documents and
   prunes them, in one marked place. CI's regeneration check and the
   spec-update workflow cover `services/vertexai/api`. Python 3 is a
   maintainer's tool only (as `gcloud-gen-fetch`'s download is), not a
   build dependency.
3. **Endpoints in the runtime** (`Gcloud_runtime.Endpoint`, commit
   "Endpoints: an API served by name"), not in the layer: `aiplatform` is
   served by name, so a request naming `locations/L` goes to L's regional
   endpoint if Discovery lists one (`eu`, `us`: `aiplatform.{eu,us}.rep`),
   else its locational one (a region: `L-aiplatform`), `global` and paths
   without a location to the root URL, whatever the client's
   `~location`. Before, a client made with `~location:"europe-west1"`
   raised `Invalid_argument` on every Vertex AI request (the API lists
   regional endpoints for `eu` and `us` only), and nothing sent a model
   in `europe-west1` to its host. In the runtime, the generated layer's
   requests (`Api`, run directly) get the same rule. Tested offline
   (`test_runtime`: the matrix of locations and client locations), live
   for `eu`, `global` and `europe-west1`.
4. **Streaming: SSE.** `streamGenerateContent?alt=sse`, read through the
   runners' `with_response_body` and `Openapi_runtime.Sse`: each event
   one chunk, decoded as `Jsont.json` then as the generated response.
   Rather than the JSON array (the default framing): events delimit
   themselves (no splitter to write and test), the body is a quarter
   smaller, and the timing is the same (`vertex.md`, 3). An event is at
   most 64 MiB (an event growing without end fails with `Other`): memory
   is bounded by construction.
5. **Retries of a stream: before its first chunk only.**
   `with_response_body` sends once; the layer retries a failure that
   comes before the first event has been delivered to the consumer, with
   the client's policy (`Client.retry_policy`, added to the three runners)
   and `Openapi_runner.Retry.delay` (the server's `Retry-After` when the
   error carries one), on what `run` retries for an idempotent request:
   transport errors, 408, 429, 5xx (and the rate-limit 403 whose reason
   says so, as media does: not the billing 403). After a chunk has been
   delivered, never: the consumer has acted on it, and a new attempt
   would generate (and bill) another answer. A transfer broken after it
   fails with `Other`; an event with an `error` member (or an array of
   one) fails with `Api` (offline: the live stream never ended with one).
6. **The release of a transfer** follows `with_response_body`: when the
   consumer's function is determined, whatever ends it (end of stream,
   early return, exception; Lwt cancellation; Eio cancellation; closing
   the Async pipe). Offline, the fake server sees the connection closed
   (`Fake_api.Until_closed`) for an early stop, an exception, a
   cancellation and a closed pipe, with each runner.
7. **The functor's stream is scoped** (`with_stream client model contents
   (fun next -> ...)`): a `next` that cannot outlive the transfer is what
   all three runners can release reliably; the instances build their own
   stream types on it. The Async pipe carries `result`s: an error has to
   reach the reader, and a pipe cannot raise.
8. **Conversations keep the model's turns as raw JSON** (`Jsont.json`,
   strings byte for byte, members in order): Gemini wants
   `thoughtSignature`s back unchanged, and the generated decoder drops a
   kind of part it does not know (offline: a made-up part and a signature
   with `+`, `/` and `=` sent back identical; live: the signature of every
   turn sent back, the conversation continuing). Requests are assembled
   at the JSON level: the generated request encoded without `contents`,
   then the turns spliced first, user turns from the generated types.
   Numbers in a saved turn are `float`s (Jsont's), documented.
9. **History changes only on success.** `send` adds the user's turn and
   the model's once the answer has come (a blocked prompt, without
   content, adds nothing); `send_stream` once the stream has been read to
   its end (the model's turn: every chunk's parts, in order), so an early
   stop, a failure or a cancellation leaves the history as it was. One
   exchange at a time (`Invalid_argument` otherwise), the function loop
   included: no turn can come between calls and their answers.
10. **The function-calling loop's policy**: handlers by name, run in the
    order of the calls, one after the other (concurrency is the caller's
    to add inside a handler); their answers sent back in one turn, each
    with the call's `id`. `Error msg` is sent to the model as `{"error":
    msg}` (Google's convention: the model can say it failed); a call of
    an undeclared function gets `{"error": "unknown function: NAME"}`; a
    declared function without a handler is a programming error
    (`Invalid_argument` before any request). An exception, a failed
    request or a cancellation ends the loop with the history ending with
    the model's calls (they were recorded with its turn; answers are
    recorded only with the model's next turn): the history is consistent
    at every point, and `send_with_functions client chat handlers []`
    answers the pending calls and goes on. `max_rounds` (10) bounds the
    rounds of answers; the last response is then returned, its calls
    pending, rather than an exception: the caller sees what the model
    wanted.
11. **Embeddings: two functions, two methods.** `embed` uses
    `embedContent` (typed in Discovery: `Embed_content_request` with
    `embedContentConfig`, `Embed_content_response`), the method of the
    Gemini embedding models (live: `gemini-embedding-001` with
    `outputDimensionality` 8, 8 values; `text-embedding-005` refuses it,
    400, `vertex.md`). `embed_texts` uses `predict`, whose instances and
    predictions are untyped in Discovery (`Jsont.json`): the layer encodes
    the instances Google documents for its text embedding models
    (`content`, `task_type`, `title`; parameters `outputDimensionality`,
    `autoTruncate`) and decodes their predictions (`embeddings.values`,
    `statistics.truncated`, `statistics.token_count`; another shape fails
    with `Other (Unexpected _)`, offline). Live: `text-embedding-005`,
    two texts, and `gemini-embedding-001` with two texts too, though
    Google documents one instance per request for it: the layer does not
    enforce a model's limit.
12. **A 403 is never retried by the layer**, including the "eligible paid
    billing account" refusal: it is a permission error, and a project
    that cannot call models should fail fast. The guide documents its
    history (`vertex.md`: 3 refusals in 25 calls just after the account
    became a paid one) and that programs may retry it themselves. The
    live check retries it once after 5 s and stops after two in a row.
13. **The Gemini Developer API is not precluded.** The requests are built
    at the JSON level, which the Developer API shares; a backend would
    differ in the model's name (`models/M`), the host
    (`generativelanguage.googleapis.com`) and the credentials (API keys,
    which the runtime has). The subset includes the publisher models'
    methods without a project (Vertex AI's API-key access) for that
    reason. Not written: no account to check it against (`vertex.md`, 4).

## Live (2026-12-05)

Project: the test project, application default credentials (user
credentials with a quota project), model calls only, nothing created.
57 model requests in all (and 7 token requests), about 3,000 tokens
(the function loop's first round not counted: its usage is not
returned); no 403.

- Development probes (Lwt, 9 requests): `generate` on `eu` (14 tokens);
  a stream on `eu` (60 tokens: 4 chunks, the first at 0.45 to 0.50 s,
  the end at 0.59 to 0.62 s); `embed` with `embedContentConfig`
  (`gemini-embedding-001`, `europe-west1`, 8 values, 3 tokens); `predict`
  on `gemini-embedding-001` with one, then two instances (8 values each,
  3 and 2 tokens). Four of them were a mistaken rerun.
- `checks/services/vertexai` once with each runner, all passed (on the
  layer's first commit), then once more with Lwt on the final code: 12
  model requests a run (`aiplatform.eu.rep` 9, `aiplatform` 1,
  `europe-west1-aiplatform` 2) and the token's, 665 to 693 tokens, 5 to
  13 s. The streamed turn (about 200 tokens, the second of three): 9 or
  10 chunks, the first at 0.47 to 0.54 s, the end at 1.05 to 1.30 s
  (checked: under 3/4). JSON mode gave `{"name": "Neil Armstrong",
  "year": 1969}`, pretty-printed; the function loop called `get_weather`
  for Lyon once and answered with its 21 °C; turn 3 remembered the name
  given in turn 1 across the streamed turn (so the streamed turn,
  recorded from its chunks' parts, was accepted back).

Offline only: thoughts, safety blocks, a blocked prompt, an error event
in the middle of a stream, an error before the first chunk then a retry,
cancellation and early stops (the fake sees the connection closed),
the function loop's bound, errors and unknown functions, media parts.

Assumed: `roles/aiplatform.user` suffices (Google's documentation; the
live checks ran with the owner's credentials); the 403's frequency on
other projects; the Developer API's compatibility.

## Tests

`test/services/vertexai`: a fake Vertex AI on `Fake_api` answering in the
format recorded live (`fake_vertex.ml`); the same scenarios and expected
output with Lwt, Eio and Async (`scenarios.ml`): endpoints, the requests
on the wire, responses, errors, streams (incremental at a gate: the
first chunk read before the fake sends the rest), events cut anywhere,
retries, releases, conversations, the function loop, counts and
embeddings. 20 runs of each passed. `test_vx_pure` (OCaml 4.14 too, a
scripted runner): a recorded stream cut at every position and in three
pieces at a stride (5,899 ways, the same chunks), the retry and release
rules, an event without end refused. Bounded: scripts are finite, the
fake answers a fixed number of requests, waits are at most 5 s.

## Switching to `gcloud-gen --methods`

Done on 2026-12-05 (`subset-gen`; `dev/notes/subset.md`, "The
repository's subsets"): `gen/update-spec.sh` prunes with `gcloud-gen
--methods gen/methods/NAME.VERSION --prune` (the source recorded),
`gen/gen-api.sh` generates with `--methods`, and `gen/prune.py` is gone.
The pruned document kept the same 12 methods and 159 schemas, byte for
byte, with the record added; `services/vertexai/api` did not change. The
plan, as it was:

When `gcloud-gen` can generate some methods only (the `subset-gen`
branch), the interim pruning goes:

1. In `gen/update-spec.sh`, the block marked `INTERIM` (the
   `python3 -I gen/prune.py "$f.new" "gen/methods/$name.$version"` call
   and the `mv` after it): either keep the whole document in
   `gen/spec/aiplatform.v1.json` (4.2 MB; then drop the block), or let
   `gcloud-gen-fetch` prune it if it learns to (call it there with
   `gen/methods/$name.$version`).
2. In `gen/gen-api.sh`, the subsets' `"$GEN" ...` line: add `--methods
   "gen/methods/$name.$version"` (or whatever form the option takes: a
   file of method ids, one per line, `#` comments, is what
   `gen/methods/aiplatform.v1` is).
3. Delete `gen/prune.py`, and its mentions: the header of `gen/subsets`,
   `gen/update-spec.sh`'s and `gen/gen-api.sh`'s headers, `dev/README.md`
   (layout and Regenerating), the README's licence sentence (the document
   would then be Google's whole one, like the others).
4. Keep `gen/subsets` (the directory, library and public name of each
   subset) and `gen/methods/`.
5. Check: `gen/gen-api.sh` then `git status` (the generated code should
   not change if `--methods` keeps the same schemas as `prune.py`: the
   methods' request and response schemas and everything they reach by
   `$ref`, properties, items and additional properties; if it keeps
   fewer or more, the difference is in `services/vertexai/api` only),
   and `dune build @install @runtest`.

## Doubts

- `Response.text` and the conversations read the first candidate only.
- A model's turn with no parts (seen offline: a stream ending without
  content) is not recorded, and neither is the user's turn: the next
  `send` repeats the question rather than leaving a user turn without an
  answer, which Gemini refuses.
- The stream retry rule reimplements `run`'s classification for the
  statuses that matter; a change in `Gcloud_runtime.retry_rules` would
  not reach it.
- Numbers as `float`s in saved turns: an integer argument above 2^53 in
  a function call would change.
