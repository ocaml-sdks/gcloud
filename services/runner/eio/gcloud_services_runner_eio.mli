(** [Gcloud_eio.Runner] as a {!Gcloud_services_runner.RUNNER}: the cleanup
    of {!Gcloud_services_runner.RUNNER.on_failure} also runs when the
    fiber is cancelled, protected from the cancellation. *)

include
  Gcloud_services_runner.RUNNER
    with type 'a io = 'a
     and type client = Gcloud_eio.Client.t
