(** gRPC calls to Google's APIs with Eio.

    {!Gcloud_grpc.Client.Make} in direct style, with httpc's Eio driver.
    A channel's fibres (requests, timers) and connections belong to the
    switch it is created with: when the switch ends, they end, calls open
    with them ({!Channel.shutdown} first ends them gracefully). Cancelling a fibre
    that waits on a call ({!Call.next}, {!Call.recv}, {!Call.send}, a
    typed call's...) cancels the call ([CANCELLED], RST_STREAM CANCEL);
    {!Call.cancel} does it explicitly. If the switch is cancelled, a call
    made under [Eio.Cancel.protect] goes on to its end or its deadline,
    and the switch ends after it. A call started on a channel whose switch
    has ended raises [Invalid_argument].

    {[
      Eio_main.run @@ fun env ->
      Eio.Switch.run @@ fun sw ->
      let ch =
        Gcloud_grpc_eio.default_channel ~sw ~net:(Eio.Stdenv.net env)
          ~clock:(Eio.Stdenv.clock env) "pubsub.googleapis.com"
      in
      let topic =
        Gcloud_grpc_eio.unary ch Gcloud_proto_pubsub.Rpc.Publisher.get_topic
          ~request_params:[ ("topic", name) ]
          (Gcloud_proto_pubsub.V1.GetTopicRequest.make ~topic:name ())
      in
      ...
    ]} *)

(** Direct style, Eio's fibres and clock; the time is
    [Unix.gettimeofday]'s. *)
module Runner : sig
  type scope

  include Gcloud_grpc.Client.RUNNER with type 'a io = 'a and type scope := scope
end

(** httpc's Eio driver ([Httpc_eio]), whose connections belong to the
    channel's switch: a request is cancelled by cancelling a context of its
    own around it. *)
module Http :
  Gcloud_grpc.Client.HTTP with type 'a io = 'a and type scope = Runner.scope

include Gcloud_grpc.Client.S with type 'a io = 'a and type scope = Runner.scope

val scope :
  sw:Eio.Switch.t -> net:_ Eio.Net.t -> clock:_ Eio.Time.clock -> scope
(** For {!Channel.create}. *)

val credentials_of :
  ?quota_project:string -> Gcloud_eio.Auth.credentials -> credentials
(** [Gcloud_eio.Auth.credentials_provider], with [quota_project] (sent as
    [x-goog-user-project]) instead of the credentials' own if given. *)

(** {1 Channels} *)

val channel :
  ?config:Gcloud_grpc.Client.config ->
  ?port:int ->
  ?transport:Gcloud_grpc.Client.transport ->
  ?credentials:Gcloud_eio.Auth.credentials ->
  ?quota_project:string ->
  ?allow_http:bool ->
  ?on_event:(Gcloud_grpc.Client.event -> unit) ->
  sw:Eio.Switch.t ->
  net:_ Eio.Net.t ->
  clock:_ Eio.Time.clock ->
  string ->
  Channel.t
(** [channel ~sw ~net ~clock host]: {!Channel.create} for calls to [host]
    (e.g. [pubsub.googleapis.com]), with [credentials] (none by default:
    for emulators and tests); [allow_http]: credentials may go in clear to
    another machine than this one; [on_event]: what happens to its
    connections ({!Gcloud_grpc.Client.type-event}). *)

val default_channel :
  ?config:Gcloud_grpc.Client.config ->
  ?port:int ->
  ?scopes:string list ->
  ?quota_project:string ->
  ?on_event:(Gcloud_grpc.Client.event -> unit) ->
  sw:Eio.Switch.t ->
  net:_ Eio.Net.t ->
  clock:_ Eio.Time.clock ->
  string ->
  Channel.t
(** A channel with application default credentials
    ([Gcloud_eio.Auth.default], tokens fetched through
    [Gcloud_eio.make ~sw ~net ~clock ()]). Raises
    [Gcloud_runtime.Error (Auth _)] without them. *)
