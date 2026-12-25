(** gRPC calls to Google's APIs with Async.

    {!Gcloud_grpc.Client.Make} with httpc's Async driver. Calls are
    Deferreds; Async has no cancellation of a Deferred: {!Call.cancel}
    (or {!Stream.cancel}) cancels a call ([CANCELLED], RST_STREAM CANCEL),
    and [Call.next ~timeout] gives up waiting without ending it. A call's
    status other than [OK] is raised ([Gcloud_runtime.Error]) to the
    current monitor: use [Monitor.try_with]. Credentials are
    [Gcloud_async]'s.

    {[
      let* ch = Gcloud_grpc_async.default_channel "pubsub.googleapis.com" in
      let* topic =
        Gcloud_grpc_async.unary ch Gcloud_proto_pubsub.Rpc.Publisher.get_topic
          ~request_params:[ ("topic", name) ]
          (Gcloud_proto_pubsub.V1.GetTopicRequest.make ~topic:name ())
      in
      ...
    ]} *)

(** Deferreds, [Async_unix]'s clock. *)
module Runner :
  Gcloud_grpc.Client.RUNNER
    with type 'a io = 'a Async_kernel.Deferred.t
     and type scope = unit

(** httpc's Async driver ([Httpc_async]): a request is cancelled by
    interrupting its waits ([Httpc_async.with_interrupt]). *)
module Http :
  Gcloud_grpc.Client.HTTP
    with type 'a io = 'a Async_kernel.Deferred.t
     and type scope = unit

include
  Gcloud_grpc.Client.S
    with type 'a io = 'a Async_kernel.Deferred.t
     and type scope = unit

val credentials_of :
  ?quota_project:string -> Gcloud_async.Auth.credentials -> credentials
(** [Gcloud_async.Auth.credentials_provider], with [quota_project] (sent
    as [x-goog-user-project]) instead of the credentials' own if given. *)

(** {1 Channels} *)

val channel :
  ?config:Gcloud_grpc.Client.config ->
  ?port:int ->
  ?transport:Gcloud_grpc.Client.transport ->
  ?credentials:Gcloud_async.Auth.credentials ->
  ?quota_project:string ->
  ?allow_http:bool ->
  ?on_event:(Gcloud_grpc.Client.event -> unit) ->
  string ->
  Channel.t
(** [channel host]: {!Channel.create} for calls to [host] (e.g.
    [pubsub.googleapis.com]), with [credentials] (none by default: for
    emulators and tests); [allow_http]: credentials may go in clear to
    another machine than this one; [on_event]: what happens to its
    connections ({!Gcloud_grpc.Client.type-event}). *)

val default_channel :
  ?config:Gcloud_grpc.Client.config ->
  ?port:int ->
  ?scopes:string list ->
  ?quota_project:string ->
  ?on_event:(Gcloud_grpc.Client.event -> unit) ->
  string ->
  Channel.t Async_kernel.Deferred.t
(** A channel with application default credentials
    ([Gcloud_async.Auth.default]). Raises
    [Gcloud_runtime.Error (Auth _)] without them. *)
