(** Schemas (part 23): see {!Gcloud_bigquery_v2}. *)

(** BigQuery-specific metadata about a location. This will be set on google.cloud.location.Location.metadata in Cloud Location API responses.

@canonical Gcloud_bigquery_v2.Location_metadata *)
module Location_metadata : sig
  type t = {
    legacy_location_id : string option;
        (** The legacy BigQuery location ID, e.g. “EU” for the “europe” location. This is for any API consumers that need the legacy “US” and “EU” locations. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?legacy_location_id:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end
