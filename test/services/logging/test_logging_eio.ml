(* The scenarios with Gcloud_logging_eio. *)

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

(* A clock that moves only when the test advances it. *)
module Clock = struct
  let now = ref 1_800_000_000.
  let sleeping = ref []

  let sleep d =
    if d > 0. then (
      let p, r = Eio.Promise.create () in
      sleeping := (!now +. d, r) :: !sleeping;
      Eio.Promise.await p)

  let advance d =
    now := !now +. d;
    let due, later = List.partition (fun (t, _) -> t <= !now) !sleeping in
    sleeping := later;
    List.iter (fun (_, r) -> Eio.Promise.resolve r ()) due;
    Eio.Fiber.yield ()
end

let () =
  let server = Fake_api.start () in
  Eio_main.run (fun env ->
      Eio.Switch.run @@ fun sw ->
      let clock = Eio.Stdenv.clock env in
      let conn = Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock () in
      let module S = Logging_scenarios.Scenarios.Make (struct
        type 'a io = 'a
        type client = Gcloud_eio.Client.t
        type switch = Eio.Switch.t

        let name = "Eio"

        let client ~base_url =
          Gcloud_eio.Client.make ~base_url ~timeout:10. ~retry
            Gcloud_runtime.Anonymous conn

        let return x = x
        let bind x f = f x
        let sleep d = Eio.Time.sleep clock d

        module Lg = Gcloud_logging_eio

        module Lc = Gcloud_logging.Make (struct
          include Gcloud_logging_eio.Runner

          let now _ = !Clock.now
          let sleep _ d = Clock.sleep d
        end)

        let advance = Clock.advance
        let with_switch f = Eio.Switch.run f
        let spawn sw f = Eio.Fiber.fork ~sw f

        let entries lg ~filter =
          List.of_seq (Gcloud_logging_eio.entries ~filter ~page_size:1 lg)
      end) in
      S.main server;
      (* An on_error that yields (Eio) does not make the writer drop other
         fibres' entries meanwhile. Bounded: two requests at most expected,
         0.5 s. *)
      print_endline "== Eio: an on_error that yields";
      Fake_api.clear server;
      let n = ref 0 in
      Fake_api.set_handler server (fun _ ->
          incr n;
          if !n = 1 then
            Fake_api.json ~status:403
              {|{"error":{"code":403,"message":"denied","status":"PERMISSION_DENIED"}}|}
          else Fake_api.json "{}");
      let c =
        Gcloud_eio.Client.make ~base_url:(Fake_api.base_url server)
          ~retry:Gcloud_runtime.Retry.none Gcloud_runtime.Anonymous conn
      in
      Eio.Switch.run (fun sw ->
          let p, r = Eio.Promise.create () in
          let on_error _ =
            ignore (Eio.Promise.try_resolve r ());
            Eio.Fiber.yield ()
          in
          let w =
            Gcloud_logging_eio.writer
              ~config:{ Gcloud_logging.Batch.default with delay = 0.05 }
              ~on_error
              (Gcloud_logging_eio.v ~project:"p" c)
              sw
          in
          Eio.Fiber.fork ~sw (fun () ->
              Eio.Promise.await p;
              Gcloud_logging_eio.add w
                (Gcloud_logging.Entry.text "from another fibre"));
          Gcloud_logging_eio.add w (Gcloud_logging.Entry.text "first");
          Eio.Time.sleep clock 0.5;
          Gcloud_logging_eio.close w);
      let reqs = Fake_api.requests server in
      let has s sub =
        let k = String.length sub in
        let rec go i =
          i + k <= String.length s && (String.sub s i k = sub || go (i + 1))
        in
        go 0
      in
      Printf.printf "  %d requests; the other fibre's entry sent: %b\n"
        (List.length reqs)
        (List.exists
           (fun (r : Fake_api.request) -> has r.body "from another fibre")
           reqs);
      (* Cancellation: the writer's switch failed while a write is in flight; a
         flush from outside then returns (the write's fibre settled its batch
         when cancelled) instead of waiting for good. Bounded: the answer held
         until the client closes the connection (at most 5 s), the flush given
         1 s. *)
      print_endline "== Eio: the writer's switch failed during a write";
      Fake_api.clear server;
      Fake_api.set_streaming server (fun _ ->
          Some
            ( 200,
              [ ("Content-Type", "application/json") ],
              [ Fake_api.Until_closed (Fake_api.gate ()); Fake_api.Data "{}" ]
            ));
      let dropped = ref 0 in
      let on_error = function
        | Gcloud_logging.Dropped { entries } -> dropped := !dropped + entries
        | _ -> ()
      in
      let w = ref None in
      (try
         Eio.Switch.run (fun sw ->
             let wr =
               Gcloud_logging_eio.writer
                 ~config:{ Gcloud_logging.Batch.default with delay = 0. }
                 ~on_error
                 (Gcloud_logging_eio.v ~project:"p" c)
                 sw
             in
             w := Some wr;
             Gcloud_logging_eio.add wr (Gcloud_logging.Entry.text "held");
             let rec wait n =
               if Fake_api.requests server = [] && n > 0 then (
                 Eio.Time.sleep clock 0.01;
                 wait (n - 1))
             in
             wait 200;
             Printf.printf "  the write sent: %b\n"
               (Fake_api.requests server <> []);
             Eio.Switch.fail sw Exit)
       with Exit -> ());
      Fake_api.set_streaming server (fun _ -> None);
      match
        Eio.Time.with_timeout clock 1. (fun () ->
            Gcloud_logging_eio.flush (Option.get !w);
            Ok ())
      with
      | Ok () -> Printf.printf "  then a flush: returned; dropped %d\n" !dropped
      | Error `Timeout ->
          Printf.printf "  then a flush: still waiting after 1 s\n");
  Fake_api.stop server
