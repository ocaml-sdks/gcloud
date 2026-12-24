(* Examples of doc/services/bigquery.md. *)

module Lwt_example = struct
  (* BEGIN lwt *)
  let ( let* ) = Lwt.bind

  module Bq = Gcloud_bigquery_lwt
  module Row = Gcloud_bigquery.Row
  module Param = Gcloud_bigquery.Param

  let word = Row.(both (col "word" string) (col "n" int))

  let main () =
    let* client = Gcloud_lwt.Client.default () in
    let bq = Bq.v client in
    let* r =
      Bq.query bq ~maximum_bytes_billed:100_000_000L ~page_size:100
        ~params:(`Named [ ("corpus", Param.string "hamlet") ])
        "SELECT word, word_count AS n FROM \
         `bigquery-public-data.samples.shakespeare` WHERE corpus = @corpus \
         ORDER BY n DESC LIMIT 1000"
    in
    Lwt_seq.iter
      (fun row ->
        let w, n = Row.decode_exn word row in
        Printf.printf "%s %d\n" w n)
      (Bq.rows bq r.page)

  let () = Lwt_main.run (main ())
  (* END lwt *)

  let generated client bq ~extract =
    (* BEGIN generated *)
    let* job =
      Gcloud_lwt.run client
        (Gcloud_bigquery_v2.Jobs.insert ~project_id:"p"
           ~body:(Gcloud_bigquery_v2.Job.make ~configuration:extract ())
           ())
    in
    let* _ = Bq.wait_job bq (Bq.job_ref job) in
    (* END generated *)
    Lwt.return ()
end

module Eio_example = struct
  (* BEGIN eio *)
  let () =
    Eio_main.run @@ fun env ->
    Eio.Switch.run @@ fun sw ->
    let conn =
      Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
        ~clock:(Eio.Stdenv.clock env) ()
    in
    let bq = Gcloud_bigquery_eio.v (Gcloud_eio.Client.default conn) in
    let schema =
      Gcloud_bigquery.Type.
        [ field ~required:true "id" Int64; field "name" String ]
    in
    let _ = Gcloud_bigquery_eio.create_dataset bq "my_dataset" in
    let _ =
      Gcloud_bigquery_eio.create_table bq ~dataset:"my_dataset" ~schema "t"
    in
    let job =
      Gcloud_bigquery_eio.load bq ~format:Ndjson ~dataset:"my_dataset" "t"
        (String "{\"id\": 1, \"name\": \"a\"}\n{\"id\": 2}\n")
    in
    ignore job;
    let r =
      Gcloud_bigquery_eio.query bq ~maximum_bytes_billed:20_000_000L
        "SELECT COUNT(*) AS n FROM my_dataset.t"
    in
    Seq.iter
      (fun row -> Format.printf "%a@." Gcloud_bigquery.Row.pp row)
      (Gcloud_bigquery_eio.rows bq r.page)
  (* END eio *)
end

module Async_example = struct
  (* BEGIN async *)
  let main () =
    let open Async_kernel in
    Deferred.bind (Gcloud_async.Client.default ()) ~f:(fun client ->
        let bq = Gcloud_bigquery_async.v client in
        Deferred.map
          (Gcloud_bigquery_async.dry_run bq "SELECT * FROM my_dataset.t")
          ~f:(fun e -> Printf.printf "%Ld bytes\n" e.bytes_processed))
  (* END async *)
end
