(** Cloud Logging with Async: {!Gcloud_logging.S} over [Gcloud_async]. *)

include
  Gcloud_logging.S
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t
     and type switch = unit

val metadata : unit -> metadata
(** The metadata server, through [Gcloud_async.Auth.Metadata] (for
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
  (Gcloud_logging.Entry.t, exn) result Async_kernel.Pipe.Reader.t
(** {!list_entries}' entries, fetching pages as the pipe is read
    ([Gcloud_async.items]): [Ok] entries, then [Error e] as the last
    element if a page cannot be fetched. *)

(** What {!Gcloud_logging.Make} was given: [Gcloud_async.Runner], the
    project of the client's credentials (else their quota project, else [GOOGLE_CLOUD_PROJECT]),
    [don't_wait_for] and [Ivar]. *)
module Runner :
  Gcloud_logging.RUNNER
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t
     and type switch = unit
