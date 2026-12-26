(* Auth_scenarios with Gcloud_eio. *)

let conn = ref None

module S = Auth_scenarios.Make (struct
  module Io = Gcloud_eio.Io
  module Auth = Gcloud_eio.Auth
  module Oauth = Gcloud_eio.Oauth

  let http ?log ~now () =
    Gcloud_eio.http ?log ~timeout:10. ~now (Option.get !conn)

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

(* The fibre running a refresh cancelled midway: the refresh completes
   (the provider released after the cancellation), the cancelled fibre
   returns then, and the caller waiting behind it gets its token. *)
let cancellation () =
  print_endline "== Eio: a refresh cancelled midway";
  let calls = ref 0 in
  let started, set_started = Eio.Promise.create () in
  let release, set_release = Eio.Promise.create () in
  let c =
    Gcloud_eio.Auth.credentials
      ~now:(fun () -> 0.)
      ~describe:"test"
      (fun () ->
        incr calls;
        let token = Printf.sprintf "t%d" !calls in
        if !calls = 1 then (
          Eio.Promise.resolve set_started ();
          Eio.Promise.await release);
        Ok { Gcloud_auth.token; expiry = None })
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
            Eio.Fiber.fork ~sw (fun () ->
                Eio_unix.sleep 0.05;
                Eio.Promise.resolve set_release ());
            Eio.Fiber.yield ();
            "cancelled")
      in
      Eio.Fiber.yield ();
      Printf.printf "first: %s; second: %s; then: %s; refreshes: %d\n" first
        !second
        (show (Gcloud_eio.Auth.token c))
        !calls)

(* Calls cancelled while the provider refreshes the token: the one that
   started the refresh (the refresh completes, and the next call gets its
   token; the cancelled call returns when it ends), then one waiting for it
   (it returns at once, the refresh goes on). A cancelled call sends
   nothing. *)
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

(* A refresh-token grant cancelled once its request is sent, and answered
   with a new refresh token (the server revoking the old one): the grant
   completes, the cancelled call returns when it does, the next call gets
   the new access token without a request, and the next refresh sends the
   new refresh token. *)
let rotated_refresh_token server =
  print_endline "== Eio: a refresh grant cancelled, its refresh token rotated";
  let field name body =
    List.find_map
      (fun kv ->
        match String.index_opt kv '=' with
        | Some i when String.sub kv 0 i = name ->
            Some (String.sub kv (i + 1) (String.length kv - i - 1))
        | _ -> None)
      (String.split_on_char '&' body)
  in
  Fake_server.clear server;
  (* rt0 is good for one grant, which replaces it with rt1. *)
  let used = Atomic.make false in
  Fake_server.set_handler server (fun r ->
      match field "refresh_token" r.body with
      | Some "rt0" when not (Atomic.exchange used true) ->
          Unix.sleepf 0.3;
          Fake_server.json
            {|{"access_token":"a1","expires_in":3600,"token_type":"Bearer","refresh_token":"rt1"}|}
      | Some "rt1" ->
          Fake_server.json
            {|{"access_token":"a2","expires_in":3600,"token_type":"Bearer"}|}
      | _ ->
          Fake_server.json ~status:400
            {|{"error":"invalid_grant","error_description":"Token has been expired or revoked."}|});
  let clock = ref 1000. in
  let now () = !clock in
  let http =
    let h = Gcloud_eio.http ~timeout:10. ~now (Option.get !conn) in
    let token_url = "https://oauth2.googleapis.com/token" in
    {
      h with
      Gcloud_eio.Auth.send =
        (fun ?timeout ?attempts ?idempotent ?allow_http r ->
          let url =
            if r.url = token_url then
              "http://" ^ Fake_server.address server ^ "/token"
            else r.url
          in
          ignore allow_http;
          h.send ?timeout ?attempts ?idempotent ~allow_http:true { r with url });
    }
  in
  let user : Gcloud_auth.File.authorized_user =
    {
      client_id = "cid";
      client_secret = "secret";
      refresh_token = "rt0";
      quota_project_id = None;
      universe_domain = None;
    }
  in
  let c =
    Gcloud_eio.Auth.credentials ~now ~describe:"test"
      (Gcloud_eio.Auth.authorized_user http user)
  in
  let show = function
    | Ok (t : Gcloud_auth.token) -> t.token
    | Error e -> Format.asprintf "error: %a" Gcloud_auth.pp_error e
  in
  let t0 = Unix.gettimeofday () in
  let first =
    Eio.Fiber.first
      (fun () -> show (Gcloud_eio.Auth.token c))
      (fun () ->
        (* Cancelled once the grant has reached the server (at most 5 s). *)
        let rec sent n =
          if Fake_server.requests server = [] && n < 500 then (
            Eio_unix.sleep 0.01;
            sent (n + 1))
        in
        sent 0;
        "cancelled")
  in
  let waited = Unix.gettimeofday () -. t0 in
  let sent () =
    String.concat ", "
      (List.map
         (fun (r : Fake_server.request) ->
           Option.value ~default:"-" (field "refresh_token" r.body))
         (Fake_server.requests server))
  in
  Printf.printf "first: %s, returned after the grant's answer: %b\n" first
    (waited >= 0.25);
  let next = show (Gcloud_eio.Auth.token c) in
  Printf.printf "next: %s; refresh tokens sent: %s\n" next (sent ());
  clock := !clock +. 3600.;
  let renewed = show (Gcloud_eio.Auth.token c) in
  Printf.printf "after expiry: %s; refresh tokens sent: %s\n" renewed (sent ())

(* The switch of the client's connection context failed by another of its
   fibres while work runs on it. A renewal, protected, goes on to its end:
   its token is saved, and the switch ends after it, with the failure; one
   whose endpoint does not answer ends with the token request's timeout and
   attempts. A protected renewal that starts once the switch is cancelled
   is sent and completes. A request that is not protected stops at once.
   (httpc's Eio driver keeps its connections and timers for protected
   work once the switch is cancelled.) *)
let failed_switch env =
  print_endline "== Eio: the client's switch failed during the work";
  let token_json =
    {|{"access_token":"a1","expires_in":3600,"token_type":"Bearer","refresh_token":"rt1"}|}
  in
  let case what ?(before = false) ?(count = true) ?(delay = 0.3) work =
    let server = Fake_server.start () in
    Fake_server.set_handler server (fun _ ->
        Unix.sleepf delay;
        Fake_server.json token_json);
    let t = Unix.gettimeofday () in
    let result = ref "-" in
    let ended =
      match
        Eio.Switch.run (fun sw ->
            let conn =
              Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
                ~clock:(Eio.Stdenv.clock env) ()
            in
            let boom () = Eio.Fiber.fork ~sw (fun () -> failwith "boom") in
            let run () = result := work conn server in
            if before then
              Eio.Cancel.protect (fun () ->
                  boom ();
                  Eio.Fiber.yield ();
                  run ())
            else (
              Eio.Fiber.fork ~sw run;
              (* Failed once the request has reached the server (at most
                 5 s). *)
              let rec sent n =
                if Fake_server.requests server = [] && n < 500 then (
                  Eio_unix.sleep 0.01;
                  sent (n + 1))
              in
              sent 0;
              boom ()))
      with
      | () -> "ended"
      | exception Failure m -> m
    in
    let took = Unix.gettimeofday () -. t in
    Printf.printf "%s: %s; the switch: %s;%s within %s\n" what !result ended
      (if count then
         Printf.sprintf " requests: %d;"
           (List.length (Fake_server.requests server))
       else "")
      (if took < 10. then "10 s" else Printf.sprintf "%.1f s (too long)" took);
    Fake_server.stop server
  in
  let user : Gcloud_auth.File.authorized_user =
    {
      client_id = "cid";
      client_secret = "secret";
      refresh_token = "rt0";
      quota_project_id = None;
      universe_domain = None;
    }
  in
  let renewal ?timeout conn server =
    let h = Gcloud_eio.http ?timeout ~now:Unix.gettimeofday conn in
    let http =
      {
        h with
        Gcloud_eio.Auth.send =
          (fun ?timeout ?attempts ?idempotent ?allow_http:_ r ->
            h.send ?timeout ?attempts ?idempotent ~allow_http:true
              { r with url = "http://" ^ Fake_server.address server ^ "/token" });
      }
    in
    let c =
      Gcloud_eio.Auth.credentials ~now:Unix.gettimeofday ~describe:"test"
        (Gcloud_eio.Auth.authorized_user http user)
    in
    match Gcloud_eio.Auth.token c with
    | Ok t -> "renewed, " ^ t.token
    | Error (Unreachable _) -> "unreachable"
    | Error _ -> "another error"
  in
  case "a renewal" (renewal ?timeout:None);
  (* Its attempts reach a server busy with the first: not counted. *)
  case "a renewal, its endpoint not answering (timeout 0.2 s)" ~count:false
    ~delay:1. (renewal ~timeout:0.2);
  case "a renewal started once the switch is cancelled" ~before:true
    (renewal ?timeout:None);
  case "a request, not protected" ~delay:2. (fun conn server ->
      let client =
        Gcloud_eio.Client.make
          ~base_url:("http://" ^ Fake_server.address server)
          ~timeout:10. ~retry:Openapi_runner.Retry.none Gcloud_runtime.Anonymous
          conn
      in
      match
        Gcloud_eio.run client
          (Gcloud_runtime.make ~meth:`GET ~path:"/api"
             ~response:Gcloud_runtime.Text ())
      with
      | _ -> "answered"
      | exception Eio.Cancel.Cancelled _ -> "cancelled")

(* The device flow's polling through a client whose switch has ended: its
   token request cannot be sent (Unsendable), and the polling ends at
   once, after its first wait, rather than polling on at a slower pace
   until the code expires. The clock is the test's, moved by [sleep]. *)
let device_closed env server =
  print_endline "== Eio: the device flow polling through a closed client";
  Fake_server.clear server;
  Fake_server.set_handler server (fun _ ->
      Fake_server.json
        {|{"device_code":"dc","user_code":"ABCD-EFGH","verification_uri":"https://www.google.com/device","expires_in":1800,"interval":5}|});
  let t = ref 1_800_000_000. in
  let now () = !t in
  let base = "http://" ^ Fake_server.address server in
  let client =
    Openapi_oauth2.client ~device_authorization_endpoint:(base ^ "/device")
      ~now:(fun () -> Option.get (Ptime.of_float_s !t))
      ~token_endpoint:(base ^ "/token") "cid"
  in
  match
    Gcloud_eio.Oauth.device (Gcloud_eio.http ~now (Option.get !conn)) client
  with
  | Error _ -> print_endline "device authorization: an error"
  | Ok d ->
      let attempts = ref 0 in
      let log : Openapi_runner.Log.event -> unit = function
        | Retry _ | Failure _ -> incr attempts
        | _ -> ()
      in
      let h =
        Eio.Switch.run (fun sw ->
            Gcloud_eio.http ~log ~now
              (Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
                 ~clock:(Eio.Stdenv.clock env) ()))
      in
      let polls = ref 0 in
      let h =
        {
          h with
          Gcloud_eio.Auth.send =
            (fun ?timeout ?attempts ?idempotent ?allow_http r ->
              incr polls;
              h.send ?timeout ?attempts ?idempotent ?allow_http r);
        }
      in
      let waits = ref [] in
      let sleep d =
        waits := d :: !waits;
        t := !t +. d
      in
      Fake_server.clear server;
      let r =
        match Gcloud_eio.Oauth.poll ~sleep h client d with
        | Ok _ -> "a token"
        | Error (Failed { error = Unsendable m; _ }) -> "Unsendable: " ^ m
        | Error (Failed { error; _ }) ->
            Format.asprintf "another failure: %a" Openapi_runner.pp_error error
        | Error (Refused { error; _ }) -> "refused: " ^ error
        | Error _ -> "another error"
      in
      Printf.printf
        "%s\n\
        \  token requests: %d, failed attempts: %d, waits: %s, requests \
         received: %d\n"
        r !polls !attempts
        (String.concat ", " (List.rev_map (Printf.sprintf "%.0f s") !waits))
        (List.length (Fake_server.requests server))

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
      cancelled_calls server;
      rotated_refresh_token server;
      device_closed env server;
      failed_switch env);
  Fake_server.stop server
