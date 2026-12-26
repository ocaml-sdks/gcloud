(* Scenarios with Gcloud_datastore_eio. *)

module Ds = Gcloud_datastore_eio

(* The client's switch failed by another of its fibres during a
   transaction: the rollback, protected, reaches the server, and the switch
   ends after it, with the failure (httpc's Eio driver keeps its
   connections and timers for protected work once the switch is
   cancelled). *)
let failed_switch env server =
  print_endline "== the client's switch failed during a transaction";
  let fake = Ds_scenarios.Fake_datastore.create () in
  Fake_api.set_handler server (fun r ->
      Ds_scenarios.Fake_datastore.handle fake r);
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
          let p = Gcloud_datastore.partition "p" in
          Ds.run_transaction c p (fun tx ->
              ignore
                (Ds.Tx.get tx
                   (Gcloud_datastore.key p
                      [ ("Task", Gcloud_datastore.Name "a") ]));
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
      let module S = Ds_scenarios.Scenarios.Make (struct
        include Ds

        let client ~base_url =
          Gcloud_eio.Client.make ~base_url ~timeout:10. ~project:"p"
            ~retry:
              (Gcloud_runtime.Retry.make ~initial_delay:0.01 ~max_delay:0.01
                 ~rate_limit_delay:0.01 ())
            Gcloud_runtime.Anonymous conn

        let return x = x
        let bind x f = f x
        let catch = Gcloud_eio.Io.catch
        let both f g = Eio.Fiber.pair f g
        let results c q = List.of_seq (Ds.results c q)

        (* The transaction's fiber cancelled by Fiber.first, once [f] is
           done. *)
        let cancel_in_transaction c p f =
          let started, resolve = Eio.Promise.create () in
          let never, _ = Eio.Promise.create () in
          (* Bounded: 5 s. *)
          match
            Eio.Time.with_timeout (Eio.Stdenv.clock env) 5. (fun () ->
                Ok
                  (Eio.Fiber.first
                     (fun () ->
                       Ds.run_transaction c p (fun tx ->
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
