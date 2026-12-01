(** Schemas (part 25): see {!Gcloud_iam_v1}. *)

(** Output only. The format of the key.

@canonical Gcloud_iam_v1.Key_data_format *)
module Key_data_format : sig
  type t =
    | KEY_FORMAT_UNSPECIFIED
        (** No format has been specified. This is an invalid format and must not be used. *)
    | RSA_X509_PEM
        (** A RSA public key wrapped in an X.509v3 certificate (\[RFC5280\] ( https://www.ietf.org/rfc/rfc5280.txt)), encoded in base64, and wrapped in {{:https://datatracker.ietf.org/doc/html/rfc7468#section-5.1} public certificate label}. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Required. The specifications for the key.

@canonical Gcloud_iam_v1.Key_data_key_spec *)
module Key_data_key_spec : sig
  type t =
    | KEY_SPEC_UNSPECIFIED  (** No key specification specified. *)
    | RSA_2048  (** A 2048 bit RSA key. *)
    | RSA_3072  (** A 3072 bit RSA key. *)
    | RSA_4096  (** A 4096 bit RSA key. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a public key data along with its format.

@canonical Gcloud_iam_v1.Key_data *)
module Key_data : sig
  type t = {
    format : Key_data_format.t option;
        (** Output only. The format of the key. *)
    key : string option;
        (** Output only. The key data. The format of the key is represented by the format field. *)
    key_spec : Key_data_key_spec.t option;
        (** Required. The specifications for the key. *)
    not_after_time : string option;
        (** Output only. Latest timestamp when this key is valid. Attempts to use this key after this time will fail. Only present if the key data represents a X.509 certificate. *)
    not_before_time : string option;
        (** Output only. Earliest timestamp when this key is valid. Attempts to use this key before this time will fail. Only present if the key data represents a X.509 certificate. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?format:Key_data_format.t ->
    ?key:string ->
    ?key_spec:Key_data_key_spec.t ->
    ?not_after_time:string ->
    ?not_before_time:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
