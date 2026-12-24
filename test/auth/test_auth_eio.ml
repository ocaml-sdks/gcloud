(* Auth_scenarios with Gcloud_eio. *)

let conn = ref None

module S = Auth_scenarios.Make (struct
  module Io = Gcloud_eio.Io
  module Auth = Gcloud_eio.Auth
  module Oauth = Gcloud_eio.Oauth

  let http ~now = Gcloud_eio.http ~timeout:10. ~now (Option.get !conn)

  let call c ~base =
    let client =
      Gcloud_eio.Client.of_credentials ~retry:Openapi_runner.Retry.none c
        (Option.get !conn)
    in
    try
      Ok
        (Gcloud_eio.run client
           (Gcloud_runtime.make ~meth:`GET ~base_url:base ~path:"/api"
              ~response:Gcloud_runtime.Text ()))
    with Gcloud_runtime.Error e -> Error e

  let post c ~base body =
    let client =
      Gcloud_eio.Client.of_credentials ~retry:Openapi_runner.Retry.none c
        (Option.get !conn)
    in
    try
      Ok
        (Gcloud_eio.run client
           (Gcloud_runtime.make ~meth:`POST ~base_url:base ~path:"/api"
              ~body:
                (Raw_body { content_type = "application/json"; data = body })
              ~response:Gcloud_runtime.Text ()))
    with Gcloud_runtime.Error e -> Error e

  let all l = Eio.Fiber.List.map (fun f -> f ()) l

  type client = Gcloud_eio.Client.t

  let client ?(retry = Openapi_runner.Retry.none) ?cache c =
    Gcloud_eio.Client.of_credentials ~retry ?cache c (Option.get !conn)

  let catch f = try Ok (f ()) with Gcloud_runtime.Error e -> Error e
  let run c op = catch (fun () -> Gcloud_eio.run c op)
  let pages_all c op = catch (fun () -> Gcloud_eio.all c op)

  let pages_fold c op =
    catch (fun () ->
        List.rev
          (Gcloud_eio.fold_pages c
             (fun acc (p : _ Gcloud_runtime.Page.t) ->
               List.rev_append p.items acc)
             [] op))

  let pages_items c op = catch (fun () -> List.of_seq (Gcloud_eio.items c op))

  let download c d =
    catch (fun () -> snd (Gcloud_eio.Media.download_string c d))

  let upload ?protocol c u s =
    catch (fun () -> Gcloud_eio.Media.upload ?protocol c u (String s))

  let sleep d = Eio_unix.sleep d

  (* doc/authentication.md's authorize_eio: in a system thread, from a
     fiber of its own; the caller's fiber cancelled closes the listener. *)
  let authorize ?cancel listener f =
    Eio.Switch.run (fun sw ->
        let run () =
          let p =
            Eio.Fiber.fork_promise ~sw (fun () -> Eio_unix.run_in_systhread f)
          in
          match Eio.Promise.await_exn p with
          | r -> `Done r
          | exception e ->
              Openapi_oauth2_loopback.close listener;
              raise e
        in
        match cancel with
        | None -> run ()
        | Some c ->
            Eio.Fiber.first run (fun () ->
                c ();
                `Cancelled))
end)

(* A refresh cancelled midway: the caller waiting behind it refreshes in
   turn, and the cache keeps working. *)
let cancellation () =
  print_endline "== Eio: a refresh cancelled midway";
  let calls = ref 0 in
  let started, set_started = Eio.Promise.create () in
  let never, _ = Eio.Promise.create () in
  let c =
    Gcloud_eio.Auth.credentials
      ~now:(fun () -> 0.)
      ~describe:"test"
      (fun () ->
        incr calls;
        if !calls = 1 then (
          Eio.Promise.resolve set_started ();
          Eio.Promise.await never)
        else
          Ok { Gcloud_auth.token = Printf.sprintf "t%d" !calls; expiry = None })
  in
  let show = function
    | Ok (t : Gcloud_auth.token) -> t.token
    | Error _ -> "error"
  in
  Eio.Switch.run (fun sw ->
      let second = ref "?" in
      let first =
        Eio.Fiber.first
          (fun () -> show (Gcloud_eio.Auth.token c))
          (fun () ->
            Eio.Promise.await started;
            Eio.Fiber.fork ~sw (fun () ->
                second := show (Gcloud_eio.Auth.token c));
            Eio.Fiber.yield ();
            "cancelled")
      in
      Eio.Fiber.yield ();
      Printf.printf "first: %s; second: %s; then: %s; refreshes: %d\n" first
        !second
        (show (Gcloud_eio.Auth.token c))
        !calls)

(* Calls cancelled while the provider refreshes the token: the one that
   started the refresh (its refresh is cancelled with it: the next call
   refreshes again), then one waiting for it (the refresh goes on). A
   cancelled call sends nothing. *)
let cancelled_calls server =
  print_endline "== Eio: calls cancelled during a refresh";
  let base = "http://" ^ Fake_server.address server in
  Fake_server.set_handler server (fun r ->
      {
        status = 200;
        headers = [];
        body =
          "ok with "
          ^ Option.value ~default:"-" (Fake_server.header r "authorization");
      });
  let case what ~cancel_first =
    Fake_server.clear server;
    let n = ref 0 in
    let c =
      Gcloud_eio.Auth.credentials ~now:Unix.gettimeofday ~describe:"test"
        (fun () ->
          incr n;
          let t = Printf.sprintf "t%d" !n in
          Eio_unix.sleep 0.3;
          Ok { Gcloud_auth.token = t; expiry = None })
    in
    let client = Gcloud_eio.Client.of_credentials c (Option.get !conn) in
    let call () =
      Gcloud_eio.run client
        (Gcloud_runtime.make ~meth:`GET ~base_url:base ~path:"/api"
           ~response:Gcloud_runtime.Text ())
    in
    let cancelled f =
      Eio.Fiber.first f (fun () ->
          Eio_unix.sleep 0.1;
          "cancelled")
    in
    let a, b =
      if cancel_first then
        let a = cancelled call in
        (a, call ())
      else
        Eio.Fiber.pair call (fun () ->
            Eio_unix.sleep 0.05;
            cancelled call)
    in
    Printf.printf "%s: first %s; second %s; refreshes: %d; API requests: %d\n"
      what a b !n
      (List.length (Fake_server.requests server))
  in
  case "the refreshing call cancelled" ~cancel_first:true;
  case "the waiting call cancelled" ~cancel_first:false

let () =
  let server = Fake_server.start () in
  Eio_main.run (fun env ->
      Eio.Switch.run @@ fun sw ->
      conn :=
        Some
          (Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
             ~clock:(Eio.Stdenv.clock env) ());
      S.main server;
      cancellation ();
      cancelled_calls server);
  Fake_server.stop server
