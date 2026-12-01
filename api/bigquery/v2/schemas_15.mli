(** Schemas (part 15): see {!Gcloud_bigquery_v2}. *)

(**/**)

module Encryption_configuration = Schemas_3.Encryption_configuration
module Evaluation_metrics = Schemas_9.Evaluation_metrics
module Hparam_tuning_trial = Schemas_9.Hparam_tuning_trial
module Iteration_result = Schemas_9.Iteration_result
module Model_reference = Schemas_9.Model_reference
module Standard_sql_data_type = Schemas_10.Standard_sql_data_type
module Standard_sql_field = Schemas_10.Standard_sql_field
module Table_reference = Schemas_3.Table_reference
module Training_options = Schemas_9.Training_options

(**/**)

(** Data split result. This contains references to the training and evaluation data tables that were used to train the model.

@canonical Gcloud_bigquery_v2.Data_split_result *)
module Data_split_result : sig
  type t = {
    evaluation_table : Table_reference.t option;
        (** Table reference of the evaluation data after split. *)
    test_table : Table_reference.t option;
        (** Table reference of the test data after split. *)
    training_table : Table_reference.t option;
        (** Table reference of the training data after split. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?evaluation_table:Table_reference.t ->
    ?test_table:Table_reference.t ->
    ?training_table:Table_reference.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Discrete candidates of a double hyperparameter.

@canonical Gcloud_bigquery_v2.Double_candidates *)
module Double_candidates : sig
  type t = {
    candidates : float list option;
        (** Candidates for the double parameter in increasing order. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?candidates:float list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Range of a double hyperparameter.

@canonical Gcloud_bigquery_v2.Double_range *)
module Double_range : sig
  type t = {
    max : float option;  (** Max value of the double parameter. *)
    min : float option;  (** Min value of the double parameter. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?max:float -> ?min:float -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Search space for a double hyperparameter.

@canonical Gcloud_bigquery_v2.Double_hparam_search_space *)
module Double_hparam_search_space : sig
  type t = {
    candidates : Double_candidates.t option;
        (** Candidates of the double hyperparameter. *)
    range : Double_range.t option;  (** Range of the double hyperparameter. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?candidates:Double_candidates.t -> ?range:Double_range.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Explanation for a single feature.

@canonical Gcloud_bigquery_v2.Explanation *)
module Explanation : sig
  type t = {
    attribution : float option;  (** Attribution of feature. *)
    feature_name : string option;
        (** The full feature name. For non-numerical features, will be formatted like [.]. Overall size of feature name will always be truncated to first 120 characters. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?attribution:float -> ?feature_name:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Global explanations containing the top most important features after training.

@canonical Gcloud_bigquery_v2.Global_explanation *)
module Global_explanation : sig
  type t = {
    class_label : string option;
        (** Class label for this set of global explanations. Will be empty/null for binary logistic and linear regression models. Sorted alphabetically in descending order. *)
    explanations : Explanation.t list option;
        (** A list of the top global explanations. Sorted by absolute value of attribution in descending order. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?class_label:string -> ?explanations:Explanation.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Search space for string and enum.

@canonical Gcloud_bigquery_v2.String_hparam_search_space *)
module String_hparam_search_space : sig
  type t = {
    candidates : string list option;
        (** Canididates for the string or enum parameter in lower case. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?candidates:string list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Discrete candidates of an int hyperparameter.

@canonical Gcloud_bigquery_v2.Int_candidates *)
module Int_candidates : sig
  type t = {
    candidates : int64 list option;
        (** Candidates for the int parameter in increasing order. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?candidates:int64 list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Range of an int hyperparameter.

@canonical Gcloud_bigquery_v2.Int_range *)
module Int_range : sig
  type t = {
    max : int64 option;  (** Max value of the int parameter. *)
    min : int64 option;  (** Min value of the int parameter. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?max:int64 -> ?min:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Search space for an int hyperparameter.

@canonical Gcloud_bigquery_v2.Int_hparam_search_space *)
module Int_hparam_search_space : sig
  type t = {
    candidates : Int_candidates.t option;
        (** Candidates of the int hyperparameter. *)
    range : Int_range.t option;  (** Range of the int hyperparameter. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?candidates:Int_candidates.t -> ?range:Int_range.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** An array of int.

@canonical Gcloud_bigquery_v2.Int_array *)
module Int_array : sig
  type t = { elements : int64 list option  (** Elements in the int array. *) }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?elements:int64 list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Search space for int array.

@canonical Gcloud_bigquery_v2.Int_array_hparam_search_space *)
module Int_array_hparam_search_space : sig
  type t = {
    candidates : Int_array.t list option;
        (** Candidates for the int array parameter. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?candidates:Int_array.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Hyperparameter search spaces. These should be a subset of training_options.

@canonical Gcloud_bigquery_v2.Hparam_search_spaces *)
module Hparam_search_spaces : sig
  type t = {
    activation_fn : String_hparam_search_space.t option;
        (** Activation functions of neural network models. *)
    batch_size : Int_hparam_search_space.t option;
        (** Mini batch sample size. *)
    booster_type : String_hparam_search_space.t option;
        (** Booster type for boosted tree models. *)
    colsample_bylevel : Double_hparam_search_space.t option;
        (** Subsample ratio of columns for each level for boosted tree models. *)
    colsample_bynode : Double_hparam_search_space.t option;
        (** Subsample ratio of columns for each node(split) for boosted tree models. *)
    colsample_bytree : Double_hparam_search_space.t option;
        (** Subsample ratio of columns when constructing each tree for boosted tree models. *)
    dart_normalize_type : String_hparam_search_space.t option;
        (** Dart normalization type for boosted tree models. *)
    dropout : Double_hparam_search_space.t option;
        (** Dropout probability for dnn model training and boosted tree models using dart booster. *)
    hidden_units : Int_array_hparam_search_space.t option;
        (** Hidden units for neural network models. *)
    l1_reg : Double_hparam_search_space.t option;
        (** L1 regularization coefficient. *)
    l2_reg : Double_hparam_search_space.t option;
        (** L2 regularization coefficient. *)
    learn_rate : Double_hparam_search_space.t option;
        (** Learning rate of training jobs. *)
    max_tree_depth : Int_hparam_search_space.t option;
        (** Maximum depth of a tree for boosted tree models. *)
    min_split_loss : Double_hparam_search_space.t option;
        (** Minimum split loss for boosted tree models. *)
    min_tree_child_weight : Int_hparam_search_space.t option;
        (** Minimum sum of instance weight needed in a child for boosted tree models. *)
    num_clusters : Int_hparam_search_space.t option;
        (** Number of clusters for k-means. *)
    num_factors : Int_hparam_search_space.t option;
        (** Number of latent factors to train on. *)
    num_parallel_tree : Int_hparam_search_space.t option;
        (** Number of parallel trees for boosted tree models. *)
    optimizer : String_hparam_search_space.t option;
        (** Optimizer of TF models. *)
    subsample : Double_hparam_search_space.t option;
        (** Subsample the training data to grow tree to prevent overfitting for boosted tree models. *)
    tree_method : String_hparam_search_space.t option;
        (** Tree construction algorithm for boosted tree models. *)
    wals_alpha : Double_hparam_search_space.t option;
        (** Hyperparameter for matrix factoration when implicit feedback type is specified. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?activation_fn:String_hparam_search_space.t ->
    ?batch_size:Int_hparam_search_space.t ->
    ?booster_type:String_hparam_search_space.t ->
    ?colsample_bylevel:Double_hparam_search_space.t ->
    ?colsample_bynode:Double_hparam_search_space.t ->
    ?colsample_bytree:Double_hparam_search_space.t ->
    ?dart_normalize_type:String_hparam_search_space.t ->
    ?dropout:Double_hparam_search_space.t ->
    ?hidden_units:Int_array_hparam_search_space.t ->
    ?l1_reg:Double_hparam_search_space.t ->
    ?l2_reg:Double_hparam_search_space.t ->
    ?learn_rate:Double_hparam_search_space.t ->
    ?max_tree_depth:Int_hparam_search_space.t ->
    ?min_split_loss:Double_hparam_search_space.t ->
    ?min_tree_child_weight:Int_hparam_search_space.t ->
    ?num_clusters:Int_hparam_search_space.t ->
    ?num_factors:Int_hparam_search_space.t ->
    ?num_parallel_tree:Int_hparam_search_space.t ->
    ?optimizer:String_hparam_search_space.t ->
    ?subsample:Double_hparam_search_space.t ->
    ?tree_method:String_hparam_search_space.t ->
    ?wals_alpha:Double_hparam_search_space.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Output only. Type of the model resource.

@canonical Gcloud_bigquery_v2.Model_model_type *)
module Model_model_type : sig
  type t =
    | MODEL_TYPE_UNSPECIFIED  (** Default value. *)
    | LINEAR_REGRESSION  (** Linear regression model. *)
    | LOGISTIC_REGRESSION
        (** Logistic regression based classification model. *)
    | KMEANS  (** K-means clustering model. *)
    | MATRIX_FACTORIZATION  (** Matrix factorization model. *)
    | DNN_CLASSIFIER  (** DNN classifier model. *)
    | TENSORFLOW  (** An imported TensorFlow model. *)
    | DNN_REGRESSOR  (** DNN regressor model. *)
    | XGBOOST  (** An imported XGBoost model. *)
    | BOOSTED_TREE_REGRESSOR  (** Boosted tree regressor model. *)
    | BOOSTED_TREE_CLASSIFIER  (** Boosted tree classifier model. *)
    | ARIMA  (** ARIMA model. *)
    | AUTOML_REGRESSOR  (** AutoML Tables regression model. *)
    | AUTOML_CLASSIFIER  (** AutoML Tables classification model. *)
    | PCA  (** Prinpical Component Analysis model. *)
    | DNN_LINEAR_COMBINED_CLASSIFIER  (** Wide-and-deep classifier model. *)
    | DNN_LINEAR_COMBINED_REGRESSOR  (** Wide-and-deep regressor model. *)
    | AUTOENCODER  (** Autoencoder model. *)
    | ARIMA_PLUS  (** New name for the ARIMA model. *)
    | ARIMA_PLUS_XREG  (** ARIMA with external regressors. *)
    | RANDOM_FOREST_REGRESSOR  (** Random forest regressor model. *)
    | RANDOM_FOREST_CLASSIFIER  (** Random forest classifier model. *)
    | TENSORFLOW_LITE  (** An imported TensorFlow Lite model. *)
    | ONNX  (** An imported ONNX model. *)
    | TRANSFORM_ONLY
        (** Model to capture the columns and logic in the TRANSFORM clause along with statistics useful for ML analytic functions. *)
    | CONTRIBUTION_ANALYSIS  (** The contribution analysis model. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Output only. The remote service type for remote model.

@canonical Gcloud_bigquery_v2.Remote_model_info_remote_service_type *)
module Remote_model_info_remote_service_type : sig
  type t =
    | REMOTE_SERVICE_TYPE_UNSPECIFIED  (** Unspecified remote service type. *)
    | CLOUD_AI_TRANSLATE_V3
        (** V3 Cloud AI Translation API. See more details at \[Cloud Translation API\] (https://cloud.google.com/translate/docs/reference/rest). *)
    | CLOUD_AI_VISION_V1
        (** V1 Cloud AI Vision API See more details at \[Cloud Vision API\] (https://cloud.google.com/vision/docs/reference/rest). *)
    | CLOUD_AI_NATURAL_LANGUAGE_V1
        (** V1 Cloud AI Natural Language API. See more details at {{:https://cloud.google.com/natural-language/docs/reference/rest/v1/documents} REST Resource: documents}. *)
    | CLOUD_AI_SPEECH_TO_TEXT_V2
        (** V2 Speech-to-Text API. See more details at {{:https://cloud.google.com/speech-to-text/v2/docs} Google Cloud Speech-to-Text V2 API} *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Remote Model Info

@canonical Gcloud_bigquery_v2.Remote_model_info *)
module Remote_model_info : sig
  type t = {
    connection : string option;
        [@ocaml.doc
          "Output only. Fully qualified name of the user-provided connection \
           object of the remote model. Format: \
           [\"projects/{project_id}/locations/{location_id}/connections/{connection_id}\"]"]
    endpoint : string option;
        (** Output only. The endpoint for remote model. *)
    max_batching_rows : int64 option;
        (** Output only. Max number of rows in each batch sent to the remote service. If unset, the number of rows in each batch is set dynamically. *)
    remote_model_version : string option;
        (** Output only. The model version for LLM. *)
    remote_service_type : Remote_model_info_remote_service_type.t option;
        (** Output only. The remote service type for remote model. *)
    speech_recognizer : string option;
        (** Output only. The name of the speech recognizer to use for speech recognition. The expected format is [projects/{project}/locations/{location}/recognizers/{recognizer}]. Customers can specify this field at model creation. If not specified, a default recognizer [projects/{model project}/locations/global/recognizers/_] will be used. See more details at {{:https://cloud.google.com/speech-to-text/v2/docs/reference/rest/v2/projects.locations.recognizers} recognizers} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?connection:string ->
    ?endpoint:string ->
    ?max_batching_rows:int64 ->
    ?remote_model_version:string ->
    ?remote_service_type:Remote_model_info_remote_service_type.t ->
    ?speech_recognizer:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Information about a single training query run for the model.

@canonical Gcloud_bigquery_v2.Training_run *)
module Training_run : sig
  type t = {
    class_level_global_explanations : Global_explanation.t list option;
        (** Output only. Global explanation contains the explanation of top features on the class level. Applies to classification models only. *)
    data_split_result : Data_split_result.t option;
        (** Output only. Data split result of the training run. Only set when the input data is actually split. *)
    evaluation_metrics : Evaluation_metrics.t option;
        (** Output only. The evaluation metrics over training/eval data that were computed at the end of training. *)
    model_level_global_explanation : Global_explanation.t option;
        (** Output only. Global explanation contains the explanation of top features on the model level. Applies to both regression and classification models. *)
    results : Iteration_result.t list option;
        (** Output only. Output of each iteration run, results.size() <= max_iterations. *)
    start_time : string option;
        (** Output only. The start time of this training run. *)
    training_options : Training_options.t option;
        (** Output only. Options that were used for this training run, includes user specified and default options that were used. *)
    training_start_time : int64 option;
        (** Output only. The start time of this training run, in milliseconds since epoch.

{b Deprecated.} *)
    vertex_ai_model_id : string option;
        (** The model id in the {{:https://cloud.google.com/vertex-ai/docs/model-registry/introduction} Vertex AI Model Registry} for this training run. *)
    vertex_ai_model_version : string option;
        (** Output only. The model version in the {{:https://cloud.google.com/vertex-ai/docs/model-registry/introduction} Vertex AI Model Registry} for this training run. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?class_level_global_explanations:Global_explanation.t list ->
    ?data_split_result:Data_split_result.t ->
    ?evaluation_metrics:Evaluation_metrics.t ->
    ?model_level_global_explanation:Global_explanation.t ->
    ?results:Iteration_result.t list ->
    ?start_time:string ->
    ?training_options:Training_options.t ->
    ?training_start_time:int64 ->
    ?vertex_ai_model_id:string ->
    ?vertex_ai_model_version:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Information about a single transform column.

@canonical Gcloud_bigquery_v2.Transform_column *)
module Transform_column : sig
  type t = {
    name : string option;  (** Output only. Name of the column. *)
    transform_sql : string option;
        (** Output only. The SQL expression used in the column transform. *)
    type_ : Standard_sql_data_type.t option;
        (** Output only. Data type of the column after the transform. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?name:string ->
    ?transform_sql:string ->
    ?type_:Standard_sql_data_type.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [models] member of {!Gcloud_bigquery_v2.List_models_response.t}.

@canonical Gcloud_bigquery_v2.Model *)
module Model : sig
  type t = {
    best_trial_id : int64 option;
        (** The best trial_id across all training runs.

{b Deprecated.} *)
    creation_time : int64 option;
        (** Output only. The time when this model was created, in millisecs since the epoch. *)
    default_trial_id : int64 option;
        (** Output only. The default trial_id to use in TVFs when the trial_id is not passed in. For single-objective {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-hp-tuning-overview} hyperparameter tuning} models, this is the best trial ID. For multi-objective {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-hp-tuning-overview} hyperparameter tuning} models, this is the smallest trial ID among all Pareto optimal trials. *)
    description : string option;
        (** Optional. A user-friendly description of this model. *)
    encryption_configuration : Encryption_configuration.t option;
        (** Custom encryption configuration (e.g., Cloud KMS keys). This shows the encryption configuration of the model data while stored in BigQuery storage. This field can be used with PatchModel to update encryption key for an already encrypted model. *)
    etag : string option;  (** Output only. A hash of this resource. *)
    expiration_time : int64 option;
        (** Optional. The time when this model expires, in milliseconds since the epoch. If not present, the model will persist indefinitely. Expired models will be deleted and their storage reclaimed. The defaultTableExpirationMs property of the encapsulating dataset can be used to set a default expirationTime on newly created models. *)
    feature_columns : Standard_sql_field.t list option;
        (** Output only. Input feature columns for the model inference. If the model is trained with TRANSFORM clause, these are the input of the TRANSFORM clause. *)
    friendly_name : string option;
        (** Optional. A descriptive name for this model. *)
    hparam_search_spaces : Hparam_search_spaces.t option;
        (** Output only. All hyperparameter search spaces in this model. *)
    hparam_trials : Hparam_tuning_trial.t list option;
        (** Output only. Trials of a {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-hp-tuning-overview} hyperparameter tuning} model sorted by trial_id. *)
    label_columns : Standard_sql_field.t list option;
        [@ocaml.doc
          "Output only. Label columns that were used to train this model. The \
           output of the model will have a \"predicted_\" prefix to these \
           columns."]
    labels : string Gcloud_runtime.String_map.t option;
        (** The labels associated with this model. You can use these to organize and group your models. Label keys and values can be no longer than 63 characters, can only contain lowercase letters, numeric characters, underscores and dashes. International characters are allowed. Label values are optional. Label keys must start with a letter and each label in the list must have a different key. *)
    last_modified_time : int64 option;
        (** Output only. The time when this model was last modified, in millisecs since the epoch. *)
    location : string option;
        (** Output only. The geographic location where the model resides. This value is inherited from the dataset. *)
    model_reference : Model_reference.t option;
        (** Required. Unique identifier for this model. *)
    model_type : Model_model_type.t option;
        (** Output only. Type of the model resource. *)
    optimal_trial_ids : int64 list option;
        (** Output only. For single-objective {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-hp-tuning-overview} hyperparameter tuning} models, it only contains the best trial. For multi-objective {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-hp-tuning-overview} hyperparameter tuning} models, it contains all Pareto optimal trials sorted by trial_id. *)
    remote_model_info : Remote_model_info.t option;
        (** Output only. Remote model info *)
    training_runs : Training_run.t list option;
        (** Information for all training runs in increasing order of start_time. *)
    transform_columns : Transform_column.t list option;
        (** Output only. This field will be populated if a TRANSFORM clause was used to train a model. TRANSFORM clause (if used) takes feature_columns as input and outputs transform_columns. transform_columns then are used to train the model. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?best_trial_id:int64 ->
    ?creation_time:int64 ->
    ?default_trial_id:int64 ->
    ?description:string ->
    ?encryption_configuration:Encryption_configuration.t ->
    ?etag:string ->
    ?expiration_time:int64 ->
    ?feature_columns:Standard_sql_field.t list ->
    ?friendly_name:string ->
    ?hparam_search_spaces:Hparam_search_spaces.t ->
    ?hparam_trials:Hparam_tuning_trial.t list ->
    ?label_columns:Standard_sql_field.t list ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?last_modified_time:int64 ->
    ?location:string ->
    ?model_reference:Model_reference.t ->
    ?model_type:Model_model_type.t ->
    ?optimal_trial_ids:int64 list ->
    ?remote_model_info:Remote_model_info.t ->
    ?training_runs:Training_run.t list ->
    ?transform_columns:Transform_column.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Response format for a single page when listing BigQuery ML models.

@canonical Gcloud_bigquery_v2.List_models_response *)
module List_models_response : sig
  type t = {
    models : Model.t list option;
        (** Models in the requested dataset. Only the following fields are populated: model_reference, model_type, creation_time, last_modified_time and labels. *)
    next_page_token : string option;
        (** A token to request the next page of results. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?models:Model.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end
