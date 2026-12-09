(* Auth_scenarios with Gcloud_lwt (curl backend). *)

module S = Auth_scenarios.Make (struct
  module Io = Gcloud_lwt.Io
  module Auth = Gcloud_lwt.Auth
  module Oauth = Gcloud_lwt.Oauth

  let http ~now = Gcloud_lwt.http ~timeout:10. ~now ()

  let call c ~base =
    let client =
      Gcloud_lwt.Client.of_credentials ~retry:Openapi_runner.Retry.none c
    in
    Lwt.catch
      (fun () ->
        Lwt.map Result.ok
          (Gcloud_lwt.run client
             (Gcloud_runtime.make ~meth:`GET ~base_url:base ~path:"/api"
                ~response:Gcloud_runtime.Text ())))
      (function
        | Gcloud_runtime.Error e -> Lwt.return (Error e) | e -> Lwt.fail e)

  let post c ~base body =
    let client =
      Gcloud_lwt.Client.of_credentials ~retry:Openapi_runner.Retry.none c
    in
    Lwt.catch
      (fun () ->
        Lwt.map Result.ok
          (Gcloud_lwt.run client
             (Gcloud_runtime.make ~meth:`POST ~base_url:base ~path:"/api"
                ~body:
                  (Raw_body { content_type = "application/json"; data = body })
                ~response:Gcloud_runtime.Text ())))
      (function
        | Gcloud_runtime.Error e -> Lwt.return (Error e) | e -> Lwt.fail e)

  let all l = Lwt.all (List.map (fun f -> f ()) l)

  type client = Gcloud_lwt.Client.t

  let client ?(retry = Openapi_runner.Retry.none) ?cache c =
    Gcloud_lwt.Client.of_credentials ~retry ?cache c

  let catch f =
    Lwt.catch
      (fun () -> Lwt.map Result.ok (f ()))
      (function
        | Gcloud_runtime.Error e -> Lwt.return (Error e) | e -> Lwt.fail e)

  let run c op = catch (fun () -> Gcloud_lwt.run c op)
  let pages_all c op = catch (fun () -> Gcloud_lwt.all c op)

  let pages_fold c op =
    catch (fun () ->
        Lwt.map List.rev
          (Gcloud_lwt.fold_pages c
             (fun acc (p : _ Gcloud_runtime.Page.t) ->
               Lwt.return (List.rev_append p.items acc))
             [] op))

  let pages_items c op =
    catch (fun () -> Lwt_seq.to_list (Gcloud_lwt.items c op))

  let download c d =
    catch (fun () -> Lwt.map snd (Gcloud_lwt.Media.download_string c d))

  let upload ?protocol c u s =
    catch (fun () -> Gcloud_lwt.Media.upload ?protocol c u (String s))

  let sleep = Lwt_unix.sleep

  (* doc/authentication.md's authorize: in a thread of Lwt_preemptive,
     the listener closed when the promise is cancelled. *)
  let authorize ?cancel listener f =
    let p, r = Lwt.task () in
    Lwt.on_cancel p (fun () -> Openapi_oauth2_loopback.close listener);
    Lwt.on_any
      (Lwt_preemptive.detach f ())
      (Lwt.wakeup_later r) (Lwt.wakeup_later_exn r);
    let done_ = Lwt.map (fun x -> `Done x) p in
    match cancel with
    | None -> done_
    | Some c ->
        let cancelled = Lwt.map (fun () -> `Cancelled) (c ()) in
        Lwt.bind
          (Lwt.choose [ done_; cancelled ])
          (function
            | `Cancelled ->
                Lwt.cancel p;
                Lwt.return `Cancelled
            | d ->
                Lwt.cancel cancelled;
                Lwt.return d)
end)

(* A caller giving up (cancelling its wait) does not cancel the refresh
   other callers share. *)
let cancellation () =
  print_endline "== Lwt: a cancelled waiter";
  let p, w = Lwt.task () in
  let calls = ref 0 in
  let c =
    Gcloud_lwt.Auth.credentials
      ~now:(fun () -> 0.)
      ~describe:"test"
      (fun () ->
        incr calls;
        p)
  in
  let a = Gcloud_lwt.Auth.token c and b = Gcloud_lwt.Auth.token c in
  Lwt.cancel a;
  Lwt.wakeup w (Ok { Gcloud_auth.token = "shared"; expiry = None });
  Lwt.bind b (fun r ->
      Printf.printf "first: %s; second: %s; refreshes: %d\n"
        (match Lwt.state a with Fail Lwt.Canceled -> "cancelled" | _ -> "?")
        (match r with Ok t -> t.token | Error _ -> "error")
        !calls;
      Lwt.return ())

(* Calls cancelled while the provider refreshes the token: the one that
   started the refresh, then one waiting for it. The refresh goes on for
   the others; a cancelled call sends nothing. *)
let cancelled_calls server =
  print_endline "== Lwt: calls cancelled during a refresh";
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
      Gcloud_lwt.Auth.credentials ~now:Unix.gettimeofday ~describe:"test"
        (fun () ->
          incr n;
          let t = Printf.sprintf "t%d" !n in
          Lwt.map
            (fun () -> Ok { Gcloud_auth.token = t; expiry = None })
            (Lwt_unix.sleep 0.3))
    in
    let client = Gcloud_lwt.Client.of_credentials c in
    let call () =
      Gcloud_lwt.run client
        (Gcloud_runtime.make ~meth:`GET ~base_url:base ~path:"/api"
           ~response:Gcloud_runtime.Text ())
    in
    let first = call () in
    Lwt.bind (Lwt_unix.sleep 0.05) (fun () ->
        let second = call () in
        Lwt.cancel (if cancel_first then first else second);
        let show p =
          Lwt.catch
            (fun () -> p)
            (function
              | Lwt.Canceled -> Lwt.return "cancelled" | e -> Lwt.fail e)
        in
        Lwt.bind (show first) (fun a ->
            Lwt.map
              (fun b ->
                Printf.printf
                  "%s: first %s; second %s; refreshes: %d; API requests: %d\n"
                  what a b !n
                  (List.length (Fake_server.requests server)))
              (show second)))
  in
  Lwt.bind (case "the refreshing call cancelled" ~cancel_first:true) (fun () ->
      case "the waiting call cancelled" ~cancel_first:false)

let () =
  let server = Fake_server.start () in
  Lwt_main.run
    (Lwt.bind (S.main server) (fun () ->
         Lwt.bind (cancellation ()) (fun () -> cancelled_calls server)));
  Fake_server.stop server
