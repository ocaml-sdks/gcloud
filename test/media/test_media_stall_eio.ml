(* Gcloud_eio's downloads when the body stops moving for longer than the
   client's timeout, because the server stalls or because the reader
   pauses: httpc aborts the body, its next read raises the timeout, and
   Gcloud_media resumes the download from the bytes it has (a ranged
   request). The data must come whole, never cut short.

   On a loaded machine, a request may time out before its answer and be
   sent again: so every download from the start stalls (a resumed one
   does not), and the reader pauses until the fake sees a connection
   dropped after the pause began. The stall and the pause last until
   httpc drops the connection, however long that takes, not for a fixed
   time. *)

(* Larger than what the sockets hold, so that a reader's pause stops the
   transfer. *)
let data = String.init (16 * 1024 * 1024) (fun i -> Char.chr (97 + (i mod 26)))

(* Retries, should a request resuming the download time out on a loaded
   machine: the fake serves one connection at a time. *)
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
        Gcloud_eio.Client.make ~base_url:(Fake_gcs.base_url server) ~timeout:1.
          ~retry Gcloud_runtime.Anonymous conn
      in
      (* Until the fake sees a connection dropped after now (at most
         30 s). *)
      let wait_dropped () =
        let before = Fake_gcs.dropped server in
        let rec go n =
          if Fake_gcs.dropped server = before then
            if n = 0 then failwith "the connection was not dropped"
            else (
              Eio.Time.sleep clock 0.01;
              go (n - 1))
        in
        go 3000
      in
      show "the body stalled after 1 MiB, a timeout of 1 s" (fun () ->
          Fake_gcs.stall server (Some (1024 * 1024));
          Fun.protect
            ~finally:(fun () -> Fake_gcs.stall server None)
            (fun () -> snd (Gcloud_eio.Media.download_string client d)));
      show "the reader pausing after 1 MiB, a timeout of 1 s" (fun () ->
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
                      wait_dropped ());
                    loop ()
                | exception End_of_file -> Buffer.contents b
              in
              loop ())))
