(** Schemas (part 1): see {!Gcloud_secretmanager_v1}. *)

(** A resource that represents a Google Cloud location.

@canonical Gcloud_secretmanager_v1.Location *)
module Location : sig
  type t = {
    display_name : string option;
        [@ocaml.doc
          "The friendly name for this location, typically a nearby city name. \
           For example, \"Tokyo\"."]
    labels : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Cross-service attributes for the location. For example \
           \\{\"cloud.googleapis.com/region\": \"us-east1\"\\}"]
    location_id : string option;
        [@ocaml.doc
          "The canonical id for this location. For example: [\"us-east1\"]."]
    metadata : Jsont.json Gcloud_runtime.String_map.t option;
        (** Service-specific metadata. For example the available capacity at the given location. *)
    name : string option;
        [@ocaml.doc
          "Resource name for the location, which may vary between \
           implementations. For example: \
           [\"projects/example-project/locations/us-east1\"]"]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?display_name:string ->
    ?labels:string Gcloud_runtime.String_map.t ->
    ?location_id:string ->
    ?metadata:Jsont.json Gcloud_runtime.String_map.t ->
    ?name:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end

(** The response message for Locations.ListLocations.

@canonical Gcloud_secretmanager_v1.List_locations_response *)
module List_locations_response : sig
  type t = {
    locations : Location.t list option;
        (** A list of locations that matches the specified filter in the request. *)
    next_page_token : string option;  (** The standard List next-page token. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?locations:Location.t list -> ?next_page_token:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end
