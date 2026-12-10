(* Scenarios with Gcloud_async, and the iterator's pipe when a page
   fails. *)

open Async_kernel

(* The calling conventions of the SDKs built on openapi-gen, with
   Gcloud_async's client and pages: checked by the compiler. *)
module _ : Openapi_async.CALLS with type client := Gcloud_async.Client.t =
  Gcloud_async

module _ :
  Openapi_async.PAGES
    with type client := Gcloud_async.Client.t
     and type ('r, 'i) page := ('r, 'i) Gcloud_runtime.Page.t =
  Gcloud_async

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

module S = Scenarios.Make (struct
  type 'a io = 'a Deferred.t
  type client = Gcloud_async.Client.t

  let client ~base_url =
    Gcloud_async.Client.make ~base_url ~timeout:10. ~retry
      Gcloud_runtime.Anonymous

  let client_with ?allow_http ?log ?(retries = false) ?headers ?quota_project
      ~base_url auth =
    Gcloud_async.Client.make ?allow_http ?log ?headers ?quota_project ~base_url
      ~timeout:10.
      ~retry:(if retries then retry else Openapi_runner.Retry.none)
      auth

  let provided ?headers ~base_url token =
    Gcloud_async.Client.of_credentials ?headers ~base_url ~timeout:10.
      ~retry:Openapi_runner.Retry.none
      (Gcloud_async.Auth.credentials ~now:Unix.gettimeofday ~describe:"test"
         (fun () ->
           Deferred.return (Ok { Gcloud_auth.token = token (); expiry = None })))

  let default_with ~headers () = Gcloud_async.Client.default ~headers ()

  let with_response_body ?deadline c op f =
    Gcloud_async.with_response_body ?deadline c op f

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let catch = Gcloud_async.Io.catch
  let run ?idempotent c op = Gcloud_async.run ?idempotent c op
  let run_with = Gcloud_async.run

  let project_of ?project ?quota_project () =
    Gcloud_async.Client.project
      (Gcloud_async.Client.make ?project ?quota_project Gcloud_runtime.Anonymous)

  let bound_run ?headers c op = (Gcloud_async.bound c).run ?headers op
  let bound_all ?headers c op = (Gcloud_async.bound c).all ?headers op

  let cached_client ~base_url auth =
    Gcloud_async.Client.make ~base_url ~timeout:10.
      ~retry:Openapi_runner.Retry.none
      ~cache:(Openapi_runner.Cache.lru ())
      auth

  let fold_pages = Gcloud_async.fold_pages
  let all = Gcloud_async.all

  let first_items ?timeout ?retry ?idempotent ?follow_redirects ?headers
      ?on_response ?on_retry ?verdict ?credentials client n op =
    let p =
      Gcloud_async.items ?timeout ?retry ?idempotent ?follow_redirects ?headers
        ?on_response ?on_retry ?verdict ?credentials client op
    in
    let rec take n acc =
      if n = 0 then (
        Pipe.close_read p;
        return (List.rev acc))
      else
        Deferred.bind (Pipe.read p) ~f:(function
          | `Eof -> return (List.rev acc)
          | `Ok (Ok x) -> take (n - 1) (x :: acc)
          | `Ok (Error e) -> raise e)
    in
    take n []

  let wait = Gcloud_async.Operation.wait
  let cancel = Gcloud_async.Operation.cancel

  let poll ?credentials ?deadline ?min_timeout ?backoff ?first c ready op =
    Gcloud_async.poll ?credentials ?deadline ?min_timeout ?backoff ?first c
      ready op

  let bound_poll c ready op = (Gcloud_async.bound c).poll ready op

  let stream_with ?timeout ?credentials ?deadline ?count_pauses ?on_item ?whole
      c make op =
    Gcloud_async.stream_with ?timeout ?credentials ?deadline ?count_pauses
      ?on_item ?whole c make op

  let bound_stream_with ?on_item c make op =
    (Gcloud_async.bound c).stream_with ?on_item make op

  (* No cancellation: on_item raises, at once or after 0.1 s. *)
  let stop_stream ~waiting c make op =
    Deferred.map
      (Monitor.try_with ~extract_exn:true (fun () ->
           Gcloud_async.stream_with c make op ~on_item:(fun _ ->
               if waiting then
                 Deferred.map
                   (Async_unix.after (Core.Time_float.Span.of_sec 0.1))
                   ~f:(fun () -> raise Exit)
               else raise Exit)))
      ~f:(function
        | Error Exit -> "stopped"
        | Ok _ -> "not stopped"
        | Error e -> Printexc.to_string e)

  let sleep d = Async_unix.after (Core.Time_float.Span.of_sec d)
  let cancels_on_item = false

  type ('i, 'r) reader = ('i, 'r) Gcloud_async.reader

  let next (r : _ reader) = r.next ()
  let result (r : _ reader) = r.result ()

  let with_stream ?timeout ?on_retry ?verdict ?deadline ?count_pauses ?whole c
      make op f =
    Gcloud_async.with_stream ?timeout ?on_retry ?verdict ?deadline ?count_pauses
      ?whole c make op f

  let bound_with_stream c make op f =
    (Gcloud_async.bound c).with_stream make op f

  (* The second read's deferred, left undetermined when f's is. *)
  let leave_waiting c make op =
    let pending = ref None in
    Deferred.bind
      (Gcloud_async.with_stream c make op (fun r ->
           Deferred.bind (r.next ()) ~f:(fun _ ->
               pending := Some (r.next ());
               sleep 0.1)))
      ~f:(fun () ->
        match !pending with
        | None -> return "no read"
        | Some p ->
            Deferred.map
              (Async_unix.Clock.with_timeout
                 (Core.Time_float.Span.of_sec 10.)
                 (Monitor.try_with ~extract_exn:true (fun () -> p)))
              ~f:(function
                | `Result (Ok None) -> "gave no item"
                | `Result (Ok (Some _)) -> "gave an item"
                | `Result (Error e) -> Printexc.to_string e
                | `Timeout -> "still waiting after 10 s"))
end)

(* A page failing: the reader sees the items before it, then the end. *)
let failing_page server =
  print_endline "== Async: the iterator, a page failing";
  Fake_api.set_handler server (fun r ->
      if String.ends_with ~suffix:"pageToken=A" r.target then
        Fake_api.json ~status:403
          {|{"error":{"code":403,"message":"no","status":"PERMISSION_DENIED"}}|}
      else Fake_api.json {|{"topics":[{"name":"t1"}],"nextPageToken":"A"}|});
  let client =
    Gcloud_async.Client.make ~base_url:(Fake_api.base_url server) ~retry
      Gcloud_runtime.Anonymous
  in
  let p =
    Gcloud_async.items client
      (Gcloud_pubsub_v1.Projects.Topics.list ~project:"projects/p" ())
  in
  Deferred.map
    (Async_unix.Clock.with_timeout
       (Core.Time_float.Span.of_sec 3.)
       (Pipe.to_list p))
    ~f:(function
      | `Result l ->
          List.iter
            (function
              | Ok (t : Gcloud_pubsub_v1.Topic.t) ->
                  Printf.printf "  Ok %s\n" t.name
              | Error e -> Printf.printf "  Error %s\n" (Printexc.to_string e))
            l
      | `Timeout -> print_endline "the reader still waits after 3 s")

let () =
  let server = Fake_api.start () in
  Async_unix.Thread_safe.block_on_async_exn (fun () ->
      Deferred.bind (S.main server) ~f:(fun () -> failing_page server));
  Fake_api.stop server
