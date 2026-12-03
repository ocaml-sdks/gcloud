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
    let conn = Gcloud_eio.conn ~net:env#net ~clock:env#clock () in
    let client = Gcloud_eio.Client.default conn in
    Eio.Switch.run @@ fun sw ->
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
