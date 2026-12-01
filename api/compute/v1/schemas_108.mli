(** Schemas (part 108): see {!Gcloud_compute_v1}. *)

module Expr : sig
  type t = {
    description : string option;
        (** Optional. Description of the expression. This is a longer text which describes the expression, e.g. when hovered over it in a UI. *)
    expression : string option;
        (** Textual representation of an expression in Common Expression Language syntax. *)
    location : string option;
        (** Optional. String indicating the location of the expression for error reporting, e.g. a file name and a position in the file. *)
    title : string option;
        (** Optional. Title for the expression, i.e. a short string describing its purpose. This can be used e.g. in UIs which allow to enter the expression. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?description:string ->
    ?expression:string ->
    ?location:string ->
    ?title:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
[@@ocaml.doc
  "Represents a textual expression in the Common Expression Language (CEL) \
   syntax. CEL is a C-like expression language. The syntax and semantics of \
   CEL are documented at https://github.com/google/cel-spec.\n\n\
   Example (Comparison):\n\n\
   {[\n\
   title: \"Summary size limit\"\n\
   description: \"Determines if a summary is less than 100 chars\"\n\
   expression: \"document.summary.size() < 100\"\n\
   ]}\n\n\
   Example (Equality):\n\n\
   {[\n\
   title: \"Requestor is owner\"\n\
   description: \"Determines if requestor is the document owner\"\n\
   expression: \"document.owner == request.auth.claims.email\"\n\
   ]}\n\n\
   Example (Logic):\n\n\
   {[\n\
   title: \"Public documents\"\n\
   description: \"Determine whether the document should be publicly visible\"\n\
   expression: \"document.type != 'private' && document.type != 'internal'\"\n\
   ]}\n\n\
   Example (Data Manipulation):\n\n\
   {[\n\
   title: \"Notification string\"\n\
   description: \"Create a notification string with a timestamp.\"\n\
   expression: \"'New message received at ' + string(document.create_time)\"\n\
   ]}\n\n\
   The exact variables and functions that may be referenced within an \
   expression are determined by the service that evaluates it. See the service \
   documentation for additional information.\n\n\
   @canonical Gcloud_compute_v1.Expr"]
