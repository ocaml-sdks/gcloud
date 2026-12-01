(** Schemas (part 131): see {!Gcloud_compute_v1}. *)

(** Type of the [disks] member of {!Gcloud_compute_v1.Node_group_node.t}.

@canonical Gcloud_compute_v1.Local_disk *)
module Local_disk : sig
  type t = {
    disk_count : int option;  (** Specifies the number of such disks. *)
    disk_size_gb : int option;
        (** Specifies the size of the disk in base-2 GB. *)
    disk_type : string option;
        (** Specifies the desired disk type on the node. This disk type must be a local storage type (e.g.: local-ssd). Note that for nodeTemplates, this should be the name of the disk type and not its URL. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?disk_count:int -> ?disk_size_gb:int -> ?disk_type:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [type] member of {!Gcloud_compute_v1.Server_binding.t}.

@canonical Gcloud_compute_v1.Server_binding_type *)
module Server_binding_type : sig
  type t =
    | RESTART_NODE_ON_ANY_SERVER
        (** Node may associate with any physical server over its lifetime. *)
    | RESTART_NODE_ON_MINIMAL_SERVERS
        (** Node may associate with minimal physical servers over its lifetime. *)
    | SERVER_BINDING_TYPE_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [serverBinding] member of {!Gcloud_compute_v1.Node_group_node.t}.

@canonical Gcloud_compute_v1.Server_binding *)
module Server_binding : sig
  type t = { type_ : Server_binding_type.t option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?type_:Server_binding_type.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end
