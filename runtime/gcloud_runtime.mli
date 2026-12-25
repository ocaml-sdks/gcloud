(** Runtime of the generated Google API bindings (library [gcloud.runtime]).

    Generated operations perform no I/O: they return an {!op}, which a
    runner executes ([Gcloud_lwt], [Gcloud_eio]). Each operation carries
    its API's root URL ([base_url]), so one client serves every API. This
    module is [Openapi_runtime] (what generated code needs), with the
    codecs of proto3's JSON mapping, {!Protojson_jsont}'s ({{!proto3_formats}
    Formats}: its [int64_string], [uint64_string], [uint64_to_string],
    [base64] and [base64_encode] are these), Google's credentials and
    errors, and {!module-Api}, the API the runners are instantiated
    with. *)

include module type of struct
  include Openapi_runtime
end

(** {1 Credentials} *)

type auth =
  | Anonymous
      (** No credentials: public data (public buckets, the Discovery API). *)
  | Api_key of string
      (** An API key, sent as the [key] query parameter. (Storage ignores
          the [x-goog-api-key] header, checked live.) Logged URLs
          show it redacted ({!log_redact}). *)
  | Bearer of string
      (** An OAuth 2.0 access token (e.g. from [gcloud auth print-access-token]).
          It is not refreshed. *)

val authorize : auth -> 'a op -> 'a op
(** The operation with the credentials' query parameter ([key]), if any. *)

val runner_auth : ?quota_project:string -> auth -> Openapi_runner.auth
(** The credentials as the runners take them: a bearer token, or no header
    (an API key is a query parameter, {!authorize}); with [quota_project],
    also [x-goog-user-project] (credentials too: not sent by a client
    made with [Client.with_ ~credentials:false], nor after a redirect to
    another origin). *)

val client_headers : what:string -> (string * string) list -> unit
(** Raises [Invalid_argument] (naming [what]) if these headers, given as a
    client's [~headers], name [Authorization], [x-goog-api-key] or
    [x-goog-user-project] (in any case): how the runners refuse them.
    Client headers are sent with every request of the client, to session
    URIs and without credentials too, and not checked for plain
    [http]; credentials and the quota project are the client's [auth],
    credentials and [quota_project]. *)

val with_headers : (string * string) list -> 'a op -> 'a op
(** The operation with these headers added, replacing any of the same name
    (case-insensitively): per-request credentials, or another API version
    than the one a generated operation sends ([x-goog-api-version]:
    {{!page-generated_api}Calling the generated API}, "API versions"). A client's [~headers] replace
    them in turn, as they replace the operation's own; those given to a
    runner's [Client.with_ ~headers] replace both. *)

val with_idempotent : bool -> 'a op -> 'a op
(** [with_idempotent b op] is [op], said to be idempotent or not
    ({!Openapi_runtime.with_idempotent}): whether the runners retry it
    after a failure that may have reached the server ({!retry_rules}),
    whatever its method, such as a [POST] that reads. *)

val with_fields : string -> 'a op -> 'a op
(** [with_fields mask op]: [op] asking for a partial response, the
    standard parameter [fields] (Google's field mask syntax, e.g.
    ["id,name,labels"], ["files(id,name)"]; replacing any). Members left
    out decode as absent ([None]). For a paginated list, use
    {!Page.with_fields}: without [nextPageToken] in the mask, a list stops
    after its first page. Some APIs answer few members unless asked (Drive:
    [files(id,name,mimeType)] and [kind] by default). *)

(** {1 Merge patches}

    The [PATCH] methods of APIs with merge-patch semantics (Storage,
    Compute, BigQuery: {{!page-generated_api}Calling the generated API},
    "Patches") take a patch built by the
    generated [patch] and [patch_of] of their body's schema
    ([Gcloud_storage_v1.Bucket.patch]), which call {!Patch} (openapi-gen's,
    included above). Bodies that stay records: {!with_nulls}. *)

val with_nulls : string list list -> 'a op -> 'a op
(** [with_nulls paths op]: [op] whose JSON body also has a [null] at each
    path, a list of JSON member names (camel case, as the API names them;
    a map's key is a name like any other): a member or a map's entry
    removed by a merge patch whose body is a record, as for an API the
    generator does not know to take patches ([gcloud-gen --merge-patch]
    makes it), or a member a [patch] constructor leaves out. E.g. a label
    [env] and a member [color] removed beside a title set:

    {[
      Things.patch ~name ~body:(Thing.make ~title:"t" ()) ()
      |> with_nulls [ [ "labels"; "env" ]; [ "color" ] ]
    ]}

    Objects on a path are created where the body has none, and kept with
    their other members where it has them. Raises [Invalid_argument] if
    the request has no body or one that is not JSON, if a path is empty, or names a member the body
    sets (other than to [null]), or goes through one that is not an
    object. Proto3 APIs (with [updateMask]) clear a member by naming it in
    the mask instead. *)

(** {1 URLs} *)

type url = {
  scheme : string;  (** [http] or [https], in lowercase. *)
  host : string;
      (** In lowercase; an IPv6 address keeps its brackets ([[::1]]). *)
  port : int option;
  target : string;
      (** The path and query, as given ([/] at least), without fragment. *)
}

val parse_url : string -> url option
(** An absolute [http] or [https] URL. [None] for anything else,
    including a URL with user information ([https://a@b/]) or a malformed
    port. *)

val url_origin : url -> string
(** [scheme://host[:port]]. *)

val is_loopback : string -> bool
(** Whether a host ({!type-url}[.host]) is this machine's: [localhost],
    [*.localhost], [127.x.y.z], [[::1]]. *)

val plain_http_host : ?base_url:string -> 'a op -> string option
(** The host an operation's request goes to ([base_url]: the client's
    override), if over plain [http] and not loopback ({!is_loopback}). *)

val check_plain_http :
  what:string -> allow:bool -> ?base_url:string -> 'a op -> unit
(** Raises [Invalid_argument] (naming [what]) if credentials sent with
    the operation would go over plain [http] to another machine, unless
    [allow]: how the runners refuse it. *)

(** {1 Endpoints}

    Each API has a global root URL ([https://secretmanager.googleapis.com/]),
    which its operations carry; 78 APIs also list regional or locational
    endpoints in their Discovery documents. A generated library describes
    its API with an {!Endpoint.type-api} ([Gcloud_secretmanager_v1.endpoints]),
    registered when its operations' modules are initialised, so that the
    runners find it from an operation's root URL. *)
module Endpoint : sig
  type kind =
    | Regional
        (** [S.L.rep.googleapis.com]: requests are served in the location
            and never re-routed (data residency; for Pub/Sub, the topic's
            message storage policy must allow the region, with
            [enforceInTransit]). *)
    | Locational
        (** [L-S.googleapis.com] (Cloud Run, Composer, Vertex AI): routed
            to the location, without the regional endpoints' guarantees. *)

  type t = { location : string; url : string; kind : kind }
  (** An endpoint as the Discovery document lists it ([kind] from its
      description). *)

  type api
  (** An API's root URL and endpoints. *)

  val api :
    root_url:string -> ?mtls_root_url:string -> ?by_name:bool -> t list -> api
  (** Generated code's: describes an API, and registers it (versions of an
      API sharing a root URL are merged). [by_name] (default [false]): the
      API serves resources of a location ([projects/P/locations/L/...]) on
      that location's endpoint (Secret Manager: only there; Vertex AI), so
      that {!resolve} sends such requests there. *)

  val root_url : api -> string

  val mtls_root_url : api -> string option
  (** Listed, not used: mTLS is not supported. *)

  val by_name : api -> bool
  val endpoints : api -> t list

  val locations : ?kind:kind -> api -> string list
  (** The locations with an endpoint (of [kind]), sorted. *)

  val url : ?kind:kind -> api -> string -> string option
  (** The endpoint of [kind] (default [Regional]) for a location, if the
      API lists one. Of several (Datastore's [batch-] hosts, Vertex AI's
      [-preprod]), the service's own ([S.L.rep.googleapis.com],
      [L-S.googleapis.com]). *)

  val find : string -> api option
  (** The registered API of a root URL. *)

  val at : ?kind:kind -> string -> 'a op -> 'a op
  (** [at l op]: [op] sent to its API's endpoint of [kind] (default
      [Regional]) for location [l], e.g. [at "europe-west1" (Topics.publish
      ...)]. Raises [Invalid_argument] if [op]'s base URL is not a
      registered root URL or its API lists no such endpoint. A client's
      [base_url] (an emulator's) still replaces it. *)

  val location_of_path : string -> string option
  (** [L] in [.../locations/L/...] (the first such segment; not [global]
      nor [-]). *)

  val resolve : ?location:string -> 'a op -> 'a op
  (** Where a runner sends an operation whose base URL is a registered root
      URL (others are left alone, e.g. after {!at}): for an API [by_name],
      the regional endpoint of the location in its path, else its
      locational one; for a region it does not list (a name of the form
      [europe-west1]: letters, [-], letters, a number), [L-S.googleapis.com]
      if every locational endpoint it lists has that form (Vertex AI's:
      Google opens regions between two updates of the documents; Secret
      Manager lists no locational endpoint, so not it);
      [Invalid_argument] for any other location it lists nothing for; the
      root URL for a path without location (or in [locations/global]),
      whatever [location] (Secret Manager serves its global secrets on the
      global endpoint only, and its regional ones on their regional
      endpoint only: checked live; Vertex AI's [eu] and [us] are on
      [aiplatform.{eu,us}.rep.googleapis.com], its regions on
      [L-aiplatform.googleapis.com]); for other APIs, with [location] (a
      client's), its API's regional endpoint there, [Invalid_argument] if
      it lists regional endpoints but not there (no silent fallback to the
      global endpoint), unchanged if it lists none at all (IAM
      Credentials: nothing to choose); else unchanged. *)

  val default_universe : string
  (** [googleapis.com]. *)

  val check_universe : string -> string
  (** The universe domain, if it is a host name of two labels or more
      (letters, digits, [-]), else [Invalid_argument]. *)

  val in_universe : string -> string -> string
  (** [in_universe u url]: a URL whose host ends in [.googleapis.com], with
      that domain replaced by [u] ([https://pubsub.example.goog/] in
      universe [example.goog]); others unchanged. Raises [Invalid_argument]
      if [u] is not a host name ({!check_universe}). *)

  val universe : string -> 'a op -> 'a op
  (** The operation's base URL {!in_universe}. *)
end

(** {1:proto3_formats Formats}

    Google's string formats, as the generated types have them. Those of
    proto3's JSON mapping are {!Protojson_jsont}'s values, under these
    names: [google-datetime] is [Ptime.t] ({!timestamp}),
    [google-duration] [Ptime.Span.t] ({!duration}), [google-fieldmask] a
    [string list] ({!field_mask}), [int64] and [uint64] [int64]
    ({!int64_string}, {!uint64_string}), [byte] decoded bytes ({!base64},
    {!base64url}), [double] and [float] [float] ({!double}). The
    [date-time] format of APIs that are not proto3's (Storage, Drive, some
    of BigQuery's members) is [Ptime.t] too ({!date_time}, openapi-gen's,
    which reads RFC 3339 leniently), [date] [Ptime.date] ({!date}), and
    [uint32] {!Uint32.t}. Members of these types (but the integers, bytes
    and doubles) have no zero value: they are options, [null], absent and
    [""] being [None] ({!optional}); a malformed value fails decoding. *)

val timestamp : Ptime.t Jsont.t
(** A [google.protobuf.Timestamp] ({!Protojson_jsont.timestamp}): RFC
    3339 in its strict form, read with any offset, written in UTC with 0,
    3, 6 or 9 fractional digits (["2026-12-02T09:15:40.120Z"]). *)

val timestamp_of_string : string -> (Ptime.t, string) result
(** {!Protojson_jsont.timestamp_of_string}. *)

val timestamp_to_string : Ptime.t -> string
(** {!Protojson_jsont.timestamp_to_string} (for parameters). *)

val duration : Ptime.Span.t Jsont.t
(** A [google.protobuf.Duration] ({!Protojson_jsont.duration}): seconds,
    with up to 9 fractional digits and the suffix [s] (["3.5s"],
    ["-0.000000001s"]), within about 10,000 years; written with 0, 3, 6
    or 9 fractional digits (["3.500s"]). *)

val duration_of_string : string -> (Ptime.Span.t, string) result
(** {!Protojson_jsont.duration_of_string}. *)

val duration_to_string : Ptime.Span.t -> string
(** {!Protojson_jsont.duration_to_string} (for parameters). *)

val field_mask : string list Jsont.t
(** A [google.protobuf.FieldMask], its paths as the API names them in
    JSON (camel case), kept as they are: {!Protojson_jsont.field_mask_json}
    (["name,labels.env"]). *)

val field_mask_of_string : string -> (string list, string) result
(** {!Protojson_jsont.field_mask_json_of_string}. *)

val field_mask_to_string : string list -> string
(** {!Protojson_jsont.field_mask_json_to_string} (for parameters, e.g.
    [updateMask]). *)

val int64_string : int64 Jsont.t
(** An [int64] member: {!Protojson_jsont.int64}, written as a string,
    read from a number or a string. *)

val uint64_string : int64 Jsont.t
(** A [uint64] member: {!Protojson_jsont.uint64}. *)

val uint64_to_string : int64 -> string
(** {!Protojson_jsont.uint64_to_string}. *)

val base64 : string Jsont.t
(** A [byte] member: {!Protojson_jsont.bytes}, written in the standard
    alphabet, read in either. *)

val base64_encode : string -> string
(** {!Protojson_jsont.base64_encode}. *)

val base64url : string Jsont.t
(** Bytes written in the URL-safe alphabet: {!Protojson_jsont.bytes_url}.
    The codec of [byte] members whose description says base64url or
    URL-safe (Gmail's [Message.raw] and [MessagePartBody.data], Admin's
    [UserPhoto.photoData], Drive's thumbnail [image]): their servers may
    refuse the standard alphabet. *)

val base64url_encode : string -> string
(** {!Protojson_jsont.base64url_encode}. *)

val double : float Jsont.t
(** A [double] or [float] member: {!Protojson_jsont.double}, a JSON
    number, or ["NaN"], ["Infinity"] and ["-Infinity"]. Firestore and
    Datastore store NaN and the infinities; the other APIs' acceptance of
    the strings is not verified. *)

val double_to_string : float -> string
(** {!Protojson_jsont.double_to_string} (for parameters). *)

val double_of_string : string -> (float, string) result
(** {!Protojson_jsont.double_of_string}. *)

val uint32_int_to_string : int -> string
(** A [uint32] parameter's text ([~max_results:3]): parameters are [int]s,
    members {!Uint32.t}. Raises [Invalid_argument] outside
    \[0;2{^32}-1\], when the request is made. (On js_of_ocaml and
    wasm_of_ocaml an [int] has 32 and 31 bits: the larger values cannot be
    given there; no [uint32] parameter of Google's needs them.) *)

val uint32_int : int Jsont.t
(** The same as a JSON number ({!Protojson_jsont.uint32_int}; not used by
    generated code: parameters are not JSON). *)

(** {1 Errors} *)

type error_item = {
  domain : string option;
  reason : string option;  (** [notFound], [required], ... *)
  message : string option;
  location : string option;
  location_type : string option;
}
(** An item of the older [errors] list (Storage, Compute, BigQuery). *)

type api_error = {
  code : int;  (** The HTTP status. *)
  message : string;
  status : string option;
      (** The canonical code ([NOT_FOUND], [INVALID_ARGUMENT], ...), if given. *)
  details : Jsont.json list;
      (** Typed details ([google.rpc.ErrorInfo], [BadRequest], ...), each with
          its [@type]; not decoded yet. *)
  errors : error_item list;  (** The older form's items ([[]] if none). *)
}
(** An error response: [{"error": {"code", "message", "status", "details"}}],
    with [errors] in the older form. *)

val api_error_jsont : api_error Jsont.t
(** The body of an error response. *)

val stream : 'a Jsont.t -> 'a list Jsont.t
(** The response of a server-streaming method over REST: a JSON array of
    the stream's messages, read whole. Fails on an element with an [error]
    member (the status ending the stream, answered 200), which the runners
    report as [Error (Api _)] when the body they keep for errors (64 KiB)
    holds it, else as an unexpected response giving its message. The
    generated operations of streaming methods use it. *)

val error_reason : api_error -> string option
(** The [reason] of the first [google.rpc.ErrorInfo] detail, else of the
    first item of [errors]. *)

(** Why credentials could not be obtained ({!Gcloud_auth}). *)
type auth_error =
  | No_credentials of string
      (** No source of the default chain applies; why, for each one. *)
  | Invalid_credentials of string
      (** A credential file or setting is malformed or inconsistent. *)
  | Unsupported of string
      (** Credentials of a kind not implemented here (e.g. an executable
          or AWS subject-token source). *)
  | Refused of {
      url : string;
      status : int;
      error : string option;
          (** OAuth's [error] ([invalid_grant], ...), or Google's [status]. *)
      message : string;
    }  (** A token endpoint answered with an error. *)
  | Unreachable of { url : string; message : string }
      (** No answer from a token endpoint (transport error, timeout), or one
          that is not a token. *)

val pp_auth_error : Format.formatter -> auth_error -> unit
(** URLs printed with {!redact_url}. *)

(** {2 Typed details}

    The standard details of [google.rpc.Status] ([google/rpc/error_details.proto]),
    decoded leniently from {!api_error.details}: absent members are empty
    strings, [None] or [[]]. *)
module Details : sig
  type error_info = {
    reason : string;  (** [API_KEY_INVALID], [SERVICE_DISABLED], ... *)
    domain : string;  (** [googleapis.com], ... *)
    metadata : (string * string) list;
  }

  type quota_violation = {
    subject : string;
    description : string;
    api_service : string;
    quota_metric : string;
    quota_id : string;
    quota_dimensions : (string * string) list;
    quota_value : int64 option;
    future_quota_value : int64 option;
  }

  type localized_message = { locale : string; message : string }

  type field_violation = {
    field : string;  (** A path to the field ([topic.labels]). *)
    description : string;
    reason : string;
    localized_message : localized_message option;
  }

  type precondition_violation = {
    type_ : string;
    subject : string;
    description : string;
  }

  type link = { description : string; url : string }

  type resource_info = {
    resource_type : string;
    resource_name : string;
    owner : string;
    description : string;
  }

  type request_info = { request_id : string; serving_data : string }
  type debug_info = { stack_entries : string list; detail : string }

  type t =
    | Error_info of error_info
    | Retry_info of float  (** [retryDelay], in seconds. *)
    | Quota_failure of quota_violation list
    | Bad_request of field_violation list
    | Precondition_failure of precondition_violation list
    | Help of link list
    | Localized_message of localized_message
    | Resource_info of resource_info
    | Request_info of request_info
    | Debug_info of debug_info
    | Other of Jsont.json  (** Any other detail, as it is. *)

  val decode : Jsont.json -> t
  (** A detail, by its [@type]. *)

  val of_error : api_error -> t list
  (** The details of an error, in order. *)

  (** The first detail of a kind, or the items of all the details of a
      kind: *)

  val error_info : api_error -> error_info option
  val retry_delay : api_error -> float option
  val quota_failure : api_error -> quota_violation list
  val bad_request : api_error -> field_violation list
  val precondition_failure : api_error -> precondition_violation list
  val help : api_error -> link list
  val localized_message : api_error -> localized_message option
  val resource_info : api_error -> resource_info option
  val request_info : api_error -> request_info option
  val debug_info : api_error -> debug_info option
end

val of_status : Jsont.json -> api_error
(** A [google.rpc.Status] (the [error] of a long-running operation) as an
    {!api_error}: its gRPC [code] (5) becomes the HTTP status Google maps
    it to (404) and [status] its canonical name ([NOT_FOUND]); an unknown
    code is [UNKNOWN] (500). *)

type error =
  | Api of api_error  (** The API answered with an error. *)
  | Auth of auth_error  (** No access token could be obtained. *)
  | Other of Openapi_runner.error
      (** Anything else the runner reports: a transport failure or timeout,
          a request that never left this machine
          ({!Openapi_runner.constructor-Not_sent}),
          an undecodable response, an error status whose body is not
          Google's (a rate limit whose body is Google's is [Api]; a page
          cycle is [Page_cycle]; a poll's timeout is [Operation_timeout]),
          or a [stream_with], [with_stream] or [with_response_body] whose
          [~deadline]
          passed ({!Openapi_runner.constructor-Deadline}: not a
          [Transport] error, which an idle timeout or a connection broken
          off is, and never retried). *)
  | Page_cycle of { token : string }
      (** Following pages came back to a page token already sent: the
          next page token of the last page fetched. The runners' pages
          ({!Page.follow}) raise it, and {!of_runner_error} makes
          openapi-gen's [Openapi_runner.Page_cycle] it. *)
  | Operation_failed of { name : string; error : api_error }
      (** A long-running operation ended with an error: its
          [google.rpc.Status] (see {!of_status}; [CANCELLED], 499, once
          cancelled), or Compute's [error.errors] with its
          [httpErrorStatusCode]. *)
  | Operation_timeout of { name : string; waited : float }
      (** A long-running operation was not done by the deadline of a wait
          (seconds waited). {!of_runner_error} makes openapi-gen's
          [Openapi_runner.Poll_timeout] it, named by the path polled. *)

exception Error of error
(** How [Gcloud_lwt] and [Gcloud_eio] report failures. *)

val of_runner_error : Openapi_runner.error -> error
(** Google's error, from the body kept by the runner's error (inside a
    [Rate_limited] too): the error object, or an array whose first element
    is one, as a server-streaming method answers (Firestore's [runQuery]:
    [[{"error": ...}]]). The runner's [Page_cycle] is
    {!constructor-Page_cycle}, with the value of its [cursor], the query
    parameter that selects the page ([pageToken] for Google's methods),
    or its whole query when the operation names none; its [Poll_timeout]
    is {!constructor-Operation_timeout}, whose [name] is the path polled. *)

val pp_api_error : Format.formatter -> api_error -> unit
val pp_error : Format.formatter -> error -> unit

(** {1 The API, for the runners} *)

val user_agent : string
(** ["gcloud-ocaml/VERSION (OCaml VERSION)"]. *)

val classify :
  now:float ->
  status:int ->
  headers:(string * string) list ->
  string ->
  Openapi_runner.Retry.verdict
(** Which failed responses are retried ({!Openapi_runner.Retry.val-classify}):
    rate limits (429) whatever the method; 408 and 5xx only for idempotent
    requests; not 409, which Google uses for conflicts. A 403 is a
    permission error, never retried (whatever its [Retry-After] or rate
    limit headers), unless {!rate_limited_403}: then a rate limit. The
    delay is
    [Retry-After], else what a [RetryInfo] detail of the error asks (up to
    the policy's [max_retry_after], 60 s by default; beyond, no retry),
    else exponential backoff with jitter. *)

val rate_limit_reasons : string list
(** [rateLimitExceeded], [userRateLimitExceeded] (google-api-python-client
    retries a 403 for these; Drive's and BigQuery's docs say to retry with
    backoff), [apiLimitExceeded] (BigQuery's docs). Not [quotaExceeded],
    [dailyLimitExceeded]: quotas that do not come back in seconds. *)

val rate_limited_403 : api_error -> bool
(** A 403 with an item of the older [errors] list whose [reason] is one of
    {!rate_limit_reasons}: a rate limit. *)

val retry_rules : Openapi_runner.Retry.rules
(** {!classify}; idempotent requests are those whose method is ([GET],
    [PUT], [DELETE]: RFC 9110), unless the operation says otherwise
    ({!with_idempotent}): Google's [POST] methods include reads
    ([:batchGet], [:testIamPermissions]), and Storage's [PATCH] with
    [ifMetagenerationMatch] is idempotent. *)

val failure_verdict :
  now:float ->
  ?headers:(string * string) list ->
  exn ->
  Openapi_runner.Retry.verdict
(** {!classify}'s verdict on what a runner raised, for code that sends
    once and retries by itself ([RUNNER.with_response_body]'s callers:
    [Gcloud_media]'s downloads, the Vertex AI layer's generations): an
    HTTP error ({!exception-Error} with [Api], or [Other] with an error
    status) from its status, its body's details ([RetryInfo], a rate
    limit's reason) and [headers], the failed response's (default none;
    the client's [on_response] gives them to [RUNNER.with_response_body]'s
    callers: its [Retry-After]); a [Rate_limited] error as a rate limit,
    with its delay; a transport error (no response, a transfer broken off, a
    timeout) as [Retry { safe = false }], as the runners take one; a
    request that never left this machine
    ({!Openapi_runner.constructor-Not_sent}: its connection refused, for
    example) as [Retry { safe = true }] ({!Openapi_runner.Retry.not_sent}),
    since the server cannot have acted on it;
    anything else (an undecodable 2xx response, a passed deadline,
    [Invalid_argument]) [Fail]. A verdict's delay goes to
    {!Openapi_runner.Retry.delay} as [retry_after]. The runners' calls that
    retry ([Gcloud_lwt.run], [Gcloud_lwt.with_stream] and the like) apply
    {!retry_rules} themselves, and a client's [verdict]
    ([Gcloud_lwt.Client.with_ ~verdict]) changes their verdict on a
    failure. *)

val log_redact : string list
(** The query parameters whose values are secrets, replaced in logged URLs
    and in this library's messages:
    {!Openapi_runner.Log.default_redact} ([key], [access_token],
    [upload_id], signed URLs' [X-Goog-Signature]...) and Discovery's
    [oauth_token]. *)

val redact_url : string -> string
(** A URL with the values of the {!log_redact} parameters replaced by
    [REDACTED] ({!Openapi_runner.Log.redact_url}). *)

val quiet_tls_tracing : unit -> unit
(** Keeps the [Logs] source [tls.tracing] quiet: sets its level to [Info]
    (it logs at [Debug] only); nothing when the program has no such
    source. Calling it again changes nothing.

    The [tls] library logs through [tls.tracing] at [Debug] a hex dump of
    every record, the decrypted requests and responses included (access
    tokens, [Authorization] headers, bodies), and the session's secrets.
    httpc (Eio's runner, Lwt's and Async's default backend, the gRPC
    runners) keeps that source above [Debug] itself, before each use of
    the [tls] library, unless its config says [tls_tracing = true]. This
    function is for TLS that httpc does not drive: Lwt's cohttp backend
    ([openapi-lwt-cohttp]), whose [conduit-lwt-unix] uses the [tls]
    library when [tls-lwt] is installed (its default; [CONDUIT_TLS=openssl]
    chooses OpenSSL, which does not log through [Logs]). [Logs.set_level]
    sets every source, this one too: call [quiet_tls_tracing] after it,
    e.g. [Logs.set_level (Some Debug); Gcloud_runtime.quiet_tls_tracing ()]. *)

module Api : Openapi_runner.API
(** Google's APIs for the runners ([Openapi_lwt.Make (Api)], ...): no
    default base URL (each operation has its API's root URL), the
    {!val-user_agent}, {!retry_rules}, no pacing, a timeout of 60 s per
    attempt for the clients that set none, logs on stderr with
    [GCLOUD_LOG=debug] (every request), [trace] (every request, with the
    bodies sent and received: for debugging only, since they may hold
    secrets, such as Secret Manager's payloads or the tokens and
    signatures of IAM Credentials) or [info] (retries and failures),
    their URLs redacted ({!log_redact}: API keys, session URIs). The
    requests of the runners' token clients ([http]) are secret operations
    ({!Openapi_runtime.op.secret}): their events carry no body, whatever
    the logger. *)

(** {1 The runners' settings}

    {!Openapi_runner}'s modules, types and values, also available here: a
    client's retry policy ([Gcloud_lwt.Client.make ~retry:(Retry.make
    ...)]), log events and their function ([~log]), response cache
    ([~cache]), redirects, pacing, settings. [Openapi_runner]'s [error],
    [Error], [pp_error], [auth], [with_headers] and [RUNNER] are not here:
    this module has its own ({!type-error}, {!exception-Error}...); a
    runner's error is {!Openapi_runner.error} ([Other]). *)

module Retry = Openapi_runner.Retry
module Redirect = Openapi_runner.Redirect
module Pacing = Openapi_runner.Pacing
module Cache = Openapi_runner.Cache
module Log = Openapi_runner.Log
module Config = Openapi_runner.Config

module type IO = Openapi_runner.IO
module type API = Openapi_runner.API

module Env_api = Openapi_runner.Env_api
module Default_api = Openapi_runner.Default_api

val poll_interval : (string * string) list -> float option
(** {!Openapi_runner.poll_interval}. *)

val version : string
(** This library's version (["dev"] outside releases). *)

val default_user_agent : string
(** {!Openapi_runner.default_user_agent}, openapi-gen's: Google's requests
    send {!val-user_agent}. *)

type message = Openapi_runner.message
type http_request = Openapi_runner.http_request

val to_http :
  base_url:string ->
  ?agent:string ->
  ?user_agent:string ->
  auth:Openapi_runner.auth ->
  'a op ->
  http_request
(** {!Openapi_runner.to_http}. *)

val of_http :
  ?headers:(string * string) list ->
  'a op ->
  status:int ->
  string ->
  ('a, Openapi_runner.error) result
(** {!Openapi_runner.of_http}. *)

val rate_limit_headers : (string * string) list -> (string * string) list
(** {!Openapi_runner.rate_limit_headers}. *)

val utc : float -> string
(** {!Openapi_runner.utc}. *)

val failure_jsont : (message list * message list) Jsont.t
(** {!Openapi_runner.failure_jsont}. *)

(** {1 Pages}

    A paginated method (one taking a [pageToken], in its query or its
    request body, and answering a [nextPageToken]) returns a {!Page.t}: its
    whole response and its items. The runners' [fold_pages] and [all]
    follow the next page tokens. A {!Page.t} is not openapi-gen's
    [Openapi_runtime.page] (it keeps the typed response, and its token may
    be in the body): {!Page.follow} does for these pages what
    [Openapi_runner.follow_page] does for openapi-gen's, with
    {!constructor-Page_cycle} for its error: [Openapi_runner.page_sent]
    checks the requests of a token in the query, {!Page.follow} itself
    the tokens of one in the body. *)
module Page : sig
  type ('r, 'i) t = {
    response : 'r;  (** The whole response (e.g. Storage's [prefixes]). *)
    items : 'i list;  (** Its items ([[]] if the member is absent). *)
    next_page_token : string option;  (** [None] or [""] on the last page. *)
  }

  val jsont :
    items:('r -> 'i list) ->
    next:('r -> string option) ->
    'r Jsont.t ->
    ('r, 'i) t Jsont.t
  (** A page, from the codec of the response and how to read its items and
      next page token. *)

  val with_fields : ?next:string -> string -> ('r, 'i) t op -> ('r, 'i) t op
  (** {!Gcloud_runtime.with_fields} for a paginated list: the mask also
      names the member holding the next page token, [next] (default
      [nextPageToken]; added at the mask's top level unless there, or
      [*]), so that the runners' [all], [items] and [fold_pages] follow
      the pages. Of the packaged APIs, BigQuery's [tabledata.list] and
      [jobs.getQueryResults] answer it as [pageToken]: [~next:"pageToken"]. *)

  val query : paging
  (** The page token is the [pageToken] query parameter. *)

  val body : paging
  (** The page token is the [pageToken] member of the JSON request body. *)

  val next : ('r, 'i) t op -> ('r, 'i) t -> ('r, 'i) t op option
  (** [next op p]: the request for the page after [p] ([op] returned [p]),
      or [None] if [p] has no next page token or an empty one. Raises
      {!Error} ([Page_cycle _]) if the token is the one [op] sent, rather
      than loop. *)

  type sent
  (** What a loop over pages has sent: the requests
      ([Openapi_runner.pages_sent]) for a token in the query, the tokens
      for one in the body. *)

  val none_sent : sent

  val follow :
    sent -> ('r, 'i) t op -> ('r, 'i) t -> (('r, 'i) t op * sent) option
  (** As {!next}, for a loop over pages: also raises [Page_cycle] if the
      next token is one sent before ([A], [B], [A]). [sent] is what the
      previous call returned ({!none_sent} at first). *)

  val idempotent : ('r, 'i) t op -> ('r, 'i) t op
  (** The request of a page as the runners send it: idempotent (retried
      after a failure that may have been performed, as a read is), unless
      the operation says otherwise ({!Gcloud_runtime.with_idempotent}). *)
end

(** {1 Long-running operations}

    A method starting a long-running operation returns an ['a Operation.t]:
    ['a] is the type of its result, as Google's protos annotate it
    ([gen/annotations]), [unit] for [google.protobuf.Empty], or
    [Jsont.json] where nothing says. The runners' [Operation.wait] polls the
    operation until it is done and returns its result. *)
module Operation : sig
  type poller
  (** How an API's operations are polled and cancelled (generated code
      gives it). *)

  val standard :
    base_url:string ->
    ?name:string ->
    get:string ->
    ?cancel:string ->
    ?cancel_body:bool ->
    ?headers:(string * string) list ->
    unit ->
    poller
  (** The standard [google.longrunning.Operation], polled with the API's
      [operations.get] and cancelled with its [operations.cancel] if it has
      one. [get] and [cancel] are path templates from [base_url]
      ([/v2/{+name}], [/v2/{+name}:cancel]) whose variables are bound by
      matching the operation's name with [name] (default [{+name}]: the
      whole name). [{x}] is one path segment, [{+x}] the rest. The cancel
      request has an empty JSON body, unless [cancel_body] is [false].
      [headers] (default none) are sent with the poll and cancel requests:
      generated code gives the [x-goog-api-version] of the method that
      started the operation, if it has one. *)

  val self_link :
    base_url:string ->
    ?status:string ->
    ?done_value:string ->
    ?headers:(string * string) list ->
    wait:bool ->
    unit ->
    poller
  (** An operation done when its member [status] (default [status]) is
      [done_value] (default [DONE]), polled at its [selfLink], with its
      [wait] method if [wait] (Compute's: [POST .../operations/NAME/wait],
      which answers when the operation is done or after about 2 minutes);
      its result is the operation itself. [headers] as for {!standard}:
      Compute's polls are sent with the [x-goog-api-version] of the method
      that started the operation. *)

  val no_poll : string -> poller
  (** For APIs without a way to poll (why): {!get} raises. *)

  type 'a t
  (** An operation, as last seen. *)

  val jsont : poller -> 'a Jsont.t -> 'a t Jsont.t
  (** An operation whose result is decoded with this codec. *)

  val empty : unit Jsont.t
  (** The result codec of operations answering [google.protobuf.Empty]. *)

  val name : _ t -> string
  val is_done : _ t -> bool

  val result : 'a t -> ('a, error) result option
  (** [None] while the operation runs; its result, or its error
      ([Operation_failed]), once done. *)

  val error : _ t -> error option
  (** The error the operation reports, if any. *)

  val metadata : _ t -> Jsont.json option
  (** The [metadata] of a standard operation (with its [@type]). *)

  val metadata_as : 'm Jsont.t -> _ t -> ('m, string) result option

  val raw : _ t -> Jsont.json
  (** The whole operation, as last received. *)

  val with_result : 'b Jsont.t -> _ t -> 'b t
  (** The same operation, its result decoded with another codec. *)

  val untyped : _ t -> Jsont.json t
  (** The same operation, its result as JSON. *)

  val get : 'a t -> 'a t op
  (** The request polling the operation, with the poller's [headers]
      ({!standard}). Raises [Invalid_argument] if its API has no way to poll
      it, or its name does not match the poller's pattern. *)

  val cancel : _ t -> unit op option
  (** The request cancelling the operation, if its API can. *)

  type backoff = Openapi_runner.Poll.backoff = {
    initial : float;  (** Seconds before the first poll. *)
    multiplier : float;
    max_delay : float;  (** Cap on the delay between polls. *)
  }
  (** openapi-gen's: the delays are {!Openapi_runner.Poll.delay}'s,
      exponential with jitter (75% to 100% of it). *)

  val default_backoff : backoff
  (** 1 s, times 1.5 at each poll, up to 20 s
      ({!Openapi_runner.Poll.default_backoff}). *)
end

(** {1 For runners}

    Pages and operations written once, over a runner's [run]. *)

module type RUNNER = sig
  type 'a io
  type client

  module Client : sig
    val with_ :
      ?timeout:float ->
      ?retry:Openapi_runner.Retry.t ->
      ?headers:(string * string) list ->
      ?follow_redirects:bool ->
      ?base_url:string ->
      ?credentials:bool ->
      ?on_response:(status:int -> headers:(string * string) list -> unit) ->
      ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
      ?verdict:
        (Openapi_runner.error ->
        Openapi_runner.Retry.verdict ->
        Openapi_runner.Retry.verdict) ->
      client ->
      client
    (** The runner's [Client.with_] ([Gcloud_lwt.Client.with_]): the
        client with other settings for its calls, such as another timeout
        or retry policy. Its first five arguments are those of
        {!Openapi_runner.RUNNER}'s [with_]. *)
  end

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  val run : client -> 'a op -> 'a io
  (** Fails with {!Gcloud_runtime.exception-Error}. The client's settings
      apply ({!Client.with_}); whether the request may be sent again after
      a failure is the operation's ({!Gcloud_runtime.with_idempotent}). *)

  val sleep : client -> float -> unit io
  val now : client -> float

  val protect : (unit -> 'a io) -> finally:(unit -> unit) -> 'a io
  (** [protect f ~finally]: [f ()], then [finally ()] however it ends:
      with a result, a failure, or a cancellation (Lwt: the promise
      cancelled; Eio: the fibre cancelled; Async has none). It is the
      runner's {!Openapi_runner.IO} [protect] ([Gcloud_lwt.Io.protect]).
      [catch] does not see an Eio cancellation: state to restore whatever
      happens (a lock, a counter, a flag) is restored here. [finally] runs
      at once and does no I/O; if it raises, its exception is the
      result. *)

  val with_response_body :
    client ->
    'a op ->
    (int -> (string * string) list -> (unit -> string option io) -> 'b io) ->
    'b io
  (** [with_response_body client op f]: the request of [op], sent as [run]
      sends it (endpoint, universe domain, the client's credentials,
      quota project and headers, plain [http] refused), and
      [f status headers read] with its response once its status and
      headers have arrived: [read ()] gives the body's next bytes as they
      come ([None] at its end), for responses read incrementally (a
      server-sent event stream) by code written once over the runners
      that reads on demand and retries on its own; a runner's
      [stream_with] and [with_stream] ([Gcloud_lwt.stream_with],
      [Gcloud_lwt.with_stream]) decode a streamed answer with [run]'s
      retries. The operation's [response] is ignored.

      - Only a 2xx response reaches [f] (header names in lowercase);
        another fails with {!Gcloud_runtime.exception-Error} before [f],
        built from the first 64 KiB of its body, as [run]'s errors.
        Redirects are followed.
      - One attempt: no retry, whatever the status or failure (the caller
        retries, with {!Gcloud_runtime.classify} for instance). With credentials (a
        provider), a 401 before [f] is called renews the token and sends
        the request once more (not with static credentials, nor once [f]
        has been called).
      - The client's timeout bounds the wait for the status and headers,
        then each wait for body bytes: the transfer fails when nothing has
        arrived for that long, also while [f] does not read.
      - [read] fails with {!Gcloud_runtime.exception-Error} if the transfer
        breaks off or times out; a body that ends is whole.
      - The transfer is released when [f]'s result is determined (also if
        [f] fails), read to the end or not.
      - The client's [on_response] ({!Client.with_}) is called with the
        status and headers of every response (a redirect, but not with
        Eio, a 401 renewed, the answer), before [f] or the error: a caller that retries takes
        a failed response's [Retry-After] from them
        ({!Gcloud_runtime.failure_verdict}). The client's retry policy,
        [on_retry] and [verdict] do not apply: there is one attempt. *)
end

module Helpers (R : RUNNER) : sig
  val fold_pages :
    R.client ->
    ('acc -> ('r, 'i) Page.t -> 'acc R.io) ->
    'acc ->
    ('r, 'i) Page.t op ->
    'acc R.io
  (** Pages are requested as idempotent (they are reads:
      {!Page.idempotent}). *)

  val all : R.client -> ('r, 'i) Page.t op -> 'i list R.io
  val poll : R.client -> 'a Operation.t -> 'a Operation.t R.io
  val cancel : R.client -> _ Operation.t -> unit R.io

  val wait :
    ?deadline:float ->
    ?backoff:Operation.backoff ->
    ?cancel_on_timeout:bool ->
    R.client ->
    'a Operation.t ->
    'a R.io
end
