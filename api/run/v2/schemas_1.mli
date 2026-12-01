(** Schemas (part 1): see {!Gcloud_run_v2}. *)

(** Request message for exporting Cloud Run image.

@canonical Gcloud_run_v2.Export_image_request *)
module Export_image_request : sig
  type t = {
    destination_repo : string option;
        (** Required. The export destination url (the Artifact Registry repo). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?destination_repo:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** ExportImageResponse contains an operation Id to track the image export operation.

@canonical Gcloud_run_v2.Export_image_response *)
module Export_image_response : sig
  type t = {
    operation_id : string option;
        (** An operation ID used to track the status of image exports tied to the original pod ID in the request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?operation_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Metadata represents the JSON encoded generated customer metadata.

@canonical Gcloud_run_v2.Metadata *)
module Metadata : sig
  type t = {
    metadata : string option;
        (** JSON encoded Google-generated Customer Metadata for a given resource/project. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?metadata:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end
