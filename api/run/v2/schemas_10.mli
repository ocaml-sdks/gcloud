(** Schemas (part 10): see {!Gcloud_run_v2}. *)

(** BuildStatus holds the status of a build.

@canonical Gcloud_run_v2.Build_status *)
module Build_status : sig
  type t = {
    cloud_build_log_url : string option;
        (** The log URL for the Cloud Build execution. *)
    message : string option;  (** The message details of the build. *)
    status : string option;  (** The status of the build. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cloud_build_log_url:string ->
    ?message:string ->
    ?status:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** ContainerStatus holds the information of container name and image digest value.

@canonical Gcloud_run_v2.Container_status *)
module Container_status : sig
  type t = {
    build_status : Build_status.t option;
        (** Output only. The build status of the container image. *)
    image_digest : string option;
        (** ImageDigest holds the resolved digest for the image specified and resolved during the creation of Revision. This field holds the digest value regardless of whether a tag or digest was originally specified in the Container object. *)
    name : string option;  (** The name of the container, if specified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?build_status:Build_status.t ->
    ?image_digest:string ->
    ?name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
