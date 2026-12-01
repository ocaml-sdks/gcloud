(** Schemas (part 57): see {!Gcloud_compute_v1}. *)

(** A full or valid partial URL to a health check. For example, the following are valid URLs:

{ul
{- https://www.googleapis.com/compute/beta/projects/project-id/global/httpHealthChecks/health-check}
{- projects/project-id/global/httpHealthChecks/health-check}
{- global/httpHealthChecks/health-check}}

@canonical Gcloud_compute_v1.Health_check_reference *)
module Health_check_reference : sig
  type t = { health_check : string option }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?health_check:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end
