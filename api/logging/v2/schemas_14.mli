(** Schemas (part 14): see {!Gcloud_logging_v2}. *)

(** The type of data that can be assigned to the label.

@canonical Gcloud_logging_v2.Label_descriptor_value_type *)
module Label_descriptor_value_type : sig
  type t =
    | STRING  (** A variable-length string. This is the default. *)
    | BOOL  (** Boolean; true or false. *)
    | INT64  (** A 64-bit signed integer. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A description of a label.

@canonical Gcloud_logging_v2.Label_descriptor *)
module Label_descriptor : sig
  type t = {
    description : string option;
        (** A human-readable description for the label. *)
    key : string option;  (** The label key. *)
    value_type : Label_descriptor_value_type.t option;
        (** The type of data that can be assigned to the label. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?key:string ->
    ?value_type:Label_descriptor_value_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
