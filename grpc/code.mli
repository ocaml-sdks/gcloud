(** gRPC status codes ([google.rpc.Code]). *)

type t =
  | Ok  (** 0 *)
  | Cancelled  (** 1 *)
  | Unknown  (** 2 *)
  | Invalid_argument  (** 3 *)
  | Deadline_exceeded  (** 4 *)
  | Not_found  (** 5 *)
  | Already_exists  (** 6 *)
  | Permission_denied  (** 7 *)
  | Resource_exhausted  (** 8 *)
  | Failed_precondition  (** 9 *)
  | Aborted  (** 10 *)
  | Out_of_range  (** 11 *)
  | Unimplemented  (** 12 *)
  | Internal  (** 13 *)
  | Unavailable  (** 14 *)
  | Data_loss  (** 15 *)
  | Unauthenticated  (** 16 *)

val to_int : t -> int

val of_int : int -> t
(** Codes outside 0–16 are [Unknown], as gRPC reads them. *)

val to_string : t -> string
(** The canonical name: [NOT_FOUND], [UNAVAILABLE]... *)

val of_string : string -> t option
(** The code of a canonical name ([status] of a
    {!Gcloud_runtime.api_error}). *)

val of_http_status : int -> t
(** The code of a response without [grpc-status] whose HTTP status is not
    200 (gRPC's [http-grpc-status-mapping.md]): 400 [Internal], 401
    [Unauthenticated], 403 [Permission_denied], 404 [Unimplemented], 429,
    502, 503 and 504 [Unavailable], anything else [Unknown]. *)

val pp : Format.formatter -> t -> unit
