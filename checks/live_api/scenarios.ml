(* The live checks, once for every runner: Pub/Sub (topics, a
   subscription, publish, pull, acknowledge, topics listed by pages),
   Secret Manager (a secret, two versions, bytes read back, versions
   listed), Storage (two buckets listed by pages, a label patched, folders
   renamed and deleted through long-running operations), Logging (read
   only: entries listed by pages, the token in the body), and errors (404,
   409, 400, 403 from a disabled API). Every resource is named
   gcloud-ocaml-check-RUNNER-RANDOM and deleted at the end, also on
   failure; what could not be deleted is printed. *)

module P = Gcloud_pubsub_v1
module Sm = Gcloud_secretmanager_v1
module S = Gcloud_storage_v1
module Crm = Gcloud_cloudresourcemanager_v3
module Lg = Gcloud_logging_v2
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
            | None -> (p ^ ": not in the schema") :: acc)
          acc ma
    | Array (la, _), Array (lb, _) when List.length la = List.length lb ->
        List.fold_left2 (fun acc x y -> diff (path ^ "[]") x y acc) acc la lb
    | String (x, _), String (y, _) when x = y -> acc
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
        | Ok back -> (
            match List.sort_uniq compare (diff "" raw back []) with
            | [] -> pr "shape of %s: as generated" what
            | l -> List.iter (fun d -> pr "shape of %s: %s" what d) l));
        R.return ()
    | _ -> R.return ()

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
          check ("pubsub: created " ^ topic i) (t.name = Some (topic i));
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
    pr "pubsub: subscription created, ack deadline %s s, state %s"
      (Option.fold ~none:"-" ~some:string_of_int s.ack_deadline_seconds)
      (match s.state with
      | Some st -> (
          match Jsont_bytesrw.encode_string P.Subscription_state.jsont st with
          | Ok j -> j
          | Error _ -> "?")
      | None -> "-");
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
    check "pubsub: published 3 messages"
      (List.length (Option.value ~default:[] r.message_ids) = 3);
    let rec pull acc tries =
      if List.length acc >= 3 || tries = 0 then R.return acc
      else
        let* (r : P.Pull_response.t) =
          R.run
            (P.Projects.Subscriptions.pull ~subscription:sub
               ~body:(P.Pull_request.make ~max_messages:10 ())
               ())
        in
        let msgs = Option.value ~default:[] r.received_messages in
        let* () =
          if msgs = [] then R.sleep 1.
          else
            R.run
              (P.Projects.Subscriptions.acknowledge ~subscription:sub
                 ~body:
                   (P.Acknowledge_request.make
                      ~ack_ids:
                        (List.filter_map
                           (fun (m : P.Received_message.t) -> m.ack_id)
                           msgs)
                      ())
                 ())
        in
        pull (acc @ msgs) (tries - 1)
    in
    let* msgs = pull [] 10 in
    let got =
      List.sort compare
        (List.filter_map
           (fun (m : P.Received_message.t) ->
             Option.bind m.message (fun (m : P.Pubsub_message.t) -> m.data))
           msgs)
    in
    check "pubsub: pulled and acknowledged the 3 messages, bytes intact"
      (got = List.map data [ 1; 2; 3 ]);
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
          has_prefix
            (parent ^ "/topics/" ^ prefix)
            (Option.value ~default:"" t.name))
        all
    in
    check "pubsub: all ~page_size:2 has the 3 topics"
      (List.length mine = 3 && List.length all = n);
    let* first = R.first_items 2 (list 1) in
    check "pubsub: the iterator's first 2 items" (List.length first = 2);
    let* () = shape "a topic" (P.Projects.Topics.get ~topic:(topic 1) ()) in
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
                  (Sm.Replication.make ~automatic:(Sm.Automatic.make ()) ())
                ~labels:(G.String_map.singleton "check" "phase3")
                ())
           ())
    in
    on_cleanup ("secret " ^ secret) (fun () ->
        R.run (Sm.Projects.Secrets.delete ~name:secret ()));
    pr "secretmanager: created, create_time %s"
      (Option.value ~default:"-" s.create_time);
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
          pr "secretmanager: added %s" (Option.value ~default:"?" v.name);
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
               (String.length (Option.value ~default:"" p.data))
               (Option.fold ~none:"absent" ~some:Int64.to_string p.data_crc32c))
            (p.data = Some (List.nth payloads (i - 1)));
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
              Printf.sprintf "%s %s"
                (Option.value ~default:"?" v.name |> Filename.basename)
                (match v.state with
                | Some st -> (
                    match
                      Jsont_bytesrw.encode_string Sm.Secret_version_state.jsont
                        st
                    with
                    | Ok j -> j
                    | Error _ -> "?")
                | None -> "-"))
            vs));
    check "secretmanager: 2 versions" (List.length vs = 2);
    let* () = shape "a secret" (Sm.Projects.Secrets.get ~name:secret ()) in
    let* () =
      shape "a secret version"
        (Sm.Projects.Secrets.Versions.get ~name:(secret ^ "/versions/1") ())
    in
    let* () =
      shape "a secret access"
        (Sm.Projects.Secrets.Versions.access ~name:(secret ^ "/versions/2") ())
    in
    (* google-duration members are strings (PLAN 6.7): an invalid one
       reaches the API, whose JSON parser answers with a BadRequest. *)
    let* () =
      expect_error "secretmanager: 400, an invalid duration" (fun () ->
          R.run
            (Sm.Projects.Secrets.create ~parent ~secret_id:(prefix ^ "-ttl")
               ~body:
                 (Sm.Secret.make
                    ~replication:
                      (Sm.Replication.make ~automatic:(Sm.Automatic.make ()) ())
                    ~ttl:"bogus" ())
               ()))
    in
    expect_error "secretmanager: 400, an invalid secret id" (fun () ->
        R.run
          (Sm.Projects.Secrets.create ~parent ~secret_id:"not a valid id!"
             ~body:
               (Sm.Secret.make
                  ~replication:
                    (Sm.Replication.make ~automatic:(Sm.Automatic.make ()) ())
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
    let* (b : S.Bucket.t) =
      R.run
        (S.Buckets.patch ~bucket:b1
           ~body:(S.Bucket.make ~labels:(G.String_map.singleton "phase" "3") ())
           ())
    in
    check "storage: label patched"
      (Option.bind b.labels (G.String_map.find_opt "phase") = Some "3");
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
    let* (f : S.Folder.t) = R.wait op in
    (* The result is google.storage.control.v2.Folder, named in full. *)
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
         (Option.value ~default:"?" f.name)
         ty)
      (match f.name with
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
    shape "a page of log entries" list

  let disabled_api () =
    expect_error "cloudresourcemanager (disabled): 403" (fun () ->
        R.run (Crm.Projects.get ~name:("projects/" ^ project) ()))

  (* Each part, with the cleanup at the end whatever happens. *)
  let main () =
    pr "== %s, resources %s-*" R.name prefix;
    let part name f =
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
          let* () = part "secretmanager" secretmanager in
          let* () = part "storage" storage in
          let* () = part "logging" logging in
          part "disabled API" disabled_api)
        (fun e ->
          incr failures;
          pr "EXCEPTION: %s" (Printexc.to_string e);
          R.return ())
    in
    let* () = cleanup () in
    pr "== %s: %d failures" R.name !failures;
    R.return !failures
end
