(* Media uploads and downloads against Fake_gcs, written once for the
   runners (the same scenarios, the same output). *)

module type RUNNER = sig
  type 'a io
  type client

  val client :
    ?auth:Gcloud_runtime.auth ->
    ?quota_project:string ->
    ?base_url:string ->
    ?log:(Openapi_runner.Log.event -> unit) ->
    ?headers:(string * string) list ->
    unit ->
    client

  val provided : ?base_url:string -> unit -> client
  (** A client of credentials (a provider: [Auth.credentials_provider]) with the token
      [provided-token] and the quota project [quota-p]. *)

  val with_retry : Openapi_runner.Retry.t -> client -> client
  (** The client with this policy ([Client.with_ ~retry]). *)

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  module Media : Gcloud_media.S with type 'a io = 'a io and type client = client

  val stream : string list -> Media.data
  (** The chunks, through the runner's own stream type, length unknown. *)

  val download_stream :
    client -> Gcloud_media.download -> (Gcloud_media.media * string) io
  (** Through the runner's own streaming download. *)
end

let pr fmt = Printf.printf (fmt ^^ "\n%!")
let kib = 1024
let bucket = "b"

(* Pseudo-random bytes, reproducible. *)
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
  | Gcloud_runtime.Error (Gcloud_runtime.Other (Openapi_runner.Transport _)) ->
      "transport error"
  | Gcloud_runtime.Error (Gcloud_runtime.Other (Openapi_runner.Not_sent _)) ->
      "transport error, not sent"
  | Gcloud_runtime.Error
      (Gcloud_runtime.Other (Openapi_runner.Unexpected { status; body; _ }))
    when status >= 400 ->
      Printf.sprintf "HTTP %d (%s)" status body
  | Gcloud_runtime.Error e -> Format.asprintf "%a" Gcloud_runtime.pp_error e
  | Invalid_argument m -> "Invalid_argument: " ^ m
  | Failure m -> "Failure: " ^ m
  | e -> Printexc.to_string e

(* Requests as received, the session id and generation kept (the fake's
   are stable), long bodies by their length. *)
let show server =
  List.iter
    (fun (r : Fake_gcs.request) ->
      let h k =
        match List.assoc_opt k r.headers with
        | Some v -> Printf.sprintf " [%s: %s]" k v
        | None -> ""
      in
      pr "  %s %s%s%s%s%s (%d bytes)" r.meth r.target (h "content-range")
        (h "range")
        (h "x-upload-content-length")
        (h "x-goog-hash") (String.length r.body))
    (Fake_gcs.requests server);
  Fake_gcs.clear server

module Make (R : RUNNER) = struct
  module M = R.Media

  let ( let* ) = R.bind
  let return = R.return
  let insert = Gcloud_storage_v1.Objects.insert_media ~bucket
  let get name = Gcloud_storage_v1.Objects.get_media ~bucket ~object_:name ()

  let check server name sent (o : Gcloud_storage_v1.Object.t) =
    let stored = Fake_gcs.object_data server ~bucket ~name in
    pr "  -> %s: %Ld bytes, crc32c %s; stored data %s" name
      (Option.value ~default:(-1L) o.size)
      (Option.value ~default:"-" o.crc32c)
      (if stored = Some sent then "equal" else "DIFFERENT")

  let attempt name f =
    R.catch
      (fun () ->
        let* () = f () in
        return ())
      (fun e ->
        pr "  %s: %s" name (describe e);
        return ())

  let expect_error name f =
    R.catch
      (fun () ->
        let* _ = f () in
        pr "  %s: unexpected success" name;
        return ())
      (fun e ->
        pr "  %s: %s" name (describe e);
        return ())

  let section s = pr "== %s" s

  let upload_tests server c =
    section "simple upload";
    let d = data 1000 in
    let* o =
      M.upload ~content_type:"text/plain" c (insert ~name:"simple" ())
        (String d)
    in
    show server;
    check server "simple" d o;
    section "multipart upload (metadata)";
    let d = data ~seed:2 5000 in
    let body =
      Gcloud_storage_v1.Object.make ~name:"multi"
        ~metadata:(Gcloud_runtime.String_map.singleton "k" "v")
        ()
    in
    let* o =
      M.upload ~content_type:"application/x-test" c (insert ~body ()) (String d)
    in
    (match Fake_gcs.requests server with
    | [ r ] ->
        let ct = List.assoc "content-type" r.headers in
        let boundary =
          String.sub ct
            (String.index ct '=' + 1)
            (String.length ct - String.index ct '=' - 1)
        in
        pr "  %s %s, Content-Type multipart/related; boundary=<%d chars>" r.meth
          r.target (String.length boundary);
        pr "  body as built: %b"
          (r.body
          = Gcloud_media.multipart_body ~boundary
              ~metadata:{|{"metadata":{"k":"v"},"name":"multi"}|}
              ~content_type:"application/x-test" d)
    | _ -> pr "  unexpected requests");
    Fake_gcs.clear server;
    check server "multi" d o;
    pr "  metadata in the response: %s"
      (match o.metadata with
      | Some m ->
          String.concat ","
            (List.map
               (fun (k, v) -> k ^ "=" ^ v)
               (Gcloud_runtime.String_map.bindings m))
      | None -> "none");
    section "resumable upload, 700 KiB in chunks of 256 KiB";
    let d = data ~seed:3 (700 * kib) in
    let progress = ref [] in
    let* o =
      M.upload ~chunk_size:(256 * kib)
        ~progress:(fun n -> progress := n :: !progress)
        c (insert ~name:"r700" ()) (String d)
    in
    show server;
    check server "r700" d o;
    pr "  progress: %s"
      (String.concat " " (List.rev_map Int64.to_string !progress));
    let fault name f n =
      section ("resumable upload, " ^ name);
      Fake_gcs.inject server f;
      let d = data ~seed:n (600 * kib) in
      let* o =
        M.upload ~protocol:`Resumable ~chunk_size:(256 * kib) c
          (insert ~name ()) (String d)
      in
      show server;
      check server name d o;
      return ()
    in
    let* () = fault "dropped connection mid-chunk" (Fake_gcs.Drop 100_000) 4 in
    let* () = fault "503 on a chunk" (Fake_gcs.Fail 503) 5 in
    let* () = fault "308 with a shorter Range" (Fake_gcs.Short 100_000) 6 in
    let* () = fault "lost final response" Fake_gcs.Lose_final 7 in
    Fake_gcs.honour_no_308 server false;
    let* () =
      fault "real 308s, without X-GUploader-No-308" (Fake_gcs.Short 1000) 8
    in
    Fake_gcs.honour_no_308 server true;
    let unknown name n =
      section (Printf.sprintf "resumable upload of unknown length (%s)" name);
      let d = data ~seed:n n in
      let rec pieces i =
        if i >= n then []
        else String.sub d i (min 100_000 (n - i)) :: pieces (i + 100_000)
      in
      let* o =
        M.upload ~chunk_size:(256 * kib) c (insert ~name ())
          (R.stream (pieces 0))
      in
      show server;
      check server name d o;
      return ()
    in
    let* () = unknown "600 KiB" (600 * kib) in
    let* () = unknown "512 KiB, a multiple of the chunk size" (512 * kib) in
    let* () = unknown "empty" 0 in
    section "session expired";
    let* s = M.start c (insert ~name:"gone410" ()) in
    Fake_gcs.expire server 410;
    let* () =
      expect_error "send after 410" (fun () ->
          M.send ~chunk_size:(256 * kib) c s (String (data 1000)))
    in
    let* s = M.start c (insert ~name:"gone404" ()) in
    Fake_gcs.expire server 404;
    let* () =
      expect_error "send after 404" (fun () ->
          M.send ~chunk_size:(256 * kib) c s (String (data 1000)))
    in
    show server;
    section "cancel";
    let* s = M.start c (insert ~name:"cancelled" ()) in
    let* () = M.cancel c s in
    let* () = expect_error "status after cancel" (fun () -> M.status c s) in
    show server;
    section "resumed from another process";
    let d = data ~seed:9 (700 * kib) in
    let* s =
      M.start
        ~length:(Int64.of_int (String.length d))
        c
        (insert ~name:"resumed" ())
    in
    let uri = Gcloud_media.session_uri s in
    let sent = ref false in
    let broken =
      M.Stream
        {
          read =
            (fun () ->
              if !sent then failwith "the source broke"
              else (
                sent := true;
                return (Some (String.sub d 0 (300 * kib)))));
          length = Some (Int64.of_int (String.length d));
        }
    in
    let* () =
      expect_error "first process" (fun () ->
          M.send ~chunk_size:(256 * kib) c s broken)
    in
    let s' =
      Gcloud_media.session_of_uri
        ~length:(Int64.of_int (String.length d))
        (insert ~name:"resumed" ())
        uri
    in
    let* o =
      M.resume ~chunk_size:(256 * kib) c s' (fun off ->
          let off = Int64.to_int off in
          return (M.String (String.sub d off (String.length d - off))))
    in
    show server;
    check server "resumed" d o;
    section "checksum of an upload";
    Fake_gcs.inject server Fake_gcs.Wrong_crc;
    let* () =
      expect_error "simple upload, wrong crc32c answered" (fun () ->
          M.upload c (insert ~name:"badcrc" ()) (String (data 100)))
    in
    Fake_gcs.inject server Fake_gcs.Wrong_crc;
    let* () =
      expect_error "resumable upload, wrong crc32c answered" (fun () ->
          M.upload ~protocol:`Resumable c
            (insert ~name:"badcrc2" ())
            (String (data 100)))
    in
    show server;
    section "limits";
    let* () =
      expect_error "more than maxSize" (fun () ->
          M.upload c
            (Gcloud_media.upload ~simple_path:"/upload/x" ~max_size:10L
               (Gcloud_media.upload_op (insert ~name:"x" ())))
            (String (data 11)))
    in
    let* () =
      expect_error "chunk size not a multiple of 256 KiB" (fun () ->
          M.upload ~chunk_size:100_000 c (insert ~name:"x" ()) (String "x"))
    in
    let* () =
      expect_error "metadata with a simple upload" (fun () ->
          M.upload ~protocol:`Simple c
            (insert ~body:(Gcloud_storage_v1.Object.make ~name:"x" ()) ())
            (String "x"))
    in
    show server;
    return ()

  (* Credentials go to a session URI on the API's own host only. *)
  let credential_tests server =
    section "credentials on session requests";
    let base = Fake_gcs.base_url server in
    let auth = Gcloud_runtime.Bearer "test-token" in
    let authorized () =
      let rs = Fake_gcs.requests server in
      Fake_gcs.clear server;
      List.map
        (fun (r : Fake_gcs.request) ->
          Printf.sprintf "%s:%b" r.meth
            (List.mem_assoc "authorization" r.headers))
        rs
      |> String.concat " "
    in
    let emulator = R.client ~auth ~base_url:base () in
    let* _ =
      M.upload ~protocol:`Resumable emulator (insert ~name:"cred1" ())
        (String "abc")
    in
    pr "  base URL overridden (an emulator): %s" (authorized ());
    let u = insert ~name:"cred2" () in
    let op = Gcloud_media.upload_op u in
    let own =
      Gcloud_media.upload ~simple_path:"/upload/storage/v1/b/b/o"
        ~resumable_path:"/upload/storage/v1/b/b/o"
        { op with base_url = Some (base ^ "/") }
    in
    let* _ =
      M.upload ~protocol:`Resumable (R.client ~auth ()) own (String "abc")
    in
    pr "  session on the API's host: %s" (authorized ());
    return ()

  let download_tests server c =
    let d = data ~seed:20 (300 * kib) in
    Fake_gcs.put_object server ~bucket ~name:"obj" d;
    let same name got want =
      pr "  %s: %d bytes, %s" name (String.length got)
        (if got = want then "equal" else "DIFFERENT")
    in
    let collect ?range name f =
      let b = Buffer.create 65536 in
      let* m =
        M.download_to ?range c (get name) (fun s ->
            Buffer.add_string b s;
            return ())
      in
      f m (Buffer.contents b)
    in
    section "download, whole";
    let* () =
      collect "obj" (fun m got ->
          pr
            "  status %d, size %s, crc32c %s (%s), generation %s, transcoded %b"
            m.status
            (Option.fold ~none:"-" ~some:Int64.to_string m.size)
            (Option.fold ~none:"-" ~some:Gcloud_media.Crc32c.to_base64 m.crc32c)
            (if Option.map Gcloud_media.Crc32c.to_base64 m.crc32c = Some (crc d)
             then "matches"
             else "differs")
            (Option.value ~default:"-" m.generation)
            m.transcoded;
          same "download_to" got d;
          return ())
    in
    let* m, got = R.download_stream c (get "obj") in
    same "the runner's stream" got d;
    ignore m;
    show server;
    section "download, ranges";
    let* () =
      collect ~range:(100L, Some 199L) "obj" (fun m got ->
          pr "  status %d" m.status;
          same "bytes 100-199" got (String.sub d 100 100);
          return ())
    in
    let* () =
      collect ~range:(1000L, None) "obj" (fun _ got ->
          same "bytes 1000-" got (String.sub d 1000 (String.length d - 1000));
          return ())
    in
    show server;
    section "download, interrupted twice and resumed";
    Fake_gcs.inject server (Fake_gcs.Truncate 50_000);
    Fake_gcs.inject server (Fake_gcs.Truncate 70_000);
    let* () =
      collect "obj" (fun _ got ->
          same "whole" got d;
          return ())
    in
    show server;
    section "download, interrupted then the object replaced";
    Fake_gcs.inject server (Fake_gcs.Truncate_and_replace 50_000);
    let* () =
      expect_error "resumed on a new generation" (fun () ->
          collect "obj" (fun _ _ -> return ()))
    in
    show server;
    section "download, corrupted";
    Fake_gcs.put_object server ~bucket ~name:"obj2" d;
    Fake_gcs.inject server Fake_gcs.Corrupt;
    let* () =
      expect_error "one byte flipped" (fun () ->
          collect "obj2" (fun _ _ -> return ()))
    in
    Fake_gcs.inject server Fake_gcs.Corrupt;
    let* () =
      attempt "the runner's stream" (fun () ->
          let* _ = R.download_stream c (get "obj2") in
          pr "  the runner's stream: unexpected success";
          return ())
    in
    Fake_gcs.inject server Fake_gcs.Corrupt;
    let* () =
      collect ~range:(0L, Some 9L) "obj2" (fun _ got ->
          pr "  a range is not checked: %d bytes" (String.length got);
          return ())
    in
    show server;
    section "download, transcoded (gzip stored)";
    Fake_gcs.inject server Fake_gcs.Gzip_stored;
    let* () =
      collect "obj2" (fun m got ->
          pr "  transcoded %b, size %s" m.transcoded
            (Option.fold ~none:"-" ~some:Int64.to_string m.size);
          same "not checked" got d;
          return ())
    in
    Fake_gcs.inject server Fake_gcs.Gzip_stored;
    let* () =
      collect ~range:(10L, Some 19L) "obj2" (fun m got ->
          pr "  status %d (range ignored by the server)" m.status;
          same "bytes 10-19, cut here" got (String.sub d 10 10);
          return ())
    in
    show server;
    section "download, gzip served as stored";
    Fake_gcs.inject server (Fake_gcs.Gzip_as_stored { good_hash = true });
    let* () =
      collect "obj2" (fun m got ->
          pr "  transcoded %b, size %s, content-encoding %s" m.transcoded
            (Option.fold ~none:"-" ~some:Int64.to_string m.size)
            (Option.value ~default:"-" m.content_encoding);
          same "the stored bytes" got d;
          return ())
    in
    Fake_gcs.inject server (Fake_gcs.Gzip_as_stored { good_hash = false });
    let* () =
      expect_error "another hash" (fun () ->
          collect "obj2" (fun _ _ -> return ()))
    in
    show server;
    section "download, transcoded and cut";
    Fake_gcs.inject server Fake_gcs.Gzip_stored;
    Fake_gcs.inject server (Fake_gcs.Truncate 50_000);
    (* Detected by every backend (cohttp and Eio read the body themselves and
       fail a cut one): the download is resumed (with a range, served whole here
       as the object is not transcoded any more), or, without retries, fails
       with a transport error. *)
    let* () =
      attempt "the chunked body without its last chunk" (fun () ->
          collect "obj2" (fun _ got ->
              same "whole" got d;
              return ()))
    in
    show server;
    Fake_gcs.inject server Fake_gcs.Gzip_stored;
    Fake_gcs.inject server (Fake_gcs.Truncate 50_000);
    let* () =
      expect_error "without retries" (fun () ->
          M.download_to (R.with_retry Openapi_runner.Retry.none c) (get "obj2")
            (fun _ -> return ()))
    in
    show server;
    section "download, a 206 shorter than the range asked";
    Fake_gcs.inject server (Fake_gcs.Short_206 500);
    let* () =
      collect ~range:(1000L, Some 2999L) "obj2" (fun _ got ->
          same "bytes 1000-2999" got (String.sub d 1000 2000);
          return ())
    in
    Fake_gcs.inject server (Fake_gcs.Short_206 500);
    let* () =
      collect ~range:(1000L, None) "obj2" (fun _ got ->
          same "bytes 1000-" got (String.sub d 1000 (String.length d - 1000));
          return ())
    in
    section "download, a range past the end";
    let* () =
      collect ~range:(1000L, Some 999_999L) "obj2" (fun _ got ->
          same "bytes 1000-999999" got
            (String.sub d 1000 (String.length d - 1000));
          return ())
    in
    show server;
    section "download, gzip served as stored and cut";
    Fake_gcs.inject server (Fake_gcs.Gzip_as_stored { good_hash = true });
    Fake_gcs.inject server (Fake_gcs.Truncate 50_000);
    let* () =
      attempt "cut at 50,000 bytes" (fun () ->
          collect "obj2" (fun _ got ->
              same "whole" got d;
              return ()))
    in
    show server;
    section "download, empty and missing objects";
    Fake_gcs.put_object server ~bucket ~name:"empty" "";
    let* () =
      collect "empty" (fun _ got ->
          same "empty" got "";
          return ())
    in
    let* () =
      expect_error "missing" (fun () ->
          collect "missing" (fun _ _ -> return ()))
    in
    show server;
    return ()

  (* Session URIs authorise the upload: their upload_id is redacted in
     logs (Gcloud_runtime.log_redact). *)
  let session_logs server =
    section "session URIs in logs";
    let events = ref [] in
    let c =
      R.client ~base_url:(Fake_gcs.base_url server)
        ~log:(fun e ->
          events := Format.asprintf "%a" Openapi_runner.Log.pp e :: !events)
        ()
    in
    let* _ =
      M.upload ~protocol:`Resumable c (insert ~name:"logged" ()) (String "abc")
    in
    let has sub s =
      let n = String.length sub in
      let rec go i =
        i + n <= String.length s && (String.sub s i n = sub || go (i + 1))
      in
      go 0
    in
    let count sub = List.length (List.filter (has sub) !events) in
    (* The fake's session ids are "sessionN". *)
    pr "  %d events, the session id in %d, upload_id=REDACTED in %d"
      (List.length !events) (count "session")
      (count "upload_id=REDACTED");
    Fake_gcs.clear server;
    return ()

  (* A provider's token and quota project go to a session URI on the API's
     own host only (session requests elsewhere are sent with
     ~credentials:false: neither). After the other tests: the fake's
     generations stay as they were. *)
  let provider_credential_tests server =
    section "token and quota project on session requests";
    let base = Fake_gcs.base_url server in
    let u = insert ~name:"cred4" () in
    let op = Gcloud_media.upload_op u in
    let own =
      Gcloud_media.upload ~simple_path:"/upload/storage/v1/b/b/o"
        ~resumable_path:"/upload/storage/v1/b/b/o"
        { op with base_url = Some (base ^ "/") }
    in
    (* Token and quota project, or neither (~credentials:false). *)
    let credentials () =
      let rs = Fake_gcs.requests server in
      Fake_gcs.clear server;
      List.map
        (fun (r : Fake_gcs.request) ->
          let h k = Option.value ~default:"-" (List.assoc_opt k r.headers) in
          Printf.sprintf "%s:[%s][%s]" r.meth (h "authorization")
            (h "x-goog-user-project"))
        rs
      |> String.concat " "
    in
    let* _ =
      M.upload ~protocol:`Resumable
        (R.provided ~base_url:base ())
        (insert ~name:"cred3" ()) (String "abc")
    in
    pr "  base URL overridden: %s" (credentials ());
    let* _ = M.upload ~protocol:`Resumable (R.provided ()) own (String "abc") in
    pr "  session on the API's host: %s" (credentials ());
    let auth = Gcloud_runtime.Bearer "static-token" in
    let* _ =
      M.upload ~protocol:`Resumable
        (R.client ~auth ~quota_project:"quota-s" ~base_url:base ())
        (insert ~name:"cred5" ()) (String "abc")
    in
    pr "  a static token, base URL overridden: %s" (credentials ());
    let* _ =
      M.upload ~protocol:`Resumable
        (R.client ~auth ~quota_project:"quota-s" ())
        own (String "abc")
    in
    pr "  a static token, session on the API's host: %s" (credentials ());
    return ()

  (* Client headers (Client.make ~headers) go with every media request:
     metadata, uploads, a session URI's (sent without credentials, the
     session being on another origin than the operation's), downloads;
     an x-goog-api-version among them too. *)
  let client_header_tests server =
    section "client headers on media requests";
    let c =
      R.client ~auth:(Gcloud_runtime.Bearer "test-token")
        ~base_url:(Fake_gcs.base_url server)
        ~headers:[ ("X-Client", "c"); ("x-goog-api-version", "v9") ]
        ()
    in
    let kind target =
      let has s =
        let n = String.length s in
        let rec at i =
          i + n <= String.length target
          && (String.sub target i n = s || at (i + 1))
        in
        at 0
      in
      if has "upload_id=" then "session"
      else if has "uploadType=resumable" then "resumable start"
      else if has "uploadType=multipart" then "multipart"
      else if has "alt=media" then "media"
      else "metadata"
    in
    let shown () =
      List.iter
        (fun (r : Fake_gcs.request) ->
          let all k =
            String.concat "; "
              (List.filter_map
                 (fun (n, v) -> if n = k then Some v else None)
                 r.headers)
          in
          pr "  %s %s: x-client [%s], x-goog-api-version [%s], authorization %b"
            r.meth (kind r.target) (all "x-client") (all "x-goog-api-version")
            (List.mem_assoc "authorization" r.headers))
        (Fake_gcs.requests server);
      Fake_gcs.clear server
    in
    let* _ =
      M.upload ~protocol:`Resumable c (insert ~name:"hdr1" ()) (String "abc")
    in
    let* _ =
      M.upload ~protocol:`Multipart c
        (insert ~body:(Gcloud_storage_v1.Object.make ~name:"hdr2" ()) ())
        (String "abc")
    in
    let* _ = M.download_to c (get "hdr1") (fun _ -> return ()) in
    shown ();
    return ()

  (* A download whose connection is refused never left this machine: sent
     again as the client's policy allows (httpc tells: Not_sent; cohttp
     cannot: a transport error, retried too, the request being a read). *)
  let refused_download () =
    section "a download, its connection refused";
    let url, free = Fake_api.refusing () in
    let sent = ref 0 in
    let log = function Openapi_runner.Log.Request _ -> incr sent | _ -> () in
    let c = R.client ~base_url:url ~log () in
    let* () =
      expect_error "download_to" (fun () ->
          M.download_to c (get "obj") (fun _ -> return ()))
    in
    free ();
    pr "  attempts %d" !sent;
    return ()

  let main server =
    let c = R.client ~base_url:(Fake_gcs.base_url server) () in
    let* () = session_logs server in
    let* () = upload_tests server c in
    let* () = credential_tests server in
    let* () = download_tests server c in
    let* () = refused_download () in
    let* () = provider_credential_tests server in
    client_header_tests server
end

(* The memory runners' client: the [on_response] callbacks that
   Client.with_ stacks (the media layer reads a failed response's headers
   through one). *)
module Memory_client = struct
  type t = (status:int -> headers:(string * string) list -> unit) option

  let with_ ?timeout:_ ?retry:_ ?headers:_ ?follow_redirects:_ ?base_url:_
      ?credentials:_ ?on_response ?on_retry:_ ?verdict:_ (c : t) : t =
    match (c, on_response) with
    | Some f, Some g ->
        Some
          (fun ~status ~headers ->
            f ~status ~headers;
            g ~status ~headers)
    | f, None -> f
    | None, g -> g
end

(* Gcloud_media over a runner in memory: a download's response as a
   backend gives it, and a resumable session committing all it gets. *)
module Memory = struct
  let response = ref (200, [], [])
  let received = ref 0

  include Gcloud_media.Make (struct
    type 'a io = 'a
    type client = Memory_client.t

    module Client = Memory_client

    let return x = x
    let bind x f = f x
    let fail = raise
    let catch f h = try f () with e -> h e
    let run _ _ = failwith "run"
    let sleep _ _ = ()
    let now _ = 0.
    let retry_policy _ = Openapi_runner.Retry.none

    let exchange _ (op : _ Gcloud_runtime.op) =
      let range =
        Option.value ~default:"" (List.assoc_opt "Content-Range" op.headers)
      in
      let n =
        match op.body with
        | Some (Raw_body { data; _ }) -> String.length data
        | _ -> 0
      in
      received := !received + n;
      let total =
        match String.rindex_opt range '/' with
        | Some i ->
            int_of_string_opt
              (String.sub range (i + 1) (String.length range - i - 1))
        | None -> None
      in
      if total = Some !received then
        { Gcloud_runtime.status = 200; headers = []; body = "{}" }
      else
        {
          status = 308;
          headers = [ ("Range", Printf.sprintf "bytes=0-%d" (!received - 1)) ];
          body = "";
        }

    let protect f ~finally = Fun.protect ~finally f

    let with_response_body _ _ f =
      let status, headers, chunks = !response in
      let q = ref chunks in
      f status headers (fun () ->
          match !q with
          | [] -> None
          | c :: r ->
              q := r;
              Some c)
  end)
end

(* A download whose first response is a 503 with Retry-After: the delay
   slept is the server's: the media layer reads the response's headers. *)
module Memory_retry = struct
  let first = ref true
  let slept = ref []

  let e503 =
    Gcloud_runtime.Error
      (Gcloud_runtime.Api
         {
           code = 503;
           message = "m";
           status = Some "UNAVAILABLE";
           details = [];
           errors = [];
         })

  include Gcloud_media.Make (struct
    type 'a io = 'a
    type client = Memory_client.t

    module Client = Memory_client

    let return x = x
    let bind x f = f x
    let fail = raise
    let catch f h = try f () with e -> h e
    let run _ _ = failwith "run"
    let sleep _ d = slept := d :: !slept
    let now _ = 0.

    let retry_policy _ =
      Openapi_runner.Retry.make ~max_retries:2 ~initial_delay:0.5 ~max_delay:0.5
        ()

    let exchange _ _ = failwith "exchange"
    let protect f ~finally = Fun.protect ~finally f

    let with_response_body on_response _ f =
      if !first then (
        first := false;
        Option.iter
          (fun g -> g ~status:503 ~headers:[ ("Retry-After", "0.25") ])
          on_response;
        raise e503)
      else
        let q = ref [ "data" ] in
        f 200
          [ ("content-length", "4") ]
          (fun () ->
            match !q with
            | [] -> None
            | c :: r ->
                q := r;
                Some c)
  end)
end

(* A resumable upload whose requests a script answers, on a clock that
   only the sleeps advance: the policy's max_elapsed. *)
module Memory_elapsed = struct
  type answer =
    | Unavailable  (** 503, Retry-After: 0.4, the bytes dropped. *)
    | Unavailable_kept  (** 503, Retry-After: 0.4, the bytes kept. *)
    | Report
        (** What the server has: 308 with its Range, or 200 once it has
            the total that a chunk announced. *)

  let script = ref []
  let received = ref 0
  let total = ref None
  let requests = ref 0
  let clock = ref 0.
  let slept = ref []

  include Gcloud_media.Make (struct
    type 'a io = 'a
    type client = Memory_client.t

    module Client = Memory_client

    let return x = x
    let bind x f = f x
    let fail = raise
    let catch f h = try f () with e -> h e
    let run _ _ = failwith "run"

    let sleep _ d =
      slept := d :: !slept;
      clock := !clock +. d

    let now _ = !clock

    let retry_policy _ =
      Openapi_runner.Retry.make ~max_retries:5 ~initial_delay:0.5 ~max_delay:0.5
        ~max_elapsed:1. ()

    let exchange _ (op : _ Gcloud_runtime.op) =
      incr requests;
      let range =
        Option.value ~default:"" (List.assoc_opt "Content-Range" op.headers)
      in
      let n =
        match op.body with
        | Some (Raw_body { data; _ }) -> String.length data
        | _ -> 0
      in
      (match String.rindex_opt range '/' with
      | Some i -> (
          match
            int_of_string_opt
              (String.sub range (i + 1) (String.length range - i - 1))
          with
          | Some t -> total := Some t
          | None -> ())
      | None -> ());
      let unavailable =
        {
          Gcloud_runtime.status = 503;
          headers = [ ("Retry-After", "0.4") ];
          body = "";
        }
      in
      match !script with
      | [] -> failwith "exchange: not scripted"
      | a :: rest -> (
          script := rest;
          match a with
          | Unavailable -> unavailable
          | Unavailable_kept ->
              received := !received + n;
              unavailable
          | Report ->
              received := !received + n;
              if !total = Some !received then
                { Gcloud_runtime.status = 200; headers = []; body = "{}" }
              else
                {
                  status = 308;
                  headers =
                    (if !received = 0 then []
                     else
                       [
                         ("Range", Printf.sprintf "bytes=0-%d" (!received - 1));
                       ]);
                  body = "";
                })

    let protect f ~finally = Fun.protect ~finally f
    let with_response_body _ _ _ = failwith "with_response_body"
  end)
end

(* A download whose requests a script answers, on a clock that only the
   sleeps advance: the policy's max_elapsed. A request's [Range] says
   where its response starts. *)
module Memory_download_elapsed = struct
  type answer =
    | Unavailable  (** 503, Retry-After: 0.4. *)
    | Part of int  (** That many bytes, then the body ends short. *)
    | Rest  (** The bytes to the end. *)

  let data = "0123456789"
  let script = ref []
  let requests = ref 0
  let clock = ref 0.
  let slept = ref []

  include Gcloud_media.Make (struct
    type 'a io = 'a
    type client = Memory_client.t

    module Client = Memory_client

    let return x = x
    let bind x f = f x
    let fail = raise
    let catch f h = try f () with e -> h e
    let run _ _ = failwith "run"

    let sleep _ d =
      slept := d :: !slept;
      clock := !clock +. d

    let now _ = !clock

    let retry_policy _ =
      Openapi_runner.Retry.make ~max_retries:5 ~initial_delay:0.5 ~max_delay:0.5
        ~max_elapsed:1. ()

    let exchange _ _ = failwith "exchange"
    let protect f ~finally = Fun.protect ~finally f

    let with_response_body on_response (op : _ Gcloud_runtime.op) f =
      incr requests;
      let from =
        match List.assoc_opt "Range" op.headers with
        | Some r -> Scanf.sscanf r "bytes=%d-" Fun.id
        | None -> 0
      in
      let total = String.length data in
      let respond n =
        let status = if from = 0 then 200 else 206 in
        let headers =
          ("content-length", string_of_int (total - from))
          ::
          (if from = 0 then []
           else
             [
               ( "content-range",
                 Printf.sprintf "bytes %d-%d/%d" from (total - 1) total );
             ])
        in
        Option.iter (fun g -> g ~status ~headers) on_response;
        let q = ref [ String.sub data from n ] in
        f status headers (fun () ->
            match !q with
            | [] -> None
            | c :: r ->
                q := r;
                Some c)
      in
      match !script with
      | [] -> failwith "with_response_body: not scripted"
      | a :: rest -> (
          script := rest;
          match a with
          | Unavailable ->
              Option.iter
                (fun g -> g ~status:503 ~headers:[ ("Retry-After", "0.4") ])
                on_response;
              raise
                (Gcloud_runtime.Error
                   (Gcloud_runtime.Api
                      {
                        code = 503;
                        message = "m";
                        status = Some "UNAVAILABLE";
                        details = [];
                        errors = [];
                      }))
          | Part n -> respond n
          | Rest -> respond (total - from))
  end)
end

(* With max_elapsed 1 s, a retry is made only if its delay ends within 1 s
   of the chunk's first attempt since the server last made progress. A
   chunk's 503 asks for 0.4 s; a failed status query is retried after
   backoff, 0.375 to 0.5 s with the policy's 0.5 s. *)
let elapsed () =
  pr "== a resumable upload, max_elapsed 1 s, 5 retries, 0.4 s delays";
  let module E = Memory_elapsed in
  let session =
    Gcloud_media.session_of_uri
      (Gcloud_storage_v1.Objects.insert_media ~bucket ~name:"o" ())
      "https://storage.googleapis.com/upload/storage/v1/b/b/o?upload_id=x"
  in
  let data = String.make (300 * 1024) 'x' in
  let attempt what answers =
    E.script := answers;
    E.received := 0;
    E.total := None;
    E.requests := 0;
    E.clock := 0.;
    E.slept := [];
    let r =
      match E.send ~chunk_size:(256 * 1024) None session (String data) with
      | _ -> "done"
      | exception e -> describe e
    in
    pr "  %s: %s; %d requests, slept %d times" what r !E.requests
      (List.length !E.slept)
  in
  (* Retries at 0 s and 0.4 s; at 0.775 to 0.9 s, the next would end past
     1 s. *)
  attempt "no progress" [ Unavailable; Unavailable; Unavailable; Unavailable ];
  (* The first chunk committed despite its 503, seen at 0.775 to 0.9 s:
     the second chunk's retry then is made, its count started again; at
     its status query, the server has it all (the final response
     found). *)
  attempt "progress after 0.775 s"
    [ Unavailable_kept; Unavailable; Report; Unavailable_kept; Report ];
  (* A download's 503 asks for 0.4 s; a body broken off is retried after
     backoff, 0.375 to 0.5 s. *)
  pr "== a download, max_elapsed 1 s, 5 retries, 0.4 s delays";
  let module D = Memory_download_elapsed in
  let download what answers =
    D.script := answers;
    D.requests := 0;
    D.clock := 0.;
    D.slept := [];
    let b = Buffer.create 10 in
    let r =
      match
        D.download_to None
          (Gcloud_storage_v1.Objects.get_media ~bucket ~object_:"o" ())
          (Buffer.add_string b)
      with
      | _ -> if Buffer.contents b = D.data then "done" else "DIFFERENT"
      | exception e -> describe e
    in
    pr "  %s: %s; %d requests, slept %d times" what r !D.requests
      (List.length !D.slept)
  in
  (* Retries at 0 s and 0.4 s; at 0.8 s, the next would end past 1 s. *)
  download "no progress" [ Unavailable; Unavailable; Unavailable; Rest ];
  (* Bytes arrive at 0.8 s before the body breaks off: the retry after
     backoff is made, the count and max_elapsed started again, and so is
     the retry of the next 503, 0.4 s within 1 s of 0.8 s. *)
  download "bytes after 0.8 s"
    [ Unavailable; Unavailable; Part 4; Unavailable; Rest ]

let memory () =
  pr "== a download answered 503 with Retry-After: 0.25, then 200";
  (let b = Buffer.create 4 in
   match
     Memory_retry.download_to None
       (Gcloud_storage_v1.Objects.get_media ~bucket ~object_:"o" ())
       (Buffer.add_string b)
   with
   | _ ->
       pr "  %S; slept %s" (Buffer.contents b)
         (String.concat ", "
            (List.map
               (fun d -> if d = 0.25 then "0.25" else "not 0.25")
               !Memory_retry.slept))
   | exception e -> pr "  %s" (describe e));
  let d = data ~seed:30 100_000 in
  let get = Gcloud_storage_v1.Objects.get_media ~bucket ~object_:"o" () in
  pr "== a gzip object as fetch gives it";
  (* Content-Encoding and Content-Length are the stored bytes' (1,000),
     the body is decoded (100,000 bytes). *)
  Memory.response :=
    ( 200,
      [
        ("content-encoding", "gzip");
        ("content-length", "1000");
        ("x-goog-stored-content-encoding", "gzip");
        ("x-goog-stored-content-length", "1000");
        ("x-goog-hash", "crc32c=" ^ crc "the stored bytes");
      ],
      List.init 10 (fun i -> String.sub d (i * 10_000) 10_000) );
  let b = Buffer.create 100_000 in
  (match Memory.download_to None get (Buffer.add_string b) with
  | m ->
      pr "  size %s, %d bytes, %s"
        (Option.fold ~none:"-" ~some:Int64.to_string m.size)
        (Buffer.length b)
        (if Buffer.contents b = d then "equal" else "DIFFERENT")
  | exception e -> pr "  %s" (describe e));
  pr "== a resumable upload of a string";
  let n = 16 * 1024 * 1024 in
  let big = String.make n 'x' in
  Memory.received := 0;
  let session =
    Gcloud_media.session_of_uri
      (Gcloud_storage_v1.Objects.insert_media ~bucket ~name:"big" ())
      "https://storage.googleapis.com/upload/storage/v1/b/b/o?upload_id=x"
  in
  let before = Gc.allocated_bytes () in
  let _ = Memory.send ~chunk_size:(256 * 1024) None session (String big) in
  let allocated = Gc.allocated_bytes () -. before in
  pr
    "  16 MiB in 256 KiB chunks: %d bytes sent, allocated under 8 times the \
     data: %b"
    !Memory.received
    (allocated < 8. *. float n);
  pr "== header values";
  (match
     Gcloud_media.multipart_body ~boundary:"B" ~metadata:"{}"
       ~content_type:"text/plain\r\n\r\nINJECTED" "data"
   with
  | _ -> pr "  a content type with CR LF: accepted"
  | exception Invalid_argument m -> pr "  a content type with CR LF: %s" m);
  match
    Gcloud_media.session_of_uri
      (Gcloud_storage_v1.Objects.insert_media ~bucket ~name:"o" ())
      "/upload/storage/v1/b/b/o?upload_id=SESSION-SECRET"
  with
  | _ -> pr "  a relative session URI: accepted"
  | exception Invalid_argument m ->
      pr "  a relative session URI: %s (the URI in it: %b)" m
        (let sub = "SESSION-SECRET" in
         let k = String.length sub in
         let rec go i =
           i + k <= String.length m && (String.sub m i k = sub || go (i + 1))
         in
         go 0)

let pure () =
  memory ();
  elapsed ();
  pr "== CRC32C";
  let hex s =
    Printf.sprintf "%08lx" Gcloud_media.Crc32c.(to_int32 (string s))
  in
  pr "  \"123456789\": %s (want e3069283)" (hex "123456789");
  pr "  32 zeros: %s (want 8a9136aa)" (hex (String.make 32 '\000'));
  pr "  32 x 0xff: %s (want 62a8ab43)" (hex (String.make 32 '\255'));
  pr "  0..31: %s (want 46dd794e)" (hex (String.init 32 Char.chr));
  let d = data 100_000 in
  let a = Gcloud_media.Crc32c.update Gcloud_media.Crc32c.empty d 0 33_333 in
  let b = Gcloud_media.Crc32c.update a d 33_333 (100_000 - 33_333) in
  pr "  incremental = whole: %b" Gcloud_media.Crc32c.(equal b (string d));
  pr "  base64 round trip: %b"
    (Gcloud_media.Crc32c.(of_base64 (to_base64 b)) = Some b);
  pr "== multipart body";
  print_string
    (String.concat "\\r\\n\n"
       (String.split_on_char '\n'
          (String.concat ""
             (String.split_on_char '\r'
                (Gcloud_media.multipart_body ~boundary:"BOUNDARY"
                   ~metadata:{|{"name":"o"}|} ~content_type:"text/plain" "hello")))));
  print_newline ();
  pr "== response headers";
  let m =
    Gcloud_media.media_of_response ~status:206
      [
        ("Content-Range", "bytes 100-199/1000");
        ("X-Goog-Hash", "crc32c=yZRlqg==");
        ("x-goog-hash", "md5=XrY7u+Ae7tCTyyK7j1rNww==");
        ("x-goog-generation", "17");
      ]
  in
  pr "  size %s, crc32c %s, md5 %s, generation %s"
    (Option.fold ~none:"-" ~some:Int64.to_string m.size)
    (Option.fold ~none:"-" ~some:Gcloud_media.Crc32c.to_base64 m.crc32c)
    (Option.value ~default:"-" m.md5)
    (Option.value ~default:"-" m.generation)
