(* Scenarios with Gcloud_firestore_eio. *)

module Fs = Gcloud_firestore_eio

(* The client's switch failed by another of its fibres during a
   transaction: the rollback, protected, reaches the server, and the switch
   ends after it, with the failure (httpc's Eio driver keeps its
   connections and timers for protected work once the switch is
   cancelled). *)
let failed_switch env server =
  print_endline "== the client's switch failed during a transaction";
  let fake = Fs_scenarios.Fake_firestore.create () in
  Fake_api.set_handler server (fun r ->
      Fs_scenarios.Fake_firestore.handle fake r);
  Fake_api.clear server;
  let t = Unix.gettimeofday () in
  let ended =
    match
      Eio.Switch.run (fun sw ->
          let conn =
            Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
              ~clock:(Eio.Stdenv.clock env) ()
          in
          let c =
            Gcloud_eio.Client.make ~base_url:(Fake_api.base_url server)
              ~timeout:10. ~project:"p" Gcloud_runtime.Anonymous conn
          in
          let db = Gcloud_firestore.database "p" in
          Fs.run_transaction c db (fun tx ->
              ignore
                (Fs.Tx.get tx
                   (Gcloud_firestore.doc
                      (Gcloud_firestore.collection db "users")
                      "a"));
              Eio.Fiber.fork ~sw (fun () -> failwith "boom");
              let never, _ = Eio.Promise.create () in
              Eio.Promise.await never))
    with
    | () -> "ended"
    | exception Failure m -> m
  in
  let took = Unix.gettimeofday () -. t in
  let rollbacks =
    List.length
      (List.filter
         (fun (r : Fake_api.request) ->
           String.ends_with ~suffix:":rollback" r.target)
         (Fake_api.requests server))
  in
  Printf.printf "the switch: %s; rollbacks at the server: %d; within %s\n" ended
    rollbacks
    (if took < 5. then "5 s" else Printf.sprintf "%.1f s (too long)" took)

let () =
  let server = Fake_api.start () in
  Eio_main.run (fun env ->
      Eio.Switch.run @@ fun sw ->
      let conn =
        Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
          ~clock:(Eio.Stdenv.clock env) ()
      in
      let module S = Fs_scenarios.Scenarios.Make (struct
        include Fs

        let client ~base_url =
          Gcloud_eio.Client.make ~base_url ~timeout:10. ~project:"p"
            ~retry:
              (Gcloud_runtime.Retry.make ~initial_delay:0.01 ~max_delay:0.01
                 ~rate_limit_delay:0.01 ())
            Gcloud_runtime.Anonymous conn

        let run_op c op = Gcloud_eio.run c op
        let return x = x
        let bind x f = f x
        let catch = Gcloud_eio.Io.catch

        let doc_ids c coll =
          List.of_seq
            (Seq.map
               (fun (d : Gcloud_firestore.document) ->
                 Gcloud_firestore.doc_id d.doc)
               (Fs.documents ~page_size:3 c coll))

        (* The transaction's fiber cancelled by Fiber.first, once [f] is
           done. *)
        let cancel_in_transaction c db f =
          let started, resolve = Eio.Promise.create () in
          let never, _ = Eio.Promise.create () in
          (* Bounded: 5 s. *)
          match
            Eio.Time.with_timeout (Eio.Stdenv.clock env) 5. (fun () ->
                Ok
                  (Eio.Fiber.first
                     (fun () ->
                       Fs.run_transaction c db (fun tx ->
                           f tx;
                           Eio.Promise.resolve resolve ();
                           Eio.Promise.await never);
                       "not cancelled")
                     (fun () ->
                       Eio.Promise.await started;
                       "the fiber cancelled (Fiber.first)")))
          with
          | Ok s -> s
          | Error `Timeout -> "not cancelled after 5 s"
      end) in
      S.main server;
      failed_switch env server);
  Fake_api.stop server
