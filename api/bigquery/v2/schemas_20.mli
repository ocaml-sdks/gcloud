(** Schemas (part 20): see {!Gcloud_bigquery_v2}. *)

(**/**)

module Row_access_policy_reference = Schemas_12.Row_access_policy_reference

(**/**)

(** Request message for the BatchDeleteRowAccessPoliciesRequest method.

@canonical Gcloud_bigquery_v2.Batch_delete_row_access_policies_request *)
module Batch_delete_row_access_policies_request : sig
  type t = {
    force : bool option;
        (** If set to true, it deletes the row access policy even if it's the last row access policy on the table and the deletion will widen the access rather narrowing it. *)
    policy_ids : string list option;
        (** Required. Policy IDs of the row access policies. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?force:bool -> ?policy_ids:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents access on a subset of rows on the specified table, defined by its filter predicate. Access to the subset of rows is controlled by its IAM policy.

@canonical Gcloud_bigquery_v2.Row_access_policy *)
module Row_access_policy : sig
  type t = {
    creation_time : string option;
        (** Output only. The time when this row access policy was created, in milliseconds since the epoch. *)
    etag : string option;  (** Output only. A hash of this resource. *)
    filter_predicate : string option;
        [@ocaml.doc
          "Required. A SQL boolean expression that represents the rows defined \
           by this row access policy, similar to the boolean expression in a \
           WHERE clause of a SELECT query on a table. References to other \
           tables, routines, and temporary functions are not supported. \
           Examples: region=\"EU\" date_field = CAST('2019-9-27' as DATE) \
           nullable_field is not NULL numeric_field BETWEEN 1.0 AND 5.0"]
    grantees : string list option;
        [@ocaml.doc
          "Optional. Input only. The optional list of iam_member users or \
           groups that specifies the initial members that the row-level access \
           policy should be created with. grantees types: - \
           \"user:alice\\@example.com\": An email address that represents a \
           specific Google account. - \
           \"serviceAccount:my-other-app\\@appspot.gserviceaccount.com\": An \
           email address that represents a service account. - \
           \"group:admins\\@example.com\": An email address that represents a \
           Google group. - \"domain:example.com\":The Google Workspace domain \
           (primary) that represents all the users of that domain. - \
           \"allAuthenticatedUsers\": A special identifier that represents all \
           service accounts and all users on the internet who have \
           authenticated with a Google Account. This identifier includes \
           accounts that aren't connected to a Google Workspace or Cloud \
           Identity domain, such as personal Gmail accounts. Users who aren't \
           authenticated, such as anonymous visitors, aren't included. - \
           \"allUsers\":A special identifier that represents anyone who is on \
           the internet, including authenticated and unauthenticated users. \
           Because BigQuery requires authentication before a user can access \
           the service, allUsers includes only authenticated users."]
    last_modified_time : string option;
        (** Output only. The time when this row access policy was last modified, in milliseconds since the epoch. *)
    row_access_policy_reference : Row_access_policy_reference.t option;
        (** Required. Reference describing the ID of this row access policy. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?creation_time:string ->
    ?etag:string ->
    ?filter_predicate:string ->
    ?grantees:string list ->
    ?last_modified_time:string ->
    ?row_access_policy_reference:Row_access_policy_reference.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response message for the ListRowAccessPolicies method.

@canonical Gcloud_bigquery_v2.List_row_access_policies_response *)
module List_row_access_policies_response : sig
  type t = {
    next_page_token : string option;
        (** A token to request the next page of results. *)
    row_access_policies : Row_access_policy.t list option;
        (** Row access policies on the requested table. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?next_page_token:string ->
    ?row_access_policies:Row_access_policy.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
