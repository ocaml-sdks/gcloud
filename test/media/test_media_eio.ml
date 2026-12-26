(* Scenarios with Gcloud_eio. *)

let retry =
  { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

(* Media on a connection context whose switch has ended: its requests
   cannot be sent (Unsendable), and a download, and a resumable upload's
   chunk, stop at once, though the policy retries after 3 s. *)
let closed env server =
  print_endline "== Eio: media on a context whose switch has ended";
  ignore (Unix.alarm 60);
  let net = Eio.Stdenv.net env and clock = Eio.Stdenv.clock env in
  let retry =
    { Openapi_runner.Retry.default with initial_delay = 3.; max_delay = 3. }
  in
  let client conn =
    Gcloud_eio.Client.make ~base_url:(Fake_gcs.base_url server) ~timeout:10.
      ~retry Gcloud_runtime.Anonymous conn
  in
  let ended =
    client (Eio.Switch.run (fun sw -> Gcloud_eio.make ~sw ~net ~clock ()))
  in
  let show what f =
    let t = Unix.gettimeofday () in
    let r =
      match f () with
      | _ -> "returned"
      | exception Gcloud_runtime.Error (Other (Openapi_runner.Unsendable m)) ->
          "Unsendable: " ^ m
      | exception e -> Printexc.to_string e
    in
    Printf.printf "%s: %s, %s\n" what r
      (if Unix.gettimeofday () -. t < 1. then "at once" else "after retries")
  in
  Fake_gcs.put_object server ~bucket:"b" ~name:"closed" "abc";
  show "a download" (fun () ->
      Gcloud_eio.Media.download_to ended
        (Gcloud_storage_v1.Objects.get_media ~bucket:"b" ~object_:"closed" ())
        (fun _ -> ()));
  Eio.Switch.run (fun sw ->
      let live = client (Gcloud_eio.make ~sw ~net ~clock ()) in
      let s =
        Gcloud_eio.Media.start live
          (Gcloud_storage_v1.Objects.insert_media ~bucket:"b"
             ~name:"closed-upload" ())
      in
      show "a resumable upload's chunk" (fun () ->
          Gcloud_eio.Media.send ended s (Gcloud_eio.Media.String "abc")));
  ignore (Unix.alarm 0)

let () =
  Scenarios.pure ();
  let server = Fake_gcs.start () in
  Fun.protect
    ~finally:(fun () -> Fake_gcs.stop server)
    (fun () ->
      Eio_main.run (fun env ->
          Eio.Switch.run @@ fun sw ->
          let conn =
            Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
              ~clock:(Eio.Stdenv.clock env) ()
          in
          let module S = Scenarios.Make (struct
            type 'a io = 'a
            type client = Gcloud_eio.Client.t

            let client ?(auth = Gcloud_runtime.Anonymous) ?quota_project
                ?base_url ?log ?headers () =
              Gcloud_eio.Client.make ?base_url ?quota_project ?log ?headers
                ~timeout:10. ~retry auth conn

            let provided ?base_url () =
              Gcloud_eio.Client.of_credentials ?base_url ~timeout:10. ~retry
                (Gcloud_eio.Auth.credentials ~quota_project:"quota-p"
                   ~now:Unix.gettimeofday ~describe:"test" (fun () ->
                     Ok { Gcloud_auth.token = "provided-token"; expiry = None }))
                conn

            let with_retry retry c = Gcloud_eio.Client.with_ ~retry c
            let return x = x
            let bind x f = f x
            let catch = Gcloud_eio.Io.catch

            module Media = Gcloud_eio.Media

            let stream l =
              let q = ref l in
              Gcloud_eio.Media.Stream
                {
                  read =
                    (fun () ->
                      match !q with
                      | [] -> None
                      | x :: r ->
                          q := r;
                          Some x);
                  length = None;
                }

            let download_stream c d =
              Gcloud_eio.Media.download c d (fun m src ->
                  let b = Buffer.create 65536 in
                  Eio.Flow.copy src (Eio.Flow.buffer_sink b);
                  (m, Buffer.contents b))
          end) in
          S.main server;
          closed env server))
