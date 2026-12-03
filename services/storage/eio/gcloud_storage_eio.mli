(** Cloud Storage with Eio: {!Gcloud_storage.S} over [Gcloud_eio], in
    direct style (failures raise {!Gcloud_runtime.Error}), with Eio flows.

    {[
      let client = Gcloud_eio.Client.default conn in
      ignore (Gcloud_storage_eio.Objects.put_string client ~bucket ~name:"a.txt" "hello");
      Gcloud_storage_eio.Objects.get_string client ~bucket ~name:"a.txt"
    ]} *)

(** @inline *)
include
  Gcloud_storage.S
    with type 'a io = 'a
     and type client = Gcloud_eio.Client.t
     and type data = Gcloud_eio.Media.data

(** {1 Eio} *)

val to_seq : 'a stream -> 'a Seq.t
(** A listing as a sequence, fetching pages as it is consumed (in the
    fiber consuming it, which gets the exceptions). *)

val of_flow : ?length:int64 -> _ Eio.Flow.source -> data
(** Data to upload, read from a flow ([length]: how many bytes it gives, if
    known): [Objects.put client ~bucket ~name (of_flow src)]. *)

val get_flow :
  ?range:int64 * int64 option ->
  ?generation:int64 ->
  ?if_generation_match:int64 ->
  ?if_generation_not_match:int64 ->
  ?if_metageneration_match:int64 ->
  ?if_metageneration_not_match:int64 ->
  ?user_project:string ->
  client ->
  bucket:string ->
  name:string ->
  (Gcloud_media.media -> Eio.Flow.source_ty Eio.Resource.t -> 'a) ->
  'a option
(** [get_flow client ~bucket ~name f]: [f] with the object's data as a
    flow, as [Gcloud_eio.Media.download] gives it (resumed after failures;
    reading raises the error that ends the transfer, a CRC32C mismatch
    included); [None] if there is no such object. *)

val get_into :
  ?range:int64 * int64 option ->
  ?generation:int64 ->
  ?if_generation_match:int64 ->
  ?if_generation_not_match:int64 ->
  ?if_metageneration_match:int64 ->
  ?if_metageneration_not_match:int64 ->
  ?user_project:string ->
  client ->
  bucket:string ->
  name:string ->
  _ Eio.Flow.sink ->
  Gcloud_media.media option
(** The object's data written to a sink; [None] if there is no such
    object. *)
