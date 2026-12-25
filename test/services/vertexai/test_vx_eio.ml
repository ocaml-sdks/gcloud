(* Scenarios with Gcloud_vertexai_eio. *)

module Vx = Gcloud_vertexai_eio

let () =
  let server = Fake_api.start () in
  Eio_main.run (fun env ->
      Eio.Switch.run @@ fun sw ->
      let clock = Eio.Stdenv.clock env in
      let conn = Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock () in
      let module S = Vx_scenarios.Scenarios.Make (struct
        include Vx

        let client ?(timeout = 10.) ?log base_url =
          Gcloud_eio.Client.make ~base_url ~timeout ?log ~project:"p"
            ~retry:
              (Gcloud_runtime.Retry.make ~initial_delay:0.01 ~max_delay:0.01
                 ~rate_limit_delay:0.01 ())
            Gcloud_runtime.Anonymous conn

        (* Fake_api.silent's port, through a connection context of its own
           that speaks only HTTP/2 without TLS, closed with its switch (the
           port first, which resets the connections). *)
        let with_unready ?log f =
          Eio.Switch.run @@ fun sw ->
          let base_url, free = Fake_api.silent () in
          Fun.protect ~finally:free @@ fun () ->
          let conn =
            Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock
              ~config:
                {
                  Httpc.Client.default_config with
                  proxy = No_proxy;
                  cleartext = Cleartext_anywhere;
                  protocols = [ `Http2_cleartext ];
                  connect_timeout = 10.;
                }
              ()
          in
          f
            (Gcloud_eio.Client.make ~base_url ~timeout:10. ?log ~project:"p"
               ~retry:
                 (Gcloud_runtime.Retry.make ~initial_delay:0.01 ~max_delay:0.01
                    ~rate_limit_delay:0.01 ())
               Gcloud_runtime.Anonymous conn)

        let return x = x
        let bind x f = f x
        let catch = Gcloud_eio.Io.catch
        let sleep d = Eio.Time.sleep clock d
        let both f g = snd (Eio.Fiber.pair f g)
        let text = Gcloud_vertexai.Response.text

        let stream_texts c m p =
          Vx.stream c m p (fun s -> List.of_seq (Seq.map text s))

        let stream_first c m p =
          Vx.stream c m p (fun s ->
              match s () with Seq.Cons (r, _) -> text r | Seq.Nil -> "-")

        (* The reading fiber cancelled by Fiber.first while it waits for
           the second chunk. Bounded: 5 s. *)
        let cancel_stream c m p ~on_first =
          let started, resolve = Eio.Promise.create () in
          match
            Eio.Time.with_timeout clock 5. (fun () ->
                Ok
                  (Eio.Fiber.first
                     (fun () ->
                       Vx.stream c m p (fun s ->
                           match s () with
                           | Seq.Cons (r, rest) ->
                               on_first (text r);
                               Eio.Promise.resolve resolve ();
                               ignore (rest ());
                               "not cancelled"
                           | Seq.Nil -> "empty"))
                     (fun () ->
                       Eio.Promise.await started;
                       "cancelled (Fiber.first)")))
          with
          | Ok s -> s
          | Error `Timeout -> "not cancelled after 5 s"

        let chat_stream_texts c ch parts =
          Vx.chat_stream c ch parts (fun s -> List.of_seq (Seq.map text s))

        let stream_peek c m p =
          Vx.stream c m p (fun s ->
              let empty = Seq.is_empty s in
              (empty, List.of_seq (Seq.map text s)))

        let chat_stream_leave c ch parts n =
          Vx.chat_stream c ch parts (fun s ->
              List.of_seq (Seq.map text (Seq.take n s)))

        (* The fibre running f cancelled by Fiber.first. *)
        let cancel =
          Some
            (fun f ~after ->
              Eio.Fiber.first
                (fun () ->
                  match f () with
                  | s -> "not cancelled: " ^ s
                  | exception e -> Printexc.to_string e)
                (fun () ->
                  after ();
                  "cancelled"))
      end) in
      S.main server);
  Fake_api.stop server
