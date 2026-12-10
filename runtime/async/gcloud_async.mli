(** Run Google API operations with Async.

    A thin layer over [Openapi_async.Make (Gcloud_runtime.Api)] (libcurl),
    with {!Gcloud_auth} over Async, as [Gcloud_lwt]. Failures raise
    {!Gcloud_runtime.Error} to the current monitor; pipes carry them as
    their last element. *)

module Io : Gcloud_auth.IO with type 'a t = 'a Async_kernel.Deferred.t
module Auth : Gcloud_auth.S with type 'a io = 'a Async_kernel.Deferred.t

val http :
  ?timeout:float ->
  ?log:(Openapi_runner.Log.event -> unit) ->
  ?user_agent:string ->
  ?now:(unit -> float) ->
  unit ->
  Auth.http
(** As [Gcloud_lwt.http]. *)

(** {1 OAuth 2.0}

    As [Gcloud_lwt]'s: [openapi-oauth2]'s flows with token requests through
    {!http}. *)

(** [Openapi_oauth2.Make] over {!http}'s client
    ([Gcloud_oauth.Token_runner]: no credentials, no base URL, its log and
    timeouts), with a sequencer that continues after an error as the lock
    of [Oauth.credentials] (a deferred cannot be cancelled: a refresh
    always goes on): [Oauth.exchange (http ()) session code]
    exchanges the code of a user's consent ([Gcloud_oauth.grant] makes the
    token a grant). Google's user credentials are {!Auth.of_grant}'s, on
    the token client of {!Auth}, rather than [Oauth.credentials]. *)
module Oauth :
  Openapi_oauth2.S
    with type 'a io := 'a Async_kernel.Deferred.t
     and type http := Auth.http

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
  (** As [Gcloud_lwt.Client.make] ([headers]: sent with every request;
      [Authorization], [x-goog-api-key] and [x-goog-user-project] raise
      [Invalid_argument]). *)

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
    unit ->
    t Async_kernel.Deferred.t
  (** As [Gcloud_lwt.Client.default]. *)

  val credentials : t -> Auth.credentials option
  (** The credentials of {!of_credentials} and {!default}. *)

  val project : t -> string option Async_kernel.Deferred.t
  (** As [Gcloud_lwt.Client.project]. *)

  val retry_policy : t -> Openapi_runner.Retry.t
  (** As [Gcloud_lwt.Client.retry_policy]. *)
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
  'a Async_kernel.Deferred.t
(** As [Gcloud_lwt.run], [verdict] included: the names, the order of the
    arguments and the options are those of every SDK built on openapi-gen
    ({!Openapi_async.CALLS}). *)

val with_response_body :
  ?timeout:float ->
  ?on_response:(status:int -> headers:(string * string) list -> unit) ->
  ?deadline:float ->
  Client.t ->
  'a Gcloud_runtime.op ->
  (int ->
  (string * string) list ->
  (unit -> string option Async_kernel.Deferred.t) ->
  'b Async_kernel.Deferred.t) ->
  'b Async_kernel.Deferred.t
(** As [Gcloud_lwt.with_response_body]: [f status headers read] with a 2xx
    response, [read ()] giving the body's next bytes as they come ([None]
    at the end, raising {!Gcloud_runtime.Error} if the transfer did not
    complete). The body's pipe is closed, aborting the transfer if it is
    not over, when [f]'s deferred is determined; [on_response] as
    {!val-run}'s. [deadline] (none by default) limits the whole call, in
    seconds: once it has passed, the transfer is aborted, and [read] fails
    with [Other (Deadline _)], as does [with_response_body] if no response
    had come. In full: {!Gcloud_runtime.RUNNER.with_response_body} (whose
    callers send no deadline). *)

(** As [Gcloud_lwt.Runner]: {!val-run}, [sleep], the clock,
    {!with_response_body}. *)
module Runner :
  Gcloud_runtime.RUNNER
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Client.t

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
  ('acc -> ('r, 'i) Gcloud_runtime.Page.t -> 'acc Async_kernel.Deferred.t) ->
  'acc ->
  ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
  'acc Async_kernel.Deferred.t
(** As [Gcloud_lwt.fold_pages]: the options are {!val-run}'s, for each page,
    and [idempotent] defaults to [true]. *)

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
  'i list Async_kernel.Deferred.t
(** All the items of a paginated list, as {!val-fold_pages} gets them. *)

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
  ('i, exn) result Async_kernel.Pipe.Reader.t
(** The items, fetching pages as the pipe is read: [Ok] items, then, if a
    page cannot be fetched, [Error e] ([e] as {!val-run} raises it) as the last
    element. Closing the pipe stops the fetching. The options as
    {!val-fold_pages}'s. *)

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
  'b Async_kernel.Deferred.t
(** [poll client ready op] waits for a job to be done, as
    [Gcloud_lwt.poll]: openapi-gen's [poll] ({!Openapi_async.CALLS.poll}) on
    {!val-run}'s requests, its errors as {!val-run}'s ([Operation_timeout]
    at the deadline); a deferred cannot be cancelled. For Google's
    long-running operations, {!Operation.wait} is the typed wait. *)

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
  ?on_item:('i -> unit Async_kernel.Deferred.t) ->
  ?whole:('a -> 'r) ->
  Client.t ->
  (unit -> ('i, 'r) Openapi_runner.Stream.t) ->
  'a Gcloud_runtime.op ->
  'r Async_kernel.Deferred.t
(** [stream_with client decoder op] sends [op], as {!val-run} sends it,
    and reads its response as it comes, as [Gcloud_lwt.stream_with]:
    openapi-gen's [stream_with] ({!Openapi_async.CALLS.stream_with}) on
    {!val-run}'s requests, [decoder ()] cutting the body into items
    ({!Openapi_runner.Stream}), each given to [on_item], and the
    decoder's result once the body has ended; with [whole], a response
    that is not [text/event-stream] decoded at once. Retries until the
    first item: within each attempt, the body is read until the decoder
    gives its first item, or ends, and a failure before then (a body that
    breaks off, an error event that the decoder raises) is retried only
    if [verdict] says so ([Fail] by default). Once an item has been given,
    a failure is final and closes the body (a body that breaks off is a
    transport error, and the decoder's [finish] is not called). A deferred
    cannot be cancelled: to stop early, raise from [on_item], which closes
    the body and fails [stream_with] with that exception, or give a
    [deadline]. [timeout] bounds each wait for the body, the read of a
    whole answer under [whole] included, but not the time [on_item] takes
    (unless [~count_pauses:true]: the body must then move within [timeout]
    seconds, [on_item]'s time included); [deadline] (none by default)
    limits the whole call, in seconds: its retries, the wait for the
    response and the body. Once it has passed, no retry starts, no more
    items are given, the connection is closed, and the call fails with
    [Other (Deadline _)] ({!Openapi_runner.constructor-Deadline}), once
    [on_item] returns if it is waiting then; a response that came in
    time, such as a 403, fails as usual. Fails with
    {!Gcloud_runtime.Error}, as {!val-run}, for the runner's failures and
    the decoder's. {!val-with_stream} gives the same items to a function
    that reads them as it wants them; {!with_response_body} gives the raw
    body of one attempt, for code that cuts it and retries on its own. *)

type ('i, 'r) reader = ('i, 'r) Openapi_async.reader = {
  next : unit -> 'i option Async_kernel.Deferred.t;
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
  (('i, 'r) reader -> 'b Async_kernel.Deferred.t) ->
  'b Async_kernel.Deferred.t
(** [with_stream client decoder op f] is {!val-stream_with} with the items
    read as they are wanted: [f r] reads them with [r.next ()]
    ({!type-reader}); openapi-gen's [with_stream]
    ({!Openapi_async.CALLS.with_stream}) on {!val-run}'s requests. [f] is
    called once the first item has come, or the body has ended, after
    retries as for [stream_with]. The transfer is stopped and its
    connection released once [f]'s deferred is determined, whether the
    body has been read to its end or not: to stop early, determine it,
    also while a [next] waits (that [next] then gives [None]). [timeout]
    bounds each wait for the body within [next], the read of a whole
    answer under [whole] included, not the time [f] takes between two
    reads; with [~count_pauses:true], that time counts too: [f] must ask for the
    next item within [timeout] seconds of the last piece of the body.
    Once [deadline] has passed, [next] fails with
    [Other (Deadline _)]. With [whole], a response that is not
    [text/event-stream] gives no item, and [result] is [whole] of the
    decoded response. Fails with {!Gcloud_runtime.Error}, [next]
    included, as [stream_with]. *)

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
    'a Async_kernel.Deferred.t;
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
    ('acc -> ('r, 'i) Gcloud_runtime.Page.t -> 'acc Async_kernel.Deferred.t) ->
    'acc ->
    ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
    'acc Async_kernel.Deferred.t;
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
    'i list Async_kernel.Deferred.t;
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
    ('i, exn) result Async_kernel.Pipe.Reader.t;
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
    'b Async_kernel.Deferred.t;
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
    ?on_item:('i -> unit Async_kernel.Deferred.t) ->
    ?whole:('a -> 'r) ->
    (unit -> ('i, 'r) Openapi_runner.Stream.t) ->
    'a Gcloud_runtime.op ->
    'r Async_kernel.Deferred.t;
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
    (('i, 'r) reader -> 'b Async_kernel.Deferred.t) ->
    'b Async_kernel.Deferred.t;
      (** {!val-with_stream} *)
}
(** The functions above bound to a client, with the field names of
    openapi-gen's runners ([Openapi_async.S.bound]): [let g = bound client in
    g.all op]. A field keeps the options and works at any type, which
    [let run = run client] would not; it is not a function name, though:
    [List.map g.run ops] is refused, [List.map (fun op -> g.run op) ops]
    is not. *)

val bound : Client.t -> bound
(** [bound client] is {!val-run}, {!val-fold_pages}, {!val-all},
    {!val-items}, {!val-poll}, {!val-stream_with} and {!val-with_stream},
    bound to [client]. *)

module Operation : sig
  val wait :
    ?deadline:float ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    ?cancel_on_timeout:bool ->
    Client.t ->
    'a Gcloud_runtime.Operation.t ->
    'a Async_kernel.Deferred.t

  val poll :
    Client.t ->
    'a Gcloud_runtime.Operation.t ->
    'a Gcloud_runtime.Operation.t Async_kernel.Deferred.t

  val cancel :
    Client.t -> _ Gcloud_runtime.Operation.t -> unit Async_kernel.Deferred.t

  val run_and_wait :
    ?timeout:float ->
    ?deadline:float ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    ?cancel_on_timeout:bool ->
    Client.t ->
    'a Gcloud_runtime.Operation.t Gcloud_runtime.op ->
    'a Async_kernel.Deferred.t
end

(** {1 Media}

    Uploads and downloads of media methods ({!Gcloud_media}). Failures are
    {!Gcloud_runtime.Error}. *)

module Media : sig
  (** @inline *)
  include
    Gcloud_media.S
      with type 'a io = 'a Async_kernel.Deferred.t
       and type client = Client.t

  val of_pipe : ?length:int64 -> string Async_kernel.Pipe.Reader.t -> data
  (** Data read from a pipe ([length]: how many bytes it gives, if
      known). *)

  val download :
    ?range:int64 * int64 option ->
    ?retry:Openapi_runner.Retry.t ->
    ?timeout:float ->
    Client.t ->
    Gcloud_media.download ->
    (Gcloud_media.media * (string, exn) result Async_kernel.Pipe.Reader.t)
    Async_kernel.Deferred.t
  (** The first response's {!Gcloud_media.media} and the body as a pipe of
      [Ok] pieces, resumed after failures as {!download_to} does. An error
      after the first response (including a CRC32C mismatch, at the end)
      is the pipe's last element, [Error e]; one before it fails the
      deferred. *)

  val download_string :
    ?range:int64 * int64 option ->
    ?retry:Openapi_runner.Retry.t ->
    ?timeout:float ->
    Client.t ->
    Gcloud_media.download ->
    (Gcloud_media.media * string) Async_kernel.Deferred.t
  (** The whole body, in memory. *)
end
