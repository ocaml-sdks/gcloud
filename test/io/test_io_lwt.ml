(* Scenarios with Gcloud_lwt (curl backend), and cancelling a wait. *)

(* The calling conventions of the SDKs built on openapi-gen, with
   Gcloud_lwt's client and pages: checked by the compiler. *)
module _ : Openapi_lwt.CALLS with type client := Gcloud_lwt.Client.t =
  Gcloud_lwt

module _ :
  Openapi_lwt.PAGES
    with type client := Gcloud_lwt.Client.t
     and type ('r, 'i) page := ('r, 'i) Gcloud_runtime.Page.t =
  Gcloud_lwt

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

module S = Scenarios.Make (struct
  type 'a io = 'a Lwt.t
  type client = Gcloud_lwt.Client.t

  let client ~base_url =
    Gcloud_lwt.Client.make ~base_url ~timeout:10. ~retry
      Gcloud_runtime.Anonymous

  let client_with ?allow_http ?log ?(retries = false) ?headers ?quota_project
      ~base_url auth =
    Gcloud_lwt.Client.make ?allow_http ?log ?headers ?quota_project ~base_url
      ~timeout:10.
      ~retry:(if retries then retry else Openapi_runner.Retry.none)
      auth

  let provided ?headers ~base_url token =
    Gcloud_lwt.Client.of_credentials ?headers ~base_url ~timeout:10.
      ~retry:Openapi_runner.Retry.none
      (Gcloud_lwt.Auth.credentials ~now:Unix.gettimeofday ~describe:"test"
         (fun () ->
           Lwt.return (Ok { Gcloud_auth.token = token (); expiry = None })))

  let default_with ~headers () = Gcloud_lwt.Client.default ~headers ()

  let with_response_body ?deadline c op f =
    Gcloud_lwt.with_response_body ?deadline c op f

  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch
  let run ?idempotent c op = Gcloud_lwt.run ?idempotent c op
  let run_with = Gcloud_lwt.run

  let project_of ?project ?quota_project () =
    Gcloud_lwt.Client.project
      (Gcloud_lwt.Client.make ?project ?quota_project Gcloud_runtime.Anonymous)

  let bound_run ?headers c op = (Gcloud_lwt.bound c).run ?headers op
  let bound_all ?headers c op = (Gcloud_lwt.bound c).all ?headers op

  let cached_client ~base_url auth =
    Gcloud_lwt.Client.make ~base_url ~timeout:10.
      ~retry:Openapi_runner.Retry.none
      ~cache:(Openapi_runner.Cache.lru ())
      auth

  let fold_pages = Gcloud_lwt.fold_pages
  let all = Gcloud_lwt.all

  let first_items ?timeout ?retry ?idempotent ?follow_redirects ?headers
      ?on_response ?on_retry ?verdict ?credentials client n op =
    let rec take n s acc =
      if n = 0 then Lwt.return (List.rev acc)
      else
        Lwt.bind (s ()) (function
          | Lwt_seq.Nil -> Lwt.return (List.rev acc)
          | Lwt_seq.Cons (x, s) -> take (n - 1) s (x :: acc))
    in
    take n
      (Gcloud_lwt.items ?timeout ?retry ?idempotent ?follow_redirects ?headers
         ?on_response ?on_retry ?verdict ?credentials client op)
      []

  let wait = Gcloud_lwt.Operation.wait
  let cancel = Gcloud_lwt.Operation.cancel

  let poll ?credentials ?deadline ?min_timeout ?backoff ?first c ready op =
    Gcloud_lwt.poll ?credentials ?deadline ?min_timeout ?backoff ?first c ready
      op

  let bound_poll c ready op = (Gcloud_lwt.bound c).poll ready op

  let stream_with ?timeout ?credentials ?deadline ?count_pauses ?on_item ?whole
      c make op =
    Gcloud_lwt.stream_with ?timeout ?credentials ?deadline ?count_pauses
      ?on_item ?whole c make op

  let bound_stream_with ?on_item c make op =
    (Gcloud_lwt.bound c).stream_with ?on_item make op

  (* Lwt.cancel on the stream's promise; on_item waiting on a promise that
     only a cancellation ends. *)
  let stop_stream ~waiting c make op =
    let first, got_first = Lwt.wait () in
    let p =
      Gcloud_lwt.stream_with c make op ~on_item:(fun _ ->
          if Lwt.is_sleeping first then Lwt.wakeup_later got_first ();
          if waiting then fst (Lwt.task ()) else Lwt.return ())
    in
    Lwt.pick
      [
        Lwt.bind first (fun () ->
            Lwt.bind (Lwt.pause ()) (fun () ->
                Lwt.cancel p;
                Lwt.catch
                  (fun () -> Lwt.map (fun _ -> "not stopped") p)
                  (function
                    | Lwt.Canceled -> Lwt.return "stopped"
                    | e -> Lwt.return (Printexc.to_string e))));
        Lwt.map (fun () -> "still running after 10 s") (Lwt_unix.sleep 10.);
      ]

  let sleep = Lwt_unix.sleep
  let cancels_on_item = true

  type ('i, 'r) reader = ('i, 'r) Gcloud_lwt.reader

  let next (r : _ reader) = r.next ()
  let result (r : _ reader) = r.result ()

  let with_stream ?timeout ?on_retry ?verdict ?deadline ?count_pauses ?whole c
      make op f =
    Gcloud_lwt.with_stream ?timeout ?on_retry ?verdict ?deadline ?count_pauses
      ?whole c make op f

  let bound_with_stream c make op f = (Gcloud_lwt.bound c).with_stream make op f

  (* The second read's promise, left pending when f returns. *)
  let leave_waiting c make op =
    let pending = ref None in
    Lwt.bind
      (Gcloud_lwt.with_stream c make op (fun r ->
           Lwt.bind (r.next ()) (fun _ ->
               pending := Some (r.next ());
               Lwt_unix.sleep 0.1)))
      (fun () ->
        match !pending with
        | None -> Lwt.return "no read"
        | Some p ->
            Lwt.pick
              [
                Lwt.catch
                  (fun () ->
                    Lwt.map
                      (function
                        | None -> "gave no item" | Some _ -> "gave an item")
                      p)
                  (fun e -> Lwt.return (Printexc.to_string e));
                Lwt.map
                  (fun () -> "still waiting after 10 s")
                  (Lwt_unix.sleep 10.);
              ])
end)

(* Cancelling the promise of a wait stops the polling: while a poll is in
   flight (its answer held by the server until the client closes the
   connection), then between two polls (the next one at least 6 s away).
   The cancellation comes once the server has received the third poll:
   every request sent before it is then in the server's log, which is read
   again 0.2 s later. Bounded: each wait for the server 5 s at most. *)
let cancelled_wait server =
  print_endline "== Lwt: a wait cancelled";
  let name = "projects/p/locations/l/operations/op9" in
  let poll (r : Fake_api.request) =
    r.meth = "GET" && String.ends_with ~suffix:name r.target
  in
  let polls () = List.length (List.filter poll (Fake_api.requests server)) in
  Fake_api.set_handler server (fun _ ->
      Fake_api.json (Printf.sprintf {|{"name":"%s","done":false}|} name));
  let client =
    Gcloud_lwt.Client.make ~base_url:(Fake_api.base_url server) ~retry
      Gcloud_runtime.Anonymous
  in
  let rec until n f =
    if f () || n = 0 then Lwt.return (f ())
    else Lwt.bind (Lwt_unix.sleep 0.01) (fun () -> until (n - 1) f)
  in
  let case what ~held backoff =
    Fake_api.clear server;
    let gate = Fake_api.gate () in
    (* Called after the request is logged: the third poll is held. *)
    if held then
      Fake_api.set_streaming server (fun r ->
          if poll r && polls () = 3 then
            Some
              ( 200,
                [ ("Content-Type", "application/json") ],
                [ Fake_api.Until_closed gate ] )
          else None);
    Lwt.bind
      (Gcloud_lwt.run client
         (Gcloud_run_v2.Projects.Locations.Services.delete
            ~name:"projects/p/locations/l/services/s" ()))
      (fun op ->
        let w = Gcloud_lwt.Operation.wait ~backoff client op in
        Lwt.bind
          (until 500 (fun () -> polls () >= 3))
          (fun _ ->
            Lwt.cancel w;
            let n = polls () in
            Lwt.bind
              (if held then until 500 (fun () -> Fake_api.opened gate)
               else Lwt.return true)
              (fun closed ->
                Lwt.bind (Lwt_unix.sleep 0.2) (fun () ->
                    Fake_api.set_streaming server (fun _ -> None);
                    Printf.printf
                      "%s: cancelled: %b, polls before: %d%s, after: %d\n" what
                      (Lwt.state w = Lwt.Fail Lwt.Canceled)
                      n
                      (if held then
                         Printf.sprintf ", its connection closed: %b" closed
                       else "")
                      (polls () - n);
                    Lwt.return ()))))
  in
  Lwt.bind
    (case "during a poll" ~held:true
       { initial = 0.02; multiplier = 1.; max_delay = 0.02 })
    (fun () ->
      case "between polls" ~held:false
        { initial = 0.001; multiplier = 20.; max_delay = 10. })

let () =
  let server = Fake_api.start () in
  Lwt_main.run (Lwt.bind (S.main server) (fun () -> cancelled_wait server));
  Fake_api.stop server
