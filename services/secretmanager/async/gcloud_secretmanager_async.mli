(** Secret Manager with Async ({!Gcloud_secretmanager}).

    For example, [Gcloud_secretmanager_async.get client "db-password"]. Failures raise
    {!Gcloud_runtime.exception-Error} to the current monitor; pipes carry them as their
    last element. *)

include
  Gcloud_secretmanager.S
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t

(** The runner this is {!Gcloud_secretmanager.Make} of. *)
module Runner :
  Gcloud_secretmanager.RUNNER
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t

val secrets :
  ?project:string ->
  ?location:string ->
  ?filter:string ->
  ?page_size:int ->
  client ->
  (Gcloud_secretmanager_v1.Secret.t, exn) result Async_kernel.Pipe.Reader.t
(** The secrets, as {!fold_secrets}: [Ok] items, then [Error e] as the last
    element if a page cannot be fetched. Closing the pipe stops the
    fetching. *)

val versions :
  ?project:string ->
  ?location:string ->
  ?filter:string ->
  ?page_size:int ->
  client ->
  string ->
  (Gcloud_secretmanager_v1.Secret_version.t, exn) result
  Async_kernel.Pipe.Reader.t
(** A secret's versions, as {!fold_versions}. *)
