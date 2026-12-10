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
   for `eu`, `global` and `europe-west1`. Review 5: a location the
   document does not list fell through to an `Invalid_argument` at call
   time; now a region's name (letters, `-`, letters, a number not starting
   with 0) goes to `L-<root host>` when the API lists locational endpoints
   and all of them have that form (`aiplatform` only, among the packaged
   APIs: the others' requests are unchanged, `test_runtime`), and
   `Gcloud_vertexai.model` refuses any other location (an unknown
   multi-region: `eu-aiplatform` answers 404, so `L-` would be wrong for
   one).
4. **Streaming: SSE.** `streamGenerateContent?alt=sse`, read through the
   runners' `with_response_body` and `Openapi_runtime.Sse`: each event
   one chunk, decoded as `Jsont.json` then as the generated response.
   Rather than the JSON array (the default framing): events delimit
   themselves (no splitter to write and test), the body is a quarter
   smaller, and the timing is the same (`vertex.md`, 3). An event is at
   most 16 MiB (an event growing without end fails with `Other`): memory
   is bounded by construction, about six times an event's size at the
   peak (a 15 MiB event: 93 MiB of heap; review 5 measured 372 MiB for a
   60 MiB one under the former 64 MiB cap). The count is exact: the body
   is fed line by line, and the bytes since the last event counted
   whatever a read completes. A failure is sticky: every later `next`
   raises it again (before review 5, the events after an error event
   were delivered, then `None`, and a conversation recorded them).
5. **Retries of a generation: only what the server did not do.** Every
   generation (non-streamed too, since review 5) is sent once by
   `with_response_body` and retried by the layer, with the client's
   policy (`Client.retry_policy`) and `Openapi_runner.Retry.delay`, on a
   failure before the first event has been delivered whose verdict
   (`Gcloud_runtime.failure_verdict`, the classification `run` and
   `Gcloud_media` use, with the failed response's headers, captured by
   `with_response_body`'s `on_response`: `Retry-After` on a 503 counts)
   says the work was not done: a rate limit (429, the rate-limit 403),
   503, 408, as an HTTP answer or an error event first. Not a transport
   error, a timeout, a 500, 502 or 504, nor a body broken before its
   first event: the model may have run, and each attempt is billed
   (review 5: a slow generation was aborted by the client's 60 s and
   generated three times). `run`'s `~idempotent` cannot say this (a
   transport error is retried or not as a whole), hence the layer's loop;
   the runner's `Log.Retry` events are not emitted for these retries.
   After a chunk has been delivered, never. A transfer broken after it
   fails with `Other`; an event with an `error` member (or an array of
   one) fails with `Api` (offline: the live stream never ended with one).
   `count_tokens` and the embeddings change nothing: `run ~idempotent`.
   Timeouts: 600 s by default for a generation (`?timeout`, per attempt:
   the whole answer, or a stream's headers then each read, the consumer's
   time between reads included); the client's for the others.
6. **The release of a transfer** follows `with_response_body`: when the
   consumer's function is determined, whatever ends it (end of stream,
   early return, exception; Lwt cancellation; Eio cancellation; closing
   the Async pipe). Offline, the fake server sees the connection closed
   (`Fake_api.Until_closed`) for an early stop, an exception, a
   cancellation and a closed pipe, with each runner. Cleanup that must
   run on a cancellation uses `RUNNER.protect` (`Lwt.finalize`,
   `Fun.protect`, `Monitor.protect`), not `catch`: Eio's `catch`
   re-raises `Cancelled` without calling the handler, which left a
   cancelled conversation busy for good (review 5). The Eio instance's
   sequence is memoised (`Seq.memoize`): it can be traversed again, and
   keeps the chunks read while reachable (bounded by the answer); one
   fibre at a time.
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
   content, adds nothing); `send_stream` once the consumer's function is
   determined (a result, an exception, a cancellation, the Async pipe
   closed), if the chunk with the finish reason or the end had been
   delivered and no read failed (the model's turn: every chunk's parts,
   in order), so a stop before the finish reason, a failure or a
   cancellation before it leaves the history as it was. Review 5: a
   consumer stopping at the finish reason lost the turn. With Async the
   release follows the pipe's closing asynchronously (the transfer closes
   first); `chat_stream'` returns a deferred for it. One exchange at a
   time (`Invalid_argument` otherwise; an `Atomic` flag, so two domains
   cannot both pass, though a `Chat.t` is documented as one domain's),
   the function loop included: no turn can come between calls and their
   answers.
10. **The function-calling loop's policy**: handlers by name, run in the
    order of the calls, one after the other (concurrency is the caller's
    to add inside a handler); their answers sent back in one turn, each
    with the call's `id`. `Error msg` is sent to the model as `{"error":
    msg}` (Google's convention: the model can say it failed); a call of
    an undeclared function gets `{"error": "unknown function: NAME"}`; a
    declared function without a handler is a programming error
    (`Invalid_argument` before any request). An exception, a failed
    request or a cancellation ends the loop with the history ending with
    the model's calls (recorded with its turn); the answers computed so
    far are kept in the conversation (`Chat.t`, not its history), each
    as soon as its handler returns, and `send_with_functions client chat
    handlers []` sends them again and runs only the missing handlers
    (review 5: every handler ran again, a side effect twice). The turn of
    answers is recorded once the server accepts it (2xx), the model's
    turn with it if it has parts: an empty reply (a safety stop,
    `MAX_TOKENS` spent thinking) leaves the history ending with the
    answers, no call pending, and the next turn follows them (Vertex
    accepted a user turn after the answers, live, 2026-12-05). A handler
    runs again for a call only if it did not return, or if the
    conversation was restored from its history (the answers kept are not
    in it). A `send` of other parts drops them once answered.
    `max_rounds` (10) bounds the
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
12. **A 403 is not retried by the layer** (but a rate limit's, as `run`
    and media do), including the "eligible paid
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

Review 5 (2026-12-05): 3 requests to see how Vertex takes the turns
after function answers: `[user, model (call), user (answer), user
(text)]` and `[user, model (call), user (answer and text)]` both
answered 200. `checks/services/vertexai` once with each runner on the
fixed code: all passed, 13 requests a run (`aiplatform.eu.rep` 9,
`aiplatform` 1, `europe-west1-aiplatform` 2, the token's 1), 661 to 695
tokens, 5.9 to 6.7 s; no 403.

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

Review 5 added, with every runner (`review5` in `scenarios.ml`; Async
prints one line instead of the cancellation cases): locations; a send,
a function loop in its handler and a streamed send cancelled, then a
send; reading on after an error event; the function answers' request
failing, a handler raising, an empty reply, a send while answers are
pending; a streamed turn stopped at its finish reason; the Eio sequence
looked at first; timeouts (gates, a timeout of 0.3 s against 1 s
waits) and the retry rule; the Async pipe closed after the finish
reason and before it. `test_vx_pure`: the retry table (429, 503, 408,
403, 500, 504, a transport error, a timeout, a body broken before its
first event), `Retry-After` and `RetryInfo` delays, sticky reads, the
event cap after an event in the same reads, `failure_verdict`. 20 runs
of each, and 10 under CPU load (a niced busy loop per core): identical.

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

## On `with_stream`

Tried on openapi-gen `1742357` (`with_stream`, `~verdict`, the exact
cap of `Stream.sse`), on a local branch, not merged. The layer's
`generation` loop, `not_performed`'s use of `with_response_body`'s
headers and the line-by-line cutter went; what stayed:

- A member of the layer's `RUNNER`, `with_stream ?timeout ?verdict
  ?whole client decoder op f`, `f` given the reader's `next` and
  `result`: the instances over `Gcloud_lwt.with_stream` and the like (4
  lines each). In `Gcloud_runtime.RUNNER` it would need a stub in every
  scripted runner of the tests (Datastore's, Firestore's, Pub/Sub's,
  media's, the generator's).
- The decoder: `Stream.sse ~max_size:16 MiB` and an item function
  (blank events skipped, the JSON decoded raw then typed), raising
  `Openapi_runner.Error`: `Unexpected` with the layer's messages, an
  error event as `Status` with its code and the event as its body (the
  runner makes it `Api` again, the same error). A flag set around
  `finish` keeps "the stream ended in the middle of an event"; the cap's
  failure is renamed by matching its text ("an event longer than N
  bytes"), to keep "an event of the stream longer than N bytes".
- The verdict: `not_performed` on openapi-gen's error and verdict, an
  error event (whose verdict is `Fail`) classified by
  `Gcloud_runtime.failure_verdict`; 429, a rate limit's 403, 503 and 408
  retried as safe, the rest `Fail`.
- `generate` on `with_stream ~whole` (the op's response as `Jsont.json`).

`gcloud_vertexai.ml` lost 167 lines and gained 121; the instances 12;
`test_vx_pure`'s scripted runner gained 90 (each attempt read to its
first item, the retry decided with `Retry.decide`, the release counted),
so its retry and release table tests the scripted loop rather than the
layer's. Every expected output stayed (`test_vx_pure` too), but:

- with each runner, a moving stream read with 1 s pauses and a timeout
  of 0.3 s gives every chunk instead of a timeout after the first:
  `with_stream`'s timeout counts only the waits of a read, the layer's
  (documented: "a consumer must ask for the next chunk within
  [timeout]") counts the consumer's pauses too;
- with Eio and Async, `generate ~timeout:0.3` whose answer is held after
  its headers succeeds after the hold: openapi-gen reads a `~whole`
  answer outside the reads it times (`eio/openapi_eio.ml:1336`,
  `async/openapi_async.ml:1062`; Lwt's is timed).

On openapi-gen `f80c3a0` neither difference stands: `9c61035` times a
`~whole` answer with Eio and Async as with Lwt, and `~count_pauses:true`
(`f80c3a0`) makes `with_stream`'s timeout count the reader's pauses, as
the layer's does. The prototype, rebased onto the runners that take
`?count_pauses` (no conflict), its three instances passing
`~count_pauses:true`, leaves every expected output of
`test/services/vertexai` as it is, with each runner; without
`~count_pauses`, only the line of the consumer's pauses differs, three
times.

What remains is that the move is not a simplification:

- the cap's failure is told from the others only by its text, which the
  layer matches to keep its own message;
- an item cannot know that its event is the one the body ended in, so
  the layer keeps a flag set around `finish` (`~partial` set to fail
  would refuse a last event that decodes, which the layer gives);
- a scripted runner cannot implement `with_stream` without writing the
  retry loop again (`test_vx_pure`'s 90 lines), and its retry table
  then tests that loop rather than the layer's.

## On `Stream_reader` and `Retry_loop`

openapi-gen `74738b8` and `9c248f6` added `Openapi_runner.Stream_reader`
(the runners' stream reading, a functor over `IO`) and
`Openapi_runner.Retry_loop` (a `Retry.t` policy applied to any attempt,
whose exceptions a function of the caller's classifies). The layer uses
them over its own runner `R` (an `IO` made of `R`, `map` from `bind`),
so `test_vx_pure`'s scripted runner needed nothing new:

- `generation` is `Retry_loop.run` around one `R.with_response_body`
  (which counts the consumer's pauses and releases the transfer), its
  classification `not_performed` over the failed response's headers
  taken by `?on_response`, a retried case given as `Retry { safe = true
  }` with the server's delay or none, so that `Retry.decide` computes
  what `Retry.delay` did (a `Rate_limit` without a delay would get the
  rate-limit minimum instead of backoff);
- the line-by-line cutter became `Stream.sse ~max_size:16 MiB ~too_long
  ~unterminated`, the item function raising the layer's errors (its
  messages kept through `~too_long` and `~unterminated`);
- a stream is `Stream_reader.make`, `first` and `next` inside that
  attempt, not `with_retries`: `with_retries` closes the reader once `f`
  is done, so that a `next` after it gives `None`, where the layer's
  reads the released transfer and fails (`Gcloud_vertexai_eio.stream`
  documents that a node forced after `f` has returned raises).

`gcloud_vertexai.ml` lost 131 lines and gained 72. Every expected output
of `test/services/vertexai` stayed, `test_vx_pure`'s too, which gained a
section on `max_elapsed`. What changed:

- the policy's `max_elapsed` bounds the retries (the loop ignored it),
  and cuts each attempt's timeout (`Retry.cut`, as openapi-gen's runners
  do; for a stream, also the timeout of each read);
- the cap counts what `Sse.pending` holds and an event's data, checked
  once a read is fed, where the cutter counted the raw bytes since the
  last event before feeding each line: the same 16 MiB, a few bytes
  apart;
- events completed in a read before an event that is too long are given
  before the failure, which the cutter lost: only a read of more than
  16 MiB can show it, which the runners' reads are not.

## Doubts

- `Response.text` and the conversations read the first candidate only.
- A model's turn with no parts (seen offline: a stream ending without
  content) is not recorded, and neither is the user's turn: the next
  `send` repeats the question. This note said Gemini refuses a user turn
  without an answer: wrong, Vertex accepted two user turns in a row live
  (review 5's probe, and this layer's, 2026-12-05); the rule is kept for
  text turns (repeating the question is what a caller expects), not for
  a turn of function answers, recorded once accepted.
- The generations' retry rule is the layer's (decision 5), over the
  shared classification (`Gcloud_runtime.failure_verdict`).
- Numbers as `float`s in saved turns: an integer argument above 2^53 in
  a function call would change.
