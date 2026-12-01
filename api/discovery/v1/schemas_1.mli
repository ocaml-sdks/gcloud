(** Schemas (part 1): see {!Gcloud_discovery_v1}. *)

(** Links to 16x16 and 32x32 icons representing the API.

@canonical Gcloud_discovery_v1.Directory_list_items_item_icons *)
module Directory_list_items_item_icons : sig
  type t = {
    x16 : string option;  (** The URL of the 16x16 icon. *)
    x32 : string option;  (** The URL of the 32x32 icon. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?x16:string -> ?x32:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [items] member of {!Gcloud_discovery_v1.Directory_list.t}.

@canonical Gcloud_discovery_v1.Directory_list_items_item *)
module Directory_list_items_item : sig
  type t = {
    description : string option;  (** The description of this API. *)
    discovery_link : string option;  (** A link to the discovery document. *)
    discovery_rest_url : string option;
        (** The URL for the discovery REST document. *)
    documentation_link : string option;
        (** A link to human readable documentation for the API. *)
    icons : Directory_list_items_item_icons.t option;
        (** Links to 16x16 and 32x32 icons representing the API. *)
    id : string option;  (** The id of this API. *)
    kind : string option;
        (** The kind for this response. Default: [discovery#directoryItem]. *)
    labels : string list option;
        (** Labels for the status of this API, such as labs or deprecated. *)
    name : string option;  (** The name of the API. *)
    preferred : bool option;
        (** True if this version is the preferred version to use. *)
    title : string option;  (** The title of this API. *)
    version : string option;  (** The version of the API. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?discovery_link:string ->
    ?discovery_rest_url:string ->
    ?documentation_link:string ->
    ?icons:Directory_list_items_item_icons.t ->
    ?id:string ->
    ?kind:string ->
    ?labels:string list ->
    ?name:string ->
    ?preferred:bool ->
    ?title:string ->
    ?version:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_discovery_v1.Directory_list *)
module Directory_list : sig
  type t = {
    discovery_version : string option;
        (** Indicate the version of the Discovery API used to generate this doc. Default: [v1]. *)
    items : Directory_list_items_item.t list option;
        (** The individual directory entries. One entry per api/version pair. *)
    kind : string option;
        (** The kind for this response. Default: [discovery#directoryList]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?discovery_version:string ->
    ?items:Directory_list_items_item.t list ->
    ?kind:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Additional information about this property.

@canonical Gcloud_discovery_v1.Json_schema_annotations *)
module Json_schema_annotations : sig
  type t = {
    required : string list option;
        (** A list of methods for which this property is required on requests. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?required:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [map] member of {!Gcloud_discovery_v1.Json_schema_variant.t}.

@canonical Gcloud_discovery_v1.Json_schema_variant_map_item *)
module Json_schema_variant_map_item : sig
  type t = { ref : string option; type_value : string option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ref:string -> ?type_value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** In a variant data type, the value of one property is used to determine how to interpret the entire entity. Its value must exist in a map of descriminant values to schema names.

@canonical Gcloud_discovery_v1.Json_schema_variant *)
module Json_schema_variant : sig
  type t = {
    discriminant : string option;
        (** The name of the type discriminant property. *)
    map : Json_schema_variant_map_item.t list option;
        (** The map of discriminant value to schema to use for parsing.. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?discriminant:string ->
    ?map:Json_schema_variant_map_item.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [parameters] member of {!Gcloud_discovery_v1.Rest_method.t}.

@canonical Gcloud_discovery_v1.Json_schema *)
module Json_schema : sig
  type t = {
    ref : string option;
        [@ocaml.doc
          "A reference to another schema. The value of this property is the \
           \"id\" of another schema."]
    additional_properties : t option;
        (** If this is a schema for an object, this property is the schema for any additional properties with dynamic keys on this object. *)
    annotations : Json_schema_annotations.t option;
        (** Additional information about this property. *)
    default : string option;
        (** The default value of this property (if one exists). *)
    deprecated : bool option;  (** Whether the parameter is deprecated. *)
    description : string option;  (** A description of this object. *)
    enum : string list option;
        (** Values this parameter may take (if it is an enum). *)
    enum_deprecated : bool list option;
        [@ocaml.doc
          "The deprecation status for the enums. Each position maps to the \
           corresponding value in the \"enum\" array."]
    enum_descriptions : string list option;
        [@ocaml.doc
          "The descriptions for the enums. Each position maps to the \
           corresponding value in the \"enum\" array."]
    format : string option;
        (** An additional regular expression or key that helps constrain the value. For more details see: http://tools.ietf.org/html/draft-zyp-json-schema-03#section-5.23 *)
    id : string option;  (** Unique identifier for this schema. *)
    items : t option;
        (** If this is a schema for an array, this property is the schema for each element in the array. *)
    location : string option;
        (** Whether this parameter goes in the query or the path for REST requests. *)
    maximum : string option;  (** The maximum value of this parameter. *)
    minimum : string option;  (** The minimum value of this parameter. *)
    pattern : string option;
        (** The regular expression this parameter must conform to. Uses Java 6 regex format: http://docs.oracle.com/javase/6/docs/api/java/util/regex/Pattern.html *)
    properties : t Gcloud_runtime.String_map.t option;
        (** If this is a schema for an object, list the schema for each property of this object. *)
    read_only : bool option;
        (** The value is read-only, generated by the service. The value cannot be modified by the client. If the value is included in a POST, PUT, or PATCH request, it is ignored by the service. *)
    repeated : bool option;
        (** Whether this parameter may appear multiple times. *)
    required : bool option;  (** Whether the parameter is required. *)
    type_ : string option;
        (** The value type for this schema. A list of values can be found here: http://tools.ietf.org/html/draft-zyp-json-schema-03#section-5.1 *)
    variant : Json_schema_variant.t option;
        (** In a variant data type, the value of one property is used to determine how to interpret the entire entity. Its value must exist in a map of descriminant values to schema names. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ref:string ->
    ?additional_properties:t ->
    ?annotations:Json_schema_annotations.t ->
    ?default:string ->
    ?deprecated:bool ->
    ?description:string ->
    ?enum:string list ->
    ?enum_deprecated:bool list ->
    ?enum_descriptions:string list ->
    ?format:string ->
    ?id:string ->
    ?items:t ->
    ?location:string ->
    ?maximum:string ->
    ?minimum:string ->
    ?pattern:string ->
    ?properties:t Gcloud_runtime.String_map.t ->
    ?read_only:bool ->
    ?repeated:bool ->
    ?required:bool ->
    ?type_:string ->
    ?variant:Json_schema_variant.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The scope value.

@canonical Gcloud_discovery_v1.Rest_description_auth_oauth2_scopes_value *)
module Rest_description_auth_oauth2_scopes_value : sig
  type t = { description : string option  (** Description of scope. *) }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?description:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** OAuth 2.0 authentication information.

@canonical Gcloud_discovery_v1.Rest_description_auth_oauth2 *)
module Rest_description_auth_oauth2 : sig
  type t = {
    scopes :
      Rest_description_auth_oauth2_scopes_value.t Gcloud_runtime.String_map.t
      option;
        (** Available OAuth 2.0 scopes. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?scopes:
      Rest_description_auth_oauth2_scopes_value.t Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Authentication information.

@canonical Gcloud_discovery_v1.Rest_description_auth *)
module Rest_description_auth : sig
  type t = {
    oauth2 : Rest_description_auth_oauth2.t option;
        (** OAuth 2.0 authentication information. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?oauth2:Rest_description_auth_oauth2.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A single endpoint object

@canonical Gcloud_discovery_v1.Rest_description_endpoints_item *)
module Rest_description_endpoints_item : sig
  type t = {
    deprecated : bool option;  (** Whether this endpoint is deprecated *)
    description : string option;
        (** A string describing the host designated by the URL *)
    endpoint_url : string option;  (** The URL of the endpoint target host *)
    location : string option;  (** The location of the endpoint *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?deprecated:bool ->
    ?description:string ->
    ?endpoint_url:string ->
    ?location:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Links to 16x16 and 32x32 icons representing the API.

@canonical Gcloud_discovery_v1.Rest_description_icons *)
module Rest_description_icons : sig
  type t = {
    x16 : string option;  (** The URL of the 16x16 icon. *)
    x32 : string option;  (** The URL of the 32x32 icon. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?x16:string -> ?x32:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Supports the Resumable Media Upload protocol.

@canonical Gcloud_discovery_v1.Rest_method_media_upload_protocols_resumable *)
module Rest_method_media_upload_protocols_resumable : sig
  type t = {
    multipart : bool option;
        (** True if this endpoint supports uploading multipart media. Default: [true]. *)
    path : string option;
        (** The URI path to be used for upload. Should be used in conjunction with the basePath property at the api-level. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?multipart:bool -> ?path:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Supports uploading as a single HTTP request.

@canonical Gcloud_discovery_v1.Rest_method_media_upload_protocols_simple *)
module Rest_method_media_upload_protocols_simple : sig
  type t = {
    multipart : bool option;
        (** True if this endpoint supports upload multipart media. Default: [true]. *)
    path : string option;
        (** The URI path to be used for upload. Should be used in conjunction with the basePath property at the api-level. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?multipart:bool -> ?path:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Supported upload protocols.

@canonical Gcloud_discovery_v1.Rest_method_media_upload_protocols *)
module Rest_method_media_upload_protocols : sig
  type t = {
    resumable : Rest_method_media_upload_protocols_resumable.t option;
        (** Supports the Resumable Media Upload protocol. *)
    simple : Rest_method_media_upload_protocols_simple.t option;
        (** Supports uploading as a single HTTP request. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?resumable:Rest_method_media_upload_protocols_resumable.t ->
    ?simple:Rest_method_media_upload_protocols_simple.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Media upload parameters.

@canonical Gcloud_discovery_v1.Rest_method_media_upload *)
module Rest_method_media_upload : sig
  type t = {
    accept : string list option;
        (** MIME Media Ranges for acceptable media uploads to this method. *)
    max_size : string option;
        [@ocaml.doc
          "Maximum size of a media upload, such as \"1MB\", \"2GB\" or \"3TB\"."]
    protocols : Rest_method_media_upload_protocols.t option;
        (** Supported upload protocols. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accept:string list ->
    ?max_size:string ->
    ?protocols:Rest_method_media_upload_protocols.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The schema for the request.

@canonical Gcloud_discovery_v1.Rest_method_request *)
module Rest_method_request : sig
  type t = {
    ref : string option;  (** Schema ID for the request schema. *)
    parameter_name : string option;  (** parameter name. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ref:string -> ?parameter_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** The schema for the response.

@canonical Gcloud_discovery_v1.Rest_method_response *)
module Rest_method_response : sig
  type t = { ref : string option  (** Schema ID for the response schema. *) }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?ref:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [methods] member of {!Gcloud_discovery_v1.Rest_resource.t}.

@canonical Gcloud_discovery_v1.Rest_method *)
module Rest_method : sig
  type t = {
    api_version : string option;
        (** The API Version of this method, as passed in via the [X-Goog-Api-Version] header or [$apiVersion] query parameter. *)
    deprecated : bool option;  (** Whether this method is deprecated. *)
    description : string option;  (** Description of this method. *)
    etag_required : bool option;
        (** Whether this method requires an ETag to be specified. The ETag is sent as an HTTP If-Match or If-None-Match header. *)
    flat_path : string option;
        (** The URI path of this REST method in (RFC 6570) format without level 2 features (\{+var\}). Supplementary to the path property. *)
    http_method : string option;  (** HTTP method used by this method. *)
    id : string option;
        (** A unique ID for this method. This property can be used to match methods between different versions of Discovery. *)
    media_upload : Rest_method_media_upload.t option;
        (** Media upload parameters. *)
    parameter_order : string list option;
        [@ocaml.doc
          "Ordered list of required parameters, serves as a hint to clients on \
           how to structure their method signatures. The array is ordered such \
           that the \"most-significant\" parameter appears first."]
    parameters : Json_schema.t Gcloud_runtime.String_map.t option;
        (** Details for all parameters in this method. *)
    path : string option;
        (** The URI path of this REST method. Should be used in conjunction with the basePath property at the api-level. *)
    request : Rest_method_request.t option;  (** The schema for the request. *)
    response : Rest_method_response.t option;
        (** The schema for the response. *)
    scopes : string list option;
        (** OAuth 2.0 scopes applicable to this method. *)
    supports_media_download : bool option;
        (** Whether this method supports media downloads. *)
    supports_media_upload : bool option;
        (** Whether this method supports media uploads. *)
    supports_subscription : bool option;
        (** Whether this method supports subscriptions. *)
    use_media_download_service : bool option;
        [@ocaml.doc
          "Indicates that downloads from this method should use the download \
           service URL (i.e. \"/download\"). Only applies if the method \
           supports media download."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?api_version:string ->
    ?deprecated:bool ->
    ?description:string ->
    ?etag_required:bool ->
    ?flat_path:string ->
    ?http_method:string ->
    ?id:string ->
    ?media_upload:Rest_method_media_upload.t ->
    ?parameter_order:string list ->
    ?parameters:Json_schema.t Gcloud_runtime.String_map.t ->
    ?path:string ->
    ?request:Rest_method_request.t ->
    ?response:Rest_method_response.t ->
    ?scopes:string list ->
    ?supports_media_download:bool ->
    ?supports_media_upload:bool ->
    ?supports_subscription:bool ->
    ?use_media_download_service:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [resources] member of {!Gcloud_discovery_v1.Rest_description.t}.

@canonical Gcloud_discovery_v1.Rest_resource *)
module Rest_resource : sig
  type t = {
    deprecated : bool option;  (** Whether this resource is deprecated. *)
    methods : Rest_method.t Gcloud_runtime.String_map.t option;
        (** Methods on this resource. *)
    resources : t Gcloud_runtime.String_map.t option;
        (** Sub-resources on this resource. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?deprecated:bool ->
    ?methods:Rest_method.t Gcloud_runtime.String_map.t ->
    ?resources:t Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** @canonical Gcloud_discovery_v1.Rest_description *)
module Rest_description : sig
  type t = {
    auth : Rest_description_auth.t option;  (** Authentication information. *)
    base_path : string option;
        (** \[DEPRECATED\] The base path for REST requests. *)
    base_url : string option;
        (** \[DEPRECATED\] The base URL for REST requests. *)
    batch_path : string option;  (** The path for REST batch requests. *)
    canonical_name : string option;
        (** Indicates how the API name should be capitalized and split into various parts. Useful for generating pretty class names. *)
    description : string option;  (** The description of this API. *)
    discovery_version : string option;
        (** Indicate the version of the Discovery API used to generate this doc. Default: [v1]. *)
    documentation_link : string option;
        (** A link to human readable documentation for the API. *)
    endpoints : Rest_description_endpoints_item.t list option;
        (** A list of location-based endpoint objects for this API. Each object contains the endpoint URL, location, description and deprecation status. *)
    etag : string option;  (** The ETag for this response. *)
    exponential_backoff_default : bool option;
        (** Enable exponential backoff for suitable methods in the generated clients. *)
    features : string list option;
        (** A list of supported features for this API. *)
    icons : Rest_description_icons.t option;
        (** Links to 16x16 and 32x32 icons representing the API. *)
    id : string option;  (** The ID of this API. *)
    kind : string option;
        (** The kind for this response. Default: [discovery#restDescription]. *)
    labels : string list option;
        (** Labels for the status of this API, such as labs or deprecated. *)
    methods : Rest_method.t Gcloud_runtime.String_map.t option;
        (** API-level methods for this API. *)
    name : string option;  (** The name of this API. *)
    owner_domain : string option;
        (** The domain of the owner of this API. Together with the ownerName and a packagePath values, this can be used to generate a library for this API which would have a unique fully qualified name. *)
    owner_name : string option;
        (** The name of the owner of this API. See ownerDomain. *)
    package_path : string option;
        (** The package of the owner of this API. See ownerDomain. *)
    parameters : Json_schema.t Gcloud_runtime.String_map.t option;
        (** Common parameters that apply across all apis. *)
    protocol : string option;
        (** The protocol described by this document. Default: [rest]. *)
    resources : Rest_resource.t Gcloud_runtime.String_map.t option;
        (** The resources in this API. *)
    revision : string option;  (** The version of this API. *)
    root_url : string option;
        (** The root URL under which all API services live. *)
    schemas : Json_schema.t Gcloud_runtime.String_map.t option;
        (** The schemas for this API. *)
    service_path : string option;  (** The base path for all REST requests. *)
    title : string option;  (** The title of this API. *)
    version : string option;  (** The version of this API. *)
    version_module : bool option;
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auth:Rest_description_auth.t ->
    ?base_path:string ->
    ?base_url:string ->
    ?batch_path:string ->
    ?canonical_name:string ->
    ?description:string ->
    ?discovery_version:string ->
    ?documentation_link:string ->
    ?endpoints:Rest_description_endpoints_item.t list ->
    ?etag:string ->
    ?exponential_backoff_default:bool ->
    ?features:string list ->
    ?icons:Rest_description_icons.t ->
    ?id:string ->
    ?kind:string ->
    ?labels:string list ->
    ?methods:Rest_method.t Gcloud_runtime.String_map.t ->
    ?name:string ->
    ?owner_domain:string ->
    ?owner_name:string ->
    ?package_path:string ->
    ?parameters:Json_schema.t Gcloud_runtime.String_map.t ->
    ?protocol:string ->
    ?resources:Rest_resource.t Gcloud_runtime.String_map.t ->
    ?revision:string ->
    ?root_url:string ->
    ?schemas:Json_schema.t Gcloud_runtime.String_map.t ->
    ?service_path:string ->
    ?title:string ->
    ?version:string ->
    ?version_module:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
