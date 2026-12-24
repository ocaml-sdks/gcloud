(* Examples of doc/services/pubsub.md. *)

module Lwt_example = struct
  (* BEGIN lwt *)
  let ( let* ) = Lwt.bind

  module Ps = Gcloud_pubsub_lwt

  let main () =
    let* client = Gcloud_lwt.Client.default () in
    let* _ = Ps.create_topic client "orders" in
    let* _ = Ps.create_subscription client ~topic:"orders" "orders-worker" in
    let p = Ps.Publisher.create client "orders" in
    let ids =
      List.init 100 (fun i ->
          Ps.Publisher.publish p (Gcloud_pubsub.outgoing (string_of_int i)))
    in
    let* () = Ps.Publisher.close p in
    let* _ids = Lwt.all ids in
    let s =
      Ps.Subscriber.start client "orders-worker" (fun m ->
          Lwt_io.printlf "%s: %s" m.id m.data)
    in
    let* () = Lwt_unix.sleep 30. in
    Ps.Subscriber.stop s
  (* END lwt *)

  let generated client ~project =
    (* BEGIN generated *)
    let* policy =
      Gcloud_lwt.run client
        (Gcloud_pubsub_v1.Projects.Topics.get_iam_policy
           ~resource:(Gcloud_pubsub.topic_name ~project "orders")
           ())
    in
    (* END generated *)
    Lwt.return policy
end

module Eio_example = struct
  (* BEGIN eio *)
  module Ps = Gcloud_pubsub_eio

  let main env =
    Eio.Switch.run @@ fun sw ->
    let conn = Gcloud_eio.make ~sw ~net:env#net ~clock:env#clock () in
    let client = Gcloud_eio.Client.default conn in
    let p = Ps.Publisher.create client "orders" ~sw in
    let id =
      Ps.Publisher.publish p
        (Gcloud_pubsub.outgoing ~ordering_key:"user-1" "hello")
    in
    Ps.Publisher.close p;
    print_endline (Eio.Promise.await_exn id);
    let s =
      Ps.Subscriber.start client "orders-worker" ~sw (fun m ->
          print_endline m.data)
    in
    Eio.Time.sleep env#clock 30.;
    Ps.Subscriber.stop s
  (* END eio *)
end

module Async_example = struct
  (* BEGIN async *)
  open Async
  module Ps = Gcloud_pubsub_async

  let main client =
    let p = Ps.Publisher.create client "orders" in
    let id = Ps.Publisher.publish p (Gcloud_pubsub.outgoing "hello") in
    Ps.Publisher.close p >>= fun () ->
    Ps.await id >>= fun id ->
    print_endline id;
    let s =
      Ps.Subscriber.start client "orders-worker" (fun m ->
          print_endline m.data;
          return ())
    in
    after (Core.Time_float.Span.of_sec 30.) >>= fun () -> Ps.Subscriber.stop s
  (* END async *)
end

module Streaming_lwt = struct
  (* BEGIN streaming-lwt *)
  let ( let* ) = Lwt.bind

  module Sub = Gcloud_pubsub_grpc_lwt.Subscriber

  let main ~project =
    let* ch = Gcloud_grpc_lwt.default_channel "pubsub.googleapis.com" in
    let settings =
      { Gcloud_pubsub_grpc.default with max_outstanding = 200; streams = 2 }
    in
    let s =
      Sub.start ~settings ch ~project "orders-worker" (fun m ->
          Lwt_io.printlf "%s: %s" m.id m.data)
    in
    let* () = Lwt_unix.sleep 30. in
    let* () = Sub.stop ~grace:10. s in
    Gcloud_grpc_lwt.Channel.shutdown ch
  (* END streaming-lwt *)

  (* BEGIN streaming-pull *)
  (* One message of an exactly-once subscription, and its ack's outcome. *)
  let take_one ch ~project =
    let s = Sub.create ch ~project "payments-worker" in
    let* m = Sub.next s in
    let* () =
      match m with
      | None -> Lwt.return_unit
      | Some m -> (
          let* r = Sub.ack s m in
          match r with
          | Gcloud_pubsub_grpc.Acked -> Lwt_io.printl "acknowledged"
          | Failed Gcloud_pubsub.Invalid_ack_id ->
              Lwt_io.printl "too late: it will be delivered again"
          | Failed _ | Expired -> Lwt_io.printl "not acknowledged")
    in
    Sub.stop s
  (* END streaming-pull *)
end

module Streaming_eio = struct
  (* BEGIN streaming-eio *)
  module Sub = Gcloud_pubsub_grpc_eio.Subscriber

  let main ~net ~clock ~project =
    Eio.Switch.run @@ fun sw ->
    let ch =
      Gcloud_grpc_eio.default_channel ~sw ~net ~clock "pubsub.googleapis.com"
    in
    let s =
      Sub.start ~sw ch ~project "orders-worker" (fun m -> print_endline m.data)
    in
    Eio.Time.sleep clock 30.;
    Sub.stop s;
    Gcloud_grpc_eio.Channel.shutdown ch
  (* END streaming-eio *)
end

module Streaming_eio_subscribe = struct
  (* BEGIN streaming-eio-subscribe *)
  (* Runs until the program is told to end ([stop] resolved): the handlers
     running then have 10 s to finish, their acks are sent. *)
  let worker ~net ~clock ~project ~stop =
    Eio.Switch.run @@ fun sw ->
    let ch =
      Gcloud_grpc_eio.default_channel ~sw ~net ~clock "pubsub.googleapis.com"
    in
    Eio.Fiber.first
      (fun () ->
        Gcloud_pubsub_grpc_eio.subscribe ~grace:10. ch ~project "orders-worker"
          (fun m -> print_endline m.data))
      (fun () -> Eio.Promise.await stop);
    Gcloud_grpc_eio.Channel.shutdown ch
  (* END streaming-eio-subscribe *)
end

module Streaming_async = struct
  (* BEGIN streaming-async *)
  open Async
  module Sub = Gcloud_pubsub_grpc_async.Subscriber

  let main ~project =
    Gcloud_grpc_async.default_channel "pubsub.googleapis.com" >>= fun ch ->
    let s =
      Sub.start ch ~project "orders-worker" (fun m ->
          print_endline m.data;
          return ())
    in
    after (Core.Time_float.Span.of_sec 30.) >>= fun () ->
    Sub.stop s >>= fun () -> Gcloud_grpc_async.Channel.shutdown ch
  (* END streaming-async *)
end
