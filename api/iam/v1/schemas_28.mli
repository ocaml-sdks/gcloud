(** Schemas (part 28): see {!Gcloud_iam_v1}. *)

(** Request message for RevokeWorkforcePoolSubjectSessions.

@canonical Gcloud_iam_v1.Revoke_workforce_pool_subject_sessions_request *)
module Revoke_workforce_pool_subject_sessions_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Request message for UndeleteWorkforcePoolSubject.

@canonical Gcloud_iam_v1.Undelete_workforce_pool_subject_request *)
module Undelete_workforce_pool_subject_request : sig
  type t = Jsont.json
  (** Arbitrary JSON object. *)

  val jsont : t Jsont.t
  (** JSON codec. *)
end
