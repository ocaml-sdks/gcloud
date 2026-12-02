(* js_of_ocaml, live, with credentials: node storage_js.bc.js, with
   GCLOUD_CHECK_PROJECT set. A small scenario of the storage layer through
   fetch: a bucket (gcloud-ocaml-check-js-st-*, soft delete off), objects
   written as a string and as a stream in a resumable session of several
   chunks, read whole and by range, updated, listed with a delimiter,
   composed, a session resumed by a second client from its description;
   the bucket deleted with its contents, then gcloud-ocaml-check-* buckets
   listed. *)

module St = Gcloud_storage_lwt
module V1 = Gcloud_storage_v1

let ( let* ) = Lwt.bind
let pr fmt = Printf.printf (fmt ^^ "\n%!")
let kib = 1024

let data ~seed n =
  let st = Random.State.make [| seed |] in
  String.init n (fun _ -> Char.chr (Random.State.int st 256))

let crc s = Gcloud_media.Crc32c.(to_base64 (string s))

let describe = function
  | Gcloud_runtime.Error e -> Format.asprintf "%a" Gcloud_runtime.pp_error e
  | e -> Printexc.to_string e

let main project =
  let* c = Gcloud_lwt.Client.default () in
  Random.self_init ();
  let bucket =
    Printf.sprintf "gcloud-ocaml-check-js-st-%08x" (Random.bits ())
  in
  let failures = ref 0 in
  let ok what b =
    if not b then incr failures;
    pr "  %s: %s" what (if b then "ok" else "FAILED")
  in
  let* b =
    St.Buckets.create ~project ~location:"US-EAST1"
      ~soft_delete_retention:Ptime.Span.zero c bucket
  in
  pr "== bucket gcloud-ocaml-check-js-st-*: soft delete %s"
    (match b.soft_delete_retention with
    | Some s -> Printf.sprintf "%gs" (Ptime.Span.to_float_s s)
    | None -> "none");
  let small = data ~seed:1 (2 * kib) and big = data ~seed:2 (600 * kib) in
  let* () =
    Lwt.catch
      (fun () ->
        let* o =
          St.Objects.put_string ~content_type:"application/x-js" c ~bucket
            ~name:"dir/a.bin" small
        in
        ok "put_string"
          (Option.map Gcloud_media.Crc32c.to_base64 o.crc32c = Some (crc small));
        let pieces =
          List.init 6 (fun i -> String.sub big (i * 100 * kib) (100 * kib))
        in
        let* o =
          St.Objects.put ~chunk_size:(256 * kib)
            ~resumable_threshold:(256 * kib) c ~bucket ~name:"big.bin"
            (St.of_stream (Lwt_stream.of_list pieces))
        in
        ok "put of a stream, resumable in 3 chunks"
          (o.size = Int64.of_int (String.length big)
          && Option.map Gcloud_media.Crc32c.to_base64 o.crc32c = Some (crc big)
          );
        let* s = St.Objects.get_string c ~bucket ~name:"big.bin" in
        ok "get_string" (s = Some big);
        let* s =
          St.Objects.get_string ~range:(1000L, Some 1099L) c ~bucket
            ~name:"big.bin"
        in
        ok "range" (s = Some (String.sub big 1000 100));
        let* r = St.get_stream c ~bucket ~name:"big.bin" in
        let* l =
          match r with
          | Some (_, b) -> Lwt_stream.to_list b
          | None -> Lwt.return []
        in
        ok "Lwt stream" (String.concat "" l = big);
        let* s = St.Objects.stat c ~bucket ~name:"none" in
        ok "stat of a missing object" (s = None);
        let* o =
          St.Objects.update
            ~metadata:[ ("k", Some "v") ]
            ~if_metageneration_match:1L c ~bucket ~name:"dir/a.bin" ()
        in
        ok "update" (o.metadata = [ ("k", "v") ] && o.metageneration = 2L);
        let* () =
          Lwt.catch
            (fun () ->
              let* _ =
                St.Objects.put_string ~if_generation_match:0L c ~bucket
                  ~name:"dir/a.bin" "x"
              in
              Lwt.return (ok "412" false))
            (fun e ->
              Lwt.return (ok "412" (Gcloud_storage.is_precondition_failed e)))
        in
        let* o =
          St.Objects.compose c ~bucket ~name:"composed"
            [ ("dir/a.bin", None); ("big.bin", None) ]
        in
        ok "compose"
          (o.size = Int64.of_int (String.length small + String.length big));
        let* l =
          Lwt_stream.to_list
            (St.to_stream (St.Objects.list ~delimiter:"/" c ~bucket))
        in
        pr "  listing: %s"
          (String.concat " "
             (List.map
                (function
                  | Gcloud_storage.Object o -> o.name
                  | Prefix p -> p ^ "(prefix)")
                l));
        let session_data = data ~seed:3 (512 * kib) in
        let* s =
          St.Uploads.start
            ~crc32c:(Gcloud_media.Crc32c.string session_data)
            c ~bucket ~name:"session.bin" ()
        in
        let* _ =
          Lwt.catch
            (fun () ->
              let n = ref 0 in
              St.Uploads.send ~chunk_size:(256 * kib) c s
                (St.Stream
                   {
                     read =
                       (fun () ->
                         incr n;
                         if !n > 5 then Lwt.fail (Failure "broken on purpose")
                         else
                           Lwt.return
                             (Some
                                (String.sub session_data
                                   ((!n - 1) * 64 * kib)
                                   (64 * kib))));
                     length = None;
                   }))
            (fun e ->
              pr "  first client: %s" (describe e);
              Lwt.return o)
        in
        let* c2 = Gcloud_lwt.Client.default () in
        let s2 =
          Result.get_ok (St.Uploads.of_string (St.Uploads.to_string s))
        in
        let* o =
          St.Uploads.resume ~chunk_size:(256 * kib) c2 s2 (fun n ->
              Lwt.return
                (St.String
                   (String.sub session_data (Int64.to_int n)
                      (String.length session_data - Int64.to_int n))))
        in
        ok "session resumed by a second client"
          (Option.map Gcloud_media.Crc32c.to_base64 o.crc32c
          = Some (crc session_data));
        Lwt.return ())
      (fun e ->
        incr failures;
        pr "FAILED: %s" (describe e);
        Lwt.return ())
  in
  let* () =
    Lwt.catch
      (fun () ->
        let* () = St.Buckets.delete ~contents:true c bucket in
        Lwt.return (pr "== bucket deleted with its contents"))
      (fun e ->
        incr failures;
        pr "== bucket NOT deleted: %s" (describe e);
        Lwt.return ())
  in
  let* live =
    Gcloud_lwt.all c (V1.Buckets.list ~project ~prefix:"gcloud-ocaml-check-" ())
  in
  let* soft =
    Gcloud_lwt.all c
      (V1.Buckets.list ~project ~prefix:"gcloud-ocaml-check-" ~soft_deleted:true
         ())
  in
  pr "  buckets named gcloud-ocaml-check-*: %d live, %d soft-deleted"
    (List.length live) (List.length soft);
  pr "== %s"
    (if !failures = 0 then "all checks passed"
     else Printf.sprintf "%d FAILURES" !failures);
  Lwt.return (if !failures = 0 then 0 else 1)

let () =
  match Sys.getenv_opt "GCLOUD_CHECK_PROJECT" with
  | None | Some "" ->
      prerr_endline "Set GCLOUD_CHECK_PROJECT (a bucket is created there).";
      exit 2
  | Some project ->
      Lwt.async (fun () ->
          Lwt.catch
            (fun () -> Lwt.map exit (main project))
            (fun e ->
              prerr_endline ("storage js check failed: " ^ describe e);
              exit 1))
