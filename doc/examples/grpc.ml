(* Examples of doc/grpc.md. *)

module V1 = Gcloud_proto_pubsub.V1
module Rpc = Gcloud_proto_pubsub.Rpc

module Lwt_unary = struct
  (* BEGIN lwt-unary *)
  let ( let* ) = Lwt.bind

  let show_topic ~project ~topic =
    let* ch = Gcloud_grpc_lwt.default_channel "pubsub.googleapis.com" in
    let name = Printf.sprintf "projects/%s/topics/%s" project topic in
    let* (t : V1.Topic.t) =
      Gcloud_grpc_lwt.unary ~timeout:30.
        ~request_params:[ ("topic", name) ]
        ch Rpc.Publisher.get_topic
        (V1.GetTopicRequest.make ~topic:name ())
    in
    print_endline t.name;
    Gcloud_grpc_lwt.Channel.shutdown ch
  (* END lwt-unary *)

  (* BEGIN lwt-publish *)
  let publish ch ~topic messages =
    let messages =
      List.map
        (fun s -> V1.PubsubMessage.make ~data:(Bytes.of_string s) ())
        messages
    in
    Gcloud_grpc_lwt.unary ~timeout:30.
      ~request_params:[ ("topic", topic) ]
      ch Rpc.Publisher.publish
      (V1.PublishRequest.make ~topic ~messages ())
  (* END lwt-publish *)

  (* BEGIN lwt-errors *)
  let topic_exists ch ~topic =
    Lwt.catch
      (fun () ->
        let* _ =
          Gcloud_grpc_lwt.unary ch Rpc.Publisher.get_topic
            (V1.GetTopicRequest.make ~topic ())
        in
        Lwt.return true)
      (function
        | Gcloud_runtime.Error e
          when Gcloud_grpc.Status.code_of_error e
               = Some Gcloud_grpc.Code.Not_found ->
            Lwt.return false
        | e -> Lwt.fail e)
  (* END lwt-errors *)

  (* BEGIN lwt-cancel *)
  (* The next message within [seconds], or the call is cancelled. *)
  let next_or_cancel stream seconds =
    let* r =
      Lwt.pick
        [
          Lwt.map Option.some (Gcloud_grpc_lwt.Stream.recv stream);
          Lwt.map (fun () -> None) (Lwt_unix.sleep seconds);
        ]
    in
    Lwt.return (Option.join r)
  (* END lwt-cancel *)
end

module Eio_pull = struct
  (* BEGIN eio-pull *)
  (* Receives messages of a subscription for [seconds], acknowledging
     each. *)
  let pull ~sw ~net ~clock ~subscription ~seconds =
    let ch =
      Gcloud_grpc_eio.default_channel ~sw ~net ~clock "pubsub.googleapis.com"
    in
    let stream =
      Gcloud_grpc_eio.bidi_streaming ~timeout:seconds
        ~request_params:[ ("subscription", subscription) ]
        ch Rpc.Subscriber.streaming_pull
    in
    Gcloud_grpc_eio.Stream.send stream
      (V1.StreamingPullRequest.make ~subscription
         ~stream_ack_deadline_seconds:60 ());
    let rec loop () =
      match Gcloud_grpc_eio.Stream.next stream with
      | `Message (r : V1.StreamingPullResponse.t) ->
          List.iter
            (fun (m : V1.ReceivedMessage.t) ->
              Option.iter
                (fun (p : V1.PubsubMessage.t) ->
                  print_endline (Bytes.to_string p.data))
                m.message)
            r.received_messages;
          let ack_ids =
            List.map
              (fun (m : V1.ReceivedMessage.t) -> m.ack_id)
              r.received_messages
          in
          Gcloud_grpc_eio.Stream.send stream
            (V1.StreamingPullRequest.make ~ack_ids ());
          loop ()
      | `End (s : Gcloud_grpc.Status.t) ->
          Format.printf "stream ended: %a@." Gcloud_grpc.Status.pp s
      | `Timeout -> loop ()
    in
    loop ()
  (* END eio-pull *)
end

module Async_unary = struct
  open Async_kernel

  (* BEGIN async-unary *)
  let topic_names ~project =
    let project = "projects/" ^ project in
    Deferred.bind (Gcloud_grpc_async.default_channel "pubsub.googleapis.com")
      ~f:(fun ch ->
        Deferred.map
          (Gcloud_grpc_async.unary
             ~request_params:[ ("project", project) ]
             ch Rpc.Publisher.list_topics
             (V1.ListTopicsRequest.make ~project ()))
          ~f:(fun (r : V1.ListTopicsResponse.t) ->
            List.map (fun (t : V1.Topic.t) -> t.name) r.topics))
  (* END async-unary *)
end

module Emulator = struct
  (* BEGIN emulator *)
  (* The Pub/Sub emulator (gcloud beta emulators pubsub start): HTTP/2 in
     clear, no credentials. *)
  let emulator () =
    Gcloud_grpc_lwt.channel ~transport:Gcloud_grpc.Client.Plain ~port:8085
      "localhost"
  (* END emulator *)

  (* BEGIN config *)
  let config =
    {
      Gcloud_grpc.Client.default_config with
      connection =
        {
          Gcloud_grpc.Connection.default_config with
          max_receive = 16 * 1024 * 1024;
          max_queued = 1024 * 1024;
        };
      keepalive = Some { interval = 60.; timeout = 20.; without_calls = false };
    }
  (* END config *)
end
