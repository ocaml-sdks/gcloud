(* Publish and subscribe: creates the topic NAME and the subscription
   NAME-sub, publishes N messages through a batching publisher, receives
   them with a subscriber loop, then deletes both: main.exe NAME [N] *)

let ( let* ) = Lwt.bind

module Ps = Gcloud_pubsub_lwt

let main name n =
  let* client = Gcloud_lwt.Client.default () in
  let sub = name ^ "-sub" in
  let* _ = Ps.create_topic client name in
  Lwt.finalize
    (fun () ->
      let* _ = Ps.create_subscription client ~topic:name sub in
      Lwt.finalize
        (fun () ->
          let p = Ps.Publisher.create client name in
          let ids =
            List.init n (fun i ->
                Ps.Publisher.publish p
                  (Gcloud_pubsub.outgoing (Printf.sprintf "message %d" i)))
          in
          let* () = Ps.Publisher.close p in
          let* ids = Lwt.all ids in
          Printf.printf "published %d messages\n%!" (List.length ids);
          let received = ref 0 in
          let all, all_received = Lwt.wait () in
          let s =
            Ps.Subscriber.start client sub (fun m ->
                incr received;
                Printf.printf "received %s\n%!" m.data;
                if !received = n then Lwt.wakeup_later all_received ();
                Lwt.return ())
          in
          let* () =
            Lwt.pick
              [ all; Lwt.bind (Lwt_unix.sleep 120.) (fun () -> Lwt.return ()) ]
          in
          let* () = Ps.Subscriber.stop s in
          Printf.printf "received %d of %d\n" !received n;
          Lwt.return ())
        (fun () -> Ps.delete_subscription client sub))
    (fun () -> Ps.delete_topic client name)

let () =
  let name = Sys.argv.(1) in
  let n = if Array.length Sys.argv > 2 then int_of_string Sys.argv.(2) else 5 in
  try Lwt_main.run (main name n)
  with Gcloud_runtime.Error e ->
    Format.eprintf "%a@." Gcloud_runtime.pp_error e;
    exit 1
