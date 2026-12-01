(** Schemas (part 10): see {!Gcloud_bigquery_v2}. *)

module Standard_sql_data_type_type_kind : sig
  type t =
    | TYPE_KIND_UNSPECIFIED  (** Invalid type. *)
    | INT64  (** Encoded as a string in decimal format. *)
    | BOOL [@ocaml.doc "Encoded as a boolean \"false\" or \"true\"."]
    | FLOAT64
        [@ocaml.doc
          "Encoded as a number, or string \"NaN\", \"Infinity\" or \
           \"-Infinity\"."]
    | STRING  (** Encoded as a string value. *)
    | BYTES  (** Encoded as a base64 string per RFC 4648, section 4. *)
    | TIMESTAMP
        [@ocaml.doc
          "Encoded as an RFC 3339 timestamp with mandatory \"Z\" time zone \
           string: 1985-04-12T23:20:50.52Z"]
    | DATE  (** Encoded as RFC 3339 full-date format string: 1985-04-12 *)
    | TIME  (** Encoded as RFC 3339 partial-time format string: 23:20:50.52 *)
    | DATETIME
        [@ocaml.doc
          "Encoded as RFC 3339 full-date \"T\" partial-time: \
           1985-04-12T23:20:50.52"]
    | INTERVAL  (** Encoded as fully qualified 3 part: 0-5 15 2:30:45.6 *)
    | GEOGRAPHY  (** Encoded as WKT *)
    | NUMERIC  (** Encoded as a decimal string. *)
    | BIGNUMERIC  (** Encoded as a decimal string. *)
    | JSON  (** Encoded as a string. *)
    | ARRAY  (** Encoded as a list with types matching Type.array_type. *)
    | STRUCT
        (** Encoded as a list with fields of type Type.struct_type\[i\]. List is used because a JSON object cannot have duplicate field names. *)
    | RANGE
        [@ocaml.doc
          "Encoded as a pair with types matching range_element_type. Pairs \
           must begin with \"\\[\", end with \")\", and be separated by \", \
           \"."]
    | UUID  (** Encoded as a string. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "Required. The top level type of this field. Can be any GoogleSQL data type \
   (e.g., \"INT64\", \"DATE\", \"ARRAY\").\n\n\
   @canonical Gcloud_bigquery_v2.Standard_sql_data_type_type_kind"]

(** A field or a column.

@canonical Gcloud_bigquery_v2.Standard_sql_field *)
module rec Standard_sql_field : sig
  type t = {
    name : string option;
        (** Optional. The name of this field. Can be absent for struct fields. *)
    type_ : Standard_sql_data_type.t option;
        [@ocaml.doc
          "Optional. The type of this parameter. Absent if not explicitly \
           specified (e.g., CREATE FUNCTION statement can omit the return \
           type; in this case the output parameter does not have this \"type\" \
           field)."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> ?type_:Standard_sql_data_type.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The representation of a SQL STRUCT type.

@canonical Gcloud_bigquery_v2.Standard_sql_struct_type *)
and Standard_sql_struct_type : sig
  type t = {
    fields : Standard_sql_field.t list option;  (** Fields within the struct. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?fields:Standard_sql_field.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

and Standard_sql_data_type : sig
  type t = {
    array_element_type : t option;
        [@ocaml.doc
          "The type of the array's elements, if type_kind = \"ARRAY\"."]
    range_element_type : t option;
        [@ocaml.doc
          "The type of the range's elements, if type_kind = \"RANGE\"."]
    struct_type : Standard_sql_struct_type.t option;
        [@ocaml.doc
          "The fields of this struct, in order, if type_kind = \"STRUCT\"."]
    type_kind : Standard_sql_data_type_type_kind.t option;
        [@ocaml.doc
          "Required. The top level type of this field. Can be any GoogleSQL \
           data type (e.g., \"INT64\", \"DATE\", \"ARRAY\")."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?array_element_type:t ->
    ?range_element_type:t ->
    ?struct_type:Standard_sql_struct_type.t ->
    ?type_kind:Standard_sql_data_type_type_kind.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "The data type of a variable such as a function argument. Examples include: \
   * INT64: [{\"typeKind\": \"INT64\"}] * ARRAY: \\{ \"typeKind\": \"ARRAY\", \
   \"arrayElementType\": \\{\"typeKind\": \"STRING\"\\} \\} * STRUCT>: \\{ \
   \"typeKind\": \"STRUCT\", \"structType\": \\{ \"fields\": \\[ \\{ \"name\": \
   \"x\", \"type\": \\{\"typeKind\": \"STRING\"\\} \\}, \\{ \"name\": \"y\", \
   \"type\": \\{ \"typeKind\": \"ARRAY\", \"arrayElementType\": \
   \\{\"typeKind\": \"DATE\"\\} \\} \\} \\] \\} \\} * RANGE: \\{ \"typeKind\": \
   \"RANGE\", \"rangeElementType\": \\{\"typeKind\": \"DATE\"\\} \\}\n\n\
   @canonical Gcloud_bigquery_v2.Standard_sql_data_type"]
