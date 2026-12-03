(** Cloud Storage with Async: {!Gcloud_storage.S} over [Gcloud_async]
    (failures raise {!Gcloud_runtime.Error} to the current monitor), with
    pipes of results. *)

(** @inline *)
include
  Gcloud_storage.S
    with type 'a io = 'a Async_kernel.Deferred.t
     and type client = Gcloud_async.Client.t
     and type data = Gcloud_async.Media.data

(** {1 Pipes} *)

val to_pipe : 'a stream -> ('a, exn) result Async_kernel.Pipe.Reader.t
(** A listing as a pipe: [Ok] items, then, if a page cannot be fetched,
    [Error e] as the last element. Closing the pipe stops the fetching. *)

val of_pipe : ?length:int64 -> string Async_kernel.Pipe.Reader.t -> data
(** Data to upload, read from a pipe ([length]: how many bytes it gives, if
    known). *)

val get_pipe :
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
  (Gcloud_media.media * (string, exn) result Async_kernel.Pipe.Reader.t) option
  Async_kernel.Deferred.t
(** The object's data as a pipe, as [Gcloud_async.Media.download] gives it
    ([Ok] pieces, then [Error e] if the transfer fails after it started, a
    CRC32C mismatch included); [None] if there is no such object. *)
