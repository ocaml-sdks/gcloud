(* The live check (scenario.ml) with Gcloud_datastore_eio. *)

let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let clock = Eio.Stdenv.clock env in
  let conn = Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock () in
  let client = Gcloud_eio.Client.default conn in
  let module S = Ds_live_scenario.Scenario.Make (struct
    include Gcloud_datastore_eio

    let name = "eio"
    let client = client
    let return x = x
    let bind x f = f x
    let catch = Gcloud_eio.Io.catch
    let now () = Eio.Time.now clock
    let run_op op = Gcloud_eio.run client op
    let wait op = Gcloud_eio.Operation.wait ~deadline:600. client op
    let both f g = Eio.Fiber.pair f g
    let result_count q = Seq.fold_left (fun n _ -> n + 1) 0 (results client q)

    let cancel_in_transaction p f =
      let started, resolve = Eio.Promise.create () in
      let never, _ = Eio.Promise.create () in
      match
        Eio.Time.with_timeout clock 30. (fun () ->
            Ok
              (Eio.Fiber.first
                 (fun () ->
                   run_transaction client p (fun tx ->
                       f tx;
                       Eio.Promise.resolve resolve ();
                       Eio.Promise.await never);
                   "not cancelled")
                 (fun () ->
                   Eio.Promise.await started;
                   "the fiber cancelled")))
      with
      | Ok s -> s
      | Error `Timeout -> "not cancelled after 30 s"
  end) in
  exit (S.main ())
