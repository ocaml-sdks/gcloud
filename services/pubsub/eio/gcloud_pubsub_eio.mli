(** Pub/Sub with Eio ({!Gcloud_pubsub}), in direct style.

    Failures raise
    {!Gcloud_runtime.exception-Error}; a publisher's promises are
    [Eio.Promise.or_exn]; publishers and subscribers run their fibers in a
    switch ([~sw]): close a publisher, stop a subscriber, before it ends.

    {[
      Eio.Switch.run @@ fun sw ->
      let p = Gcloud_pubsub_eio.Publisher.create client "orders" ~sw in
      let id = Gcloud_pubsub_eio.Publisher.publish p (Gcloud_pubsub.outgoing "hello") in
      Gcloud_pubsub_eio.Publisher.close p;
      Eio.Promise.await_exn id
    ]} *)

include
  Gcloud_pubsub.S
    with type 'a io = 'a
     and type client = Gcloud_eio.Client.t
     and type 'a promise = 'a Eio.Promise.or_exn
     and type 'a scoped = sw:Eio.Switch.t -> 'a

(** The runner this is {!Gcloud_pubsub.Make} of: tasks are fibers of the
    switch, loops daemon fibers. *)
module Runner :
  Gcloud_pubsub.RUNNER
    with type 'a io = 'a
     and type client = Gcloud_eio.Client.t
     and type 'a promise = 'a Eio.Promise.or_exn
     and type 'a scoped = sw:Eio.Switch.t -> 'a
     and type scope = Eio.Switch.t

val emulator_client :
  ?getenv:(string -> string option) ->
  Gcloud_eio.conn ->
  Gcloud_eio.Client.t option
(** An anonymous client to the emulator of [PUBSUB_EMULATOR_HOST], if set
    ({!Gcloud_pubsub.emulator_base_url}), which may be on another host: it
    allows plain http ([~allow_http:true]). It knows no project: give
    [~project]. *)

val topics :
  ?project:string -> ?page_size:int -> client -> Gcloud_pubsub_v1.Topic.t Seq.t
(** The project's topics, a page fetched when the previous one is consumed
    (in the fiber consuming them, which gets the exceptions). *)

val subscriptions :
  ?project:string ->
  ?page_size:int ->
  client ->
  Gcloud_pubsub_v1.Subscription.t Seq.t
(** The project's subscriptions. *)
