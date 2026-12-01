(** Schemas (part 39): see {!Gcloud_compute_v1}. *)

(** MetadataFilter label name value pairs that are expected to match corresponding labels presented as metadata to the load balancer.

@canonical Gcloud_compute_v1.Metadata_filter_label_match *)
module Metadata_filter_label_match : sig
  type t = {
    name : string option;
        (** Name of metadata label.

The name can have a maximum length of 1024 characters and must be at least 1 character long. *)
    value : string option;
        (** The value of the label must match the specified value.

value can have a maximum length of 1024 characters. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> ?value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specifies how individual filter label matches within the list of filterLabels and contributes toward the overall metadataFilter match.

Supported values are:

{ul
{- MATCH_ANY: at least one of the filterLabels must have a matching label in the provided metadata.}
{- MATCH_ALL: all filterLabels must have matching labels in the provided metadata.}}

@canonical Gcloud_compute_v1.Metadata_filter_filter_match_criteria *)
module Metadata_filter_filter_match_criteria : sig
  type t =
    | MATCH_ALL
        (** Specifies that all filterLabels must match for themetadataFilter to be considered a match. *)
    | MATCH_ANY
        (** Specifies that any filterLabel must match for themetadataFilter to be considered a match. *)
    | NOT_SET
        (** Indicates that the match criteria was not set. AmetadataFilter must never be created with this value. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Opaque filter criteria used by load balancers to restrict routing configuration to a limited set of load balancing proxies. Proxies and sidecars involved in load balancing would typically present metadata to the load balancers that need to match criteria specified here. If a match takes place, the relevant configuration is made available to those proxies.

For each metadataFilter in this list, if itsfilterMatchCriteria is set to MATCH_ANY, at least one of thefilterLabels must match the corresponding label provided in the metadata. If its filterMatchCriteria is set to MATCH_ALL, then all of its filterLabels must match with corresponding labels provided in the metadata.

An example for using metadataFilters would be: if load balancing involves Envoys, they receive routing configuration when values inmetadataFilters match values supplied in  of their XDS requests to loadbalancers.

@canonical Gcloud_compute_v1.Metadata_filter *)
module Metadata_filter : sig
  type t = {
    filter_labels : Metadata_filter_label_match.t list option;
        (** The list of label value pairs that must match labels in the provided metadata based on filterMatchCriteria

This list must not be empty and can have at the most 64 entries. *)
    filter_match_criteria : Metadata_filter_filter_match_criteria.t option;
        (** Specifies how individual filter label matches within the list of filterLabels and contributes toward the overall metadataFilter match.

Supported values are:

{ul
{- MATCH_ANY: at least one of the filterLabels must have a matching label in the provided metadata.}
{- MATCH_ALL: all filterLabels must have matching labels in the provided metadata.}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?filter_labels:Metadata_filter_label_match.t list ->
    ?filter_match_criteria:Metadata_filter_filter_match_criteria.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
