(** [Gcloud_async.Runner] as a {!Gcloud_services_runner.RUNNER} (Async has
    no cancellation: the cleanup of
    {!Gcloud_services_runner.RUNNER.on_failure} runs after a failure). *)

include
  Gcloud_services_runner.RUNNER
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t
