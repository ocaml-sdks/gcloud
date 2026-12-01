(** Schemas (part 64): see {!Gcloud_compute_v1}. *)

(** Configuration for a specific VM extension.

@canonical Gcloud_compute_v1.Vm_extension_policy_extension_policy *)
module Vm_extension_policy_extension_policy : sig
  type t = {
    pinned_version : string option;
        (** Optional. The specific version of the extension to install. If not set, the latest version is used. *)
    string_config : string option;
        (** Optional. String-based configuration data for the extension. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?pinned_version:string -> ?string_config:string -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** A LabelSelector is applied to a VM only if it matches all the specified labels.

@canonical Gcloud_compute_v1.Vm_extension_policy_label_selector *)
module Vm_extension_policy_label_selector : sig
  type t = {
    inclusion_labels : string Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Optional. A map of key-value pairs representing VM labels. VMs must \
           have all of the labels specified in this map to be selected \
           (logical AND).\n\n\
           e.g. If the [inclusion_labels] are \\{(\"key1\", \"value1\"), \
           (\"key2\", \"value2\")\\}, the VM labels must contain both \
           (\"key1\", \"value1\") and (\"key2\", \"value2\") to be selected. \
           If the VM labels are (\"key1\", \"value1\") and (\"something\", \
           \"else\"), it will not be selected.\n\n\
           If the map is empty, it's considered a match."]
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?inclusion_labels:string Gcloud_runtime.String_map.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Defines how to select VMs to apply a zone VM extension policy.

@canonical Gcloud_compute_v1.Vm_extension_policy_instance_selector *)
module Vm_extension_policy_instance_selector : sig
  type t = {
    label_selector : Vm_extension_policy_label_selector.t option;
        (** Optional. LabelSelector selects VMs based on their labels. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make : ?label_selector:Vm_extension_policy_label_selector.t -> unit -> t
  (** A {!type-t}, from its fields. *)
end

(** Optional. Output only. \[Output Only\] Current state of the policy: ACTIVE or DELETING.

@canonical Gcloud_compute_v1.Vm_extension_policy_state *)
module Vm_extension_policy_state : sig
  type t =
    | ACTIVE
        (** The policy is active and applied to matching VMs. Newly created VMs that match the policy will also receive the extension policy. *)
    | DELETING
        (** The policy is in the process of being deleted. After the extension is removed from all matching VMs, the policy will be deleted. *)
    | STATE_UNSPECIFIED  (** Default value. Do not use. *)
    | Other of string
        (** A value that was not known when these bindings were generated. *)

  val to_string : t -> string
  (** The JSON (and query string) representation. *)

  val of_string : string -> t

  val jsont : t Jsont.t
  (** JSON codec. *)
end

(** Represents a VM extension policy.

@canonical Gcloud_compute_v1.Vm_extension_policy *)
module Vm_extension_policy : sig
  type t = {
    creation_timestamp : string option;
        (** Output only. \[Output Only\] Creation timestamp inRFC3339 text format. *)
    description : string option;
        (** An optional description of this resource. *)
    extension_policies :
      Vm_extension_policy_extension_policy.t Gcloud_runtime.String_map.t option;
        [@ocaml.doc
          "Required. A map of extension names (for example, \"ops-agent\") to \
           their corresponding policy configurations."]
    global_resource_link : string option;
        (** Optional. Output only. \[Output Only\] Link to the global policy that manages this zone policy, if applicable. *)
    id : int64 option;
        (** Output only. \[Output Only\] The unique identifier for the resource. This identifier is defined by the server. *)
    instance_selectors : Vm_extension_policy_instance_selector.t list option;
        (** Optional. Selectors to target VMs for this policy. VMs are selected if they match {e any} of the provided selectors (logical OR). If this list is empty, the policy applies to all VMs. *)
    kind : string option;
        (** Output only. \[Output Only\] Type of the resource. Alwayscompute#vmExtensionPolicy. Default: [compute#vmExtensionPolicy]. *)
    managed_by_global : bool option;
        (** Optional. Output only. \[Output Only\] Indicates if this policy is managed by a global policy. *)
    name : string option;
        (** Name of the resource. Provided by the client when the resource is created. The name must be 1-63 characters long, and comply withRFC1035. Specifically, the name must be 1-63 characters long and match the regular expression [[a-z]([-a-z0-9]*[a-z0-9])?] which means the first character must be a lowercase letter, and all following characters must be a dash, lowercase letter, or digit, except the last character, which cannot be a dash. Pattern: [[a-z](?:[-a-z0-9]{0,61}[a-z0-9])?]. *)
    priority : int option;
        (** Optional. Priority of this policy. Used to resolve conflicts when multiple policies apply to the same extension. The policy priority is an integer from 0 to 65535, inclusive. Lower integers indicate higher priorities. If you do not specify a priority when creating a rule, it is assigned a priority of 1000. If priorities are equal, the policy with the most recent creation timestamp takes precedence. *)
    self_link : string option;
        (** Output only. \[Output Only\] Server-defined fully-qualified URL for this resource. *)
    self_link_with_id : string option;
        (** Output only. \[Output Only\] Server-defined URL for this resource's resource id. *)
    state : Vm_extension_policy_state.t option;
        (** Optional. Output only. \[Output Only\] Current state of the policy: ACTIVE or DELETING. *)
    update_timestamp : string option;
        (** Output only. \[Output Only\] Update timestamp inRFC3339 text format. *)
  }

  val jsont : t Jsont.t
  (** JSON codec. *)

  val make :
    ?creation_timestamp:string ->
    ?description:string ->
    ?extension_policies:
      Vm_extension_policy_extension_policy.t Gcloud_runtime.String_map.t ->
    ?global_resource_link:string ->
    ?id:int64 ->
    ?instance_selectors:Vm_extension_policy_instance_selector.t list ->
    ?kind:string ->
    ?managed_by_global:bool ->
    ?name:string ->
    ?priority:int ->
    ?self_link:string ->
    ?self_link_with_id:string ->
    ?state:Vm_extension_policy_state.t ->
    ?update_timestamp:string ->
    unit ->
    t
  (** A {!type-t}, from its fields. *)
end
