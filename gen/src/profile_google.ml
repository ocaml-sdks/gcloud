(* Profile.google: what the generator needs to know about an API described
   by a Discovery document, once rewritten by Discovery: groups are
   resources, names are the methods' (getIamPolicy: get_iam_policy),
   operations carry their API's root URL, reserved-expansion path
   parameters keep their slashes, and some string formats have types of
   their own. *)

module Profile = Openapi_gen.Profile

let str = Profile.str
let code = Openapi_gen.Markdown_odoc.code_span
let rt = "Gcloud_runtime"

(* The types of string formats (PLAN 6.7). Timestamps, durations and
   field masks have no zero value: their members stay options, even with
   [x-zero-default] (proto3 messages, which have presence anyway). *)
let formats ~typ ~format : Profile.scalar option =
  let scalar ?zero ocaml codec to_text : Profile.scalar option =
    Some { ocaml; codec = rt ^ "." ^ codec; to_text = rt ^ "." ^ to_text; zero }
  in
  match (typ, format) with
  | "string", "int64" ->
      Some
        {
          ocaml = "int64";
          codec = rt ^ ".int64_string";
          to_text = "Stdlib.Int64.to_string";
          zero = Some "0L";
        }
  | "string", "uint64" ->
      scalar ~zero:"0L" "int64" "uint64_string" "uint64_to_string"
  | "string", "byte" -> scalar ~zero:"\"\"" "string" "base64" "base64_encode"
  (* Discovery.url_safe_bytes *)
  | "string", "google-base64url" ->
      scalar ~zero:"\"\"" "string" "base64url" "base64url_encode"
  | "string", "google-datetime" ->
      scalar "Ptime.t" "timestamp" "timestamp_to_string"
  | "string", "google-duration" ->
      scalar "Ptime.Span.t" "duration" "duration_to_string"
  | "string", "google-fieldmask" ->
      scalar "string list" "field_mask" "field_mask_to_string"
  (* proto3 JSON's NaN and infinities: strings (Gcloud_runtime.double);
     float as a double too, not rounded to single precision. *)
  | "number", ("double" | "float") ->
      scalar ~zero:"0." "float" "double" "double_to_string"
  (* date-time (APIs that are not proto3's: Storage, Drive) and date as
     Ptime values, read leniently, uint32 (beyond an int's 31 bits with
     wasm_of_ocaml and 32 with js_of_ocaml: Compute's 4-byte ASNs) as a
     Uint32.t: openapi-gen's, named in Gcloud_runtime. *)
  | _ -> Profile.standard_formats_in ~runtime:rt ~typ ~format

(* uint32 parameters: an int, checked to be in [0, 2^32-1] when the
   request is made, so that a literal reads ~max_results:3; members stay
   Uint32.t (formats). *)
let param_formats ~typ ~format : Profile.scalar option =
  match (typ, format) with
  | "integer", "uint32" ->
      Some
        {
          ocaml = "int";
          codec = rt ^ ".uint32_int";
          to_text = rt ^ ".uint32_int_to_string";
          zero = Some "0";
        }
  | _ -> None

(* Operations with a status enum (PLAN 3.2), polled at their selfLink
   rather than with operations.get. Only Compute's is done; the others,
   for later:
   - sqladmin: Operation, status DONE, GET selfLink (no wait method),
     error.errors;
   - container (GKE): Operation, status DONE, selfLink, errors in
     [error] (a Status) and [statusMessage];
   - dns: Operation, status "done", polled with managedZoneOperations.get
     (no selfLink);
   - deploymentmanager: Operation as Compute's, GET selfLink (no wait). *)
let status_operations : Discovery.status_operation list =
  [
    {
      api = "compute";
      schema = "Operation";
      status = "status";
      done_value = "DONE";
      wait = true;
    };
  ]

(* Standard operations whose name is not the path of their
   operations.get: the pattern of their names, whose variables that path
   takes. *)
let operation_names =
  [ ("storage", "projects/_/buckets/{bucket}/operations/{operationId}") ]

(* APIs whose members all stay [option] whatever gen/annotations says
   (PLAN 6.6), and why. The REST-first ones have proto-backed REST servers
   whose presence was not shown to follow proto3 (dev/notes/presence.md);
   the presence tool does not annotate them either. An API whose server
   contradicts the rule live goes here too. *)
let presence_excluded =
  [
    ("storage", "REST-first API (PLAN 6.6)");
    ("compute", "REST-first API (PLAN 6.6)");
    ("bigquery", "REST-first API (PLAN 6.6)");
    ("sqladmin", "REST-first API (PLAN 6.6)");
    ("container", "REST-first API (PLAN 6.6)");
  ]

(* APIs whose PATCH methods are JSON merge patches (RFC 7396): a member
   sent as null is removed, one left out is unchanged, objects merge,
   arrays are replaced. Their PATCH methods without field mask take a
   patch built by the body schema's generated [patch] constructor
   (Discovery.convert ~merge_patch; dev/notes/patch-constructors.md), and
   why each API is here. Discovery does not say it: "supports patch
   semantics" in a method's description is the Apiary-era APIs' phrase for
   it (Google's "Performance tips", "Patch semantics": "To delete a field,
   ... set it to null"), but proto-backed APIs say it of masked updates
   (oslogin) and fitness denies it. gcloud-gen --merge-patch adds an API. *)
let merge_patch =
  [
    ("storage", "live (dev/notes/generator-pass-2.md, patch-constructors.md)");
    ("bigquery", "live (dev/notes/patch-constructors.md); tables.patch says it");
    ("compute", "its backendServices.patch: \"the JSON merge patch format\"");
    ("sqladmin", "\"This method supports patch semantics\"");
    ("admin", "\"supports patch semantics\" (directory_v1)");
    ("calendar", "\"This method supports patch semantics\"");
    ("dfareporting", "\"This method supports patch semantics\"");
    ("drive", "\"supports patch semantics\" (v3)");
    ("groupssettings", "\"This method supports patch semantics\"");
    ("licensing", "\"This method supports patch semantics\"");
    ("reseller", "\"supports patch semantics\"");
    ("siteVerification", "\"This method supports patch semantics\"");
    ("tasks", "\"This method supports patch semantics\"");
    ("walletobjects", "\"This method supports patch semantics\"");
  ]

(* APIs whose resources of a location (projects/P/locations/L/...) are
   served on that location's endpoint: their operations are sent there by
   the runners (Gcloud_runtime.Endpoint.resolve: the regional endpoint,
   else the locational one), with what the main module's documentation
   says of it. Checked live: Secret Manager (a regional secret on the
   global endpoint: 400 INVALID_ARGUMENT; dev/notes/generator-pass-2.md);
   Vertex AI (dev/notes/vertex.md: eu and us on their rep endpoints, the
   regions on L-aiplatform.googleapis.com, Google's documented hosts; the
   global one served a region's embeddings 4 times slower, 0.86 s against
   0.22 s, and eu-aiplatform.googleapis.com, also listed for eu, answers
   404). Not added without a live check: Run, Logging, KMS and others
   serve located names on their global endpoint. *)
let regional_names =
  [
    ("secretmanager", "its regional endpoint: the global one refuses them");
    ( "aiplatform",
      "its endpoint: [aiplatform.{eu,us}.rep.googleapis.com] for the \
       multi-regions, [L-aiplatform.googleapis.com] for a region" );
  ]

(* APIs whose reserved-expansion path parameters ({+name}) keep only
   letters, digits, -._~ and slashes (Openapi_runtime.path_strict), not the
   sub-delimiters, ':' and '@' that path_reserved keeps, and why. Firestore
   (live, dev/notes/services-firestore.md): it reads '+' in a path as a
   space and a final ":verb" as a method, and decodes %2B, %3A, %28, %29
   and the other escapes, in its documents' and its admin resources'
   paths. Not Pub/Sub, which takes %2B literally (live, checks/live_api,
   "names"). *)
let strict_paths =
  [ ("firestore", "'+' read as a space, a final :verb as a method (live)") ]

(* Media variants (dev/notes/media.md), by method id: the uploads whose
   last chunk carries the CRC32C of the whole data ([X-Goog-Hash]), which
   the server checks; and the downloads resumed on the version first served
   (a [Gcloud_media.pin], as code, and what it pins, for docs). *)
let media_crc32c_header = [ "storage.objects.insert" ]

let media_pins =
  [
    ( "storage.objects.get",
      ("Gcloud_media.storage_generation", "the generation first served") );
  ]

(* The methods whose bodies hold secrets, by method id (the same in
   every version of an API), and what they hold: they are generated as
   secret operations (Discovery.convert ~secret: x-openapi-gen-secret,
   ~secret:true), whose bodies, the request's and the response's, are in
   none of the runners' log events, whatever the logger (GCLOUD_LOG=trace
   prints the bodies of the others). [versions]: the versions of the API
   that have the method; generating a whole document of one of them
   without it fails (Main.generate), so that a renamed method
   does not lose its mark unseen. Secret Manager's v1beta1 has no
   regional secrets, and only its v1 has managed rotation. Firestore's
   other methods of user credentials answer without the password. *)
type secret_method = { id : string; versions : string list; holds : string }

let secret_methods =
  [
    {
      id = "secretmanager.projects.secrets.versions.access";
      versions = [ "v1"; "v1beta1"; "v1beta2" ];
      holds = "the secret's payload, in the response";
    };
    {
      id = "secretmanager.projects.locations.secrets.versions.access";
      versions = [ "v1"; "v1beta2" ];
      holds = "the secret's payload, in the response";
    };
    {
      id = "secretmanager.projects.secrets.addVersion";
      versions = [ "v1"; "v1beta1"; "v1beta2" ];
      holds = "the secret's payload, in the request";
    };
    {
      id = "secretmanager.projects.locations.secrets.addVersion";
      versions = [ "v1"; "v1beta2" ];
      holds = "the secret's payload, in the request";
    };
    {
      id = "secretmanager.projects.secrets.enableManagedRotation";
      versions = [ "v1" ];
      holds = "a Cloud SQL user's password, in the request";
    };
    {
      id = "secretmanager.projects.locations.secrets.enableManagedRotation";
      versions = [ "v1" ];
      holds = "a Cloud SQL user's password, in the request";
    };
    {
      id = "storage.projects.hmacKeys.create";
      versions = [ "v1" ];
      holds = "the HMAC key's secret, in the response";
    };
    {
      id = "firestore.projects.databases.userCreds.create";
      versions = [ "v1" ];
      holds = "the generated password, in the response";
    };
    {
      id = "firestore.projects.databases.userCreds.resetPassword";
      versions = [ "v1" ];
      holds = "the new password, in the response";
    };
    {
      id = "iamcredentials.projects.serviceAccounts.generateAccessToken";
      versions = [ "v1" ];
      holds = "an access token, in the response";
    };
    {
      id = "iamcredentials.projects.serviceAccounts.generateIdToken";
      versions = [ "v1" ];
      holds = "an ID token, in the response";
    };
    {
      id = "iamcredentials.projects.serviceAccounts.signBlob";
      versions = [ "v1" ];
      holds = "a signature with the service account's key, in the response";
    };
    {
      id = "iamcredentials.projects.serviceAccounts.signJwt";
      versions = [ "v1" ];
      holds = "a JWT signed with the service account's key, in the response";
    };
  ]

(* The header carrying a method's apiVersion, as Google's Go generator
   sends it (google-api-go-generator/gen.go), and the extension giving it
   (Discovery.convert). *)
let api_version_header = "x-goog-api-version"
let api_version_extension = "x-google-apiVersion"

(* Paragraphs added to a method's docs. [lib]: the library's main module,
   through which docs refer to its schemas. *)
let docs ?lib o =
  (match str "operationId" o with
    | Some id -> [ "{b Method:} " ^ code id ^ "." ]
    | None -> [])
  @ (match Profile.strings "x-google-scopes" o with
    | [] -> []
    | l ->
        [
          "{b OAuth scopes} (any of){b :} "
          ^ String.concat ", " (List.map code l)
          ^ ".";
        ])
  @ (match str api_version_extension o with
    | Some v ->
        (* Also in the docs of the media variants, which have no "Sends:"
           paragraph (openapi-gen's, from [operation_headers]). *)
        [
          Printf.sprintf
            "{b API version:} %s, sent as [x-goog-api-version] (a call's \
             header of that name replaces it)."
            (code v);
        ]
    | None -> [])
  @ (match Profile.member "x-google-pages" o with
    | Some p -> (
        match (str "items" p, str "next" p, str "token" p) with
        | Some items, Some next, Some token ->
            [
              Printf.sprintf
                "{b Pages:} the items are in %s; the next page is the %s as \
                 [pageToken] (%s): see the runners' [all] and [items] \
                 ([Gcloud_lwt], [Gcloud_eio], [Gcloud_async])."
                (code items) (code next)
                (if token = "query" then "a query parameter"
                 else "a member of the request body");
            ]
        | _ -> [])
    | None -> [])
  @
  let wait =
    "wait for it with a runner's [Operation.wait] ([Gcloud_lwt], [Gcloud_eio], \
     [Gcloud_async])"
  in
  match Profile.member "x-google-operation" o with
  | Some op -> (
      match (Profile.member "result" op, str "status" op) with
      | _, Some _ ->
          [
            "{b Long-running operation:} done when its [status] is [DONE]; "
            ^ wait ^ ", which returns it.";
          ]
      | Some (`String "google.protobuf.Empty"), _ ->
          [
            "{b Long-running operation} without result \
             ([google.protobuf.Empty]): " ^ wait ^ ".";
          ]
      | Some (`String t), _ ->
          let m = Openapi_gen.Normalise.module_name t in
          [
            Printf.sprintf
              "{b Long-running operation:} its result is a %s (from \
               [gen/annotations]): %s."
              (match lib with
              | Some l -> Printf.sprintf "{!%s.%s.t}" l m
              | None -> code m)
              wait;
          ]
      | _ ->
          [
            "{b Long-running operation:} its result is JSON (no annotation \
             gives its type; see [Gcloud_runtime.Operation.with_result]): "
            ^ wait ^ ".";
          ])
  | None -> []

let google =
  {
    Profile.default with
    runtime = rt;
    runtime_library = "gcloud.runtime";
    generator = "gcloud-gen";
    api = "a Google API";
    spec = "its Discovery document";
    group = (fun ~path:_ -> str "x-google-resource");
    method_name = (fun ~group:_ ~path:_ ~methods:_ -> str "x-google-method");
    (* Pages and operations are not the generator's shapes: the driver
       (main.ml) writes their responses, from x-google-pages and
       x-google-operation. *)
    pages = [];
    link_pages = [];
    docs = (fun o -> docs o);
    base_url =
      (fun ~spec _ ->
        match Profile.member "servers" spec with
        | Some (`List (s :: _)) -> str "url" s
        | _ -> None);
    reserved_paths = true;
    (* A method's apiVersion (Compute's dated interfaces), sent with each
       of its requests; the driver (main.ml) gives it to the poller of an
       operation the method starts. *)
    operation_headers =
      (fun o ->
        match str api_version_extension o.operation with
        | Some v -> [ (api_version_header, v) ]
        | None -> []);
    (* The methods [Discovery.convert ~merge_patch] marks (the table
       [merge_patch] above): openapi-gen gives their body the patch of its
       schema, and its docs a paragraph on merge patches. *)
    merge_patch =
      (fun o ->
        Profile.member "x-google-merge-patch" o.operation = Some (`Bool true));
    formats;
    param_formats;
    (* int32 and integers without format: Discovery documents give int64
       and uint64 as strings (formats). *)
    integer = `Int;
  }

(* For one API: its name in the headers of generated files, and its
   library's main module ([lib]) in docs. *)
let for_api ?lib (d : Discovery.t) =
  {
    google with
    docs = (fun o -> docs ?lib o);
    api = Printf.sprintf "%s (%s:%s)" d.title d.name d.version;
    spec = Printf.sprintf "its Discovery document (revision %s)" d.revision;
    path_encoder =
      (if List.mem_assoc d.name strict_paths then fun _ ~name:_ ~reserved ->
         if reserved then Some "path_strict" else None
       else google.path_encoder);
  }
