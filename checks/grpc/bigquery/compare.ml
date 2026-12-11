let read f = In_channel.with_open_bin f In_channel.input_all

let () =
  let dir = Sys.argv.(1) in
  let schema = read (Filename.concat dir "schema.json") in
  let block = read (Filename.concat dir "block0.bin") in
  match Gcloud_bigquery_storage.Avro.of_schema schema with
  | Error e ->
      prerr_endline e;
      exit 1
  | Ok t -> (
      Format.printf "schema: %a@." Gcloud_bigquery.Schema.pp
        (Gcloud_bigquery_storage.Avro.schema t);
      match Gcloud_bigquery_storage.Avro.decode ~rows:300 t block with
      | Error e ->
          prerr_endline e;
          exit 1
      | Ok rows ->
          Out_channel.with_open_bin (Filename.concat dir "avro_rows.txt")
            (fun oc ->
              output_string oc
                (String.concat "\n"
                   (List.map
                      (fun r -> Format.asprintf "%a" Gcloud_bigquery.Row.pp r)
                      rows))))

(* A fixture: the rows of these ids, cut from the block. *)
let () =
  if Array.length Sys.argv > 2 then begin
    let dir = Sys.argv.(1) in
    let schema = read (Filename.concat dir "schema.json") in
    let block = read (Filename.concat dir "block0.bin") in
    let t = Result.get_ok (Gcloud_bigquery_storage.Avro.of_schema schema) in
    let wanted =
      List.map int_of_string (String.split_on_char ',' Sys.argv.(2))
    in
    let n = String.length block in
    let rec rows start acc =
      if start >= n then List.rev acc
      else
        let rec find p =
          if p > n then failwith "no row"
          else
            match
              Gcloud_bigquery_storage.Avro.decode ~rows:1 t
                (String.sub block start (p - start))
            with
            | Ok [ r ] -> (p, r)
            | _ -> find (p + 1)
        in
        let p, r = find (start + 1) in
        rows p ((String.sub block start (p - start), r) :: acc)
    in
    let all = rows 0 [] in
    let id r =
      match Gcloud_bigquery.Row.get r "id" with
      | Some (Int64 i) -> Int64.to_int i
      | _ -> -1
    in
    let picked =
      List.map (fun w -> List.find (fun (_, r) -> id r = w) all) wanted
    in
    Out_channel.with_open_bin (Filename.concat dir "fixture.bin") (fun oc ->
        List.iter (fun (b, _) -> output_string oc b) picked);
    Out_channel.with_open_bin (Filename.concat dir "fixture.txt") (fun oc ->
        List.iter
          (fun (_, r) ->
            output_string oc (Format.asprintf "%a@." Gcloud_bigquery.Row.pp r))
          picked)
  end
