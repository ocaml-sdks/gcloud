(** Schemas (part 119): see {!Gcloud_compute_v1}. *)

(** The status of a connected endpoint to this network attachment.

@canonical Gcloud_compute_v1.Network_attachment_connected_endpoint_status *)
module Network_attachment_connected_endpoint_status : sig
  type t =
    | ACCEPTED
        (** The consumer allows traffic from the producer to reach its VPC. *)
    | CLOSED  (** The consumer network attachment no longer exists. *)
    | NEEDS_ATTENTION
        (** The consumer needs to take further action before traffic can be served. *)
    | PENDING
        (** The consumer neither allows nor prohibits traffic from the producer to reach its VPC. *)
    | REJECTED
        (** The consumer prohibits traffic from the producer to reach its VPC. *)
    | RESERVED
        (** There is no traffic flowing in this state, only the address is reserved. *)
    | STATUS_UNSPECIFIED
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** \[Output Only\] A connection connected to this network attachment.

@canonical Gcloud_compute_v1.Network_attachment_connected_endpoint *)
module Network_attachment_connected_endpoint : sig
  type t = {
    ip_address : string option;
        (** The IPv4 address assigned to the producer instance network interface. This value will be a range in case of Serverless. *)
    ipv6_address : string option;
        (** The IPv6 address assigned to the producer instance network interface. This is only assigned when the stack types of both the instance network interface and the consumer subnet are IPv4_IPv6. *)
    project_id_or_num : string option;
        (** The project id or number of the interface to which the IP was assigned. *)
    secondary_ip_cidr_ranges : string list option;
        (** Alias IP ranges from the same subnetwork. *)
    service_class_id : string option;
        (** The service class id of the producer service to which the IP was assigned. *)
    status : Network_attachment_connected_endpoint_status.t option;
        (** The status of a connected endpoint to this network attachment. *)
    subnetwork : string option;
        (** The subnetwork used to assign the IP to the producer instance network interface. *)
    subnetwork_cidr_range : string option;
        (** Output only. \[Output Only\] The CIDR range of the subnet from which the IPv4 internal IP was allocated from. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ip_address:string ->
    ?ipv6_address:string ->
    ?project_id_or_num:string ->
    ?secondary_ip_cidr_ranges:string list ->
    ?service_class_id:string ->
    ?status:Network_attachment_connected_endpoint_status.t ->
    ?subnetwork:string ->
    ?subnetwork_cidr_range:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [connectionPreference] member of {!Gcloud_compute_v1.Network_attachment.t}.

@canonical Gcloud_compute_v1.Network_attachment_connection_preference *)
module Network_attachment_connection_preference : sig
  type t =
    | ACCEPT_AUTOMATIC
    | ACCEPT_MANUAL
    | INVALID
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** NetworkAttachments A network attachment resource ...

@canonical Gcloud_compute_v1.Network_attachment *)
module Network_attachment : sig
  type t = {
    connection_endpoints : Network_attachment_connected_endpoint.t list option;
        (** Output only. \[Output Only\] An array of connections for all the producers connected to this network attachment. *)
    connection_preference : Network_attachment_connection_preference.t option;
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. Provide this property when you create the resource. *)
    fingerprint : string option;
        (** Fingerprint of this resource. A hash of the contents stored in this object. This field is used in optimistic locking. An up-to-date fingerprint must be provided in order to patch. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource type. The server generates this identifier. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Default: [compute#networkAttachment]. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    network : string option;
        (** Output only. \[Output Only\] The URL of the network which the Network Attachment belongs to. Practically it is inferred by fetching the network of the first subnetwork associated. Because it is required that all the subnetworks must be from the same network, it is assured that the Network Attachment belongs to the same network as all the subnetworks. *)
    producer_accept_lists : string list option;
        [@ocaml.doc
          "Projects or service class ids that are allowed to connect to this \
           network attachment. The project can be specified using its id or \
           number. Service class id can be specified as \
           \"serviceclasses/\\{service_class_id\\}\"."]
    producer_reject_lists : string list option;
        [@ocaml.doc
          "Projects or service class ids that are not allowed to connect to \
           this network attachment. The project can be specified using its id \
           or number. Service class id can be specified as \
           \"serviceclasses/\\{service_class_id\\}\"."]
    region : string option;
        (** Output only. \[Output Only\] URL of the region where the network attachment resides. This field applies only to the region resource. You must specify this field as part of the HTTP request URL. It is not settable as a field in the request body. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for the resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource's resource id. *)
    subnetworks : string list option;
        (** An array of URLs where each entry is the URL of a subnet provided by the service consumer to use for endpoints in the producers that connect to this network attachment. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?connection_endpoints:Network_attachment_connected_endpoint.t list ->
    ?connection_preference:Network_attachment_connection_preference.t ->
    ?creation_timestamp:string ->
    ?description:string ->
    ?fingerprint:string ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?network:string ->
    ?producer_accept_lists:string list ->
    ?producer_reject_lists:string list ->
    ?region:string ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?subnetworks:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Network_attachments_scoped_list_warning_code *)
module Network_attachments_scoped_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Network_attachments_scoped_list_warning.t}.

@canonical Gcloud_compute_v1.Network_attachments_scoped_list_warning_data_item *)
module Network_attachments_scoped_list_warning_data_item : sig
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

(** Informational warning which replaces the list of network attachments when the list is empty.

@canonical Gcloud_compute_v1.Network_attachments_scoped_list_warning *)
module Network_attachments_scoped_list_warning : sig
  type t = {
    code : Network_attachments_scoped_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Network_attachments_scoped_list_warning_data_item.t list option;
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
    ?code:Network_attachments_scoped_list_warning_code.t ->
    ?data:Network_attachments_scoped_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_compute_v1.Network_attachment_aggregated_list.t}.

@canonical Gcloud_compute_v1.Network_attachments_scoped_list *)
module Network_attachments_scoped_list : sig
  type t = {
    network_attachments : Network_attachment.t list option;
        (** A list of NetworkAttachments contained in this scope. *)
    warning : Network_attachments_scoped_list_warning.t option;
        (** Informational warning which replaces the list of network attachments when the list is empty. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?network_attachments:Network_attachment.t list ->
    ?warning:Network_attachments_scoped_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Network_attachment_aggregated_list_warning_code *)
module Network_attachment_aggregated_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Network_attachment_aggregated_list_warning.t}.

@canonical Gcloud_compute_v1.Network_attachment_aggregated_list_warning_data_item *)
module Network_attachment_aggregated_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Network_attachment_aggregated_list_warning *)
module Network_attachment_aggregated_list_warning : sig
  type t = {
    code : Network_attachment_aggregated_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Network_attachment_aggregated_list_warning_data_item.t list option;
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
    ?code:Network_attachment_aggregated_list_warning_code.t ->
    ?data:Network_attachment_aggregated_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of NetworkAttachmentsScopedList.

@canonical Gcloud_compute_v1.Network_attachment_aggregated_list *)
module Network_attachment_aggregated_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items :
      Network_attachments_scoped_list.t Gcloud_runtime.String_map.t option;
        (** A list of NetworkAttachmentsScopedList resources. *)
    kind : string option;
        (** Default: [compute#networkAttachmentAggregatedList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for this resource. *)
    warning : Network_attachment_aggregated_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Network_attachments_scoped_list.t Gcloud_runtime.String_map.t ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Network_attachment_aggregated_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Network_attachment_list_warning_code *)
module Network_attachment_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Network_attachment_list_warning.t}.

@canonical Gcloud_compute_v1.Network_attachment_list_warning_data_item *)
module Network_attachment_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Network_attachment_list_warning *)
module Network_attachment_list_warning : sig
  type t = {
    code : Network_attachment_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Network_attachment_list_warning_data_item.t list option;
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
    ?code:Network_attachment_list_warning_code.t ->
    ?data:Network_attachment_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_compute_v1.Network_attachment_list *)
module Network_attachment_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Network_attachment.t list option;
        (** A list of NetworkAttachment resources. *)
    kind : string option;  (** Default: [compute#networkAttachmentList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** \[Output Only\] Server-defined URL for this resource. *)
    warning : Network_attachment_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Network_attachment.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Network_attachment_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
