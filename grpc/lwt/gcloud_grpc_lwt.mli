(** gRPC calls to Google's APIs with Lwt.

    {!Gcloud_grpc.Client.Make} over Lwt and httpc's Lwt driver. Calls are
    Lwt promises: cancelling one that waits ([Lwt.cancel] on {!Call.next},
    {!Call.recv}, {!Call.send}, {!Call.status}, a typed call's...) cancels
    its call ([CANCELLED], RST_STREAM CANCEL); {!Call.cancel} does it
    explicitly. Credentials are [Gcloud_lwt]'s: token requests go through
    {!Gcloud_lwt.http}, with openapi-lwt's backend: httpc's unless the
    program links another one.

    {[
      let main () =
        let* ch = Gcloud_grpc_lwt.default_channel "pubsub.googleapis.com" in
        let* topic =
          Gcloud_grpc_lwt.unary ch Gcloud_proto_pubsub.Rpc.Publisher.get_topic
            ~request_params:[ ("topic", name) ]
            (Gcloud_proto_pubsub.V1.GetTopicRequest.make ~topic:name ())
        in
        ...
    ]} *)

(** Lwt's promises, [Lwt_unix]'s clock and timers. *)
module Runner :
  Gcloud_grpc.Client.RUNNER with type 'a io = 'a Lwt.t and type scope = unit

(** httpc's Lwt driver ([Httpc_lwt]): a request is cancelled with its
    promise. Creating a channel makes the program ignore SIGPIPE (as
    [Httpc_lwt.create] does), so that writing to a connection the server
    has closed fails instead of ending the program. *)
module Http :
  Gcloud_grpc.Client.HTTP with type 'a io = 'a Lwt.t and type scope = unit

include Gcloud_grpc.Client.S with type 'a io = 'a Lwt.t and type scope = unit

val credentials_of :
  ?quota_project:string -> Gcloud_lwt.Auth.credentials -> credentials
(** [Gcloud_lwt.Auth.credentials_provider], with [quota_project] (sent as
    [x-goog-user-project]) instead of the credentials' own if given. *)

(** {1 Channels} *)

val channel :
  ?config:Gcloud_grpc.Client.config ->
  ?port:int ->
  ?transport:Gcloud_grpc.Client.transport ->
  ?credentials:Gcloud_lwt.Auth.credentials ->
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
  Channel.t Lwt.t
(** A channel with application default credentials
    ([Gcloud_lwt.Auth.default]). Fails with
    [Gcloud_runtime.Error (Auth _)] without them. *)
