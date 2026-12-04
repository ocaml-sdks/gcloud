(* Live media checks on Cloud Storage, once for every runner: a bucket
   (soft delete off); objects uploaded simple, multipart (with metadata),
   resumable (several chunks; interrupted and resumed from the session
   URI; of unknown length, ending inside a chunk and on its boundary), a
   session cancelled; each object downloaded whole and by range and
   compared (bytes and CRC32C), a download interrupted and resumed on the
   same generation, a precondition failing, a gzip object transcoded
   (whole, a range, interrupted and resumed).
   Data is pseudo-random, generated here (about 4 MiB per run). Every
   object and the bucket are deleted at the end, also on failure; session
   URIs are never printed. With GCLOUD_CHECK_LOCATION=L, the bucket is in
   L and the client made with ~location:L (Storage's regional endpoint). *)

module S = Gcloud_storage_v1
module G = Gcloud_runtime
module Gm = Gcloud_media

module type RUNNER = sig
  type 'a io
  type client

  val name : string
  val client : client
  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val fail : exn -> 'a io
  val run : ?idempotent:bool -> 'a G.op -> 'a io
  val all : ('r, 'i) G.Page.t G.op -> 'i list io

  module Media : Gm.S with type 'a io = 'a io and type client = client

  val stream : string list -> Media.data
  (** Through the runner's stream type, length unknown. *)

  val download_stream : Gm.download -> (Gm.media * string) io
  (** Through the runner's streaming download. *)

  val events : unit -> Openapi_runner.Log.event list
  (** Logged since the last call. *)
end

let project () =
  match Sys.getenv_opt "GCLOUD_CHECK_PROJECT" with
  | Some p when p <> "" -> p
  | _ ->
      prerr_endline
        "Set GCLOUD_CHECK_PROJECT to the project to create and delete \
         resources in.";
      exit 2

let kib = 1024

let data ~seed n =
  let st = Random.State.make [| seed |] in
  String.init n (fun _ -> Char.chr (Random.State.int st 256))

let crc s = Gm.Crc32c.(to_base64 (string s))

(* A gzip file of stored (uncompressed) deflate blocks: RFC 1952 and
   1951, with the CRC-32 of the data. *)
let gzip s =
  let crc32 =
    let table =
      Array.init 256 (fun n ->
          let c = ref n in
          for _ = 1 to 8 do
            c := if !c land 1 = 1 then (!c lsr 1) lxor 0xEDB88320 else !c lsr 1
          done;
          !c)
    in
    let c = ref 0xFFFFFFFF in
    String.iter
      (fun ch -> c := table.(!c lxor Char.code ch land 0xff) lxor (!c lsr 8))
      s;
    !c lxor 0xFFFFFFFF
  in
  let b = Buffer.create (String.length s + 64) in
  Buffer.add_string b "\x1f\x8b\x08\x00\x00\x00\x00\x00\x00\xff";
  let n = String.length s in
  let rec blocks i =
    let len = min 65535 (n - i) in
    Buffer.add_char b (if i + len >= n then '\x01' else '\x00');
    Buffer.add_uint16_le b len;
    Buffer.add_uint16_le b (len lxor 0xffff);
    Buffer.add_string b (String.sub s i len);
    if i + len < n then blocks (i + len)
  in
  blocks 0;
  Buffer.add_int32_le b (Int32.of_int crc32);
  Buffer.add_int32_le b (Int32.of_int (n land 0xFFFFFFFF));
  Buffer.contents b

module Make (R : RUNNER) = struct
  module M = R.Media

  let ( let* ) = R.bind
  let return = R.return
  let project = project ()
  let () = Random.self_init ()

  let bucket =
    Printf.sprintf "gcloud-ocaml-check-media-%s-%08x" R.name
      (Random.bits () land 0xffffffff)

  let pr fmt = Printf.printf (fmt ^^ "\n%!")
  let failures = ref 0
  let cleanups = ref []
  let on_cleanup what f = cleanups := (what, f) :: !cleanups

  let ok what b =
    if not b then incr failures;
    pr "  %s: %s" what (if b then "ok" else "FAILED")

  let describe = function
    | G.Error e when Gm.checksum_mismatch e -> "checksum mismatch"
    | G.Error (G.Api a) -> Printf.sprintf "HTTP %d (%s)" a.code a.message
    | G.Error (G.Other (Openapi_runner.Unexpected { status; body; _ }))
      when status >= 400 ->
        Printf.sprintf "HTTP %d (%s)" status (String.trim body)
    | G.Error e -> Format.asprintf "%a" G.pp_error e
    | e -> Printexc.to_string e

  let step what f =
    R.catch f (fun e ->
        incr failures;
        pr "  %s: FAILED: %s" what (describe e);
        return ())

  let expect_error what f =
    R.catch
      (fun () ->
        let* _ = f () in
        incr failures;
        pr "  %s: unexpected success" what;
        return ())
      (fun e ->
        pr "  %s: %s" what (describe e);
        return ())

  (* Requests as logged, without the session's upload_id. *)
  let show_requests () =
    List.iter
      (function
        | Openapi_runner.Log.Request { meth; url; _ } ->
            let path, query =
              match String.index_opt url '?' with
              | Some i ->
                  ( String.sub url 0 i,
                    String.split_on_char '&'
                      (String.sub url (i + 1) (String.length url - i - 1)) )
              | None -> (url, [])
            in
            let query =
              List.map
                (fun kv ->
                  if String.starts_with ~prefix:"upload_id=" kv then
                    "upload_id=..."
                  else kv)
                query
            in
            let path =
              match String.index_opt path '/' with
              | Some _ -> (
                  match String.split_on_char '/' path with
                  | _ :: _ :: _host :: rest -> "/" ^ String.concat "/" rest
                  | _ -> path)
              | None -> path
            in
            pr "    %s %s?%s" meth path (String.concat "&" query)
        | _ -> ())
      (List.rev (R.events ()))

  let insert = S.Objects.insert_media ~bucket
  let get name = S.Objects.get_media ~bucket ~object_:name ()

  let uploaded name sent (o : S.Object.t) =
    on_cleanup ("object " ^ name) (fun () ->
        R.run (S.Objects.delete ~bucket ~object_:name ()));
    pr "  uploaded %s: %Ld bytes, generation %Ld, crc32c %s" name
      (Option.value ~default:(-1L) o.size)
      (Option.value ~default:(-1L) o.generation)
      (Option.value ~default:"-" o.crc32c);
    ok "size and crc32c as sent"
      (o.size = Some (Int64.of_int (String.length sent))
      && o.crc32c = Some (crc sent))

  (* Whole, through download_to and the runner's stream, and a range. *)
  let check_download name sent =
    let b = Buffer.create (String.length sent) in
    let* m =
      M.download_to R.client (get name) (fun s ->
          Buffer.add_string b s;
          return ())
    in
    ok
      (Printf.sprintf "%s downloaded whole (%d bytes, x-goog-hash crc32c %s)"
         name (Buffer.length b)
         (Option.fold ~none:"-" ~some:Gm.Crc32c.to_base64 m.crc32c))
      (Buffer.contents b = sent
      && Option.map Gm.Crc32c.to_base64 m.crc32c = Some (crc sent));
    let* _, got = R.download_stream (get name) in
    ok (name ^ " through the runner's stream") (got = sent);
    let n = String.length sent in
    if n < 10 then return ()
    else
      let a = n / 3 and l = min 5000 (n / 3) in
      let b = Buffer.create l in
      let* m =
        M.download_to
          ~range:(Int64.of_int a, Some (Int64.of_int (a + l - 1)))
          R.client (get name)
          (fun s ->
            Buffer.add_string b s;
            return ())
      in
      ok
        (Printf.sprintf "%s bytes %d-%d (status %d)" name a
           (a + l - 1)
           m.status)
        (Buffer.contents b = String.sub sent a l);
      ignore (R.events ());
      return ()

  let main () =
    pr "== %s: bucket %s" R.name bucket;
    let* (b : S.Bucket.t) =
      R.run
        (S.Buckets.insert ~project
           ~body:
             (S.Bucket.make ~name:bucket
                ~location:
                  (match Sys.getenv_opt "GCLOUD_CHECK_LOCATION" with
                  | Some l when l <> "" -> String.uppercase_ascii l
                  | _ -> "US-CENTRAL1")
                ~soft_delete_policy:
                  (S.Bucket_soft_delete_policy.make
                     ~retention_duration_seconds:0L ())
                ())
           ())
    in
    on_cleanup ("bucket " ^ bucket) (fun () ->
        R.run (S.Buckets.delete ~bucket ()));
    pr "  created; soft delete retention: %s s"
      (match b.soft_delete_policy with
      | Some { retention_duration_seconds = Some s; _ } -> Int64.to_string s
      | _ -> "-");
    let run_all () =
      ignore (R.events ());
      pr "== simple upload";
      let d = data ~seed:1 1000 in
      let* () =
        step "simple" (fun () ->
            let* o =
              M.upload ~content_type:"application/octet-stream" R.client
                (insert ~name:"simple" ()) (String d)
            in
            show_requests ();
            uploaded "simple" d o;
            check_download "simple" d)
      in
      pr "== multipart upload (metadata)";
      let d = data ~seed:2 5000 in
      let* () =
        step "multipart" (fun () ->
            let* o =
              M.upload ~content_type:"text/plain" R.client
                (insert
                   ~body:
                     (S.Object.make ~name:"multi"
                        ~metadata:(G.String_map.singleton "check" "media")
                        ~content_type:"text/plain" ())
                   ())
                (String d)
            in
            show_requests ();
            uploaded "multi" d o;
            ok "metadata and content type kept"
              (o.metadata = Some (G.String_map.singleton "check" "media")
              && o.content_type = Some "text/plain");
            check_download "multi" d)
      in
      pr "== resumable upload, 2 MiB + 12345 bytes in chunks of 256 KiB";
      let d = data ~seed:3 ((2048 * kib) + 12345) in
      let* () =
        step "resumable" (fun () ->
            let chunks = ref 0 in
            let* o =
              M.upload ~chunk_size:(256 * kib)
                ~progress:(fun _ -> incr chunks)
                R.client (insert ~name:"big" ()) (String d)
            in
            let _ = R.events () in
            pr "  %d chunks" !chunks;
            uploaded "big" d o;
            check_download "big" d)
      in
      pr "== resumable upload interrupted, resumed from the session URI";
      let d = data ~seed:4 ((768 * kib) + 5) in
      let* () =
        step "interrupted upload" (fun () ->
            let n = Int64.of_int (String.length d) in
            let* s = M.start ~length:n R.client (insert ~name:"resumed" ()) in
            let given = ref false in
            let broken =
              M.Stream
                {
                  read =
                    (fun () ->
                      if !given then failwith "the source broke (deliberately)"
                      else (
                        given := true;
                        return (Some (String.sub d 0 (300 * kib)))));
                  length = Some n;
                }
            in
            let* () =
              expect_error "first attempt" (fun () ->
                  M.send ~chunk_size:(256 * kib) R.client s broken)
            in
            let uri = Gm.session_uri s in
            let s' =
              Gm.session_of_uri ~length:n (insert ~name:"resumed" ()) uri
            in
            let* p = M.status R.client s' in
            pr "  the server has %s"
              (match p with
              | Gm.Committed c -> Int64.to_string c ^ " bytes"
              | Gm.Done _ -> "everything");
            let* o =
              M.resume ~chunk_size:(256 * kib) R.client s' (fun off ->
                  let off = Int64.to_int off in
                  return (M.String (String.sub d off (String.length d - off))))
            in
            show_requests ();
            uploaded "resumed" d o;
            check_download "resumed" d)
      in
      let unknown name n seed =
        pr "== resumable upload of unknown length (%s, %d bytes)" name n;
        let d = data ~seed n in
        step name (fun () ->
            let rec pieces i =
              if i >= n then []
              else String.sub d i (min 100_000 (n - i)) :: pieces (i + 100_000)
            in
            let* o =
              M.upload ~chunk_size:(256 * kib) R.client (insert ~name ())
                (R.stream (pieces 0))
            in
            show_requests ();
            uploaded name d o;
            check_download name d)
      in
      let* () = unknown "unknown" ((600 * kib) + 7) 5 in
      let* () = unknown "boundary" (512 * kib) 6 in
      pr "== a session cancelled";
      let* () =
        step "cancel" (fun () ->
            let* s = M.start R.client (insert ~name:"cancelled" ()) in
            let* () = M.cancel R.client s in
            let* () =
              expect_error "status afterwards" (fun () -> M.status R.client s)
            in
            show_requests ();
            return ())
      in
      pr "== download interrupted (by the writer, after 1 MiB) and resumed";
      let* () =
        step "interrupted download" (fun () ->
            let d = data ~seed:3 ((2048 * kib) + 12345) in
            let b = Buffer.create (String.length d) and broke = ref false in
            let* m =
              M.download_to R.client (get "big") (fun s ->
                  Buffer.add_string b s;
                  if (not !broke) && Buffer.length b >= 1024 * kib then (
                    broke := true;
                    R.fail
                      (G.Error
                         (G.Other
                            (Openapi_runner.Transport "interrupted on purpose"))))
                  else return ())
            in
            show_requests ();
            ok
              (Printf.sprintf
                 "resumed download whole, crc32c checked (generation %s)"
                 (Option.value ~default:"-" m.generation))
              (Buffer.contents b = d);
            return ())
      in
      pr "== preconditions";
      let* () =
        expect_error "ifGenerationMatch=1" (fun () ->
            M.download_to R.client
              (S.Objects.get_media ~bucket ~object_:"big"
                 ~if_generation_match:1L ()) (fun _ -> return ()))
      in
      let* () =
        expect_error "generation=1" (fun () ->
            M.download_to R.client
              (S.Objects.get_media ~bucket ~object_:"big" ~generation:1L ())
              (fun _ -> return ()))
      in
      pr "== a gzip object (decompressive transcoding)";
      let* () =
        step "gzip" (fun () ->
            let plain =
              String.concat ""
                (List.init 300 (fun i ->
                     Printf.sprintf "line %d of a gzip object\n" i))
            in
            let gz = gzip plain in
            let* o =
              M.upload ~content_type:"text/plain" R.client
                (insert ~name:"gz" ~content_encoding:"gzip" ())
                (String gz)
            in
            uploaded "gz" gz o;
            let b = Buffer.create 8192 in
            let* m =
              M.download_to R.client (get "gz") (fun s ->
                  Buffer.add_string b s;
                  return ())
            in
            ok
              (Printf.sprintf
                 "served decompressed (transcoded %b, %d bytes, x-goog-hash is \
                  the stored bytes' %b)"
                 m.transcoded (Buffer.length b)
                 (Option.map Gm.Crc32c.to_base64 m.crc32c = Some (crc gz)))
              (Buffer.contents b = plain && m.transcoded);
            let b = Buffer.create 100 in
            let* m =
              M.download_to ~range:(10L, Some 29L) R.client (get "gz") (fun s ->
                  Buffer.add_string b s;
                  return ())
            in
            ok
              (Printf.sprintf "range 10-29: status %d (range ignored), cut here"
                 m.status)
              (Buffer.contents b = String.sub plain 10 20);
            (* Interrupted and resumed: the resumption's Range is ignored
               too (200, the whole body decompressed), the bytes already
               written skipped here. libcurl asking for compressed
               downloads (openapi-gen e122b93, undone by 13a0598) got the
               stored gzip bytes instead, the range applied to them. *)
            let big =
              String.concat ""
                (List.init 8000 (fun i ->
                     Printf.sprintf "line %d of a larger gzip object\n" i))
            in
            let gz = gzip big in
            let* o =
              M.upload ~content_type:"text/plain" R.client
                (insert ~name:"gzbig" ~content_encoding:"gzip" ())
                (String gz)
            in
            uploaded "gzbig" gz o;
            ignore (R.events ());
            let b = Buffer.create (String.length big) and broke = ref false in
            let* m =
              M.download_to R.client (get "gzbig") (fun s ->
                  Buffer.add_string b s;
                  if (not !broke) && Buffer.length b >= 64 * kib then (
                    broke := true;
                    R.fail
                      (G.Error
                         (G.Other
                            (Openapi_runner.Transport "interrupted on purpose"))))
                  else return ())
            in
            show_requests ();
            ok
              (Printf.sprintf
                 "interrupted after 64 KiB and resumed: transcoded %b, %d \
                  bytes, the whole object decompressed"
                 m.transcoded (Buffer.length b))
              (!broke && Buffer.contents b = big && m.transcoded);
            let _ = R.events () in
            return ())
      in
      return ()
    in
    let* () =
      R.catch run_all (fun e ->
          incr failures;
          pr "FAILED: %s" (describe e);
          return ())
    in
    pr "== cleanup";
    let rec clean = function
      | [] -> return ()
      | (what, f) :: rest ->
          let* () =
            R.catch
              (fun () ->
                let* () = f () in
                pr "  deleted %s" what;
                return ())
              (fun e ->
                incr failures;
                pr "  NOT deleted %s: %s" what (describe e);
                return ())
          in
          clean rest
    in
    let* () = clean !cleanups in
    let _ = R.events () in
    let* live =
      R.all (S.Buckets.list ~project ~prefix:"gcloud-ocaml-check-" ())
    in
    let* soft =
      R.all
        (S.Buckets.list ~project ~prefix:"gcloud-ocaml-check-"
           ~soft_deleted:true ())
    in
    let names l = List.filter_map (fun (b : S.Bucket.t) -> b.name) l in
    pr "  buckets named gcloud-ocaml-check-*: %d live, %d soft-deleted%s"
      (List.length live) (List.length soft)
      (match names live @ names soft with
      | [] -> ""
      | l -> " (" ^ String.concat ", " l ^ ")");
    if List.mem bucket (names live @ names soft) then incr failures;
    pr "== %s: %s" R.name
      (if !failures = 0 then "all checks passed"
       else Printf.sprintf "%d FAILURES" !failures);
    return (if !failures = 0 then 0 else 1)
end
