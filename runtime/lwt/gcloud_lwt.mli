(** Run Google API operations with Lwt.

    A thin layer over [Openapi_lwt.Make (Gcloud_runtime.Api)] (link one of
    its backends, e.g. [openapi-lwt-curl]): the client holds Google
    credentials, and failures are {!Gcloud_runtime.Error}. Retries follow
    the client's policy and {!Gcloud_runtime.retry_rules}. *)

(** {1 Credentials} *)

module Io : Gcloud_auth.IO with type 'a t = 'a Lwt.t
(** Concurrent callers share the refresh in flight ([with_lock] does
    nothing). *)

module Auth : Gcloud_auth.S with type 'a io = 'a Lwt.t
(** {!Gcloud_auth} over Lwt: application default credentials and their
    sources. *)

val http :
  ?timeout:float ->
  ?log:(Openapi_runner.Log.event -> unit) ->
  ?user_agent:string ->
  ?now:(unit -> float) ->
  unit ->
  Auth.http
(** How providers reach token endpoints: the runner's [run], with
    [timeout] per attempt (default 60 s) and [now] (default: the backend's
    clock). *)

(** {1 OAuth 2.0}

    [openapi-oauth2]'s flows with token requests through {!http}: a user's
    consent ([Gcloud_oauth]). *)

(** [Openapi_oauth2.Make] over {!http}'s client
    ([Gcloud_oauth.Token_runner]: no credentials, no base URL, its log and
    timeouts), with [Lwt_mutex] as the lock of [Oauth.credentials], whose
    refresh goes on when the request that started it is cancelled
    ([Lwt.no_cancel]: that request waits for it):
    [Oauth.exchange (http ()) session code] exchanges the code of a user's
    consent ([Gcloud_oauth.grant] makes the token a grant). Google's user
    credentials are {!Auth.of_grant}'s, on the token client of {!Auth},
    rather than [Oauth.credentials]. *)
module Oauth :
  Openapi_oauth2.S with type 'a io := 'a Lwt.t and type http := Auth.http

(** {1 Clients} *)

module Client : sig
  type t

  val make :
    ?base_url:string ->
    ?timeout:float ->
    ?retry:Openapi_runner.Retry.t ->
    ?log:(Openapi_runner.Log.event -> unit) ->
    ?user_agent:string ->
    ?cache:Openapi_runner.Cache.t ->
    ?headers:(string * string) list ->
    ?quota_project:string ->
    ?project:string ->
    ?location:string ->
    ?universe_domain:string ->
    ?allow_http:bool ->
    Gcloud_runtime.auth ->
    t
  (** [base_url] replaces the root URL of every operation (e.g. an emulator's,
      [http://localhost:8085/]; emulators normally take an [Anonymous]
      client). Credentials (but [Anonymous]) are not sent over plain [http]
      to another machine than this one: such a request fails with
      [Invalid_argument] before any token is fetched, unless [allow_http]
      (default [false]). [timeout]: per attempt, in seconds (default
      60). [user_agent] is prepended to {!Gcloud_runtime.user_agent}.
      [quota_project] is sent as [x-goog-user-project]. [retry]: the policy
      (default {!Openapi_runner.Retry.default}: 2 retries); what is retried
      is {!Gcloud_runtime.retry_rules}'s. Logs ([log], or
      [GCLOUD_LOG=debug|info] by default) report URLs, API key included.

      [cache] (none by default; e.g. [Openapi_runner.Cache.lru ()]): {!val-run}
      and the page functions send a [GET] answered before with an [ETag]
      again with [If-None-Match], and decode the stored response on a
      [304] ({!Openapi_runner.Cache}; not media). Entries are keyed by the
      URL and a digest of the request's headers, the access token
      included: they serve only the same token (renewed tokens start
      afresh), never other credentials. An API key is in the URL, so in the
      keys, in clear: give such a client a store you would give the key.

      [headers] (none by default) are sent with every request of the
      client: {!val-run}, pages, the polls of long-running operations, media
      requests, those to an upload's session URI included (on any host,
      also those sent without credentials). They replace the headers of
      the same names (in any case) that the operation sends, its
      generated [x-goog-api-version] (polls included) and
      {!Gcloud_runtime.with_headers}' included; a call's [run ~headers]
      replace them. Credentials and the quota project are not client
      headers: [Authorization], [x-goog-api-key] and [x-goog-user-project]
      fail with [Invalid_argument] ({!Gcloud_runtime.client_headers}). A
      [User-Agent] or [Content-Type] among them is ignored (see
      [user_agent]). Not sent to token endpoints. Put no secret in them.

      Endpoints ({!Gcloud_runtime.Endpoint}): an operation goes to its API's
      root URL ([https://pubsub.googleapis.com/]), but for an API that
      serves located resources on their location's endpoint (Secret
      Manager, Vertex AI), whose request names one
      ([projects/P/locations/europe-west1/secrets/S]): that endpoint
      (regional, else locational: Vertex AI's
      [europe-west1-aiplatform.googleapis.com]), and the global one for its
      other requests, whatever [location] (such an API serves each
      resource on one endpoint). With [location], an
      operation of any other API goes to its regional endpoint for
      [location] ([https://pubsub.europe-west1.rep.googleapis.com/]), and
      fails with [Invalid_argument] (before any request) if the API lists
      none there: use a client without [location] for such APIs.
      ({!Gcloud_runtime.Endpoint.at} picks an endpoint per operation.)
      [universe_domain] (default [GOOGLE_CLOUD_UNIVERSE_DOMAIN], else
      [googleapis.com]; for credentials, theirs): hosts ending in
      [.googleapis.com] are moved to it ({!Gcloud_runtime.Endpoint.in_universe}).
      mTLS endpoints are not supported. [base_url] replaces all of this. *)

  val of_credentials :
    ?base_url:string ->
    ?timeout:float ->
    ?retry:Openapi_runner.Retry.t ->
    ?log:(Openapi_runner.Log.event -> unit) ->
    ?user_agent:string ->
    ?cache:Openapi_runner.Cache.t ->
    ?headers:(string * string) list ->
    ?project:string ->
    ?location:string ->
    ?allow_http:bool ->
    Auth.credentials ->
    t
  (** A client whose requests carry the credentials' token (renewed as
      needed) and quota project: the runner asks {!Auth.credentials_provider} for them
      before each attempt, so that a retry after a backoff has a token
      still valid. A request refused with 401 is sent once more at once
      with a new token (one renewal however many requests were refused
      with the same token), whatever its method, and without counting as a
      retry; not with {!Auth.static} credentials, which are not renewed.
      [allow_http] and [headers] as in {!make}: a request [allow_http]
      refuses fetches no token. *)

  val default :
    ?base_url:string ->
    ?timeout:float ->
    ?retry:Openapi_runner.Retry.t ->
    ?log:(Openapi_runner.Log.event -> unit) ->
    ?user_agent:string ->
    ?cache:Openapi_runner.Cache.t ->
    ?headers:(string * string) list ->
    ?allow_http:bool ->
    ?trust_urls:bool ->
    ?universe_domain:string ->
    ?scopes:string list ->
    ?quota_project:string ->
    ?project:string ->
    ?location:string ->
    ?signer_of_pem:(string -> (Openapi_oauth2.Jwt.signer, string) result) ->
    ?subject:string ->
    unit ->
    t Lwt.t
  (** A client with application default credentials ({!Auth.default}). Fails
      with [Gcloud_runtime.Error (Auth _)] if there are none. Service-account
      keys need [signer_of_pem] ([Gcloud_auth_service_account.signer]).
      [subject]: domain-wide delegation ({!Auth.default}). [headers] as in
      {!make}, checked before the credentials are looked for. *)

  val credentials : t -> Auth.credentials option
  (** The credentials of {!of_credentials} and {!default}. *)

  val project : t -> string option Lwt.t
  (** The project to use when a call names none (the service layers'
      default project): the client's [project], else, for credentials
      ({!of_credentials}, {!default}), their project id
      ({!Auth.project_id}: [GOOGLE_CLOUD_PROJECT] or [GCLOUD_PROJECT], a
      service-account key's [project_id], gcloud's configuration for its
      well-known file, the metadata server), else their quota project; for
      {!make}'s, [GOOGLE_CLOUD_PROJECT] or [GCLOUD_PROJECT]
      ({!Gcloud_auth.env_project}), else its [quota_project]. [None]
      without any. No request but the metadata server's (once, cached). *)

  val retry_policy : t -> Openapi_runner.Retry.t
  (** The client's retry policy ([~retry]; default
      {!Openapi_runner.Retry.default}), for code that retries on its own
      what {!with_response_body} sends once (the service layers' streams). *)
end

val run :
  ?timeout:float ->
  ?retry:Openapi_runner.Retry.t ->
  ?idempotent:bool ->
  ?follow_redirects:bool ->
  ?headers:(string * string) list ->
  ?on_response:(status:int -> headers:(string * string) list -> unit) ->
  ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
  ?verdict:
    (Openapi_runner.error ->
    Openapi_runner.Retry.verdict ->
    Openapi_runner.Retry.verdict) ->
  ?credentials:bool ->
  Client.t ->
  'a Gcloud_runtime.op ->
  'a Lwt.t
(** [run client op] sends the request of [op] with the client's credentials
    and settings, and decodes the response; fails with
    {!Gcloud_runtime.Error}. The names, the order of the arguments and the
    options are those of every SDK built on openapi-gen
    ({!Openapi_lwt.CALLS}); {!val-fold_pages}, {!val-all} and {!val-items} take the
    same options, for each page.

    - [timeout]: per attempt, in seconds (default: the client's).
    - [retry]: the retry policy (default: the client's). Rate limits are
      retried whatever the method, other failures only if the request is
      idempotent ({!Gcloud_runtime.retry_rules}).
    - [idempotent]: whether the request may be sent again after a failure
      (default: the operation's, else by method).
    - [follow_redirects]: whether redirects are followed (default: yes,
      unless the operation's response is raw). The credentials are not
      sent after a redirect to another origin.
    - [headers] are added to the request, replacing the operation's and
      the client's of the same names ({!Openapi_runtime.add_headers} and
      {!Gcloud_runtime.with_headers} do the same for an operation given to
      any other function, but a client's headers replace theirs).
    - [on_response] is called with the status and headers of every
      response (each attempt, each redirect).
    - [on_retry] is called before each retry with the number of the
      attempt that failed (from 1), the delay before the next one, in
      seconds, and the error as the runner has it
      ({!Gcloud_runtime.of_runner_error} gives the one the call fails
      with). A 401 that renews a provider's token is such a retry, with a
      delay of 0.
    - [verdict e v] decides how this call retries a failure: [e] is the
      error as the runner has it, as [on_retry] gets it (a rate limit is
      {!Openapi_runner.constructor-Rate_limited}), and [v] the verdict of
      {!Gcloud_runtime.retry_rules}, with the server's delay
      ([Retry-After], else a [RetryInfo] detail). Its answer is the verdict
      applied, such as [Retry { delay; safe = true }] to retry a [503] of a
      [POST] that the server did not perform, or [Fail] never to retry. The
      retry policy still bounds the retries, and [safe = false] retries
      only an idempotent request.
    - With [~credentials:false] (default [true]), the request carries
      none of the client's credentials: no [Authorization], no API key,
      no [x-goog-user-project], and no token is fetched. Such a request
      may go over plain [http] ({!Client.make}'s [allow_http] is about
      credentials). It is for a URL that carries its own authorization,
      such as a signed URL. The client's headers, the operation's and
      the call's [headers] are sent as they are, and the request goes
      where any other goes: to the client's [base_url] if it has one,
      else to the operation's endpoint. *)

val with_response_body :
  ?timeout:float ->
  ?on_response:(status:int -> headers:(string * string) list -> unit) ->
  ?deadline:float ->
  Client.t ->
  'a Gcloud_runtime.op ->
  (int -> (string * string) list -> (unit -> string option Lwt.t) -> 'b Lwt.t) ->
  'b Lwt.t
(** [with_response_body client op f]: the request of [op], as {!val-run} sends
    it, and [f status headers read] once a 2xx response's status and
    headers have arrived, [read ()] giving the body's next bytes as they
    come ([None] at the end): for code that reads a body on demand and
    retries on its own ({!val-stream_with} and {!val-with_stream} decode a
    streamed answer, such as server-sent events, with {!val-run}'s
    retries). One attempt (a 401
    renews a provider's token
    first); another status fails with {!Gcloud_runtime.Error} before
    [f]; [timeout] (default: the client's) bounds the wait for the
    headers, then each wait for body bytes. The transfer is closed when
    [f]'s promise is determined; [on_response] as {!val-run}'s.
    [deadline] (none by default) limits the whole call, in seconds: once
    it has passed, the transfer is aborted, and [read] fails with
    [Other (Deadline _)], as does [with_response_body] if no response had
    come. In full: {!Gcloud_runtime.RUNNER.with_response_body} (whose
    callers send no deadline). *)

(** {!val-run}, the backend's [sleep] and clock, {!with_response_body}: what
    code written once over the runners ({!Gcloud_runtime.Helpers}, the
    service layers, {!Gcloud_media}) takes. *)
module Runner :
  Gcloud_runtime.RUNNER with type 'a io = 'a Lwt.t and type client = Client.t

(** {1 Pages} *)

val fold_pages :
  ?timeout:float ->
  ?retry:Openapi_runner.Retry.t ->
  ?idempotent:bool ->
  ?follow_redirects:bool ->
  ?headers:(string * string) list ->
  ?on_response:(status:int -> headers:(string * string) list -> unit) ->
  ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
  ?verdict:
    (Openapi_runner.error ->
    Openapi_runner.Retry.verdict ->
    Openapi_runner.Retry.verdict) ->
  ?credentials:bool ->
  Client.t ->
  ('acc -> ('r, 'i) Gcloud_runtime.Page.t -> 'acc Lwt.t) ->
  'acc ->
  ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
  'acc Lwt.t
(** [fold_pages client f acc op] fetches the pages of a paginated list one
    after the other, from the one the operation asks for, following
    [nextPageToken]: until a page has none or an empty one; fails with
    [Page_cycle] if a page gives back a token already sent. The options
    are {!val-run}'s, for each page; [idempotent] defaults to [true]: page
    requests are reads, retried as idempotent. *)

val all :
  ?timeout:float ->
  ?retry:Openapi_runner.Retry.t ->
  ?idempotent:bool ->
  ?follow_redirects:bool ->
  ?headers:(string * string) list ->
  ?on_response:(status:int -> headers:(string * string) list -> unit) ->
  ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
  ?verdict:
    (Openapi_runner.error ->
    Openapi_runner.Retry.verdict ->
    Openapi_runner.Retry.verdict) ->
  ?credentials:bool ->
  Client.t ->
  ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
  'i list Lwt.t
(** All the items of a paginated list, as {!val-fold_pages} gets them, e.g.
    [all client (Gcloud_pubsub_v1.Projects.Topics.list ~project ())]. *)

val items :
  ?timeout:float ->
  ?retry:Openapi_runner.Retry.t ->
  ?idempotent:bool ->
  ?follow_redirects:bool ->
  ?headers:(string * string) list ->
  ?on_response:(status:int -> headers:(string * string) list -> unit) ->
  ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
  ?verdict:
    (Openapi_runner.error ->
    Openapi_runner.Retry.verdict ->
    Openapi_runner.Retry.verdict) ->
  ?credentials:bool ->
  Client.t ->
  ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
  'i Lwt_seq.t
(** The items, fetching each page when the previous one is consumed, and
    the first one when the first item is; the options as {!val-fold_pages}'s. *)

(** {1 Waiting for a job} *)

val poll :
  ?timeout:float ->
  ?retry:Openapi_runner.Retry.t ->
  ?idempotent:bool ->
  ?follow_redirects:bool ->
  ?headers:(string * string) list ->
  ?on_response:(status:int -> headers:(string * string) list -> unit) ->
  ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
  ?verdict:
    (Openapi_runner.error ->
    Openapi_runner.Retry.verdict ->
    Openapi_runner.Retry.verdict) ->
  ?credentials:bool ->
  ?deadline:float ->
  ?min_timeout:float ->
  ?backoff:Openapi_runner.Poll.backoff ->
  ?first:'a ->
  Client.t ->
  ('a -> 'b option) ->
  'a Gcloud_runtime.op ->
  'b Lwt.t
(** [poll client ready op] waits for a job to be done: it sends [op], as
    {!val-run} sends it, until [ready] of its answer is [Some r], and gives
    [r]. This is openapi-gen's [poll] ({!Openapi_lwt.CALLS.poll}) on
    {!val-run}'s requests: [op] at once, then after each of [backoff]'s
    delays (default {!Openapi_runner.Poll.default_backoff}: 1 s, then 1.5
    times longer each time, up to 20 s).

    - [first]: an answer already in hand, such as the one of the request
      that started the job. Nothing is sent if it is ready; otherwise the
      first request comes after the first delay.
    - [deadline], in seconds: the last request is made then, and if its
      answer is not ready, [poll] fails with [Operation_timeout] (its
      [name] is [op]'s path). Each request's timeout is then cut to the
      time left, but not below [min_timeout] (default 1 s; less for a
      request that waits itself), and no retry starts once the deadline
      has passed. A request that gets no response once the deadline has
      passed makes [poll] fail with [Operation_timeout] too. Without a
      deadline, it waits as long as the job takes.
    - The other options are {!val-run}'s, for each request.

    A request that fails, after its retries, makes [poll] fail with its
    error: {!Gcloud_runtime.Error}, as {!val-run}'s. Cancelling the promise
    stops the waiting, not the job.

    Google's long-running operations have their own wait,
    {!Operation.wait}: it starts from the operation that a method
    returned, polls with the operation's own method ([operations.get],
    Compute's [wait]), gives the operation's typed result or fails with
    [Operation_failed], and can cancel the operation at its deadline.
    [poll] is for the other things to wait for, such as a resource that
    reaches a state, or a job of an API without operations. *)

(** {1 Streamed responses} *)

val stream_with :
  ?timeout:float ->
  ?retry:Openapi_runner.Retry.t ->
  ?idempotent:bool ->
  ?follow_redirects:bool ->
  ?headers:(string * string) list ->
  ?on_response:(status:int -> headers:(string * string) list -> unit) ->
  ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
  ?verdict:
    (Openapi_runner.error ->
    Openapi_runner.Retry.verdict ->
    Openapi_runner.Retry.verdict) ->
  ?credentials:bool ->
  ?deadline:float ->
  ?count_pauses:bool ->
  ?on_item:('i -> unit Lwt.t) ->
  ?whole:('a -> 'r) ->
  Client.t ->
  (unit -> ('i, 'r) Openapi_runner.Stream.t) ->
  'a Gcloud_runtime.op ->
  'r Lwt.t
(** [stream_with client decoder op] sends [op], as {!val-run} sends it,
    and reads its response as it comes, such as server-sent events or JSON
    Lines. [decoder ()] makes a decoder ({!Openapi_runner.Stream}: its
    [sse], [sse_json] and [json_lines], or one of the caller's), which
    cuts the body into items, each given to [on_item] as it comes, and
    [stream_with] gives the decoder's result once the body has ended. This
    is openapi-gen's [stream_with] ({!Openapi_lwt.CALLS.stream_with}) on
    {!val-run}'s requests. {!val-with_stream} gives the same items to a
    function that reads them as it wants them, such as to hand them on as
    a stream of its own. {!with_response_body} gives the raw body of one
    attempt, for code that cuts it and retries on its own (the Vertex AI
    layer's streams).

    - With [whole], a response that is not [text/event-stream] (such as an
      answer asked for without streaming) is decoded at once as [op]
      describes, and its result is [whole] of that; no item is given.
    - A response that is not a 2xx fails as {!val-run}'s do, whatever its
      content type, and the decoder sees nothing of it.
    - Retries apply until the first item, so that no item is given twice:
      within each attempt, the body is read until the decoder gives its
      first item, or ends. A failure before then, such as a body that
      breaks off or an error event that the decoder raises
      ([Openapi_runner.Error]), is retried only if [verdict] says so: its
      verdict is [Fail] by default. Once an item has been given, a failure
      fails [stream_with], is not retried, and closes the body: a body
      that breaks off is a transport error, not an end, and the decoder's
      [finish] is not called. The decoder gets the next piece of the body
      once [on_item] has returned for the items before it.
    - To stop early, such as when a reader no longer wants the rest of an
      answer, raise from [on_item]: the body is closed, and [stream_with]
      fails with that exception. Cancelling the promise closes it too,
      also while [on_item] waits.
    - [timeout] (default: the client's) bounds each wait for the body: the
      stream may last as long as it keeps moving, and the time [on_item]
      takes does not count. With [~count_pauses:true] (default [false]),
      it counts: the body must move within [timeout] seconds, [on_item]'s
      time included.
    - [deadline] (none by default) limits the whole call, in seconds from
      its start: its retries, the wait for the response, and the body.
      Once it has passed, no retry starts, no more items are given, the
      connection is closed, and [stream_with] fails at once with
      [Other (Deadline _)] ({!Openapi_runner.constructor-Deadline}), also
      while [on_item] waits (its promise is cancelled). A response that
      came in time, such as a 403, fails as usual.
    - Failures are {!Gcloud_runtime.Error}, as {!val-run}'s; a decoder's
      ([Openapi_runner.Error], such as an event that does not decode or is
      longer than its [max_size]) too, as [Other (Unexpected _)] with
      status 200. Other exceptions of [on_item] and of the decoder pass as
      they are.
    - The other options are {!val-run}'s. *)

type ('i, 'r) reader = ('i, 'r) Openapi_lwt.reader = {
  next : unit -> 'i option Lwt.t;
      (** [next ()] is the next item, as soon as the decoder has it, or
          [None] once the body has ended and given all its items, and then
          again. It fails as {!val-stream_with} does, and then the same way
          at each call. Call it again only once the previous call is
          determined. Once [with_stream]'s function is done, a call still
          waiting, or a later one, gives [None]. *)
  result : unit -> 'r;
      (** [result ()] is the decoder's result, once [next] has given
          [None]. Before that, it raises [Invalid_argument]. *)
}
(** A stream's items, read as they are wanted ({!val-with_stream}). *)

val with_stream :
  ?timeout:float ->
  ?retry:Openapi_runner.Retry.t ->
  ?idempotent:bool ->
  ?follow_redirects:bool ->
  ?headers:(string * string) list ->
  ?on_response:(status:int -> headers:(string * string) list -> unit) ->
  ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
  ?verdict:
    (Openapi_runner.error ->
    Openapi_runner.Retry.verdict ->
    Openapi_runner.Retry.verdict) ->
  ?credentials:bool ->
  ?deadline:float ->
  ?count_pauses:bool ->
  ?whole:('a -> 'r) ->
  Client.t ->
  (unit -> ('i, 'r) Openapi_runner.Stream.t) ->
  'a Gcloud_runtime.op ->
  (('i, 'r) reader -> 'b Lwt.t) ->
  'b Lwt.t
(** [with_stream client decoder op f] is {!val-stream_with} with the items
    read as they are wanted rather than given as they come: [f r] reads
    them with [r.next ()] ({!type-reader}). This is openapi-gen's
    [with_stream] ({!Openapi_lwt.CALLS.with_stream}) on {!val-run}'s
    requests.

    - [f] is called once the first item has come, or the body has ended,
      after retries as for [stream_with]: until the first item, and as
      [verdict] says for a failure of the body.
    - The connection is closed once [f]'s promise is determined, whether
      the body has been read to its end or not: to stop early, return.
      Cancelling the promise closes it too.
    - [timeout] (default: the client's) bounds each wait for the body
      within [next]: [f] may take as long as it needs between two reads.
      With [~count_pauses:true] (default [false]), the time between two
      reads counts too: [f] must ask for the next item within [timeout]
      seconds of the last piece of the body.
    - [deadline] limits the whole call, as for [stream_with]: once it has
      passed, [next] fails with [Other (Deadline _)]; [f] is not
      cancelled.
    - With [whole], a response that is not [text/event-stream] gives no
      item, and [result] is [whole] of the decoded response.
    - Failures are {!Gcloud_runtime.Error}, [next]'s included, as
      [stream_with]'s. The other options are {!val-run}'s. *)

(** {1 Bound clients} *)

type bound = {
  client : Client.t;  (** The client. *)
  run :
    'a.
    ?timeout:float ->
    ?retry:Openapi_runner.Retry.t ->
    ?idempotent:bool ->
    ?follow_redirects:bool ->
    ?headers:(string * string) list ->
    ?on_response:(status:int -> headers:(string * string) list -> unit) ->
    ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
    ?verdict:
      (Openapi_runner.error ->
      Openapi_runner.Retry.verdict ->
      Openapi_runner.Retry.verdict) ->
    ?credentials:bool ->
    'a Gcloud_runtime.op ->
    'a Lwt.t;
      (** {!val-run} *)
  fold_pages :
    'r 'i 'acc.
    ?timeout:float ->
    ?retry:Openapi_runner.Retry.t ->
    ?idempotent:bool ->
    ?follow_redirects:bool ->
    ?headers:(string * string) list ->
    ?on_response:(status:int -> headers:(string * string) list -> unit) ->
    ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
    ?verdict:
      (Openapi_runner.error ->
      Openapi_runner.Retry.verdict ->
      Openapi_runner.Retry.verdict) ->
    ?credentials:bool ->
    ('acc -> ('r, 'i) Gcloud_runtime.Page.t -> 'acc Lwt.t) ->
    'acc ->
    ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
    'acc Lwt.t;
      (** {!val-fold_pages} *)
  all :
    'r 'i.
    ?timeout:float ->
    ?retry:Openapi_runner.Retry.t ->
    ?idempotent:bool ->
    ?follow_redirects:bool ->
    ?headers:(string * string) list ->
    ?on_response:(status:int -> headers:(string * string) list -> unit) ->
    ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
    ?verdict:
      (Openapi_runner.error ->
      Openapi_runner.Retry.verdict ->
      Openapi_runner.Retry.verdict) ->
    ?credentials:bool ->
    ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
    'i list Lwt.t;
      (** {!val-all} *)
  items :
    'r 'i.
    ?timeout:float ->
    ?retry:Openapi_runner.Retry.t ->
    ?idempotent:bool ->
    ?follow_redirects:bool ->
    ?headers:(string * string) list ->
    ?on_response:(status:int -> headers:(string * string) list -> unit) ->
    ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
    ?verdict:
      (Openapi_runner.error ->
      Openapi_runner.Retry.verdict ->
      Openapi_runner.Retry.verdict) ->
    ?credentials:bool ->
    ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
    'i Lwt_seq.t;
      (** {!val-items} *)
  poll :
    'a 'b.
    ?timeout:float ->
    ?retry:Openapi_runner.Retry.t ->
    ?idempotent:bool ->
    ?follow_redirects:bool ->
    ?headers:(string * string) list ->
    ?on_response:(status:int -> headers:(string * string) list -> unit) ->
    ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
    ?verdict:
      (Openapi_runner.error ->
      Openapi_runner.Retry.verdict ->
      Openapi_runner.Retry.verdict) ->
    ?credentials:bool ->
    ?deadline:float ->
    ?min_timeout:float ->
    ?backoff:Openapi_runner.Poll.backoff ->
    ?first:'a ->
    ('a -> 'b option) ->
    'a Gcloud_runtime.op ->
    'b Lwt.t;
      (** {!val-poll} *)
  stream_with :
    'a 'i 'r.
    ?timeout:float ->
    ?retry:Openapi_runner.Retry.t ->
    ?idempotent:bool ->
    ?follow_redirects:bool ->
    ?headers:(string * string) list ->
    ?on_response:(status:int -> headers:(string * string) list -> unit) ->
    ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
    ?verdict:
      (Openapi_runner.error ->
      Openapi_runner.Retry.verdict ->
      Openapi_runner.Retry.verdict) ->
    ?credentials:bool ->
    ?deadline:float ->
    ?count_pauses:bool ->
    ?on_item:('i -> unit Lwt.t) ->
    ?whole:('a -> 'r) ->
    (unit -> ('i, 'r) Openapi_runner.Stream.t) ->
    'a Gcloud_runtime.op ->
    'r Lwt.t;
      (** {!val-stream_with} *)
  with_stream :
    'a 'i 'r 'b.
    ?timeout:float ->
    ?retry:Openapi_runner.Retry.t ->
    ?idempotent:bool ->
    ?follow_redirects:bool ->
    ?headers:(string * string) list ->
    ?on_response:(status:int -> headers:(string * string) list -> unit) ->
    ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
    ?verdict:
      (Openapi_runner.error ->
      Openapi_runner.Retry.verdict ->
      Openapi_runner.Retry.verdict) ->
    ?credentials:bool ->
    ?deadline:float ->
    ?count_pauses:bool ->
    ?whole:('a -> 'r) ->
    (unit -> ('i, 'r) Openapi_runner.Stream.t) ->
    'a Gcloud_runtime.op ->
    (('i, 'r) reader -> 'b Lwt.t) ->
    'b Lwt.t;
      (** {!val-with_stream} *)
}
(** The functions above bound to a client, with the field names of
    openapi-gen's runners ([Openapi_lwt.S.bound]): [let g = bound client in
    g.all op]. A field keeps the options and works at any type, which
    [let run = run client] would not; it is not a function name, though:
    [List.map g.run ops] is refused, [List.map (fun op -> g.run op) ops]
    is not. *)

val bound : Client.t -> bound
(** [bound client] is {!val-run}, {!val-fold_pages}, {!val-all},
    {!val-items}, {!val-poll}, {!val-stream_with} and {!val-with_stream},
    bound to [client]. *)

(** {1 Long-running operations} *)

module Operation : sig
  val wait :
    ?deadline:float ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    ?cancel_on_timeout:bool ->
    Client.t ->
    'a Gcloud_runtime.Operation.t ->
    'a Lwt.t
  (** The result of an operation, once done: polled (with
      {!Gcloud_runtime.Operation.get}) after [backoff]'s delays
      (default {!Gcloud_runtime.Operation.default_backoff}), until done or
      [deadline] seconds have passed (default 3600), then fails with
      [Operation_timeout], after cancelling the operation if
      [cancel_on_timeout] (default [false]) and its API can (one attempt,
      at most 10 s). A blocking poll (Compute's [wait] method, which
      answers within 2 minutes) that would outlast the deadline is made
      once, with the time left as its timeout. Fails with
      [Operation_failed] if it ends with an error. Cancelling the promise
      stops the polling, not the operation. *)

  val poll :
    Client.t ->
    'a Gcloud_runtime.Operation.t ->
    'a Gcloud_runtime.Operation.t Lwt.t
  (** The operation as it is now. *)

  val cancel : Client.t -> _ Gcloud_runtime.Operation.t -> unit Lwt.t
  (** Ask the API to cancel the operation (its [operations.cancel]); a
      wait then ends with [Operation_failed] ([CANCELLED]), or with the
      result if the operation finished first. Fails with [Invalid_argument]
      if the API cannot cancel it. *)

  val run_and_wait :
    ?timeout:float ->
    ?deadline:float ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    ?cancel_on_timeout:bool ->
    Client.t ->
    'a Gcloud_runtime.Operation.t Gcloud_runtime.op ->
    'a Lwt.t
  (** {!val-run}, then {!wait}. *)
end

(** {1 Media}

    Uploads and downloads of media methods ({!Gcloud_media}): e.g.
    [Media.upload client (Objects.insert_media ~bucket ~name ()) (String
    data)], [Media.download client (Objects.get_media ~bucket ~object_ ())].
    Failures are {!Gcloud_runtime.Error}. *)

module Media : sig
  (** @inline *)
  include Gcloud_media.S with type 'a io = 'a Lwt.t and type client = Client.t

  val of_stream : ?length:int64 -> string Lwt_stream.t -> data
  (** Data read from a stream ([length]: how many bytes it gives, if
      known). *)

  val download :
    ?range:int64 * int64 option ->
    ?retry:Openapi_runner.Retry.t ->
    ?timeout:float ->
    Client.t ->
    Gcloud_media.download ->
    (Gcloud_media.media * string Lwt_stream.t) Lwt.t
  (** The first response's {!Gcloud_media.media} and the body, resumed
      after failures as {!download_to} does; reading the stream fails with
      the error that ends the download (including a CRC32C mismatch,
      at the end). Read it to the end: a stream left unread holds the
      transfer until its idle timeout. *)

  val download_string :
    ?range:int64 * int64 option ->
    ?retry:Openapi_runner.Retry.t ->
    ?timeout:float ->
    Client.t ->
    Gcloud_media.download ->
    (Gcloud_media.media * string) Lwt.t
  (** The whole body, in memory. *)
end
