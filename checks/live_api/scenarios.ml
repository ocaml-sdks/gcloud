(* The live checks, once for every runner: Pub/Sub (topics, a
   subscription, publish, pull, acknowledge, topics listed by pages),
   Secret Manager (a secret, two versions, bytes read back, versions
   listed), Storage (two buckets listed by pages, merge patches of a bucket
   and of an object's metadata, folders renamed and deleted through
   long-running operations), BigQuery (a dataset's merge patch), Logging (read
   only: entries listed by pages, the token in the body; the _Default
   bucket), Cloud Run (a service created, listed, patched and deleted
   through typed long-running operations), and errors (404, 409, 400, 403
   from a disabled API). Presence (PLAN 6.6): plain members holding their
   zero value are absent from the raw responses and decode as zero, and no
   response, decoded and encoded back, loses a member (a zero the server
   sent would). Every resource is named gcloud-ocaml-check-RUNNER-RANDOM
   and deleted at the end, also on failure; what could not be deleted is
   printed. *)

module P = Gcloud_pubsub_v1
module Sm = Gcloud_secretmanager_v1
module S = Gcloud_storage_v1
module Crm = Gcloud_cloudresourcemanager_v3
module Lg = Gcloud_logging_v2
module Run = Gcloud_run_v2
module Bq = Gcloud_bigquery_v2
module G = Gcloud_runtime

module type RUNNER = sig
  type 'a io

  val name : string
  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val fail : exn -> 'a io
  val run : ?idempotent:bool -> 'a G.op -> 'a io
  val all : ('r, 'i) G.Page.t G.op -> 'i list io

  val fold_pages :
    ('a -> ('r, 'i) G.Page.t -> 'a io) -> 'a -> ('r, 'i) G.Page.t G.op -> 'a io

  val first_items : int -> ('r, 'i) G.Page.t G.op -> 'i list io
  (** Through the runner's iterator. *)

  val wait : 'a G.Operation.t -> 'a io
  val sleep : float -> unit io

  val run_in : location:string -> 'a G.op -> 'a io
  (** With a client of the same credentials made with [~location]. *)

  val upload : 'a Gcloud_media.upload -> string -> 'a io
  (** Through the runner's [Media.upload]. *)
end

let project () =
  match Sys.getenv_opt "GCLOUD_CHECK_PROJECT" with
  | Some p when p <> "" -> p
  | _ ->
      prerr_endline
        "Set GCLOUD_CHECK_PROJECT to the project to create and delete \
         resources in.";
      exit 2

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind
  let project = project ()
  let () = Random.self_init ()

  let prefix =
    Printf.sprintf "gcloud-ocaml-check-%s-%08x" R.name
      (Random.bits () land 0xffffffff)

  let pr fmt = Printf.printf (fmt ^^ "\n%!")

  let rec iter f = function
    | [] -> R.return ()
    | x :: l -> R.bind (f x) (fun () -> iter f l)

  (* Deletions to run at the end, last created first. *)
  let cleanups = ref []
  let on_cleanup what f = cleanups := (what, f) :: !cleanups

  (* Deleted already. *)
  let cleaned what = cleanups := List.filter (fun (w, _) -> w <> what) !cleanups
  let failures = ref 0

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (function G.Error e -> R.return (Error e) | e -> R.fail e)

  let cleanup () =
    let l = !cleanups in
    cleanups := [];
    iter
      (fun (what, f) ->
        let* r = attempt f in
        (match r with
        | Ok () -> pr "deleted %s" what
        | Error e ->
            incr failures;
            Format.printf "NOT DELETED %s: %a@." what G.pp_error e);
        R.return ())
      l

  let details (e : G.api_error) =
    List.iter
      (function
        | G.Details.Error_info i ->
            pr "    ErrorInfo: reason %s, domain %s, metadata keys %s" i.reason
              i.domain
              (String.concat "," (List.map fst i.metadata))
        | Bad_request l ->
            List.iter
              (fun (v : G.Details.field_violation) ->
                pr "    BadRequest: field %s: %s" v.field v.description)
              l
        | Help l ->
            List.iter
              (fun (l : G.Details.link) -> pr "    Help: %s" l.description)
              l
        | Localized_message m ->
            pr "    LocalizedMessage (%s): %s" m.locale m.message
        | Retry_info d -> pr "    RetryInfo: %gs" d
        | Quota_failure l ->
            pr "    QuotaFailure: %d violations" (List.length l)
        | Precondition_failure l ->
            pr "    PreconditionFailure: %d violations" (List.length l)
        | Resource_info r -> pr "    ResourceInfo: %s" r.resource_type
        | Request_info _ -> pr "    RequestInfo"
        | Debug_info _ -> pr "    DebugInfo"
        | Other j ->
            pr "    other detail: %s"
              (match j with
              | Jsont.Object (ms, _) -> (
                  match List.find_opt (fun ((n, _), _) -> n = "@type") ms with
                  | Some (_, Jsont.String (t, _)) -> t
                  | _ -> "?")
              | _ -> "?"))
      (G.Details.of_error e);
    List.iter
      (fun (i : G.error_item) ->
        pr "    errors[]: reason %s" (Option.value ~default:"-" i.reason))
      e.errors

  let expect_error what f =
    let* r = attempt f in
    (match r with
    | Ok _ ->
        incr failures;
        pr "%s: no error?!" what
    | Error e -> (
        Format.printf "%s: %a@." what G.pp_error e;
        match e with Api a -> details a | _ -> ()));
    R.return ()

  let check what ok =
    if not ok then incr failures;
    pr "%s: %s" what (if ok then "ok" else "MISMATCH")

  let is_zero : Jsont.json -> bool = function
    | String ("", _) | Bool (false, _) | Array ([], _) | Object ([], _) -> true
    | Number (x, _) -> x = 0.
    | _ -> false

  (* Two strings for the same instant or span (PLAN 6.7: re-encoding gives
     the same value, not the same text). *)
  let same_time x y =
    match (G.date_time_of_string x, G.date_time_of_string y) with
    | Ok a, Ok b -> Ptime.equal a b
    | _ -> (
        match (G.duration_of_string x, G.duration_of_string y) with
        | Ok a, Ok b -> Ptime.Span.equal a b
        | _ -> false)

  (* The generated types against real responses: the response as JSON,
     decoded with the operation's codec and encoded back; what differs
     (members the schema lacks, values written otherwise) is printed. *)
  let rec diff path (a : Jsont.json) (b : Jsont.json) acc =
    match (a, b) with
    | Object (ma, _), Object (mb, _) ->
        List.fold_left
          (fun acc ((n, _), va) ->
            let p = path ^ "." ^ n in
            match List.find_opt (fun ((n', _), _) -> n' = n) mb with
            | Some (_, vb) -> diff p va vb acc
            | None when is_zero va ->
                (* Plain members are not sent at zero: a server that sends
                   one contradicts PLAN 6.6 (or the member is unknown). *)
                (p ^ ": ZERO SENT by the server (or not in the schema)") :: acc
            | None -> (p ^ ": not in the schema") :: acc)
          acc ma
    | Array (la, _), Array (lb, _) when List.length la = List.length lb ->
        List.fold_left2 (fun acc x y -> diff (path ^ "[]") x y acc) acc la lb
    | String (x, _), String (y, _) when x = y -> acc
    | String (x, _), String (y, _) when same_time x y ->
        (* Timestamps and durations: the same value, written otherwise
           (UTC, the digits needed; protobuf's digits). *)
        (path ^ ": the same time, written otherwise (not a mismatch)") :: acc
    | Number (x, _), Number (y, _) when x = y -> acc
    | Bool (x, _), Bool (y, _) when x = y -> acc
    | Null _, Null _ -> acc
    | _ ->
        let kind = function
          | Jsont.Object _ -> "object"
          | Array _ -> "array"
          | String _ -> "string"
          | Number _ -> "number"
          | Bool _ -> "bool"
          | Null _ -> "null"
        in
        Printf.sprintf "%s: %s read back as %s" path (kind a) (kind b) :: acc

  let shape what (op : 'a G.op) =
    match op.response with
    | G.Json codec ->
        let* raw = R.run { op with response = G.Json Jsont.json } in
        let back =
          match Jsont.Json.decode codec raw with
          | Error e -> Error ("does not decode: " ^ e)
          | Ok v -> (
              match Jsont.Json.encode codec v with
              | Ok j -> Ok j
              | Error e -> Error ("does not encode: " ^ e))
        in
        (match back with
        | Error e ->
            incr failures;
            pr "shape of %s: %s" what e
        | Ok back ->
            let note = ": the same time, written otherwise (not a mismatch)" in
            let times, l =
              List.partition
                (String.ends_with ~suffix:note)
                (List.sort_uniq compare (diff "" raw back []))
            in
            let times =
              List.map
                (fun d -> String.sub d 0 (String.length d - String.length note))
                times
            in
            (match l with
            | [] -> pr "shape of %s: as generated" what
            | l ->
                List.iter
                  (fun d ->
                    if String.ends_with ~suffix:"(or not in the schema)" d then
                      incr failures;
                    pr "shape of %s: %s" what d)
                  l);
            if times <> [] then
              pr "shape of %s: same times, written otherwise: %s" what
                (String.concat ", " times));
        R.return ()
    | _ -> R.return ()

  (* A response, as JSON and decoded. *)
  let fetch (op : 'a G.op) =
    match op.response with
    | G.Json codec -> (
        let* raw = R.run { op with response = G.Json Jsont.json } in
        match Jsont.Json.decode codec raw with
        | Ok v -> R.return (raw, v)
        | Error e -> R.fail (Failure e))
    | _ -> R.fail (Failure "not a JSON response")

  let members_of (j : Jsont.json) =
    match j with
    | Object (ms, _) -> List.map (fun ((n, _), _) -> n) ms
    | _ -> []

  (* Presence: plain members at zero, by JSON name and whether their
     decoded value is the zero, are absent from the response. *)
  let zeros what raw (l : (string * bool) list) =
    let present = members_of raw in
    let bad =
      List.filter_map
        (fun (n, zero) ->
          if List.mem n present then Some (n ^ " present")
          else if not zero then Some (n ^ " not decoded as zero")
          else None)
        l
    in
    check
      (Printf.sprintf "%s: plain members at zero absent, decoded as zero (%s)"
         what
         (String.concat ", " (List.map fst l)))
      (bad = []);
    if bad <> [] then pr "  %s" (String.concat "; " bad)

  let enum_s codec v =
    match Jsont_bytesrw.encode_string codec v with Ok j -> j | Error _ -> "?"

  let type_of (j : Jsont.json option) =
    match j with
    | Some (Object (ms, _)) -> (
        match List.find_opt (fun ((n, _), _) -> n = "@type") ms with
        | Some (_, String (t, _)) -> t
        | _ -> "no @type")
    | _ -> "absent"

  let response_of op =
    match G.Operation.raw op with
    | Object (ms, _) ->
        Option.map snd (List.find_opt (fun ((n, _), _) -> n = "response") ms)
    | _ -> None

  let has_prefix p s =
    String.length s >= String.length p && String.sub s 0 (String.length p) = p

  (* Pub/Sub *)

  let pubsub () =
    let parent = "projects/" ^ project in
    let topic i = Printf.sprintf "%s/topics/%s-%d" parent prefix i in
    let sub = Printf.sprintf "%s/subscriptions/%s" parent prefix in
    let* () =
      iter
        (fun i ->
          let* (t : P.Topic.t) =
            R.run
              (P.Projects.Topics.create ~name:(topic i) ~body:(P.Topic.make ())
                 ())
          in
          on_cleanup
            ("topic " ^ topic i)
            (fun () -> R.run (P.Projects.Topics.delete ~topic:(topic i) ()));
          check ("pubsub: created " ^ topic i) (t.name = topic i);
          R.return ())
        [ 1; 2; 3 ]
    in
    let* (s : P.Subscription.t) =
      R.run
        (P.Projects.Subscriptions.create ~name:sub
           ~body:
             (P.Subscription.make ~topic:(topic 1) ~ack_deadline_seconds:10 ())
           ())
    in
    on_cleanup ("subscription " ^ sub) (fun () ->
        R.run (P.Projects.Subscriptions.delete ~subscription:sub ()));
    pr "pubsub: subscription created, ack deadline %d s, state %s"
      s.ack_deadline_seconds
      (enum_s P.Subscription_state.jsont s.state);
    (* Bytes, with what base64 must carry. *)
    let data i = Printf.sprintf "message %d \000\255\n\"" i in
    let* (r : P.Publish_response.t) =
      R.run
        (P.Projects.Topics.publish ~topic:(topic 1)
           ~body:
             (P.Publish_request.make
                ~messages:
                  (List.map
                     (fun i -> P.Pubsub_message.make ~data:(data i) ())
                     [ 1; 2; 3 ])
                ())
           ())
    in
    check "pubsub: published 3 messages" (List.length r.message_ids = 3);
    let rec pull acc tries =
      if List.length acc >= 3 || tries = 0 then R.return acc
      else
        let* (r : P.Pull_response.t) =
          R.run
            (P.Projects.Subscriptions.pull ~subscription:sub
               ~body:(P.Pull_request.make ~max_messages:10 ())
               ())
        in
        let msgs = r.received_messages in
        let* () =
          if msgs = [] then R.sleep 1.
          else
            R.run
              (P.Projects.Subscriptions.acknowledge ~subscription:sub
                 ~body:
                   (P.Acknowledge_request.make
                      ~ack_ids:
                        (List.map
                           (fun (m : P.Received_message.t) -> m.ack_id)
                           msgs)
                      ())
                 ())
        in
        pull (acc @ msgs) (tries - 1)
    in
    (* A required plain member at zero (ackDeadlineSeconds 0: redeliver
       now) is left out of the request: the server must read absence as 0. *)
    let rec first tries =
      let* (r : P.Pull_response.t) =
        R.run
          (P.Projects.Subscriptions.pull ~subscription:sub
             ~body:(P.Pull_request.make ~max_messages:10 ())
             ())
      in
      if r.received_messages = [] && tries > 0 then
        let* () = R.sleep 1. in
        first (tries - 1)
      else R.return r.received_messages
    in
    let* nacked = first 10 in
    let body =
      P.Modify_ack_deadline_request.make ~ack_deadline_seconds:0
        ~ack_ids:(List.map (fun (m : P.Received_message.t) -> m.ack_id) nacked)
        ()
    in
    pr "pubsub: modifyAckDeadline body (deadline 0): %s"
      (match
         Jsont_bytesrw.encode_string P.Modify_ack_deadline_request.jsont
           { body with ack_ids = [ "ID" ] }
       with
      | Ok j -> j
      | Error e -> e);
    let* r =
      attempt (fun () ->
          R.run
            (P.Projects.Subscriptions.modify_ack_deadline ~subscription:sub
               ~body ()))
    in
    check
      (Printf.sprintf
         "pubsub: modifyAckDeadline 0 without the member accepted (%d messages \
          nacked)"
         (List.length nacked))
      (Result.is_ok r && nacked <> []);
    let* msgs = pull [] 15 in
    let got =
      List.sort compare
        (List.filter_map
           (fun (m : P.Received_message.t) ->
             Option.map (fun (m : P.Pubsub_message.t) -> m.data) m.message)
           msgs)
    in
    check
      "pubsub: pulled (the nacked ones redelivered) and acknowledged the 3 \
       messages, bytes intact"
      (List.sort_uniq compare got = List.map data [ 1; 2; 3 ]);
    let list size = P.Projects.Topics.list ~project:parent ~page_size:size () in
    let* pages, n =
      R.fold_pages
        (fun (pages, n) (p : _ G.Page.t) ->
          R.return (pages + 1, n + List.length p.items))
        (0, 0) (list 1)
    in
    pr "pubsub: topics.list ~page_size:1: %d topics in %d pages" n pages;
    let* (all : P.Topic.t list) = R.all (list 2) in
    let mine =
      List.filter
        (fun (t : P.Topic.t) ->
          has_prefix (parent ^ "/topics/" ^ prefix) t.name)
        all
    in
    check "pubsub: all ~page_size:2 has the 3 topics"
      (List.length mine = 3 && List.length all = n);
    let* first = R.first_items 2 (list 1) in
    check "pubsub: the iterator's first 2 items" (List.length first = 2);
    let* () = shape "a topic" (P.Projects.Topics.get ~topic:(topic 1) ()) in
    let* raw, (t : P.Topic.t) =
      fetch (P.Projects.Topics.get ~topic:(topic 1) ())
    in
    zeros "pubsub: a new topic" raw
      [
        ("kmsKeyName", t.kms_key_name = "");
        ("labels", G.String_map.is_empty t.labels);
        ("messageTransforms", t.message_transforms = []);
        ("satisfiesPzs", not t.satisfies_pzs);
        ("tags", G.String_map.is_empty t.tags);
      ];
    pr "pubsub: a new topic's members: %s" (String.concat ", " (members_of raw));
    let* raw, (s : P.Subscription.t) =
      fetch (P.Projects.Subscriptions.get ~subscription:sub ())
    in
    zeros "pubsub: a new subscription" raw
      [
        ("retainAckedMessages", not s.retain_acked_messages);
        ("enableMessageOrdering", not s.enable_message_ordering);
        ("filter", s.filter = "");
        ("labels", G.String_map.is_empty s.labels);
        ("detached", not s.detached);
        ("enableExactlyOnceDelivery", not s.enable_exactly_once_delivery);
        ("messageTransforms", s.message_transforms = []);
      ];
    check "pubsub: plain members set are read (ackDeadlineSeconds 10, topic)"
      (s.ack_deadline_seconds = 10 && s.topic = topic 1);
    pr "pubsub: a new subscription's members: %s"
      (String.concat ", " (members_of raw));
    let* () =
      shape "a subscription" (P.Projects.Subscriptions.get ~subscription:sub ())
    in
    let* () = shape "a page of topics" (list 2) in
    let* () =
      expect_error "pubsub: 404, a missing topic" (fun () ->
          R.run (P.Projects.Topics.get ~topic:(topic 9) ()))
    in
    let* () =
      expect_error "pubsub: 409, a topic created twice" (fun () ->
          R.run
            (P.Projects.Topics.create ~name:(topic 1) ~body:(P.Topic.make ()) ()))
    in
    expect_error "pubsub: 400, an ack deadline of 1000 s" (fun () ->
        R.run
          (P.Projects.Subscriptions.create ~name:(sub ^ "-bad")
             ~body:
               (P.Subscription.make ~topic:(topic 1) ~ack_deadline_seconds:1000
                  ())
             ()))

  (* Secret Manager *)

  let secretmanager () =
    let parent = "projects/" ^ project in
    let secret = Printf.sprintf "%s/secrets/%s" parent prefix in
    let* (s : Sm.Secret.t) =
      R.run
        (Sm.Projects.Secrets.create ~parent ~secret_id:prefix
           ~body:
             (Sm.Secret.make
                ~replication:
                  (Sm.Replication.make
                     ~replication:(Automatic (Sm.Automatic.make ()))
                     ())
                ~labels:(G.String_map.singleton "check" "phase3")
                ())
           ())
    in
    on_cleanup ("secret " ^ secret) (fun () ->
        R.run (Sm.Projects.Secrets.delete ~name:secret ()));
    pr "secretmanager: created, create_time %s"
      (Option.fold ~none:"-" ~some:G.date_time_to_string s.create_time);
    let payloads =
      [ "first \000\001\255"; String.init 300 (fun i -> Char.chr (i mod 256)) ]
    in
    let* () =
      iter
        (fun data ->
          let* (v : Sm.Secret_version.t) =
            R.run
              (Sm.Projects.Secrets.add_version ~parent:secret
                 ~body:
                   (Sm.Add_secret_version_request.make
                      ~payload:(Sm.Secret_payload.make ~data ())
                      ())
                 ())
          in
          pr "secretmanager: added %s" v.name;
          R.return ())
        payloads
    in
    let* () =
      iter
        (fun i ->
          let* (a : Sm.Access_secret_version_response.t) =
            R.run
              (Sm.Projects.Secrets.Versions.access
                 ~name:(Printf.sprintf "%s/versions/%d" secret i)
                 ())
          in
          let p = Option.get a.payload in
          check
            (Printf.sprintf
               "secretmanager: version %d read back (%d bytes, crc32c %s)" i
               (String.length p.data)
               (Option.fold ~none:"absent" ~some:Int64.to_string p.data_crc32c))
            (p.data = List.nth payloads (i - 1));
          R.return ())
        [ 1; 2 ]
    in
    let* vs =
      R.all (Sm.Projects.Secrets.Versions.list ~parent:secret ~page_size:1 ())
    in
    pr "secretmanager: versions.list ~page_size:1: %s"
      (String.concat ", "
         (List.map
            (fun (v : Sm.Secret_version.t) ->
              Printf.sprintf "%s %s" (Filename.basename v.name)
                (enum_s Sm.Secret_version_state.jsont v.state))
            vs));
    check "secretmanager: 2 versions" (List.length vs = 2);
    let* () = shape "a secret" (Sm.Projects.Secrets.get ~name:secret ()) in
    let* raw, (s : Sm.Secret.t) =
      fetch (Sm.Projects.Secrets.get ~name:secret ())
    in
    zeros "secretmanager: a secret" raw
      [
        ("annotations", G.String_map.is_empty s.annotations);
        ("topics", s.topics = []);
        ("versionAliases", G.String_map.is_empty s.version_aliases);
        ("tags", G.String_map.is_empty s.tags);
      ];
    check "secretmanager: plain members set are read (labels, etag)"
      (G.String_map.find_opt "check" s.labels = Some "phase3" && s.etag <> "");
    pr "secretmanager: a secret's members: %s"
      (String.concat ", " (members_of raw));
    let* raw, (v : Sm.Secret_version.t) =
      fetch (Sm.Projects.Secrets.Versions.get ~name:(secret ^ "/versions/1") ())
    in
    zeros "secretmanager: a secret version" raw
      [
        ( "clientSpecifiedPayloadChecksum",
          not v.client_specified_payload_checksum );
      ];
    pr "secretmanager: a secret version's members: %s"
      (String.concat ", " (members_of raw));
    let* () =
      shape "a secret version"
        (Sm.Projects.Secrets.Versions.get ~name:(secret ^ "/versions/1") ())
    in
    let* () =
      shape "a secret access"
        (Sm.Projects.Secrets.Versions.access ~name:(secret ^ "/versions/2") ())
    in
    (* google-duration members are Ptime spans (PLAN 6.7): a malformed one
       cannot be sent, a negative one is the API's to refuse. *)
    pr "secretmanager: a malformed duration does not decode: %s"
      (match G.duration_of_string "bogus" with
      | Ok _ -> "decoded?!"
      | Error e -> e);
    let* () =
      expect_error "secretmanager: 400, a negative ttl" (fun () ->
          let* (s : Sm.Secret.t) =
            R.run
              (Sm.Projects.Secrets.create ~parent ~secret_id:(prefix ^ "-ttl")
                 ~body:
                   (Sm.Secret.make
                      ~replication:
                        (Sm.Replication.make
                           ~replication:(Automatic (Sm.Automatic.make ()))
                           ())
                      ~expiration:(Ttl (Ptime.Span.of_int_s (-60)))
                      ())
                 ())
          in
          (* Accepted after all: not left behind. *)
          R.run (Sm.Projects.Secrets.delete ~name:s.name ()))
    in
    expect_error "secretmanager: 400, an invalid secret id" (fun () ->
        R.run
          (Sm.Projects.Secrets.create ~parent ~secret_id:"not a valid id!"
             ~body:
               (Sm.Secret.make
                  ~replication:
                    (Sm.Replication.make
                       ~replication:(Automatic (Sm.Automatic.make ()))
                       ())
                  ())
             ()))

  (* Storage *)

  let storage () =
    let b1 = prefix ^ "-a" and b2 = prefix ^ "-b" in
    let no_soft_delete =
      S.Bucket_soft_delete_policy.make ~retention_duration_seconds:0L ()
    in
    let insert ?hns name =
      let* (b : S.Bucket.t) =
        R.run
          (S.Buckets.insert ~project
             ~body:
               (S.Bucket.make ~name ~location:"US-CENTRAL1"
                  ~soft_delete_policy:no_soft_delete
                  ?hierarchical_namespace:
                    (Option.map
                       (fun enabled ->
                         S.Bucket_hierarchical_namespace.make ~enabled ())
                       hns)
                  ?iam_configuration:
                    (Option.map
                       (fun _ ->
                         S.Bucket_iam_configuration.make
                           ~uniform_bucket_level_access:
                             (S
                              .Bucket_iam_configuration_uniform_bucket_level_access
                              .make ~enabled:true ())
                           ())
                       hns)
                  ())
             ())
      in
      on_cleanup ("bucket " ^ name) (fun () ->
          R.run (S.Buckets.delete ~bucket:name ()));
      pr "storage: created bucket %s (location %s, class %s, metageneration %s)"
        name
        (Option.value ~default:"-" b.location)
        (Option.value ~default:"-" b.storage_class)
        (Option.fold ~none:"-" ~some:Int64.to_string b.metageneration);
      R.return ()
    in
    let* () = insert b1 in
    let* () = insert ~hns:true b2 in
    let list () = S.Buckets.list ~project ~prefix ~max_results:1 () in
    let* pages, names =
      R.fold_pages
        (fun (pages, names) (p : _ G.Page.t) ->
          R.return
            ( pages + 1,
              names @ List.filter_map (fun (b : S.Bucket.t) -> b.name) p.items
            ))
        (0, []) (list ())
    in
    check
      (Printf.sprintf
         "storage: buckets.list ~max_results:1: %d buckets in %d pages"
         (List.length names) pages)
      (List.sort compare names = [ b1; b2 ]);
    (* Merge patches (S.Bucket.patch): what is left out is unchanged,
       None removes (null). *)
    let map l =
      List.fold_left
        (fun m (k, v) -> G.String_map.add k v m)
        G.String_map.empty l
    in
    let json p = Result.get_ok (Jsont_bytesrw.encode_string Jsont.json p) in
    let patch ?(what = "storage: patch") (body : S.Bucket.patch) =
      pr "%s: %s" what (json (body :> Jsont.json));
      R.run (S.Buckets.patch ~bucket:b1 ~body ())
    in
    let* (b : S.Bucket.t) =
      patch (S.Bucket.patch ~labels:(Some (map [ ("phase", Some "3") ])) ())
    in
    check "storage: label patched"
      (Option.bind b.labels (G.String_map.find_opt "phase") = Some "3");
    let* (b : S.Bucket.t) =
      patch
        (S.Bucket.patch
           ~labels:(Some (map [ ("env", Some "check") ]))
           ~default_event_based_hold:(Some true)
           ~lifecycle:
             (Some
                (S.Bucket_lifecycle.patch
                   ~rule:
                     (Some
                        [
                          S.Bucket_lifecycle_rule_item.make
                            ~action:
                              (S.Bucket_lifecycle_rule_item_action.make
                                 ~type_:"Delete" ())
                            ~condition:
                              (S.Bucket_lifecycle_rule_item_condition.make
                                 ~age:30 ())
                            ();
                        ])
                   ()))
           ())
    in
    let labels (b : S.Bucket.t) =
      String.concat ","
        (List.map
           (fun (k, v) -> k ^ "=" ^ v)
           (G.String_map.bindings
              (Option.value ~default:G.String_map.empty b.labels)))
    in
    let describe (b : S.Bucket.t) =
      Printf.sprintf
        "labels %s, default event-based hold %s, lifecycle rules %d" (labels b)
        (match b.default_event_based_hold with
        | Some h -> string_of_bool h
        | None -> "absent")
        (match b.lifecycle with
        | Some { rule = Some l } -> List.length l
        | _ -> 0)
    in
    pr "storage: set: %s" (describe b);
    let* (b : S.Bucket.t) =
      patch
        (S.Bucket.patch
           ~labels:(Some (map [ ("phase", None); ("team", Some "a") ]))
           ~default_event_based_hold:None ~lifecycle:None ())
    in
    pr "storage: after the patch: %s" (describe b);
    check "storage: a label removed, one set, the lifecycle cleared"
      (labels b = "env=check,team=a"
      &&
      match b.lifecycle with
      | Some { rule = Some (_ :: _) } -> false
      | _ -> true);
    (* defaultEventBasedHold sent as null is ignored (live, 2026-12-03): it
       is cleared with false. *)
    let* (b : S.Bucket.t) =
      patch (S.Bucket.patch ~default_event_based_hold:(Some false) ())
    in
    check "storage: default event-based hold cleared with false"
      (b.default_event_based_hold <> Some true);
    (* The difference of two records: a label removed. *)
    let* (b : S.Bucket.t) =
      patch ~what:"storage: patch_of"
        (S.Bucket.patch_of ~before:b
           { b with labels = Option.map (G.String_map.remove "team") b.labels })
    in
    check "storage: patch_of: the label removed" (labels b = "env=check");
    (* An object's metadata: cacheControl and a custom key removed. *)
    let* (o : S.Object.t) =
      R.upload
        (S.Objects.insert_media ~bucket:b1
           ~body:
             (S.Object.make ~name:"o" ~cache_control:"no-cache"
                ~metadata:(map [ ("check", "patch"); ("keep", "k") ])
                ())
           ())
        "tiny"
    in
    on_cleanup
      ("object " ^ b1 ^ "/o")
      (fun () -> R.run (S.Objects.delete ~bucket:b1 ~object_:"o" ()));
    let metadata (o : S.Object.t) =
      Printf.sprintf "cacheControl %s, metadata %s"
        (Option.value ~default:"absent" o.cache_control)
        (String.concat ","
           (List.map
              (fun (k, v) -> k ^ "=" ^ v)
              (G.String_map.bindings
                 (Option.value ~default:G.String_map.empty o.metadata))))
    in
    pr "storage: object uploaded: %s" (metadata o);
    let body =
      S.Object.patch ~cache_control:None
        ~metadata:(Some (map [ ("check", None) ]))
        ()
    in
    pr "storage: object patch: %s" (json (body :> Jsont.json));
    let* (o : S.Object.t) =
      R.run (S.Objects.patch ~bucket:b1 ~object_:"o" ~body ())
    in
    pr "storage: object after the patch: %s" (metadata o);
    check "storage: cacheControl and a metadata key removed"
      (o.cache_control = None
      && o.metadata = Some (G.String_map.singleton "keep" "k"));
    let* () =
      expect_error "storage: 409, a bucket created twice" (fun () -> insert b1)
    in
    let* () =
      shape "a bucket (full projection)"
        (S.Buckets.get ~bucket:b2 ~projection:Full ())
    in
    let* () =
      expect_error "storage: 404, a missing bucket" (fun () ->
          R.run (S.Buckets.get ~bucket:(prefix ^ "-missing") ()))
    in
    (* Long-running operations: a folder renamed (its result is the
       folder), then deleted recursively (no result). *)
    let* (f : S.Folder.t) =
      R.run
        (S.Folders.insert ~bucket:b2 ~body:(S.Folder.make ~name:"one/" ()) ())
    in
    pr "storage: folder %s created" (Option.value ~default:"?" f.name);
    let* () = shape "a folder" (S.Folders.get ~bucket:b2 ~folder:"one/" ()) in
    let* op =
      R.run
        (S.Folders.rename ~bucket:b2 ~source_folder:"one/"
           ~destination_folder:"two/" ())
    in
    pr "storage: folders.rename started: operation %s, done %b"
      (match String.rindex_opt (G.Operation.name op) '/' with
      | Some i ->
          "projects/_/buckets/" ^ b2 ^ "/operations/" ^ String.make 3 '.'
          ^ String.sub (G.Operation.name op) (i + 1) 4
      | None -> "?")
      (G.Operation.is_done op);
    (* The result is google.storage.control.v2.Folder, named in full:
       untyped (review-gen 10). *)
    let* (f : Jsont.json) = R.wait op in
    let name =
      match f with
      | Jsont.Object (ms, _) -> (
          match List.find_opt (fun ((n, _), _) -> n = "name") ms with
          | Some (_, Jsont.String (s, _)) -> Some s
          | _ -> None)
      | _ -> None
    in
    let ty =
      match G.Operation.raw op with
      | Jsont.Object (ms, _) -> (
          match List.find_opt (fun ((n, _), _) -> n = "response") ms with
          | Some (_, Jsont.Object (r, _)) -> (
              match List.find_opt (fun ((n, _), _) -> n = "@type") r with
              | Some (_, Jsont.String (t, _)) -> t
              | _ -> "-")
          | _ -> "not yet")
      | _ -> "?"
    in
    check
      (Printf.sprintf "storage: rename waited, result: folder %s (%s)"
         (Option.value ~default:"?" name)
         ty)
      (match name with
      | Some n -> String.ends_with ~suffix:"/folders/two/" n || n = "two/"
      | None -> false);
    let* op = R.run (S.Folders.delete_recursive ~bucket:b2 ~folder:"two/" ()) in
    pr "storage: folders.deleteRecursive started: done %b"
      (G.Operation.is_done op);
    let* () = shape "a storage operation" (G.Operation.get op) in
    let* () = R.wait op in
    pr "storage: deleteRecursive waited";
    expect_error "storage: 404, the deleted folder" (fun () ->
        R.run (S.Folders.get ~bucket:b2 ~folder:"two/" ()))

  (* Logging (enabled by default), read only: entries.list takes its page
     token in the request body. The project's audit log of the calls
     above has entries. *)
  (* BigQuery: a dataset's merge patch (datasets.patch), its description
     and a label removed, a label set. *)
  let bigquery () =
    let dataset = String.map (function '-' -> '_' | c -> c) prefix in
    let map l =
      List.fold_left
        (fun m (k, v) -> G.String_map.add k v m)
        G.String_map.empty l
    in
    let* (d : Bq.Dataset.t) =
      R.run
        (Bq.Datasets.insert ~project_id:project
           ~body:
             (Bq.Dataset.make
                ~dataset_reference:
                  (Bq.Dataset_reference.make ~dataset_id:dataset
                     ~project_id:project ())
                ~location:"US" ~description:"a check" ~friendly_name:"check"
                ~default_table_expiration_ms:3_600_000L
                ~labels:(map [ ("a", "1"); ("b", "2") ])
                ())
           ())
    in
    on_cleanup ("dataset " ^ dataset) (fun () ->
        R.run
          (Bq.Datasets.delete ~project_id:project ~dataset_id:dataset
             ~delete_contents:true ()));
    let describe (d : Bq.Dataset.t) =
      let str = function Some s -> Printf.sprintf "%S" s | None -> "absent" in
      Printf.sprintf
        "description %s, friendlyName %s, defaultTableExpirationMs %s, labels \
         %s"
        (str d.description) (str d.friendly_name)
        (str (Option.map Int64.to_string d.default_table_expiration_ms))
        (String.concat ","
           (List.map
              (fun (k, v) -> k ^ "=" ^ v)
              (G.String_map.bindings
                 (Option.value ~default:G.String_map.empty d.labels))))
    in
    pr "bigquery: dataset created: %s" (describe d);
    let body =
      Bq.Dataset.patch ~description:None ~friendly_name:None
        ~default_table_expiration_ms:None
        ~labels:(Some (map [ ("a", None); ("c", Some "3") ]))
        ()
    in
    pr "bigquery: patch: %s"
      (Result.get_ok
         (Jsont_bytesrw.encode_string Jsont.json (body :> Jsont.json)));
    let* (d : Bq.Dataset.t) =
      R.run (Bq.Datasets.patch ~project_id:project ~dataset_id:dataset ~body ())
    in
    pr "bigquery: after the patch: %s" (describe d);
    check "bigquery: a label removed, one set, the default expiration removed"
      (d.labels = Some (map [ ("b", "2"); ("c", "3") ])
      && d.default_table_expiration_ms = None);
    (* The description and friendlyName sent as null are ignored (live,
       2026-12-03), as Storage's defaultEventBasedHold: "" clears them. *)
    let* (d : Bq.Dataset.t) =
      R.run
        (Bq.Datasets.patch ~project_id:project ~dataset_id:dataset
           ~body:(Bq.Dataset.patch ~description:(Some "") ())
           ())
    in
    pr "bigquery: after description \"\": %s" (describe d);
    check "bigquery: description cleared with \"\""
      (d.description = None || d.description = Some "");
    R.return ()

  let logging () =
    let list =
      Lg.Entries.list
        ~body:
          (Lg.List_log_entries_request.make
             ~resource_names:[ "projects/" ^ project ]
             ~filter:"logName:\"cloudaudit.googleapis.com\"" ~page_size:2 ())
        ()
    in
    let* l = R.first_items 5 list in
    pr "logging: entries.list ~page_size:2, the iterator's first 5 items: %d"
      (List.length l);
    let* () = shape "a page of log entries" list in
    (* Presence, entry by entry: a plain member absent decodes as zero.
       Pages can be empty: the first with entries, of at most 5. *)
    let rec nonempty op n =
      let* ((_, (page : _ G.Page.t)) as r) = fetch op in
      match G.Page.next op page with
      | Some op when page.items = [] && n > 1 -> nonempty op (n - 1)
      | _ -> R.return r
    in
    let* raw, (page : _ G.Page.t) = nonempty list 5 in
    let raws =
      match raw with
      | Object (ms, _) -> (
          match List.find_opt (fun ((n, _), _) -> n = "entries") ms with
          | Some (_, Array (l, _)) -> l
          | _ -> [])
      | _ -> []
    in
    let ok, absent =
      List.fold_left2
        (fun (ok, absent) r (e : Lg.Log_entry.t) ->
          let present = members_of r in
          let zero n z =
            if List.mem n present then (true, []) else (z, [ n ])
          in
          let l =
            [
              zero "trace" (e.trace = "");
              zero "spanId" (e.span_id = "");
              zero "traceSampled" (not e.trace_sampled);
              zero "labels" (G.String_map.is_empty e.labels);
              zero "severity" (e.severity = Lg.Log_entry_severity.DEFAULT);
            ]
          in
          (ok && List.for_all fst l, absent @ List.concat_map snd l))
        (true, [])
        (if List.length raws = List.length page.items then raws else [])
        (if List.length raws = List.length page.items then page.items else [])
    in
    check
      (Printf.sprintf
         "logging: %d entries, plain members absent decode as zero (%s)"
         (List.length raws)
         (String.concat ", "
            (List.map
               (fun n ->
                 Printf.sprintf "%s %d" n
                   (List.length (List.filter (( = ) n) absent)))
               [ "trace"; "spanId"; "traceSampled"; "labels"; "severity" ])))
      (ok && List.length raws = List.length page.items);
    let bucket =
      Printf.sprintf "projects/%s/locations/global/buckets/_Default" project
    in
    let* () =
      shape "the _Default log bucket"
        (Lg.Projects.Locations.Buckets.get ~name:bucket ())
    in
    let* raw, (b : Lg.Log_bucket.t) =
      fetch (Lg.Projects.Locations.Buckets.get ~name:bucket ())
    in
    zeros "logging: the _Default bucket" raw
      [
        ("locked", not b.locked);
        ("restrictedFields", b.restricted_fields = []);
        ("indexConfigs", b.index_configs = []);
      ];
    pr "logging: the _Default bucket's members: %s (retention %d days)"
      (String.concat ", " (members_of raw))
      b.retention_days;
    R.return ()

  (* Cloud Run: a service from Google's sample image, at most one instance,
     no IAM change; its URL is never called. Its operations are typed by
     gen/annotations (run.v2.json): Service. *)
  let region = "europe-west1"

  let run () =
    let parent = Printf.sprintf "projects/%s/locations/%s" project region in
    let name = parent ^ "/services/" ^ prefix in
    let module Sv = Run.Projects.Locations.Services in
    let show_op what op =
      pr "run: %s: operation done %b, response %s, metadata %s" what
        (G.Operation.is_done op)
        (type_of (response_of op))
        (type_of (G.Operation.metadata op))
    in
    let* op =
      R.run
        (Sv.create ~parent ~service_id:prefix
           ~body:
             (Run.Service.make ~description:"gcloud-ocaml check"
                ~template:
                  (Run.Revision_template.make
                     ~containers:
                       [
                         Run.Container.make
                           ~image:"us-docker.pkg.dev/cloudrun/container/hello"
                           ();
                       ]
                     ~scaling:
                       (Run.Revision_scaling.make ~max_instance_count:1 ())
                     ())
                ())
           ())
    in
    let what = "run service " ^ name in
    on_cleanup what (fun () ->
        let* op = R.run (Sv.delete ~name ()) in
        let* (_ : Run.Service.t) = R.wait op in
        R.return ());
    show_op "create started" op;
    let* (s : Run.Service.t) = R.wait op in
    let* op = R.run (G.Operation.get op) in
    show_op "create waited" op;
    check
      (Printf.sprintf "run: created, typed result %s (generation %Ld, %s)"
         (Filename.basename s.name) s.generation
         (match s.terminal_condition with
         | Some c -> enum_s Run.Condition_state.jsont c.state
         | None -> "no terminal condition"))
      (s.name = name
      && type_of (response_of op)
         = "type.googleapis.com/google.cloud.run.v2.Service");
    let* () = shape "a Run service" (Sv.get ~name ()) in
    let* raw, (s : Run.Service.t) = fetch (Sv.get ~name ()) in
    zeros "run: a new service" raw
      [
        ("labels", G.String_map.is_empty s.labels);
        ("annotations", G.String_map.is_empty s.annotations);
        ("client", s.client = "");
        ("clientVersion", s.client_version = "");
        ("customAudiences", s.custom_audiences = []);
        ("defaultUriDisabled", not s.default_uri_disabled);
        ("iapEnabled", not s.iap_enabled);
        ("invokerIamDisabled", not s.invoker_iam_disabled);
        ("reconciling", not s.reconciling);
        ("satisfiesPzs", not s.satisfies_pzs);
      ];
    pr "run: a new service's members: %s" (String.concat ", " (members_of raw));
    let t = Option.get s.template in
    check
      (Printf.sprintf
         "run: plain members set are read (description, max instances %d, \
          ingress %s, launch stage %s)"
         (match t.scaling with Some sc -> sc.max_instance_count | None -> -1)
         (enum_s Run.Service_ingress.jsont s.ingress)
         (enum_s Run.Service_launch_stage.jsont s.launch_stage))
      (s.description = "gcloud-ocaml check"
      && (match t.scaling with
        | Some sc -> sc.max_instance_count = 1
        | None -> false)
      && s.uri <> "");
    let* pages, mine =
      R.fold_pages
        (fun (pages, mine) (p : _ G.Page.t) ->
          R.return
            ( pages + 1,
              mine
              + List.length
                  (List.filter
                     (fun (x : Run.Service.t) -> x.name = name)
                     p.items) ))
        (0, 0)
        (Sv.list ~parent ~page_size:1 ())
    in
    check
      (Printf.sprintf "run: services.list ~page_size:1: %d pages, ours listed"
         pages)
      (mine = 1);
    (* Without updateMask: the service as read, one member changed. *)
    let* op =
      R.run (Sv.patch ~name ~body:{ s with description = "patched" } ())
    in
    let* (s : Run.Service.t) = R.wait op in
    check "run: patched without updateMask (the whole service sent back)"
      (s.description = "patched" && s.template <> None);
    (* Without updateMask, a plain member set to its zero: not sent. *)
    let* r =
      attempt (fun () ->
          let* op =
            R.run (Sv.patch ~name ~body:{ s with description = "" } ())
          in
          R.wait op)
    in
    pr "run: patch without updateMask, description \"\" (not sent): %s"
      (match r with
      | Ok (s : Run.Service.t) ->
          if s.description = "" then "cleared" else "kept: " ^ s.description
      | Error e -> Format.asprintf "%a" G.pp_error e);
    let* (s : Run.Service.t) = R.run (Sv.get ~name ()) in
    let* op =
      R.run (Sv.patch ~name ~body:{ s with description = "patched again" } ())
    in
    let* (_ : Run.Service.t) = R.wait op in
    (* With updateMask: a plain member set to its zero, which is not sent. *)
    let body = Run.Service.make () in
    pr "run: patch body with description = \"\": %s"
      (match Jsont_bytesrw.encode_string Run.Service.jsont body with
      | Ok j -> j
      | Error e -> e);
    let* r =
      attempt (fun () ->
          let* op =
            R.run (Sv.patch ~name ~update_mask:[ "description" ] ~body ())
          in
          R.wait op)
    in
    (match r with
    | Ok _ -> ()
    | Error e ->
        incr failures;
        Format.printf "run: patch with updateMask=description FAILED: %a@."
          G.pp_error e);
    let* raw, (s : Run.Service.t) = fetch (Sv.get ~name ()) in
    check "run: description cleared with updateMask, absent, read as \"\""
      (s.description = "" && not (List.mem "description" (members_of raw)));
    check "run: the rest is unchanged (template, max instances)"
      (match s.template with
      | Some { scaling = Some sc; _ } -> sc.max_instance_count = 1
      | _ -> false);
    let* op = R.run (Sv.delete ~name ()) in
    show_op "delete started" op;
    let* (d : Run.Service.t) = R.wait op in
    cleaned what;
    check
      (Printf.sprintf "run: deleted, typed result %s" (Filename.basename d.name))
      (d.name = name);
    let* left = R.all (Sv.list ~parent ()) in
    let left =
      List.filter
        (fun (x : Run.Service.t) ->
          has_prefix (parent ^ "/services/gcloud-ocaml-check-") x.name)
        left
    in
    check
      (Printf.sprintf "run: no gcloud-ocaml-check- service left in %s (%d)"
         region (List.length left))
      (left = []);
    R.return ()

  let disabled_api () =
    expect_error "cloudresourcemanager (disabled): 403" (fun () ->
        R.run (Crm.Projects.get ~name:("projects/" ^ project) ()))

  (* After the cleanup: what is named gcloud-ocaml-check-*, this run's
     (a failure) and others' (printed: another run, the media checks). *)
  (* Reserved expansion ({+topic}): a topic ID with the characters Pub/Sub
     allows beyond [A-Za-z0-9-_.] (+, ~, %), its path written by
     Gcloud_runtime.path_reserved (openapi-runtime's since f7cace6: + kept,
     % as %25, as google-api-go-client does), as openapi-runtime wrote it
     before (+ as %2B too: [only_slash]), and verbatim (python's uritemplate 4.2, for a value with a
     valid %XX). Each topic is created, read back and deleted at the same
     path; the name the server gives is shown after the prefix. Only the
     first must be the ID asked for. *)
  let only_slash s =
    String.concat ""
      (List.map
         (fun c ->
           match c with
           | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '-' | '.' | '_' | '~' | '/'
             ->
               String.make 1 c
           | c -> Printf.sprintf "%%%02X" (Char.code c))
         (List.of_seq (String.to_seq s)))

  let reserved_names () =
    let parent = "projects/" ^ project in
    let* () =
      iter
        (fun (what, tag, encode) ->
          let id = Printf.sprintf "%s-%s-r+s~t%%41" prefix tag in
          let name = parent ^ "/topics/" ^ id in
          let create =
            P.Projects.Topics.create ~name ~body:(P.Topic.make ()) ()
          in
          let dir = Filename.dirname create.path in
          let at (op : _ G.op) = { op with path = dir ^ "/" ^ encode id } in
          let short n =
            let p = String.length prefix in
            match String.index_opt n '/' with
            | _ when has_prefix prefix (Filename.basename n) ->
                "PREFIX"
                ^ String.sub (Filename.basename n) p
                    (String.length (Filename.basename n) - p)
            | _ -> n
          in
          pr "names, %s: path .../%s" what (short (encode id));
          let* r = attempt (fun () -> R.run (at create)) in
          match r with
          | Error e ->
              Format.printf "names, %s: create: %a@." what G.pp_error e;
              R.return ()
          | Ok (t : P.Topic.t) ->
              let delete = at (P.Projects.Topics.delete ~topic:name ()) in
              on_cleanup ("topic " ^ t.name) (fun () -> R.run delete);
              pr "names, %s: created %s (the ID asked for: %b)" what
                (short t.name) (t.name = name);
              if tag = "a" then
                check "names: Gcloud_runtime.path_reserved's ID" (t.name = name);
              let* g =
                attempt (fun () ->
                    R.run (at (P.Projects.Topics.get ~topic:name ())))
              in
              pr "names, %s: get at the same path: %s" what
                (match g with
                | Ok (g : P.Topic.t) -> short g.name
                | Error e -> Format.asprintf "%a" G.pp_error e);
              let* () = R.run delete in
              cleaned ("topic " ^ t.name);
              pr "names, %s: deleted at the same path" what;
              R.return ())
        [
          ("Gcloud_runtime.path_reserved", "a", G.path_reserved);
          ("only / kept (openapi-runtime before f7cace6)", "b", only_slash);
          ("verbatim", "c", Fun.id);
        ]
    in
    R.return ()

  (* Log names ({+logName}): a log id with a slash is percent-encoded in
     the name (projects/P/logs/a%2Fb, as Logging documents it). An entry
     is written to each of two such logs, which are then deleted with
     logs.delete, one at the path path_reserved writes (a%252Fb: the name
     as a raw string, as google-api-go-client's logging/v2 sends it), the
     other at the name as it is (a%2Fb). The status of each delete, and
     whether the log is still listed, say which path names the log. *)
  let log_names () =
    let parent = "projects/" ^ project in
    let log tag = Printf.sprintf "%s/logs/%s-%s%%2Fsub" parent prefix tag in
    let write name =
      R.run
        (Lg.Entries.write
           ~body:
             (Lg.Write_log_entries_request.make ~log_name:name
                ~resource:(Lg.Monitored_resource.make ~type_:"global" ())
                ~entries:
                  [
                    Lg.Log_entry.make
                      ~payload:(Text_payload "gcloud-ocaml check") ();
                  ]
                ())
           ())
    in
    let listed () = R.all (Lg.Projects.Logs.list ~parent ()) in
    let short n =
      match String.index_opt n '%' with
      | Some _ ->
          "PREFIX"
          ^ String.sub n
              (String.length (parent ^ "/logs/" ^ prefix))
              (String.length n - String.length (parent ^ "/logs/" ^ prefix))
      | None -> n
    in
    let a = log "la" and b = log "lb" in
    let* _ = write a in
    let* _ = write b in
    on_cleanup ("log " ^ a) (fun () ->
        R.run
          { (Lg.Projects.Logs.delete ~log_name:a ()) with path = "/v2/" ^ a });
    on_cleanup ("log " ^ b) (fun () ->
        R.run
          { (Lg.Projects.Logs.delete ~log_name:b ()) with path = "/v2/" ^ b });
    (* Listed within a minute or so. *)
    let rec until_listed n =
      let* l = listed () in
      if (List.mem a l && List.mem b l) || n = 0 then R.return l
      else
        let* () = R.sleep 5. in
        until_listed (n - 1)
    in
    let* l = until_listed 24 in
    pr "log names: written and listed as %s, %s: %b %b" (short a) (short b)
      (List.mem a l) (List.mem b l);
    let delete what (op : unit G.op) =
      let* r = attempt (fun () -> R.run op) in
      pr "log names: delete %s, path .../logs/%s: %s" what
        (short (parent ^ "/logs/" ^ Filename.basename op.path))
        (match r with
        | Ok () -> "ok"
        | Error e -> Format.asprintf "%a" G.pp_error e);
      R.return r
    in
    let ga = Lg.Projects.Logs.delete ~log_name:a () in
    let* ra = delete "a, path_reserved" ga in
    let* rb =
      delete "b, the name as is"
        { (Lg.Projects.Logs.delete ~log_name:b ()) with path = "/v2/" ^ b }
    in
    if Result.is_ok ra then cleaned ("log " ^ a);
    if Result.is_ok rb then cleaned ("log " ^ b);
    let* () = R.sleep 10. in
    let* l = listed () in
    pr "log names: still listed after the deletes: a %b, b %b" (List.mem a l)
      (List.mem b l);
    R.return ()

  (* Endpoints (Gcloud_runtime.Endpoint), in europe-west1: what each API
     answers on its regional endpoint (and Pub/Sub on its locational one,
     which its document does not list) for global and located names. *)
  let endpoints () =
    let l = "europe-west1" in
    let parent = "projects/" ^ project in
    let show what f =
      let* r =
        attempt (fun () ->
            R.catch f (function
              | Invalid_argument m -> R.return ("Invalid_argument: " ^ m)
              | e -> R.fail e))
      in
      pr "endpoints: %s: %s" what
        (match r with
        | Ok s -> s
        | Error e -> Format.asprintf "%a" G.pp_error e);
      R.return r
    in
    let global_root (op : _ G.op) =
      (* Not the registered root URL (no final /): left alone. *)
      { op with base_url = Some "https://secretmanager.googleapis.com" }
    in
    let replication =
      Sm.Replication.make ~replication:(Automatic (Sm.Automatic.make ())) ()
    in
    (* Secret Manager: a regional secret, made and read with a plain
       client (sent to its endpoint by name). *)
    let rparent = parent ^ "/locations/" ^ l in
    let* (rs : Sm.Secret.t) =
      R.run
        (Sm.Projects.Locations.Secrets.create ~parent:rparent
           ~secret_id:(prefix ^ "-ep") ~body:(Sm.Secret.make ()) ())
    in
    on_cleanup ("secret " ^ rs.name) (fun () ->
        R.run (Sm.Projects.Locations.Secrets.delete ~name:rs.name ()));
    pr "endpoints: secretmanager: a regional secret created by a plain client";
    let* _ =
      show "secretmanager: regional secret, get (by name)" (fun () ->
          let* (s : Sm.Secret.t) =
            R.run (Sm.Projects.Locations.Secrets.get ~name:rs.name ())
          in
          R.return (string_of_bool (s.name = rs.name)))
    in
    let* _ =
      show "secretmanager: regional secret, get on the global endpoint"
        (fun () ->
          let* _ =
            R.run
              (global_root (Sm.Projects.Locations.Secrets.get ~name:rs.name ()))
          in
          R.return "ok")
    in
    let* (gs : Sm.Secret.t) =
      R.run
        (Sm.Projects.Secrets.create ~parent ~secret_id:(prefix ^ "-epg")
           ~body:(Sm.Secret.make ~replication ())
           ())
    in
    on_cleanup ("secret " ^ gs.name) (fun () ->
        R.run (Sm.Projects.Secrets.delete ~name:gs.name ()));
    let* _ =
      show "secretmanager: global secret, get on the regional endpoint (at)"
        (fun () ->
          let* _ =
            R.run (G.Endpoint.at l (Sm.Projects.Secrets.get ~name:gs.name ()))
          in
          R.return "ok")
    in
    let* _ =
      show "secretmanager: global secret, list on the regional endpoint (at)"
        (fun () ->
          let* p =
            R.run (G.Endpoint.at l (Sm.Projects.Secrets.list ~parent ()))
          in
          R.return (Printf.sprintf "%d secrets" (List.length p.items)))
    in
    let* _ =
      show "secretmanager: regional secret, get with a client in europe-west1"
        (fun () ->
          let* _ =
            R.run_in ~location:l
              (Sm.Projects.Locations.Secrets.get ~name:rs.name ())
          in
          R.return "ok")
    in
    let* () = R.run (Sm.Projects.Locations.Secrets.delete ~name:rs.name ()) in
    cleaned ("secret " ^ rs.name);
    let* () = R.run (Sm.Projects.Secrets.delete ~name:gs.name ()) in
    cleaned ("secret " ^ gs.name);
    (* Pub/Sub: global names; publishing on the regional endpoint needs a
       storage policy in the region, enforced in transit. *)
    let topic tag = parent ^ "/topics/" ^ prefix ^ "-" ^ tag in
    let create tag policy =
      let* (t : P.Topic.t) =
        R.run
          (P.Projects.Topics.create ~name:(topic tag)
             ~body:(P.Topic.make ?message_storage_policy:policy ())
             ())
      in
      on_cleanup ("topic " ^ t.name) (fun () ->
          R.run (P.Projects.Topics.delete ~topic:t.name ()));
      R.return t.name
    in
    let* enforced =
      create "ep-in"
        (Some
           (P.Message_storage_policy.make ~allowed_persistence_regions:[ l ]
              ~enforce_in_transit:true ()))
    in
    let* plain = create "ep-any" None in
    let publish_with what run name =
      show ("pubsub: publish, " ^ what) (fun () ->
          let* (r : P.Publish_response.t) =
            run
              (P.Projects.Topics.publish ~topic:name
                 ~body:
                   (P.Publish_request.make
                      ~messages:[ P.Pubsub_message.make ~data:"x" () ]
                      ())
                 ())
          in
          R.return (Printf.sprintf "%d id" (List.length r.message_ids)))
    in
    let* _ =
      publish_with "client in europe-west1, policy europe-west1 enforced"
        (R.run_in ~location:l) enforced
    in
    let* _ =
      publish_with "client in europe-west1, no policy" (R.run_in ~location:l)
        plain
    in
    let* _ =
      publish_with "locational europe-west1-pubsub, no policy"
        (fun op ->
          R.run
            {
              op with
              base_url = Some "https://europe-west1-pubsub.googleapis.com/";
            })
        plain
    in
    let* _ =
      show "pubsub: list topics, client in europe-west1" (fun () ->
          let* p =
            R.run_in ~location:l (P.Projects.Topics.list ~project:parent ())
          in
          R.return
            (Printf.sprintf "%d topics on the page" (List.length p.items)))
    in
    let* () =
      iter
        (fun name ->
          let* () = R.run (P.Projects.Topics.delete ~topic:name ()) in
          cleaned ("topic " ^ name);
          R.return ())
        [ enforced; plain ]
    in
    (* Run (located names, served on the global endpoint): its regional
       and locational endpoints. *)
    let list = Run.Projects.Locations.Services.list ~parent:rparent () in
    let count (p : _ G.Page.t) =
      R.return (Printf.sprintf "%d services" (List.length p.items))
    in
    let* _ = show "run: list, global" (fun () -> R.bind (R.run list) count) in
    let* _ =
      show "run: list, regional (client in europe-west1)" (fun () ->
          R.bind (R.run_in ~location:l list) count)
    in
    let* _ =
      show "run: list, locational (at ~kind:Locational)" (fun () ->
          R.bind (R.run (G.Endpoint.at ~kind:Locational l list)) count)
    in
    let* _ =
      show "resource manager (no endpoint), client in europe-west1" (fun () ->
          let* _ = R.run_in ~location:l (Crm.Projects.get ~name:parent ()) in
          R.return "sent?!")
    in
    let* _ =
      show "storage: a US public bucket's metadata, client in europe-west1"
        (fun () ->
          let* (b : Gcloud_storage_v1.Bucket.t) =
            R.run_in ~location:l
              (Gcloud_storage_v1.Buckets.get ~bucket:"gcp-public-data-landsat"
                 ())
          in
          R.return (Option.value ~default:"?" b.location))
    in
    R.return ()

  let leftovers () =
    let parent = "projects/" ^ project in
    let ours n = has_prefix prefix (Filename.basename n) in
    let any n = has_prefix "gcloud-ocaml-check-" (Filename.basename n) in
    let count l =
      (List.length (List.filter ours l), List.length (List.filter any l))
    in
    let* topics = R.all (P.Projects.Topics.list ~project:parent ()) in
    let* subs = R.all (P.Projects.Subscriptions.list ~project:parent ()) in
    let* secrets = R.all (Sm.Projects.Secrets.list ~parent ()) in
    let* buckets =
      R.all (S.Buckets.list ~project ~prefix:"gcloud-ocaml-check-" ())
    in
    let* datasets = R.all (Bq.Datasets.list ~project_id:project ~all:true ()) in
    let* services =
      R.all
        (Run.Projects.Locations.Services.list
           ~parent:(Printf.sprintf "%s/locations/%s" parent region)
           ())
    in
    let n =
      [
        ("topics", count (List.map (fun (t : P.Topic.t) -> t.name) topics));
        ( "subscriptions",
          count (List.map (fun (t : P.Subscription.t) -> t.name) subs) );
        ("secrets", count (List.map (fun (t : Sm.Secret.t) -> t.name) secrets));
        ( "buckets",
          count
            (List.map
               (fun (b : S.Bucket.t) -> Option.value ~default:"" b.name)
               buckets) );
        ( "run services",
          count (List.map (fun (t : Run.Service.t) -> t.name) services) );
        ( "datasets",
          count
            (List.map
               (fun (d : Bq.Dataset_list_datasets_item.t) ->
                 String.map
                   (function '_' -> '-' | c -> c)
                   (Option.value ~default:""
                      (Option.bind d.dataset_reference (fun r -> r.dataset_id))))
               datasets) );
      ]
    in
    check
      (Printf.sprintf "leftovers named %s-* (gcloud-ocaml-check-* in all): %s"
         prefix
         (String.concat ", "
            (List.map (fun (k, (o, a)) -> Printf.sprintf "%s %d (%d)" k o a) n)))
      (List.for_all (fun (_, (o, _)) -> o = 0) n);
    R.return ()

  (* Each part, with the cleanup at the end whatever happens. *)
  let main () =
    pr "== %s, resources %s-*" R.name prefix;
    (* GCLOUD_CHECK_PARTS=names,log names: those parts only. *)
    let only =
      match Sys.getenv_opt "GCLOUD_CHECK_PARTS" with
      | Some l when l <> "" -> Some (String.split_on_char ',' l)
      | _ -> None
    in
    let part name f =
      let skip =
        match only with
        | Some l -> not (List.mem name l || name = "leftovers")
        | None -> false
      in
      if skip then R.return ()
      else
        let* r = attempt f in
        (match r with
        | Ok () -> ()
        | Error e ->
            incr failures;
            Format.printf "%s FAILED: %a@." name G.pp_error e);
        R.return ()
    in
    let* () =
      R.catch
        (fun () ->
          let* () = part "pubsub" pubsub in
          let* () = part "names" reserved_names in
          let* () = part "log names" log_names in
          let* () = part "endpoints" endpoints in
          let* () = part "secretmanager" secretmanager in
          let* () = part "storage" storage in
          let* () = part "bigquery" bigquery in
          let* () = part "logging" logging in
          let* () = part "run" run in
          part "disabled API" disabled_api)
        (fun e ->
          incr failures;
          pr "EXCEPTION: %s" (Printexc.to_string e);
          R.return ())
    in
    let* () = cleanup () in
    let* () = part "leftovers" leftovers in
    pr "== %s: %d failures" R.name !failures;
    R.return !failures
end
