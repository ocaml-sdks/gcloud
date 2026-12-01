(** Schemas (part 173): see {!Gcloud_compute_v1}. *)

(** Type of the [domainStatus] member of {!Gcloud_compute_v1.Ssl_certificate_managed_ssl_certificate.t}.

@canonical Gcloud_compute_v1.Ssl_certificate_managed_ssl_certificate_domain_status_value *)
module Ssl_certificate_managed_ssl_certificate_domain_status_value : sig
  type t =
    | ACTIVE
        (** A managed certificate can be provisioned, no issues for this domain. *)
    | DOMAIN_STATUS_UNSPECIFIED
    | FAILED_CAA_CHECKING  (** Failed to check CAA records for the domain. *)
    | FAILED_CAA_FORBIDDEN
        (** Certificate issuance forbidden by an explicit CAA record for the domain. *)
    | FAILED_NOT_VISIBLE
        (** There seems to be problem with the user's DNS or load balancer configuration for this domain. *)
    | FAILED_RATE_LIMITED
        (** Reached rate-limit for certificates per top-level private domain. *)
    | PROVISIONING
        (** Certificate provisioning for this domain is under way. GCP will attempt to provision the first certificate. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output only\] Status of the managed certificate resource.

@canonical Gcloud_compute_v1.Ssl_certificate_managed_ssl_certificate_status *)
module Ssl_certificate_managed_ssl_certificate_status : sig
  type t =
    | ACTIVE
        (** The certificate management is working, and a certificate has been provisioned. *)
    | MANAGED_CERTIFICATE_STATUS_UNSPECIFIED
    | PROVISIONING
        (** The certificate management is working. GCP will attempt to provision the first certificate. *)
    | PROVISIONING_FAILED
        (** Certificate provisioning failed due to an issue with the DNS or load balancing configuration. For details of which domain failed, consult domain_status field. *)
    | PROVISIONING_FAILED_PERMANENTLY
        (** Certificate provisioning failed due to an issue with the DNS or load balancing configuration. It won't be retried. To try again delete and create a new managed SslCertificate resource. For details of which domain failed, consult domain_status field. *)
    | RENEWAL_FAILED
        (** Renewal of the certificate has failed due to an issue with the DNS or load balancing configuration. The existing cert is still serving; however, it will expire shortly. To provision a renewed certificate, delete and create a new managed SslCertificate resource. For details on which domain failed, consult domain_status field. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Configuration and status of a managed SSL certificate.

@canonical Gcloud_compute_v1.Ssl_certificate_managed_ssl_certificate *)
module Ssl_certificate_managed_ssl_certificate : sig
  type t = {
    domain_status :
      Ssl_certificate_managed_ssl_certificate_domain_status_value.t
      Gcloud_runtime.String_map.t
      option;
        (** Output only. \[Output only\] Detailed statuses of the domains specified for managed certificate resource. *)
    domains : string list option;
        (** The domains for which a managed SSL certificate will be generated. Each Google-managed SSL certificate supports up to the {{:/load-balancing/docs/quotas#ssl_certificates} maximum number of domains per Google-managed SSL certificate}. *)
    status : Ssl_certificate_managed_ssl_certificate_status.t option;
        (** Output only. \[Output only\] Status of the managed certificate resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?domain_status:
      Ssl_certificate_managed_ssl_certificate_domain_status_value.t
      Gcloud_runtime.String_map.t ->
    ?domains:string list ->
    ?status:Ssl_certificate_managed_ssl_certificate_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Configuration and status of a self-managed SSL certificate.

@canonical Gcloud_compute_v1.Ssl_certificate_self_managed_ssl_certificate *)
module Ssl_certificate_self_managed_ssl_certificate : sig
  type t = {
    certificate : string option;
        (** A local certificate file. The certificate must be in PEM format. The certificate chain must be no greater than 5 certs long. The chain must include at least one intermediate cert. *)
    private_key : string option;
        (** A write-only private key in PEM format. Only insert requests will include this field. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?certificate:string -> ?private_key:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

module Ssl_certificate_type : sig
  type t =
    | MANAGED  (** Google-managed SSLCertificate. *)
    | SELF_MANAGED  (** Certificate uploaded by user. *)
    | TYPE_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "(Optional) Specifies the type of SSL certificate, either \"SELF_MANAGED\" \
   or \"MANAGED\". If not specified, the certificate is self-managed and the \
   fieldscertificate and private_key are used.\n\n\
   @canonical Gcloud_compute_v1.Ssl_certificate_type"]

(** Represents an SSL certificate resource.

Google Compute Engine has two SSL certificate resources:

{ul
{- {{:/compute/docs/reference/rest/v1/sslCertificates} Global}}
{- {{:/compute/docs/reference/rest/v1/regionSslCertificates} Regional}}}

The global SSL certificates (sslCertificates) are used by:

{ul
{- Global external Application Load Balancers}
{- Classic Application Load Balancers}
{- Proxy Network Load Balancers (with target SSL proxies)}}

The regional SSL certificates (regionSslCertificates) are used by:

{ul
{- Regional external Application Load Balancers}
{- Regional internal Application Load Balancers}}

Optionally, certificate file contents that you upload can contain a set of up to five PEM-encoded certificates. The API call creates an object (sslCertificate) that holds this data. You can use SSL keys and certificates to secure connections to a load balancer. For more information, read Creating and using SSL certificates,SSL certificates quotas and limits, and Troubleshooting SSL certificates.

@canonical Gcloud_compute_v1.Ssl_certificate *)
module Ssl_certificate : sig
  type t = {
    certificate : string option;
        (** A value read into memory from a certificate file. The certificate file must be in PEM format. The certificate chain must be no greater than 5 certs long. The chain must include at least one intermediate cert. *)
    creation_timestamp : string option;
        (** \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    expire_time : string option;
        (** Output only. \[Output Only\] Expire time of the certificate. RFC3339 *)
    id : int64 option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#sslCertificate for SSL certificates. Default: [compute#sslCertificate]. *)
    managed : Ssl_certificate_managed_ssl_certificate.t option;
        (** Configuration and status of a managed SSL certificate. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    private_key : string option;
        (** A value read into memory from a write-only private key file. The private key file must be in PEM format. For security, only insert requests include this field. *)
    region : string option;
        (** Output only. \[Output Only\] URL of the region where the regional SSL Certificate resides. This field is not applicable to global SSL Certificate. *)
    self_link : string option;
        (** \[Output only\] Server-defined URL for the resource. *)
    self_managed : Ssl_certificate_self_managed_ssl_certificate.t option;
        (** Configuration and status of a self-managed SSL certificate. *)
    subject_alternative_names : string list option;
        (** Output only. \[Output Only\] Domains associated with the certificate via Subject Alternative Name. *)
    type_ : Ssl_certificate_type.t option;
        [@ocaml.doc
          "(Optional) Specifies the type of SSL certificate, either \
           \"SELF_MANAGED\" or \"MANAGED\". If not specified, the certificate \
           is self-managed and the fieldscertificate and private_key are used."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?certificate:string ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?expire_time:string ->
    ?id:int64 ->
    ?kind:string ->
    ?managed:Ssl_certificate_managed_ssl_certificate.t ->
    ?name:string ->
    ?private_key:string ->
    ?region:string ->
    ?self_link:string ->
    ?self_managed:Ssl_certificate_self_managed_ssl_certificate.t ->
    ?subject_alternative_names:string list ->
    ?type_:Ssl_certificate_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Ssl_certificate_list_warning_code *)
module Ssl_certificate_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Ssl_certificate_list_warning.t}.

@canonical Gcloud_compute_v1.Ssl_certificate_list_warning_data_item *)
module Ssl_certificate_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Ssl_certificate_list_warning *)
module Ssl_certificate_list_warning : sig
  type t = {
    code : Ssl_certificate_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Ssl_certificate_list_warning_data_item.t list option;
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
    ?code:Ssl_certificate_list_warning_code.t ->
    ?data:Ssl_certificate_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of SslCertificate resources.

@canonical Gcloud_compute_v1.Ssl_certificate_list *)
module Ssl_certificate_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Ssl_certificate.t list option;
        (** A list of SslCertificate resources. *)
    kind : string option;
        (** Output only. Type of resource. Default: [compute#sslCertificateList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Ssl_certificate_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Ssl_certificate.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Ssl_certificate_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
