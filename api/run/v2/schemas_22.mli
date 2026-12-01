(** Schemas (part 22): see {!Gcloud_run_v2}. *)

(**/**)

module Cloud_storage_source = Schemas_8.Cloud_storage_source

(**/**)

(** The request message for the UploadSource method.

@canonical Gcloud_run_v2.Upload_source_request *)
module Upload_source_request : sig
  type t = {
    service : string option;
        (** The name of Cloud Run Service upload source archive will be used for. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?service:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The response message for the UploadSource method.

@canonical Gcloud_run_v2.Upload_source_response *)
module Upload_source_response : sig
  type t = {
    cloud_storage_source : Cloud_storage_source.t option;
        (** The Cloud Storage object path the source archive is uploaded to. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?cloud_storage_source:Cloud_storage_source.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end
