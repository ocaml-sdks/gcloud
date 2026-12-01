(** Schemas (part 4): see {!Gcloud_cloudresourcemanager_v3}. *)

(** A BoundaryConfig defines the common configurations regarding Boundaries defined under a parent CRM node (Folder or Organization), such as the partitioning tag key.

@canonical Gcloud_cloudresourcemanager_v3.Boundary_config *)
module Boundary_config : sig
  type t = {
    etag : string option;
        (** This checksum is computed by the server based on the value of other fields, and may be sent on update requests to ensure the client has an up-to-date value before proceeding. *)
    name : string option;
        (** Identifier. The unique resource name of the BoundaryConfig. Format: - [organizations/{organization}/boundaryConfig] - [folders/{folder}/boundaryConfig] Example: [folders/123456789/boundaryConfig] *)
    tag_key : string option;
        (** Optional. The namespaced name of the tag key. Format: [{parent_id}/{tag_key_short_name}] Example: [123456789012/env] (where 123456789012 is the organization ID). *)
    update_time : string option;
        (** Output only. The most recent time this BoundaryConfig was modified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?etag:string ->
    ?name:string ->
    ?tag_key:string ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
