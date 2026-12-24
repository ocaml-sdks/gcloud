(** Pub/Sub with Lwt ({!Gcloud_pubsub}).

    Failures are Lwt failures with
    {!Gcloud_runtime.exception-Error}; a publisher's promises are [Lwt.t]; publishers
    and subscribers need no scope.

    {[
      let* client = Gcloud_lwt.Client.default () in
      let p = Gcloud_pubsub_lwt.Publisher.create client "orders" in
      let id = Gcloud_pubsub_lwt.Publisher.publish p (Gcloud_pubsub.outgoing "hello") in
      let* () = Gcloud_pubsub_lwt.Publisher.close p in
      let* id = id in
      ...
    ]} *)

include
  Gcloud_pubsub.S
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t
     and type 'a promise = 'a Lwt.t
     and type 'a scoped = 'a

(** The runner this is {!Gcloud_pubsub.Make} of: tasks with [Lwt.async]. *)
module Runner :
  Gcloud_pubsub.RUNNER
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t
     and type 'a promise = 'a Lwt.t
     and type 'a scoped = 'a
     and type scope = unit

val emulator_client :
  ?getenv:(string -> string option) -> unit -> Gcloud_lwt.Client.t option
(** An anonymous client to the emulator of [PUBSUB_EMULATOR_HOST], if set
    ({!Gcloud_pubsub.emulator_base_url}), which may be on another host: it
    allows plain http ([~allow_http:true]). It knows no project: give
    [~project]. *)

val topics :
  ?project:string ->
  ?page_size:int ->
  client ->
  Gcloud_pubsub_v1.Topic.t Lwt_seq.t
(** The project's topics, a page fetched when the previous one is
    consumed. *)

val subscriptions :
  ?project:string ->
  ?page_size:int ->
  client ->
  Gcloud_pubsub_v1.Subscription.t Lwt_seq.t
(** The project's subscriptions. *)
