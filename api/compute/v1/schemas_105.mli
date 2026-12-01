(** Schemas (part 105): see {!Gcloud_compute_v1}. *)

(** Represents a customer-supplied Signing Key used by Cloud CDN Signed URLs

@canonical Gcloud_compute_v1.Signed_url_key *)
module Signed_url_key : sig
  type t = {
    key_name : string option;
        (** Name of the key. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    key_value : string option;
        (** 128-bit key value used for signing the URL. The key value must be a validRFC 4648 Section 5 base64url encoded string. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?key_name:string -> ?key_value:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end
