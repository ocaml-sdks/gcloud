(* Auth_scenarios with Gcloud_async. *)

open Async_kernel

module S = Auth_scenarios.Make (struct
  module Io = Gcloud_async.Io
  module Auth = Gcloud_async.Auth
  module Oauth = Gcloud_async.Oauth

  let http ?log ~now () = Gcloud_async.http ?log ~timeout:10. ~now ()

  let call c ~base =
    let client =
      Gcloud_async.Client.of_credentials ~retry:Openapi_runner.Retry.none c
    in
    Deferred.map
      (Monitor.try_with ~extract_exn:true (fun () ->
           Gcloud_async.run client
             (Gcloud_runtime.make ~meth:`GET ~base_url:base ~path:"/api"
                ~response:Gcloud_runtime.Text ())))
      ~f:(function
        | Ok v -> Ok v
        | Error (Gcloud_runtime.Error e) -> Error e
        | Error e -> raise e)

  let post c ~base body =
    let client =
      Gcloud_async.Client.of_credentials ~retry:Openapi_runner.Retry.none c
    in
    Deferred.map
      (Monitor.try_with ~extract_exn:true (fun () ->
           Gcloud_async.run client
             (Gcloud_runtime.make ~meth:`POST ~base_url:base ~path:"/api"
                ~body:
                  (Raw_body { content_type = "application/json"; data = body })
                ~response:Gcloud_runtime.Text ())))
      ~f:(function
        | Ok v -> Ok v
        | Error (Gcloud_runtime.Error e) -> Error e
        | Error e -> raise e)

  let all l = Deferred.all (List.map (fun f -> f ()) l)

  type client = Gcloud_async.Client.t

  let client ?(retry = Openapi_runner.Retry.none) ?cache c =
    Gcloud_async.Client.of_credentials ~retry ?cache c

  (* Through the caller's monitor: a provider's exception must come back
     here as the call's failure. *)
  let catch f =
    Deferred.map (Monitor.try_with ~extract_exn:true f) ~f:(function
      | Ok v -> Ok v
      | Error (Gcloud_runtime.Error e) -> Error e
      | Error e -> raise e)

  let run c op = catch (fun () -> Gcloud_async.run c op)
  let pages_all c op = catch (fun () -> Gcloud_async.all c op)

  let pages_fold c op =
    catch (fun () ->
        Deferred.map
          (Gcloud_async.fold_pages c
             (fun acc (p : _ Gcloud_runtime.Page.t) ->
               Deferred.return (List.rev_append p.items acc))
             [] op)
          ~f:List.rev)

  let pages_items c op =
    catch (fun () ->
        Deferred.map
          (Pipe.to_list (Gcloud_async.items c op))
          ~f:(fun l -> List.map (function Ok x -> x | Error e -> raise e) l))

  let download c d =
    catch (fun () ->
        Deferred.map (Gcloud_async.Media.download_string c d) ~f:snd)

  let upload ?protocol c u s =
    catch (fun () -> Gcloud_async.Media.upload ?protocol c u (String s))

  let sleep d = Async_unix.after (Core.Time_float.Span.of_sec d)

  (* doc/authentication.md's authorize_async: in a thread of Async's, the
     listener closed when [stop] is determined. *)
  let authorize ?cancel listener f =
    let stop = match cancel with Some c -> c () | None -> Deferred.never () in
    upon stop (fun () -> Openapi_oauth2_loopback.close listener);
    Deferred.map (Async_unix.In_thread.run f) ~f:(fun r -> `Done r)
end)

(* Deferreds cannot be cancelled: a call given up while the provider
   refreshes the token (Clock.with_timeout) goes on, and its outcome
   reaches no monitor; the call after it shares the refresh. *)
let abandoned_call server =
  print_endline "== Async: a call given up during a refresh";
  let base = "http://" ^ Fake_server.address server in
  Fake_server.clear server;
  Fake_server.set_handler server (fun r ->
      {
        status = 200;
        headers = [];
        body =
          "ok with "
          ^ Option.value ~default:"-" (Fake_server.header r "authorization");
      });
  let n = ref 0 in
  let c =
    Gcloud_async.Auth.credentials ~now:Unix.gettimeofday ~describe:"test"
      (fun () ->
        incr n;
        let t = Printf.sprintf "t%d" !n in
        Deferred.map
          (Async_unix.after (Core.Time_float.Span.of_sec 0.3))
          ~f:(fun () -> Ok { Gcloud_auth.token = t; expiry = None }))
  in
  let client = Gcloud_async.Client.of_credentials c in
  let call () =
    Gcloud_async.run client
      (Gcloud_runtime.make ~meth:`GET ~base_url:base ~path:"/api"
         ~response:Gcloud_runtime.Text ())
  in
  let first = call () in
  Deferred.bind
    (Async_unix.Clock.with_timeout (Core.Time_float.Span.of_sec 0.05) first)
    ~f:(fun r ->
      let a = match r with `Timeout -> "given up" | `Result s -> s in
      Deferred.bind (call ()) ~f:(fun b ->
          Deferred.map first ~f:(fun late ->
              Printf.printf
                "first: %s (then %s); second: %s; refreshes: %d; API requests: \
                 %d\n"
                a late b !n
                (List.length (Fake_server.requests server)))))

let () =
  let server = Fake_server.start () in
  Async_unix.Thread_safe.block_on_async_exn (fun () ->
      Deferred.bind (S.main server) ~f:(fun () -> abandoned_call server));
  Fake_server.stop server
