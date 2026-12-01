# Member optionality: what option (c) would change (2026-12-01)

Input to PLAN 6.6. Every member stays an `option` for now (option (a)).
Option (c): members marked `Required.` or `Output only.` become plain
(absent decodes to the zero value), the others stay `option`; `make` keeps
every argument optional. Counted on the Discovery documents of
`gen/spec/VERSION` (`dev/tools/optionality.py`: the member descriptions
and annotations of each schema, top-level members only).

## Counts

| Schema | Members | `Required.` | `Output only.` / `readOnly` | `annotations.required` | lists, maps | plain under (c) | (c) + lists, maps |
|---|---:|---:|---:|---:|---:|---:|---:|
| `storage:v1` Bucket | 38 | 0 | 0 | 2 (`acl`, `name`) | 4 | 0 | 4 |
| `storage:v1` Object | 39 | 0 | 0 | 1 (`acl`) | 2 | 0 | 2 |
| `pubsub:v1` Topic | 11 | 1 (`name`) | 1 (`state`) | 0 | 3 | 2 | 5 |
| `pubsub:v1` Subscription | 22 | 2 (`name`, `topic`) | 3 | 0 | 3 | 5 | 8 |
| `compute:v1` Instance | 48 | 0 | 15 | 1 (`name`) | 6 | 15 | 21 |

- The description prefix `Output only.` (or Compute's `[Output Only]`) and
  `readOnly` agree on these five schemas: no member has one without the
  other.
- Storage has neither signal: (c) changes nothing there. Its
  `annotations.required` lists the methods that need a member in their
  request (`storage.buckets.insert` for `name`), not what responses carry.
- So (c) is mostly a Cloud-API (proto-generated) change: Pub/Sub 7 members
  of 33, Compute's Instance 15 of 48, Storage 0 of 77.

## Where the signals are wrong

Checked live, anonymously, on the public bucket `gcp-public-data-landsat`
(`buckets.get` and `objects.list`, each with and without
`projection=full`):

- `Bucket.acl` and `Object.acl` (`annotations.required`) are absent from
  every response, even with `projection=full`: an anonymous caller is not
  allowed to see ACLs. A required-for-insert member is not a
  present-in-responses member; (c) would decode them as `[]`, which reads as
  "no ACL" rather than "not shown".
- The bucket's response has 16 of its 38 members, an object 18 of 39:
  optional members are routinely absent, as expected.
- `Topic.satisfiesPzs` is "Optional. Reserved for future use. This field is
  set only in responses from the server": output only in all but the
  marker, so (c) would leave it an `option` (harmless).
- Not checked live: Pub/Sub and Compute (no credentials on this machine);
  whether a `Required.` member (`Topic.name`) can be absent from a response
  (e.g. under a `fields` mask, which the client may set) needs an
  authenticated call. With a field mask every member can be absent: under
  (c), `name = ""` would then be indistinguishable from a missing name.

## Before and after: `pubsub:v1` Topic (excerpt of the generated `.mli`)

Now (a):

```ocaml
module Topic : sig
  type t = {
    message_transforms : Message_transform.t list option;  (** Optional. ... *)
    labels : string Gcloud_runtime.String_map.t option;  (** Optional. ... *)
    kms_key_name : string option;  (** Optional. ... *)
    state : Topic_state.t option;  (** Output only. ... *)
    satisfies_pzs : bool option;  (** Optional. Reserved for future use. ... *)
    message_storage_policy : Message_storage_policy.t option;
    message_retention_duration : string option;
    name : string option;  (** Required. Identifier. The name of the topic. ... *)
    ...
  }
  val make : ?message_transforms:... -> ?state:Topic_state.t -> ... -> ?name:string -> unit -> t
end
```

Under (c), written by hand (the generator does not do (c)):

```ocaml
module Topic : sig
  type t = {
    message_transforms : Message_transform.t list option;
    labels : string Gcloud_runtime.String_map.t option;
    kms_key_name : string option;
    state : Topic_state.t;
        (** Output only. ... Absent: [STATE_UNSPECIFIED]. *)
    satisfies_pzs : bool option;
    message_storage_policy : Message_storage_policy.t option;
    message_retention_duration : string option;
    name : string;  (** Required. ... Absent: [""]. *)
    ...
  }
  val make : ?message_transforms:... -> ?state:Topic_state.t -> ... -> ?name:string -> unit -> t
  (* [make] unchanged: the same type is the body of [create] and of a
     partial [patch]. *)
end
```

What (c) needs from the generator: a zero value for enums (their first
value, proto3's default; the generator has none for named types today, it
keeps them strict), the encoder leaving a plain member out when it holds
its zero value and is output-only (as `enc_omit` does for Cloudflare's
read-only required members), and a decision on the `fields` mask case
above.
