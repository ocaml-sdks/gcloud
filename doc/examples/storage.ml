(* Examples of doc/services/storage.md. *)

module Lwt_example = struct
  (* BEGIN lwt *)
  let ( let* ) = Lwt.bind

  module St = Gcloud_storage_lwt

  let main ~project ~bucket ~chunks =
    let* c = Gcloud_lwt.Client.default () in
    let* _ = St.Buckets.create ~project ~location:"US-EAST1" c bucket in
    let* _ =
      St.Objects.put_string ~content_type:"text/plain" ~if_generation_match:0L c
        ~bucket ~name:"notes/a.txt" "hello"
    in
    let* _ = St.Objects.put c ~bucket ~name:"big.bin" (St.of_stream chunks) in
    let* s = St.Objects.get_string c ~bucket ~name:"notes/a.txt" in
    let* entries =
      Lwt_stream.to_list
        (St.to_stream (St.Objects.list ~delimiter:"/" c ~bucket))
    in
    List.iter
      (function
        | Gcloud_storage.Object o -> print_endline o.name
        | Prefix p -> print_endline p)
      entries;
    let* () = St.Buckets.delete ~contents:true c bucket in
    Lwt.return s
  (* END lwt *)

  let ( let* ) = Lwt.bind

  let session c ~bucket ~name ~data ~save ~load =
    (* BEGIN session *)
    let* s =
      St.Uploads.start
        ~crc32c:(Gcloud_media.Crc32c.string data)
        c ~bucket ~name ()
    in
    let* () = save (St.Uploads.to_string s) (* as secret as a token *) in
    (* ... later, maybe elsewhere ... *)
    let* saved = load () in
    let s = Result.get_ok (St.Uploads.of_string saved) in
    St.Uploads.resume c s (fun offset ->
        let off = Int64.to_int offset in
        Lwt.return (St.String (String.sub data off (String.length data - off))))
  (* END session *)

  let signed c ~key_json =
    (* BEGIN signed *)
    let signer =
      Result.get_ok
        (St.key_signer ~signer_of_pem:Gcloud_auth_service_account.signer
           key_json)
      (* or: St.iam_signer c ~email:"signer@project.iam.gserviceaccount.com" *)
    in
    St.signed_url ~expires:600 c signer ~bucket:"b" ~name:"a.txt" ()
  (* END signed *)

  let generated c ~bucket ~generation =
    (* BEGIN generated *)
    let* policy =
      Gcloud_lwt.run c (Gcloud_storage_v1.Buckets.get_iam_policy ~bucket ())
    in
    let* _ =
      Gcloud_lwt.run c
        (Gcloud_storage_v1.Objects.restore ~bucket ~object_:"a.txt" ~generation
           ())
    in
    (* END generated *)
    Lwt.return policy
end

module Eio_example = struct
  (* BEGIN eio *)
  module St = Gcloud_storage_eio

  let main env ~project ~bucket =
    Eio.Switch.run @@ fun sw ->
    let conn =
      Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
        ~clock:(Eio.Stdenv.clock env) ()
    in
    let c = Gcloud_eio.Client.default conn in
    ignore (St.Buckets.create ~project c bucket);
    Eio.Path.with_open_in
      Eio.Path.(Eio.Stdenv.fs env / "big.bin")
      (fun src ->
        ignore (St.Objects.put c ~bucket ~name:"big.bin" (St.of_flow src)));
    Eio.Path.with_open_out ~create:(`Or_truncate 0o644)
      Eio.Path.(Eio.Stdenv.fs env / "copy.bin")
      (fun sink -> ignore (St.get_into c ~bucket ~name:"big.bin" sink));
    St.to_seq (St.Objects.list ~prefix:"logs/" c ~bucket)
    |> Seq.iter (function
      | Gcloud_storage.Object o -> print_endline o.name
      | Prefix _ -> ());
    St.Buckets.delete ~contents:true c bucket
  (* END eio *)
end

module Async_example = struct
  (* BEGIN async *)
  open Async
  module St = Gcloud_storage_async

  let main ~project ~bucket =
    Gcloud_async.Client.default () >>= fun c ->
    St.Buckets.create ~project c bucket >>= fun _ ->
    St.Objects.put_string c ~bucket ~name:"a.txt" "hello" >>= fun _ ->
    St.get_pipe c ~bucket ~name:"a.txt" >>= fun body ->
    (match body with
      | Some (_, pipe) ->
          Pipe.iter_without_pushback pipe ~f:(function
            | Ok s -> print_string s
            | Error e -> raise e)
      | None -> return ())
    >>= fun () -> St.Buckets.delete ~contents:true c bucket
  (* END async *)
end
