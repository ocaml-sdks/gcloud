(** Cloud Logging with Eio (direct style): {!Gcloud_logging.S} over
    [Gcloud_eio]; a writer's batches are sent from fibers of the switch it
    is given. *)

include
  Gcloud_logging.S
    with type 'a io = 'a
     and type client = Gcloud_eio.Client.t
     and type switch = Eio.Switch.t

val metadata : Gcloud_eio.conn -> metadata
(** The metadata server, through [Gcloud_eio.Auth.Metadata] (for
    {!detect_resource}). *)

val entries :
  ?project:string ->
  ?resource_names:string list ->
  ?filter:string ->
  ?order:[ `Asc | `Desc ] ->
  ?since:Ptime.t ->
  ?until:Ptime.t ->
  ?page_size:int ->
  t ->
  Gcloud_logging.Entry.t Seq.t
(** {!list_entries}' entries, each page fetched when the previous one is
    consumed, in the consuming fiber ([Gcloud_eio.items]). *)

(** What {!Gcloud_logging.Make} was given: [Gcloud_eio.Runner], the project
    of the client's credentials (else their quota project, else [GOOGLE_CLOUD_PROJECT]),
    [Eio.Fiber.fork] and [Eio.Promise]. *)
module Runner :
  Gcloud_logging.RUNNER
    with type 'a io = 'a
     and type client = Gcloud_eio.Client.t
     and type switch = Eio.Switch.t
