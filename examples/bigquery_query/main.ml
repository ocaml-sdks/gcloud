(* The most frequent words of a play, from a public dataset, into typed
   rows; billed to the credentials' project (a few MB scanned, within the
   free tier): main.exe [PLAY] *)

module Bq = Gcloud_bigquery_eio
module Row = Gcloud_bigquery.Row
module Param = Gcloud_bigquery.Param

type word = { word : string; count : int }

let word =
  Row.(
    map
      (fun (word, count) -> { word; count })
      (both (col "word" string) (col "n" int)))

let () =
  let play = if Array.length Sys.argv > 1 then Sys.argv.(1) else "hamlet" in
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let conn =
    Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
      ()
  in
  let bq = Bq.v (Gcloud_eio.Client.default conn) in
  try
    let r =
      Bq.query bq ~maximum_bytes_billed:50_000_000L
        ~params:(`Named [ ("corpus", Param.string play) ])
        "SELECT word, SUM(word_count) AS n FROM \
         `bigquery-public-data.samples.shakespeare` WHERE corpus = @corpus \
         GROUP BY word ORDER BY n DESC LIMIT 10"
    in
    Printf.printf "%Ld bytes processed\n"
      (Option.value r.bytes_processed ~default:0L);
    Seq.iter
      (fun row ->
        let w = Row.decode_exn word row in
        Printf.printf "%-10s %d\n" w.word w.count)
      (Bq.rows bq r.page)
  with Gcloud_runtime.Error e ->
    Format.eprintf "%a@." Gcloud_runtime.pp_error e;
    exit 1
