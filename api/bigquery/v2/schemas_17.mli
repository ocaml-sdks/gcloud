(** Schemas (part 17): see {!Gcloud_bigquery_v2}. *)

(**/**)

module Error_proto = Schemas_11.Error_proto
module Routine_reference = Schemas_4.Routine_reference
module Standard_sql_data_type = Schemas_10.Standard_sql_data_type
module Standard_sql_field = Schemas_10.Standard_sql_field

(**/**)

(** Optional. Defaults to FIXED_TYPE.

@canonical Gcloud_bigquery_v2.Argument_argument_kind *)
module Argument_argument_kind : sig
  type t =
    | ARGUMENT_KIND_UNSPECIFIED  (** Default value. *)
    | FIXED_TYPE
        (** The argument is a variable with fully specified type, which can be a struct or an array, but not a table. *)
    | ANY_TYPE
        (** The argument is any type, including struct or array, but not a table. *)
    | FIXED_TABLE
        (** The argument is a table with fully specified column names and types. *)
    | ANY_TABLE  (** The argument is any table type. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. Specifies whether the argument is input or output. Can be set for procedures only.

@canonical Gcloud_bigquery_v2.Argument_mode *)
module Argument_mode : sig
  type t =
    | MODE_UNSPECIFIED  (** Default value. *)
    | IN  (** The argument is input-only. *)
    | OUT  (** The argument is output-only. *)
    | INOUT  (** The argument is both an input and an output. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** A table type

@canonical Gcloud_bigquery_v2.Standard_sql_table_type *)
module Standard_sql_table_type : sig
  type t = {
    columns : Standard_sql_field.t list option;
        (** The columns in this table type *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?columns:Standard_sql_field.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Input/output argument of a function or a stored procedure.

@canonical Gcloud_bigquery_v2.Argument *)
module Argument : sig
  type t = {
    argument_kind : Argument_argument_kind.t option;
        (** Optional. Defaults to FIXED_TYPE. *)
    data_type : Standard_sql_data_type.t option;
        (** Set if argument_kind == FIXED_TYPE. *)
    is_aggregate : bool option;
        [@ocaml.doc
          "Optional. Whether the argument is an aggregate function parameter. \
           Must be Unset for routine types other than AGGREGATE_FUNCTION. For \
           AGGREGATE_FUNCTION, if set to false, it is equivalent to adding \
           \"NOT AGGREGATE\" clause in DDL; Otherwise, it is equivalent to \
           omitting \"NOT AGGREGATE\" clause in DDL."]
    mode : Argument_mode.t option;
        (** Optional. Specifies whether the argument is input or output. Can be set for procedures only. *)
    name : string option;
        (** Optional. The name of this argument. Can be absent for function return argument. *)
    table_type : Standard_sql_table_type.t option;
        (** Optional. Set if argument_kind == FIXED_TABLE. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?argument_kind:Argument_argument_kind.t ->
    ?data_type:Standard_sql_data_type.t ->
    ?is_aggregate:bool ->
    ?mode:Argument_mode.t ->
    ?name:string ->
    ?table_type:Standard_sql_table_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Configuration of a volume mount for the Python UDF container that executes the managed function.

@canonical Gcloud_bigquery_v2.External_volume_mount *)
module External_volume_mount : sig
  type t = {
    mount_path : string option;
        (** Optional. The absolute path within the container where the volume should be mounted. *)
    source_path : string option;
        (** Optional. The absolute path of the source to be mounted, only support Google Cloud Storage bucket or folder now. Eg: gs://bucket-xxx for Google Cloud Storage bucket, gs://bucket-xxx/folder1/folder2 for Google Cloud Storage folder. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?mount_path:string -> ?source_path:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Options for the runtime of the external system.

@canonical Gcloud_bigquery_v2.External_runtime_options *)
module External_runtime_options : sig
  type t = {
    container_cpu : float option;
        (** Optional. Amount of CPU provisioned for a Python UDF container instance. For more information, see {{:https://cloud.google.com/bigquery/docs/user-defined-functions-python#configure-container-limits} Configure container limits for Python UDFs} *)
    container_memory : string option;
        [@ocaml.doc
          "Optional. Amount of memory provisioned for a Python UDF container \
           instance. Format: \\{number\\}\\{unit\\} where unit is one of \
           \"M\", \"G\", \"Mi\" and \"Gi\" (e.g. 1G, 512Mi). If not specified, \
           the default value is 512Mi. For more information, see \
           {{:https://cloud.google.com/bigquery/docs/user-defined-functions-python#configure-container-limits} \
           Configure container limits for Python UDFs}"]
    container_request_concurrency : int64 option;
        (** Optional. Maximum number of requests that a Python UDF instance can handle concurrently. If absent or if [0], the default concurrency value is used. For more information, see {{:https://cloud.google.com/bigquery/docs/user-defined-functions-python#configure-container-limits} Configure container limits for Python UDFs}. *)
    max_batching_rows : int64 option;
        (** Optional. Maximum number of rows in each batch sent to the external runtime. If absent or if 0, BigQuery dynamically decides the number of rows in a batch. *)
    runtime_connection : string option;
        [@ocaml.doc
          "Optional. Fully qualified name of the connection whose service \
           account will be used to execute the code in the container. Format: \
           [\"projects/{project_id}/locations/{location_id}/connections/{connection_id}\"]"]
    runtime_version : string option;
        (** Optional. Language runtime version. Example: [python-3.11]. *)
    volume_mounts : External_volume_mount.t list option;
        (** Optional. List of volume mounts for the Python UDF container that executes the managed function. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?container_cpu:float ->
    ?container_memory:string ->
    ?container_request_concurrency:int64 ->
    ?max_batching_rows:int64 ->
    ?runtime_connection:string ->
    ?runtime_version:string ->
    ?volume_mounts:External_volume_mount.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Information about a package installed in the routine execution environment.

@canonical Gcloud_bigquery_v2.Installed_package *)
module Installed_package : sig
  type t = {
    name : string option;
        (** Output only. The name of the installed package. *)
    source_repository : string option;
        (** Output only. The source repository from which this package was installed. Populated only when the package was installed from an additional package repository. E.g. 'https://my-region-python.pkg.dev/my-project/my-repo/simple' *)
    version : string option;
        (** Output only. The version of the installed package. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?name:string -> ?source_repository:string -> ?version:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Output only. The current build state of the routine.

@canonical Gcloud_bigquery_v2.Routine_build_status_build_state *)
module Routine_build_status_build_state : sig
  type t =
    | BUILD_STATE_UNSPECIFIED  (** Default value. *)
    | IN_PROGRESS  (** The build is in progress. *)
    | SUCCEEDED  (** The build has succeeded. *)
    | FAILED  (** The build has failed. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The status of a routine build.

@canonical Gcloud_bigquery_v2.Routine_build_status *)
module Routine_build_status : sig
  type t = {
    build_duration : string option;
        (** Output only. The time taken for the image build. Populated only after the build succeeds or fails. *)
    build_state : Routine_build_status_build_state.t option;
        (** Output only. The current build state of the routine. *)
    build_state_update_time : string option;
        (** Output only. The time when the build state was updated last. *)
    error_result : Error_proto.t option;
        (** Output only. A result object that will be present only if the build has failed. *)
    image_size_bytes : int64 option;
        (** Output only. The size of the image in bytes. Populated only after the build succeeds. *)
    installed_packages : Installed_package.t list option;
        (** Output only. The list of installed packages in the routine's execution environment. Populated only after the build succeeds. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?build_duration:string ->
    ?build_state:Routine_build_status_build_state.t ->
    ?build_state_update_time:string ->
    ?error_result:Error_proto.t ->
    ?image_size_bytes:int64 ->
    ?installed_packages:Installed_package.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Optional. If set to [DATA_MASKING], the function is validated and made available as a masking function. For more information, see {{:https://cloud.google.com/bigquery/docs/user-defined-functions#custom-mask} Create custom masking routines}.

@canonical Gcloud_bigquery_v2.Routine_data_governance_type *)
module Routine_data_governance_type : sig
  type t =
    | DATA_GOVERNANCE_TYPE_UNSPECIFIED
        (** The data governance type is unspecified. *)
    | DATA_MASKING  (** The data governance type is data masking. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. The determinism level of the JavaScript UDF, if defined.

@canonical Gcloud_bigquery_v2.Routine_determinism_level *)
module Routine_determinism_level : sig
  type t =
    | DETERMINISM_LEVEL_UNSPECIFIED
        (** The determinism of the UDF is unspecified. *)
    | DETERMINISTIC
        (** The UDF is deterministic, meaning that 2 function calls with the same inputs always produce the same result, even across 2 query runs. *)
    | NOT_DETERMINISTIC  (** The UDF is not deterministic. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

module Routine_language : sig
  type t =
    | LANGUAGE_UNSPECIFIED  (** Default value. *)
    | SQL  (** SQL language. *)
    | JAVASCRIPT  (** JavaScript language. *)
    | PYTHON  (** Python language. *)
    | JAVA  (** Java language. *)
    | SCALA  (** Scala language. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end
[@@ocaml.doc
  "Optional. Defaults to \"SQL\" if remote_function_options field is absent, \
   not set otherwise.\n\n\
   @canonical Gcloud_bigquery_v2.Routine_language"]

(** Options for a user-defined Python function.

@canonical Gcloud_bigquery_v2.Python_options *)
module Python_options : sig
  type t = {
    build_connection : string option;
        [@ocaml.doc
          "Optional. Fully qualified name of the connection whose service \
           account will be used to authenticate to private package \
           repositories during build-time. Format: \
           \"projects/\\{project_id\\}/locations/\\{location_id\\}/connections/\\{connection_id\\}\""]
    entry_point : string option;
        (** Required. The name of the function defined in Python code as the entry point when the Python UDF is invoked. *)
    extra_package_repositories : string list option;
        (** Optional. The list of additional package repositories to search when resolving Python packages. These repositories are searched in addition to the default public PyPI. Only repositories hosted in Artifact Registry (.pkg.dev) are supported. Only pre-compiled Wheel (.whl) packages are supported from these repositories. E.g. \['https://my-region-python.pkg.dev/my-project/my-repo/simple'\] *)
    packages : string list option;
        [@ocaml.doc
          "Optional. A list of Python package names along with versions to be \
           installed. Example: \\[\"pandas>=2.1\", \
           \"google-cloud-translate==3.11\"\\]. For more information, see \
           {{:https://cloud.google.com/bigquery/docs/user-defined-functions-python#third-party-packages} \
           Use third-party packages}."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?build_connection:string ->
    ?entry_point:string ->
    ?extra_package_repositories:string list ->
    ?packages:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Options for a remote user-defined function.

@canonical Gcloud_bigquery_v2.Remote_function_options *)
module Remote_function_options : sig
  type t = {
    connection : string option;
        [@ocaml.doc
          "Fully qualified name of the user-provided connection object which \
           holds the authentication information to send requests to the remote \
           service. Format: \
           [\"projects/{projectId}/locations/{locationId}/connections/{connectionId}\"]"]
    endpoint : string option;
        (** Endpoint of the user-provided remote service, e.g. [https://us-east1-my_gcf_project.cloudfunctions.net/remote_add] *)
    max_batching_rows : int64 option;
        (** Max number of rows in each batch sent to the remote service. If absent or if 0, BigQuery dynamically decides the number of rows in a batch. *)
    user_defined_context : string Gcloud_runtime.String_map.t option;
        (** User-defined context as a set of key/value pairs, which will be sent as function invocation context together with batched arguments in the requests to the remote service. The total number of bytes of keys and values must be less than 8KB. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?connection:string ->
    ?endpoint:string ->
    ?max_batching_rows:int64 ->
    ?user_defined_context:string Gcloud_runtime.String_map.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Required. The type of routine.

@canonical Gcloud_bigquery_v2.Routine_routine_type *)
module Routine_routine_type : sig
  type t =
    | ROUTINE_TYPE_UNSPECIFIED  (** Default value. *)
    | SCALAR_FUNCTION  (** Non-built-in persistent scalar function. *)
    | PROCEDURE  (** Stored procedure. *)
    | TABLE_VALUED_FUNCTION  (** Non-built-in persistent TVF. *)
    | AGGREGATE_FUNCTION  (** Non-built-in persistent aggregate function. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optional. The security mode of the routine, if defined. If not defined, the security mode is automatically determined from the routine's configuration.

@canonical Gcloud_bigquery_v2.Routine_security_mode *)
module Routine_security_mode : sig
  type t =
    | SECURITY_MODE_UNSPECIFIED
        (** The security mode of the routine is unspecified. *)
    | DEFINER
        (** The routine is to be executed with the privileges of the user who defines it. *)
    | INVOKER
        (** The routine is to be executed with the privileges of the user who invokes it. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Options for a user-defined Spark routine.

@canonical Gcloud_bigquery_v2.Spark_options *)
module Spark_options : sig
  type t = {
    archive_uris : string list option;
        (** Archive files to be extracted into the working directory of each executor. For more information about Apache Spark, see {{:https://spark.apache.org/docs/latest/index.html} Apache Spark}. *)
    connection : string option;
        [@ocaml.doc
          "Fully qualified name of the user-provided Spark connection object. \
           Format: \
           [\"projects/{project_id}/locations/{location_id}/connections/{connection_id}\"]"]
    container_image : string option;
        (** Custom container image for the runtime environment. *)
    file_uris : string list option;
        (** Files to be placed in the working directory of each executor. For more information about Apache Spark, see {{:https://spark.apache.org/docs/latest/index.html} Apache Spark}. *)
    jar_uris : string list option;
        (** JARs to include on the driver and executor CLASSPATH. For more information about Apache Spark, see {{:https://spark.apache.org/docs/latest/index.html} Apache Spark}. *)
    main_class : string option;
        (** The fully qualified name of a class in jar_uris, for example, com.example.wordcount. Exactly one of main_class and main_jar_uri field should be set for Java/Scala language type. *)
    main_file_uri : string option;
        (** The main file/jar URI of the Spark application. Exactly one of the definition_body field and the main_file_uri field must be set for Python. Exactly one of main_class and main_file_uri field should be set for Java/Scala language type. *)
    properties : string Gcloud_runtime.String_map.t option;
        (** Configuration properties as a set of key/value pairs, which will be passed on to the Spark application. For more information, see {{:https://spark.apache.org/docs/latest/index.html} Apache Spark} and the {{:https://cloud.google.com/bigquery/docs/reference/standard-sql/data-definition-language#procedure_option_list} procedure option list}. *)
    py_file_uris : string list option;
        (** Python files to be placed on the PYTHONPATH for PySpark application. Supported file types: [.py], [.egg], and [.zip]. For more information about Apache Spark, see {{:https://spark.apache.org/docs/latest/index.html} Apache Spark}. *)
    runtime_version : string option;
        (** Runtime version. If not specified, the default runtime version is used. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?archive_uris:string list ->
    ?connection:string ->
    ?container_image:string ->
    ?file_uris:string list ->
    ?jar_uris:string list ->
    ?main_class:string ->
    ?main_file_uri:string ->
    ?properties:string Gcloud_runtime.String_map.t ->
    ?py_file_uris:string list ->
    ?runtime_version:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A user-defined function or a stored procedure.

@canonical Gcloud_bigquery_v2.Routine *)
module Routine : sig
  type t = {
    arguments : Argument.t list option;  (** Optional. *)
    build_status : Routine_build_status.t option;
        (** Output only. The build status of the routine. This field is only applicable to Python UDFs. {{:https://cloud.google.com/products/#product-launch-stages} Preview} *)
    creation_time : int64 option;
        (** Output only. The time when this routine was created, in milliseconds since the epoch. *)
    data_governance_type : Routine_data_governance_type.t option;
        (** Optional. If set to [DATA_MASKING], the function is validated and made available as a masking function. For more information, see {{:https://cloud.google.com/bigquery/docs/user-defined-functions#custom-mask} Create custom masking routines}. *)
    definition_body : string option;
        [@ocaml.doc
          "Required. The body of the routine. For functions, this is the \
           expression in the AS clause. If [language = \"SQL\"], it is the \
           substring inside (but excluding) the parentheses. For example, for \
           the function created with the following statement: [CREATE FUNCTION \
           JoinLines(x string, y string) as (concat(x, \"\\\\n\", y))] The \
           definition_body is [concat(x, \"\\\\n\", y)] (\\\\n is not replaced \
           with linebreak). If [language=\"JAVASCRIPT\"], it is the evaluated \
           string in the AS clause. For example, for the function created with \
           the following statement: [CREATE FUNCTION f() RETURNS STRING \
           LANGUAGE js AS 'return \"\\\\n\";\\\\n'] The definition_body is \
           [return \"\\\\n\";\\\\n] Note that both \\\\n are replaced with \
           linebreaks. If [definition_body] references another routine, then \
           that routine must be fully qualified with its project ID."]
    description : string option;
        (** Optional. The description of the routine, if defined. *)
    determinism_level : Routine_determinism_level.t option;
        (** Optional. The determinism level of the JavaScript UDF, if defined. *)
    etag : string option;  (** Output only. A hash of this resource. *)
    external_runtime_options : External_runtime_options.t option;
        (** Optional. Options for the runtime of the external system executing the routine. This field is only applicable for Python UDFs. {{:https://cloud.google.com/products/#product-launch-stages} Preview} *)
    imported_libraries : string list option;
        [@ocaml.doc
          "Optional. If language = \"JAVASCRIPT\", this field stores the path \
           of the imported JAVASCRIPT libraries."]
    language : Routine_language.t option;
        [@ocaml.doc
          "Optional. Defaults to \"SQL\" if remote_function_options field is \
           absent, not set otherwise."]
    last_modified_time : int64 option;
        (** Output only. The time when this routine was last modified, in milliseconds since the epoch. *)
    python_options : Python_options.t option;
        (** Optional. Options for the Python UDF. {{:https://cloud.google.com/products/#product-launch-stages} Preview} *)
    remote_function_options : Remote_function_options.t option;
        (** Optional. Remote function specific options. *)
    return_table_type : Standard_sql_table_type.t option;
        [@ocaml.doc
          "Optional. Can be set only if routine_type = \
           \"TABLE_VALUED_FUNCTION\". If absent, the return table type is \
           inferred from definition_body at query time in each query that \
           references this routine. If present, then the columns in the \
           evaluated table result will be cast to match the column types \
           specified in return table type, at query time."]
    return_type : Standard_sql_data_type.t option;
        [@ocaml.doc
          "Optional if language = \"SQL\"; required otherwise. Cannot be set \
           if routine_type = \"TABLE_VALUED_FUNCTION\". If absent, the return \
           type is inferred from definition_body at query time in each query \
           that references this routine. If present, then the evaluated result \
           will be cast to the specified returned type at query time. For \
           example, for the functions created with the following statements: * \
           [CREATE FUNCTION Add(x FLOAT64, y FLOAT64) RETURNS FLOAT64 AS (x + \
           y);] * [CREATE FUNCTION Increment(x FLOAT64) AS (Add(x, 1));] * \
           [CREATE FUNCTION Decrement(x FLOAT64) RETURNS FLOAT64 AS (Add(x, \
           -1));] The return_type is [{type_kind: \"FLOAT64\"}] for [Add] and \
           [Decrement], and is absent for [Increment] (inferred as FLOAT64 at \
           query time). Suppose the function [Add] is replaced by [CREATE OR \
           REPLACE FUNCTION Add(x INT64, y INT64) AS (x + y);] Then the \
           inferred return type of [Increment] is automatically changed to \
           INT64 at query time, while the return type of [Decrement] remains \
           FLOAT64."]
    routine_reference : Routine_reference.t option;
        (** Required. Reference describing the ID of this routine. *)
    routine_type : Routine_routine_type.t option;
        (** Required. The type of routine. *)
    security_mode : Routine_security_mode.t option;
        (** Optional. The security mode of the routine, if defined. If not defined, the security mode is automatically determined from the routine's configuration. *)
    spark_options : Spark_options.t option;
        (** Optional. Spark specific options. *)
    strict_mode : bool option;
        (** Optional. Use this option to catch many common errors. Error checking is not exhaustive, and successfully creating a procedure doesn't guarantee that the procedure will successfully execute at runtime. If [strictMode] is set to [TRUE], the procedure body is further checked for errors such as non-existent tables or columns. The [CREATE PROCEDURE] statement fails if the body fails any of these checks. If [strictMode] is set to [FALSE], the procedure body is checked only for syntax. For procedures that invoke themselves recursively, specify [strictMode=FALSE] to avoid non-existent procedure errors during validation. Default value is [TRUE]. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?arguments:Argument.t list ->
    ?build_status:Routine_build_status.t ->
    ?creation_time:int64 ->
    ?data_governance_type:Routine_data_governance_type.t ->
    ?definition_body:string ->
    ?description:string ->
    ?determinism_level:Routine_determinism_level.t ->
    ?etag:string ->
    ?external_runtime_options:External_runtime_options.t ->
    ?imported_libraries:string list ->
    ?language:Routine_language.t ->
    ?last_modified_time:int64 ->
    ?python_options:Python_options.t ->
    ?remote_function_options:Remote_function_options.t ->
    ?return_table_type:Standard_sql_table_type.t ->
    ?return_type:Standard_sql_data_type.t ->
    ?routine_reference:Routine_reference.t ->
    ?routine_type:Routine_routine_type.t ->
    ?security_mode:Routine_security_mode.t ->
    ?spark_options:Spark_options.t ->
    ?strict_mode:bool ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Describes the format of a single result page when listing routines.

@canonical Gcloud_bigquery_v2.List_routines_response *)
module List_routines_response : sig
  type t = {
    next_page_token : string option;
        (** A token to request the next page of results. *)
    routines : Routine.t list option;
        (** Routines in the requested dataset. Unless read_mask is set in the request, only the following fields are populated: etag, project_id, dataset_id, routine_id, routine_type, creation_time, last_modified_time, language, and remote_function_options. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?next_page_token:string -> ?routines:Routine.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end
