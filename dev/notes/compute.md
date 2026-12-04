# Compute Engine, live (2026-12-04)

The generated `gcloud-api-compute.v1` had never been called live (the
API was not enabled in the test project until this day). `checks/compute`
(`scenario.ml`, `live_lwt.exe`, `live_eio.exe`) in `<test-project>`, zone
`europe-west1-b`, user credentials, OCaml 5.4, curl backend for Lwt. Six
runs, each with the instance: Lwt and Eio three times each as the
scenario grew; the last two (the committed scenario) 0 failures each. The
first Lwt run counted 1 failure, the fingerprints' alphabet (finding 3),
taken as a mismatch until `setLabels` showed Compute accepts it. Figures
below from the last two runs unless said, the project as `PROJECT`.

## What ran

- **Pages.** `zones.list`: 130 zones; by pages of 20, 8 pages
  (20+20+20+16+20+13+13+8: Compute's pages may be short before the
  last); `all`, `fold_pages` and the runner's iterator (25 items across
  two pages) agree.
- **Reads.** `zones.get` (status `UP`, `id` an int64 sent as a string),
  `regions.get` (113 quotas, `limit` and `usage` doubles, 2 not integral;
  every quota metric known to the generated enum), `machineTypes.get`
  `e2-micro` (2 shared vCPUs, 1024 MB, `maximumPersistentDisksSizeGb` an
  int64 string). Each response decoded and encoded back: the same JSON,
  but for the fingerprints (below).
- **Aggregated lists** (items a map scope -> scoped list; a page's items
  are the map's bindings). `machineTypes.aggregatedList` with `filter=name
  = e2-micro`: one page of 500 gives 130 scopes, 127 machine types, 3
  scopes with a warning only. By pages of 10: 13 pages, each of 130
  bindings (every scope, those without items on the page with a warning
  only), 10 machine types per page (`maxResults` counts the items), 7 on
  the last: `all` gives 1,690 bindings for 130 distinct scopes. Right, but
  a caller must merge the bindings by key and skip the warnings
  (`doc/generated-api.md` says so now). `instances.aggregatedList` with
  `name = ` the check's instance: 132 scopes, the instance under
  `zones/europe-west1-b`.
- **Operations** (Compute's own `Operation`, not google.longrunning:
  `Gcloud_runtime.Operation.self_link ~wait:true`, polled with
  `POST .../operations/NAME/wait`): every insert and delete answered an
  operation `RUNNING`; the runner's `Operation.wait` sent the blocking
  wait at once (no sleep before it), and returned the typed `Operation.t`
  once `DONE`:

  | operation | scope | Lwt | Eio |
  |---|---|---|---|
  | `networks.insert` (custom mode) | global | 10.7 s, 1 wait | 13.0 s, 1 wait |
  | `networks.delete` | global | 21.6 s, 1 wait | 21.1 s, 1 wait |
  | `disks.insert` (10 GB `pd-standard`) | zonal | 0.9 s, 1 wait | 1.0 s, 1 wait |
  | `disks.setLabels` (5 each) | zonal | about 1 s each | about 1 s each |
  | `disks.delete` | zonal | 0.4 s, 1 wait | 0.5 s, 1 wait |
  | `instances.insert` (`e2-micro`) | zonal | 14.4 s, 1 wait | 9.4 s, 1 wait |
  | `instances.delete` | zonal | 135.3 s, 2 waits (118.2 s, 16.8 s) | 140.9 s, 2 waits (118.2 s, 22.2 s) |
  | `instances.insert` beyond the CPU quota | zonal | failed after a 3.6 s wait | the same |

  The wait method answers after about 2 minutes when not done; the
  runtime's poll timeout (150 s) is above it and the loop sends the next
  wait at once. The POST without a body is accepted by curl and
  cohttp-eio.
- **The instance**: `e2-micro`, a 10 GB `pd-standard` boot disk from
  `debian-cloud/debian-12` (auto-delete), the default network, no access
  config (no external IP), no service account: nothing beyond the default
  network needed; `RUNNING` when the insert's operation is done; its boot
  disk gone with it (404 after the delete).
- **Errors** (`Gcloud_runtime.Error (Api e)`): Compute's errors have no
  `status` (`e.status = None`) and the older `errors[]`:
  - 404 `instances.get` of a missing instance: `errors[]`
    `global/notFound`, no details;
  - 409 `networks.insert` of an existing name: `global/alreadyExists`;
  - 400 an invalid name: `global/invalid`, details `ErrorInfo` (reason
    `INVALID_FIELD_VALUE`, domain `compute.googleapis.com`) and
    `LocalizedMessage`;
  - deleting the instance's attached boot disk: 400 at once
    (`resourceInUseByAnotherResource`), not a failed operation;
  - a firewall rule on a deleted network: 404 at once (`notFound`), not a
    failed operation;
  - an instance with a T4 GPU (an earlier version of the probe, Eio
    once): 400 at once, "Your billing account is currently in the free
    tier where non-TPU accelerators are not available" (`badRequest`);
  - an `n2-standard-48` while the project's `CPUS_ALL_REGIONS` is 32 (the
    probe runs only below 48, so nothing can be created): the insert
    answers an operation `RUNNING`, whose wait returns it `DONE` with an
    error: `Gcloud_runtime.Error (Operation_failed {error; _})`, `error`
    from Compute's shape (`Operation.self_link_error`): `code` 403 (the
    operation's `httpErrorStatusCode`), message "Quota 'CPUS_ALL_REGIONS'
    exceeded.  Limit: 32.0 globally.", `errors[]` reason
    `QUOTA_EXCEEDED` (from `code`), no location, one detail. The first
    live failed operation of a `self_link` poller.

## Findings

1. **Aggregated lists by pages** repeat every scope on every page (above).
   Not a bug of the pages helper (it gives the bindings of each page, as
   documented); the guide now says to merge by key.
2. **`returnPartialSuccess` and API versions**: the descriptions of 52
   of the 53 `aggregatedList` methods recommend `returnPartialSuccess`,
   which the document does not declare. Not a gap of the generator: the
   document is that of a dated API version, while gcloud's requests get
   Compute's legacy `v1` ("API versions", below).
3. **Fingerprints** (`format: byte`: `Instance.fingerprint`,
   `labelFingerprint`, `NetworkInterface.fingerprint`, ...): Compute
   writes them in the URL-safe alphabet (`bsEY83_K7og=`); the codec
   (`Gcloud_runtime.base64`) reads either and writes the standard one
   (`bsEY83/K7og=`). Compute takes the standard one back: `disks.setLabels`
   with the label fingerprint as decoded, until Compute's text had a `-`
   or `_` (the fifth, in every run: the fingerprint is a hash of the
   labels), accepted every time. The check's shape comparison
   reports these as "the same bytes, in the standard alphabet", not as a
   mismatch.
4. **Names** (fixed in openapi-gen `f1b292b`, pinned since): the
   generator's `snake` split an acronym before its last capital when a
   lowercase letter followed, so Compute's `IPv4Range`, `gatewayIPv4`,
   `externalIPs`, `internalIPs` were `i_pv4_range`, `gateway_i_pv4`,
   `external_i_ps`, `internal_i_ps`. An acronym followed by a one-letter
   suffix now stays one word: `ipv4_range`, `gateway_ipv4`, `external_ips`,
   `internal_ips` (`Network`, `PreservedState`,
   `StatefulPolicyPreservedState`), the only names of the packaged APIs
   that changed (`gen/gen-api.sh`: 6 files of `api/compute`; enum
   constructors keep the API's spelling). Over the 523 Discovery documents
   of 2026-12-01, 54 schema, member and parameter names change, among
   them `URIs` (`uris`), `CVSSv3` (`cvssv3`), `IaC` (`iac`), `A2ASkill`
   (`a2a_skill`), and three that read worse (for upstream): `LfA2aV1*`
   (`lfa2a_v1_*`, was `lf_a2a_v1_*`), `XPSTf*Format` (`xpstf_*`, was
   `xps_tf_*`), `sKAdNetwork...` (`s_kad_network`, was `s_k_ad_network`);
   no two names of an object, a method or a schema list became one.
5. **A failed operation's details** are Compute's own shape: each item
   of `error.errors[].errorDetails` is an object of one member,
   `errorInfo`, `quotaInfo`, `help` or `localizedMessage` (live:
   `{"quotaInfo": {"metricName": "compute.googleapis.com/cpus_all_regions",
   "limitName": "CPUS-ALL-REGIONS-per-project", "limit": 32, "dimensions":
   {"global": "global"}}}`), not a `google.rpc` detail with `@type`, so
   `Gcloud_runtime.Details.of_error` gives `Other` (the raw object).
   `quotaInfo` has no `google.rpc` counterpart; the typed
   `Gcloud_compute_v1.Operation.t` decodes the items
   (`Operation_error_errors_item_error_details_item`). Mapping
   `errorInfo` (whose metadata member is `metadatas`), `help` and
   `localizedMessage` to `Details` would be possible, but none was seen
   live in an operation: left, noted. (Errors of the request itself, as
   the 400 above, come as `google.rpc` details and decode.)
6. Nothing wrong found in the operations, the errors, the int64 strings
   (ids, sizes), the doubles (quotas), the enums (statuses, quota
   metrics, all known) or the oneofs met (none in these resources'
   responses).

## API versions (2026-12-05)

Compute has dated API versions since 2026-09-29 (release notes of that
day: "Interface-based versioning (IBV) for the Compute Engine API is now
generally available"; "Compute Engine API version `2026-09-01` is now
generally available. In this version, `aggregatedList` methods return
partial results by default when a scope is unreachable. The
`returnPartialSuccess` query parameter is no longer available in
`aggregatedList` and `list` methods").

- **Selecting one** (Compute's versioning guide and its announcement on
  Google's blog): per request, the header `X-Goog-Api-Version:
  YYYY-MM-DD` or the query parameter `$apiVersion`; the base
  path stays `/compute/v1/`; no project setting. A request with neither
  gets the legacy `v1` (channel-based versioning), still the default and
  "fully supported", with no end date announced; there
  `returnPartialSuccess` exists and is false by default. Stable dated
  versions come quarterly and have no end of support yet; previews
  (`-preview`) last a year. Live, the versions accepted:
  `v1, 2026-12-01-preview, 2026-11-01, 2026-10-01-preview, 2026-09-01`.
- **Our document is a dated version.** `gen/spec/compute.v1.json`
  (discovery-artifact-manager `57da9a3`, revision 20261106) is version
  `2026-11-01` under the name `v1`: `serviceVersion` `2026-11-01`, each
  of its 1,025 methods with `apiVersion: 2026-11-01`; but for `id` and
  `version`, it is the document that
  `compute.googleapis.com/$discovery/rest?version=2026-11-01` serves. It
  declares no `returnPartialSuccess` (52 `aggregatedList` descriptions
  still recommend it: stale text); its 71 list responses have
  `unreachables` ("Output only"), generated as `unreachables : string
  list option`.
- **The Discovery service's `v1`** (`www.googleapis.com/discovery/v1/apis/
  compute/v1/rest`, same revision; what `gcloud-gen-fetch compute v1
  live` gets, the default being discovery-artifact-manager's) is the
  legacy `v1`: no `apiVersion`; `returnPartialSuccess` declared on 203
  methods (120 `list`, 53 `aggregatedList`, 30 other listings); without
  what `2026-11-01` adds, such as `sslPolicies` and `regionSslPolicies`'
  `getIamPolicy`, `setIamPolicy`, `testIamPermissions`,
  `interconnects.setName`, members (`ForwardingRule.IPAddresses`,
  `BackendService.dynamicForwarding`, `Disk.sourceMachineImage`, ...) and
  values of 9 enums (`Commitment.type`'s `MEMORY_OPTIMIZED_X5_*`, ...).
- **gcloud sends no version.** `gen/src` ignores a method's `apiVersion`,
  so the generated operations reach the legacy `v1` while their types,
  methods and parameters are `2026-11-01`'s. Google's Go client,
  generated from the same document, sends `x-goog-api-version:
  2026-11-01` with every Compute method (`google-api-go-generator/gen.go`:
  a method's `apiVersion` becomes that header). Of the 23 packaged APIs,
  only Compute's document has `apiVersion`; of the Discovery service's
  documents, only Compute's dated ones.

Live (`checks/compute`, "api versions", Lwt and Eio, 0 failures each;
the whole check, instance included, nothing left):
`machineTypes.aggregatedList` (`name = e2-micro`, one page):

| request | answer |
|---|---|
| as generated (no version) | 130 scopes; members `kind id items selfLink`: no `unreachables` |
| `returnPartialSuccess=true` | the same |
| `returnPartialSucces=true` (misspelt) | the same: Compute ignores unknown query parameters |
| `returnPartialSuccess=maybe` (Eio only) | 400 `INVALID_ARGUMENT`, "Invalid value at 'header.return_partial_success' (TYPE_BOOL), \"maybe\"": the parameter is read |
| version `2026-09-01` | the same 130 scopes, no `unreachables` |
| version `2026-09-01`, `returnPartialSuccess=true` | the same: not refused |
| version `2026-09-01`, `returnPartialSuccess=maybe` (Eio only) | the same 400: still read in that version |
| version `2026-11-01`, with or without `returnPartialSuccess=true` | the same |
| version `1999-01-01` | 400 `INVALID_ARGUMENT`, "Invalid API version '1999-01-01' provided. Supported API versions are [...]" |

and `sslPolicies.getIamPolicy` (a method of the dated versions only) on
a missing policy: without a version, 404 "Method:
compute.v1.SslPoliciesService.GetPolicy not found for api_version: v1";
with `2026-11-01`, 404 "The resource ... was not found", the method
known. So the header is honoured per request; Compute still reads
`returnPartialSuccess` in version `2026-09-01` (whether it changes
anything there cannot be seen while every scope answers); the generated
`unreachables` decodes (absent: no scope unreachable); and a method of
the document that `v1` lacks fails without the header (one tried, of
the 7).

**Conclusion.** Nothing to add for `returnPartialSuccess`: the dated
versions dropped it and make partial results the default. What the SDK
lacks is the version its document describes. Recommended: the generator
sends a method's `apiVersion` as `x-goog-api-version` with its
operation, as Google's Go generator does (for Compute, every operation
of `gcloud-api-compute.v1`, regenerated). That changes what Compute
answers to every call (partial aggregated lists by default, the
document's methods and members), so it needs the Compute check again;
left for a decision, not done here. Until then, a caller chooses per
call, `Gcloud_runtime.with_headers [ ("x-goog-api-version", "2026-11-01")
] op`, or per client (the runners' `~headers`); and on the legacy `v1`,
partial results with `{ op with query = ("returnPartialSuccess", "true")
:: op.query }`.

## Not run live

`Operation.cancel` (Compute has none), `requestId` retries, the
organization operations (`locations/global/operations`, polled with GET),
regional operations, `setLabels`/`setTags` on instances, Async (the
generated APIs' checks run with Lwt and Eio).

## Clean-up and cost

Each run deleted its network, disk and instance (the probes created
nothing: the quota probe's clean-up found the instance absent, 404); the
listing at the end (`name eq gcloud-ocaml-check-.*`: networks, firewall
rules, disks and instances, aggregated over zones): none left, and none
in a listing with `curl` afterwards. Cost: an `e2-micro` and its 10 GB
boot disk for about 3 minutes per run, a 10 GB disk for seconds: under a
cent per run, a few cents for the six.
