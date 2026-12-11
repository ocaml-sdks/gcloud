(* Examples of doc/services/bigquery.md: the Storage Read API's reader. *)

module Storage_lwt = struct
  (* BEGIN storage-lwt *)
  let ( let* ) = Lwt.bind

  module Bqs = Gcloud_bigquery_storage_lwt
  module Row = Gcloud_bigquery.Row

  let word = Row.(both (col "word" string) (col "word_count" int))

  (* The words of a public table used more than 500 times, two columns
     read in parallel streams; [project] is billed for the bytes read. *)
  let main ~project =
    let* ch =
      Gcloud_grpc_lwt.default_channel "bigquerystorage.googleapis.com"
    in
    let* session =
      Bqs.create_session ch ~billing_project:project
        ~selected_fields:[ "word"; "word_count" ]
        ~row_restriction:"word_count > 500" ~max_streams:4
        ~project:"bigquery-public-data" ~dataset:"samples" "shakespeare"
    in
    let* n =
      Bqs.fold_rows ch session
        (fun n row ->
          let w, c = Row.decode_exn word row in
          let* () = Lwt_io.printlf "%s %d" w c in
          Lwt.return (n + 1))
        0
    in
    let* () = Lwt_io.printlf "%d rows" n in
    Gcloud_grpc_lwt.Channel.shutdown ch
  (* END storage-lwt *)

  (* BEGIN storage-blocks *)
  (* The rows of each block, counted as they come; the retries and the
     streams' ends reported. *)
  let count_rows ch session =
    let on_event = function
      | Gcloud_bigquery_storage.Retry { stream; status; offset; delay } ->
          Format.eprintf "stream %d: %a, again from row %d in %.1f s@." stream
            Gcloud_grpc.Status.pp status offset delay
      | Gcloud_bigquery_storage.Stream_done { stream; rows } ->
          Format.eprintf "stream %d: %d rows@." stream rows
    in
    Bqs.fold_blocks ~on_event ch session
      (fun n (b : Gcloud_bigquery_storage.block) ->
        Lwt.return (n + b.row_count))
      0
  (* END storage-blocks *)
end

module Storage_eio = struct
  (* BEGIN storage-eio *)
  module Bqs = Gcloud_bigquery_storage_eio

  exception Found of Gcloud_bigquery.Row.t

  (* The first row whose [name] is [name]: the fold is left as soon as it
     is found, and its calls are cancelled. *)
  let find ~net ~clock ~project name =
    Eio.Switch.run @@ fun sw ->
    let ch =
      Gcloud_grpc_eio.default_channel ~sw ~net ~clock
        "bigquerystorage.googleapis.com"
    in
    let session = Bqs.create_session ch ~project ~dataset:"my_dataset" "t" in
    let found =
      match
        Bqs.fold_rows ch session
          (fun () row ->
            match Gcloud_bigquery.Row.get row "name" with
            | Some (Gcloud_bigquery.Value.String n) when n = name ->
                raise (Found row)
            | _ -> ())
          ()
      with
      | () -> None
      | exception Found row -> Some row
    in
    Gcloud_grpc_eio.Channel.shutdown ch;
    found
  (* END storage-eio *)
end

module Storage_async = struct
  (* BEGIN storage-async *)
  open Async

  (* The first 100 rows of a table; the read stops when the pipe is
     closed. *)
  let first_rows ~project =
    Gcloud_grpc_async.default_channel "bigquerystorage.googleapis.com"
    >>= fun ch ->
    Gcloud_bigquery_storage_async.create_session ch ~project
      ~dataset:"my_dataset" "t"
    >>= fun session ->
    let rows, ended = Gcloud_bigquery_storage_async.rows ch session in
    Pipe.read_exactly rows ~num_values:100 >>= fun first ->
    Pipe.close_read rows;
    ended >>= fun _ ->
    Gcloud_grpc_async.Channel.shutdown ch >>| fun () ->
    match first with
    | `Eof -> []
    | `Fewer q | `Exactly q -> Core.Queue.to_list q
  (* END storage-async *)
end
