(** [Gcloud_lwt.Runner] as a {!Gcloud_services_runner.RUNNER}: the cleanup
    of {!Gcloud_services_runner.RUNNER.on_failure} also runs when the
    promise is cancelled, and is not cancellable itself. *)

include
  Gcloud_services_runner.RUNNER
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t
