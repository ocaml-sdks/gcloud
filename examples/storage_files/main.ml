(* Files to and from Cloud Storage, streamed (nothing held in memory), with
   application default credentials:

     main.exe mb BUCKET [LOCATION]   a bucket, soft delete off
     main.exe cp FILE gs://BUCKET/NAME
     main.exe cp gs://BUCKET/NAME FILE
     main.exe ls gs://BUCKET[/PREFIX]
     main.exe rb BUCKET              the bucket and its objects *)

module St = Gcloud_storage_eio

let gs s = Result.to_option (Gcloud_storage.parse_uri s)

let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let fs = Eio.Stdenv.fs env in
  let conn =
    Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
      ()
  in
  let c = Gcloud_eio.Client.default conn in
  try
    match List.tl (Array.to_list Sys.argv) with
    | "mb" :: bucket :: location ->
        let b =
          St.Buckets.create c bucket ~soft_delete_retention:Ptime.Span.zero
            ?location:(match location with l :: _ -> Some l | [] -> None)
        in
        Printf.printf "created %s in %s\n" b.name b.location
    | [ "cp"; src; dst ] -> (
        match (gs src, gs dst) with
        | None, Some (bucket, name) ->
            let o =
              Eio.Path.with_open_in
                Eio.Path.(fs / src)
                (fun f ->
                  let length = Optint.Int63.to_int64 (Eio.File.size f) in
                  St.Objects.put c ~bucket ~name (St.of_flow ~length f))
            in
            Printf.printf "%s: %Ld bytes, generation %Ld\n" dst o.size
              o.generation
        | Some (bucket, name), None -> (
            match
              Eio.Path.with_open_out ~create:(`Or_truncate 0o644)
                Eio.Path.(fs / dst)
                (fun sink -> St.get_into c ~bucket ~name sink)
            with
            | Some m ->
                Printf.printf "%s: %Ld bytes\n" dst
                  (Option.value m.size ~default:(-1L))
            | None ->
                prerr_endline (src ^ ": no such object");
                exit 1)
        | _ -> failwith "cp: one gs:// URI and one file")
    | [ "ls"; uri ] ->
        let bucket, prefix =
          match gs uri with
          | Some (b, p) -> (b, p)
          | None ->
              let n = String.length "gs://" in
              (String.sub uri n (String.length uri - n), "")
        in
        St.to_seq (St.Objects.list ~prefix ~delimiter:"/" c ~bucket)
        |> Seq.iter (function
          | Gcloud_storage.Object o -> Printf.printf "%10Ld %s\n" o.size o.name
          | Prefix p -> Printf.printf "%10s %s\n" "" p)
    | [ "rb"; bucket ] ->
        St.Buckets.delete ~contents:true c bucket;
        Printf.printf "deleted %s\n" bucket
    | _ ->
        prerr_endline "usage: main.exe mb|cp|ls|rb ...";
        exit 2
  with Gcloud_runtime.Error e ->
    Format.eprintf "%a@." Gcloud_runtime.pp_error e;
    exit 1
