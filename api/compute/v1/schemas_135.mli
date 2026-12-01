(** Schemas (part 135): see {!Gcloud_compute_v1}. *)

(** Type of the [expressions] member of {!Gcloud_compute_v1.Waf_expression_set.t}.

@canonical Gcloud_compute_v1.Waf_expression_set_expression *)
module Waf_expression_set_expression : sig
  type t = {
    id : string option;
        (** Expression ID should uniquely identify the origin of the expression. E.g. owasp-crs-v020901-id973337 identifies Owasp core rule set version 2.9.1 rule id 973337. The ID could be used to determine the individual attack definition that has been detected. It could also be used to exclude it from the policy in case of false positive. required *)
    sensitivity : int option;
        (** The sensitivity value associated with the WAF rule ID. This corresponds to the ModSecurity paranoia level, ranging from 1 to 4. 0 is reserved for opt-in only rules. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?id:string -> ?sensitivity:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [expressionSets] member of {!Gcloud_compute_v1.Preconfigured_waf_set.t}.

@canonical Gcloud_compute_v1.Waf_expression_set *)
module Waf_expression_set : sig
  type t = {
    aliases : string list option;
        [@ocaml.doc
          "A list of alternate IDs. The format should be:\n\n\
           {ul\n\
           {- E.g. XSS-stable Generic suffix like \"stable\" is particularly \
           useful if a policy likes to avail newer set of expressions without \
           having to change the policy. A given alias name can't be used for \
           more than one entity set.}}"]
    expressions : Waf_expression_set_expression.t list option;
        (** List of available expressions. *)
    id : string option;
        (** Google specified expression set ID. The format should be:

{ul
{- E.g. XSS-20170329 required}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?aliases:string list ->
    ?expressions:Waf_expression_set_expression.t list ->
    ?id:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [wafRules] member of {!Gcloud_compute_v1.Security_policies_waf_config.t}.

@canonical Gcloud_compute_v1.Preconfigured_waf_set *)
module Preconfigured_waf_set : sig
  type t = {
    expression_sets : Waf_expression_set.t list option;
        (** List of entities that are currently supported for WAF rules. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?expression_sets:Waf_expression_set.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [preconfiguredExpressionSets] member of {!Gcloud_compute_v1.Security_policies_list_preconfigured_expression_sets_response.t}.

@canonical Gcloud_compute_v1.Security_policies_waf_config *)
module Security_policies_waf_config : sig
  type t = { waf_rules : Preconfigured_waf_set.t option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?waf_rules:Preconfigured_waf_set.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Security_policies_list_preconfigured_expression_sets_response *)
module Security_policies_list_preconfigured_expression_sets_response : sig
  type t = {
    preconfigured_expression_sets : Security_policies_waf_config.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?preconfigured_expression_sets:Security_policies_waf_config.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end
