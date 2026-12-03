(** Cloud Logging with Lwt: {!Gcloud_logging.S} over [Gcloud_lwt].

    {[
      let* client = Gcloud_lwt.Client.default () in
      let lg = Gcloud_logging_lwt.v client in
      let w = Gcloud_logging_lwt.writer ~log_name:"app" lg () in
      Gcloud_logging_lwt.add w (Gcloud_logging.Entry.text "started");
      ...
      Gcloud_logging_lwt.close w
    ]} *)

include
  Gcloud_logging.S
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t
     and type switch = unit

val metadata : unit -> metadata
(** The metadata server, through [Gcloud_lwt.Auth.Metadata] (for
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
  Gcloud_logging.Entry.t Lwt_seq.t
(** {!list_entries}' entries, each page fetched when the previous one is
    consumed ([Gcloud_lwt.items]). *)

(** What {!Gcloud_logging.Make} was given: [Gcloud_lwt.Runner], the project
    of the client's credentials (else their quota project, else [GOOGLE_CLOUD_PROJECT]),
    [Lwt.async] and [Lwt.wait]. *)
module Runner :
  Gcloud_logging.RUNNER
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t
     and type switch = unit
