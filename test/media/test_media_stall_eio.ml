(* Gcloud_eio's downloads when the body stops moving for longer than the
   client's timeout, because the server stalls or because the reader
   pauses: httpc aborts the body, its next read raises the timeout, and
   Gcloud_media resumes the download from the bytes it has (a ranged
   request). The data must come whole, never cut short. *)

(* Larger than what the sockets hold, so that a reader's pause stops the
   transfer. *)
let data = String.init (16 * 1024 * 1024) (fun i -> Char.chr (97 + (i mod 26)))

(* Retries enough to outlast the pause: the fake serves one connection at
   a time, and the requests resuming the download time out until the
   stalled one is over (the server) or the reader reads again. *)
let retry =
  {
    Openapi_runner.Retry.default with
    max_retries = 10;
    initial_delay = 0.01;
    max_delay = 0.01;
  }

let () =
  let server = Fake_gcs.start () in
  Fake_gcs.put_object server ~bucket:"b" ~name:"o" data;
  let d = Gcloud_storage_v1.Objects.get_media ~bucket:"b" ~object_:"o" () in
  let ranged () =
    List.length
      (List.filter
         (fun (r : Fake_gcs.request) -> List.mem_assoc "range" r.headers)
         (Fake_gcs.requests server))
  in
  let show what f =
    Fake_gcs.clear server;
    match f () with
    | s ->
        (* How many requests timed out before the pause ended varies. *)
        Printf.printf "%s: %s, resumed: %b\n" what
          (if s = data then "the data whole" else "other data")
          (ranged () > 0)
    | exception Gcloud_runtime.Error e ->
        Format.printf "%s: error: %a@." what Gcloud_runtime.pp_error e
  in
  Fun.protect
    ~finally:(fun () -> Fake_gcs.stop server)
    (fun () ->
      Eio_main.run @@ fun env ->
      Eio.Switch.run @@ fun sw ->
      let clock = Eio.Stdenv.clock env in
      let conn = Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock () in
      let client =
        Gcloud_eio.Client.make ~base_url:(Fake_gcs.base_url server) ~timeout:0.3
          ~retry Gcloud_runtime.Anonymous conn
      in
      show "the body stalled for 1 s after 1 MiB, a timeout of 0.3 s" (fun () ->
          Fake_gcs.inject server (Fake_gcs.Stall (1024 * 1024, 1.));
          snd (Gcloud_eio.Media.download_string client d));
      show "the reader pausing 1 s after 1 MiB, a timeout of 0.3 s" (fun () ->
          Gcloud_eio.Media.download client d (fun _ src ->
              let b = Buffer.create (String.length data) in
              let buf = Cstruct.create 65536 in
              let paused = ref false in
              let rec loop () =
                match Eio.Flow.single_read src buf with
                | n ->
                    Buffer.add_string b (Cstruct.to_string ~len:n buf);
                    if (not !paused) && Buffer.length b >= 1024 * 1024 then (
                      paused := true;
                      Eio.Time.sleep clock 1.);
                    loop ()
                | exception End_of_file -> Buffer.contents b
              in
              loop ())))
