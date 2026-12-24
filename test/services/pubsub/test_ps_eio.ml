(* Http_scenarios with Gcloud_pubsub_eio. *)

module Ps = Gcloud_pubsub_eio

(* Cancellation: the switch of a publisher or subscriber failed while a
   request or a handler runs; what waits on them from outside then gets an
   answer instead of waiting for good. Bounded: the fake holds an answer
   until the client closes the connection (at most 5 s); waits of at most
   2 s, 1 s for those that would otherwise never end. *)
let cancelled_scope ~clock ~conn server =
  let has s sub =
    let k = String.length sub in
    let rec go i =
      i + k <= String.length s && (String.sub s i k = sub || go (i + 1))
    in
    go 0
  in
  let wait_until f =
    let rec go n =
      if (not (f ())) && n > 0 then (
        Eio.Time.sleep clock 0.01;
        go (n - 1))
    in
    go 200
  in
  let sent sub () =
    List.exists
      (fun (r : Fake_api.request) -> has r.target sub)
      (Fake_api.requests server)
  in
  let json = [ ("Content-Type", "application/json") ] in
  let held () =
    Some (200, json, [ Fake_api.Until_closed (Fake_api.gate ()) ])
  in
  let c =
    Gcloud_eio.Client.make ~base_url:(Fake_api.base_url server)
      ~retry:Gcloud_runtime.Retry.none Gcloud_runtime.Anonymous conn
  in
  let failed f =
    try
      Eio.Switch.run (fun sw ->
          f sw;
          Eio.Switch.fail sw Exit)
    with Exit -> ()
  in
  let within_1s f =
    match Eio.Time.with_timeout clock 1. (fun () -> Ok (f ())) with
    | Ok s -> s
    | Error `Timeout -> "still waiting after 1 s"
  in
  print_endline "== Eio: a switch failed during a publish";
  Fake_api.clear server;
  Fake_api.set_streaming server (fun _ -> held ());
  let p = ref None and pub = ref None in
  failed (fun sw ->
      let t = Ps.Publisher.create ~project:"p" c "t" ~sw in
      pub := Some t;
      p := Some (Ps.Publisher.publish t (Gcloud_pubsub.outgoing "x"));
      wait_until (sent ":publish");
      Printf.printf "  the publish sent: %b\n" (sent ":publish" ()));
  Printf.printf "  the message's promise: %s\n"
    (within_1s (fun () ->
         match Ps.await (Option.get !p) with
         | id -> "published " ^ id
         | exception e -> "failed: " ^ Printexc.to_string e));
  Printf.printf "  a flush: %s\n"
    (within_1s (fun () ->
         Ps.Publisher.flush (Option.get !pub);
         "returned"));
  print_endline "== Eio: a switch failed during a handler";
  Fake_api.clear server;
  let pulled = ref false in
  let message =
    {|{"receivedMessages":[{"ackId":"a1","message":{"data":"eA==","messageId":"1","publishTime":"2026-12-05T00:00:00Z"}}]}|}
  in
  Fake_api.set_streaming server (fun r ->
      if has r.target ":pull" && not !pulled then (
        pulled := true;
        Some (200, json, [ Fake_api.Data message ]))
      else if has r.target ":modifyAckDeadline" then
        Some (200, json, [ Fake_api.Data "{}" ])
      else held ());
  let sub = ref None in
  failed (fun sw ->
      let t =
        Ps.Subscriber.start ~project:"p" c "s"
          (fun _ -> Eio.Promise.await (fst (Eio.Promise.create ())))
          ~sw
      in
      sub := Some t;
      wait_until (fun () -> Ps.Subscriber.running t = 1);
      Printf.printf "  handlers running: %d\n" (Ps.Subscriber.running t));
  Printf.printf "  after the switch failed: %d\n"
    (Ps.Subscriber.running (Option.get !sub));
  print_endline "== Eio: a switch failed during an ack request";
  Fake_api.clear server;
  pulled := false;
  (* The fake serves one connection at a time: later pulls answered at
     once (empty), for the ack request to reach it. *)
  Fake_api.set_streaming server (fun r ->
      if has r.target ":pull" then
        if !pulled then Some (200, json, [ Fake_api.Data "{}" ])
        else (
          pulled := true;
          Some (200, json, [ Fake_api.Data message ]))
      else if has r.target ":modifyAckDeadline" then
        Some (200, json, [ Fake_api.Data "{}" ])
      else held ());
  let sub = ref None in
  failed (fun sw ->
      let t = Ps.Subscriber.start ~project:"p" c "s" (fun _ -> ()) ~sw in
      sub := Some t;
      wait_until (sent ":acknowledge");
      Printf.printf "  the ack sent: %b\n" (sent ":acknowledge" ()));
  Fake_api.set_streaming server (fun _ -> None);
  Printf.printf "  then stop: %s\n"
    (within_1s (fun () ->
         match Ps.Subscriber.stop (Option.get !sub) with
         | () -> "returned"
         | exception e -> "failed: " ^ Printexc.to_string e))

let () =
  let server = Fake_api.start () in
  Eio_main.run (fun env ->
      Eio.Switch.run @@ fun sw ->
      let conn =
        Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
          ~clock:(Eio.Stdenv.clock env) ()
      in
      let module S = Ps_http.Http_scenarios.Make (struct
        include Ps

        let client ~base_url =
          Gcloud_eio.Client.make ~base_url ~timeout:10. Gcloud_runtime.Anonymous
            conn

        let return x = x
        let bind x f = f x
        let catch = Gcloud_eio.Io.catch
        let sleep = Eio.Time.sleep (Eio.Stdenv.clock env)
        let use x = x ~sw

        let topic_names ~project ~page_size c =
          List.of_seq
            (Seq.map
               (fun (t : Gcloud_pubsub_v1.Topic.t) -> t.name)
               (Ps.topics ~project ~page_size c))
      end) in
      S.main server;
      cancelled_scope ~clock:(Eio.Stdenv.clock env) ~conn server);
  Fake_api.stop server
