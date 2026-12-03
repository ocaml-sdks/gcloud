(* Examples of doc/media.md. *)

let ( let* ) = Lwt.bind

module Lwt_media = struct
  (* BEGIN upload *)
  let upload_file client ~bucket ~name ~path =
    let* ic = Lwt_io.open_file ~mode:Input path in
    let* length = Lwt_io.length ic in
    let stream =
      Lwt_stream.from (fun () ->
          let* s = Lwt_io.read ~count:65536 ic in
          Lwt.return (if s = "" then None else Some s))
    in
    let* (obj : Gcloud_storage_v1.Object.t) =
      Gcloud_lwt.Media.upload ~content_type:"application/octet-stream" client
        (Gcloud_storage_v1.Objects.insert_media ~bucket ~name ())
        (Gcloud_lwt.Media.of_stream ~length stream)
    in
    let* () = Lwt_io.close ic in
    Lwt.return obj.size
  (* END upload *)

  (* BEGIN download *)
  let download_file client ~bucket ~name ~path =
    let* (media : Gcloud_media.media), body =
      Gcloud_lwt.Media.download client
        (Gcloud_storage_v1.Objects.get_media ~bucket ~object_:name ())
    in
    Printf.printf "generation %s\n" (Option.value media.generation ~default:"?");
    Lwt_io.with_file ~mode:Output path (fun oc ->
        Lwt_stream.iter_s (Lwt_io.write oc) body)
  (* END download *)

  (* BEGIN range *)
  let first_kib client ~bucket ~name =
    let* _, data =
      Gcloud_lwt.Media.download_string ~range:(0L, Some 1023L) client
        (Gcloud_storage_v1.Objects.get_media ~bucket ~object_:name ())
    in
    Lwt.return data
  (* END range *)

  (* BEGIN session *)
  (* A resumable session, resumed by another process from its URI. *)
  let start client ~bucket ~name ~length =
    let* session =
      Gcloud_lwt.Media.start ~length client
        (Gcloud_storage_v1.Objects.insert_media ~bucket ~name ())
    in
    Lwt.return (Gcloud_media.session_uri session)
  (* as secret as a token *)

  let finish client ~bucket ~name ~length ~uri data =
    let upload = Gcloud_storage_v1.Objects.insert_media ~bucket ~name () in
    let session = Gcloud_media.session_of_uri ~length upload uri in
    Gcloud_lwt.Media.resume client session (fun offset ->
        (* the bytes from [offset] on: what the server has not got *)
        let off = Int64.to_int offset in
        Lwt.return
          (Gcloud_lwt.Media.String
             (String.sub data off (String.length data - off))))
  (* END session *)
end

module Eio_media = struct
  (* BEGIN eio *)
  let copy client fs ~bucket ~name =
    Eio.Path.with_open_in
      Eio.Path.(fs / "big.bin")
      (fun src ->
        ignore
          (Gcloud_eio.Media.upload client
             (Gcloud_storage_v1.Objects.insert_media ~bucket ~name ())
             (Gcloud_eio.Media.of_flow src)));
    Eio.Path.with_open_out ~create:(`Or_truncate 0o644)
      Eio.Path.(fs / "copy.bin")
      (fun sink ->
        ignore
          (Gcloud_eio.Media.download_into client
             (Gcloud_storage_v1.Objects.get_media ~bucket ~object_:name ())
             sink))
  (* END eio *)
end
