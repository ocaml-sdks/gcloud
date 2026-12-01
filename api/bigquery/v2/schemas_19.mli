(** Schemas (part 19): see {!Gcloud_bigquery_v2}. *)

(**/**)

module Policy = Schemas_18.Policy

(**/**)

(** Request message for [SetIamPolicy] method.

@canonical Gcloud_bigquery_v2.Set_iam_policy_request *)
module Set_iam_policy_request : sig
  type t = {
    policy : Policy.t option;
        (** REQUIRED: The complete policy to be applied to the [resource]. The size of the policy is limited to a few 10s of KB. An empty policy is a valid policy but certain Google Cloud services (such as Projects) might reject them. *)
    update_mask : string option;
        [@ocaml.doc
          "OPTIONAL: A FieldMask specifying which fields of the policy to \
           modify. Only the fields in the mask will be modified. If no mask is \
           provided, the following default mask is used: [paths: \"bindings, \
           etag\"]"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?policy:Policy.t -> ?update_mask:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end
