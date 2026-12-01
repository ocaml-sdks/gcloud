(** Schemas (part 184): see {!Gcloud_compute_v1}. *)

(**/**)

module Deprecation_status = Schemas_3.Deprecation_status

(**/**)

(** Represents a time zone from the {{:https://www.iana.org/time-zones} IANA Time Zone Database}.

@canonical Gcloud_compute_v1.Time_zone *)
module Time_zone : sig
  type t = {
    id : string option;
        [@ocaml.doc
          "IANA Time Zone Database time zone. For example \"America/New_York\"."]
    version : string option;
        [@ocaml.doc
          "Optional. IANA Time Zone Database version number. For example \
           \"2019a\"."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?id:string -> ?version:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Represents civil time (or occasionally physical time).

This type can represent a civil time in one of a few possible ways:

{ul
{- When utc_offset is set and time_zone is unset: a civil time on a calendar day with a particular offset from UTC.}
{- When time_zone is set and utc_offset is unset: a civil time on a calendar day in a particular time zone.}
{- When neither time_zone nor utc_offset is set: a civil time on a calendar day in local time.}}

The date is relative to the Proleptic Gregorian Calendar.

If year, month, or day are 0, the DateTime is considered not to have a specific year, month, or day respectively.

This type may also be used to represent a physical time if all the date and time fields are set and either case of the [time_offset] oneof is set. Consider using [Timestamp] message for physical time instead. If your use case also would like to store the user's timezone, that can be done in another field.

This type is more flexible than some applications may want. Make sure to document and validate your application's limitations.

@canonical Gcloud_compute_v1.Date_time *)
module Date_time : sig
  type t = {
    day : int option;
        (** Optional. Day of month. Must be from 1 to 31 and valid for the year and month, or 0 if specifying a datetime without a day. *)
    hours : int option;
        [@ocaml.doc
          "Optional. Hours of day in 24 hour format. Should be from 0 to 23, \
           defaults to 0 (midnight). An API may choose to allow the value \
           \"24:00:00\" for scenarios like business closing time."]
    minutes : int option;
        (** Optional. Minutes of hour of day. Must be from 0 to 59, defaults to 0. *)
    month : int option;
        (** Optional. Month of year. Must be from 1 to 12, or 0 if specifying a datetime without a month. *)
    nanos : int option;
        (** Optional. Fractions of seconds in nanoseconds. Must be from 0 to 999,999,999, defaults to 0. *)
    seconds : int option;
        (** Optional. Seconds of minutes of the time. Must normally be from 0 to 59, defaults to 0. An API may allow the value 60 if it allows leap-seconds. *)
    time_zone : Time_zone.t option;  (** Time zone. *)
    utc_offset : string option;
        (** UTC offset. Must be whole seconds, between -18 hours and +18 hours. For example, a UTC offset of -4:00 would be represented as \{ seconds: -14400 \}. *)
    year : int option;
        (** Optional. Year of date. Must be from 1 to 9999, or 0 if specifying a datetime without a year. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?day:int ->
    ?hours:int ->
    ?minutes:int ->
    ?month:int ->
    ?nanos:int ->
    ?seconds:int ->
    ?time_zone:Time_zone.t ->
    ?utc_offset:string ->
    ?year:int ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The maintenance type in which the zone is during the given window.

@canonical Gcloud_compute_v1.Periodic_partial_maintenance_schedule_sub_type *)
module Periodic_partial_maintenance_schedule_sub_type : sig
  type t =
    | MAINTENANCE_SUBTYPE_UNSPECIFIED  (** Default value. *)
    | MAINTENANCE_TYPE_CUSTOMER_MAINTENANCE
        (** A dedicated window for customers to perform their own maintenance. This often runs concurrently with a DISRUPTIVE_UPGRADE. *)
    | MAINTENANCE_TYPE_DISRUPTIVE_UPGRADE
        (** For disruptive updates, including host machine kernel or firmware upgrades. *)
    | MAINTENANCE_TYPE_STABLE
        (** A post-maintenance window for customers to conduct final testing and performance validation before resuming full business operations. *)
    | MAINTENANCE_TYPE_TRANSITION
        (** For preliminary, non-disruptive tasks such as key rotations. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [type] member of {!Gcloud_compute_v1.Periodic_partial_maintenance_schedule.t}.

@canonical Gcloud_compute_v1.Periodic_partial_maintenance_schedule_type *)
module Periodic_partial_maintenance_schedule_type : sig
  type t =
    | MAINTENANCE_TYPE_UNSPECIFIED  (** Default value. *)
    | PRIVATE_ZONE_MAINTENANCE
        (** The zone is in a private maintenance window. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The periodic partial maintenance schedule includes 52 weeks worth of maintenance windows. LINT.IfChange(PeriodicPartialMaintenanceSchedule)

@canonical Gcloud_compute_v1.Periodic_partial_maintenance_schedule *)
module Periodic_partial_maintenance_schedule : sig
  type t = {
    sub_type : Periodic_partial_maintenance_schedule_sub_type.t option;
        (** The maintenance type in which the zone is during the given window. *)
    target_resource : string option;
        [@ocaml.doc
          "The target resource that the maintenance window is for. For \
           example, \"projects/my-project/zones/us-central1-a\"."]
    type_ : Periodic_partial_maintenance_schedule_type.t option;
    window_end_time : Date_time.t option;
        (** The end civil timestamp of the window (not inclusive). This contains a time zone. *)
    window_start_time : Date_time.t option;
        (** The start civil timestamp of the window. This contains a time zone. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?sub_type:Periodic_partial_maintenance_schedule_sub_type.t ->
    ?target_resource:string ->
    ?type_:Periodic_partial_maintenance_schedule_type.t ->
    ?window_end_time:Date_time.t ->
    ?window_start_time:Date_time.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [resourceStatus] member of {!Gcloud_compute_v1.Zone.t}.

@canonical Gcloud_compute_v1.Zone_resource_status *)
module Zone_resource_status : sig
  type t = {
    upcoming_maintenances : Periodic_partial_maintenance_schedule.t list option;
        (** Output only. \[Output Only\] The upcoming maintenance schedule. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?upcoming_maintenances:Periodic_partial_maintenance_schedule.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] Status of the zone, either UP orDOWN.

@canonical Gcloud_compute_v1.Zone_status *)
module Zone_status : sig
  type t =
    | DOWN
    | UP
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a Zone resource.

A zone is a deployment area. These deployment areas are subsets of a region. For example the zone us-east1-b is located in theus-east1 region. For more information, readRegions and Zones.

@canonical Gcloud_compute_v1.Zone *)
module Zone : sig
  type t = {
    available_cpu_platforms : string list option;
        (** \[Output Only\] Available cpu/platform selections for the zone. *)
    creation_timestamp : string option;
        (** \[Output Only\] Creation timestamp inRFC3339 text format. *)
    deprecated : Deprecation_status.t option;
        (** \[Output Only\] The deprecation status associated with this zone. *)
    description : string option;
        (** \[Output Only\] Textual description of the resource. *)
    id : int64 option;
        (** \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Always compute#zone for zones. Default: [compute#zone]. *)
    name : string option;  (** \[Output Only\] Name of the resource. *)
    region : string option;
        (** \[Output Only\] Full URL reference to the region which hosts the zone. *)
    resource_status : Zone_resource_status.t option;
    self_link : string option;
        (** \[Output Only\] Server-defined URL for the resource. *)
    status : Zone_status.t option;
        (** \[Output Only\] Status of the zone, either UP orDOWN. *)
    supports_pzs : bool option;
        (** Output only. \[Output Only\] Reserved for future use. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?available_cpu_platforms:string list ->
    ?creation_timestamp:string ->
    ?deprecated:Deprecation_status.t ->
    ?description:string ->
    ?id:int64 ->
    ?kind:string ->
    ?name:string ->
    ?region:string ->
    ?resource_status:Zone_resource_status.t ->
    ?self_link:string ->
    ?status:Zone_status.t ->
    ?supports_pzs:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response.

@canonical Gcloud_compute_v1.Zone_list_warning_code *)
module Zone_list_warning_code : sig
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

(** Type of the [data] member of {!Gcloud_compute_v1.Zone_list_warning.t}.

@canonical Gcloud_compute_v1.Zone_list_warning_data_item *)
module Zone_list_warning_data_item : sig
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

@canonical Gcloud_compute_v1.Zone_list_warning *)
module Zone_list_warning : sig
  type t = {
    code : Zone_list_warning_code.t option;
        (** \[Output Only\] A warning code, if applicable. For example, Compute Engine returns NO_RESULTS_ON_PAGE if there are no results in the response. *)
    data : Zone_list_warning_data_item.t list option;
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
    ?code:Zone_list_warning_code.t ->
    ?data:Zone_list_warning_data_item.t list ->
    ?message:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Contains a list of zone resources.

@canonical Gcloud_compute_v1.Zone_list *)
module Zone_list : sig
  type t = {
    id : string option;
        (** \[Output Only\] Unique identifier for the resource; defined by the server. *)
    items : Zone.t list option;  (** A list of Zone resources. *)
    kind : string option;
        (** Output only. Type of resource. Default: [compute#zoneList]. *)
    next_page_token : string option;
        (** \[Output Only\] This token allows you to get the next page of results for list requests. If the number of results is larger thanmaxResults, use the nextPageToken as a value for the query parameter pageToken in the next list request. Subsequent list requests will have their own nextPageToken to continue paging through the results. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource. *)
    warning : Zone_list_warning.t option;
        (** \[Output Only\] Informational warning message. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?id:string ->
    ?items:Zone.t list ->
    ?kind:string ->
    ?next_page_token:string ->
    ?self_link:string ->
    ?warning:Zone_list_warning.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
