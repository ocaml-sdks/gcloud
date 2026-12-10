(* Live checks of gcloud-grpc on Pub/Sub, the same for each runner: unary
   calls (CreateTopic, GetTopic, Publish, CreateSubscription), and
   StreamingPull (receive, acknowledge, half-close and its status; a
   cancelled stream; a deadline; a missing subscription), NOT_FOUND with
   its details. Resources are named gcloud-ocaml-check-grpc-*, in the
   project GCLOUD_CHECK_PROJECT, and deleted at the end, also on failure.
   The output names the project PROJECT, and shows no token, message id
   or ack id. *)

module G = Gcloud_runtime
module Code = Gcloud_grpc.Code
module Status = Gcloud_grpc.Status
module V1 = Gcloud_proto_pubsub.V1
module Rpc = Gcloud_proto_pubsub.Rpc

module type RUNNER = sig
  include Gcloud_grpc.Client.S

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val name : string

  val channel : unit -> Channel.t io
  (** To pubsub.googleapis.com, with application default credentials. *)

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
    Printf.sprintf "gcloud-ocaml-check-grpc-%s-%08x" R.name
      (Random.bits () land 0xffffffff)

  let topic = Printf.sprintf "projects/%s/topics/%s" project prefix

  let subscription =
    Printf.sprintf "projects/%s/subscriptions/%s" project prefix

  let redact s =
    let p = project in
    let n = String.length p in
    let b = Buffer.create (String.length s) in
    let rec go i =
      if i >= String.length s then ()
      else if i + n <= String.length s && String.sub s i n = p then (
        Buffer.add_string b "PROJECT";
        go (i + n))
      else (
        Buffer.add_char b s.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents b

  let pr fmt = Printf.ksprintf (fun s -> print_endline (redact s)) fmt
  let failures = ref 0

  let fail what msg =
    incr failures;
    pr "FAILED %s: %s" what msg

  let error_to_string = function
    | G.Error e -> Format.asprintf "%a" G.pp_error e
    | e -> Printexc.to_string e

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (fun e -> R.return (Error e))

  let detail_names details =
    String.concat ", "
      (List.map
         (function
           | G.Details.Error_info i ->
               Printf.sprintf "ErrorInfo(%s, %s)" i.reason i.domain
           | Retry_info d -> Printf.sprintf "RetryInfo(%gs)" d
           | Resource_info r ->
               Printf.sprintf "ResourceInfo(%s)" r.resource_type
           | Localized_message _ -> "LocalizedMessage"
           | Bad_request _ -> "BadRequest"
           | Help _ -> "Help"
           | Quota_failure _ -> "QuotaFailure"
           | Precondition_failure _ -> "PreconditionFailure"
           | Request_info _ -> "RequestInfo"
           | Debug_info _ -> "DebugInfo"
           | Other _ -> "other")
         details)

  let details_of (s : Status.t) = detail_names s.details

  let show_status (s : Status.t) =
    Printf.sprintf "%s (%s)%s" (Status.to_string s)
      (match s.origin with
      | Server -> "server"
      | Response -> "response"
      | Client -> "client")
      (if s.details = [] then "" else ", details: " ^ details_of s)

  (* A step that must succeed. *)
  let step what f =
    let t = Unix.gettimeofday () in
    let* r = attempt f in
    match r with
    | Ok v ->
        pr "ok %s (%.2f s)" what (Unix.gettimeofday () -. t);
        R.return (Some v)
    | Error e ->
        fail what (error_to_string e);
        R.return None

  let unary ?wait_for_ready ch m ?(params = []) req =
    R.unary ?wait_for_ready ~timeout:30. ~request_params:params ch m req

  let publish ch n =
    let messages =
      List.init n (fun i ->
          V1.PubsubMessage.make
            ~data:(Bytes.of_string (Printf.sprintf "message %d" i))
            ())
    in
    unary ch Rpc.Publisher.publish
      ~params:[ ("topic", topic) ]
      (V1.PublishRequest.make ~topic ~messages ())

  let pull_request ?(subscription = subscription) () =
    V1.StreamingPullRequest.make ~subscription ~stream_ack_deadline_seconds:10
      ~client_id:prefix ()

  let streaming_pull ?timeout ch =
    R.bidi_streaming ?timeout
      ~request_params:[ ("subscription", subscription) ]
      ch Rpc.Subscriber.streaming_pull

  (* Messages until [n] have arrived, within [within] seconds. *)
  let receive s n within =
    let deadline = Unix.gettimeofday () +. within in
    let rec go acc =
      if List.length acc >= n then R.return (Ok acc)
      else
        let left = deadline -. Unix.gettimeofday () in
        if left <= 0. then
          R.return
            (Error (Printf.sprintf "%d of %d messages" (List.length acc) n))
        else
          let* r = R.Stream.next ~timeout:left s in
          match r with
          | `Message (resp : V1.StreamingPullResponse.t) ->
              go (acc @ resp.received_messages)
          | `End st -> R.return (Error ("stream ended: " ^ show_status st))
          | `Timeout -> go acc
    in
    go []

  let pull_and_ack ch =
    let* s = streaming_pull ~timeout:90. ch in
    let* () = R.Stream.send s (pull_request ()) in
    let* r = receive s 3 60. in
    match r with
    | Error m ->
        R.Stream.cancel s;
        R.return (Error m)
    | Ok msgs ->
        let data =
          List.sort compare
            (List.map
               (fun (m : V1.ReceivedMessage.t) ->
                 match m.message with
                 | Some p -> Bytes.to_string p.data
                 | None -> "")
               msgs)
        in
        pr "  received %d messages: %s" (List.length msgs)
          (String.concat ", " data);
        let ack_ids =
          List.map (fun (m : V1.ReceivedMessage.t) -> m.ack_id) msgs
        in
        let* () = R.Stream.send s (V1.StreamingPullRequest.make ~ack_ids ()) in
        pr "  acknowledged %d" (List.length ack_ids);
        let* () = R.Stream.close_send s in
        (* After the half-close, the server ends the stream. *)
        let* r = R.Stream.next ~timeout:30. s in
        (match r with
        | `End st -> pr "  after half-close: %s" (show_status st)
        | `Message _ -> pr "  after half-close: a message"
        | `Timeout ->
            pr "  after half-close: no status within 30 s, cancelled";
            R.Stream.cancel s);
        R.return (Ok (List.length msgs))

  (* A deletion, NOT_FOUND being fine; on another failure, once more on a
     fresh channel. *)
  let delete ch ~created what f =
    let once ch =
      let* r = attempt (fun () -> f ch) in
      match r with
      | Ok () -> R.return (Ok "deleted")
      | Error (G.Error e) when Status.code_of_error e = Some Code.Not_found ->
          R.return (Ok "not found")
      | Error e -> R.return (Error (error_to_string e))
    in
    let* r = once ch in
    let* r =
      match r with
      | Ok _ -> R.return r
      | Error m ->
          pr "  %s failed (%s): again on a new channel" what m;
          let* ch' = R.channel () in
          let* r = once ch' in
          let* () = R.Channel.shutdown ~grace:1. ch' in
          R.return r
    in
    (match r with
    | Ok "not found" when created -> fail what "not found"
    | Ok how -> pr "ok %s: %s" what how
    | Error m -> fail (what ^ " (NOT DELETED)") m);
    R.return ()

  let cleanup ch ~created_sub ~created_topic =
    let* () =
      delete ch ~created:created_sub "DeleteSubscription" (fun ch ->
          unary ~wait_for_ready:true ch Rpc.Subscriber.delete_subscription
            ~params:[ ("subscription", subscription) ]
            (V1.DeleteSubscriptionRequest.make ~subscription ()))
    in
    delete ch ~created:created_topic "DeleteTopic" (fun ch ->
        unary ~wait_for_ready:true ch Rpc.Publisher.delete_topic
          ~params:[ ("topic", topic) ]
          (V1.DeleteTopicRequest.make ~topic ()))

  (* The project's topics and subscriptions named gcloud-ocaml-check-grpc-*
     (ListTopics, ListSubscriptions, every page). *)
  let list_leftovers ch =
    let check_prefix = "gcloud-ocaml-check-grpc-" in
    let ours name =
      match String.rindex_opt name '/' with
      | Some i ->
          let n = String.sub name (i + 1) (String.length name - i - 1) in
          String.length n >= String.length check_prefix
          && String.sub n 0 (String.length check_prefix) = check_prefix
      | None -> false
    in
    let project_name = "projects/" ^ project in
    let rec topics token acc =
      let* (r : V1.ListTopicsResponse.t) =
        unary ~wait_for_ready:true ch Rpc.Publisher.list_topics
          ~params:[ ("project", project_name) ]
          (V1.ListTopicsRequest.make ~project:project_name ~page_size:1000
             ~page_token:token ())
      in
      let acc =
        acc
        @ List.filter ours (List.map (fun (t : V1.Topic.t) -> t.name) r.topics)
      in
      if r.next_page_token = "" then R.return acc
      else topics r.next_page_token acc
    in
    let rec subscriptions token acc =
      let* (r : V1.ListSubscriptionsResponse.t) =
        unary ~wait_for_ready:true ch Rpc.Subscriber.list_subscriptions
          ~params:[ ("project", project_name) ]
          (V1.ListSubscriptionsRequest.make ~project:project_name
             ~page_size:1000 ~page_token:token ())
      in
      let acc =
        acc
        @ List.filter ours
            (List.map (fun (t : V1.Subscription.t) -> t.name) r.subscriptions)
      in
      if r.next_page_token = "" then R.return acc
      else subscriptions r.next_page_token acc
    in
    let* r =
      attempt (fun () ->
          let* t = topics "" [] in
          let* s = subscriptions "" [] in
          R.return (t, s))
    in
    (match r with
    | Ok (t, s) ->
        pr "listing gcloud-ocaml-check-grpc-*: topics [%s], subscriptions [%s]"
          (String.concat " " t) (String.concat " " s)
    | Error e -> fail "listing" (error_to_string e));
    R.return ()

  let main () =
    pr "gRPC live check (%s): topic and subscription %s" R.name prefix;
    let* ch = R.channel () in
    let created_topic = ref false and created_sub = ref false in
    let* r =
      attempt @@ fun () ->
      let* r =
        step "CreateTopic" (fun () ->
            unary ch Rpc.Publisher.create_topic
              ~params:[ ("name", topic) ]
              (V1.Topic.make ~name:topic ()))
      in
      created_topic := r <> None;
      let* r =
        step "GetTopic" (fun () ->
            unary ch Rpc.Publisher.get_topic
              ~params:[ ("topic", topic) ]
              (V1.GetTopicRequest.make ~topic ()))
      in
      (match r with
      | Some (t : V1.Topic.t) ->
          if t.name <> topic then fail "GetTopic" ("name " ^ t.name)
      | None -> ());
      let* r =
        step "CreateSubscription" (fun () ->
            unary ch Rpc.Subscriber.create_subscription
              ~params:[ ("name", subscription) ]
              (V1.Subscription.make ~name:subscription ~topic
                 ~ack_deadline_seconds:10 ()))
      in
      created_sub := r <> None;
      let* r = step "Publish" (fun () -> publish ch 3) in
      (match r with
      | Some ids -> pr "  %d message ids" (List.length ids)
      | None -> ());
      let* r =
        step "StreamingPull: receive, ack, half-close" (fun () ->
            pull_and_ack ch)
      in
      (match r with Some (Error m) -> fail "StreamingPull" m | _ -> ());
      (* The messages acknowledged do not come back: the stream ends with
         its deadline, empty (their ack deadline, 10 s, is within it). *)
      let* _ =
        step "StreamingPull: deadline" (fun () ->
            let* s = streaming_pull ~timeout:15. ch in
            let* () = R.Stream.send s (pull_request ()) in
            let* r = receive s 1 30. in
            let* st = R.Stream.status s in
            pr "  %s; %s" (show_status st)
              (match r with
              | Ok l ->
                  Printf.sprintf "%d messages (not acknowledged?)"
                    (List.length l)
              | Error m -> m);
            if st.code <> Code.Deadline_exceeded then
              fail "deadline" (show_status st);
            (match r with
            | Ok _ -> fail "deadline" "messages redelivered"
            | Error _ -> ());
            R.return ())
      in
      let* _ =
        step "StreamingPull: cancel" (fun () ->
            let* s = streaming_pull ~timeout:60. ch in
            let* () = R.Stream.send s (pull_request ()) in
            let* () = R.sleep 1. in
            R.Stream.cancel s;
            let* st = R.Stream.status s in
            pr "  %s" (show_status st);
            if st.code <> Code.Cancelled then fail "cancel" (show_status st);
            R.return ())
      in
      let* _ =
        step "GetTopic: NOT_FOUND" (fun () ->
            let missing = topic ^ "-missing" in
            let* r =
              attempt (fun () ->
                  unary ch Rpc.Publisher.get_topic
                    ~params:[ ("topic", missing) ]
                    (V1.GetTopicRequest.make ~topic:missing ()))
            in
            (match r with
            | Error (G.Error (Api e) as exn) ->
                pr "  HTTP %d %s: %s; details: %s" e.code
                  (Option.value e.status ~default:"-")
                  e.message
                  (match G.Details.of_error e with
                  | [] -> "none"
                  | l -> detail_names l);
                if
                  Status.code_of_error
                    (match exn with G.Error e -> e | _ -> assert false)
                  <> Some Code.Not_found
                then fail "NOT_FOUND" (error_to_string exn)
            | Error e -> fail "NOT_FOUND" (error_to_string e)
            | Ok _ -> fail "NOT_FOUND" "found");
            R.return ())
      in
      let* _ =
        step "StreamingPull: NOT_FOUND" (fun () ->
            let missing = subscription ^ "-missing" in
            let* s =
              R.bidi_streaming ~timeout:30.
                ~request_params:[ ("subscription", missing) ]
                ch Rpc.Subscriber.streaming_pull
            in
            let* () = R.Stream.send s (pull_request ~subscription:missing ()) in
            let* st = R.Stream.status s in
            pr "  %s" (show_status st);
            if st.code <> Code.Not_found then
              fail "StreamingPull NOT_FOUND" (show_status st);
            R.return ())
      in
      R.return ()
    in
    (match r with
    | Ok () -> ()
    | Error e -> fail "unexpected" (error_to_string e));
    (* Cleanup, whatever happened (a create that failed here may have
       succeeded at the server). *)
    let* () =
      cleanup ch ~created_sub:!created_sub ~created_topic:!created_topic
    in
    let* () = list_leftovers ch in
    pr "connections opened: %d" (R.Channel.connections_opened ch);
    let* () = R.Channel.shutdown ~grace:2. ch in
    pr "%s"
      (if !failures = 0 then "all passed"
       else Printf.sprintf "%d FAILED" !failures);
    R.return (if !failures = 0 then 0 else 1)
end
