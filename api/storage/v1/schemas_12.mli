(** Schemas (part 12): see {!Gcloud_storage_v1}. *)

(** Only present if the folder is part of an ongoing rename folder operation. Contains information which can be used to query the operation status.

@canonical Gcloud_storage_v1.Folder_pending_rename_info *)
module Folder_pending_rename_info : sig
  type t = {
    operation_id : string option;  (** The ID of the rename folder operation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?operation_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A folder. Only available in buckets with hierarchical namespace enabled.

@canonical Gcloud_storage_v1.Folder *)
module Folder : sig
  type t = {
    bucket : string option;
        (** The name of the bucket containing this folder. *)
    create_time : string option;
        (** The creation time of the folder in RFC 3339 format. *)
    id : string option;
        (** The ID of the folder, including the bucket name, folder name. *)
    kind : string option;
        (** The kind of item this is. For folders, this is always storage#folder. Default: [storage#folder]. *)
    metageneration : int64 option;
        (** The version of the metadata for this folder. Used for preconditions and for detecting changes in metadata. *)
    name : string option;
        (** The name of the folder. Required if not specified by URL parameter. *)
    pending_rename_info : Folder_pending_rename_info.t option;
        (** Only present if the folder is part of an ongoing rename folder operation. Contains information which can be used to query the operation status. *)
    self_link : string option;  (** The link to this folder. *)
    update_time : string option;
        (** The modification time of the folder metadata in RFC 3339 format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bucket:string ->
    ?create_time:string ->
    ?id:string ->
    ?kind:string ->
    ?metageneration:int64 ->
    ?name:string ->
    ?pending_rename_info:Folder_pending_rename_info.t ->
    ?self_link:string ->
    ?update_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A list of folders.

@canonical Gcloud_storage_v1.Folders_schema *)
module Folders_schema : sig
  type t = {
    items : Folder.t list option;  (** The list of items. *)
    kind : string option;
        (** The kind of item this is. For lists of folders, this is always storage#folders. Default: [storage#folders]. *)
    next_page_token : string option;
        (** The continuation token, used to page through large result sets. Provide this value in a subsequent request to return the next page of results. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?items:Folder.t list -> ?kind:string -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end
