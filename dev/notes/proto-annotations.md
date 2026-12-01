# What the protos add to Discovery documents (2026-12-01)

## Inputs and method

- **Discovery:** the 311 preferred documents of the directory fetched on 2026-12-01 (13,175
  methods), the same set as PLAN.md §1.
- **Protos:** `googleapis/googleapis` at `fc38bc19` (2026-11-26). There are 7,522 `.proto` files;
  the 57 under `preview/` are excluded as duplicates.
- **Scanner:** a tokenizer and recursive-descent scanner, not protoc (`protoscan.py`). It reads
  per service `default_host`; per RPC its streaming flags, `google.api.http` (with
  `additional_bindings`) and `google.longrunning.operation_info`; per message its fields,
  `field_behavior`, `json_name` and `oneof`.
  - Counts agree with grep over all 7,522 files, `preview/` included: 15,239 RPCs (14,161
    without `preview/`); 2,825 `operation_info` (grep finds 2,826, one of them commented out);
    32,606 `REQUIRED` (grep 32,608, two in comments).
  - It misses:
    - options written with unusual syntax (concatenated strings, `(google.api.http).get = ...`);
    - imports: types are kept as written, not resolved;
    - http rules in service YAMLs. Those hold only the mixins: 822 Operations rules, 349
      Locations, 216 IAM, and no other selector, over 488 service YAMLs (`yamlrules.py`).
- **Matching:** a Discovery method matches an RPC when the HTTP verb and the normalised full path
  are equal (`match.py`).
  - Discovery side: `servicePath` + `flatPath`, falling back to `path`; `{x}` becomes `*`.
  - Proto side: the template; `{v=projects/*}` becomes `projects/*`, `{v}` becomes `*`.
  - A proto `**` is tried as a regex against `flatPath`; the most literal characters wins.
  - Candidates: proto services with the same `default_host` as the Discovery `rootUrl` and the
    same version (else any version). Last, an exact path in a single service whose package name
    starts like the API name (this catches `translate:v3`, whose host is
    `translation.googleapis.com` in Discovery and `translate.googleapis.com` in the protos).
- **Reliability:**
  - For 1,387 of the 1,427 LRO matches (97%) and 6,553 of 6,763 matches overall (97%), the RPC
    name starts with the Discovery verb (`create` → `Create…`, `patch` → `Update…`,
    `:cancel` → `Cancel…`).
  - The disagreements sampled are naming variants that are correct (`replaceAll` →
    `ReplaceAccessLevels`, `createAsync` → `CreateBucketAsync`).
  - 15 methods match two RPCs: the `sessions` methods of discoveryengine, defined in two
    services. None of them is an LRO.
  - An earlier version that regex-matched Discovery's `{+name}` paths produced wrong matches
    (`sandboxEnvironments.pause` → `PauseSchedule`), so those are matched only exactly.
- **Scripts:** `/tmp/claude-1001/-home-jerome-tmp-gcloud/2a9710fa-fce5-4910-969f-6e68a975b641/scratchpad/study/scripts/`
  - `run.sh` reruns everything; outputs are in `../out/*.txt`.
  - The googleapis clone is in `../clones/googleapis`.

## 1. Operation result types (`operation_info`)

The 2,397 methods returning the standard `Operation` include 438 polling methods
(`*.operations.get` 314, `*.operations.wait` 124). These are served by the Operations mixin, have
no `operation_info` and need none. That leaves **1,959 methods that start an operation** (138
APIs).

| | Methods | Share of 1,959 | Share of 2,397 |
|---|---:|---:|---:|
| Path match to an RPC with `operation_info` | **1,427** | 72.8% | 59.5% |
| Path match to an RPC without `operation_info` | 0 | | |
| Unmatched | 532 (75 APIs) | 27.2% | |

- **APIs:** of the 138, 63 match fully, 39 partly, 36 not at all.
- **Where the 532 unmatched sit:**
  - **251 are in 31 APIs that have no proto at all** (no service with their host; cross-checked by
    package name, `crosscheck.py`): cloudidentity 35, apigee 31, gkeonprem 28, healthcare 20,
    cloudsearch 17, servicenetworking 16, firebase 12, looker 10, firebaseapphosting 10,
    firebasedataconnect 10, sasportal 9, …
  - **281 are in APIs that have protos**: aiplatform 65, contactcenterinsights 20,
    cloudresourcemanager 19, networkservices 14, appengine 12, managedidentities 11, storage 9, …
    - **49 are found by name** (`byname.py`: `<Verb><Singular(collection)>` in a service with the
      same host, same version preferred), all with `operation_info`.
      - 18 are in the same version, i.e. Discovery bindings that the proto lacks. Examples:
        appengine's `projects/*/locations/*/applications/…` paths against `apps/*` in the protos
        (10), and aiplatform's location-less `v1/reasoningEngines` (3).
      - 31 come from another version: 15 from `aiplatform.v1beta1` (`onlineEvaluators`,
        `memories`, `evaluateDataset`); 3 each from gkehub `v1beta`, networkconnectivity `v1beta`
        and networkservices `v1beta1`; 1 from composer `v1beta1`.
      - 6 storage methods (`anywhereCaches`, `rapidCaches`, `folders.rename`) map to
        `google.storage.control.v2.StorageControl`.
    - **232 are not found by the name heuristic.** Three spot checks (aiplatform `evaluationRuns`,
      cloudresourcemanager `capabilityConfigs`, composer `hibernate`) found no such RPC anywhere
      in googleapis.
- **`response_type` over the 1,427:**
  - `google.protobuf.Empty` 351 (25%);
  - 524 distinct strings otherwise, mostly the resource (`Instance` 35, `Cluster` 25, `Backup` 14,
    …).
- **`metadata_type`:** `OperationMetadata` (unqualified) 722, then API-specific types.
- **Resolution:** 1,005 of the 1,076 non-Empty response types, and 1,305 of the 1,417 non-Empty
  metadata types, resolve to a schema of the same Discovery document by name (bare name or
  package-prefixed). The rest are prefix conventions (apigateway's `Apigateway…`), `Struct` or
  `Any`, or types absent from the document (`resolve.py`).
- **For 6.5 (b) with (a) as the fallback:** typed results for 1,427 (plus 49 by name) of 1,959.
  - Where a type is found, it nearly always exists in the Discovery document already, so the
    annotation file needs only names.

## 2. Which Discovery APIs have protos

- **Protos per API:**
  - 177 of the 311 preferred APIs have a proto service with their host (170 with the same
    version). These include storage and searchads360, whose protos have no usable REST
    binding.
  - 174 have at least one method matched by path.
  - 179 have either: 9,520 of the 13,175 methods.
- **Methods matched by path:** 6,763 of 13,175 (51%).
  - Of the 6,412 unmatched, 1,844 are mixin methods (operations 1,183, IAM 472, locations 189),
    which the service YAMLs bind.
- **Largest APIs with no match:**

  | API | Methods |
  |---|---:|
  | apigee | 374 |
  | dfareporting | 218 |
  | displayvideo | 178 |
  | healthcare | 154 |
  | androidpublisher | 149 |
  | tagmanager | 106 |
  | classroom | 105 |
  | searchads360 | 100 |
  | walletobjects | 99 |
  | storage | 86 |
  | youtube | 83 |
  | gkeonprem | 79 |
  | gmail | 79 |
  | cloudidentity | 70 |
  | drive | 64 |
  | dns | 51 |

  `searchads360`'s 100 have protos with the same host but no matching path. Workspace, Ads and
  Firebase are largely absent.
- **The five big APIs:**

  | API | Protos in googleapis | Discovery methods matched |
  |---|---|---:|
  | Compute `compute:v1` | `google/cloud/compute/v1/compute.proto` header: "Generated by the disco-to-proto3-converter. DO NOT EDIT! Source Discovery file: compute.v1.json, revision 20261106". 1,011 RPCs, all with HTTP; 0 `operation_info`; 503 `google.cloud.operation_service` and 4 `operation_polling_method` (extended operations). | 1,004 / 1,018 |
  | Storage `storage:v1` | `google/storage/v2/storage.proto`: 24 RPCs, **0** HTTP bindings (gRPC API; `google.api.routing` only). `google/storage/control/v2`: 39 RPCs, 19 with HTTP, 7 `operation_info`. | 0 / 86 |
  | BigQuery `bigquery:v2` | `google/cloud/bigquery/v2`: 48 files, 36 RPCs, all with HTTP; no `operation_info` (jobs are not LROs). `py_gapic_library` uses `transport = "rest"`. | 36 / 47 |
  | Cloud SQL `sqladmin:v1` | `google/cloud/sql/v1`: 19 files, 92 RPCs, all with HTTP; no `operation_info` (its own `Operation`). | 85 / 85 |
  | GKE `container:v1` | `google/container/v1/cluster_service.proto`: 37 RPCs, all with HTTP (zones and locations bindings); no `operation_info`. | 70 / 71 |

  - Compute's protos are derived from Discovery. DNS has no protos at all. The Rust SDK generates
    both from Discovery directly (below).
  - So for the REST-first APIs the protos add nothing: Compute is Discovery restated, Storage v2
    is another API, and Cloud SQL and GKE have API-specific operations with no type annotation.

## 3. Requiredness and unions (sample of 5 APIs)

Packages: `google.pubsub.v1`, `google.cloud.secretmanager.v1`, `google.cloud.run.v2`,
`google.cloud.aiplatform.v1`, `google.spanner{,.admin.database,.admin.instance}.v1`.
Measured by `required.py`.

| API | Messages | Fields | `REQUIRED` | `oneof` groups (fields) | proto3 `optional` |
|---|---:|---:|---:|---:|---:|
| pubsub | 102 | 312 | 77 | 19 (47) | 1 |
| secretmanager | 44 | 128 | 34 | 4 (7) | 1 |
| run v2 | 106 | 607 | 66 | 11 (25) | 17 |
| aiplatform | 1,264 | 3,887 | 851 | 131 (341) | 232 |
| spanner | 186 | 659 | 128 | 22 (54) | 0 |
| **Total** | 1,702 | 5,593 | 1,156 | 187 (474) | 251 |

- **Matched schemas:** 1,236 messages match a Discovery schema by name (bare, or with the
  `GoogleCloudAiplatformV1` prefix; nested messages concatenated). That gives 4,245 field/member
  pairs.
- **Required agreement on those pairs:**
  - both `REQUIRED` and `Required.`: 559;
  - proto only: 1 (spanner `ReplicaSelection.location`);
  - Discovery only: 2 (aiplatform `EmbedContentRequest.model`/`content`, whose proto comment says
    "Required." without the annotation).

  That is **99.5% agreement** among members required in either source, and 99.93% over all
  pairs.
- **Output only:** `OUTPUT_ONLY` against `readOnly` or the `Output only.` prefix: 910 both, 1
  proto only, 6 Discovery only.
- **Where the other `REQUIRED` fields are:**
  - 421 are in `*Request` messages that Discovery flattens into parameters (where `required: true`
    exists);
  - 34 are in other unmatched messages;
  - the remaining 141 are presumably among the 155 proto fields with no member of that name in
    the Discovery schema (not broken down).
- **Conclusion:** for APIs that have protos, the `Required.` and `Output only.` prefixes already
  carry `field_behavior`. The descriptions are the proto comments, and the convention (AIP-203,
  from memory) asks for both. Requiredness is not a reason to read the protos. **`oneof` is:**
  - 187 groups in the sample;
  - 172 of them in messages that appear in Discovery, where they show up only as independent
    optional members.

## 4. Streaming RPCs with HTTP bindings

- **Across googleapis (`streaming.py`):**
  - server-streaming: 72 RPCs, 68 with HTTP bindings;
  - bidirectional: 76 RPCs, 13 with HTTP bindings;
  - client-streaming: 5 RPCs, 3 with HTTP bindings.
- **Server-streaming with HTTP, by package family:**

  | Package family | RPCs |
  |---|---:|
  | aiplatform | 13 |
  | firestore | 6 |
  | bigtable | 6 |
  | spanner | 4 |
  | discoveryengine | 4 |
  | retail | 3 |
  | geminidataanalytics | 3 |
  | ces | 3 |
  | bigquery.storage | 3 |
  | generativelanguage | 3 |
  | maps.routes | 2 |
  | dialogflow.cx | 2 |
  | admob | 2 |
  | biglake.hive | 2 |
  | actions.sdk | 2 |

  Then 1 each: watcher, maps.routing, resultstore, datacatalog.lineage, googleads, searchads360,
  spanner.adapter.
- **Preferred Discovery methods matched to a streaming RPC: 35, in 10 APIs.** Only 2 of them
  (AdMob reports) have `streamingType` in Discovery.
  - 31 are server-streaming, for example:
    - `aiplatform…streamGenerateContent` → `PredictionService/StreamGenerateContent`;
    - `…serverStreamingPredict`, `…streamRawPredict`;
    - `spanner…sessions.executeStreamingSql`, `streamingRead`, `batchWrite`;
    - `firestore…documents.runQuery`, `runAggregationQuery`, `batchGet`, `executePipeline`;
    - `discoveryengine…streamAnswer`, `streamAssist`;
    - `dialogflow…serverStreamingDetectIntent`.
  - 4 are bidirectional in gRPC but bound to REST: `firestore…documents.listen`,
    `firestore…documents.write`, `logging.entries.tail`, `aiplatform…featureViews.directWrite`.
- **35 is a lower bound.** 12 more Discovery methods have "stream" in their name but no proto
  match, e.g. `aiplatform.reasoningEngines.streamQuery` (location-less path),
  `ces…message.stream`, `youtube.liveChat.messages.stream`.

## 5. Claims checked

| Claim | Verdict | Source |
|---|---|---|
| Go "API client libraries" are generated from Discovery | **Verified** | `google-api-go-client` README: "auto-generated Go libraries from the Google Discovery Service's JSON description files"; it sends Cloud users to the Cloud Client Libraries. |
| Java | **Verified** (from the generator input) | `google-api-java-client-services` README: generation takes `discovery-artifact-manager/discoveries/<api>.json`. |
| PHP | **Verified** | `google-api-php-client-services/generator/README.md`: `python3 -m googleapis.codegen --api_name=… --api_version=…` (the Discovery code generator). |
| Python | **Verified, with a nuance** | `google-api-python-client` is not generated code: `discovery.build()` builds the client at run time from Discovery documents bundled in the package (since 2.0). The README says it is "in maintenance mode" and recommends the Cloud Client Libraries. |
| Rust SDK generates from protos | **Mostly** | `google-cloud-rust/librarian.yaml` (2026-12-01): 241 crates. Sources pinned: googleapis, protobuf, discovery (`discovery-artifact-manager`), conformance and showcase. `specification_format: discovery` for `google-cloud-compute-v1` and `google-cloud-dns-v1` (with `pollers` for their operations), `openapi` for one crate (`secretmanager-openapi-v1`), protobuf for the rest. |
| Rust transport | **HTTP/JSON by default** | 237 of the generated crates enable `gax-internal`'s `_internal-http-client` (reqwest). 19 also enable `_internal-grpc-client` (tonic): those with streaming RPCs (aiplatform, speech, texttospeech, dialogflow, discoveryengine, logging, retail, …), and, as far as inspected, only for those RPCs: in `transport.rs`, aiplatform has 16 call sites through `grpc_inner` against 591 through the reqwest `inner`, and logging has 2 against 41 (inferred to be the streaming RPCs; texttospeech's `streaming_synthesize` is the one read). The hand-written `storage`, `pubsub`, `spanner`, `firestore` and `bigquery` crates also enable gRPC. |
| Go, Java and Python Cloud client libraries default to gRPC | **Verified** | Go: `secretmanager/apiv1` has `NewClient` ("based on gRPC") and a separate `NewRESTClient`. Java: `SecretManagerServiceSettings.newBuilder()` uses `defaultTransportChannelProvider()` = `defaultGrpcTransportProviderBuilder().build()`; REST is `newHttpJsonBuilder()`. Python: `get_transport_class()` returns the first registered transport, `grpc`; `rest` must be requested. |
| How the GAPIC libraries are built | Measured | googleapis `BUILD.bazel` (`transport.sh`): Go 409 `grpc+rest`, 34 `grpc`, 8 `rest`; Java 401 / 45 / 9; Python 420 / 84 / 6. So REST is generated for most APIs; gRPC-only remains for 7% (Go), 10% (Java) and 16% (Python). |
| Spanner emulator serves REST | **Verified** | `cloud-spanner-emulator` README: gRPC on 9010, REST on 9020; REST is a grpc-gateway in front of the gRPC server. |
| Firestore emulator serves REST | **Verified** | Firebase docs, "Connect your app to the Cloud Firestore Emulator": "provides a REST endpoint", `http://localhost:8080/v1/projects/{project_id}/databases/{database_id}/documents/...`. |
| `fake-gcs-server` serves the JSON API | **Verified from source** | `fakestorage/server.go` routes `/storage/v1/b…` (buckets, objects, ACLs, compose, rewrite, notifications), `/upload/storage/v1/b/{bucket}/o` (including resumable) and `/batch/storage/v1`. Plus a partial XML API and an `internal/grpc` server. The README itself does not say "JSON API". Active: last push 2026-11-30. |
| Pub/Sub emulator serves REST | **Third-party evidence only** | The official emulator page never mentions REST or gRPC (its Java sample uses a gRPC channel). A Stack Overflow answer shows `PUT http://localhost:8085/v1/projects/…/topics/…` working against it. |
| Datastore emulator serves REST | **Not verified** | The official page says nothing about the protocol. Its environment variables include `DATASTORE_HOST=http://…`, which only hints at HTTP. |

## Not verified

- Pub/Sub and Datastore emulators over REST: no official statement found. Check by running them
  (`gcloud beta emulators … start`, then a `curl`).
- The wire format of server-streaming methods over REST (a JSON array streamed incrementally; SSE
  with `alt=sse` for Vertex AI): from memory, not checked here.
- Whether the 31 `operation_info` found in another version (mostly `v1beta1`) are right for the
  `v1` Discovery methods.
- Whether all 232 LRO methods without a name match really lack a public RPC (3 spot checks only),
  and whether unpublished protos exist for them.
- The scanner is not protoc: types are not resolved across imports, and unusual option syntax
  would be missed. The grep cross-checks above bound the error to a handful of cases.
