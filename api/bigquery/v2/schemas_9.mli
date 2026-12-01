(** Schemas (part 9): see {!Gcloud_bigquery_v2}. *)

(** Aggregate metrics for classification/classifier models. For multi-class models, the metrics are either macro-averaged or micro-averaged. When macro-averaged, the metrics are calculated for each label and then an unweighted average is taken of those values. When micro-averaged, the metric is calculated globally by counting the total number of correctly predicted rows.

@canonical Gcloud_bigquery_v2.Aggregate_classification_metrics *)
module Aggregate_classification_metrics : sig
  type t = {
    accuracy : float option;
        (** Accuracy is the fraction of predictions given the correct label. For multiclass this is a micro-averaged metric. *)
    f1_score : float option;
        (** The F1 score is an average of recall and precision. For multiclass this is a macro-averaged metric. *)
    log_loss : float option;
        (** Logarithmic Loss. For multiclass this is a macro-averaged metric. *)
    precision : float option;
        (** Precision is the fraction of actual positive predictions that had positive actual labels. For multiclass this is a macro-averaged metric treating each class as a binary classifier. *)
    recall : float option;
        (** Recall is the fraction of actual positive labels that were given a positive prediction. For multiclass this is a macro-averaged metric. *)
    roc_auc : float option;
        (** Area Under a ROC Curve. For multiclass this is a macro-averaged metric. *)
    threshold : float option;
        (** Threshold at which the metrics are computed. For binary classification models this is the positive class threshold. For multi-class classification models this is the confidence threshold. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accuracy:float ->
    ?f1_score:float ->
    ?log_loss:float ->
    ?precision:float ->
    ?recall:float ->
    ?roc_auc:float ->
    ?threshold:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Arima coefficients.

@canonical Gcloud_bigquery_v2.Arima_coefficients *)
module Arima_coefficients : sig
  type t = {
    auto_regressive_coefficients : float list option;
        (** Auto-regressive coefficients, an array of double. *)
    intercept_coefficient : float option;
        (** Intercept coefficient, just a double not an array. *)
    moving_average_coefficients : float list option;
        (** Moving-average coefficients, an array of double. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?auto_regressive_coefficients:float list ->
    ?intercept_coefficient:float ->
    ?moving_average_coefficients:float list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** ARIMA model fitting metrics.

@canonical Gcloud_bigquery_v2.Arima_fitting_metrics *)
module Arima_fitting_metrics : sig
  type t = {
    aic : float option;  (** AIC. *)
    log_likelihood : float option;  (** Log-likelihood. *)
    variance : float option;  (** Variance. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?aic:float -> ?log_likelihood:float -> ?variance:float -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Arima order, can be used for both non-seasonal and seasonal parts.

@canonical Gcloud_bigquery_v2.Arima_order *)
module Arima_order : sig
  type t = {
    d : int64 option;  (** Order of the differencing part. *)
    p : int64 option;  (** Order of the autoregressive part. *)
    q : int64 option;  (** Order of the moving-average part. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?d:int64 -> ?p:int64 -> ?q:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [seasonalPeriods] member of {!Gcloud_bigquery_v2.Arima_single_model_forecasting_metrics.t}.

@canonical Gcloud_bigquery_v2.Arima_single_model_forecasting_metrics_seasonal_periods_item *)
module Arima_single_model_forecasting_metrics_seasonal_periods_item : sig
  type t =
    | SEASONAL_PERIOD_TYPE_UNSPECIFIED  (** Unspecified seasonal period. *)
    | NO_SEASONALITY  (** No seasonality *)
    | DAILY  (** Daily period, 24 hours. *)
    | WEEKLY  (** Weekly period, 7 days. *)
    | MONTHLY  (** Monthly period, 30 days or irregular. *)
    | QUARTERLY  (** Quarterly period, 90 days or irregular. *)
    | YEARLY  (** Yearly period, 365 days or irregular. *)
    | HOURLY  (** Hourly period, 1 hour. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Model evaluation metrics for a single ARIMA forecasting model.

@canonical Gcloud_bigquery_v2.Arima_single_model_forecasting_metrics *)
module Arima_single_model_forecasting_metrics : sig
  type t = {
    arima_fitting_metrics : Arima_fitting_metrics.t option;
        (** Arima fitting metrics. *)
    has_drift : bool option;
        (** Is arima model fitted with drift or not. It is always false when d is not 1. *)
    has_holiday_effect : bool option;
        (** If true, holiday_effect is a part of time series decomposition result. *)
    has_spikes_and_dips : bool option;
        (** If true, spikes_and_dips is a part of time series decomposition result. *)
    has_step_changes : bool option;
        (** If true, step_changes is a part of time series decomposition result. *)
    non_seasonal_order : Arima_order.t option;  (** Non-seasonal order. *)
    seasonal_periods :
      Arima_single_model_forecasting_metrics_seasonal_periods_item.t list option;
        (** Seasonal periods. Repeated because multiple periods are supported for one time series. *)
    time_series_id : string option;
        (** The time_series_id value for this time series. It will be one of the unique values from the time_series_id_column specified during ARIMA model training. Only present when time_series_id_column training option was used. *)
    time_series_ids : string list option;
        (** The tuple of time_series_ids identifying this time series. It will be one of the unique tuples of values present in the time_series_id_columns specified during ARIMA model training. Only present when time_series_id_columns training option was used and the order of values here are same as the order of time_series_id_columns. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?arima_fitting_metrics:Arima_fitting_metrics.t ->
    ?has_drift:bool ->
    ?has_holiday_effect:bool ->
    ?has_spikes_and_dips:bool ->
    ?has_step_changes:bool ->
    ?non_seasonal_order:Arima_order.t ->
    ?seasonal_periods:
      Arima_single_model_forecasting_metrics_seasonal_periods_item.t list ->
    ?time_series_id:string ->
    ?time_series_ids:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [seasonalPeriods] member of {!Gcloud_bigquery_v2.Arima_forecasting_metrics.t}.

@canonical Gcloud_bigquery_v2.Arima_forecasting_metrics_seasonal_periods_item *)
module Arima_forecasting_metrics_seasonal_periods_item : sig
  type t =
    | SEASONAL_PERIOD_TYPE_UNSPECIFIED  (** Unspecified seasonal period. *)
    | NO_SEASONALITY  (** No seasonality *)
    | DAILY  (** Daily period, 24 hours. *)
    | WEEKLY  (** Weekly period, 7 days. *)
    | MONTHLY  (** Monthly period, 30 days or irregular. *)
    | QUARTERLY  (** Quarterly period, 90 days or irregular. *)
    | YEARLY  (** Yearly period, 365 days or irregular. *)
    | HOURLY  (** Hourly period, 1 hour. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Model evaluation metrics for ARIMA forecasting models.

@canonical Gcloud_bigquery_v2.Arima_forecasting_metrics *)
module Arima_forecasting_metrics : sig
  type t = {
    arima_fitting_metrics : Arima_fitting_metrics.t list option;
        (** Arima model fitting metrics.

{b Deprecated.} *)
    arima_single_model_forecasting_metrics :
      Arima_single_model_forecasting_metrics.t list option;
        (** Repeated as there can be many metric sets (one for each model) in auto-arima and the large-scale case. *)
    has_drift : bool list option;
        (** Whether Arima model fitted with drift or not. It is always false when d is not 1.

{b Deprecated.} *)
    non_seasonal_order : Arima_order.t list option;
        (** Non-seasonal order.

{b Deprecated.} *)
    seasonal_periods :
      Arima_forecasting_metrics_seasonal_periods_item.t list option;
        (** Seasonal periods. Repeated because multiple periods are supported for one time series.

{b Deprecated.} *)
    time_series_id : string list option;
        (** Id to differentiate different time series for the large-scale case.

{b Deprecated.} *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?arima_fitting_metrics:Arima_fitting_metrics.t list ->
    ?arima_single_model_forecasting_metrics:
      Arima_single_model_forecasting_metrics.t list ->
    ?has_drift:bool list ->
    ?non_seasonal_order:Arima_order.t list ->
    ?seasonal_periods:Arima_forecasting_metrics_seasonal_periods_item.t list ->
    ?time_series_id:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [seasonalPeriods] member of {!Gcloud_bigquery_v2.Arima_model_info.t}.

@canonical Gcloud_bigquery_v2.Arima_model_info_seasonal_periods_item *)
module Arima_model_info_seasonal_periods_item : sig
  type t =
    | SEASONAL_PERIOD_TYPE_UNSPECIFIED  (** Unspecified seasonal period. *)
    | NO_SEASONALITY  (** No seasonality *)
    | DAILY  (** Daily period, 24 hours. *)
    | WEEKLY  (** Weekly period, 7 days. *)
    | MONTHLY  (** Monthly period, 30 days or irregular. *)
    | QUARTERLY  (** Quarterly period, 90 days or irregular. *)
    | YEARLY  (** Yearly period, 365 days or irregular. *)
    | HOURLY  (** Hourly period, 1 hour. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Arima model information.

@canonical Gcloud_bigquery_v2.Arima_model_info *)
module Arima_model_info : sig
  type t = {
    arima_coefficients : Arima_coefficients.t option;
        (** Arima coefficients. *)
    arima_fitting_metrics : Arima_fitting_metrics.t option;
        (** Arima fitting metrics. *)
    has_drift : bool option;
        (** Whether Arima model fitted with drift or not. It is always false when d is not 1. *)
    has_holiday_effect : bool option;
        (** If true, holiday_effect is a part of time series decomposition result. *)
    has_spikes_and_dips : bool option;
        (** If true, spikes_and_dips is a part of time series decomposition result. *)
    has_step_changes : bool option;
        (** If true, step_changes is a part of time series decomposition result. *)
    non_seasonal_order : Arima_order.t option;  (** Non-seasonal order. *)
    seasonal_periods : Arima_model_info_seasonal_periods_item.t list option;
        (** Seasonal periods. Repeated because multiple periods are supported for one time series. *)
    time_series_id : string option;
        (** The time_series_id value for this time series. It will be one of the unique values from the time_series_id_column specified during ARIMA model training. Only present when time_series_id_column training option was used. *)
    time_series_ids : string list option;
        (** The tuple of time_series_ids identifying this time series. It will be one of the unique tuples of values present in the time_series_id_columns specified during ARIMA model training. Only present when time_series_id_columns training option was used and the order of values here are same as the order of time_series_id_columns. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?arima_coefficients:Arima_coefficients.t ->
    ?arima_fitting_metrics:Arima_fitting_metrics.t ->
    ?has_drift:bool ->
    ?has_holiday_effect:bool ->
    ?has_spikes_and_dips:bool ->
    ?has_step_changes:bool ->
    ?non_seasonal_order:Arima_order.t ->
    ?seasonal_periods:Arima_model_info_seasonal_periods_item.t list ->
    ?time_series_id:string ->
    ?time_series_ids:string list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Type of the [seasonalPeriods] member of {!Gcloud_bigquery_v2.Arima_result.t}.

@canonical Gcloud_bigquery_v2.Arima_result_seasonal_periods_item *)
module Arima_result_seasonal_periods_item : sig
  type t =
    | SEASONAL_PERIOD_TYPE_UNSPECIFIED  (** Unspecified seasonal period. *)
    | NO_SEASONALITY  (** No seasonality *)
    | DAILY  (** Daily period, 24 hours. *)
    | WEEKLY  (** Weekly period, 7 days. *)
    | MONTHLY  (** Monthly period, 30 days or irregular. *)
    | QUARTERLY  (** Quarterly period, 90 days or irregular. *)
    | YEARLY  (** Yearly period, 365 days or irregular. *)
    | HOURLY  (** Hourly period, 1 hour. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** (Auto-)arima fitting result. Wrap everything in ArimaResult for easier refactoring if we want to use model-specific iteration results.

@canonical Gcloud_bigquery_v2.Arima_result *)
module Arima_result : sig
  type t = {
    arima_model_info : Arima_model_info.t list option;
        (** This message is repeated because there are multiple arima models fitted in auto-arima. For non-auto-arima model, its size is one. *)
    seasonal_periods : Arima_result_seasonal_periods_item.t list option;
        (** Seasonal periods. Repeated because multiple periods are supported for one time series. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?arima_model_info:Arima_model_info.t list ->
    ?seasonal_periods:Arima_result_seasonal_periods_item.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Confusion matrix for binary classification models.

@canonical Gcloud_bigquery_v2.Binary_confusion_matrix *)
module Binary_confusion_matrix : sig
  type t = {
    accuracy : float option;
        (** The fraction of predictions given the correct label. *)
    f1_score : float option;
        (** The equally weighted average of recall and precision. *)
    false_negatives : int64 option;
        (** Number of false samples predicted as false. *)
    false_positives : int64 option;
        (** Number of false samples predicted as true. *)
    positive_class_threshold : float option;
        (** Threshold value used when computing each of the following metric. *)
    precision : float option;
        (** The fraction of actual positive predictions that had positive actual labels. *)
    recall : float option;
        (** The fraction of actual positive labels that were given a positive prediction. *)
    true_negatives : int64 option;
        (** Number of true samples predicted as false. *)
    true_positives : int64 option;
        (** Number of true samples predicted as true. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?accuracy:float ->
    ?f1_score:float ->
    ?false_negatives:int64 ->
    ?false_positives:int64 ->
    ?positive_class_threshold:float ->
    ?precision:float ->
    ?recall:float ->
    ?true_negatives:int64 ->
    ?true_positives:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Evaluation metrics for binary classification/classifier models.

@canonical Gcloud_bigquery_v2.Binary_classification_metrics *)
module Binary_classification_metrics : sig
  type t = {
    aggregate_classification_metrics :
      Aggregate_classification_metrics.t option;
        (** Aggregate classification metrics. *)
    binary_confusion_matrix_list : Binary_confusion_matrix.t list option;
        (** Binary confusion matrix at multiple thresholds. *)
    negative_label : string option;
        (** Label representing the negative class. *)
    positive_label : string option;
        (** Label representing the positive class. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?aggregate_classification_metrics:Aggregate_classification_metrics.t ->
    ?binary_confusion_matrix_list:Binary_confusion_matrix.t list ->
    ?negative_label:string ->
    ?positive_label:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Represents the count of a single category within the cluster.

@canonical Gcloud_bigquery_v2.Category_count *)
module Category_count : sig
  type t = {
    category : string option;  (** The name of category. *)
    count : int64 option;
        (** The count of training samples matching the category within the cluster. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?category:string -> ?count:int64 -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Representative value of a categorical feature.

@canonical Gcloud_bigquery_v2.Categorical_value *)
module Categorical_value : sig
  type t = {
    category_counts : Category_count.t list option;
        [@ocaml.doc
          "Counts of all categories for the categorical feature. If there are \
           more than ten categories, we return top ten (by count) and return \
           one more CategoryCount with category \"{e OTHER}\" and count as \
           aggregate counts of remaining categories."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?category_counts:Category_count.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Representative value of a single feature within the cluster.

@canonical Gcloud_bigquery_v2.Feature_value *)
module Feature_value : sig
  type t = {
    categorical_value : Categorical_value.t option;
        (** The categorical feature value. *)
    feature_column : string option;  (** The feature column name. *)
    numerical_value : float option;
        (** The numerical feature value. This is the centroid value for this feature. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?categorical_value:Categorical_value.t ->
    ?feature_column:string ->
    ?numerical_value:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Message containing the information about one cluster.

@canonical Gcloud_bigquery_v2.Cluster *)
module Cluster : sig
  type t = {
    centroid_id : int64 option;  (** Centroid id. *)
    count : int64 option;
        (** Count of training data rows that were assigned to this cluster. *)
    feature_values : Feature_value.t list option;
        (** Values of highly variant features for this cluster. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?centroid_id:int64 ->
    ?count:int64 ->
    ?feature_values:Feature_value.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Information about a single cluster for clustering model.

@canonical Gcloud_bigquery_v2.Cluster_info *)
module Cluster_info : sig
  type t = {
    centroid_id : int64 option;  (** Centroid id. *)
    cluster_radius : float option;
        (** Cluster radius, the average distance from centroid to each point assigned to the cluster. *)
    cluster_size : int64 option;
        (** Cluster size, the total number of points assigned to the cluster. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?centroid_id:int64 ->
    ?cluster_radius:float ->
    ?cluster_size:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Evaluation metrics for clustering models.

@canonical Gcloud_bigquery_v2.Clustering_metrics *)
module Clustering_metrics : sig
  type t = {
    clusters : Cluster.t list option;  (** Information for all clusters. *)
    davies_bouldin_index : float option;  (** Davies-Bouldin index. *)
    mean_squared_distance : float option;
        (** Mean of squared distances between each sample to its cluster centroid. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?clusters:Cluster.t list ->
    ?davies_bouldin_index:float ->
    ?mean_squared_distance:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** A single entry in the confusion matrix.

@canonical Gcloud_bigquery_v2.Entry *)
module Entry : sig
  type t = {
    item_count : int64 option;
        (** Number of items being predicted as this label. *)
    predicted_label : string option;
        (** The predicted label. For confidence_threshold > 0, we will also add an entry indicating the number of items under the confidence threshold. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?item_count:int64 -> ?predicted_label:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A single row in the confusion matrix.

@canonical Gcloud_bigquery_v2.Row *)
module Row : sig
  type t = {
    actual_label : string option;  (** The original label of this row. *)
    entries : Entry.t list option;
        (** Info describing predicted label distribution. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?actual_label:string -> ?entries:Entry.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Confusion matrix for multi-class classification models.

@canonical Gcloud_bigquery_v2.Confusion_matrix *)
module Confusion_matrix : sig
  type t = {
    confidence_threshold : float option;
        (** Confidence threshold used when computing the entries of the confusion matrix. *)
    rows : Row.t list option;  (** One row per actual label. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?confidence_threshold:float -> ?rows:Row.t list -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Model evaluation metrics for dimensionality reduction models.

@canonical Gcloud_bigquery_v2.Dimensionality_reduction_metrics *)
module Dimensionality_reduction_metrics : sig
  type t = {
    total_explained_variance_ratio : float option;
        (** Total percentage of variance explained by the selected principal components. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?total_explained_variance_ratio:float -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Evaluation metrics for multi-class classification/classifier models.

@canonical Gcloud_bigquery_v2.Multi_class_classification_metrics *)
module Multi_class_classification_metrics : sig
  type t = {
    aggregate_classification_metrics :
      Aggregate_classification_metrics.t option;
        (** Aggregate classification metrics. *)
    confusion_matrix_list : Confusion_matrix.t list option;
        (** Confusion matrix at different thresholds. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?aggregate_classification_metrics:Aggregate_classification_metrics.t ->
    ?confusion_matrix_list:Confusion_matrix.t list ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Evaluation metrics used by weighted-ALS models specified by feedback_type=implicit.

@canonical Gcloud_bigquery_v2.Ranking_metrics *)
module Ranking_metrics : sig
  type t = {
    average_rank : float option;
        (** Determines the goodness of a ranking by computing the percentile rank from the predicted confidence and dividing it by the original rank. *)
    mean_average_precision : float option;
        (** Calculates a precision per user for all the items by ranking them and then averages all the precisions across all the users. *)
    mean_squared_error : float option;
        (** Similar to the mean squared error computed in regression and explicit recommendation models except instead of computing the rating directly, the output from evaluate is computed against a preference which is 1 or 0 depending on if the rating exists or not. *)
    normalized_discounted_cumulative_gain : float option;
        (** A metric to determine the goodness of a ranking calculated from the predicted confidence by comparing it to an ideal rank measured by the original ratings. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?average_rank:float ->
    ?mean_average_precision:float ->
    ?mean_squared_error:float ->
    ?normalized_discounted_cumulative_gain:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Evaluation metrics for regression and explicit feedback type matrix factorization models.

@canonical Gcloud_bigquery_v2.Regression_metrics *)
module Regression_metrics : sig
  type t = {
    mean_absolute_error : float option;  (** Mean absolute error. *)
    mean_squared_error : float option;  (** Mean squared error. *)
    mean_squared_log_error : float option;  (** Mean squared log error. *)
    median_absolute_error : float option;  (** Median absolute error. *)
    r_squared : float option;
        (** R^2 score. This corresponds to r2_score in ML.EVALUATE. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?mean_absolute_error:float ->
    ?mean_squared_error:float ->
    ?mean_squared_log_error:float ->
    ?median_absolute_error:float ->
    ?r_squared:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Evaluation metrics of a model. These are either computed on all training data or just the eval data based on whether eval data was used during training. These are not present for imported models.

@canonical Gcloud_bigquery_v2.Evaluation_metrics *)
module Evaluation_metrics : sig
  type t = {
    arima_forecasting_metrics : Arima_forecasting_metrics.t option;
        (** Populated for ARIMA models. *)
    binary_classification_metrics : Binary_classification_metrics.t option;
        (** Populated for binary classification/classifier models. *)
    clustering_metrics : Clustering_metrics.t option;
        (** Populated for clustering models. *)
    dimensionality_reduction_metrics :
      Dimensionality_reduction_metrics.t option;
        (** Evaluation metrics when the model is a dimensionality reduction model, which currently includes PCA. *)
    multi_class_classification_metrics :
      Multi_class_classification_metrics.t option;
        (** Populated for multi-class classification/classifier models. *)
    ranking_metrics : Ranking_metrics.t option;
        (** Populated for implicit feedback type matrix factorization models. *)
    regression_metrics : Regression_metrics.t option;
        (** Populated for regression models and explicit feedback type matrix factorization models. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?arima_forecasting_metrics:Arima_forecasting_metrics.t ->
    ?binary_classification_metrics:Binary_classification_metrics.t ->
    ?clustering_metrics:Clustering_metrics.t ->
    ?dimensionality_reduction_metrics:Dimensionality_reduction_metrics.t ->
    ?multi_class_classification_metrics:Multi_class_classification_metrics.t ->
    ?ranking_metrics:Ranking_metrics.t ->
    ?regression_metrics:Regression_metrics.t ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Booster type for boosted tree models.

@canonical Gcloud_bigquery_v2.Training_options_booster_type *)
module Training_options_booster_type : sig
  type t =
    | BOOSTER_TYPE_UNSPECIFIED  (** Unspecified booster type. *)
    | GBTREE  (** Gbtree booster. *)
    | DART  (** Dart booster. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Categorical feature encoding method.

@canonical Gcloud_bigquery_v2.Training_options_category_encoding_method *)
module Training_options_category_encoding_method : sig
  type t =
    | ENCODING_METHOD_UNSPECIFIED  (** Unspecified encoding method. *)
    | ONE_HOT_ENCODING  (** Applies one-hot encoding. *)
    | LABEL_ENCODING  (** Applies label encoding. *)
    | DUMMY_ENCODING  (** Applies dummy encoding. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Enums for color space, used for processing images in Object Table. See more details at https://www.tensorflow.org/io/tutorials/colorspace.

@canonical Gcloud_bigquery_v2.Training_options_color_space *)
module Training_options_color_space : sig
  type t =
    | COLOR_SPACE_UNSPECIFIED  (** Unspecified color space *)
    | RGB  (** RGB *)
    | HSV  (** HSV *)
    | YIQ  (** YIQ *)
    | YUV  (** YUV *)
    | GRAYSCALE  (** GRAYSCALE *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of normalization algorithm for boosted tree models using dart booster.

@canonical Gcloud_bigquery_v2.Training_options_dart_normalize_type *)
module Training_options_dart_normalize_type : sig
  type t =
    | DART_NORMALIZE_TYPE_UNSPECIFIED  (** Unspecified dart normalize type. *)
    | TREE  (** New trees have the same weight of each of dropped trees. *)
    | FOREST  (** New trees have the same weight of sum of dropped trees. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The data frequency of a time series.

@canonical Gcloud_bigquery_v2.Training_options_data_frequency *)
module Training_options_data_frequency : sig
  type t =
    | DATA_FREQUENCY_UNSPECIFIED  (** Default value. *)
    | AUTO_FREQUENCY  (** Automatically inferred from timestamps. *)
    | YEARLY  (** Yearly data. *)
    | QUARTERLY  (** Quarterly data. *)
    | MONTHLY  (** Monthly data. *)
    | WEEKLY  (** Weekly data. *)
    | DAILY  (** Daily data. *)
    | HOURLY  (** Hourly data. *)
    | PER_MINUTE  (** Per-minute data. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The data split type for training and evaluation, e.g. RANDOM.

@canonical Gcloud_bigquery_v2.Training_options_data_split_method *)
module Training_options_data_split_method : sig
  type t =
    | DATA_SPLIT_METHOD_UNSPECIFIED  (** Default value. *)
    | RANDOM  (** Splits data randomly. *)
    | CUSTOM  (** Splits data with the user provided tags. *)
    | SEQUENTIAL  (** Splits data sequentially. *)
    | NO_SPLIT  (** Data split will be skipped. *)
    | AUTO_SPLIT
        (** Splits data automatically: Uses NO_SPLIT if the data size is small. Otherwise uses RANDOM. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Distance type for clustering models.

@canonical Gcloud_bigquery_v2.Training_options_distance_type *)
module Training_options_distance_type : sig
  type t =
    | DISTANCE_TYPE_UNSPECIFIED  (** Default value. *)
    | EUCLIDEAN  (** Eculidean distance. *)
    | COSINE  (** Cosine distance. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Feedback type that specifies which algorithm to run for matrix factorization.

@canonical Gcloud_bigquery_v2.Training_options_feedback_type *)
module Training_options_feedback_type : sig
  type t =
    | FEEDBACK_TYPE_UNSPECIFIED  (** Default value. *)
    | IMPLICIT  (** Use weighted-als for implicit feedback problems. *)
    | EXPLICIT  (** Use nonweighted-als for explicit feedback problems. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The geographical region based on which the holidays are considered in time series modeling. If a valid value is specified, then holiday effects modeling is enabled.

@canonical Gcloud_bigquery_v2.Training_options_holiday_region *)
module Training_options_holiday_region : sig
  type t =
    | HOLIDAY_REGION_UNSPECIFIED  (** Holiday region unspecified. *)
    | GLOBAL  (** Global. *)
    | NA  (** North America. *)
    | JAPAC
        (** Japan and Asia Pacific: Korea, Greater China, India, Australia, and New Zealand. *)
    | EMEA  (** Europe, the Middle East and Africa. *)
    | LAC  (** Latin America and the Caribbean. *)
    | AE  (** United Arab Emirates *)
    | AR  (** Argentina *)
    | AT  (** Austria *)
    | AU  (** Australia *)
    | BE  (** Belgium *)
    | BR  (** Brazil *)
    | CA  (** Canada *)
    | CH  (** Switzerland *)
    | CL  (** Chile *)
    | CN  (** China *)
    | CO  (** Colombia *)
    | CS  (** Czechoslovakia *)
    | CZ  (** Czech Republic *)
    | DE  (** Germany *)
    | DK  (** Denmark *)
    | DZ  (** Algeria *)
    | EC  (** Ecuador *)
    | EE  (** Estonia *)
    | EG  (** Egypt *)
    | ES  (** Spain *)
    | FI  (** Finland *)
    | FR  (** France *)
    | GB  (** Great Britain (United Kingdom) *)
    | GR  (** Greece *)
    | HK  (** Hong Kong *)
    | HU  (** Hungary *)
    | ID  (** Indonesia *)
    | IE  (** Ireland *)
    | IL  (** Israel *)
    | IN  (** India *)
    | IR  (** Iran *)
    | IT  (** Italy *)
    | JP  (** Japan *)
    | KR  (** Korea (South) *)
    | LV  (** Latvia *)
    | MA  (** Morocco *)
    | MX  (** Mexico *)
    | MY  (** Malaysia *)
    | NG  (** Nigeria *)
    | NL  (** Netherlands *)
    | NO  (** Norway *)
    | NZ  (** New Zealand *)
    | PE  (** Peru *)
    | PH  (** Philippines *)
    | PK  (** Pakistan *)
    | PL  (** Poland *)
    | PT  (** Portugal *)
    | RO  (** Romania *)
    | RS  (** Serbia *)
    | RU  (** Russian Federation *)
    | SA  (** Saudi Arabia *)
    | SE  (** Sweden *)
    | SG  (** Singapore *)
    | SI  (** Slovenia *)
    | SK  (** Slovakia *)
    | TH  (** Thailand *)
    | TR  (** Turkey *)
    | TW  (** Taiwan *)
    | UA  (** Ukraine *)
    | US  (** United States *)
    | VE  (** Venezuela *)
    | VN  (** Vietnam *)
    | ZA  (** South Africa *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [holidayRegions] member of {!Gcloud_bigquery_v2.Training_options.t}.

@canonical Gcloud_bigquery_v2.Training_options_holiday_regions_item *)
module Training_options_holiday_regions_item : sig
  type t =
    | HOLIDAY_REGION_UNSPECIFIED  (** Holiday region unspecified. *)
    | GLOBAL  (** Global. *)
    | NA  (** North America. *)
    | JAPAC
        (** Japan and Asia Pacific: Korea, Greater China, India, Australia, and New Zealand. *)
    | EMEA  (** Europe, the Middle East and Africa. *)
    | LAC  (** Latin America and the Caribbean. *)
    | AE  (** United Arab Emirates *)
    | AR  (** Argentina *)
    | AT  (** Austria *)
    | AU  (** Australia *)
    | BE  (** Belgium *)
    | BR  (** Brazil *)
    | CA  (** Canada *)
    | CH  (** Switzerland *)
    | CL  (** Chile *)
    | CN  (** China *)
    | CO  (** Colombia *)
    | CS  (** Czechoslovakia *)
    | CZ  (** Czech Republic *)
    | DE  (** Germany *)
    | DK  (** Denmark *)
    | DZ  (** Algeria *)
    | EC  (** Ecuador *)
    | EE  (** Estonia *)
    | EG  (** Egypt *)
    | ES  (** Spain *)
    | FI  (** Finland *)
    | FR  (** France *)
    | GB  (** Great Britain (United Kingdom) *)
    | GR  (** Greece *)
    | HK  (** Hong Kong *)
    | HU  (** Hungary *)
    | ID  (** Indonesia *)
    | IE  (** Ireland *)
    | IL  (** Israel *)
    | IN  (** India *)
    | IR  (** Iran *)
    | IT  (** Italy *)
    | JP  (** Japan *)
    | KR  (** Korea (South) *)
    | LV  (** Latvia *)
    | MA  (** Morocco *)
    | MX  (** Mexico *)
    | MY  (** Malaysia *)
    | NG  (** Nigeria *)
    | NL  (** Netherlands *)
    | NO  (** Norway *)
    | NZ  (** New Zealand *)
    | PE  (** Peru *)
    | PH  (** Philippines *)
    | PK  (** Pakistan *)
    | PL  (** Poland *)
    | PT  (** Portugal *)
    | RO  (** Romania *)
    | RS  (** Serbia *)
    | RU  (** Russian Federation *)
    | SA  (** Saudi Arabia *)
    | SE  (** Sweden *)
    | SG  (** Singapore *)
    | SI  (** Slovenia *)
    | SK  (** Slovakia *)
    | TH  (** Thailand *)
    | TR  (** Turkey *)
    | TW  (** Taiwan *)
    | UA  (** Ukraine *)
    | US  (** United States *)
    | VE  (** Venezuela *)
    | VN  (** Vietnam *)
    | ZA  (** South Africa *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of the [hparamTuningObjectives] member of {!Gcloud_bigquery_v2.Training_options.t}.

@canonical Gcloud_bigquery_v2.Training_options_hparam_tuning_objectives_item *)
module Training_options_hparam_tuning_objectives_item : sig
  type t =
    | HPARAM_TUNING_OBJECTIVE_UNSPECIFIED  (** Unspecified evaluation metric. *)
    | MEAN_ABSOLUTE_ERROR
        (** Mean absolute error. mean_absolute_error = AVG(ABS(label - predicted)) *)
    | MEAN_SQUARED_ERROR
        (** Mean squared error. mean_squared_error = AVG(POW(label - predicted, 2)) *)
    | MEAN_SQUARED_LOG_ERROR
        (** Mean squared log error. mean_squared_log_error = AVG(POW(LN(1 + label) - LN(1 + predicted), 2)) *)
    | MEDIAN_ABSOLUTE_ERROR
        (** Mean absolute error. median_absolute_error = APPROX_QUANTILES(absolute_error, 2)\[OFFSET(1)\] *)
    | R_SQUARED
        (** R^2 score. This corresponds to r2_score in ML.EVALUATE. r_squared = 1 - SUM(squared_error)/(COUNT(label)*VAR_POP(label)) *)
    | EXPLAINED_VARIANCE
        (** Explained variance. explained_variance = 1 - VAR_POP(label_error)/VAR_POP(label) *)
    | PRECISION
        (** Precision is the fraction of actual positive predictions that had positive actual labels. For multiclass this is a macro-averaged metric treating each class as a binary classifier. *)
    | RECALL
        (** Recall is the fraction of actual positive labels that were given a positive prediction. For multiclass this is a macro-averaged metric. *)
    | ACCURACY
        (** Accuracy is the fraction of predictions given the correct label. For multiclass this is a globally micro-averaged metric. *)
    | F1_SCORE
        (** The F1 score is an average of recall and precision. For multiclass this is a macro-averaged metric. *)
    | LOG_LOSS
        (** Logarithmic Loss. For multiclass this is a macro-averaged metric. *)
    | ROC_AUC
        (** Area Under an ROC Curve. For multiclass this is a macro-averaged metric. *)
    | DAVIES_BOULDIN_INDEX  (** Davies-Bouldin Index. *)
    | MEAN_AVERAGE_PRECISION  (** Mean Average Precision. *)
    | NORMALIZED_DISCOUNTED_CUMULATIVE_GAIN
        (** Normalized Discounted Cumulative Gain. *)
    | AVERAGE_RANK  (** Average Rank. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The method used to initialize the centroids for kmeans algorithm.

@canonical Gcloud_bigquery_v2.Training_options_kmeans_initialization_method *)
module Training_options_kmeans_initialization_method : sig
  type t =
    | KMEANS_INITIALIZATION_METHOD_UNSPECIFIED
        (** Unspecified initialization method. *)
    | RANDOM  (** Initializes the centroids randomly. *)
    | CUSTOM
        (** Initializes the centroids using data specified in kmeans_initialization_column. *)
    | KMEANS_PLUS_PLUS  (** Initializes with kmeans++. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The strategy to determine learn rate for the current iteration.

@canonical Gcloud_bigquery_v2.Training_options_learn_rate_strategy *)
module Training_options_learn_rate_strategy : sig
  type t =
    | LEARN_RATE_STRATEGY_UNSPECIFIED  (** Default value. *)
    | LINE_SEARCH  (** Use line search to determine learning rate. *)
    | CONSTANT  (** Use a constant learning rate. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Type of loss function used during training run.

@canonical Gcloud_bigquery_v2.Training_options_loss_type *)
module Training_options_loss_type : sig
  type t =
    | LOSS_TYPE_UNSPECIFIED  (** Default value. *)
    | MEAN_SQUARED_LOSS  (** Mean squared loss, used for linear regression. *)
    | MEAN_LOG_LOSS  (** Mean log loss, used for logistic regression. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The model registry.

@canonical Gcloud_bigquery_v2.Training_options_model_registry *)
module Training_options_model_registry : sig
  type t =
    | MODEL_REGISTRY_UNSPECIFIED  (** Default value. *)
    | VERTEX_AI  (** Vertex AI. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Optimization strategy for training linear regression models.

@canonical Gcloud_bigquery_v2.Training_options_optimization_strategy *)
module Training_options_optimization_strategy : sig
  type t =
    | OPTIMIZATION_STRATEGY_UNSPECIFIED  (** Default value. *)
    | BATCH_GRADIENT_DESCENT
        (** Uses an iterative batch gradient descent algorithm. *)
    | NORMAL_EQUATION
        (** Uses a normal equation to solve linear regression problem. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** The solver for PCA.

@canonical Gcloud_bigquery_v2.Training_options_pca_solver *)
module Training_options_pca_solver : sig
  type t =
    | UNSPECIFIED  (** Default value. *)
    | FULL  (** Full eigen-decoposition. *)
    | RANDOMIZED  (** Randomized SVD. *)
    | AUTO  (** Auto. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Specifies the reservation affinity type used to configure a Vertex AI resource. The default value is [NO_RESERVATION].

@canonical Gcloud_bigquery_v2.Training_options_reservation_affinity_type *)
module Training_options_reservation_affinity_type : sig
  type t =
    | RESERVATION_AFFINITY_TYPE_UNSPECIFIED  (** Default value. *)
    | NO_RESERVATION  (** No reservation. *)
    | ANY_RESERVATION  (** Any reservation. *)
    | SPECIFIC_RESERVATION  (** Specific reservation. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Tree construction algorithm for boosted tree models.

@canonical Gcloud_bigquery_v2.Training_options_tree_method *)
module Training_options_tree_method : sig
  type t =
    | TREE_METHOD_UNSPECIFIED  (** Unspecified tree method. *)
    | AUTO  (** Use heuristic to choose the fastest method. *)
    | EXACT  (** Exact greedy algorithm. *)
    | APPROX
        (** Approximate greedy algorithm using quantile sketch and gradient histogram. *)
    | HIST  (** Fast histogram optimized approximate greedy algorithm. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Options used in model training.

@canonical Gcloud_bigquery_v2.Training_options *)
module Training_options : sig
  type t = {
    activation_fn : string option;
        (** Activation function of the neural nets. *)
    adjust_step_changes : bool option;
        (** If true, detect step changes and make data adjustment in the input time series. *)
    approx_global_feature_contrib : bool option;
        (** Whether to use approximate feature contribution method in XGBoost model explanation for global explain. *)
    auto_arima : bool option;  (** Whether to enable auto ARIMA or not. *)
    auto_arima_max_order : int64 option;
        (** The max value of the sum of non-seasonal p and q. *)
    auto_arima_min_order : int64 option;
        (** The min value of the sum of non-seasonal p and q. *)
    auto_class_weights : bool option;
        (** Whether to calculate class weights automatically based on the popularity of each label. *)
    batch_size : int64 option;  (** Batch size for dnn models. *)
    booster_type : Training_options_booster_type.t option;
        (** Booster type for boosted tree models. *)
    budget_hours : float option;  (** Budget in hours for AutoML training. *)
    calculate_p_values : bool option;
        (** Whether or not p-value test should be computed for this model. Only available for linear and logistic regression models. *)
    category_encoding_method :
      Training_options_category_encoding_method.t option;
        (** Categorical feature encoding method. *)
    clean_spikes_and_dips : bool option;
        (** If true, clean spikes and dips in the input time series. *)
    color_space : Training_options_color_space.t option;
        (** Enums for color space, used for processing images in Object Table. See more details at https://www.tensorflow.org/io/tutorials/colorspace. *)
    colsample_bylevel : float option;
        (** Subsample ratio of columns for each level for boosted tree models. *)
    colsample_bynode : float option;
        (** Subsample ratio of columns for each node(split) for boosted tree models. *)
    colsample_bytree : float option;
        (** Subsample ratio of columns when constructing each tree for boosted tree models. *)
    contribution_metric : string option;
        (** The contribution metric. Applies to contribution analysis models. Allowed formats supported are for summable and summable ratio contribution metrics. These include expressions such as [SUM(x)] or [SUM(x)/SUM(y)], where x and y are column names from the base table. *)
    dart_normalize_type : Training_options_dart_normalize_type.t option;
        (** Type of normalization algorithm for boosted tree models using dart booster. *)
    data_frequency : Training_options_data_frequency.t option;
        (** The data frequency of a time series. *)
    data_split_column : string option;
        (** The column to split data with. This column won't be used as a feature. 1. When data_split_method is CUSTOM, the corresponding column should be boolean. The rows with true value tag are eval data, and the false are training data. 2. When data_split_method is SEQ, the first DATA_SPLIT_EVAL_FRACTION rows (from smallest to largest) in the corresponding column are used as training data, and the rest are eval data. It respects the order in Orderable data types: https://cloud.google.com/bigquery/docs/reference/standard-sql/data-types#data_type_properties *)
    data_split_eval_fraction : float option;
        (** The fraction of evaluation data over the whole input data. The rest of data will be used as training data. The format should be double. Accurate to two decimal places. Default value is 0.2. *)
    data_split_method : Training_options_data_split_method.t option;
        (** The data split type for training and evaluation, e.g. RANDOM. *)
    decompose_time_series : bool option;
        (** If true, perform decompose time series and save the results. *)
    dimension_id_columns : string list option;
        (** Optional. Names of the columns to slice on. Applies to contribution analysis models. *)
    distance_type : Training_options_distance_type.t option;
        (** Distance type for clustering models. *)
    dropout : float option;  (** Dropout probability for dnn models. *)
    early_stop : bool option;
        (** Whether to stop early when the loss doesn't improve significantly any more (compared to min_relative_progress). Used only for iterative training algorithms. *)
    enable_global_explain : bool option;
        (** If true, enable global explanation during training. *)
    endpoint_idle_ttl : string option;
        (** The idle TTL of the endpoint before the resources get destroyed. The default value is 6.5 hours. *)
    feedback_type : Training_options_feedback_type.t option;
        (** Feedback type that specifies which algorithm to run for matrix factorization. *)
    fit_intercept : bool option;
        (** Whether the model should include intercept during model training. *)
    forecast_limit_lower_bound : float option;
        (** The forecast limit lower bound that was used during ARIMA model training with limits. To see more details of the algorithm: https://otexts.com/fpp2/limits.html *)
    forecast_limit_upper_bound : float option;
        (** The forecast limit upper bound that was used during ARIMA model training with limits. *)
    hidden_units : int64 list option;  (** Hidden units for dnn models. *)
    holiday_region : Training_options_holiday_region.t option;
        (** The geographical region based on which the holidays are considered in time series modeling. If a valid value is specified, then holiday effects modeling is enabled. *)
    holiday_regions : Training_options_holiday_regions_item.t list option;
        (** A list of geographical regions that are used for time series modeling. *)
    horizon : int64 option;
        (** The number of periods ahead that need to be forecasted. *)
    hparam_tuning_objectives :
      Training_options_hparam_tuning_objectives_item.t list option;
        (** The target evaluation metrics to optimize the hyperparameters for. *)
    hugging_face_model_id : string option;
        (** The id of a Hugging Face model. For example, [google/gemma-2-2b-it]. *)
    include_drift : bool option;
        (** Include drift when fitting an ARIMA model. *)
    initial_learn_rate : float option;
        (** Specifies the initial learning rate for the line search learn rate strategy. *)
    input_label_columns : string list option;
        (** Name of input label columns in training data. *)
    instance_weight_column : string option;
        (** Name of the instance weight column for training data. This column isn't be used as a feature. *)
    integrated_gradients_num_steps : int64 option;
        (** Number of integral steps for the integrated gradients explain method. *)
    is_test_column : string option;
        (** Name of the column used to determine the rows corresponding to control and test. Applies to contribution analysis models. *)
    item_column : string option;
        (** Item column specified for matrix factorization models. *)
    kmeans_initialization_column : string option;
        (** The column used to provide the initial centroids for kmeans algorithm when kmeans_initialization_method is CUSTOM. *)
    kmeans_initialization_method :
      Training_options_kmeans_initialization_method.t option;
        (** The method used to initialize the centroids for kmeans algorithm. *)
    l1_reg_activation : float option;
        (** L1 regularization coefficient to activations. *)
    l1_regularization : float option;  (** L1 regularization coefficient. *)
    l2_regularization : float option;  (** L2 regularization coefficient. *)
    label_class_weights : float Gcloud_runtime.String_map.t option;
        (** Weights associated with each label class, for rebalancing the training data. Only applicable for classification models. *)
    learn_rate : float option;
        (** Learning rate in training. Used only for iterative training algorithms. *)
    learn_rate_strategy : Training_options_learn_rate_strategy.t option;
        (** The strategy to determine learn rate for the current iteration. *)
    loss_type : Training_options_loss_type.t option;
        (** Type of loss function used during training run. *)
    machine_type : string option;
        (** The type of the machine used to deploy and serve the model. *)
    max_iterations : int64 option;
        (** The maximum number of iterations in training. Used only for iterative training algorithms. *)
    max_parallel_trials : int64 option;
        (** Maximum number of trials to run in parallel. *)
    max_replica_count : int64 option;
        (** The maximum number of machine replicas that will be deployed on an endpoint. The default value is equal to min_replica_count. *)
    max_time_series_length : int64 option;
        (** The maximum number of time points in a time series that can be used in modeling the trend component of the time series. Don't use this option with the [timeSeriesLengthFraction] or [minTimeSeriesLength] options. *)
    max_tree_depth : int64 option;
        (** Maximum depth of a tree for boosted tree models. *)
    min_apriori_support : float option;
        (** The apriori support minimum. Applies to contribution analysis models. *)
    min_relative_progress : float option;
        (** When early_stop is true, stops training when accuracy improvement is less than 'min_relative_progress'. Used only for iterative training algorithms. *)
    min_replica_count : int64 option;
        (** The minimum number of machine replicas that will be always deployed on an endpoint. This value must be greater than or equal to 1. The default value is 1. *)
    min_split_loss : float option;
        (** Minimum split loss for boosted tree models. *)
    min_time_series_length : int64 option;
        (** The minimum number of time points in a time series that are used in modeling the trend component of the time series. If you use this option you must also set the [timeSeriesLengthFraction] option. This training option ensures that enough time points are available when you use [timeSeriesLengthFraction] in trend modeling. This is particularly important when forecasting multiple time series in a single query using [timeSeriesIdColumn]. If the total number of time points is less than the [minTimeSeriesLength] value, then the query uses all available time points. *)
    min_tree_child_weight : int64 option;
        (** Minimum sum of instance weight needed in a child for boosted tree models. *)
    model_garden_model_name : string option;
        (** The name of a Vertex model garden publisher model. Format is [publishers/{publisher}/models/{model}@{optional_version_id}]. *)
    model_registry : Training_options_model_registry.t option;
        (** The model registry. *)
    model_uri : string option;
        (** Google Cloud Storage URI from which the model was imported. Only applicable for imported models. *)
    non_seasonal_order : Arima_order.t option;
        (** A specification of the non-seasonal part of the ARIMA model: the three components (p, d, q) are the AR order, the degree of differencing, and the MA order. *)
    num_clusters : int64 option;
        (** Number of clusters for clustering models. *)
    num_factors : int64 option;
        (** Num factors specified for matrix factorization models. *)
    num_parallel_tree : int64 option;
        (** Number of parallel trees constructed during each iteration for boosted tree models. *)
    num_principal_components : int64 option;
        (** Number of principal components to keep in the PCA model. Must be <= the number of features. *)
    num_trials : int64 option;
        (** Number of trials to run this hyperparameter tuning job. *)
    optimization_strategy : Training_options_optimization_strategy.t option;
        (** Optimization strategy for training linear regression models. *)
    optimizer : string option;
        (** Optimizer used for training the neural nets. *)
    pca_explained_variance_ratio : float option;
        (** The minimum ratio of cumulative explained variance that needs to be given by the PCA model. *)
    pca_solver : Training_options_pca_solver.t option;
        (** The solver for PCA. *)
    reservation_affinity_key : string option;
        (** Corresponds to the label key of a reservation resource used by Vertex AI. To target a SPECIFIC_RESERVATION by name, use [compute.googleapis.com/reservation-name] as the key and specify the name of your reservation as its value. *)
    reservation_affinity_type :
      Training_options_reservation_affinity_type.t option;
        (** Specifies the reservation affinity type used to configure a Vertex AI resource. The default value is [NO_RESERVATION]. *)
    reservation_affinity_values : string list option;
        (** Corresponds to the label values of a reservation resource used by Vertex AI. This must be the full resource name of the reservation or reservation block. *)
    sampled_shapley_num_paths : int64 option;
        (** Number of paths for the sampled Shapley explain method. *)
    scale_features : bool option;
        (** If true, scale the feature values by dividing the feature standard deviation. Currently only apply to PCA. *)
    standardize_features : bool option;
        (** Whether to standardize numerical features. Default to true. *)
    subsample : float option;
        (** Subsample fraction of the training data to grow tree to prevent overfitting for boosted tree models. *)
    tf_version : string option;
        (** Based on the selected TF version, the corresponding docker image is used to train external models. *)
    time_series_data_column : string option;
        (** Column to be designated as time series data for ARIMA model. *)
    time_series_id_column : string option;
        (** The time series id column that was used during ARIMA model training. *)
    time_series_id_columns : string list option;
        (** The time series id columns that were used during ARIMA model training. *)
    time_series_length_fraction : float option;
        (** The fraction of the interpolated length of the time series that's used to model the time series trend component. All of the time points of the time series are used to model the non-trend component. This training option accelerates modeling training without sacrificing much forecasting accuracy. You can use this option with [minTimeSeriesLength] but not with [maxTimeSeriesLength]. *)
    time_series_timestamp_column : string option;
        (** Column to be designated as time series timestamp for ARIMA model. *)
    tree_method : Training_options_tree_method.t option;
        (** Tree construction algorithm for boosted tree models. *)
    trend_smoothing_window_size : int64 option;
        (** Smoothing window size for the trend component. When a positive value is specified, a center moving average smoothing is applied on the history trend. When the smoothing window is out of the boundary at the beginning or the end of the trend, the first element or the last element is padded to fill the smoothing window before the average is applied. *)
    user_column : string option;
        (** User column specified for matrix factorization models. *)
    vertex_ai_model_version_aliases : string list option;
        (** The version aliases to apply in Vertex AI model registry. Always overwrite if the version aliases exists in a existing model. *)
    wals_alpha : float option;
        (** Hyperparameter for matrix factoration when implicit feedback type is specified. *)
    warm_start : bool option;
        (** Whether to train a model from the last checkpoint. *)
    xgboost_version : string option;
        (** User-selected XGBoost versions for training of XGBoost models. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?activation_fn:string ->
    ?adjust_step_changes:bool ->
    ?approx_global_feature_contrib:bool ->
    ?auto_arima:bool ->
    ?auto_arima_max_order:int64 ->
    ?auto_arima_min_order:int64 ->
    ?auto_class_weights:bool ->
    ?batch_size:int64 ->
    ?booster_type:Training_options_booster_type.t ->
    ?budget_hours:float ->
    ?calculate_p_values:bool ->
    ?category_encoding_method:Training_options_category_encoding_method.t ->
    ?clean_spikes_and_dips:bool ->
    ?color_space:Training_options_color_space.t ->
    ?colsample_bylevel:float ->
    ?colsample_bynode:float ->
    ?colsample_bytree:float ->
    ?contribution_metric:string ->
    ?dart_normalize_type:Training_options_dart_normalize_type.t ->
    ?data_frequency:Training_options_data_frequency.t ->
    ?data_split_column:string ->
    ?data_split_eval_fraction:float ->
    ?data_split_method:Training_options_data_split_method.t ->
    ?decompose_time_series:bool ->
    ?dimension_id_columns:string list ->
    ?distance_type:Training_options_distance_type.t ->
    ?dropout:float ->
    ?early_stop:bool ->
    ?enable_global_explain:bool ->
    ?endpoint_idle_ttl:string ->
    ?feedback_type:Training_options_feedback_type.t ->
    ?fit_intercept:bool ->
    ?forecast_limit_lower_bound:float ->
    ?forecast_limit_upper_bound:float ->
    ?hidden_units:int64 list ->
    ?holiday_region:Training_options_holiday_region.t ->
    ?holiday_regions:Training_options_holiday_regions_item.t list ->
    ?horizon:int64 ->
    ?hparam_tuning_objectives:
      Training_options_hparam_tuning_objectives_item.t list ->
    ?hugging_face_model_id:string ->
    ?include_drift:bool ->
    ?initial_learn_rate:float ->
    ?input_label_columns:string list ->
    ?instance_weight_column:string ->
    ?integrated_gradients_num_steps:int64 ->
    ?is_test_column:string ->
    ?item_column:string ->
    ?kmeans_initialization_column:string ->
    ?kmeans_initialization_method:
      Training_options_kmeans_initialization_method.t ->
    ?l1_reg_activation:float ->
    ?l1_regularization:float ->
    ?l2_regularization:float ->
    ?label_class_weights:float Gcloud_runtime.String_map.t ->
    ?learn_rate:float ->
    ?learn_rate_strategy:Training_options_learn_rate_strategy.t ->
    ?loss_type:Training_options_loss_type.t ->
    ?machine_type:string ->
    ?max_iterations:int64 ->
    ?max_parallel_trials:int64 ->
    ?max_replica_count:int64 ->
    ?max_time_series_length:int64 ->
    ?max_tree_depth:int64 ->
    ?min_apriori_support:float ->
    ?min_relative_progress:float ->
    ?min_replica_count:int64 ->
    ?min_split_loss:float ->
    ?min_time_series_length:int64 ->
    ?min_tree_child_weight:int64 ->
    ?model_garden_model_name:string ->
    ?model_registry:Training_options_model_registry.t ->
    ?model_uri:string ->
    ?non_seasonal_order:Arima_order.t ->
    ?num_clusters:int64 ->
    ?num_factors:int64 ->
    ?num_parallel_tree:int64 ->
    ?num_principal_components:int64 ->
    ?num_trials:int64 ->
    ?optimization_strategy:Training_options_optimization_strategy.t ->
    ?optimizer:string ->
    ?pca_explained_variance_ratio:float ->
    ?pca_solver:Training_options_pca_solver.t ->
    ?reservation_affinity_key:string ->
    ?reservation_affinity_type:Training_options_reservation_affinity_type.t ->
    ?reservation_affinity_values:string list ->
    ?sampled_shapley_num_paths:int64 ->
    ?scale_features:bool ->
    ?standardize_features:bool ->
    ?subsample:float ->
    ?tf_version:string ->
    ?time_series_data_column:string ->
    ?time_series_id_column:string ->
    ?time_series_id_columns:string list ->
    ?time_series_length_fraction:float ->
    ?time_series_timestamp_column:string ->
    ?tree_method:Training_options_tree_method.t ->
    ?trend_smoothing_window_size:int64 ->
    ?user_column:string ->
    ?vertex_ai_model_version_aliases:string list ->
    ?wals_alpha:float ->
    ?warm_start:bool ->
    ?xgboost_version:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The status of the trial.

@canonical Gcloud_bigquery_v2.Hparam_tuning_trial_status *)
module Hparam_tuning_trial_status : sig
  type t =
    | TRIAL_STATUS_UNSPECIFIED  (** Default value. *)
    | NOT_STARTED  (** Scheduled but not started. *)
    | RUNNING  (** Running state. *)
    | SUCCEEDED  (** The trial succeeded. *)
    | FAILED  (** The trial failed. *)
    | INFEASIBLE  (** The trial is infeasible due to the invalid params. *)
    | STOPPED_EARLY  (** Trial stopped early because it's not promising. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Training info of a trial in {{:https://cloud.google.com/bigquery-ml/docs/reference/standard-sql/bigqueryml-syntax-hp-tuning-overview} hyperparameter tuning} models.

@canonical Gcloud_bigquery_v2.Hparam_tuning_trial *)
module Hparam_tuning_trial : sig
  type t = {
    end_time_ms : int64 option;  (** Ending time of the trial. *)
    error_message : string option;
        (** Error message for FAILED and INFEASIBLE trial. *)
    eval_loss : float option;
        (** Loss computed on the eval data at the end of trial. *)
    evaluation_metrics : Evaluation_metrics.t option;
        (** Evaluation metrics of this trial calculated on the test data. Empty in Job API. *)
    hparam_tuning_evaluation_metrics : Evaluation_metrics.t option;
        (** Hyperparameter tuning evaluation metrics of this trial calculated on the eval data. Unlike evaluation_metrics, only the fields corresponding to the hparam_tuning_objectives are set. *)
    hparams : Training_options.t option;
        (** The hyperprameters selected for this trial. *)
    start_time_ms : int64 option;  (** Starting time of the trial. *)
    status : Hparam_tuning_trial_status.t option;
        (** The status of the trial. *)
    training_loss : float option;
        (** Loss computed on the training data at the end of trial. *)
    trial_id : int64 option;  (** 1-based index of the trial. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?end_time_ms:int64 ->
    ?error_message:string ->
    ?eval_loss:float ->
    ?evaluation_metrics:Evaluation_metrics.t ->
    ?hparam_tuning_evaluation_metrics:Evaluation_metrics.t ->
    ?hparams:Training_options.t ->
    ?start_time_ms:int64 ->
    ?status:Hparam_tuning_trial_status.t ->
    ?training_loss:float ->
    ?trial_id:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Principal component infos, used only for eigen decomposition based models, e.g., PCA. Ordered by explained_variance in the descending order.

@canonical Gcloud_bigquery_v2.Principal_component_info *)
module Principal_component_info : sig
  type t = {
    cumulative_explained_variance_ratio : float option;
        (** The explained_variance is pre-ordered in the descending order to compute the cumulative explained variance ratio. *)
    explained_variance : float option;
        (** Explained variance by this principal component, which is simply the eigenvalue. *)
    explained_variance_ratio : float option;
        (** Explained_variance over the total explained variance. *)
    principal_component_id : int64 option;  (** Id of the principal component. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?cumulative_explained_variance_ratio:float ->
    ?explained_variance:float ->
    ?explained_variance_ratio:float ->
    ?principal_component_id:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Information about a single iteration of the training run.

@canonical Gcloud_bigquery_v2.Iteration_result *)
module Iteration_result : sig
  type t = {
    arima_result : Arima_result.t option;  (** Arima result. *)
    cluster_infos : Cluster_info.t list option;
        (** Information about top clusters for clustering models. *)
    duration_ms : int64 option;
        (** Time taken to run the iteration in milliseconds. *)
    eval_loss : float option;
        (** Loss computed on the eval data at the end of iteration. *)
    index : int option;  (** Index of the iteration, 0 based. *)
    learn_rate : float option;  (** Learn rate used for this iteration. *)
    principal_component_infos : Principal_component_info.t list option;
        (** The information of the principal components. *)
    training_loss : float option;
        (** Loss computed on the training data at the end of iteration. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?arima_result:Arima_result.t ->
    ?cluster_infos:Cluster_info.t list ->
    ?duration_ms:int64 ->
    ?eval_loss:float ->
    ?index:int ->
    ?learn_rate:float ->
    ?principal_component_infos:Principal_component_info.t list ->
    ?training_loss:float ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** Id path of a model.

@canonical Gcloud_bigquery_v2.Model_reference *)
module Model_reference : sig
  type t = {
    dataset_id : string option;
        (** Required. The ID of the dataset containing this model. *)
    model_id : string option;
        (** Required. The ID of the model. The ID must contain only letters (a-z, A-Z), numbers (0-9), or underscores (_). The maximum length is 1,024 characters. *)
    project_id : string option;
        (** Required. The ID of the project containing this model. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?dataset_id:string -> ?model_id:string -> ?project_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end
