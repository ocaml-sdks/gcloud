(** Schemas (part 50): see {!Gcloud_compute_v1}. *)

(** Exapool provisioned capacities for each SKU type

@canonical Gcloud_compute_v1.Storage_pool_exapool_provisioned_capacity_gb *)
module Storage_pool_exapool_provisioned_capacity_gb : sig
  type t = {
    capacity_optimized : int64 option;
        (** Size, in GiB, of provisioned capacity-optimized capacity for this Exapool *)
    read_optimized : int64 option;
        (** Size, in GiB, of provisioned read-optimized capacity for this Exapool *)
    write_optimized : int64 option;
        (** Size, in GiB, of provisioned write-optimized capacity for this Exapool *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?capacity_optimized:int64 ->
    ?read_optimized:int64 ->
    ?write_optimized:int64 ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
