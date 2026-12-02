(** Cloud Storage with Lwt: {!Gcloud_storage.S} over [Gcloud_lwt] (any of
    its backends; under js_of_ocaml with [openapi-lwt-js]), with Lwt
    streams.

    {[
      let* client = Gcloud_lwt.Client.default () in
      let* _ =
        Gcloud_storage_lwt.Objects.put_string client ~bucket ~name:"a.txt" "hello"
      in
      Gcloud_storage_lwt.Objects.get_string client ~bucket ~name:"a.txt"
    ]} *)

(** @inline *)
include
  Gcloud_storage.S
    with type 'a io = 'a Lwt.t
     and type client = Gcloud_lwt.Client.t
     and type data = Gcloud_lwt.Media.data

(** {1 Lwt streams} *)

val to_stream : 'a stream -> 'a Lwt_stream.t
(** A listing as a stream ([Objects.list ...], [Buckets.list ...]):
    reading it fails with the error that ends the listing. *)

val of_stream : ?length:int64 -> string Lwt_stream.t -> data
(** Data to upload, read from a stream ([length]: how many bytes it gives,
    if known): [Objects.put client ~bucket ~name (of_stream s)]. *)

val get_stream :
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
  (Gcloud_media.media * string Lwt_stream.t) option Lwt.t
(** The object's data as a stream, as [Gcloud_lwt.Media.download] gives it
    (resumed after failures; reading fails with the error that ends the
    transfer, a CRC32C mismatch included); [None] if there is no such
    object. Read it to the end: a stream left unread holds the transfer
    until its idle timeout. *)
