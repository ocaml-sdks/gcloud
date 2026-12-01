(** Schemas (part 17): see {!Gcloud_logging_v2}. *)

(**/**)

module Label_descriptor = Schemas_14.Label_descriptor

(**/**)

(** Specifies a set of buckets with arbitrary widths.There are size(bounds) + 1 (= N) buckets. Bucket i has the following boundaries:Upper bound (0 <= i < N-1): boundsi Lower bound (1 <= i < N); boundsi - 1The bounds field must contain at least one element. If bounds has only one element, then there are no finite buckets, and that single element is the common boundary of the overflow and underflow buckets.

@canonical Gcloud_logging_v2.Explicit *)
module Explicit : sig
  type t = {
    bounds : float list option;
        (** The values must be monotonically increasing. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?bounds:float list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specifies an exponential sequence of buckets that have a width that is proportional to the value of the lower bound. Each bucket represents a constant relative uncertainty on a specific value in the bucket.There are num_finite_buckets + 2 (= N) buckets. Bucket i has the following boundaries:Upper bound (0 <= i < N-1): scale * (growth_factor ^ i).Lower bound (1 <= i < N): scale * (growth_factor ^ (i - 1)).

@canonical Gcloud_logging_v2.Exponential *)
module Exponential : sig
  type t = {
    growth_factor : float option;  (** Must be greater than 1. *)
    num_finite_buckets : int option;  (** Must be greater than 0. *)
    scale : float option;  (** Must be greater than 0. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?growth_factor:float -> ?num_finite_buckets:int -> ?scale:float -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Specifies a linear sequence of buckets that all have the same width (except overflow and underflow). Each bucket represents a constant absolute uncertainty on the specific value in the bucket.There are num_finite_buckets + 2 (= N) buckets. Bucket i has the following boundaries:Upper bound (0 <= i < N-1): offset + (width * i).Lower bound (1 <= i < N): offset + (width * (i - 1)).

@canonical Gcloud_logging_v2.Linear *)
module Linear : sig
  type t = {
    num_finite_buckets : int option;  (** Must be greater than 0. *)
    offset : float option;  (** Lower bound of the first bucket. *)
    width : float option;  (** Must be greater than 0. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?num_finite_buckets:int -> ?offset:float -> ?width:float -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** BucketOptions describes the bucket boundaries used to create a histogram for the distribution. The buckets can be in a linear sequence, an exponential sequence, or each bucket can be specified explicitly. BucketOptions does not include the number of values in each bucket.A bucket has an inclusive lower bound and exclusive upper bound for the values that are counted for that bucket. The upper bound of a bucket must be strictly greater than the lower bound. The sequence of N buckets for a distribution consists of an underflow bucket (number 0), zero or more finite buckets (number 1 through N - 2) and an overflow bucket (number N - 1). The buckets are contiguous: the lower bound of bucket i (i > 0) is the same as the upper bound of bucket i - 1. The buckets span the whole range of finite values: lower bound of the underflow bucket is -infinity and the upper bound of the overflow bucket is +infinity. The finite buckets are so-called because both bounds are finite.

@canonical Gcloud_logging_v2.Bucket_options *)
module Bucket_options : sig
  type t = {
    explicit_buckets : Explicit.t option;  (** The explicit buckets. *)
    exponential_buckets : Exponential.t option;  (** The exponential buckets. *)
    linear_buckets : Linear.t option;  (** The linear bucket. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?explicit_buckets:Explicit.t ->
    ?exponential_buckets:Exponential.t ->
    ?linear_buckets:Linear.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. The launch stage of the metric definition.

@canonical Gcloud_logging_v2.Metric_descriptor_launch_stage *)
module Metric_descriptor_launch_stage : sig
  type t =
    | LAUNCH_STAGE_UNSPECIFIED  (** Do not use this default value. *)
    | UNIMPLEMENTED
        (** The feature is not yet implemented. Users can not use it. *)
    | PRELAUNCH
        (** Prelaunch features are hidden from users and are only visible internally. *)
    | EARLY_ACCESS
        (** Early Access features are limited to a closed group of testers. To use these features, you must sign up in advance and sign a Trusted Tester agreement (which includes confidentiality provisions). These features may be unstable, changed in backward-incompatible ways, and are not guaranteed to be released. *)
    | ALPHA
        (** Alpha is a limited availability test for releases before they are cleared for widespread use. By Alpha, all significant design issues are resolved and we are in the process of verifying functionality. Alpha customers need to apply for access, agree to applicable terms, and have their projects allowlisted. Alpha releases don't have to be feature complete, no SLAs are provided, and there are no technical support obligations, but they will be far enough along that customers can actually use them in test environments or for limited-use tests -- just like they would in normal production cases. *)
    | BETA
        (** Beta is the point at which we are ready to open a release for any customer to use. There are no SLA or technical support obligations in a Beta release. Products will be complete from a feature perspective, but may have some open outstanding issues. Beta releases are suitable for limited production use cases. *)
    | GA
        (** GA features are open to all developers and are considered stable and fully qualified for production use. *)
    | DEPRECATED
        [@ocaml.doc
          "Deprecated features are scheduled to be shut down and removed. For \
           more information, see the \"Deprecation Policy\" section of our \
           Terms of Service (https://cloud.google.com/terms/) and the Google \
           Cloud Platform Subject to the Deprecation Policy \
           (https://cloud.google.com/terms/deprecation) documentation."]
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Deprecated. Must use the MetricDescriptor.launch_stage instead.

@canonical Gcloud_logging_v2.Metric_descriptor_metadata_launch_stage *)
module Metric_descriptor_metadata_launch_stage : sig
  type t =
    | LAUNCH_STAGE_UNSPECIFIED  (** Do not use this default value. *)
    | UNIMPLEMENTED
        (** The feature is not yet implemented. Users can not use it. *)
    | PRELAUNCH
        (** Prelaunch features are hidden from users and are only visible internally. *)
    | EARLY_ACCESS
        (** Early Access features are limited to a closed group of testers. To use these features, you must sign up in advance and sign a Trusted Tester agreement (which includes confidentiality provisions). These features may be unstable, changed in backward-incompatible ways, and are not guaranteed to be released. *)
    | ALPHA
        (** Alpha is a limited availability test for releases before they are cleared for widespread use. By Alpha, all significant design issues are resolved and we are in the process of verifying functionality. Alpha customers need to apply for access, agree to applicable terms, and have their projects allowlisted. Alpha releases don't have to be feature complete, no SLAs are provided, and there are no technical support obligations, but they will be far enough along that customers can actually use them in test environments or for limited-use tests -- just like they would in normal production cases. *)
    | BETA
        (** Beta is the point at which we are ready to open a release for any customer to use. There are no SLA or technical support obligations in a Beta release. Products will be complete from a feature perspective, but may have some open outstanding issues. Beta releases are suitable for limited production use cases. *)
    | GA
        (** GA features are open to all developers and are considered stable and fully qualified for production use. *)
    | DEPRECATED
        [@ocaml.doc
          "Deprecated features are scheduled to be shut down and removed. For \
           more information, see the \"Deprecation Policy\" section of our \
           Terms of Service (https://cloud.google.com/terms/) and the Google \
           Cloud Platform Subject to the Deprecation Policy \
           (https://cloud.google.com/terms/deprecation) documentation."]
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [timeSeriesResourceHierarchyLevel] member of {!Gcloud_logging_v2.Metric_descriptor_metadata.t}.

@canonical Gcloud_logging_v2.Metric_descriptor_metadata_time_series_resource_hierarchy_level_item *)
module Metric_descriptor_metadata_time_series_resource_hierarchy_level_item : sig
  type t =
    | TIME_SERIES_RESOURCE_HIERARCHY_LEVEL_UNSPECIFIED
        (** Do not use this default value. *)
    | PROJECT  (** Scopes a metric to a project. *)
    | ORGANIZATION  (** Scopes a metric to an organization. *)
    | FOLDER  (** Scopes a metric to a folder. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Additional annotations that can be used to guide the usage of a metric.

@canonical Gcloud_logging_v2.Metric_descriptor_metadata *)
module Metric_descriptor_metadata : sig
  type t = {
    ingest_delay : string option;
        (** The delay of data points caused by ingestion. Data points older than this age are guaranteed to be ingested and available to be read, excluding data loss due to errors. *)
    launch_stage : Metric_descriptor_metadata_launch_stage.t option;
        (** Deprecated. Must use the MetricDescriptor.launch_stage instead.

{b Deprecated.} *)
    sample_period : string option;
        (** The sampling period of metric data points. For metrics which are written periodically, consecutive data points are stored at this time interval, excluding data loss due to errors. Metrics with a higher granularity have a smaller sampling period. *)
    time_series_resource_hierarchy_level :
      Metric_descriptor_metadata_time_series_resource_hierarchy_level_item.t
      list
      option;
        (** The scope of the timeseries data of the metric. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?ingest_delay:string ->
    ?launch_stage:Metric_descriptor_metadata_launch_stage.t ->
    ?sample_period:string ->
    ?time_series_resource_hierarchy_level:
      Metric_descriptor_metadata_time_series_resource_hierarchy_level_item.t
      list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Whether the metric records instantaneous values, changes to a value, etc. Some combinations of metric_kind and value_type might not be supported.

@canonical Gcloud_logging_v2.Metric_descriptor_metric_kind *)
module Metric_descriptor_metric_kind : sig
  type t =
    | METRIC_KIND_UNSPECIFIED  (** Do not use this default value. *)
    | GAUGE  (** An instantaneous measurement of a value. *)
    | DELTA  (** The change in a value during a time interval. *)
    | CUMULATIVE
        (** A value accumulated over a time interval. Cumulative measurements in a time series should have the same start time and increasing end times, until an event resets the cumulative value to zero and sets a new start time for the following points. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Whether the measurement is an integer, a floating-point number, etc. Some combinations of metric_kind and value_type might not be supported.

@canonical Gcloud_logging_v2.Metric_descriptor_value_type *)
module Metric_descriptor_value_type : sig
  type t =
    | VALUE_TYPE_UNSPECIFIED  (** Do not use this default value. *)
    | BOOL
        (** The value is a boolean. This value type can be used only if the metric kind is GAUGE. *)
    | INT64  (** The value is a signed 64-bit integer. *)
    | DOUBLE  (** The value is a double precision floating point number. *)
    | STRING
        (** The value is a text string. This value type can be used only if the metric kind is GAUGE. *)
    | DISTRIBUTION  (** The value is a Distribution. *)
    | MONEY  (** The value is money. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Defines a metric type and its schema. Once a metric descriptor is created, deleting or altering it stops data collection and makes the metric type's existing data unusable.

@canonical Gcloud_logging_v2.Metric_descriptor *)
module Metric_descriptor : sig
  type t = {
    description : string option;
        (** A detailed description of the metric, which can be used in documentation. *)
    display_name : string option;
        [@ocaml.doc
          "A concise name for the metric, which can be displayed in user \
           interfaces. Use sentence case without an ending period, for example \
           \"Request count\". This field is optional but it is recommended to \
           be set for any metrics associated with user-visible concepts, such \
           as Quota."]
    labels : Label_descriptor.t list option;
        (** The set of labels that can be used to describe a specific instance of this metric type. For example, the appengine.googleapis.com/http/server/response_latencies metric type has a label for the HTTP response code, response_code, so you can look at latencies for successful responses or just for responses that failed. *)
    launch_stage : Metric_descriptor_launch_stage.t option;
        (** Optional. The launch stage of the metric definition. *)
    metadata : Metric_descriptor_metadata.t option;
        (** Optional. Metadata which can be used to guide usage of the metric. *)
    metric_kind : Metric_descriptor_metric_kind.t option;
        (** Whether the metric records instantaneous values, changes to a value, etc. Some combinations of metric_kind and value_type might not be supported. *)
    monitored_resource_types : string list option;
        (** Read-only. If present, then a time series, which is identified partially by a metric type and a MonitoredResourceDescriptor, that is associated with this metric type can only be associated with one of the monitored resource types listed here. *)
    name : string option;  (** The resource name of the metric descriptor. *)
    type_ : string option;
        [@ocaml.doc
          "The metric type, including its DNS name prefix. The type is not \
           URL-encoded. All user-defined metric types have the DNS name \
           custom.googleapis.com or external.googleapis.com. Metric types \
           should use a natural hierarchical grouping. For example: \
           \"custom.googleapis.com/invoice/paid/amount\" \
           \"external.googleapis.com/prometheus/up\" \
           \"appengine.googleapis.com/http/server/response_latencies\""]
    unit : string option;
        [@ocaml.doc
          "The units in which the metric value is reported. It is only \
           applicable if the value_type is INT64, DOUBLE, or DISTRIBUTION. The \
           unit defines the representation of the stored metric \
           values.Different systems might scale the values to be more easily \
           displayed (so a value of 0.02kBy might be displayed as 20By, and a \
           value of 3523kBy might be displayed as 3.5MBy). However, if the \
           unit is kBy, then the value of the metric is always in thousands of \
           bytes, no matter how it might be displayed.If you want a custom \
           metric to record the exact number of CPU-seconds used by a job, you \
           can create an INT64 CUMULATIVE metric whose unit is s\\{CPU\\} (or \
           equivalently 1s\\{CPU\\} or just s). If the job uses 12,005 \
           CPU-seconds, then the value is written as 12005.Alternatively, if \
           you want a custom metric to record data in a more granular way, you \
           can create a DOUBLE CUMULATIVE metric whose unit is ks\\{CPU\\}, \
           and then write the value 12.005 (which is 12005/1000), or use \
           Kis\\{CPU\\} and write 11.723 (which is 12005/1024).The supported \
           units are a subset of The Unified Code for Units of Measure \
           (https://unitsofmeasure.org/ucum.html) standard:Basic units (UNIT) \
           bit bit By byte s second min minute h hour d day 1 \
           dimensionlessPrefixes (PREFIX) k kilo (10^3) M mega (10^6) G giga \
           (10^9) T tera (10^12) P peta (10^15) E exa (10^18) Z zetta (10^21) \
           Y yotta (10^24) m milli (10^-3) u micro (10^-6) n nano (10^-9) p \
           pico (10^-12) f femto (10^-15) a atto (10^-18) z zepto (10^-21) y \
           yocto (10^-24) Ki kibi (2^10) Mi mebi (2^20) Gi gibi (2^30) Ti tebi \
           (2^40) Pi pebi (2^50)GrammarThe grammar also includes these \
           connectors: / division or ratio (as an infix operator). For \
           examples, kBy/\\{email\\} or MiBy/10ms (although you should almost \
           never have /s in a metric unit; rates should always be computed at \
           query time from the underlying cumulative or delta value). . \
           multiplication or composition (as an infix operator). For examples, \
           GBy.d or k\\{watt\\}.h.The grammar for a unit is as follows: \
           Expression = Component \\{ \".\" Component \\} \\{ \"/\" Component \
           \\} ; Component = ( \\[ PREFIX \\] UNIT | \"%\" ) \\[ Annotation \
           \\] | Annotation | \"1\" ; Annotation = \"\\{\" NAME \"\\}\" ; \
           Notes: Annotation is just a comment if it follows a UNIT. If the \
           annotation is used alone, then the unit is equivalent to 1. For \
           examples, \\{request\\}/s == 1/s, By\\{transmitted\\}/s == By/s. \
           NAME is a sequence of non-blank printable ASCII characters not \
           containing \\{ or \\}. 1 represents a unitary dimensionless unit \
           (https://en.wikipedia.org/wiki/Dimensionless_quantity) of 1, such \
           as in 1/s. It is typically used when none of the basic units are \
           appropriate. For example, \"new users per day\" can be represented \
           as 1/d or \\{new-users\\}/d (and a metric value 5 would mean \"5 \
           new users). Alternatively, \"thousands of page views per day\" \
           would be represented as 1000/d or k1/d or k\\{page_views\\}/d (and \
           a metric value of 5.3 would mean \"5300 page views per day\"). % \
           represents dimensionless value of 1/100, and annotates values \
           giving a percentage (so the metric values are typically in the \
           range of 0..100, and a metric value 3 means \"3 percent\"). 10^2.% \
           indicates a metric contains a ratio, typically in the range 0..1, \
           that will be multiplied by 100 and displayed as a percentage (so a \
           metric value 0.03 means \"3 percent\")."]
    value_type : Metric_descriptor_value_type.t option;
        (** Whether the measurement is an integer, a floating-point number, etc. Some combinations of metric_kind and value_type might not be supported. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?display_name:string ->
    ?labels:Label_descriptor.t list ->
    ?launch_stage:Metric_descriptor_launch_stage.t ->
    ?metadata:Metric_descriptor_metadata.t ->
    ?metric_kind:Metric_descriptor_metric_kind.t ->
    ?monitored_resource_types:string list ->
    ?name:string ->
    ?type_:string ->
    ?unit:string ->
    ?value_type:Metric_descriptor_value_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Deprecated. The API version that created or updated this metric. The v2 format is used by default and cannot be changed.

@canonical Gcloud_logging_v2.Log_metric_version *)
module Log_metric_version : sig
  type t =
    | V2  (** Logging API v2. *)
    | V1  (** Logging API v1. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Describes a logs-based metric. The value of the metric is the number of log entries that match a logs filter in a given time interval.Logs-based metrics can also be used to extract values from logs and create a distribution of the values. The distribution records the statistics of the extracted values along with an optional histogram of the values as specified by the bucket options.

@canonical Gcloud_logging_v2.Log_metric *)
module Log_metric : sig
  type t = {
    bucket_name : string option;
        (** Optional. The resource name of the Log Bucket that owns the Log Metric. Only Log Buckets in projects are supported. The bucket has to be in the same project as the metric.For example:projects/my-project/locations/global/buckets/my-bucketIf empty, then the Log Metric is considered a non-Bucket Log Metric. *)
    bucket_options : Bucket_options.t option;
        (** Optional. The bucket_options are required when the logs-based metric is using a DISTRIBUTION value type and it describes the bucket boundaries used to create a histogram of the extracted values. *)
    create_time : string option;
        (** Output only. The creation timestamp of the metric.This field may not be present for older metrics. *)
    description : string option;
        (** Optional. A description of this metric, which is used in documentation. The maximum length of the description is 8000 characters. *)
    disabled : bool option;
        (** Optional. If set to True, then this metric is disabled and it does not generate any points. *)
    filter : string option;
        [@ocaml.doc
          "Required. An advanced logs filter \
           (https://cloud.google.com/logging/docs/view/advanced_filters) which \
           is used to match log entries. Example: \"resource.type=gae_app AND \
           severity>=ERROR\" The maximum length of the filter is 20000 \
           characters."]
    label_extractors : string Gcloud_runtime.String_map.t option;
        (** Optional. A map from a label key string to an extractor expression which is used to extract data from a log entry field and assign as the label value. Each label key specified in the LabelDescriptor must have an associated extractor expression in this map. The syntax of the extractor expression is the same as for the value_extractor field.The extracted value is converted to the type defined in the label descriptor. If either the extraction or the type conversion fails, the label will have a default value. The default value for a string label is an empty string, for an integer label its 0, and for a boolean label its false.Note that there are upper bounds on the maximum number of labels and the number of active time series that are allowed in a project. *)
    metric_descriptor : Metric_descriptor.t option;
        [@ocaml.doc
          "Optional. The metric descriptor associated with the logs-based \
           metric. If unspecified, it uses a default metric descriptor with a \
           DELTA metric kind, INT64 value type, with no labels and a unit of \
           \"1\". Such a metric counts the number of log entries matching the \
           filter expression.The name, type, and description fields in the \
           metric_descriptor are output only, and is constructed using the \
           name and description field in the LogMetric.To create a logs-based \
           metric that records a distribution of log values, a DELTA metric \
           kind with a DISTRIBUTION value type must be used along with a \
           value_extractor expression in the LogMetric.Each label in the \
           metric descriptor must have a matching label name as the key and an \
           extractor expression as the value in the label_extractors map.The \
           metric_kind and value_type fields in the metric_descriptor cannot \
           be updated once initially configured. New labels can be added in \
           the metric_descriptor, but existing labels cannot be modified \
           except for their description."]
    name : string option;
        [@ocaml.doc
          "Required. The client-assigned metric identifier. Examples: \
           \"error_count\", \"nginx/requests\".Metric identifiers are limited \
           to 100 characters and can include only the following characters: \
           A-Z, a-z, 0-9, and the special characters _-.,+!*',()%/. The \
           forward-slash character (/) denotes a hierarchy of name pieces, and \
           it cannot be the first character of the name.This field is the \
           \\[METRIC_ID\\] part of a metric resource name in the format \
           \"projects/PROJECT_ID/metrics/METRIC_ID\". Example: If the resource \
           name of a metric is \
           \"projects/my-project/metrics/nginx%2Frequests\", this field's \
           value is \"nginx/requests\"."]
    resource_name : string option;
        [@ocaml.doc
          "Output only. The resource name of the metric: \
           \"projects/\\[PROJECT_ID\\]/metrics/\\[METRIC_ID\\]\""]
    update_time : string option;
        (** Output only. The last update timestamp of the metric.This field may not be present for older metrics. *)
    value_extractor : string option;
        [@ocaml.doc
          "Optional. A value_extractor is required when using a distribution \
           logs-based metric to extract the values to record from a log entry. \
           Two functions are supported for value extraction: EXTRACT(field) or \
           REGEXP_EXTRACT(field, regex). The arguments are: field: The name of \
           the log entry field from which the value is to be extracted. regex: \
           A regular expression using the Google RE2 syntax \
           (https://github.com/google/re2/wiki/Syntax) with a single capture \
           group to extract data from the specified log entry field. The value \
           of the field is converted to a string before applying the regex. It \
           is an error to specify a regex that does not include exactly one \
           capture group.The result of the extraction must be convertible to a \
           double type, as the distribution always records double values. If \
           either the extraction or the conversion to double fails, then those \
           values are not recorded in the distribution.Example: \
           REGEXP_EXTRACT(jsonPayload.request, \".{e quantity=(\\\\d+).}\")"]
    version : Log_metric_version.t option;
        (** Deprecated. The API version that created or updated this metric. The v2 format is used by default and cannot be changed.

{b Deprecated.} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?bucket_name:string ->
    ?bucket_options:Bucket_options.t ->
    ?create_time:string ->
    ?description:string ->
    ?disabled:bool ->
    ?filter:string ->
    ?label_extractors:string Gcloud_runtime.String_map.t ->
    ?metric_descriptor:Metric_descriptor.t ->
    ?name:string ->
    ?resource_name:string ->
    ?update_time:string ->
    ?value_extractor:string ->
    ?version:Log_metric_version.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Result returned from ListLogMetrics.

@canonical Gcloud_logging_v2.List_log_metrics_response *)
module List_log_metrics_response : sig
  type t = {
    metrics : Log_metric.t list option;  (** A list of logs-based metrics. *)
    next_page_token : string option;
        (** If there might be more results than appear in this response, then nextPageToken is included. To get the next set of results, call this method again using the value of nextPageToken as pageToken. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?metrics:Log_metric.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end
