(** Schemas (part 56): see {!Gcloud_compute_v1}. *)

(**/**)

module Health_check_reference = Schemas_57.Health_check_reference

(**/**)

(** Type of the [backendService] member of {!Gcloud_compute_v1.Health_status_for_network_endpoint.t}.

@canonical Gcloud_compute_v1.Backend_service_reference *)
module Backend_service_reference : sig
  type t = { backend_service : string option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?backend_service:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [forwardingRule] member of {!Gcloud_compute_v1.Health_status_for_network_endpoint.t}.

@canonical Gcloud_compute_v1.Forwarding_rule_reference *)
module Forwarding_rule_reference : sig
  type t = { forwarding_rule : string option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?forwarding_rule:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The network endpoint.

@canonical Gcloud_compute_v1.Network_endpoint *)
module Network_endpoint : sig
  type t = {
    annotations : string Gcloud_runtime.String_map.t option;
        (** Optional metadata defined as annotations on the network endpoint. *)
    client_destination_port : int option;
        (** Represents the port number to which PSC consumer sends packets.

Optional. Only valid for network endpoint groups created withGCE_VM_IP_PORTMAP endpoint type. *)
    fqdn : string option;
        (** Optional fully qualified domain name of network endpoint. This can only be specified when NetworkEndpointGroup.network_endpoint_type isNON_GCP_FQDN_PORT. *)
    instance : string option;
        (** The name or a URL of VM instance of this network endpoint. Optional, the field presence depends on the network endpoint type. The field is required for network endpoints of type GCE_VM_IP andGCE_VM_IP_PORT.

The instance must be in the same zone of network endpoint group (for zonal NEGs) or in the zone within the region of the NEG (for regional NEGs). If the ipAddress is specified, it must belongs to the VM instance.

The name must be 1-63 characters long, and comply withRFC1035 or be a valid URL pointing to an existing instance. *)
    ip_address : string option;
        (** Optional IPv4 address of network endpoint. The IP address must belong to a VM in Compute Engine (either the primary IP or as part of an aliased IP range). If the IP address is not specified, then the primary IP address for the VM instance in the network that the network endpoint group belongs to will be used.

This field is redundant and need not be set for network endpoints of typeGCE_VM_IP. If set, it must be set to the primary internal IP address of the attached VM instance that matches the subnetwork of the NEG. The primary internal IP address from any NIC of a multi-NIC VM instance can be added to a NEG as long as it matches the NEG subnetwork. *)
    ipv6_address : string option;
        (** Optional IPv6 address of network endpoint. *)
    port : int option;
        (** Optional port number of network endpoint. If not specified, the defaultPort for the network endpoint group will be used.

This field can not be set for network endpoints of typeGCE_VM_IP. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?annotations:string Gcloud_runtime.String_map.t ->
    ?client_destination_port:int ->
    ?fqdn:string ->
    ?instance:string ->
    ?ip_address:string ->
    ?ipv6_address:string ->
    ?port:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A full or valid partial URL to a health check service. For example, the following are valid URLs:

{ul
{- https://www.googleapis.com/compute/beta/projects/project-id/regions/us-west1/healthCheckServices/health-check-service}
{- projects/project-id/regions/us-west1/healthCheckServices/health-check-service}
{- regions/us-west1/healthCheckServices/health-check-service}}

@canonical Gcloud_compute_v1.Health_check_service_reference *)
module Health_check_service_reference : sig
  type t = { health_check_service : string option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?health_check_service:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Health state of the network endpoint determined based on the health checks configured.

@canonical Gcloud_compute_v1.Health_status_for_network_endpoint_health_state *)
module Health_status_for_network_endpoint_health_state : sig
  type t =
    | DRAINING  (** Endpoint is being drained. *)
    | HEALTHY  (** Endpoint is healthy. *)
    | UNHEALTHY  (** Endpoint is unhealthy. *)
    | UNKNOWN  (** Health status of the endpoint is unknown. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Health state of the ipv6 network endpoint determined based on the health checks configured.

@canonical Gcloud_compute_v1.Health_status_for_network_endpoint_ipv6_health_state *)
module Health_status_for_network_endpoint_ipv6_health_state : sig
  type t =
    | DRAINING  (** Endpoint is being drained. *)
    | HEALTHY  (** Endpoint is healthy. *)
    | UNHEALTHY  (** Endpoint is unhealthy. *)
    | UNKNOWN  (** Health status of the endpoint is unknown. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [healths] member of {!Gcloud_compute_v1.Network_endpoint_with_health_status.t}.

@canonical Gcloud_compute_v1.Health_status_for_network_endpoint *)
module Health_status_for_network_endpoint : sig
  type t = {
    backend_service : Backend_service_reference.t option;
        (** URL of the backend service associated with the health state of the network endpoint. *)
    forwarding_rule : Forwarding_rule_reference.t option;
        (** URL of the forwarding rule associated with the health state of the network endpoint. *)
    health_check : Health_check_reference.t option;
        (** URL of the health check associated with the health state of the network endpoint. *)
    health_check_service : Health_check_service_reference.t option;
        (** URL of the health check service associated with the health state of the network endpoint. *)
    health_state : Health_status_for_network_endpoint_health_state.t option;
        (** Health state of the network endpoint determined based on the health checks configured. *)
    ipv6_health_state :
      Health_status_for_network_endpoint_ipv6_health_state.t option;
        (** Health state of the ipv6 network endpoint determined based on the health checks configured. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?backend_service:Backend_service_reference.t ->
    ?forwarding_rule:Forwarding_rule_reference.t ->
    ?health_check:Health_check_reference.t ->
    ?health_check_service:Health_check_service_reference.t ->
    ?health_state:Health_status_for_network_endpoint_health_state.t ->
    ?ipv6_health_state:Health_status_for_network_endpoint_ipv6_health_state.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Configuration for an App Engine network endpoint group (NEG). The service is optional, may be provided explicitly or in the URL mask. The version is optional and can only be provided explicitly or in the URL mask when service is present.

Note: App Engine service must be in the same project and located in the same region as the Serverless NEG.

@canonical Gcloud_compute_v1.Network_endpoint_group_app_engine *)
module Network_endpoint_group_app_engine : sig
  type t = {
    service : string option;
        (** Optional serving service.

The service name is case-sensitive and must be 1-63 characters long.

Example value: default, my-service. *)
    url_mask : string option;
        [@ocaml.doc
          "An URL mask is one of the main components of the Cloud Function.\n\n\
           A template to parse service and version fields from a request URL. \
           URL mask allows for routing to multiple App Engine services without \
           having to create multiple Network Endpoint Groups and backend \
           services.\n\n\
           For example, the request URLsfoo1-dot-appname.appspot.com/v1 \
           andfoo1-dot-appname.appspot.com/v2 can be backed by the same \
           Serverless NEG with URL \
           mask<service>-dot-appname.appspot.com/<version>. The URL mask will \
           parse them to \\{ service = \"foo1\", version = \"v1\" \\} and \\{ \
           service = \"foo1\", version = \"v2\" \\} respectively."]
    version : string option;
        (** Optional serving version.

The version name is case-sensitive and must be 1-100 characters long.

Example value: v1, v2. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?service:string -> ?url_mask:string -> ?version:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Configuration for a Cloud Function network endpoint group (NEG). The function must be provided explicitly or in the URL mask.

Note: Cloud Function must be in the same project and located in the same region as the Serverless NEG.

@canonical Gcloud_compute_v1.Network_endpoint_group_cloud_function *)
module Network_endpoint_group_cloud_function : sig
  type t = {
    function_ : string option;
        (** A user-defined name of the Cloud Function.

The function name is case-sensitive and must be 1-63 characters long.

Example value: func1. *)
    url_mask : string option;
        [@ocaml.doc
          "An URL mask is one of the main components of the Cloud Function.\n\n\
           A template to parse function field from a request URL. URL mask \
           allows for routing to multiple Cloud Functions without having to \
           create multiple Network Endpoint Groups and backend services.\n\n\
           For example, request URLs mydomain.com/function1 \
           andmydomain.com/function2 can be backed by the same Serverless NEG \
           with URL mask /<function>. The URL mask will parse them to \\{ \
           function = \"function1\" \\} and\\{ function = \"function2\" \\} \
           respectively."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?function_:string -> ?url_mask:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Configuration for a Cloud Run network endpoint group (NEG). The service must be provided explicitly or in the URL mask. The tag is optional, may be provided explicitly or in the URL mask.

Note: Cloud Run service must be in the same project and located in the same region as the Serverless NEG.

@canonical Gcloud_compute_v1.Network_endpoint_group_cloud_run *)
module Network_endpoint_group_cloud_run : sig
  type t = {
    service : string option;
        [@ocaml.doc
          "Cloud Run service is the main resource of Cloud Run.\n\n\
           The service must be 1-63 characters long, and comply withRFC1035.\n\n\
           Example value: \"run-service\"."]
    tag : string option;
        [@ocaml.doc
          "Optional Cloud Run tag represents the \"named-revision\" to provide \
           additional fine-grained traffic routing information.\n\n\
           The tag must be 1-63 characters long, and comply withRFC1035.\n\n\
           Example value: \"revision-0010\"."]
    url_mask : string option;
        [@ocaml.doc
          "An URL mask is one of the main components of the Cloud Function.\n\n\
           A template to parse <service> and<tag> fields from a request URL. \
           URL mask allows for routing to multiple Run services without having \
           to create multiple network endpoint groups and backend services.\n\n\
           For example, request URLs foo1.domain.com/bar1 \
           andfoo1.domain.com/bar2 can be backed by the same Serverless \
           Network Endpoint Group (NEG) with URL \
           mask<tag>.domain.com/<service>. The URL mask will parse them to \\{ \
           service=\"bar1\", tag=\"foo1\" \\} and \\{ service=\"bar2\", \
           tag=\"foo2\" \\} respectively."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?service:string -> ?tag:string -> ?url_mask:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of network endpoints in this network endpoint group. Can be one ofGCE_VM_IP, GCE_VM_IP_PORT,NON_GCP_PRIVATE_IP_PORT, INTERNET_FQDN_PORT,INTERNET_IP_PORT, SERVERLESS,PRIVATE_SERVICE_CONNECT, GCE_VM_IP_PORTMAP.

@canonical Gcloud_compute_v1.Network_endpoint_group_network_endpoint_type *)
module Network_endpoint_group_network_endpoint_type : sig
  type t =
    | GCE_VM_IP  (** The network endpoint is represented by an IP address. *)
    | GCE_VM_IP_DEDICATED_BACKEND
        (** The network endpoint for targeting a specific network interface of a VM instance in configurations with multiple network interfaces on the same network. *)
    | GCE_VM_IP_PORT
        (** The network endpoint is represented by IP address and port pair. *)
    | GCE_VM_IP_PORTMAP
        (** The network endpoint is represented by an IP, Port and Client Destination Port. *)
    | INTERNET_FQDN_PORT
        (** The network endpoint is represented by fully qualified domain name and port. *)
    | INTERNET_IP_PORT
        (** The network endpoint is represented by an internet IP address and port. *)
    | NON_GCP_PRIVATE_IP_PORT
        (** The network endpoint is represented by an IP address and port. The endpoint belongs to a VM or pod running in a customer's on-premises. *)
    | PRIVATE_SERVICE_CONNECT
        (** The network endpoint is either public Google APIs or services exposed by other GCP Project with a Service Attachment. The connection is set up by private service connect *)
    | SERVERLESS
        (** The network endpoint is handled by specified serverless infrastructure. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. \[Output Only\] The connection status of the PSC Forwarding Rule.

@canonical Gcloud_compute_v1.Network_endpoint_group_psc_data_psc_connection_status *)
module Network_endpoint_group_psc_data_psc_connection_status : sig
  type t =
    | ACCEPTED  (** The connection has been accepted by the producer. *)
    | CLOSED
        (** The connection has been closed by the producer and will not serve traffic going forward. *)
    | NEEDS_ATTENTION
        (** The connection has been accepted by the producer, but the producer needs to take further action before the forwarding rule can serve traffic. *)
    | PENDING  (** The connection is pending acceptance by the producer. *)
    | REJECTED  (** The connection has been rejected by the producer. *)
    | STATUS_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** All data that is specifically relevant to only network endpoint groups of type PRIVATE_SERVICE_CONNECT.

@canonical Gcloud_compute_v1.Network_endpoint_group_psc_data *)
module Network_endpoint_group_psc_data : sig
  type t = {
    consumer_psc_address : string option;
        (** Output only. \[Output Only\] Address allocated from given subnetwork for PSC. This IP address acts as a VIP for a PSC NEG, allowing it to act as an endpoint in L7 PSC-XLB. *)
    producer_port : int option;
        (** The psc producer port is used to connect PSC NEG with specific port on the PSC Producer side; should only be used for the PRIVATE_SERVICE_CONNECT NEG type *)
    psc_connection_id : int64 option;
        (** Output only. \[Output Only\] The PSC connection id of the PSC Network Endpoint Group Consumer. *)
    psc_connection_status :
      Network_endpoint_group_psc_data_psc_connection_status.t option;
        (** Output only. \[Output Only\] The connection status of the PSC Forwarding Rule. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?consumer_psc_address:string ->
    ?producer_port:int ->
    ?psc_connection_id:int64 ->
    ?psc_connection_status:
      Network_endpoint_group_psc_data_psc_connection_status.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents a collection of network endpoints.

A network endpoint group (NEG) defines how a set of endpoints should be reached, whether they are reachable, and where they are located. For more information about using NEGs for different use cases, seeNetwork endpoint groups overview.

Note: Use the following APIs to manage network endpoint groups:

{ul
{- To manage NEGs with zonal scope (such as zonal NEGs, hybrid connectivity NEGs): zonal API}
{- To manage NEGs with regional scope (such as regional internet NEGs, serverless NEGs, Private Service Connect NEGs): regional API}
{- To manage NEGs with global scope (such as global internet NEGs):global API}}

@canonical Gcloud_compute_v1.Network_endpoint_group *)
module Network_endpoint_group : sig
  type t = {
    annotations : string Gcloud_runtime.String_map.t option;
        (** Optional. Metadata defined as annotations on the network endpoint group. *)
    app_engine : Network_endpoint_group_app_engine.t option;
        (** Optional. Only valid when networkEndpointType isSERVERLESS. Only one of cloudRun,appEngine or cloudFunction may be set. *)
    cloud_function : Network_endpoint_group_cloud_function.t option;
        (** Optional. Only valid when networkEndpointType isSERVERLESS. Only one of cloudRun,appEngine or cloudFunction may be set. *)
    cloud_run : Network_endpoint_group_cloud_run.t option;
        (** Optional. Only valid when networkEndpointType isSERVERLESS. Only one of cloudRun,appEngine or cloudFunction may be set. *)
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    default_port : int option;
        (** The default port used if the port number is not specified in the network endpoint.

Optional. If the network endpoint type is either GCE_VM_IP,SERVERLESS or PRIVATE_SERVICE_CONNECT, this field must not be specified. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#networkEndpointGroup for network endpoint group. Default: [compute#networkEndpointGroup]. *)
    name : string option;
        (** Name of the resource; provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. *)
    network : string option;
        (** The URL of the network to which all network endpoints in the NEG belong. For networkEndpointType GCE_VM_IP_PORT,GCE_VM_IP_PORTMAP or NON_GCP_PRIVATE_IP_PORT, if this field is not specified, a default network will be used. This field cannot be set for NEGs with networkEndpointType set toSERVERLESS or PRIVATE_SERVICE_CONNECT and for global NEGs. For all other network endpoint types, this field is required. *)
    network_endpoint_type :
      Network_endpoint_group_network_endpoint_type.t option;
        (** Type of network endpoints in this network endpoint group. Can be one ofGCE_VM_IP, GCE_VM_IP_PORT,NON_GCP_PRIVATE_IP_PORT, INTERNET_FQDN_PORT,INTERNET_IP_PORT, SERVERLESS,PRIVATE_SERVICE_CONNECT, GCE_VM_IP_PORTMAP. *)
    psc_data : Network_endpoint_group_psc_data.t option;
        (** Optional. Only valid when networkEndpointType isPRIVATE_SERVICE_CONNECT. *)
    psc_target_service : string option;
        (** The target service url used to set up private service connection to a Google API or a PSC Producer Service Attachment. An example value is: asia-northeast3-cloudkms.googleapis.com.

Optional. Only valid when networkEndpointType isPRIVATE_SERVICE_CONNECT. *)
    region : string option;
        (** Output only. \[Output Only\] The URL of theregion where the network endpoint group is located. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    size : int option;
        (** Output only. \[Output only\] Number of network endpoints in the network endpoint group. *)
    subnetwork : string option;
        (** Optional URL of the subnetwork to which all network endpoints in the NEG belong. *)
    zone : string option;
        (** Output only. \[Output Only\] The URL of thezone where the network endpoint group is located. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?annotations:string Gcloud_runtime.String_map.t ->
    ?app_engine:Network_endpoint_group_app_engine.t ->
    ?cloud_function:Network_endpoint_group_cloud_function.t ->
    ?cloud_run:Network_endpoint_group_cloud_run.t ->
    ?creation_timestamp:string ->
    ?default_port:int ->
    ?description:string ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?network:string ->
    ?network_endpoint_type:Network_endpoint_group_network_endpoint_type.t ->
    ?psc_data:Network_endpoint_group_psc_data.t ->
    ?psc_target_service:string ->
    ?region:string ->
    ?self_link:string ->
    ?size:int ->
    ?subnetwork:string ->
    ?zone:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Network_endpoint_group_list_warning_code *)
module Network_endpoint_group_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Network_endpoint_group_list_warning.t}.

@canonical Gcloud_compute_v1.Network_endpoint_group_list_warning_data_item *)
module Network_endpoint_group_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Network_endpoint_group_list_warning *)
module Network_endpoint_group_list_warning : sig
  type t = {
    code : Network_endpoint_group_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Network_endpoint_group_list_warning_data_item.t list option;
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
    ?code:Network_endpoint_group_list_warning_code.t ->
    ?data:Network_endpoint_group_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Network_endpoint_group_list *)
module Network_endpoint_group_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Network_endpoint_group.t list option;
        (** A list of NetworkEndpointGroup resources. *)
    kind : string option;
        (** Output only. \[Output Only\] The resource type, which is alwayscompute#networkEndpointGroupList for network endpoint group lists. Default: [compute#networkEndpointGroupList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Network_endpoint_group_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Network_endpoint_group.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Network_endpoint_group_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Network_endpoint_groups_list_network_endpoints.t}.

@canonical Gcloud_compute_v1.Network_endpoint_with_health_status *)
module Network_endpoint_with_health_status : sig
  type t = {
    healths : Health_status_for_network_endpoint.t list option;
        (** Output only. \[Output only\] The health status of network endpoint.

Optional. Displayed only if the network endpoint has centralized health checking configured. *)
    network_endpoint : Network_endpoint.t option;
        (** Output only. \[Output only\] The network endpoint. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?healths:Health_status_for_network_endpoint.t list ->
    ?network_endpoint:Network_endpoint.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Network_endpoint_groups_list_network_endpoints_warning_code *)
module Network_endpoint_groups_list_network_endpoints_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Network_endpoint_groups_list_network_endpoints_warning.t}.

@canonical Gcloud_compute_v1.Network_endpoint_groups_list_network_endpoints_warning_data_item *)
module Network_endpoint_groups_list_network_endpoints_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Network_endpoint_groups_list_network_endpoints_warning *)
module Network_endpoint_groups_list_network_endpoints_warning : sig
  type t = {
    code : Network_endpoint_groups_list_network_endpoints_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data :
      Network_endpoint_groups_list_network_endpoints_warning_data_item.t list
      option;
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
    ?code:Network_endpoint_groups_list_network_endpoints_warning_code.t ->
    ?data:
      Network_endpoint_groups_list_network_endpoints_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Network_endpoint_groups_list_network_endpoints *)
module Network_endpoint_groups_list_network_endpoints : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Network_endpoint_with_health_status.t list option;
        (** A list of NetworkEndpointWithHealthStatus resources. *)
    kind : string option;
        (** Output only. \[Output Only\] The resource type, which is alwayscompute#networkEndpointGroupsListNetworkEndpoints for the list of network endpoints in the specified network endpoint group. Default: [compute#networkEndpointGroupsListNetworkEndpoints]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    warning : Network_endpoint_groups_list_network_endpoints_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Network_endpoint_with_health_status.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?warning:Network_endpoint_groups_list_network_endpoints_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
