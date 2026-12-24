(* Scenarios with Gcloud_datastore_eio. *)

module Ds = Gcloud_datastore_eio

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
      S.main server);
  Fake_api.stop server
