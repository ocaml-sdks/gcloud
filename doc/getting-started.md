# Getting started

## Installing

The packages are not released yet: pin them from this repository. Their
opam files pin the `openapi-*` packages they need (the generator, the
runtime and the runners, [openapi-gen](https://github.com/ocaml-sdks/openapi-gen),
not released either) to the commit this repository is tested with.

```sh
opam pin add -n git+https://github.com/ocaml-sdks/gcloud.git
opam install gcloud-lwt gcloud-api-storage   # for example
```

Pick what you need:

- a runner: `gcloud-lwt` (its backend is httpc unless the program links
  another: `openapi-lwt-cohttp` natively, `openapi-lwt-js` under
  js_of_ocaml and wasm_of_ocaml: see [JavaScript](javascript.md) for its
  pin), `gcloud-eio` (httpc) or `gcloud-async` (httpc): [The HTTP
  client](#the-http-client) below;
- the APIs: any API, generated in your project by `gcloud-gen`, the
  methods you call (a methods file, the Discovery document pruned to them,
  a dune rule: [Another API](#another-api) below, and [Generating the APIs
  you use](generating.md)); the eight the service layers use are also
  packages, one each: `gcloud-api-storage` (library `gcloud-api-storage.v1`,
  module `Gcloud_storage_v1`), `gcloud-api-pubsub`, `gcloud-api-bigquery`,
  `gcloud-api-secretmanager`, `gcloud-api-iamcredentials`,
  `gcloud-api-logging`, `gcloud-api-firestore`, `gcloud-api-datastore`;
- the service layers, if they cover what you do: `gcloud-services-lwt`
  (`-eio`, `-async`), for Cloud Storage, Pub/Sub, Secret Manager, BigQuery,
  Cloud Logging, Firestore and Datastore ([Service layers](services.md));
- `gcloud-auth-service-account` if you use service-account key files;
- `gcloud-auth-consent` and `openapi-oauth2-loopback` for a user's
  consent with your own OAuth client (Gmail, Drive, Sheets: [User
  credentials and Workspace
  APIs](authentication.md#user-credentials-and-workspace-apis)).

## Credentials

Programs find application default credentials as Google's libraries do
([Authentication](authentication.md)). On a development machine:

```sh
gcloud auth application-default login
gcloud auth application-default set-quota-project PROJECT
```

On Google Cloud (Compute Engine, GKE, Cloud Run, Cloud Functions), the
metadata server's service account is used, with nothing to configure.

## A first call

`dune`:

```dune
(executable
 (name main)
 (libraries gcloud-lwt gcloud-api-storage.v1 lwt lwt.unix))
```

`main.ml`, the buckets of the credentials' project:

<!-- example: readme.ml lwt -->
```ocaml
let main () =
  let open Lwt.Syntax in
  let* client = Gcloud_lwt.Client.default () in
  let* project = Gcloud_lwt.Client.project client in
  let project = Option.get project in
  let* buckets =
    Gcloud_lwt.all client (Gcloud_storage_v1.Buckets.list ~project ())
  in
  List.iter
    (fun (b : Gcloud_storage_v1.Bucket.t) ->
      print_endline (Option.value b.name ~default:"?"))
    buckets;
  Lwt.return ()

let () = Lwt_main.run (main ())
```

Operations (`Gcloud_storage_v1.Buckets.list ~project ()`) are values: they
describe a request and how to decode its answer, and a runner sends them
(`Gcloud_lwt.run` for one request, `all` and `items` for every page). They
take the client, then the operation; the client holds the settings, such
as the timeout, the retry policy or headers, and `Client.with_` gives a
client with others ([Calling the generated
API](generated-api.md#client-settings)); the calling form (names and
argument order) is the same in every SDK built on openapi-gen. The same with Eio
(`gcloud-eio`, `eio_main`):

<!-- example: readme.ml eio -->
```ocaml
let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let conn =
    Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
      ~clock:(Eio.Stdenv.clock env) ()
  in
  let client = Gcloud_eio.Client.default conn in
  let project = Option.get (Gcloud_eio.Client.project client) in
  Seq.iter
    (fun (b : Gcloud_storage_v1.Bucket.t) ->
      print_endline (Option.value b.name ~default:"?"))
    (Gcloud_eio.items client (Gcloud_storage_v1.Buckets.list ~project ()))
```

and with Async (`gcloud-async`), here Pub/Sub topics:

<!-- example: getting_started.ml async -->
```ocaml
open Async

let main () =
  Gcloud_async.Client.default () >>= fun client ->
  Gcloud_async.Client.project client >>= fun project ->
  Gcloud_async.all client
    (Gcloud_pubsub_v1.Projects.Topics.list
       ~project:("projects/" ^ Option.get project)
       ())
  >>| List.iter (fun (t : Gcloud_pubsub_v1.Topic.t) -> print_endline t.name)
```

Public data needs no credentials:

<!-- example: getting_started.ml anonymous -->
```ocaml
let main () =
  let open Lwt.Syntax in
  let client = Gcloud_lwt.Client.make Gcloud_runtime.Anonymous in
  let* page =
    Gcloud_lwt.run client
      (Gcloud_storage_v1.Objects.list ~bucket:"gcp-public-data-landsat"
         ~max_results:3 ())
  in
  List.iter
    (fun (o : Gcloud_storage_v1.Object.t) ->
      print_endline (Option.value o.name ~default:"?"))
    page.items;
  Lwt.return ()
```

## Another API

Any other API is generated in your project by `gcloud-gen` (`opam install
gcloud-gen`), with the methods you call. For Compute Engine's instances,
list the methods in a file, one Discovery id per line, and fetch the
Discovery document pruned to them (`compute.v1.json`, to commit with the
file):

```sh
printf 'instances.list\ninstances.get\n' > compute.methods
gcloud-gen --fetch compute v1 --methods compute.methods
```

A rule generates the library, as one module, `Compute`:

```dune
(rule
 (targets compute.ml compute.mli)
 (action
  (run
   gcloud-gen
   --methods
   %{dep:compute.methods}
   %{dep:compute.v1.json}
   -o
   compute)))

(library
 (name compute)
 (modules compute)
 (libraries gcloud.runtime jsont ptime))
```

and it is called as the packaged ones are: `Gcloud_lwt.all client
(Compute.Instances.list ~project ~zone ())`. [Generating the APIs you
use](generating.md) says more (what the pruned document keeps, costs, a
whole API); [examples/generate_subset](../examples/generate_subset/) is
this, complete, and [examples/workspace](../examples/workspace/) does the
same for Gmail, Sheets and Drive.

## The HTTP client

[httpc](https://github.com/ocaml-sdks/navette) sends the requests: with
Eio's runner, and as the default backend of Lwt's and Async's. With Lwt
and Async, one httpc client serves the whole program, made at its first
request (`Openapi_lwt_navette.client`, `Openapi_async_navette.client`);
with Eio, `Gcloud_eio.make` makes one (`~authenticator`, `~config`).
Their settings are httpc's defaults, but for plain `http`:

- TLS by ocaml-tls, with the system's CA certificates, read at the first
  `https` connection, so that a program that only speaks plain `http`
  (to an emulator) needs none: on Linux and the BSDs a bundle file
  (`SSL_CERT_FILE` names another), on macOS the keychains, on Windows
  the `ROOT` store, through `ca-certs`; the files of the directories of
  `SSL_CERT_DIR` as well, and `OCAML_EXTRA_CA_CERTS` names a file of
  certificates to trust too. When they cannot be read, every `https`
  request fails with a transport error. RSA keys under 2048 bits are
  refused, and so, before TLS 1.3, are key exchanges whose parameters the
  server chooses.
- Proxies from the environment, as curl reads it: `http_proxy` for
  `http` URLs, `https_proxy` or `HTTPS_PROXY` for `https` ones, else
  `all_proxy` or `ALL_PROXY`; the hosts of `no_proxy` or `NO_PROXY`
  directly. Uppercase `HTTP_PROXY` is ignored. `http://`, `https://`,
  `socks5://` and `socks5h://` proxies; the environment is read when the
  client is made.
- Plain `http` to any host as far as httpc is concerned: each gcloud
  client decides ([Plain http](#plain-http)).
- Connections kept and shared, at most 8 per host, HTTP/2 when the
  server chooses it (Google's do).
- `run` and the pages ask for compressed responses, which may then hold
  64 MiB once decompressed; downloads are not compressed.
- A request that httpc did not send (its connection failed before any
  byte of it went out, or an HTTP/2 server refused its stream unread) is
  sent again, whatever its method, as the client's retry policy allows
  ([Errors and retries](generated-api.md#errors-and-retries)).
- Each attempt has the client's timeout (`~timeout`), and opening a
  connection at most 20 s.

A program that wants other settings gives its own client before the
first request (with Lwt, linking `openapi-lwt.navette`). Such a client
keeps its own `cleartext` setting, httpc's default unless it says
otherwise: plain `http` to this machine and its local link only, on top
of what each gcloud client allows.

<!-- example: getting_started.ml http-client -->
```ocaml
(* More connections per host; plain http to any host, as the client made
   by default, so that ~allow_http alone decides. *)
let more_connections () =
  Openapi_lwt_navette.set_client
    (Httpc_lwt.create
       ~config:
         {
           Httpc.Client.default_config with
           max_connections = 16;
           cleartext = Cleartext_anywhere;
         }
       ())
```

### Plain http

A base URL written `http://` by mistake would send requests, and their
credentials, unencrypted. So, unless the client is made with
`~allow_http:true` (`Client.make`, `Client.of_credentials`,
`Client.default`):

- a request with credentials (a token, an API key) goes over plain `http`
  only to this machine: `localhost`, a name ending in `.localhost`,
  `127.0.0.0/8`, `[::1]`. Any other host fails with `Invalid_argument`
  before a token is fetched;
- a request without credentials (an `Anonymous` client, `Client.with_
  ~credentials:false`) goes over plain `http` to this machine and its
  local link (`169.254.0.0/16`, `fe80::/10`). Any other host fails with
  a transport error, before anything is sent;
- every redirect to a plain `http` URL is checked again: to another host
  than this machine or its local link, it fails with a transport error
  (a redirect from `https` to `http` fails anyway, with `Redirected`).

Host names are not resolved for these rules: a name that stands for a
local address is another host. With `~allow_http:true`, plain `http`
goes to any host, credentials included: for an emulator in another
container. `Gcloud_pubsub_lwt.emulator_client` and its likes make such a
client for `PUBSUB_EMULATOR_HOST`.

The credentials themselves (`Gcloud_auth`) use plain `http` to any host
for the metadata server (`metadata.google.internal`, or
`GCE_METADATA_HOST`; `169.254.169.254`, or `GCE_METADATA_IP`, to detect
it) and for a subject token at an external account's
`credential_source.url`, which must be a metadata server's unless the
file is trusted ([Authentication](authentication.md)). Token endpoints,
such as a service-account key's `token_uri`, take plain `http` only to
this machine and its local link.

## Errors

Failures are the exception `Gcloud_runtime.Error` (raised; with Lwt, a
failed promise; with Async, raised to the current monitor): `Api` (the API's answer, with its HTTP status, canonical
status and details), `Auth` (no token could be had), `Other` (transport,
timeout, an answer that does not decode), and the pagination and
long-running operation cases ([Calling the generated API](generated-api.md#errors-and-retries)).

<!-- example: getting_started.ml errors -->
```ocaml
let exists client ~bucket =
  Lwt.catch
    (fun () ->
      let open Lwt.Syntax in
      let+ _ =
        Gcloud_lwt.run client (Gcloud_storage_v1.Buckets.get ~bucket ())
      in
      true)
    (function
      | Gcloud_runtime.Error (Api { code = 404; _ }) -> Lwt.return false
      | e -> Lwt.fail e)
```

`GCLOUD_LOG=info` logs retries and failures on stderr, `GCLOUD_LOG=debug`
every request (secrets in URLs redacted), and `GCLOUD_LOG=trace` every
API request with its body and the response's, the application's data:
for debugging only. The bodies of the operations whose requests or
answers carry secrets or credentials are in no log event: the token
endpoints', Secret Manager's reading and adding of a secret version,
IAM Credentials' tokens and signatures, and the few others listed in
[Authentication](authentication.md#tokens-in-logs).

## Next

- [Authentication](authentication.md): credential sources, impersonation,
  ID tokens, emulators.
- [Calling the generated API](generated-api.md): names, records, pages,
  long-running operations, retries, endpoints.
- [Uploads and downloads](media.md).
- [Service layers](services.md): Storage, Pub/Sub, Secret Manager,
  BigQuery, Logging, Firestore, Datastore.
- [Generating the APIs you use](generating.md), [JavaScript](javascript.md),
  [Limits](limits.md).
- The [examples](../examples/): complete programs that build outside this
  repository.
