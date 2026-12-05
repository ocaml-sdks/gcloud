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

Since 2026-12-05 (the packaging decision, `dev/RELEASE.md` decision 3)
there is no `gcloud-api-compute`: `checks/compute` and `test/io` use the
private subset `test/apis/compute` (`gcloud_compute_v1`, the 25 methods
they call, `gen/methods/compute.v1`), and CI's `whole-apis` job
generates and compiles the whole API.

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
   document is that of a dated API version (`2026-11-01`), while gcloud's
   requests got Compute's legacy `v1`. Fixed: the generated operations
   send the version (`x-goog-api-version`; "API versions", below).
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
4. **Names** (fixed in openapi-gen `f1b292b`, the rule narrowed in
   `7668ce7`, pinned since): the generator's `snake` split an acronym
   before its last capital when a lowercase letter followed, so Compute's
   `IPv4Range`, `gatewayIPv4`, `externalIPs`, `internalIPs` were
   `i_pv4_range`, `gateway_i_pv4`, `external_i_ps`, `internal_i_ps`.
   Since `f1b292b` they are `ipv4_range`, `gateway_ipv4`, `external_ips`,
   `internal_ips` (`Network`, `PreservedState`,
   `StatefulPolicyPreservedState`), the only names of the packaged APIs
   that changed (`gen/gen-api.sh`: 6 files of `api/compute`; enum
   constructors keep the API's spelling). `f1b292b` kept an acronym in
   one word before any one-letter suffix; `7668ce7` only before a plural
   `s` (`IPs`, `URIs`) or a version `v` followed by a digit or a capital
   (`IPv4`, `CVSSv3`), with `DoS` and `DDoS` by name. Over the 523
   Discovery documents of 2026-12-01 (105,386 distinct names, enum
   values included): 54 names in mixed case changed from the earlier
   rule to `f1b292b` (51 schema, member and parameter names, a resource,
   two enum values); 9 of them stay changed in `7668ce7` (`CVSSv3`, `CascadeLogicalDBsRule`,
   `IPs`, `IPv4Range`, `ServiceExternalIPsConfig`, `URIs`, `externalIPs`,
   `gatewayIPv4`, `internalIPs`: `cvssv3`, `cascade_logical_dbs_rule`,
   `ips`, ...), and the other 45 are back to their earlier form, among
   them the three that read worse under `f1b292b` (`LfA2aV1*`:
   `lf_a2a_v1_*`; `XPSTf*Format`: `xps_tf_*`; `sKAdNetwork...`:
   `s_k_ad_network`) but also `IaC` (`ia_c`, `iac` in `f1b292b`) and
   `A2ASkill` (`a2_a_skill`, was `a2a_skill`), `mcstGPg` and
   `providerEOn`. Of the 245 enum values in capitals that `f1b292b`
   changed (`A2A_AGENT`: `a2a_agent`), all are back (`a2_a_agent`);
   gcloud's constructors keep the API's spelling either way. No name
   differs from both earlier rules. Of the packaged APIs' 23 documents,
   only the four Compute members differ from the earlier rule, none from
   `f1b292b` (the regeneration changes no `.ml`). Two names of an object,
   a method or a schema list that give one: none new; under each rule the
   same 18, Compute's schemas `HTTPHealthCheck` and `HttpHealthCheck`
   (and `HTTPS...`, `Https...`) in its 9 documents, which differ only in
   case (`Http_health_check` and `Http_health_check2` in `compute:v1`).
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
- **gcloud sent no version** (until the change below): `gen/src`
  ignored a method's `apiVersion`, so the generated operations reached
  the legacy `v1` while their types, methods and parameters are
  `2026-11-01`'s. Google's Go client, generated from the same document,
  sends `x-goog-api-version: 2026-11-01` with every Compute method
  (`google-api-go-generator/gen.go`: a method's `apiVersion` becomes that
  header). Of the 23 packaged APIs, only Compute's document has
  `apiVersion`; of the 523 documents of the Discovery directory
  (2026-12-01), 6, all Compute's dated ones, each uniform: `compute
  2026-09-01` (1,019 methods), `2026-10-01-preview` (1,092),
  `2026-11-01` (1,025), `2026-12-01-preview` (1,047), and the aliases
  `stable` (`2026-11-01`) and `preview` (`2026-10-01-preview`, not the
  newer December preview). `compute v1` there has `serviceVersion: v1`
  and no method `apiVersion`; no other document has either.

Live before the change (`checks/compute`, "api versions", Lwt and Eio, 0
failures each; the whole check, instance included, nothing left):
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

Nothing to add for `returnPartialSuccess`: the dated versions dropped
it and make partial results the default. What the SDK lacked was the
version its document describes.

### Sending the version (2026-12-05, done)

- **The generator** sends a method's `apiVersion` as the header
  `x-goog-api-version`, as Google's Go generator does. Discovery's front
  end keeps it in the method's `extra` (`Discovery.extra.api_version`,
  and `x-google-apiVersion` on the operation, for its docs: "API
  version: `2026-11-01`"); the driver writes it as a constant header of
  the operation: `~headers:[ ("x-goog-api-version", "2026-11-01") ]` in
  its `Gcloud_runtime.make` (`main.ml`, `custom_responses`: an
  openapi-gen operation has no constant headers, its only header
  arguments being header parameters, which Discovery has none of, and
  the content type of `+json` bodies; so such a method's response becomes
  a `Custom_response` whose arguments start with `~headers`, the driver
  failing on a method that would have headers of its own). Not a runtime
  table by root URL: Compute's nine documents of the directory (`v1`,
  `beta`, `alpha`, the dated ones and their aliases) share one, the dated
  ones and `v1` their service path too, and the version is per method.
- **Overrides.** The header is the operation's, so the existing rules
  apply: `Gcloud_runtime.with_headers` and a runner's `run ~headers`
  (`Openapi_runtime.add_headers`) replace a header of the same name in
  any case, the runner's last; one header is sent (offline,
  `test/io`, and the generator's test). As in Google's Go client, whose
  call headers are set after the version (`gensupport.SetHeaders`). A
  client had no default headers then (a client header, since: below,
  "Per client").
- **Operations.** The poller written for a method gets its version
  (`Operation.self_link ~headers`, `Operation.standard ~headers`, new):
  `Operation.get` (Compute's `POST .../wait`, `GET` for organization
  operations) and `cancel` send it, so an operation started under
  `2026-11-01` is polled under it. A call's override does not reach the
  polls (the poller is in the response's codec): they keep the method's
  version; `Operation.get o` with `with_headers` polls under another.
- **Media** (Compute has none; the generator's test): the metadata, simple,
  multipart and resumable-start requests are built from the method's
  operation and carry it, as do downloads; the requests to a resumable
  session URI do not, as in Go (`gensupport.ResumableUpload` sets its own
  headers only).
- **Generated** (`gen/gen-api.sh`, twice the same): `api/compute/v1`
  only, 262 files (the 131 resources' `.ml` and `.mli`), 4,629 lines
  added, 518 removed: per method (1,025) the header and a docs paragraph,
  per operation-returning method (518) the poller's header.

Live after the change (`checks/compute`, Lwt and Eio, 0 failures each,
the instance included; nothing left, nor in a listing of the project
afterwards), against a
run of the same check before it (both runs dumping every raw response,
`GCLOUD_CHECK_DUMP`):

| call | before | after |
|---|---|---|
| generated operations | no `x-goog-api-version` | `2026-11-01`, their polls too |
| `sslPolicies.getIamPolicy` (missing), as generated | 404 `NOT_FOUND` "Method: compute.v1.SslPoliciesService.GetPolicy not found for api_version: v1" | 404 "The resource ... was not found" (`notFound`, no `status`): the method known |
| the same with `with_headers` `v1`, or the header removed | the same 404 "not found for api_version: v1" | the same |
| aggregated list, with `X-Goog-Api-Version: v1` (other case), `v1` with `returnPartialSuccess=true`, `2026-09-01`, none | 130 scopes, `kind id items selfLink` | the same |
| version `1999-01-01` | 400, supported versions `[v1, 2026-12-01-preview, 2026-11-01, 2026-10-01-preview, 2026-09-01]` | the same |

The other responses (zones, regions with their 113 quotas,
machine types, networks, disks, instances, every operation as first
answered) have the same members before and after (every member path
compared) and, for the reads, the same values; no `unreachables` in
the aggregated lists (every scope answered). Errors kept their shapes
(404, 409, 400 with `ErrorInfo` and `LocalizedMessage`, the attached
disk, the firewall on a deleted network, the failed quota operation
with its `quotaInfo`): the logs differ only in the version lines, the
`getIamPolicy` answer and which fingerprints Compute wrote with `-` or
`_`. The operations' timings, before and after (Lwt; Eio):
networks.insert 11.3 and 12.6 s; 12.8 and 10.4 s; networks.delete 24.6
and 19.7 s; 21.6 and 23.2 s; instances.insert 9.6 and 10.0 s; 10.7 and
25.3 s (one wait of 23.9 s, where the earlier runs took 9 to 14 s; 9.2
s in the next Eio run, below); instances.delete 134.2 and 137.2
s; 137.6 and 137.9 s (two waits each). So, for what this check calls, the dated
interface answers as the legacy one did, and the document's own
methods now resolve. A failure under the dated version would show only
where the two differ: the 7 methods `v1` lacks, the members and enum
values it lacks (not met here), partial aggregated lists (no scope was
unreachable).

The check then asserts what was only printed: the generated operations
send `2026-11-01`, `getIamPolicy` as generated is a method of the
version sent (no "api_version" in its error), an unknown version is
refused with 400, and a filter (`zones.list`, `name eq
europe-west1-.*`, the form of the listings at the end) gives the same
zones, 3, under the version sent and under `v1`: a third run, Lwt and
Eio together, 0 failures each, nothing left (instances.insert 8.5 and
9.2 s, instances.delete 140.6 and 136.0 s).

### Per client (2026-12-05, branch `runner-additions`)

The runners' clients now take `?headers` (`port.md`, "Client headers and
the body reader"): a client header `x-goog-api-version` replaces the
generated one on every request of the client, the polls of its
operations included, and `Gcloud_runtime.with_headers`' too (upstream
adds client headers to the operation after them); a call's `run
~headers` replaces it. Offline: `test/io` "client headers" (one header
sent, the client's, on a call, both pages of `zones.list`, an insert and
its polls; `run ~headers` above it).

`checks/compute`'s "api versions" part adds `sslPolicies.getIamPolicy`
on a missing policy through a second client of the same credentials made
with `~headers:[ ("x-goog-api-version", "v1") ]`, and checks the legacy
404. The check has no read-only mode (`GCLOUD_CHECK_COMPUTE_INSTANCE=no`
still creates the network and the disk), so it ran whole, once, with Lwt:
0 failures; that call answered 404 `NOT_FOUND` "Method:
compute.v1.SslPoliciesService.GetPolicy not found for api_version: v1",
as `with_headers` `v1` does, where the generated version gets "The
resource ... was not found"; the rest as in the runs above
(networks.insert 11.1 s); nothing left (the check's listing and
`leftovers.sh`). Eio: compiled, not run live.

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
