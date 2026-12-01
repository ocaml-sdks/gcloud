(** Schemas (part 136): see {!Gcloud_compute_v1}. *)

(**/**)

module Expr = Schemas_108.Expr

(**/**)

(** Type of the [associations] member of {!Gcloud_compute_v1.Organization_security_policies_list_associations_response.t}.

@canonical Gcloud_compute_v1.Security_policy_association *)
module Security_policy_association : sig
  type t = {
    attachment_id : string option;
        (** The resource that the security policy is attached to. *)
    display_name : string option;
        (** Output only. \[Output Only\] The display name of the security policy of the association.

{b Deprecated.} *)
    excluded_folders : string list option;
        (** A list of folders to exclude from the security policy. *)
    excluded_projects : string list option;
        (** A list of projects to exclude from the security policy. *)
    name : string option;  (** The name for an association. *)
    security_policy_id : string option;
        (** Output only. \[Output Only\] The security policy ID of the association. *)
    short_name : string option;
        (** Output only. \[Output Only\] The short name of the security policy of the association. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?attachment_id:string ->
    ?display_name:string ->
    ?excluded_folders:string list ->
    ?excluded_projects:string list ->
    ?name:string ->
    ?security_policy_id:string ->
    ?short_name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Rule visibility can be one of the following: STANDARD - opaque rules. (default) PREMIUM - transparent rules. This field is only supported in Global Security Policies of type CLOUD_ARMOR.

@canonical Gcloud_compute_v1.Security_policy_adaptive_protection_config_layer7_ddos_defense_config_rule_visibility *)
module
  Security_policy_adaptive_protection_config_layer7_ddos_defense_config_rule_visibility : sig
  type t =
    | PREMIUM
    | STANDARD
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of this configuration.

@canonical Gcloud_compute_v1.Security_policy_adaptive_protection_config_layer7_ddos_defense_config_threshold_config_traffic_granularity_config_type *)
module
  Security_policy_adaptive_protection_config_layer7_ddos_defense_config_threshold_config_traffic_granularity_config_type : sig
  type t =
    | HTTP_HEADER_HOST
    | HTTP_PATH
    | UNSPECIFIED_TYPE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configurations to specifc granular traffic units processed by Adaptive Protection.

@canonical Gcloud_compute_v1.Security_policy_adaptive_protection_config_layer7_ddos_defense_config_threshold_config_traffic_granularity_config *)
module
  Security_policy_adaptive_protection_config_layer7_ddos_defense_config_threshold_config_traffic_granularity_config : sig
  type t = {
    enable_each_unique_value : bool option;
        (** If enabled, traffic matching each unique value for the specified type constitutes a separate traffic unit. It can only be set to true if [value] is empty. *)
    type_ :
      Security_policy_adaptive_protection_config_layer7_ddos_defense_config_threshold_config_traffic_granularity_config_type
      .t
      option;
        (** Type of this configuration. *)
    value : string option;
        (** Requests that match this value constitute a granular traffic unit. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?enable_each_unique_value:bool ->
    ?type_:
      Security_policy_adaptive_protection_config_layer7_ddos_defense_config_threshold_config_traffic_granularity_config_type
      .t ->
    ?value:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [thresholdConfigs] member of {!Gcloud_compute_v1.Security_policy_adaptive_protection_config_layer7_ddos_defense_config.t}.

@canonical Gcloud_compute_v1.Security_policy_adaptive_protection_config_layer7_ddos_defense_config_threshold_config *)
module
  Security_policy_adaptive_protection_config_layer7_ddos_defense_config_threshold_config : sig
  type t = {
    auto_deploy_confidence_threshold : float option;
    auto_deploy_expiration_sec : int option;
    auto_deploy_impacted_baseline_threshold : float option;
    auto_deploy_load_threshold : float option;
    detection_absolute_qps : float option;
    detection_load_threshold : float option;
    detection_relative_to_baseline_qps : float option;
    name : string option;
        (** The name must be 1-63 characters long, and comply withRFC1035. The name must be unique within the security policy. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    traffic_granularity_configs :
      Security_policy_adaptive_protection_config_layer7_ddos_defense_config_threshold_config_traffic_granularity_config
      .t
      list
      option;
        (** Configuration options for enabling Adaptive Protection to operate on specified granular traffic units. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auto_deploy_confidence_threshold:float ->
    ?auto_deploy_expiration_sec:int ->
    ?auto_deploy_impacted_baseline_threshold:float ->
    ?auto_deploy_load_threshold:float ->
    ?detection_absolute_qps:float ->
    ?detection_load_threshold:float ->
    ?detection_relative_to_baseline_qps:float ->
    ?name:string ->
    ?traffic_granularity_configs:
      Security_policy_adaptive_protection_config_layer7_ddos_defense_config_threshold_config_traffic_granularity_config
      .t
      list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Configuration options for L7 DDoS detection. This field is only supported in Global Security Policies of type CLOUD_ARMOR.

@canonical Gcloud_compute_v1.Security_policy_adaptive_protection_config_layer7_ddos_defense_config *)
module Security_policy_adaptive_protection_config_layer7_ddos_defense_config : sig
  type t = {
    enable : bool option;
        (** If set to true, enables CAAP for L7 DDoS detection. This field is only supported in Global Security Policies of type CLOUD_ARMOR. *)
    rule_visibility :
      Security_policy_adaptive_protection_config_layer7_ddos_defense_config_rule_visibility
      .t
      option;
        (** Rule visibility can be one of the following: STANDARD - opaque rules. (default) PREMIUM - transparent rules. This field is only supported in Global Security Policies of type CLOUD_ARMOR. *)
    threshold_configs :
      Security_policy_adaptive_protection_config_layer7_ddos_defense_config_threshold_config
      .t
      list
      option;
        (** Configuration options for layer7 adaptive protection for various customizable thresholds. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?enable:bool ->
    ?rule_visibility:
      Security_policy_adaptive_protection_config_layer7_ddos_defense_config_rule_visibility
      .t ->
    ?threshold_configs:
      Security_policy_adaptive_protection_config_layer7_ddos_defense_config_threshold_config
      .t
      list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Configuration options for Cloud Armor Adaptive Protection (CAAP).

@canonical Gcloud_compute_v1.Security_policy_adaptive_protection_config *)
module Security_policy_adaptive_protection_config : sig
  type t = {
    layer7_ddos_defense_config :
      Security_policy_adaptive_protection_config_layer7_ddos_defense_config.t
      option;
        (** If set to true, enables Cloud Armor Machine Learning. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?layer7_ddos_defense_config:
      Security_policy_adaptive_protection_config_layer7_ddos_defense_config.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [jsonCustomConfig] member of {!Gcloud_compute_v1.Security_policy_advanced_options_config.t}.

@canonical Gcloud_compute_v1.Security_policy_advanced_options_config_json_custom_config *)
module Security_policy_advanced_options_config_json_custom_config : sig
  type t = {
    content_types : string list option;
        [@ocaml.doc
          "A list of custom Content-Type header values to apply the JSON \
           parsing.\n\n\
           As per RFC 1341, a Content-Type header value has the following \
           format:\n\n\
           Content-Type := type \"/\" subtype *\\[\";\" parameter\\]\n\n\
           When configuring a custom Content-Type header value, only the \
           type/subtype needs to be specified, and the parameters should be \
           excluded."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?content_types:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [jsonParsing] member of {!Gcloud_compute_v1.Security_policy_advanced_options_config.t}.

@canonical Gcloud_compute_v1.Security_policy_advanced_options_config_json_parsing *)
module Security_policy_advanced_options_config_json_parsing : sig
  type t =
    | DISABLED
    | STANDARD
    | STANDARD_WITH_GRAPHQL
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [logLevel] member of {!Gcloud_compute_v1.Security_policy_advanced_options_config.t}.

@canonical Gcloud_compute_v1.Security_policy_advanced_options_config_log_level *)
module Security_policy_advanced_options_config_log_level : sig
  type t =
    | NORMAL
    | VERBOSE
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [advancedOptionsConfig] member of {!Gcloud_compute_v1.Security_policy.t}.

@canonical Gcloud_compute_v1.Security_policy_advanced_options_config *)
module Security_policy_advanced_options_config : sig
  type t = {
    json_custom_config :
      Security_policy_advanced_options_config_json_custom_config.t option;
        (** Custom configuration to apply the JSON parsing. Only applicable when json_parsing is set to STANDARD. *)
    json_parsing :
      Security_policy_advanced_options_config_json_parsing.t option;
    log_level : Security_policy_advanced_options_config_log_level.t option;
    request_body_inspection_size : string option;
        [@ocaml.doc
          "The maximum request size chosen by the customer with Waf enabled. \
           Values supported are \"8KB\", \"16KB, \"32KB\", \"48KB\" and \
           \"64KB\". Values are case insensitive."]
    user_ip_request_headers : string list option;
        (** An optional list of case-insensitive request header names to use for resolving the callers client IP address. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?json_custom_config:
      Security_policy_advanced_options_config_json_custom_config.t ->
    ?json_parsing:Security_policy_advanced_options_config_json_parsing.t ->
    ?log_level:Security_policy_advanced_options_config_log_level.t ->
    ?request_body_inspection_size:string ->
    ?user_ip_request_headers:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [ddosAdaptiveProtection] member of {!Gcloud_compute_v1.Security_policy_ddos_protection_config.t}.

@canonical Gcloud_compute_v1.Security_policy_ddos_protection_config_ddos_adaptive_protection *)
module Security_policy_ddos_protection_config_ddos_adaptive_protection : sig
  type t =
    | DDOS_ADAPTIVE_PROTECTION_UNSPECIFIED
    | DISABLED
    | ENABLED
    | PREVIEW
    | UNSPECIFIED_ADAPTIVE_PROTECTION  (** {b Deprecated.} *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [ddosProtection] member of {!Gcloud_compute_v1.Security_policy_ddos_protection_config.t}.

@canonical Gcloud_compute_v1.Security_policy_ddos_protection_config_ddos_protection *)
module Security_policy_ddos_protection_config_ddos_protection : sig
  type t =
    | ADVANCED
    | ADVANCED_PREVIEW
    | STANDARD
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [ddosProtectionConfig] member of {!Gcloud_compute_v1.Security_policy.t}.

@canonical Gcloud_compute_v1.Security_policy_ddos_protection_config *)
module Security_policy_ddos_protection_config : sig
  type t = {
    ddos_adaptive_protection :
      Security_policy_ddos_protection_config_ddos_adaptive_protection.t option;
    ddos_impacted_baseline_threshold : float option;
        (** DDoS Protection for Network Load Balancers (and VMs with public IPs) builds DDoS mitigations that minimize collateral damage. It quantifies this as the fraction of a non-abuse baseline that's inadvertently blocked.

Rules whose collateral damage exceeds ddosImpactedBaselineThreshold will not be deployed. Using a lower value will prioritize keeping collateral damage low, possibly at the cost of its effectiveness in rate limiting some or all of the attack. It should typically be unset, so Advanced DDoS (and Adaptive Protection) uses the best mitigation it can find. Setting the threshold is advised if there are logs for false positive detections with high collateral damage, and will cause Advanced DDoS to attempt to find a less aggressive rule that satisfies the constraint. If a suitable rule cannot be found, the system falls back to either no mitigation for smaller attacks or broader network throttles for larger ones. *)
    ddos_protection :
      Security_policy_ddos_protection_config_ddos_protection.t option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ddos_adaptive_protection:
      Security_policy_ddos_protection_config_ddos_adaptive_protection.t ->
    ?ddos_impacted_baseline_threshold:float ->
    ?ddos_protection:Security_policy_ddos_protection_config_ddos_protection.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [recaptchaOptionsConfig] member of {!Gcloud_compute_v1.Security_policy.t}.

@canonical Gcloud_compute_v1.Security_policy_recaptcha_options_config *)
module Security_policy_recaptcha_options_config : sig
  type t = {
    redirect_site_key : string option;
        (** An optional field to supply a reCAPTCHA site key to be used for all the rules using the redirect action with the type of GOOGLE_RECAPTCHA under the security policy. The specified site key needs to be created from the reCAPTCHA API. The user is responsible for the validity of the specified site key. If not specified, a Google-managed site key is used. This field is only supported in Global Security Policies of type CLOUD_ARMOR. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?redirect_site_key:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [requestHeadersToAdds] member of {!Gcloud_compute_v1.Security_policy_rule_http_header_action.t}.

@canonical Gcloud_compute_v1.Security_policy_rule_http_header_action_http_header_option *)
module Security_policy_rule_http_header_action_http_header_option : sig
  type t = {
    header_name : string option;  (** The name of the header to set. *)
    header_value : string option;  (** The value to set the named header to. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?header_name:string -> ?header_value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [headerAction] member of {!Gcloud_compute_v1.Security_policy_rule.t}.

@canonical Gcloud_compute_v1.Security_policy_rule_http_header_action *)
module Security_policy_rule_http_header_action : sig
  type t = {
    request_headers_to_adds :
      Security_policy_rule_http_header_action_http_header_option.t list option;
        (** The list of request headers to add or overwrite if they're already present. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?request_headers_to_adds:
      Security_policy_rule_http_header_action_http_header_option.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [config] member of {!Gcloud_compute_v1.Security_policy_rule_matcher.t}.

@canonical Gcloud_compute_v1.Security_policy_rule_matcher_config *)
module Security_policy_rule_matcher_config : sig
  type t = {
    src_ip_ranges : string list option;
        (** CIDR IP address range. Maximum number of src_ip_ranges allowed is 10. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?src_ip_ranges:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [recaptchaOptions] member of {!Gcloud_compute_v1.Security_policy_rule_matcher_expr_options.t}.

@canonical Gcloud_compute_v1.Security_policy_rule_matcher_expr_options_recaptcha_options *)
module Security_policy_rule_matcher_expr_options_recaptcha_options : sig
  type t = {
    action_token_site_keys : string list option;
        (** A list of site keys to be used during the validation of reCAPTCHA action-tokens. The provided site keys need to be created from reCAPTCHA API under the same project where the security policy is created. *)
    session_token_site_keys : string list option;
        (** A list of site keys to be used during the validation of reCAPTCHA session-tokens. The provided site keys need to be created from reCAPTCHA API under the same project where the security policy is created. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?action_token_site_keys:string list ->
    ?session_token_site_keys:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [exprOptions] member of {!Gcloud_compute_v1.Security_policy_rule_matcher.t}.

@canonical Gcloud_compute_v1.Security_policy_rule_matcher_expr_options *)
module Security_policy_rule_matcher_expr_options : sig
  type t = {
    recaptcha_options :
      Security_policy_rule_matcher_expr_options_recaptcha_options.t option;
        (** reCAPTCHA configuration options to be applied for the rule. If the rule does not evaluate reCAPTCHA tokens, this field has no effect. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?recaptcha_options:
      Security_policy_rule_matcher_expr_options_recaptcha_options.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a match condition that incoming traffic is evaluated against. Exactly one field must be specified.

@canonical Gcloud_compute_v1.Security_policy_rule_matcher *)
module Security_policy_rule_matcher : sig
  type t = {
    config : Security_policy_rule_matcher_config.t option;
        (** The configuration options available when specifying versioned_expr. This field must be specified if versioned_expr is specified and cannot be specified if versioned_expr is not specified. *)
    expr : Expr.t option;
        (** User defined CEVAL expression. A CEVAL expression is used to specify match criteria such as origin.ip, source.region_code and contents in the request header. Expressions containing [evaluateThreatIntelligence] require a Cloud Armor Enterprise subscription and are not supported in Edge Policies nor in Regional Policies. Expressions containing [evaluatePreconfiguredExpr('sourceiplist-*')] require a Cloud Armor Enterprise subscription and are only supported in Global Security Policies. *)
    expr_options : Security_policy_rule_matcher_expr_options.t option;
        (** The configuration options available when specifying a user defined CEVAL expression (i.e., 'expr'). *)
    versioned_expr : string option;
        (** Preconfigured versioned expression. If this field is specified, config must also be specified. Available preconfigured expressions along with their requirements are: SRC_IPS_V1 - must specify the corresponding src_ip_range field in config. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?config:Security_policy_rule_matcher_config.t ->
    ?expr:Expr.t ->
    ?expr_options:Security_policy_rule_matcher_expr_options.t ->
    ?versioned_expr:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [userDefinedFields] member of {!Gcloud_compute_v1.Security_policy_rule_network_matcher.t}.

@canonical Gcloud_compute_v1.Security_policy_rule_network_matcher_user_defined_field_match *)
module Security_policy_rule_network_matcher_user_defined_field_match : sig
  type t = {
    name : string option;
        (** Name of the user-defined field, as given in the definition. *)
    values : string list option;
        [@ocaml.doc
          "Matching values of the field. Each element can be a 32-bit unsigned \
           decimal or hexadecimal (starting with \"0x\") number (e.g. \"64\") \
           or range (e.g.  \"0x400-0x7ff\")."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?name:string -> ?values:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents a match condition that incoming network traffic is evaluated against.

@canonical Gcloud_compute_v1.Security_policy_rule_network_matcher *)
module Security_policy_rule_network_matcher : sig
  type t = {
    dest_ip_ranges : string list option;
        (** Destination IPv4/IPv6 addresses or CIDR prefixes, in standard text format. *)
    dest_ports : string list option;
        [@ocaml.doc
          "Destination port numbers for TCP/UDP/SCTP. Each element can be a \
           16-bit unsigned decimal number (e.g. \"80\") or range (e.g. \
           \"0-1023\")."]
    ip_protocols : string list option;
        [@ocaml.doc
          "IPv4 protocol / IPv6 next header (after extension headers). Each \
           element can be an 8-bit unsigned decimal number (e.g. \"6\"), range \
           (e.g. \"253-254\"), or one of the following protocol names: \
           \"tcp\", \"udp\", \"icmp\", \"esp\", \"ah\", \"ipip\", or \"sctp\"."]
    src_asns : int list option;
        (** BGP Autonomous System Number associated with the source IP address. *)
    src_ip_ranges : string list option;
        (** Source IPv4/IPv6 addresses or CIDR prefixes, in standard text format. *)
    src_ports : string list option;
        [@ocaml.doc
          "Source port numbers for TCP/UDP/SCTP. Each element can be a 16-bit \
           unsigned decimal number (e.g. \"80\") or range (e.g. \"0-1023\")."]
    src_region_codes : string list option;
        (** Two-letter ISO 3166-1 alpha-2 country code associated with the source IP address. *)
    user_defined_fields :
      Security_policy_rule_network_matcher_user_defined_field_match.t list
      option;
        (** User-defined fields. Each element names a defined field and lists the matching values for that field. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dest_ip_ranges:string list ->
    ?dest_ports:string list ->
    ?ip_protocols:string list ->
    ?src_asns:int list ->
    ?src_ip_ranges:string list ->
    ?src_ports:string list ->
    ?src_region_codes:string list ->
    ?user_defined_fields:
      Security_policy_rule_network_matcher_user_defined_field_match.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The match operator for the field.

@canonical Gcloud_compute_v1.Security_policy_rule_preconfigured_waf_config_exclusion_field_params_op *)
module Security_policy_rule_preconfigured_waf_config_exclusion_field_params_op : sig
  type t =
    | CONTAINS
        (** The operator matches if the field value contains the specified value. *)
    | ENDS_WITH
        (** The operator matches if the field value ends with the specified value. *)
    | EQUALS
        (** The operator matches if the field value equals the specified value. *)
    | EQUALS_ANY  (** The operator matches if the field value is any value. *)
    | STARTS_WITH
        (** The operator matches if the field value starts with the specified value. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [requestBodiesToExclude] member of {!Gcloud_compute_v1.Security_policy_rule_preconfigured_waf_config_exclusion.t}.

@canonical Gcloud_compute_v1.Security_policy_rule_preconfigured_waf_config_exclusion_field_params *)
module Security_policy_rule_preconfigured_waf_config_exclusion_field_params : sig
  type t = {
    op :
      Security_policy_rule_preconfigured_waf_config_exclusion_field_params_op.t
      option;
        (** The match operator for the field. *)
    val_ : string option;  (** The value of the field. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?op:
      Security_policy_rule_preconfigured_waf_config_exclusion_field_params_op.t ->
    ?val_:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [exclusions] member of {!Gcloud_compute_v1.Security_policy_rule_preconfigured_waf_config.t}.

@canonical Gcloud_compute_v1.Security_policy_rule_preconfigured_waf_config_exclusion *)
module Security_policy_rule_preconfigured_waf_config_exclusion : sig
  type t = {
    request_bodies_to_exclude :
      Security_policy_rule_preconfigured_waf_config_exclusion_field_params.t
      list
      option;
        (** A list of request body fields to be excluded from inspection during preconfigured WAF evaluation. *)
    request_cookies_to_exclude :
      Security_policy_rule_preconfigured_waf_config_exclusion_field_params.t
      list
      option;
        (** A list of request cookie names whose value will be excluded from inspection during preconfigured WAF evaluation. *)
    request_headers_to_exclude :
      Security_policy_rule_preconfigured_waf_config_exclusion_field_params.t
      list
      option;
        (** A list of request header names whose value will be excluded from inspection during preconfigured WAF evaluation. *)
    request_query_params_to_exclude :
      Security_policy_rule_preconfigured_waf_config_exclusion_field_params.t
      list
      option;
        (** A list of request query parameter names whose value will be excluded from inspection during preconfigured WAF evaluation. Note that the parameter can be in the query string or in the POST body. *)
    request_uris_to_exclude :
      Security_policy_rule_preconfigured_waf_config_exclusion_field_params.t
      list
      option;
        (** A list of request URIs from the request line to be excluded from inspection during preconfigured WAF evaluation. When specifying this field, the query or fragment part should be excluded. *)
    target_rule_ids : string list option;
        (** A list of target rule IDs under the WAF rule set to apply the preconfigured WAF exclusion. If omitted, it refers to all the rule IDs under the WAF rule set. *)
    target_rule_set : string option;
        (** Target WAF rule set to apply the preconfigured WAF exclusion. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?request_bodies_to_exclude:
      Security_policy_rule_preconfigured_waf_config_exclusion_field_params.t
      list ->
    ?request_cookies_to_exclude:
      Security_policy_rule_preconfigured_waf_config_exclusion_field_params.t
      list ->
    ?request_headers_to_exclude:
      Security_policy_rule_preconfigured_waf_config_exclusion_field_params.t
      list ->
    ?request_query_params_to_exclude:
      Security_policy_rule_preconfigured_waf_config_exclusion_field_params.t
      list ->
    ?request_uris_to_exclude:
      Security_policy_rule_preconfigured_waf_config_exclusion_field_params.t
      list ->
    ?target_rule_ids:string list ->
    ?target_rule_set:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [preconfiguredWafConfig] member of {!Gcloud_compute_v1.Security_policy_rule.t}.

@canonical Gcloud_compute_v1.Security_policy_rule_preconfigured_waf_config *)
module Security_policy_rule_preconfigured_waf_config : sig
  type t = {
    exclusions :
      Security_policy_rule_preconfigured_waf_config_exclusion.t list option;
        (** A list of exclusions to apply during preconfigured WAF evaluation. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?exclusions:Security_policy_rule_preconfigured_waf_config_exclusion.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [banThreshold] member of {!Gcloud_compute_v1.Security_policy_rule_rate_limit_options.t}.

@canonical Gcloud_compute_v1.Security_policy_rule_rate_limit_options_threshold *)
module Security_policy_rule_rate_limit_options_threshold : sig
  type t = {
    count : int option;
        (** Number of HTTP(S) requests for calculating the threshold. *)
    interval_sec : int option;
        (** Interval over which the threshold is computed. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?count:int -> ?interval_sec:int -> unit -> t
  (** A {!type-t}, from its fields. *)
end

module Security_policy_rule_rate_limit_options_enforce_on_key : sig
  type t =
    | ALL
    | ASN
    | HTTP_COOKIE
    | HTTP_HEADER
    | HTTP_PATH
    | IP
    | REGION_CODE
    | SNI
    | TLS_JA3_FINGERPRINT
    | TLS_JA4_FINGERPRINT
    | USER_IP
    | XFF_IP
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "Determines the key to enforce the rate_limit_threshold on. Possible values \
   are:\n\n\
   {ul\n\
   {- ALL: A single rate limit threshold is applied to all the requests \
   matching this rule. This is the default value if \"enforceOnKey\" is not \
   configured.}\n\
   {- IP: The source IP address of the request is the key. Each IP has this \
   limit enforced separately.}\n\
   {- HTTP_HEADER: The value of the HTTP header whose name is configured under \
   \"enforceOnKeyName\". The key value is truncated to the first 128 bytes of \
   the header value. If no such header is present in the request, the key type \
   defaults toALL.}\n\
   {- XFF_IP: The first IP address (i.e. the originating client IP address) \
   specified in the list of IPs under X-Forwarded-For HTTP header. If no such \
   header is present or the value is not a valid IP, the key defaults to the \
   source IP address of the request i.e. key type IP.}\n\
   {- HTTP_COOKIE: The value of the HTTP cookie whose name is configured under \
   \"enforceOnKeyName\". The key value is truncated to the first 128 bytes of \
   the cookie value. If no such cookie is present in the request, the key type \
   defaults toALL.}\n\
   {- HTTP_PATH: The URL path of the HTTP request. The key value is truncated \
   to the first 128 bytes.}\n\
   {- SNI: Server name indication in the TLS session of the HTTPS request. The \
   key value is truncated to the first 128 bytes. The key type defaults to ALL \
   on a HTTP session.}\n\
   {- REGION_CODE: The country/region from which the request originates.}\n\
   {- TLS_JA3_FINGERPRINT: JA3 TLS/SSL fingerprint if the client connects \
   using HTTPS, HTTP/2 or HTTP/3. If not available, the key type defaults to \
   ALL.}\n\
   {- USER_IP: The IP address of the originating client, which is resolved \
   based on \"userIpRequestHeaders\" configured with the security policy. If \
   there is no \"userIpRequestHeaders\" configuration or an IP address cannot \
   be resolved from it, the key type defaults toIP.}\n\
   {- ASN: The autonomous system number of the originating client. If not \
   available, the key type defaults toALL.}\n\
   {- TLS_JA4_FINGERPRINT: JA4 TLS/SSL fingerprint if the client connects \
   using HTTPS, HTTP/2 or HTTP/3. If not available, the key type defaults to \
   ALL.}}\n\n\
   For \"fairshare\" action, this value is limited to ALL i.e. a single rate \
   limit threshold is enforced for all the requests matching the rule.\n\n\
   @canonical \
   Gcloud_compute_v1.Security_policy_rule_rate_limit_options_enforce_on_key"]

module
  Security_policy_rule_rate_limit_options_enforce_on_key_config_enforce_on_key_type : sig
  type t =
    | ALL
    | ASN
    | HTTP_COOKIE
    | HTTP_HEADER
    | HTTP_PATH
    | IP
    | REGION_CODE
    | SNI
    | TLS_JA3_FINGERPRINT
    | TLS_JA4_FINGERPRINT
    | USER_IP
    | XFF_IP
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "Determines the key to enforce the rate_limit_threshold on. Possible values \
   are:\n\n\
   {ul\n\
   {- ALL: A single rate limit threshold is applied to all the requests \
   matching this rule. This is the default value if \"enforceOnKeyConfigs\" is \
   not configured.}\n\
   {- IP: The source IP address of the request is the key. Each IP has this \
   limit enforced separately.}\n\
   {- HTTP_HEADER: The value of the HTTP header whose name is configured under \
   \"enforceOnKeyName\". The key value is truncated to the first 128 bytes of \
   the header value. If no such header is present in the request, the key type \
   defaults toALL.}\n\
   {- XFF_IP: The first IP address (i.e. the originating client IP address) \
   specified in the list of IPs under X-Forwarded-For HTTP header. If no such \
   header is present or the value is not a valid IP, the key defaults to the \
   source IP address of the request i.e. key type IP.}\n\
   {- HTTP_COOKIE: The value of the HTTP cookie whose name is configured under \
   \"enforceOnKeyName\". The key value is truncated to the first 128 bytes of \
   the cookie value. If no such cookie is present in the request, the key type \
   defaults toALL.}\n\
   {- HTTP_PATH: The URL path of the HTTP request. The key value is truncated \
   to the first 128 bytes.}\n\
   {- SNI: Server name indication in the TLS session of the HTTPS request. The \
   key value is truncated to the first 128 bytes. The key type defaults to ALL \
   on a HTTP session.}\n\
   {- REGION_CODE: The country/region from which the request originates.}\n\
   {- TLS_JA3_FINGERPRINT: JA3 TLS/SSL fingerprint if the client connects \
   using HTTPS, HTTP/2 or HTTP/3. If not available, the key type defaults to \
   ALL.}\n\
   {- USER_IP: The IP address of the originating client, which is resolved \
   based on \"userIpRequestHeaders\" configured with the security policy. If \
   there is no \"userIpRequestHeaders\" configuration or an IP address cannot \
   be resolved from it, the key type defaults toIP.}\n\
   {- ASN: The autonomous system number of the originating client. If not \
   available, the key type defaults toALL.}\n\
   {- TLS_JA4_FINGERPRINT: JA4 TLS/SSL fingerprint if the client connects \
   using HTTPS, HTTP/2 or HTTP/3. If not available, the key type defaults to \
   ALL.}}\n\n\
   @canonical \
   Gcloud_compute_v1.Security_policy_rule_rate_limit_options_enforce_on_key_config_enforce_on_key_type"]

(** Type of the [enforceOnKeyConfigs] member of {!Gcloud_compute_v1.Security_policy_rule_rate_limit_options.t}.

@canonical Gcloud_compute_v1.Security_policy_rule_rate_limit_options_enforce_on_key_config *)
module Security_policy_rule_rate_limit_options_enforce_on_key_config : sig
  type t = {
    enforce_on_key_name : string option;
        (** Rate limit key name applicable only for the following key types: HTTP_HEADER -- Name of the HTTP header whose value is taken as the key value. HTTP_COOKIE -- Name of the HTTP cookie whose value is taken as the key value. *)
    enforce_on_key_type :
      Security_policy_rule_rate_limit_options_enforce_on_key_config_enforce_on_key_type
      .t
      option;
        [@ocaml.doc
          "Determines the key to enforce the rate_limit_threshold on. Possible \
           values are:\n\n\
           {ul\n\
           {- ALL: A single rate limit threshold is applied to all the \
           requests matching this rule. This is the default value if \
           \"enforceOnKeyConfigs\" is not configured.}\n\
           {- IP: The source IP address of the request is the key. Each IP has \
           this limit enforced separately.}\n\
           {- HTTP_HEADER: The value of the HTTP header whose name is \
           configured under \"enforceOnKeyName\". The key value is truncated \
           to the first 128 bytes of the header value. If no such header is \
           present in the request, the key type defaults toALL.}\n\
           {- XFF_IP: The first IP address (i.e. the originating client IP \
           address) specified in the list of IPs under X-Forwarded-For HTTP \
           header. If no such header is present or the value is not a valid \
           IP, the key defaults to the source IP address of the request i.e. \
           key type IP.}\n\
           {- HTTP_COOKIE: The value of the HTTP cookie whose name is \
           configured under \"enforceOnKeyName\". The key value is truncated \
           to the first 128 bytes of the cookie value. If no such cookie is \
           present in the request, the key type defaults toALL.}\n\
           {- HTTP_PATH: The URL path of the HTTP request. The key value is \
           truncated to the first 128 bytes.}\n\
           {- SNI: Server name indication in the TLS session of the HTTPS \
           request. The key value is truncated to the first 128 bytes. The key \
           type defaults to ALL on a HTTP session.}\n\
           {- REGION_CODE: The country/region from which the request \
           originates.}\n\
           {- TLS_JA3_FINGERPRINT: JA3 TLS/SSL fingerprint if the client \
           connects using HTTPS, HTTP/2 or HTTP/3. If not available, the key \
           type defaults to ALL.}\n\
           {- USER_IP: The IP address of the originating client, which is \
           resolved based on \"userIpRequestHeaders\" configured with the \
           security policy. If there is no \"userIpRequestHeaders\" \
           configuration or an IP address cannot be resolved from it, the key \
           type defaults toIP.}\n\
           {- ASN: The autonomous system number of the originating client. If \
           not available, the key type defaults toALL.}\n\
           {- TLS_JA4_FINGERPRINT: JA4 TLS/SSL fingerprint if the client \
           connects using HTTPS, HTTP/2 or HTTP/3. If not available, the key \
           type defaults to ALL.}}"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?enforce_on_key_name:string ->
    ?enforce_on_key_type:
      Security_policy_rule_rate_limit_options_enforce_on_key_config_enforce_on_key_type
      .t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the redirect action. Possible values are:

{ul
{- GOOGLE_RECAPTCHA: redirect to reCAPTCHA for manual challenge assessment.}
{- EXTERNAL_302: redirect to a different URL via a 302 response.}}

@canonical Gcloud_compute_v1.Security_policy_rule_redirect_options_type *)
module Security_policy_rule_redirect_options_type : sig
  type t =
    | EXTERNAL_302
    | GOOGLE_RECAPTCHA
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [exceedRedirectOptions] member of {!Gcloud_compute_v1.Security_policy_rule_rate_limit_options.t}.

@canonical Gcloud_compute_v1.Security_policy_rule_redirect_options *)
module Security_policy_rule_redirect_options : sig
  type t = {
    target : string option;
        (** Target for the redirect action. This is required if the type is EXTERNAL_302 and cannot be specified for GOOGLE_RECAPTCHA. *)
    type_ : Security_policy_rule_redirect_options_type.t option;
        (** Type of the redirect action. Possible values are:

{ul
{- GOOGLE_RECAPTCHA: redirect to reCAPTCHA for manual challenge assessment.}
{- EXTERNAL_302: redirect to a different URL via a 302 response.}} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?target:string ->
    ?type_:Security_policy_rule_redirect_options_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [rateLimitOptions] member of {!Gcloud_compute_v1.Security_policy_rule.t}.

@canonical Gcloud_compute_v1.Security_policy_rule_rate_limit_options *)
module Security_policy_rule_rate_limit_options : sig
  type t = {
    ban_duration_sec : int option;
        [@ocaml.doc
          "Can only be specified if the action for the rule is \
           \"rate_based_ban\". If specified, determines the time (in seconds) \
           the traffic will continue to be banned by the rate limit after the \
           rate falls below the threshold."]
    ban_threshold : Security_policy_rule_rate_limit_options_threshold.t option;
        [@ocaml.doc
          "Can only be specified if the action for the rule is \
           \"rate_based_ban\". If specified, the key will be banned for the \
           configured 'ban_duration_sec' when the number of requests that \
           exceed the 'rate_limit_threshold' also exceed this 'ban_threshold'."]
    conform_action : string option;
        [@ocaml.doc
          "Action to take for requests that are under the configured rate \
           limit threshold. Valid option is \"allow\" only."]
    enforce_on_key :
      Security_policy_rule_rate_limit_options_enforce_on_key.t option;
        [@ocaml.doc
          "Determines the key to enforce the rate_limit_threshold on. Possible \
           values are:\n\n\
           {ul\n\
           {- ALL: A single rate limit threshold is applied to all the \
           requests matching this rule. This is the default value if \
           \"enforceOnKey\" is not configured.}\n\
           {- IP: The source IP address of the request is the key. Each IP has \
           this limit enforced separately.}\n\
           {- HTTP_HEADER: The value of the HTTP header whose name is \
           configured under \"enforceOnKeyName\". The key value is truncated \
           to the first 128 bytes of the header value. If no such header is \
           present in the request, the key type defaults toALL.}\n\
           {- XFF_IP: The first IP address (i.e. the originating client IP \
           address) specified in the list of IPs under X-Forwarded-For HTTP \
           header. If no such header is present or the value is not a valid \
           IP, the key defaults to the source IP address of the request i.e. \
           key type IP.}\n\
           {- HTTP_COOKIE: The value of the HTTP cookie whose name is \
           configured under \"enforceOnKeyName\". The key value is truncated \
           to the first 128 bytes of the cookie value. If no such cookie is \
           present in the request, the key type defaults toALL.}\n\
           {- HTTP_PATH: The URL path of the HTTP request. The key value is \
           truncated to the first 128 bytes.}\n\
           {- SNI: Server name indication in the TLS session of the HTTPS \
           request. The key value is truncated to the first 128 bytes. The key \
           type defaults to ALL on a HTTP session.}\n\
           {- REGION_CODE: The country/region from which the request \
           originates.}\n\
           {- TLS_JA3_FINGERPRINT: JA3 TLS/SSL fingerprint if the client \
           connects using HTTPS, HTTP/2 or HTTP/3. If not available, the key \
           type defaults to ALL.}\n\
           {- USER_IP: The IP address of the originating client, which is \
           resolved based on \"userIpRequestHeaders\" configured with the \
           security policy. If there is no \"userIpRequestHeaders\" \
           configuration or an IP address cannot be resolved from it, the key \
           type defaults toIP.}\n\
           {- ASN: The autonomous system number of the originating client. If \
           not available, the key type defaults toALL.}\n\
           {- TLS_JA4_FINGERPRINT: JA4 TLS/SSL fingerprint if the client \
           connects using HTTPS, HTTP/2 or HTTP/3. If not available, the key \
           type defaults to ALL.}}\n\n\
           For \"fairshare\" action, this value is limited to ALL i.e. a \
           single rate limit threshold is enforced for all the requests \
           matching the rule."]
    enforce_on_key_configs :
      Security_policy_rule_rate_limit_options_enforce_on_key_config.t list
      option;
        (** If specified, any combination of values of enforce_on_key_type/enforce_on_key_name is treated as the key on which ratelimit threshold/action is enforced. You can specify up to 3 enforce_on_key_configs. If enforce_on_key_configs is specified, enforce_on_key must not be specified. *)
    enforce_on_key_name : string option;
        (** Rate limit key name applicable only for the following key types: HTTP_HEADER -- Name of the HTTP header whose value is taken as the key value. HTTP_COOKIE -- Name of the HTTP cookie whose value is taken as the key value. *)
    exceed_action : string option;
        (** Action to take for requests that are above the configured rate limit threshold, to either deny with a specified HTTP response code, or redirect to a different endpoint. Valid options are [deny(STATUS)], where valid values for [STATUS] are 403, 404, 429, and 502, and [redirect], where the redirect parameters come from [exceedRedirectOptions] below. The [redirect] action is only supported in Global Security Policies of type CLOUD_ARMOR. *)
    exceed_redirect_options : Security_policy_rule_redirect_options.t option;
        (** Parameters defining the redirect action that is used as the exceed action. Cannot be specified if the exceed action is not redirect. This field is only supported in Global Security Policies of type CLOUD_ARMOR. *)
    rate_limit_threshold :
      Security_policy_rule_rate_limit_options_threshold.t option;
        (** Threshold at which to begin ratelimiting. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ban_duration_sec:int ->
    ?ban_threshold:Security_policy_rule_rate_limit_options_threshold.t ->
    ?conform_action:string ->
    ?enforce_on_key:Security_policy_rule_rate_limit_options_enforce_on_key.t ->
    ?enforce_on_key_configs:
      Security_policy_rule_rate_limit_options_enforce_on_key_config.t list ->
    ?enforce_on_key_name:string ->
    ?exceed_action:string ->
    ?exceed_redirect_options:Security_policy_rule_redirect_options.t ->
    ?rate_limit_threshold:Security_policy_rule_rate_limit_options_threshold.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a rule that describes one or more match conditions along with the action to be taken when traffic matches this condition (allow or deny).

@canonical Gcloud_compute_v1.Security_policy_rule *)
module Security_policy_rule : sig
  type t = {
    action : string option;
        (** The Action to perform when the rule is matched. The following are the valid actions:

{ul
{- allow: allow access to target.}
{- deny(STATUS): deny access to target, returns the HTTP response code specified. Valid values for [STATUS] are 403, 404, and 502.}
{- rate_based_ban: limit client traffic to the configured threshold and ban the client if the traffic exceeds the threshold. Configure parameters for this action in RateLimitOptions. Requires rate_limit_options to be set.}
{- redirect: redirect to a different target. This can either be an internal reCAPTCHA redirect, or an external URL-based redirect via a 302 response. Parameters for this action can be configured via redirectOptions. This action is only supported in Global Security Policies of type CLOUD_ARMOR.}
{- throttle: limit client traffic to the configured threshold. Configure parameters for this action in rateLimitOptions. Requires rate_limit_options to be set for this.}
{- fairshare (preview only): when traffic reaches the threshold limit, requests from the clients matching this rule begin to be rate-limited using the Fair Share algorithm. This action is only allowed in security policies of type [CLOUD_ARMOR_INTERNAL_SERVICE].}} *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    header_action : Security_policy_rule_http_header_action.t option;
        (** Optional, additional actions that are performed on headers. This field is only supported in Global Security Policies of type CLOUD_ARMOR. *)
    kind : string option;
        (** Output only. \[Output only\] Type of the resource. Alwayscompute#securityPolicyRule for security policy rules Default: [compute#securityPolicyRule]. *)
    match_ : Security_policy_rule_matcher.t option;
        (** A match condition that incoming traffic is evaluated against. If it evaluates to true, the corresponding 'action' is enforced. *)
    network_match : Security_policy_rule_network_matcher.t option;
        [@ocaml.doc
          "A match condition that incoming packets are evaluated against for \
           CLOUD_ARMOR_NETWORK security policies. If it matches, the \
           corresponding 'action' is enforced.\n\n\
           The match criteria for a rule consists of built-in match fields \
           (like 'srcIpRanges') and potentially multiple user-defined match \
           fields ('userDefinedFields').\n\n\
           Field values may be extracted directly from the packet or derived \
           from it (e.g. 'srcRegionCodes'). Some fields may not be present in \
           every packet (e.g. 'srcPorts'). A user-defined field is only \
           present if the base header is found in the packet and the entire \
           field is in bounds.\n\n\
           Each match field may specify which values can match it, listing one \
           or more ranges, prefixes, or exact values that are considered a \
           match for the field. A field value must be present in order to \
           match a specified match field. If no match values are specified for \
           a match field, then any field value is considered to match it, and \
           it's not required to be present. For strings specifying '*' is also \
           equivalent to match all.\n\n\
           For a packet to match a rule, all specified match fields must match \
           the corresponding field values derived from the packet.\n\n\
           Example:\n\n\
           networkMatch: srcIpRanges:\n\n\
           {ul\n\
           {- \"192.0.2.0/24\"}\n\
           {- \"198.51.100.0/24\" userDefinedFields:}\n\
           {- name: \"ipv4_fragment_offset\" values:\n\n\
           {ul\n\
           {- \"1-0x1fff\"}}}}\n\n\
           The above match condition matches packets with a source IP in \
           192.0.2.0/24 or 198.51.100.0/24 and a user-defined field named \
           \"ipv4_fragment_offset\" with a value between 1 and 0x1fff \
           inclusive."]
    preconfigured_waf_config :
      Security_policy_rule_preconfigured_waf_config.t option;
        (** Preconfigured WAF configuration to be applied for the rule. If the rule does not evaluate preconfigured WAF rules, i.e., if evaluatePreconfiguredWaf() is not used, this field will have no effect. *)
    preview : bool option;
        (** If set to true, the specified action is not enforced. *)
    priority : int option;
        (** An integer indicating the priority of a rule in the list. The priority must be a positive value between 0 and 2147483647. Rules are evaluated from highest to lowest priority where 0 is the highest priority and 2147483647 is the lowest priority. *)
    rate_limit_options : Security_policy_rule_rate_limit_options.t option;
        [@ocaml.doc
          "Must be specified if the action is \"rate_based_ban\" or \
           \"throttle\" or \"fairshare\". Cannot be specified for any other \
           actions."]
    redirect_options : Security_policy_rule_redirect_options.t option;
        (** Parameters defining the redirect action. Cannot be specified for any other actions. This field is only supported in Global Security Policies of type CLOUD_ARMOR. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?action:string ->
    ?description:string ->
    ?header_action:Security_policy_rule_http_header_action.t ->
    ?kind:string ->
    ?match_:Security_policy_rule_matcher.t ->
    ?network_match:Security_policy_rule_network_matcher.t ->
    ?preconfigured_waf_config:Security_policy_rule_preconfigured_waf_config.t ->
    ?preview:bool ->
    ?priority:int ->
    ?rate_limit_options:Security_policy_rule_rate_limit_options.t ->
    ?redirect_options:Security_policy_rule_redirect_options.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The type indicates the intended use of the security policy.

{ul
{- CLOUD_ARMOR: Cloud Armor backend security policies can be configured to filter incoming HTTP requests targeting backend services. They filter requests before they hit the origin servers.}
{- CLOUD_ARMOR_EDGE: Cloud Armor edge security policies can be configured to filter incoming HTTP requests targeting backend services (including Cloud CDN-enabled) as well as backend buckets (Cloud Storage). They filter requests before the request is served from Google's cache.}
{- CLOUD_ARMOR_INTERNAL_SERVICE (preview only): Cloud Armor internal service policies can be configured to filter HTTP requests targeting services managed by Traffic Director in a service mesh. They filter requests before the request is served from the application.}
{- CLOUD_ARMOR_NETWORK: Cloud Armor network policies can be configured to filter packets targeting network load balancing resources such as backend services, target pools, target instances, and instances with external IPs. They filter requests before the request is served from the application.}}

This field can be set only at resource creation time.

@canonical Gcloud_compute_v1.Security_policy_type *)
module Security_policy_type : sig
  type t =
    | CLOUD_ARMOR
    | CLOUD_ARMOR_EDGE
    | CLOUD_ARMOR_NETWORK
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The base relative to which 'offset' is measured. Possible values are:

{ul
{- IPV4: Points to the beginning of the IPv4 header.}
{- IPV6: Points to the beginning of the IPv6 header.}
{- TCP: Points to the beginning of the TCP header, skipping over any IPv4 options or IPv6 extension headers. Not present for non-first fragments.}
{- UDP: Points to the beginning of the UDP header, skipping over any IPv4 options or IPv6 extension headers. Not present for non-first fragments.}}

required

@canonical Gcloud_compute_v1.Security_policy_user_defined_field_base *)
module Security_policy_user_defined_field_base : sig
  type t =
    | IPV4
    | IPV6
    | TCP
    | UDP
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [userDefinedFields] member of {!Gcloud_compute_v1.Security_policy.t}.

@canonical Gcloud_compute_v1.Security_policy_user_defined_field *)
module Security_policy_user_defined_field : sig
  type t = {
    base : Security_policy_user_defined_field_base.t option;
        (** The base relative to which 'offset' is measured. Possible values are:

{ul
{- IPV4: Points to the beginning of the IPv4 header.}
{- IPV6: Points to the beginning of the IPv6 header.}
{- TCP: Points to the beginning of the TCP header, skipping over any IPv4 options or IPv6 extension headers. Not present for non-first fragments.}
{- UDP: Points to the beginning of the UDP header, skipping over any IPv4 options or IPv6 extension headers. Not present for non-first fragments.}}

required *)
    mask : string option;
        [@ocaml.doc
          "If specified, apply this mask (bitwise AND) to the field to ignore \
           bits before matching. Encoded as a hexadecimal number (starting \
           with \"0x\"). The last byte of the field (in network byte order) \
           corresponds to the least significant byte of the mask."]
    name : string option;
        (** The name of this field. Must be unique within the policy. *)
    offset : int option;
        (** Offset of the first byte of the field (in network byte order) relative to 'base'. *)
    size : int option;  (** Size of the field in bytes. Valid values: 1-4. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?base:Security_policy_user_defined_field_base.t ->
    ?mask:string ->
    ?name:string ->
    ?offset:int ->
    ?size:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a Google Cloud Armor security policy resource.

Only external backend services that use load balancers can reference a security policy. For more information, see Google Cloud Armor security policy overview.

@canonical Gcloud_compute_v1.Security_policy *)
module Security_policy : sig
  type t = {
    adaptive_protection_config :
      Security_policy_adaptive_protection_config.t option;
        (** Configuration options for Cloud Armor Adaptive Protection (CAAP). *)
    advanced_options_config : Security_policy_advanced_options_config.t option;
    associations : Security_policy_association.t list option;
        (** A list of associations that belong to this policy. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    ddos_protection_config : Security_policy_ddos_protection_config.t option;
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    fingerprint : string option;
        (** Specifies a fingerprint for this resource, which is essentially a hash of the metadata's contents and used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update metadata. You must always provide an up-to-date fingerprint hash in order to update or change metadata, otherwise the request will fail with error412 conditionNotMet.

To see the latest fingerprint, make get() request to the security policy. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output only\] Type of the resource. Alwayscompute#securityPolicyfor security policies Default: [compute#securityPolicy]. *)
    label_fingerprint : string option;
        (** A fingerprint for the labels being applied to this security policy, which is essentially a hash of the labels set used for optimistic locking. The fingerprint is initially generated by Compute Engine and changes after every request to modify or update labels. You must always provide an up-to-date fingerprint hash in order to update or change labels.

To see the latest fingerprint, make get() request to the security policy. *)
    labels : string Gcloud_runtime.String_map.t option;
        (** Labels for this resource. These can only be added or modified by thesetLabels method. Each label key/value pair must comply withRFC1035. Label values may be empty. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    parent : string option;
        (** Output only. \[Output Only\] The parent of the security policy. *)
    recaptcha_options_config :
      Security_policy_recaptcha_options_config.t option;
    region : string option;
        (** Output only. \[Output Only\] URL of the region where the regional security policy resides. This field is not applicable to global security policies. *)
    rules : Security_policy_rule.t list option;
        [@ocaml.doc
          "A list of rules that belong to this policy. There must always be a \
           default rule which is a rule with priority 2147483647 and match all \
           condition (for the match condition this means match  \"{e \" for \
           srcIpRanges and for the networkMatch condition every field must be \
           either match \"}\" or not set). If no rules are provided when \
           creating a security policy, a default rule with action \"allow\" \
           will be added."]
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    short_name : string option;
        (** User-provided name of the organization security policy. The name should be unique in the organization in which the security policy is created. This should only be used when SecurityPolicyType is CLOUD_ARMOR. The name must be 1-63 characters long, and comply with https://www.ietf.org/rfc/rfc1035.txt. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    type_ : Security_policy_type.t option;
        (** The type indicates the intended use of the security policy.

{ul
{- CLOUD_ARMOR: Cloud Armor backend security policies can be configured to filter incoming HTTP requests targeting backend services. They filter requests before they hit the origin servers.}
{- CLOUD_ARMOR_EDGE: Cloud Armor edge security policies can be configured to filter incoming HTTP requests targeting backend services (including Cloud CDN-enabled) as well as backend buckets (Cloud Storage). They filter requests before the request is served from Google's cache.}
{- CLOUD_ARMOR_INTERNAL_SERVICE (preview only): Cloud Armor internal service policies can be configured to filter HTTP requests targeting services managed by Traffic Director in a service mesh. They filter requests before the request is served from the application.}
{- CLOUD_ARMOR_NETWORK: Cloud Armor network policies can be configured to filter packets targeting network load balancing resources such as backend services, target pools, target instances, and instances with external IPs. They filter requests before the request is served from the application.}}

This field can be set only at resource creation time. *)
    user_defined_fields : Security_policy_user_defined_field.t list option;
        [@ocaml.doc
          "Definitions of user-defined fields for CLOUD_ARMOR_NETWORK \
           policies. A user-defined field consists of up to 4 bytes extracted \
           from a fixed offset in the packet, relative to the IPv4, IPv6, TCP, \
           or UDP header, with an optional mask to select certain bits. Rules \
           may then specify matching values for these fields.\n\n\
           Example:\n\n\
           userDefinedFields:\n\n\
           {ul\n\
           {- name: \"ipv4_fragment_offset\" base: IPV4 offset: 6 size: 2 \
           mask: \"0x1fff\"}}"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?adaptive_protection_config:Security_policy_adaptive_protection_config.t ->
    ?advanced_options_config:Security_policy_advanced_options_config.t ->
    ?associations:Security_policy_association.t list ->
    ?creation_timestamp:string ->
    ?ddos_protection_config:Security_policy_ddos_protection_config.t ->
    ?description:string ->
    ?fingerprint:string ->
    ?id:int64 ->
    ?kind:string ->
    ?label_fingerprint:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?name:string ->
    ?parent:string ->
    ?recaptcha_options_config:Security_policy_recaptcha_options_config.t ->
    ?region:string ->
    ?rules:Security_policy_rule.t list ->
    ?self_link:string ->
    ?short_name:string ->
    ?type_:Security_policy_type.t ->
    ?user_defined_fields:Security_policy_user_defined_field.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Security_policy_list_warning_code *)
module Security_policy_list_warning_code : sig
  type t =
    | CLEANUP_FAILED
        (** Warning about failed cleanup of transient changes made by a failed operation. *)
    | DEPRECATED_RESOURCE_USED
        (** A link to a deprecated resource was created. *)
    | DEPRECATED_TYPE_USED
        (** When deploying and at least one of the resources has a type marked as deprecated *)
    | DISK_SIZE_LARGER_THAN_IMAGE_SIZE
        (** The user created a boot disk that is larger than image size. *)
    | EXPERIMENTAL_TYPE_USED
        (** When deploying and at least one of the resources has a type marked as experimental *)
    | EXTERNAL_API_WARNING
        (** Warning that is present in an external api call *)
    | FIELD_VALUE_OVERRIDEN
        (** Warning that value of a field has been overridden. Deprecated unused field.

{b Deprecated.} *)
    | INJECTED_KERNELS_DEPRECATED
        (** The operation involved use of an injected kernel, which is deprecated. *)
    | INVALID_HEALTH_CHECK_FOR_DYNAMIC_WIEGHTED_LB
        (** A WEIGHTED_MAGLEV backend service is associated with a health check that is not of type HTTP/HTTPS/HTTP2. *)
    | LARGE_DEPLOYMENT_WARNING
        (** When deploying a deployment with a exceedingly large number of resources *)
    | LIST_OVERHEAD_QUOTA_EXCEED
        (** Resource can't be retrieved due to list overhead quota exceed which captures the amount of resources filtered out by user-defined list filter. *)
    | MISSING_TYPE_DEPENDENCY  (** A resource depends on a missing type *)
    | NEXT_HOP_ADDRESS_NOT_ASSIGNED
        (** The route's nextHopIp address is not assigned to an instance on the network. *)
    | NEXT_HOP_CANNOT_IP_FORWARD
        (** The route's next hop instance cannot ip forward. *)
    | NEXT_HOP_INSTANCE_HAS_NO_IPV6_INTERFACE
        (** The route's nextHopInstance URL refers to an instance that does not have an ipv6 interface on the same network as the route. *)
    | NEXT_HOP_INSTANCE_NOT_FOUND
        (** The route's nextHopInstance URL refers to an instance that does not exist. *)
    | NEXT_HOP_INSTANCE_NOT_ON_NETWORK
        (** The route's nextHopInstance URL refers to an instance that is not on the same network as the route. *)
    | NEXT_HOP_NOT_RUNNING
        (** The route's next hop instance does not have a status of RUNNING. *)
    | NOT_CRITICAL_ERROR
        (** Error which is not critical. We decided to continue the process despite the mentioned error. *)
    | NO_RESULTS_ON_PAGE
        (** No results are present on a particular list page. *)
    | PARTIAL_SUCCESS
        (** Success is reported, but some results may be missing due to errors *)
    | QUOTA_INFO_UNAVAILABLE
        (** Quota information is not available to client requests (e.g: regions.list). *)
    | REQUIRED_TOS_AGREEMENT
        (** The user attempted to use a resource that requires a TOS they have not accepted. *)
    | RESOURCE_IN_USE_BY_OTHER_RESOURCE_WARNING
        (** Warning that a resource is in use. *)
    | RESOURCE_NOT_DELETED
        (** One or more of the resources set to auto-delete could not be deleted because they were in use. *)
    | SCHEMA_VALIDATION_IGNORED
        (** When a resource schema validation is ignored. *)
    | SINGLE_INSTANCE_PROPERTY_TEMPLATE
        (** Instance template used in instance group manager is valid as such, but its application does not make a lot of sense, because it allows only single instance in instance group. *)
    | UNDECLARED_PROPERTIES
        (** When undeclared properties in the schema are present *)
    | UNREACHABLE  (** A given scope cannot be reached. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [data] member of {!Gcloud_compute_v1.Security_policy_list_warning.t}.

@canonical Gcloud_compute_v1.Security_policy_list_warning_data_item *)
module Security_policy_list_warning_data_item : sig
  type t = {
    key : string option;
        (** \[Output Only\] A key that provides more detail on the warning being returned. For example, for warnings where there are no results in a list request for a particular zone, this key might be scope and the key value might be the zone name. Other examples might be a key indicating a deprecated resource and a suggested replacement, or a warning about invalid network settings (for example, if an instance attempts to perform IP forwarding but is not enabled for IP forwarding). *)
    value : string option;
        (** \[Output Only\] A warning data value corresponding to the key. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key:string -> ?value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] Informational warning message.

@canonical Gcloud_compute_v1.Security_policy_list_warning *)
module Security_policy_list_warning : sig
  type t = {
    code : Security_policy_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Security_policy_list_warning_data_item.t list option;
        [@ocaml.doc
          "\\[Output Only\\] Metadata about this warning in key: value format. \
           For example:\n\n\
           \"data\": \\[ \\{ \"key\": \"scope\", \"value\": \
           \"zones/us-east1-d\" \\}\\]"]
    message : string option;
        (** \[Output Only\] A human-readable description of the warning code. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?code:Security_policy_list_warning_code.t ->
    ?data:Security_policy_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Security_policy_list *)
module Security_policy_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Security_policy.t list option;
        (** A list of SecurityPolicy resources. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of resource. Alwayscompute#securityPolicyList for listsof securityPolicies Default: [compute#securityPolicyList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    warning : Security_policy_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Security_policy.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?warning:Security_policy_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
