(** Schemas (part 72): see {!Gcloud_compute_v1}. *)

(** The file type of source file.

@canonical Gcloud_compute_v1.File_content_buffer_file_type *)
module File_content_buffer_file_type : sig
  type t =
    | BIN
    | UNDEFINED
    | X509
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [dbs] member of {!Gcloud_compute_v1.Initial_state_config.t}.

@canonical Gcloud_compute_v1.File_content_buffer *)
module File_content_buffer : sig
  type t = {
    content : string option;  (** The raw content in the secure keys file. *)
    file_type : File_content_buffer_file_type.t option;
        (** The file type of source file. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?content:string -> ?file_type:File_content_buffer_file_type.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Initial State for shielded instance, these are public keys which are safe to store in public

@canonical Gcloud_compute_v1.Initial_state_config *)
module Initial_state_config : sig
  type t = {
    dbs : File_content_buffer.t list option;  (** The Key Database (db). *)
    dbxs : File_content_buffer.t list option;
        (** The forbidden key database (dbx). *)
    keks : File_content_buffer.t list option;
        (** The Key Exchange Key (KEK). *)
    pk : File_content_buffer.t option;  (** The Platform Key (PK). *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dbs:File_content_buffer.t list ->
    ?dbxs:File_content_buffer.t list ->
    ?keks:File_content_buffer.t list ->
    ?pk:File_content_buffer.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
