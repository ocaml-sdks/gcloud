(** Secret Manager with Lwt ({!Gcloud_secretmanager}).

    For example, [Gcloud_secretmanager_lwt.get client "db-password"]. Failures are Lwt
    failures with {!Gcloud_runtime.exception-Error}. *)

include
  Gcloud_secretmanager.S
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t

(** The runner this is {!Gcloud_secretmanager.Make} of. *)
module Runner :
  Gcloud_secretmanager.RUNNER
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t

val secrets :
  ?project:string ->
  ?location:string ->
  ?filter:string ->
  ?page_size:int ->
  client ->
  Gcloud_secretmanager_v1.Secret.t Lwt_seq.t
(** The secrets, as {!fold_secrets}, a page fetched when the previous one is
    consumed. *)

val versions :
  ?project:string ->
  ?location:string ->
  ?filter:string ->
  ?page_size:int ->
  client ->
  string ->
  Gcloud_secretmanager_v1.Secret_version.t Lwt_seq.t
(** A secret's versions, as {!fold_versions}. *)
