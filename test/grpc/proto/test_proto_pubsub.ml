(* Gcloud_proto_pubsub offline: messages through the descriptors' codecs,
   the descriptors' paths and kinds against the plugin's methods. *)

open Gcloud_proto_pubsub
module M = Gcloud_grpc.Method
module Reader = Ocaml_protoc_plugin.Reader
module Writer = Ocaml_protoc_plugin.Writer

let failures = ref 0

let check what ok =
  if not ok then begin
    incr failures;
    Printf.printf "FAIL %s\n" what
  end

let get what = function
  | Ok v -> Some v
  | Error e ->
      check (what ^ ": " ^ e) false;
      None

let show_error r = Result.map_error Ocaml_protoc_plugin.Result.show_error r

(* Requests: encoded by their method's descriptor, decoded by the
   plugin. *)
let () =
  let req =
    V1.StreamingPullRequest.make ~subscription:"projects/p/subscriptions/s"
      ~ack_ids:[ "a1"; "a2" ] ~modify_deadline_seconds:[ 0; 30 ]
      ~modify_deadline_ack_ids:[ "a3"; "a4" ] ~stream_ack_deadline_seconds:60
      ~client_id:"client-1" ~max_outstanding_messages:1000
      ~max_outstanding_bytes:(1 lsl 33) ()
  in
  let s = M.encode Rpc.Subscriber.streaming_pull req in
  match
    get "StreamingPullRequest"
      (show_error (V1.StreamingPullRequest.from_proto (Reader.create s)))
  with
  | Some r -> check "StreamingPullRequest round trip" (r = req)
  | None -> ()

let publish_request =
  V1.PublishRequest.make ~topic:"projects/p/topics/t"
    ~messages:
      [
        V1.PubsubMessage.make
          ~data:(Bytes.of_string "hello\000\255")
          ~attributes:[ ("k1", "v1"); ("k2", "") ]
          ~ordering_key:"key" ();
        V1.PubsubMessage.make ~data:Bytes.empty
          ~publish_time:
            (Google_types.Timestamp.Google.Protobuf.Timestamp.make
               ~seconds:1_700_000_000 ~nanos:5 ())
          ();
      ]
    ()

let () =
  let s = M.encode Rpc.Publisher.publish publish_request in
  match
    get "PublishRequest"
      (show_error (V1.PublishRequest.from_proto (Reader.create s)))
  with
  | Some r -> check "PublishRequest round trip" (r = publish_request)
  | None -> ()

(* Responses: encoded by the plugin, decoded by the descriptor. *)
let () =
  let resp = V1.PublishResponse.make ~message_ids:[ "1"; "2" ] () in
  let s = Writer.contents (V1.PublishResponse.to_proto resp) in
  match get "PublishResponse" (M.decode Rpc.Publisher.publish s) with
  | Some r -> check "PublishResponse round trip" (r = resp)
  | None -> ()

let () =
  let resp =
    V1.StreamingPullResponse.make
      ~received_messages:
        [
          V1.ReceivedMessage.make ~ack_id:"ack"
            ~message:(V1.PubsubMessage.make ~data:(Bytes.of_string "x") ())
            ~delivery_attempt:2 ();
        ]
      ()
  in
  let s = Writer.contents (V1.StreamingPullResponse.to_proto resp) in
  match
    get "StreamingPullResponse" (M.decode Rpc.Subscriber.streaming_pull s)
  with
  | Some r -> check "StreamingPullResponse round trip" (r = resp)
  | None -> ()

(* A field this version does not know (number 99, a string) is skipped. *)
let () =
  let s =
    Writer.contents
      (V1.PublishResponse.to_proto
         (V1.PublishResponse.make ~message_ids:[ "1" ] ()))
    ^ "\x9a\x06\x03abc"
  in
  match get "unknown field" (M.decode Rpc.Publisher.publish s) with
  | Some r ->
      check "unknown field skipped"
        (r = V1.PublishResponse.make ~message_ids:[ "1" ] ())
  | None -> ()

(* Bytes that are no message: an error, not an exception. *)
let () =
  List.iter
    (fun s ->
      match M.decode Rpc.Publisher.publish s with
      | Error _ -> ()
      | Ok _ -> check (Printf.sprintf "decode %S: an error" s) false
      | exception e ->
          check
            (Printf.sprintf "decode %S raises %s" s (Printexc.to_string e))
            false)
    [ "\x0a"; "\x0a\x05ab"; "\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff" ]

(* Every method: its path is the plugin's, its kind the .proto's (only
   StreamingPull streams in google.pubsub.v1). The list has every method of
   the three services: rpc.ml does not build if one is missing. *)
type any = Any : (_, _, _) M.t * string -> any

let methods =
  [
    Any (Rpc.Publisher.create_topic, V1.Publisher.CreateTopic.name);
    Any (Rpc.Publisher.update_topic, V1.Publisher.UpdateTopic.name);
    Any (Rpc.Publisher.publish, V1.Publisher.Publish.name);
    Any (Rpc.Publisher.get_topic, V1.Publisher.GetTopic.name);
    Any (Rpc.Publisher.list_topics, V1.Publisher.ListTopics.name);
    Any
      ( Rpc.Publisher.list_topic_subscriptions,
        V1.Publisher.ListTopicSubscriptions.name );
    Any
      (Rpc.Publisher.list_topic_snapshots, V1.Publisher.ListTopicSnapshots.name);
    Any (Rpc.Publisher.delete_topic, V1.Publisher.DeleteTopic.name);
    Any (Rpc.Publisher.detach_subscription, V1.Publisher.DetachSubscription.name);
    Any
      (Rpc.Subscriber.create_subscription, V1.Subscriber.CreateSubscription.name);
    Any (Rpc.Subscriber.get_subscription, V1.Subscriber.GetSubscription.name);
    Any
      (Rpc.Subscriber.update_subscription, V1.Subscriber.UpdateSubscription.name);
    Any (Rpc.Subscriber.list_subscriptions, V1.Subscriber.ListSubscriptions.name);
    Any
      (Rpc.Subscriber.delete_subscription, V1.Subscriber.DeleteSubscription.name);
    Any
      (Rpc.Subscriber.modify_ack_deadline, V1.Subscriber.ModifyAckDeadline.name);
    Any (Rpc.Subscriber.acknowledge, V1.Subscriber.Acknowledge.name);
    Any (Rpc.Subscriber.pull, V1.Subscriber.Pull.name);
    Any (Rpc.Subscriber.streaming_pull, V1.Subscriber.StreamingPull.name);
    Any (Rpc.Subscriber.modify_push_config, V1.Subscriber.ModifyPushConfig.name);
    Any (Rpc.Subscriber.get_snapshot, V1.Subscriber.GetSnapshot.name);
    Any (Rpc.Subscriber.list_snapshots, V1.Subscriber.ListSnapshots.name);
    Any (Rpc.Subscriber.create_snapshot, V1.Subscriber.CreateSnapshot.name);
    Any (Rpc.Subscriber.update_snapshot, V1.Subscriber.UpdateSnapshot.name);
    Any (Rpc.Subscriber.delete_snapshot, V1.Subscriber.DeleteSnapshot.name);
    Any (Rpc.Subscriber.seek, V1.Subscriber.Seek.name);
    Any (Rpc.Schema_service.create_schema, V1.SchemaService.CreateSchema.name);
    Any (Rpc.Schema_service.get_schema, V1.SchemaService.GetSchema.name);
    Any (Rpc.Schema_service.list_schemas, V1.SchemaService.ListSchemas.name);
    Any
      ( Rpc.Schema_service.list_schema_revisions,
        V1.SchemaService.ListSchemaRevisions.name );
    Any (Rpc.Schema_service.commit_schema, V1.SchemaService.CommitSchema.name);
    Any
      (Rpc.Schema_service.rollback_schema, V1.SchemaService.RollbackSchema.name);
    Any
      ( Rpc.Schema_service.delete_schema_revision,
        V1.SchemaService.DeleteSchemaRevision.name );
    Any (Rpc.Schema_service.delete_schema, V1.SchemaService.DeleteSchema.name);
    Any
      (Rpc.Schema_service.validate_schema, V1.SchemaService.ValidateSchema.name);
    Any
      ( Rpc.Schema_service.validate_message,
        V1.SchemaService.ValidateMessage.name );
  ]

let () =
  check "35 methods" (List.length methods = 35);
  List.iter
    (fun (Any (m, plugin)) ->
      let path = M.path m in
      check (path ^ " is the plugin's " ^ plugin) (path = plugin);
      check
        (path ^ " in google.pubsub.v1")
        (List.mem (M.service m)
           [
             "google.pubsub.v1.Publisher";
             "google.pubsub.v1.Subscriber";
             "google.pubsub.v1.SchemaService";
           ]);
      let expected =
        if path = "/google.pubsub.v1.Subscriber/StreamingPull" then
          "bidi streaming"
        else "unary"
      in
      check (path ^ " is " ^ expected) (M.kind_to_string (M.kind m) = expected))
    methods;
  check "StreamingPull's path"
    (M.path Rpc.Subscriber.streaming_pull
    = "/google.pubsub.v1.Subscriber/StreamingPull");
  check "Publish's path"
    (M.path Rpc.Publisher.publish = "/google.pubsub.v1.Publisher/Publish");
  (match M.kind Rpc.Subscriber.streaming_pull with Bidi_streaming -> ());
  match M.kind Rpc.Publisher.publish with Unary -> ()

let () =
  if !failures > 0 then begin
    Printf.printf "%d failure(s)\n" !failures;
    exit 1
  end
  else print_endline "ok"
