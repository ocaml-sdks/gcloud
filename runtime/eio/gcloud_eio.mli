(** Run Google API operations with Eio (natively).

    A thin layer over [Openapi_eio.Make (Gcloud_runtime.Api)], which sends
    the requests with httpc (ocaml-sdks/navette) and its Eio driver: the
    client holds Google credentials and a connection context, and failures
    raise {!Gcloud_runtime.Error}. Retries as [Gcloud_lwt]'s. *)

type conn = Openapi_eio.t
(** A connection context: an httpc client, whose pool of connections the
    clients ({!Client.t}) that hold it share. [Openapi_eio.of_httpc] makes
    one of an httpc client that the program made itself, and
    [Openapi_eio.http] gives a context's httpc client. *)

val make :
  ?authenticator:X509.Authenticator.t ->
  ?config:Httpc.Client.config ->
  sw:Eio.Switch.t ->
  net:_ Eio.Net.t ->
  clock:_ Eio.Time.clock ->
  unit ->
  conn
(** [make ~sw ~net ~clock ()] is a connection context ([Openapi_eio.make]),
    such as [make ~sw ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock
    env) ()]: a new httpc client, whose connections stay open until [sw]
    ends, or until they have been idle for a while. [authenticator]
    defaults to the system's CA certificates, read at the first https
    connection (if they cannot be read, https requests fail with a
    transport error, [Transport] or [Not_sent]). [config] is httpc's: by default
    [Httpc.Client.default_config] (the proxies of the environment, the
    limits of the pool), but with plain http to any host, which each
    client's [allow_http] then decides ({!Client.make}). A [config] of the
    program's keeps its own [cleartext], which applies on top.

    The client closes with [sw]: a request made once [sw] has ended fails
    at once with [Other (Unsendable _)] (cannot be sent: the client is
    closed), without a retry, and so does one made in a release function of [sw]
    that would need a new connection; one that can use a connection still
    open goes on. *)

(** {1 Credentials} *)

module Io : Gcloud_auth.IO with type 'a t = 'a
(** One renewal of a token at a time, with [Openapi_eio.Lock]: a fibre
    cancelled while it waits for another's renewal returns at once; one
    cancelled while it runs the renewal returns when the renewal ends
    ([Eio.Cancel.protect]), its token saved, so that a refresh token that
    the server replaced is kept and the new access token serves the next
    caller. The wait is bounded as {!Gcloud_auth.S.val-credentials} says:
    for gcloud's providers, each token request makes at most 3 attempts
    (5 to the metadata server) of 60 s each, the timeout of {!http}'s
    clients unless [~timeout] says otherwise, with at most 60 s between
    them. An [Eio.Time.with_timeout] around a request does not cut that
    wait short. If the switch given to {!make} is cancelled while a
    renewal runs (an exception in another fibre of that switch, for
    example), the renewal goes on to its end in the same bounds, and the
    switch ends after it. *)

module Auth : Gcloud_auth.S with type 'a io = 'a
(** {!Gcloud_auth} over Eio, in direct style. *)

val http :
  ?timeout:float ->
  ?log:(Openapi_runner.Log.event -> unit) ->
  ?user_agent:string ->
  ?now:(unit -> float) ->
  conn ->
  Auth.http
(** How providers reach token endpoints: the runner's [run], with
    [timeout] per attempt (default 60 s) and [now] (default: the
    context's clock). Its requests are secret operations
    ({!Openapi_runtime.op.secret}): their log events, [log]'s or
    [GCLOUD_LOG]'s, carry no body. *)

(** {1 OAuth 2.0}

    As [Gcloud_lwt]'s: [openapi-oauth2]'s flows with token requests through
    {!http}. *)

(** [Openapi_oauth2.Make] over {!http}'s client
    ([Gcloud_oauth.Token_runner]: no credentials, no base URL, its log
    and timeouts), with [Openapi_eio.Lock] ([Eio.Mutex]) as the lock of
    [Oauth.credentials], whose refresh goes on when the fiber that
    started it is cancelled ([Eio.Cancel.protect]): [Oauth.exchange
    (http conn) session code] exchanges the code of a user's consent
    ([Gcloud_oauth.grant] makes the token a grant). [Oauth.revoke (http
    conn) (Gcloud_oauth.oauth_client app) token] revokes it, when the
    user signs out, at Google's endpoint
    ([Gcloud_oauth.revocation_endpoint]). Google's user credentials are
    {!Auth.of_grant}'s, on the token client of {!Auth}, rather than
    [Oauth.credentials]. *)
module Oauth : Openapi_oauth2.S with type 'a io := 'a and type http := Auth.http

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
    conn ->
    t
  (** As [Gcloud_lwt.Client.make], with a connection context ([headers]:
      sent with every request; [Authorization], [x-goog-api-key] and
      [x-goog-user-project] raise [Invalid_argument]). *)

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
    conn ->
    t
  (** As [Gcloud_lwt.Client.of_credentials]. *)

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
    conn ->
    t
  (** As [Gcloud_lwt.Client.default]; raises [Gcloud_runtime.Error (Auth _)]
      without credentials. *)

  val credentials : t -> Auth.credentials option

  val project : t -> string option
  (** As [Gcloud_lwt.Client.project]. *)

  val retry_policy : t -> Openapi_runner.Retry.t
  (** As [Gcloud_lwt.Client.retry_policy]. *)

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
    t ->
    t
  (** [with_ c] is the client [c] with other settings for its calls, as
      openapi-gen's [Client.with_] ({!Openapi_eio.S.Client.with_}) and
      [Gcloud_lwt.Client.with_]: [timeout] (per attempt), [retry],
      [headers] (replacing the operation's and the client's; not
      [Authorization], [x-goog-api-key] nor [x-goog-user-project]:
      [Invalid_argument]), whether to
      [follow_redirects], [base_url] (in place of every operation's root
      URL, as {!make}'s; the credentials go there too), [~credentials:false] (none of the client's
      credentials: no [Authorization], API key or [x-goog-user-project], no
      token fetched, plain [http] as without credentials: {!make}'s
      [allow_http]), [on_response] (every
      response, a redirect's included), [on_retry] (before each retry: the attempt that failed,
      from 1, the delay and the runner's error) and [verdict] (how a
      failure is retried: the runner's error and the verdict of
      {!Gcloud_runtime.retry_rules} in, the verdict applied out), such as
      [run (Client.with_ ~timeout:600. c) op]. It shares the credentials,
      the connection context, the pacing and the cache of [c]; the
      settings not given are those of [c], and the callbacks come on top
      of those of [c]. *)
end

val run : Client.t -> 'a Gcloud_runtime.op -> 'a
(** [run client op] sends the request of [op] with the client's
    credentials and settings ({!Client.with_}) and decodes the response;
    raises {!Gcloud_runtime.Error}. The names and the order of the
    arguments are those of every SDK built on openapi-gen
    ({!Openapi_eio.CALLS}). *)

val with_response_body :
  ?deadline:float ->
  Client.t ->
  'a Gcloud_runtime.op ->
  (int -> (string * string) list -> (unit -> string option) -> 'b) ->
  'b
(** [with_response_body client op f]: the request of [op], as {!val-run} sends
    it, and [f status headers read] once a 2xx response's status and
    headers have arrived, [read ()] giving the body's next bytes as they
    come ([None] at the end). One attempt (a 401 renews a provider's token
    first); another status raises {!Gcloud_runtime.Error} before [f];
    the client's timeout bounds the wait for the headers, then each wait
    for body bytes: when nothing has moved for that long, because the body
    stalls or [f] does not read, the body is aborted, and [read] then
    raises the timeout. The transfer is released when [f] returns; the
    client's [on_response] is called as for {!val-run}. [deadline] (none
    by default) limits the whole call, in seconds: once it has passed, the
    body is aborted, and [read] raises [Other (Deadline _)], as the call
    does if no response had come. In full:
    {!Gcloud_runtime.RUNNER.with_response_body} (whose callers send no
    deadline). *)

(** {!val-run}, [sleep] and the clock of the client's connection context,
    {!with_response_body}: what code written once over the runners
    ({!Gcloud_runtime.Helpers}, the service layers, {!Gcloud_media})
    takes. *)
module Runner :
  Gcloud_runtime.RUNNER with type 'a io = 'a and type client = Client.t

(** {1 Pages} *)

val fold_pages :
  Client.t ->
  ('acc -> ('r, 'i) Gcloud_runtime.Page.t -> 'acc) ->
  'acc ->
  ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
  'acc
(** As [Gcloud_lwt.fold_pages]: the client's settings apply to each page,
    requested as idempotent unless the operation says otherwise
    ({!Gcloud_runtime.Page.idempotent}). *)

val fold_pages_until :
  Client.t ->
  ('acc ->
  ('r, 'i) Gcloud_runtime.Page.t ->
  [ `Continue of 'acc | `Stop of 'acc ]) ->
  'acc ->
  ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
  'acc
(** [fold_pages_until client f acc op] is {!val-fold_pages}, but [f] says
    whether to go on: [`Continue acc] asks for the next page, if there is
    one, and [`Stop acc] ends the fold with [acc], without asking for
    more. *)

val all :
  Client.t -> ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op -> 'i list
(** All the items of a paginated list, as {!val-fold_pages} gets them. *)

val items :
  Client.t -> ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op -> 'i Seq.t
(** The items, fetching each page when the previous one is consumed (in
    the fiber consuming them, which gets the exceptions), each requested as
    {!val-fold_pages} requests it. *)

(** {1 Waiting for a job} *)

val poll :
  ?deadline:float ->
  ?min_timeout:float ->
  ?backoff:Openapi_runner.Poll.backoff ->
  ?first:'a ->
  Client.t ->
  ('a -> 'b option) ->
  'a Gcloud_runtime.op ->
  'b
(** [poll client ready op] waits for a job to be done, as
    [Gcloud_lwt.poll]: openapi-gen's [poll] ({!Openapi_eio.CALLS.poll}) on
    {!val-run}'s requests, its errors as {!val-run}'s ([Operation_timeout]
    at the deadline); cancelling the fiber stops the waiting, not the job; the delays are
    slept on the clock of the client's connection context. For Google's
    long-running operations, {!Operation.wait} is the typed wait. *)

(** {1 Streamed responses} *)

val stream_with :
  ?deadline:float ->
  ?count_pauses:bool ->
  ?on_item:('i -> unit) ->
  ?whole:('a -> 'r) ->
  Client.t ->
  (unit -> ('i, 'r) Openapi_runner.Stream.t) ->
  'a Gcloud_runtime.op ->
  'r
(** [stream_with client decoder op] sends [op], as {!val-run} sends it,
    and reads its response as it comes, as [Gcloud_lwt.stream_with]:
    openapi-gen's [stream_with] ({!Openapi_eio.CALLS.stream_with}) on
    {!val-run}'s requests, [decoder ()] cutting the body into items
    ({!Openapi_runner.Stream}), each given to [on_item], and the
    decoder's result once the body has ended; with [whole], a response
    that is not [text/event-stream] decoded at once. Retries until the
    first item: within each attempt, the body is read until the decoder
    gives its first item, or ends, and a failure before then (a body that
    breaks off, an error event that the decoder raises) is retried only
    if the client's [verdict] says so ([Fail] by default). Once an item
    has been given,
    a failure is final and closes the body (a body that breaks off is a
    transport error, and the decoder's [finish] is not called). Raising
    from [on_item] closes the body and raises that exception; cancelling
    the fiber closes it too, also while [on_item] waits. The client's
    timeout bounds each wait for the body, the read of a whole answer
    under [whole] included, but not the time [on_item] takes (unless
    [~count_pauses:true]: the body must then move within the timeout,
    [on_item]'s time included); [deadline] (none by default)
    limits the whole call, in seconds: its retries, the wait for the
    response and the body. Once
    it has passed, no retry starts, no more items are given, the
    body is closed and the call raises [Other (Deadline _)]
    ({!Openapi_runner.constructor-Deadline}), at once, [on_item]
    cancelled if it waits; a response that came in time, such as a 403,
    fails as usual. Raises {!Gcloud_runtime.Error}, as {!val-run}, for the
    runner's failures and the decoder's. {!val-with_stream} gives the same
    items to a function that reads them as it wants them;
    {!with_response_body} gives the raw body of one attempt, for code that
    cuts it and retries on its own. *)

type ('i, 'r) reader = ('i, 'r) Openapi_eio.reader = {
  next : unit -> 'i option;
      (** [next ()] is the next item, as soon as the decoder has it, or
          [None] once the body has ended and given all its items, and then
          again. It raises as {!val-stream_with} does, and then the same
          exception at each call. Call it from one fiber at a time. Once
          [with_stream]'s function is done, a call still waiting (also
          in a fiber that outlives the function), or a later one, gives
          [None], and the body is closed. *)
  result : unit -> 'r;
      (** [result ()] is the decoder's result, once [next] has given
          [None]. Before that, it raises [Invalid_argument]. *)
}
(** A stream's items, read as they are wanted ({!val-with_stream}). *)

val with_stream :
  ?deadline:float ->
  ?count_pauses:bool ->
  ?whole:('a -> 'r) ->
  Client.t ->
  (unit -> ('i, 'r) Openapi_runner.Stream.t) ->
  'a Gcloud_runtime.op ->
  (('i, 'r) reader -> 'b) ->
  'b
(** [with_stream client decoder op f] is {!val-stream_with} with the items
    read as they are wanted: [f r] reads them with [r.next ()]
    ({!type-reader}); openapi-gen's [with_stream]
    ({!Openapi_eio.CALLS.with_stream}) on {!val-run}'s requests. [f] is
    called once the first item has come, or the body has ended, after
    retries as for [stream_with]. The body is closed once [f]
    returns, whether the body has been read to its end or not: to stop
    early, return; cancelling the fiber closes it too. The client's
    timeout bounds each wait for the body within [next], the read of a
    whole answer under [whole] included, not the time [f] takes between
    two reads; with [~count_pauses:true], that time counts too: [f] must
    ask for the next item within the timeout of the last piece of the
    body. The body is aborted when a read waits for the timeout, or once
    [deadline] has passed, and [next] raises the timeout's error or
    [Other (Deadline _)]. With [whole], a response that is not
    [text/event-stream] gives no item, and [result] is [whole] of the
    decoded response. Raises {!Gcloud_runtime.Error}, [next] included, as
    [stream_with]. *)

(** {1 Long-running operations} *)

module Operation : sig
  val wait :
    ?deadline:float ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    ?cancel_on_timeout:bool ->
    Client.t ->
    'a Gcloud_runtime.Operation.t ->
    'a
  (** As [Gcloud_lwt.Operation.wait]; cancelling the fiber stops the
      polling, not the operation. *)

  val poll :
    Client.t -> 'a Gcloud_runtime.Operation.t -> 'a Gcloud_runtime.Operation.t

  val cancel : Client.t -> _ Gcloud_runtime.Operation.t -> unit

  val run_and_wait :
    ?deadline:float ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    ?cancel_on_timeout:bool ->
    Client.t ->
    'a Gcloud_runtime.Operation.t Gcloud_runtime.op ->
    'a
end

(** {1 Media}

    Uploads and downloads of media methods ({!Gcloud_media}): e.g.
    [Media.upload client (Objects.insert_media ~bucket ~name ()) (String
    data)]. Failures raise {!Gcloud_runtime.Error}. *)

module Media : sig
  (** @inline *)
  include Gcloud_media.S with type 'a io = 'a and type client = Client.t

  val of_flow : ?length:int64 -> _ Eio.Flow.source -> data
  (** Data read from a flow ([length]: how many bytes it gives, if
      known). *)

  val download :
    ?range:int64 * int64 option ->
    Client.t ->
    Gcloud_media.download ->
    (Gcloud_media.media -> Eio.Flow.source_ty Eio.Resource.t -> 'a) ->
    'a
  (** [download client d f]: [f] with the first response's
      {!Gcloud_media.media} and the body as a flow, resumed after failures
      as {!download_to} does (in a fiber of its own, a few chunks ahead of
      [f]); reading it raises the error that ends the download (including a
      CRC32C mismatch, at the end). The transfer stops when [f] returns. *)

  val download_into :
    ?range:int64 * int64 option ->
    Client.t ->
    Gcloud_media.download ->
    _ Eio.Flow.sink ->
    Gcloud_media.media
  (** The body written to a sink. *)

  val download_string :
    ?range:int64 * int64 option ->
    Client.t ->
    Gcloud_media.download ->
    Gcloud_media.media * string
  (** The whole body, in memory. *)
end
