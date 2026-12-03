(* The storage service layer against Cloud Storage, once for every runner:
   a bucket (soft delete off, versioning on) created, read, listed and
   updated; objects of a few KiB and one of 3 MiB written (strings,
   streams, resumable), read whole, by range and as the runner's stream;
   preconditions (412), checksums refused by the server, metadata updated,
   a copy, a rewrite to another storage class in several calls, a
   composition, listings with a delimiter, pages and versions; a
   resumable session interrupted and resumed by a second client from its
   description. Everything is deleted at the end, on failure too (with the
   generated operations if the layer's own deletion fails), then the
   project's gcloud-ocaml-check-* buckets are listed, live and
   soft-deleted. Session URIs and their descriptions are never printed. *)

module G = Gcloud_runtime
module V1 = Gcloud_storage_v1

module type RUNNER = sig
  type 'a io
  type client

  val name : string

  val client : unit -> client io
  (** A new client with application default credentials, logging into
      {!events}. *)

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  module St : Gcloud_storage.S with type 'a io = 'a io and type client = client

  val run : client -> 'a G.op -> 'a io
  val all : client -> ('r, 'i) G.Page.t G.op -> 'i list io

  val stream : string list -> St.data
  (** Through the runner's stream type, length unknown. *)

  val get_stream : client -> bucket:string -> name:string -> string option io
  (** Through the runner's streaming download. *)

  val names : Gcloud_storage.entry St.stream -> string list io
  (** Through the runner's listing stream. *)

  val events : unit -> Openapi_runtime.Log.event list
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

let crc s = Gcloud_media.Crc32c.(to_base64 (string s))

let describe = function
  | G.Error e when Gcloud_media.checksum_mismatch e -> "checksum mismatch"
  | G.Error (G.Api a) -> Printf.sprintf "HTTP %d (%s)" a.code a.message
  | G.Error (G.Other (Openapi_runtime.Unexpected { status; body; _ }))
    when status >= 400 ->
      Printf.sprintf "HTTP %d (%s)" status (String.trim body)
  | G.Error e -> Format.asprintf "%a" G.pp_error e
  | e -> Printexc.to_string e

let entry_name = function
  | Gcloud_storage.Object o ->
      Printf.sprintf "%s#%d" o.name
        (Int64.to_int (Int64.rem o.generation 1000L))
  | Prefix p -> p ^ "(prefix)"

module Make (R : RUNNER) = struct
  module St = R.St

  let ( let* ) = R.bind
  let return = R.return
  let project = project ()
  let () = Random.self_init ()

  let bucket =
    Printf.sprintf "gcloud-ocaml-check-svc-st-%s-%08x" R.name
      (Random.bits () land 0xffffffff)

  let pr fmt = Printf.printf (fmt ^^ "\n%!")
  let failures = ref 0

  let ok what b =
    if not b then incr failures;
    pr "  %s: %s" what (if b then "ok" else "FAILED")

  let step what f =
    R.catch f (fun e ->
        incr failures;
        pr "  %s: FAILED: %s" what (describe e);
        return ())

  let expect what pred f =
    R.catch
      (fun () ->
        let* _ = f () in
        incr failures;
        pr "  %s: unexpected success" what;
        return ())
      (fun e ->
        ok (Printf.sprintf "%s: %s" what (describe e)) (pred e);
        return ())

  (* Requests logged since the last call: how many, and their method and
     path (no query: it may hold an upload_id). *)
  let requests () =
    List.filter_map
      (function
        | Openapi_runtime.Log.Request { meth; url; _ } ->
            let path =
              match String.index_opt url '?' with
              | Some i -> String.sub url 0 i
              | None -> url
            in
            let path =
              match String.split_on_char '/' path with
              | _ :: _ :: _host :: rest -> "/" ^ String.concat "/" rest
              | _ -> path
            in
            Some (meth ^ " " ^ path)
        | _ -> None)
      (List.rev (R.events ()))

  let section s =
    ignore (R.events ());
    pr "== %s" s

  let show_obj (o : Gcloud_storage.obj) =
    pr
      "  %s: %Ld bytes, %s, crc32c %s, md5 %s, class %s, meta %Ld, updated %s%s"
      o.name o.size
      (Option.value ~default:"-" o.content_type)
      (match o.crc32c with
      | Some c -> Gcloud_media.Crc32c.to_base64 c
      | None -> "-")
      (if o.md5 = None then "none" else "present")
      (Option.value ~default:"-" o.storage_class)
      o.metageneration
      (if Ptime.is_later o.updated ~than:(Ptime.v (20_000, 0L)) then "recent"
       else "OLD?")
      (match o.metadata with
      | [] -> ""
      | m ->
          ", metadata "
          ^ String.concat "," (List.map (fun (k, v) -> k ^ "=" ^ v) m))

  let small = data ~seed:1 (3 * kib)
  let big = data ~seed:2 ((3 * 1024 * kib) + 12345)
  let session_data = data ~seed:3 (768 * kib)

  let buckets c =
    section "buckets";
    let* b =
      St.Buckets.create ~project ~location:"US-EAST1" ~storage_class:"STANDARD"
        ~uniform_access:true ~soft_delete_retention:Ptime.Span.zero
        ~versioning:true
        ~labels:[ ("purpose", "gcloud-ocaml-check"); ("env", "test") ]
        c bucket
    in
    pr
      "  created %s: %s %s, uniform %b, versioning %b, soft delete %s, labels \
       %s"
      (if b.name = bucket then "(the name asked)" else b.name)
      b.location b.storage_class b.uniform_access b.versioning
      (match b.soft_delete_retention with
      | Some s -> Printf.sprintf "%gs" (Ptime.Span.to_float_s s)
      | None -> "none")
      (String.concat "," (List.map (fun (k, v) -> k ^ "=" ^ v) b.labels));
    ok "soft delete off" (b.soft_delete_retention = Some Ptime.Span.zero);
    let* g = St.Buckets.get c bucket in
    ok "get"
      (Option.map (fun (b : Gcloud_storage.bucket) -> b.name) g = Some bucket);
    let* e = St.Buckets.exists c bucket in
    let* e' = St.Buckets.exists c (bucket ^ "-none") in
    ok "exists, and not for another name" (e && not e');
    let* l =
      St.to_list
        (St.Buckets.list ~project ~prefix:"gcloud-ocaml-check-svc-st-" c)
    in
    ok "listed"
      (List.exists (fun (b : Gcloud_storage.bucket) -> b.name = bucket) l);
    let* b =
      St.Buckets.update
        ~labels:[ ("env", None); ("checked", Some "yes") ]
        ~if_metageneration_match:b.metageneration c bucket
    in
    pr "  labels after update: %s, metageneration %Ld"
      (String.concat "," (List.map (fun (k, v) -> k ^ "=" ^ v) b.labels))
      b.metageneration;
    ok "labels updated"
      (b.labels = [ ("checked", "yes"); ("purpose", "gcloud-ocaml-check") ]);
    expect "update, stale metageneration" Gcloud_storage.is_precondition_failed
      (fun () ->
        St.Buckets.update
          ~labels:[ ("x", Some "y") ]
          ~if_metageneration_match:1L c bucket)

  let objects c =
    section "objects: put, stat, get";
    let* o =
      St.Objects.put_string ~content_type:"application/x-check"
        ~cache_control:"no-store"
        ~metadata:[ ("k", "v"); ("a", "b") ]
        c ~bucket ~name:"dir/a.bin" small
    in
    show_obj o;
    pr "    %s" (String.concat ", " (requests ()));
    ok "size, crc32c"
      (o.size = 3072L
      && Option.map Gcloud_media.Crc32c.to_base64 o.crc32c = Some (crc small));
    let* s = St.Objects.stat c ~bucket ~name:"dir/a.bin" in
    ok "stat"
      (Option.map (fun (s : Gcloud_storage.obj) -> s.generation) s
      = Some o.generation);
    let* s = St.Objects.get_string c ~bucket ~name:"dir/a.bin" in
    ok "get_string" (s = Some small);
    let* s =
      St.Objects.get_string ~range:(1000L, Some 1999L) c ~bucket
        ~name:"dir/a.bin"
    in
    ok "get_string 1000-1999" (s = Some (String.sub small 1000 1000));
    let* s = R.get_stream c ~bucket ~name:"dir/a.bin" in
    ok "runner stream" (s = Some small);
    let* s = St.Objects.stat c ~bucket ~name:"none" in
    ok "stat of a missing object: None" (s = None);
    let* s = St.Objects.get_string c ~bucket ~name:"none" in
    ok "get_string of a missing object: None" (s = None);
    let* e = St.Objects.exists c ~bucket ~name:"none" in
    ok "exists of a missing object: false" (not e);
    (* What Storage answers for a missing bucket and a missing object. *)
    let* () =
      R.catch
        (fun () ->
          let* _ =
            R.run c (V1.Objects.get ~bucket:(bucket ^ "-none") ~object_:"x" ())
          in
          return ())
        (fun e ->
          pr "  objects.get in a missing bucket: %s" (describe e);
          return ())
    in
    let* () =
      R.catch
        (fun () ->
          let* _ = R.run c (V1.Objects.get ~bucket ~object_:"none" ()) in
          return ())
        (fun e ->
          pr "  objects.get of a missing object: %s" (describe e);
          return ())
    in
    let* () =
      R.catch
        (fun () ->
          let* _ =
            St.Objects.get_to c ~bucket:(bucket ^ "-none") ~name:"x" (fun _ ->
                return ())
          in
          pr "  get_to in a missing bucket: None";
          return ())
        (fun e ->
          pr "  get_to in a missing bucket: %s" (describe e);
          return ())
    in
    section "preconditions";
    let* () =
      expect "create only, the object exists"
        Gcloud_storage.is_precondition_failed (fun () ->
          St.Objects.put_string ~if_generation_match:0L c ~bucket
            ~name:"dir/a.bin" "x")
    in
    let* n =
      St.Objects.put_string ~if_generation_match:0L c ~bucket ~name:"only-once"
        "1"
    in
    ok "create only, absent" (n.size = 1L);
    let* () =
      expect "metageneration 7" Gcloud_storage.is_precondition_failed (fun () ->
          St.Objects.put_string ~if_metageneration_match:7L c ~bucket
            ~name:"only-once" "2")
    in
    let* () =
      expect "read if generation + 1" Gcloud_storage.is_precondition_failed
        (fun () ->
          St.Objects.get_string ~if_generation_match:(Int64.succ n.generation) c
            ~bucket ~name:"only-once")
    in
    let* () =
      expect "delete if generation + 1" Gcloud_storage.is_precondition_failed
        (fun () ->
          St.Objects.delete ~if_generation_match:(Int64.succ n.generation) c
            ~bucket ~name:"only-once")
    in
    let* () =
      St.Objects.delete ~if_generation_match:n.generation c ~bucket
        ~name:"only-once"
    in
    let* e = St.Objects.exists c ~bucket ~name:"only-once" in
    ok "deleted with its generation" (not e);
    section "checksums";
    let* () =
      expect "a wrong crc32c given (one request)"
        (fun e -> Gcloud_storage.status e = Some 400)
        (fun () ->
          St.Objects.put
            ~crc32c:(Gcloud_media.Crc32c.string "other")
            c ~bucket ~name:"bad-crc" (St.String "some data"))
    in
    let* e = St.Objects.exists c ~bucket ~name:"bad-crc" in
    ok "nothing stored" (not e);
    let* () =
      R.catch
        (fun () ->
          let* s =
            St.Uploads.start
              ~crc32c:(Gcloud_media.Crc32c.string "other")
              c ~bucket ~name:"bad-crc-session" ()
          in
          let* _ = St.Uploads.send c s (St.String "some data") in
          incr failures;
          pr "  a wrong crc32c given (session): unexpected success";
          return ())
        (fun e ->
          ok
            ("a wrong crc32c given (session): " ^ describe e)
            (Gcloud_storage.status e = Some 400);
          return ())
    in
    let* e = St.Objects.exists c ~bucket ~name:"bad-crc-session" in
    ok "nothing stored" (not e);
    section "3 MiB, streamed";
    let pieces =
      List.init 13 (fun i ->
          String.sub big
            (i * 256 * kib)
            (min (256 * kib) (String.length big - (i * 256 * kib))))
    in
    let progress = ref [] in
    let* o =
      St.Objects.put ~content_type:"application/x-big"
        ~metadata:[ ("size", "big") ]
        ~chunk_size:(1024 * kib)
        ~progress:(fun n -> progress := n :: !progress)
        c ~bucket ~name:"big.bin" (R.stream pieces)
    in
    show_obj o;
    pr "    %d requests: %s" (List.length (requests ())) "start, then chunks";
    pr "  progress: %s"
      (String.concat " " (List.rev_map Int64.to_string !progress));
    ok "size, crc32c"
      (o.size = Int64.of_int (String.length big)
      && Option.map Gcloud_media.Crc32c.to_base64 o.crc32c = Some (crc big));
    let* s = St.Objects.get_string c ~bucket ~name:"big.bin" in
    ok "read whole" (s = Some big);
    let* s =
      St.Objects.get_string ~range:(3_000_000L, None) c ~bucket ~name:"big.bin"
    in
    ok "range 3000000-"
      (s = Some (String.sub big 3_000_000 (String.length big - 3_000_000)));
    let* s = R.get_stream c ~bucket ~name:"big.bin" in
    ok "runner stream" (s = Some big);
    return ()

  let changes c =
    section "update";
    let* o =
      St.Objects.update ~cache_control:"no-cache" ~if_metageneration_match:1L c
        ~bucket ~name:"dir/a.bin" ()
    in
    ok "cache control set" (o.cache_control = Some "no-cache");
    (* Removals: sent as null (Gcloud_runtime.with_nulls). *)
    let* o =
      St.Objects.update ~content_type:"text/plain" ~cache_control:""
        ~metadata:[ ("a", None); ("n", Some "1") ]
        ~if_metageneration_match:2L c ~bucket ~name:"dir/a.bin" ()
    in
    show_obj o;
    ok "updated, cache control and a metadata entry removed"
      (o.content_type = Some "text/plain"
      && o.cache_control = None
      && o.metadata = [ ("k", "v"); ("n", "1") ]
      && o.metageneration = 3L);
    let* () =
      expect "update, stale metageneration"
        Gcloud_storage.is_precondition_failed (fun () ->
          St.Objects.update ~content_type:"x/y" ~if_metageneration_match:1L c
            ~bucket ~name:"dir/a.bin" ())
    in
    section "copy, rewrite, compose";
    let* o =
      St.Objects.copy ~if_generation_match:0L c ~src_bucket:bucket
        ~src_name:"dir/a.bin" ~bucket ~name:"copy.bin" ()
    in
    ok "copy (metadata kept)"
      (o.size = 3072L
      && o.metadata = [ ("k", "v"); ("n", "1") ]
      && o.content_type = Some "text/plain");
    let calls = ref 0 in
    let* o =
      St.Objects.rewrite ~storage_class:"NEARLINE" ~max_bytes_per_call:1048576L
        ~if_generation_match:0L
        ~progress:(fun p ->
          incr calls;
          pr "  rewrite: %Ld of %Ld bytes" p.bytes_rewritten p.object_size)
        c ~src_bucket:bucket ~src_name:"big.bin" ~bucket
        ~name:"big-nearline.bin" ()
    in
    show_obj o;
    pr "    requests: %s" (String.concat ", " (requests ()));
    ok (Printf.sprintf "rewrite in %d calls" (!calls + 1)) (!calls >= 1);
    ok "class NEARLINE, crc32c"
      (o.storage_class = Some "NEARLINE"
      && Option.map Gcloud_media.Crc32c.to_base64 o.crc32c = Some (crc big));
    ok "content type and metadata kept (sent from the source's)"
      (o.content_type = Some "application/x-big"
      && o.metadata = [ ("size", "big") ]);
    let* parts =
      List.fold_left
        (fun acc (n, d) ->
          let* l = acc in
          let* o = St.Objects.put_string c ~bucket ~name:n d in
          return ((n, Some o.generation) :: l))
        (return [])
        [ ("p1", "one,"); ("p2", "two,"); ("p3", "three") ]
    in
    let* o =
      St.Objects.compose ~content_type:"text/plain" ~if_generation_match:0L c
        ~bucket ~name:"composed.txt" (List.rev parts)
    in
    show_obj o;
    pr "  component count: %s"
      (match o.raw.component_count with
      | Some n -> string_of_int n
      | None -> "-");
    let* s = St.Objects.get_string c ~bucket ~name:"composed.txt" in
    ok "composed" (s = Some "one,two,three" && o.md5 = None);
    return ()

  let listings c =
    section "listings";
    let* () =
      List.fold_left
        (fun acc n ->
          let* () = acc in
          let* _ = St.Objects.put_string c ~bucket ~name:n n in
          return ())
        (return ())
        [ "dir/x"; "dir/y"; "dir/sub/z" ]
    in
    let* l = R.names (St.Objects.list ~delimiter:"/" c ~bucket) in
    pr "  delimiter /: %s" (String.concat " " l);
    ignore (R.events ());
    let* l' = R.names (St.Objects.list ~delimiter:"/" ~page_size:2 c ~bucket) in
    pr "  pages of 2: %d requests" (List.length (requests ()));
    ok "same entries by pages" (l = l');
    let* l =
      R.names (St.Objects.list ~prefix:"dir/" ~delimiter:"/" c ~bucket)
    in
    pr "  prefix dir/, delimiter /: %s" (String.concat " " l);
    ok "prefix dir/"
      (List.map (fun s -> List.hd (String.split_on_char '#' s)) l
      = [ "dir/a.bin"; "dir/sub/(prefix)"; "dir/x"; "dir/y" ]);
    section "versions";
    let* v1 = St.Objects.put_string c ~bucket ~name:"v" "first" in
    let* _ = St.Objects.put_string c ~bucket ~name:"v" "second" in
    let* () = St.Objects.delete c ~bucket ~name:"v" in
    let* vs =
      St.to_list (St.Objects.list ~versions:true ~prefix:"v" c ~bucket)
    in
    List.iter
      (function
        | Gcloud_storage.Object o ->
            pr "  version: %Ld bytes, deleted %b" o.size (o.deleted <> None)
        | Prefix _ -> ())
      vs;
    let* live = St.to_list (St.Objects.list ~prefix:"v" c ~bucket) in
    ok "two noncurrent versions, none live" (List.length vs = 2 && live = []);
    let* s =
      St.Objects.get_string ~generation:v1.generation c ~bucket ~name:"v"
    in
    ok "read the first version" (s = Some "first");
    let* () = St.Objects.delete ~generation:v1.generation c ~bucket ~name:"v" in
    let* vs =
      St.to_list (St.Objects.list ~versions:true ~prefix:"v" c ~bucket)
    in
    ok "first version deleted by its generation" (List.length vs = 1);
    let* l =
      R.names
        (St.Objects.list ~start_offset:"dir/" ~end_offset:"dir/y" c ~bucket)
    in
    pr "  from dir/ to dir/y (excluded): %s"
      (String.concat " "
         (List.map (fun s -> List.hd (String.split_on_char '#' s)) l));
    ok "offsets"
      (List.map (fun s -> List.hd (String.split_on_char '#' s)) l
      = [ "dir/a.bin"; "dir/sub/z"; "dir/x" ]);
    section "reserved characters";
    let name = "odd/a+b c&d#e%f?g=\xc3\xa9.txt" in
    let* o = St.Objects.put_string c ~bucket ~name "odd" in
    ok "put" (o.name = name);
    let* o = St.Objects.put_string c ~bucket ~name:"odd/plain+big" "x" in
    ok "put plain+big" (o.name = "odd/plain+big");
    let* st = St.Objects.stat c ~bucket ~name in
    ok "stat"
      (Option.map (fun (o : Gcloud_storage.obj) -> o.name) st = Some name);
    let* s = St.Objects.get_string c ~bucket ~name in
    ok "get_string" (s = Some "odd");
    let* l = St.to_list (St.Objects.list ~prefix:"odd/a+b c&" c ~bucket) in
    ok "list, prefix \"odd/a+b c&\""
      (List.map (function Gcloud_storage.Object o -> o.name | Prefix p -> p) l
      = [ name ]);
    let* l =
      St.to_list (St.Objects.list ~prefix:"odd/" ~delimiter:"+" c ~bucket)
    in
    pr "  list, prefix odd/, delimiter +: %s"
      (String.concat " "
         (List.map
            (function
              | Gcloud_storage.Object o -> o.name | Prefix p -> p ^ "(prefix)")
            l));
    ok "delimiter +"
      (List.map (function Gcloud_storage.Object o -> o.name | Prefix p -> p) l
      = [ "odd/a+"; "odd/plain+" ]);
    let* () = St.Objects.delete c ~bucket ~name in
    let* e = St.Objects.exists c ~bucket ~name in
    ok "deleted" (not e);
    return ()

  let other_buckets c =
    section "bucket settings, a plain bucket deletion";
    let* b =
      St.Buckets.update ~versioning:false ~soft_delete_retention:Ptime.Span.zero
        c bucket
    in
    ok "versioning off, soft delete still 0"
      ((not b.versioning) && b.soft_delete_retention = Some Ptime.Span.zero);
    let* b = St.Buckets.update ~versioning:true c bucket in
    ok "versioning on again" b.versioning;
    let empty = bucket ^ "-e" in
    let* _ =
      St.Buckets.create ~project ~location:"US-EAST1"
        ~soft_delete_retention:Ptime.Span.zero c empty
    in
    let* () = St.Buckets.delete c empty in
    let* e = St.Buckets.exists c empty in
    ok "an empty bucket, deleted" (not e);
    return ()

  let sessions () =
    section "a resumable session, resumed by another client";
    let* c1 = R.client () in
    let* s =
      St.Uploads.start ~content_type:"application/x-session"
        ~crc32c:(Gcloud_media.Crc32c.string session_data)
        ~length:(Int64.of_int (String.length session_data))
        c1 ~bucket ~name:"session.bin" ()
    in
    let pieces =
      ref
        (List.init 12 (fun i ->
             String.sub session_data (i * 64 * kib) (64 * kib)))
    in
    let read () =
      match !pieces with
      | _ when List.length !pieces = 7 ->
          failwith "the source broke (on purpose)"
      | [] -> return None
      | x :: r ->
          pieces := r;
          return (Some x)
    in
    let* () =
      R.catch
        (fun () ->
          let* _ =
            St.Uploads.send ~chunk_size:(256 * kib) c1 s
              (St.Stream { read; length = None })
          in
          incr failures;
          pr "  first client: unexpected success";
          return ())
        (fun e ->
          pr "  first client: %s" (describe e);
          return ())
    in
    let saved = St.Uploads.to_string s in
    let* c2 = R.client () in
    match St.Uploads.of_string saved with
    | Error e ->
        incr failures;
        pr "  of_string: %s" e;
        return ()
    | Ok s2 ->
        let* st = St.Uploads.status c2 s2 in
        (match st with
        | Committed n -> pr "  second client: the server has %Ld bytes" n
        | Done _ -> pr "  second client: done already");
        let* o =
          St.Uploads.resume ~chunk_size:(256 * kib) c2 s2 (fun n ->
              return
                (St.String
                   (String.sub session_data (Int64.to_int n)
                      (String.length session_data - Int64.to_int n))))
        in
        show_obj o;
        ok "resumed, size and crc32c"
          (o.size = Int64.of_int (String.length session_data)
          && Option.map Gcloud_media.Crc32c.to_base64 o.crc32c
             = Some (crc session_data));
        let* s = St.Objects.get_string c2 ~bucket ~name:"session.bin" in
        ok "read back" (s = Some session_data);
        let* s = St.Uploads.start c2 ~bucket ~name:"cancelled.bin" () in
        let* () = St.Uploads.cancel c2 s in
        let* () =
          R.catch
            (fun () ->
              let* _ = St.Uploads.status c2 s in
              incr failures;
              pr "  status after cancel: unexpected success";
              return ())
            (fun e ->
              pr "  status after cancel: %s" (describe e);
              return ())
        in
        let* e = St.Objects.exists c2 ~bucket ~name:"cancelled.bin" in
        ok "cancelled: nothing stored" (not e);
        return ()

  let main () =
    let* c = R.client () in
    pr "== %s, project %s, bucket gcloud-ocaml-check-svc-st-%s-*" R.name project
      R.name;
    let* () =
      R.catch
        (fun () ->
          let* () = buckets c in
          let* () = step "objects" (fun () -> objects c) in
          let* () = step "changes" (fun () -> changes c) in
          let* () = step "listings" (fun () -> listings c) in
          let* () = step "bucket settings" (fun () -> other_buckets c) in
          step "sessions" sessions)
        (fun e ->
          incr failures;
          pr "FAILED: %s" (describe e);
          return ())
    in
    pr "== cleanup";
    let* () =
      R.catch
        (fun () ->
          let* e = St.Buckets.exists c (bucket ^ "-e") in
          if e then (
            pr "  the empty bucket is left: deleting it";
            St.Buckets.delete ~contents:true c (bucket ^ "-e"))
          else return ())
        (fun e ->
          incr failures;
          pr "  the empty bucket: %s" (describe e);
          return ())
    in
    let* () =
      R.catch
        (fun () ->
          let* e = St.Buckets.exists c bucket in
          if not e then (
            pr "  no bucket to delete";
            return ())
          else
            let* () = St.Buckets.delete ~contents:true c bucket in
            pr
              "  bucket deleted with its contents (Buckets.delete \
               ~contents:true)";
            return ())
        (fun e ->
          incr failures;
          pr
            "  Buckets.delete ~contents:true failed: %s; with the generated \
             operations:"
            (describe e);
          R.catch
            (fun () ->
              let* l = R.all c (V1.Objects.list ~bucket ~versions:true ()) in
              let* () =
                List.fold_left
                  (fun acc (o : V1.Object.t) ->
                    let* () = acc in
                    R.catch
                      (fun () ->
                        R.run c
                          (V1.Objects.delete ~bucket
                             ~object_:(Option.get o.name)
                             ?generation:o.generation ()))
                      (fun _ -> return ()))
                  (return ()) l
              in
              let* () = R.run c (V1.Buckets.delete ~bucket ()) in
              pr "  deleted";
              return ())
            (fun e ->
              pr "  NOT deleted: %s" (describe e);
              return ()))
    in
    let* live =
      R.all c (V1.Buckets.list ~project ~prefix:"gcloud-ocaml-check-" ())
    in
    let* soft =
      R.all c
        (V1.Buckets.list ~project ~prefix:"gcloud-ocaml-check-"
           ~soft_deleted:true ())
    in
    let names l = List.filter_map (fun (b : V1.Bucket.t) -> b.name) l in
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
