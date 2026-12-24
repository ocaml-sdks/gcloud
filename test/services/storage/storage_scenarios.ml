(* Gcloud_storage against Fake_gcs, written once for the runners (the same
   scenarios, the same output): every operation, preconditions, retries
   by precondition, the rewrite loop, listings by pages with prefixes and
   versions, a resumable session resumed by another client from its
   description, checksum mismatches, signed URLs (key and signBlob). *)

module type RUNNER = sig
  type 'a io
  type client

  val client : ?base_url:string -> unit -> client
  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  module St : Gcloud_storage.S with type 'a io = 'a io and type client = client

  val stream : string list -> St.data
  (** Through the runner's own stream type, length unknown. *)

  val get_stream : client -> bucket:string -> name:string -> string option io
  (** Through the runner's own streaming download. *)

  val names : Gcloud_storage.entry St.stream -> string list io
  (** Through the runner's own listing stream, as {!entry_name}. *)
end

let pr fmt = Printf.printf (fmt ^^ "\n%!")
let kib = 1024
let project = "p"

let data ?(seed = 1) n =
  (* A linear congruential generator, not Random, whose sequence differs
     between OCaml 4.14 and 5. *)
  let x = ref seed in
  String.init n (fun _ ->
      x := ((!x * 1664525) + 1013904223) land 0xffffffff;
      Char.chr (!x lsr 24))

let crc s = Gcloud_media.Crc32c.(to_base64 (string s))

let describe = function
  | Gcloud_runtime.Error e when Gcloud_media.checksum_mismatch e ->
      "checksum mismatch"
  | Gcloud_runtime.Error (Gcloud_runtime.Api a) ->
      Printf.sprintf "HTTP %d (%s)" a.code a.message
  | Gcloud_runtime.Error
      (Gcloud_runtime.Other (Openapi_runner.Unexpected { status; body; _ }))
    when status >= 400 ->
      Printf.sprintf "HTTP %d (%s)" status body
  | Gcloud_runtime.Error e -> Format.asprintf "%a" Gcloud_runtime.pp_error e
  | Invalid_argument m -> "Invalid_argument: " ^ m
  | Failure m -> "Failure: " ^ m
  | e -> Printexc.to_string e

(* A request target with its query decoded: the backends do not encode
   the same characters (httpc sends the runner's [%3A], cohttp [:]). *)
let decode_query target =
  match String.index_opt target '?' with
  | None -> target
  | Some i ->
      let q = String.sub target i (String.length target - i) in
      let b = Buffer.create (String.length q) in
      let n = String.length q in
      let rec go j =
        if j < n then
          if q.[j] = '%' && j + 2 < n then (
            Buffer.add_char b
              (Char.chr (int_of_string ("0x" ^ String.sub q (j + 1) 2)));
            go (j + 3))
          else (
            Buffer.add_char b q.[j];
            go (j + 1))
      in
      go 0;
      String.sub target 0 i ^ Buffer.contents b

(* Requests as received, bodies by their length (JSON bodies whole). *)
let show server =
  List.iter
    (fun (r : Fake_gcs.request) ->
      let json =
        match List.assoc_opt "content-type" r.headers with
        | Some ct
          when String.starts_with ~prefix:"application/json" ct && r.body <> ""
          ->
            " " ^ r.body
        | _ -> Printf.sprintf " (%d bytes)" (String.length r.body)
      in
      pr "    %s %s%s" r.meth (decode_query r.target) json)
    (Fake_gcs.requests server);
  Fake_gcs.clear server

let count server =
  let n = List.length (Fake_gcs.requests server) in
  Fake_gcs.clear server;
  n

let show_obj (o : Gcloud_storage.obj) =
  pr
    "  %s/%s: gen %Ld meta %Ld, %Ld bytes, %s, crc32c %s, md5 %s, class %s, \
     updated %s%s%s%s"
    o.bucket o.name o.generation o.metageneration o.size
    (Option.value ~default:"-" o.content_type)
    (match o.crc32c with
    | Some c -> Gcloud_media.Crc32c.to_base64 c
    | None -> "-")
    (if o.md5 = None then "-" else "yes")
    (Option.value ~default:"-" o.storage_class)
    (Ptime.to_rfc3339 o.updated)
    (match o.cache_control with Some c -> ", cache " ^ c | None -> "")
    (match o.deleted with Some _ -> ", deleted" | None -> "")
    (match o.metadata with
    | [] -> ""
    | m ->
        ", metadata "
        ^ String.concat "," (List.map (fun (k, v) -> k ^ "=" ^ v) m))

let entry_name = function
  | Gcloud_storage.Object o -> Printf.sprintf "%s#%Ld" o.name o.generation
  | Prefix p -> p ^ "(prefix)"

let show_bucket (b : Gcloud_storage.bucket) =
  pr
    "  %s: %s %s, meta %Ld, versioning %b, uniform %b, soft delete %s, labels \
     %s"
    b.name b.location b.storage_class b.metageneration b.versioning
    b.uniform_access
    (match b.soft_delete_retention with
    | Some s -> Printf.sprintf "%gs" (Ptime.Span.to_float_s s)
    | None -> "-")
    (String.concat "," (List.map (fun (k, v) -> k ^ "=" ^ v) b.labels))

module Make (R : RUNNER) = struct
  module St = R.St

  let ( let* ) = R.bind
  let return = R.return
  let section s = pr "== %s" s

  let expect_error what f =
    R.catch
      (fun () ->
        let* _ = f () in
        pr "  %s: unexpected success" what;
        return ())
      (fun e ->
        pr "  %s: %s%s%s%s" what (describe e)
          (if Gcloud_storage.is_not_found e then " [not found]" else "")
          (if Gcloud_storage.is_precondition_failed e then
             " [precondition failed]"
           else "")
          (if Gcloud_storage.is_conflict e then " [conflict]" else "");
        return ())

  let opt what f = function
    | None -> pr "  %s: None" what
    | Some v -> pr "  %s: %s" what (f v)

  let buckets server c =
    section "buckets";
    let* b =
      St.Buckets.create ~project ~location:"EUROPE-WEST1"
        ~storage_class:"STANDARD" ~uniform_access:true
        ~soft_delete_retention:Ptime.Span.zero
        ~labels:[ ("team", "a"); ("env", "test") ]
        c "bk-1"
    in
    show server;
    show_bucket b;
    let* _ = St.Buckets.create ~project c "bk-2" in
    let* _ = St.Buckets.create ~project ~versioning:true c "bk-3" in
    let* _ = St.Buckets.create ~project:"other" c "bk-other" in
    Fake_gcs.clear server;
    let* () =
      expect_error "create bk-1 again" (fun () ->
          St.Buckets.create ~project c "bk-1")
    in
    let* b = St.Buckets.get c "bk-1" in
    opt "get bk-1" (fun (b : Gcloud_storage.bucket) -> b.name) b;
    let* b = St.Buckets.get c "bk-none" in
    opt "get bk-none" (fun (b : Gcloud_storage.bucket) -> b.name) b;
    let* e = St.Buckets.exists c "bk-2" in
    let* e' = St.Buckets.exists c "bk-none" in
    pr "  exists bk-2 %b, bk-none %b" e e';
    Fake_gcs.clear server;
    let* l =
      St.to_list (St.Buckets.list ~project ~prefix:"bk-" ~page_size:2 c)
    in
    pr "  list (pages of 2): %s"
      (String.concat " "
         (List.map (fun (b : Gcloud_storage.bucket) -> b.name) l));
    show server;
    let* b =
      St.Buckets.update
        ~labels:[ ("env", None); ("owner", Some "me") ]
        ~if_metageneration_match:1L c "bk-1"
    in
    show server;
    show_bucket b;
    let* () =
      expect_error "update, stale metageneration" (fun () ->
          St.Buckets.update ~versioning:true ~if_metageneration_match:1L c
            "bk-1")
    in
    return ()

  let objects server c =
    Fake_gcs.clear server;
    section "put, stat, get";
    let bucket = "bk-1" in
    let* o =
      St.Objects.put_string ~content_type:"text/plain" ~cache_control:"no-cache"
        ~metadata:[ ("k", "v"); ("a", "b") ]
        c ~bucket ~name:"dir/a.txt" "hello, world"
    in
    (match Fake_gcs.requests server with
    | [ r ] ->
        (* The metadata part of the multipart body. *)
        let a = String.index r.body '{' and b = String.rindex r.body '}' in
        pr "    %s %s (%s) %s" r.meth (decode_query r.target)
          (String.sub (List.assoc "content-type" r.headers) 0 17)
          (String.sub r.body a (b - a + 1))
    | _ -> pr "    unexpected requests");
    Fake_gcs.clear server;
    show_obj o;
    pr "  crc32c of the data: %s" (crc "hello, world");
    let* s = St.Objects.stat c ~bucket ~name:"dir/a.txt" in
    opt "stat" (fun (o : Gcloud_storage.obj) -> Int64.to_string o.size) s;
    let* s = St.Objects.stat c ~bucket ~name:"none" in
    opt "stat none" (fun (o : Gcloud_storage.obj) -> o.name) s;
    let* e = St.Objects.exists c ~bucket ~name:"dir/a.txt" in
    let* e' = St.Objects.exists c ~bucket ~name:"none" in
    pr "  exists %b %b" e e';
    let* s = St.Objects.get_string c ~bucket ~name:"dir/a.txt" in
    opt "get_string" (Printf.sprintf "%S") s;
    let* s =
      St.Objects.get_string ~range:(7L, Some 10L) c ~bucket ~name:"dir/a.txt"
    in
    opt "get_string 7-10" (Printf.sprintf "%S") s;
    let* s =
      St.Objects.get_string ~range:(7L, None) c ~bucket ~name:"dir/a.txt"
    in
    opt "get_string 7-" (Printf.sprintf "%S") s;
    let* s = St.Objects.get_string c ~bucket ~name:"none" in
    opt "get_string none" Fun.id s;
    let* s = St.Objects.get_string c ~bucket:"bk-none" ~name:"x" in
    opt "get_string in a missing bucket" Fun.id s;
    let b = Buffer.create 16 in
    let* m =
      St.Objects.get_to c ~bucket ~name:"dir/a.txt" (fun s ->
          Buffer.add_string b s;
          return ())
    in
    opt "get_to"
      (fun (m : Gcloud_media.media) ->
        Printf.sprintf "%S, generation %s" (Buffer.contents b)
          (Option.value ~default:"-" m.generation))
      m;
    let* s = R.get_stream c ~bucket ~name:"dir/a.txt" in
    opt "runner stream" (Printf.sprintf "%S") s;
    let* s = R.get_stream c ~bucket ~name:"none" in
    opt "runner stream none" Fun.id s;
    let* () =
      expect_error "get_string ~if_generation_match:1" (fun () ->
          St.Objects.get_string ~if_generation_match:1L c ~bucket
            ~name:"dir/a.txt")
    in
    Fake_gcs.clear server;
    section "preconditions on writes";
    let* () =
      expect_error "create only (exists)" (fun () ->
          St.Objects.put_string ~if_generation_match:0L c ~bucket
            ~name:"dir/a.txt" "x")
    in
    let* o =
      St.Objects.put_string ~if_generation_match:0L c ~bucket ~name:"new" "x"
    in
    pr "  create only (absent): gen %Ld" o.generation;
    let* o =
      St.Objects.put_string ~if_generation_match:o.generation c ~bucket
        ~name:"new" "y"
    in
    pr "  replace if generation: gen %Ld" o.generation;
    let* () =
      expect_error "replace if metageneration 2" (fun () ->
          St.Objects.put_string ~if_metageneration_match:2L c ~bucket
            ~name:"new" "z")
    in
    show server;
    section "checksums";
    let* () =
      expect_error "a wrong crc32c given" (fun () ->
          St.Objects.put
            ~crc32c:(Gcloud_media.Crc32c.string "other")
            c ~bucket ~name:"bad" (St.String "data"))
    in
    Fake_gcs.inject server Fake_gcs.Wrong_crc;
    let* () =
      expect_error "a wrong crc32c answered" (fun () ->
          St.Objects.put_string c ~bucket ~name:"bad2" "data")
    in
    Fake_gcs.inject server Fake_gcs.Corrupt;
    let* () =
      expect_error "a corrupt download" (fun () ->
          St.Objects.get_string c ~bucket ~name:"dir/a.txt")
    in
    Fake_gcs.clear server;
    section "streams";
    let d = data 600_000 in
    let progress = ref [] in
    let* o =
      St.Objects.put
        ~metadata:[ ("kind", "big") ]
        ~resumable_threshold:(256 * kib) ~chunk_size:(256 * kib)
        ~progress:(fun n -> progress := n :: !progress)
        c ~bucket ~name:"big"
        (R.stream (List.init 6 (fun i -> String.sub d (i * 100_000) 100_000)))
    in
    show server;
    pr "  progress: %s"
      (String.concat " " (List.rev_map Int64.to_string !progress));
    pr "  stored %b, crc32c %b"
      (Fake_gcs.object_data server ~bucket ~name:"big" = Some d)
      (Option.map Gcloud_media.Crc32c.to_base64 o.crc32c = Some (crc d));
    let* o =
      St.Objects.put c ~bucket ~name:"small-known"
        (St.Stream
           {
             read =
               (let l = ref [ "abc"; "def" ] in
                fun () ->
                  match !l with
                  | [] -> return None
                  | x :: r ->
                      l := r;
                      return (Some x));
             length = Some 6L;
           })
    in
    show server;
    pr "  small stream of known length: %Ld bytes" o.size;
    return ()

  let changes server c =
    let bucket = "bk-1" in
    section "update";
    let* o =
      St.Objects.update ~content_type:"text/markdown" ~cache_control:""
        ~metadata:[ ("a", None); ("n", Some "1") ]
        ~if_metageneration_match:1L c ~bucket ~name:"dir/a.txt" ()
    in
    show server;
    show_obj o;
    let* () =
      expect_error "update, stale metageneration" (fun () ->
          St.Objects.update ~content_type:"x/y" ~if_metageneration_match:1L c
            ~bucket ~name:"dir/a.txt" ())
    in
    Fake_gcs.clear server;
    section "copy, rewrite, compose";
    let* o =
      St.Objects.copy c ~src_bucket:bucket ~src_name:"dir/a.txt" ~bucket:"bk-2"
        ~name:"copy.txt" ()
    in
    show server;
    show_obj o;
    let* () =
      expect_error "copy of a missing object" (fun () ->
          St.Objects.copy c ~src_bucket:bucket ~src_name:"none" ~bucket
            ~name:"x" ())
    in
    let* () =
      expect_error "copy, the destination exists" (fun () ->
          St.Objects.copy ~if_generation_match:0L c ~src_bucket:bucket
            ~src_name:"dir/a.txt" ~bucket:"bk-2" ~name:"copy.txt" ())
    in
    Fake_gcs.clear server;
    let steps = ref [] in
    let* o =
      St.Objects.rewrite ~storage_class:"NEARLINE" ~max_bytes_per_call:262144L
        ~progress:(fun p ->
          steps :=
            Printf.sprintf "%Ld/%Ld (%s)" p.bytes_rewritten p.object_size
              p.token
            :: !steps)
        c ~src_bucket:bucket ~src_name:"big" ~bucket:"bk-2" ~name:"big-nearline"
        ()
    in
    show server;
    pr "  progress: %s" (String.concat ", " (List.rev !steps));
    show_obj o;
    pr "  same data %b"
      (Fake_gcs.object_data server ~bucket:"bk-2" ~name:"big-nearline"
      = Fake_gcs.object_data server ~bucket ~name:"big");
    (* Continued from a token, as by another process. *)
    let* o =
      St.Objects.rewrite ~max_bytes_per_call:262144L ~token:"rw:524288" c
        ~src_bucket:bucket ~src_name:"big" ~bucket:"bk-2" ~name:"big-2" ()
    in
    show server;
    pr "  from a token: %Ld bytes" o.size;
    let* _ = St.Objects.put_string c ~bucket ~name:"p1" "one," in
    let* _ = St.Objects.put_string c ~bucket ~name:"p2" "two," in
    let* p3 = St.Objects.put_string c ~bucket ~name:"p3" "three" in
    Fake_gcs.clear server;
    let* o =
      St.Objects.compose ~content_type:"text/plain" c ~bucket ~name:"composed"
        [ ("p1", None); ("p2", None); ("p3", Some p3.generation) ]
    in
    show server;
    show_obj o;
    let* s = St.Objects.get_string c ~bucket ~name:"composed" in
    opt "composed data" Fun.id s;
    let* () =
      expect_error "compose of 33" (fun () ->
          St.Objects.compose c ~bucket ~name:"x"
            (List.init 33 (fun _ -> ("p1", None))))
    in
    let* () =
      expect_error "compose of none" (fun () ->
          St.Objects.compose c ~bucket ~name:"x" [])
    in
    Fake_gcs.clear server;
    return ()

  let listings server c =
    let bucket = "bk-2" in
    section "listings";
    let* () =
      List.fold_left
        (fun acc n ->
          let* () = acc in
          let* _ = St.Objects.put_string c ~bucket ~name:n n in
          return ())
        (return ())
        [ "a.txt"; "dir/x"; "dir/y"; "dir/sub/z"; "e.txt"; "dir/" ]
    in
    Fake_gcs.clear server;
    let* l = R.names (St.Objects.list ~delimiter:"/" c ~bucket) in
    pr "  delimiter /: %s" (String.concat " " l);
    let* l = R.names (St.Objects.list ~delimiter:"/" ~page_size:2 c ~bucket) in
    pr "  delimiter /, pages of 2: %s" (String.concat " " l);
    show server;
    let* l =
      R.names (St.Objects.list ~prefix:"dir/" ~delimiter:"/" c ~bucket)
    in
    pr "  prefix dir/, delimiter /: %s" (String.concat " " l);
    let* l =
      R.names
        (St.Objects.list ~prefix:"dir/" ~delimiter:"/"
           ~include_trailing_delimiter:true c ~bucket)
    in
    pr "  the same, trailing delimiter: %s" (String.concat " " l);
    let* l = R.names (St.Objects.list ~prefix:"dir/" c ~bucket) in
    pr "  prefix dir/: %s" (String.concat " " l);
    let* l =
      R.names (St.Objects.list ~start_offset:"b" ~end_offset:"dir/y" c ~bucket)
    in
    pr "  from b to dir/y: %s" (String.concat " " l);
    let* n =
      St.fold (fun n _ -> return (n + 1)) 0 (St.Objects.list c ~bucket)
    in
    pr "  fold: %d" n;
    Fake_gcs.clear server;
    section "versions";
    let bucket = "bk-3" in
    let* v1 = St.Objects.put_string c ~bucket ~name:"v" "first" in
    let* _ = St.Objects.put_string c ~bucket ~name:"v" "second" in
    let* () = St.Objects.delete c ~bucket ~name:"v" in
    let* _ = St.Objects.put_string c ~bucket ~name:"w" "w" in
    let* l = R.names (St.Objects.list ~versions:true c ~bucket) in
    pr "  versions: %s" (String.concat " " l);
    let* l = R.names (St.Objects.list c ~bucket) in
    pr "  live: %s" (String.concat " " l);
    let* s =
      St.Objects.get_string ~generation:v1.generation c ~bucket ~name:"v"
    in
    opt "first version" Fun.id s;
    let* vs =
      St.to_list (St.Objects.list ~versions:true ~prefix:"v" c ~bucket)
    in
    List.iter
      (function Gcloud_storage.Object o -> show_obj o | Prefix _ -> ())
      vs;
    let* () = St.Objects.delete ~generation:v1.generation c ~bucket ~name:"v" in
    let* l = R.names (St.Objects.list ~versions:true c ~bucket) in
    pr "  after deleting the first version: %s" (String.concat " " l);
    Fake_gcs.clear server;
    return ()

  let deletes_and_retries server c =
    let bucket = "bk-1" in
    section "delete";
    let* o = St.Objects.stat c ~bucket ~name:"new" in
    let o = Option.get o in
    let* () =
      expect_error "delete, wrong generation" (fun () ->
          St.Objects.delete
            ~if_generation_match:(Int64.add o.generation 1L)
            c ~bucket ~name:"new")
    in
    let* () =
      St.Objects.delete ~if_generation_match:o.generation c ~bucket ~name:"new"
    in
    let* e = St.Objects.exists c ~bucket ~name:"new" in
    pr "  deleted: exists %b" e;
    let* () =
      expect_error "delete again" (fun () ->
          St.Objects.delete c ~bucket ~name:"new")
    in
    Fake_gcs.clear server;
    section "retries follow preconditions";
    let* o = St.Objects.put_string c ~bucket ~name:"r" "r" in
    Fake_gcs.clear server;
    Fake_gcs.inject server (Fake_gcs.Api_fail 503);
    let* () =
      expect_error "delete, 503, no precondition" (fun () ->
          St.Objects.delete c ~bucket ~name:"r")
    in
    pr "    requests: %d" (count server);
    Fake_gcs.inject server (Fake_gcs.Api_fail 503);
    let* () = St.Objects.delete ~generation:o.generation c ~bucket ~name:"r" in
    pr "  delete, 503, with generation: deleted, requests: %d" (count server);
    let* o = St.Objects.put_string c ~bucket ~name:"r" "r" in
    Fake_gcs.clear server;
    Fake_gcs.inject server (Fake_gcs.Api_fail 503);
    let* () =
      expect_error "update, 503, no precondition" (fun () ->
          St.Objects.update ~content_type:"a/b" c ~bucket ~name:"r" ())
    in
    pr "    requests: %d" (count server);
    Fake_gcs.inject server (Fake_gcs.Api_fail 503);
    let* _ =
      St.Objects.update ~content_type:"a/b"
        ~if_metageneration_match:o.metageneration c ~bucket ~name:"r" ()
    in
    pr "  update, 503, with metageneration: done, requests: %d" (count server);
    Fake_gcs.inject server (Fake_gcs.Api_fail 503);
    let* () =
      expect_error "copy, 503, no precondition" (fun () ->
          St.Objects.copy c ~src_bucket:bucket ~src_name:"r" ~bucket ~name:"r2"
            ())
    in
    pr "    requests: %d" (count server);
    Fake_gcs.inject server (Fake_gcs.Api_fail 503);
    let* _ =
      St.Objects.copy ~if_generation_match:0L c ~src_bucket:bucket ~src_name:"r"
        ~bucket ~name:"r2" ()
    in
    pr "  copy, 503, if_generation_match 0: done, requests: %d" (count server);
    Fake_gcs.inject server (Fake_gcs.Api_fail 503);
    let* _ = St.Buckets.get c bucket in
    pr "  bucket get, 503: done, requests: %d" (count server);
    Fake_gcs.inject server (Fake_gcs.Api_fail 503);
    let* _ = St.Buckets.create ~project c "bk-4" in
    pr "  bucket create, 503: done, requests: %d" (count server);
    section "bucket delete";
    let* () =
      expect_error "delete bk-3 (not empty)" (fun () ->
          St.Buckets.delete c "bk-3")
    in
    let* () = St.Buckets.delete ~contents:true c "bk-3" in
    let* () = St.Buckets.delete c "bk-4" in
    let* e = St.Buckets.exists c "bk-3" in
    pr "  deleted with its contents: exists %b" e;
    let* () =
      expect_error "delete again" (fun () -> St.Buckets.delete c "bk-3")
    in
    Fake_gcs.clear server;
    return ()

  let sessions server =
    section "resumable sessions";
    let bucket = "bk-1" in
    let d = data ~seed:3 (600 * kib) in
    let c1 = R.client ~base_url:(Fake_gcs.base_url server) () in
    let* s =
      St.Uploads.start ~content_type:"application/x-test"
        ~metadata:[ ("m", "1") ]
        ~crc32c:(Gcloud_media.Crc32c.string d)
        ~length:(Int64.of_int (String.length d))
        c1 ~bucket ~name:"session" ()
    in
    (* The first process sends a chunk, then its source fails. *)
    let pieces =
      ref (List.init 10 (fun i -> String.sub d (i * 60 * kib) (60 * kib)))
    in
    let read () =
      match !pieces with
      | _ when List.length !pieces = 5 -> failwith "the source broke"
      | [] -> return None
      | x :: r ->
          pieces := r;
          return (Some x)
    in
    let* () =
      expect_error "first process" (fun () ->
          St.Uploads.send ~chunk_size:(256 * kib) c1 s
            (St.Stream { read; length = None }))
    in
    let saved = St.Uploads.to_string s in
    pr "  description saved (%s)"
      (if String.length saved > 0 && saved.[0] = '{' then "JSON" else "?");
    show server;
    (* Another client, as another process would. *)
    let c2 = R.client ~base_url:(Fake_gcs.base_url server) () in
    let s2 = Result.get_ok (St.Uploads.of_string saved) in
    let* st = St.Uploads.status c2 s2 in
    (match st with
    | Committed n -> pr "  status: committed %Ld" n
    | Done _ -> pr "  status: done");
    let* o =
      St.Uploads.resume ~chunk_size:(256 * kib)
        ~progress:(fun n -> pr "  progress %Ld" n)
        c2 s2
        (fun n ->
          return
            (St.String
               (String.sub d (Int64.to_int n)
                  (String.length d - Int64.to_int n))))
    in
    show server;
    show_obj o;
    pr "  stored %b"
      (Fake_gcs.object_data server ~bucket ~name:"session" = Some d);
    let* st = St.Uploads.status c2 s2 in
    (match st with
    | Committed n -> pr "  status after: committed %Ld" n
    | Done o -> pr "  status after: done, gen %Ld" o.generation);
    (* A session expecting another CRC32C. *)
    let* s =
      St.Uploads.start
        ~crc32c:(Gcloud_media.Crc32c.string "other")
        c1 ~bucket ~name:"session-bad" ()
    in
    let s = Result.get_ok (St.Uploads.of_string (St.Uploads.to_string s)) in
    let* () =
      expect_error "resumed, wrong crc32c expected" (fun () ->
          St.Uploads.send ~offset:0L c2 s (St.String "data"))
    in
    let* s = St.Uploads.start c1 ~bucket ~name:"cancelled" () in
    let* () = St.Uploads.cancel c1 s in
    let* () = expect_error "after cancel" (fun () -> St.Uploads.status c1 s) in
    pr "  of_string garbage: %s"
      (match St.Uploads.of_string "{}" with
      | Ok _ -> "Ok"
      | Error e -> "Error: " ^ e);
    Fake_gcs.clear server;
    return ()

  let signing server c =
    section "signed URLs";
    let key =
      In_channel.with_open_bin "test_service_account.not-a-test.json"
        In_channel.input_all
    in
    let signer =
      Result.get_ok
        (St.key_signer ~signer_of_pem:Gcloud_auth_service_account.signer key)
    in
    let now =
      Ptime.of_date_time ((2026, 12, 3), ((10, 0, 0), 0)) |> Option.get
    in
    let* u =
      St.signed_url ~now ~expires:600 c signer ~bucket:"bk-1"
        ~name:"dir/a b.txt" ()
    in
    pr "  key: %s" u;
    let* u =
      St.signed_url ~meth:`PUT
        ~headers:[ ("Content-Type", "text/plain") ]
        ~now c signer ~bucket:"bk-1" ~name:"up.txt" ()
    in
    pr "  key, PUT: %s" u;
    pr "  key_signer of a user's file: %s"
      (match
         St.key_signer ~signer_of_pem:Gcloud_auth_service_account.signer
           {|{"type":"authorized_user","client_id":"i","client_secret":"s","refresh_token":"r"}|}
       with
      | Ok _ -> "Ok"
      | Error e -> "Error: " ^ e);
    let iam = St.iam_signer c ~email:"signer@p.iam.gserviceaccount.com" in
    let* u = St.signed_url ~now c iam ~bucket:"bk-1" ~name:"x" () in
    let p =
      Gcloud_storage.Signed_url.prepare
        ~email:"signer@p.iam.gserviceaccount.com" ~now ~expires:900
        ~bucket:"bk-1" ~name:"x" ()
    in
    let want =
      Gcloud_storage.Signed_url.finish p
        ~signature:
          (Digest.string (Gcloud_runtime.base64_encode p.string_to_sign))
    in
    pr "  signBlob: %b" (u = want);
    show server;
    let* () =
      expect_error "expires too long" (fun () ->
          St.signed_url ~expires:604801 c signer ~bucket:"b" ~name:"x" ())
    in
    return ()

  (* Reserved characters in a name and a prefix, through paths (objects)
     and queries (uploads' name, listings' prefix). *)
  let odd_names server c =
    section "reserved characters";
    let bucket = "bk-1" in
    let name = "odd/a+b c&d#e%f?g=\xc3\xa9.txt" in
    let* o = St.Objects.put_string c ~bucket ~name "odd" in
    pr "  put: %S" o.name;
    let* o =
      St.Objects.put_string c ~bucket ~name:"odd/plain+big"
        (String.make 300_000 'x')
    in
    pr "  put (resumable): %S" o.name;
    let* s = St.Objects.stat c ~bucket ~name in
    opt "stat" (fun (o : Gcloud_storage.obj) -> Printf.sprintf "%S" o.name) s;
    let* s = St.Objects.get_string c ~bucket ~name in
    opt "get_string" Fun.id s;
    let* l = R.names (St.Objects.list ~prefix:"odd/a+b c&" c ~bucket) in
    pr "  list, prefix \"odd/a+b c&\": %s"
      (String.concat " " (List.map (Printf.sprintf "%S") l));
    let* l =
      R.names (St.Objects.list ~prefix:"odd/" ~delimiter:"+" c ~bucket)
    in
    pr "  list, prefix odd/, delimiter +: %s"
      (String.concat " " (List.map (Printf.sprintf "%S") l));
    let* () = St.Objects.delete c ~bucket ~name in
    let* () = St.Objects.delete c ~bucket ~name:"odd/plain+big" in
    let* e = St.Objects.exists c ~bucket ~name in
    pr "  deleted: exists %b" e;
    Fake_gcs.clear server;
    return ()

  let requester_pays server c =
    section "requester pays";
    let* _ =
      St.Objects.stat ~user_project:"payer" c ~bucket:"bk-1" ~name:"dir/a.txt"
    in
    let* _ =
      St.Objects.get_string ~user_project:"payer" c ~bucket:"bk-1"
        ~name:"dir/a.txt"
    in
    let* _ =
      St.to_list
        (St.Objects.list ~user_project:"payer" ~prefix:"dir/" c ~bucket:"bk-1")
    in
    show server;
    return ()

  let main server =
    let c = R.client ~base_url:(Fake_gcs.base_url server) () in
    let* () = buckets server c in
    let* () = objects server c in
    let* () = changes server c in
    let* () = listings server c in
    let* () = deletes_and_retries server c in
    let* () = sessions server in
    let* () = odd_names server c in
    let* () = requester_pays server c in
    signing server c
end
