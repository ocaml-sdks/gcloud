(** Secret Manager with Eio ({!Gcloud_secretmanager}), in direct style.

    For example, [Gcloud_secretmanager_eio.get client "db-password"]. Failures raise
    {!Gcloud_runtime.exception-Error}. *)

include
  Gcloud_secretmanager.S
    with type 'a io = 'a
     and type client = Gcloud_eio.Client.t

(** The runner this is {!Gcloud_secretmanager.Make} of. *)
module Runner :
  Gcloud_secretmanager.RUNNER
    with type 'a io = 'a
     and type client = Gcloud_eio.Client.t

val secrets :
  ?project:string ->
  ?location:string ->
  ?filter:string ->
  ?page_size:int ->
  client ->
  Gcloud_secretmanager_v1.Secret.t Seq.t
(** The secrets, as {!fold_secrets}, a page fetched when the previous one is
    consumed (in the fiber consuming them, which gets the exceptions). *)

val versions :
  ?project:string ->
  ?location:string ->
  ?filter:string ->
  ?page_size:int ->
  client ->
  string ->
  Gcloud_secretmanager_v1.Secret_version.t Seq.t
(** A secret's versions, as {!fold_versions}. *)
