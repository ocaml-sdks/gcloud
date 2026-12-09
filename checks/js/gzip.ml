(* js_of_ocaml, live, with credentials: node checks/js/gzip.bc.js, with
   GCLOUD_CHECK_PROJECT set. A gzip-encoded object (Content-Encoding:
   gzip, as stored) is uploaded, then downloaded with openapi-lwt-js's
   fetch, which decodes it while Content-Length is the stored size: the
   bytes must be the original ones, not as many as the stored size. The
   bucket (gcloud-ocaml-check-js-*, soft delete disabled) is deleted at
   the end. *)

module S = Gcloud_storage_v1

let ( let* ) = Lwt.bind
let pr fmt = Printf.printf (fmt ^^ "\n%!")

(* Node's zlib. *)
let gzip (s : string) : string =
  let open Js_of_ocaml in
  let zlib = Js.Unsafe.js_expr "require('zlib')" in
  let buffer = Js.Unsafe.js_expr "Buffer" in
  let b =
    Js.Unsafe.meth_call buffer "from"
      [|
        Js.Unsafe.inject (Js.bytestring s);
        Js.Unsafe.inject (Js.string "latin1");
      |]
  in
  let z = Js.Unsafe.meth_call zlib "gzipSync" [| Js.Unsafe.inject b |] in
  Js.to_bytestring
    (Js.Unsafe.meth_call z "toString"
       [| Js.Unsafe.inject (Js.string "latin1") |])

let data =
  String.concat ""
    (List.init 20_000 (fun i ->
         Printf.sprintf "line %06d of a compressible object\n" i))

let main project =
  let* client = Gcloud_lwt.Client.default () in
  Random.self_init ();
  let bucket = Printf.sprintf "gcloud-ocaml-check-js-%08x" (Random.bits ()) in
  let failures = ref 0 in
  let ok what b =
    if not b then incr failures;
    pr "  %s: %s" what (if b then "ok" else "FAILED")
  in
  pr "== bucket %s" bucket;
  let* _ =
    Gcloud_lwt.run client
      (S.Buckets.insert ~project
         ~body:
           (S.Bucket.make ~name:bucket ~location:"US-CENTRAL1"
              ~soft_delete_policy:
                (S.Bucket_soft_delete_policy.make ~retention_duration_seconds:0L
                   ())
              ())
         ())
  in
  let gz = gzip data in
  let* () =
    Lwt.finalize
      (fun () ->
        let* (o : S.Object.t) =
          Gcloud_lwt.Media.upload ~content_type:"text/plain" client
            (S.Objects.insert_media ~bucket ~name:"text.gz"
               ~body:(S.Object.make ~content_encoding:"gzip" ())
               ())
            (String gz)
        in
        pr "== uploaded: %d bytes of gzip for %d bytes, size %s, encoding %s"
          (String.length gz) (String.length data)
          (Option.fold ~none:"-" ~some:Int64.to_string o.size)
          (Option.value ~default:"-" o.content_encoding);
        let d = S.Objects.get_media ~bucket ~object_:"text.gz" () in
        let* m, got = Gcloud_lwt.Media.download_string client d in
        pr
          "== downloaded with fetch: status %d, Content-Encoding %s, \
           Content-Length %s, size %s, transcoded %b"
          m.status
          (Option.value ~default:"-" m.content_encoding)
          (Option.value ~default:"-"
             (List.assoc_opt "content-length" m.headers))
          (Option.fold ~none:"-" ~some:Int64.to_string m.size)
          m.transcoded;
        pr "  %d bytes received" (String.length got);
        ok "the original bytes" (got = data);
        let* m, body = Gcloud_lwt.Media.download client d in
        let* l = Lwt_stream.to_list body in
        ignore m;
        ok "the original bytes, streamed" (String.concat "" l = data);
        Lwt.return ())
      (fun () ->
        let* () =
          Lwt.catch
            (fun () ->
              Gcloud_lwt.run client
                (S.Objects.delete ~bucket ~object_:"text.gz" ()))
            (fun _ -> Lwt.return ())
        in
        let* () = Gcloud_lwt.run client (S.Buckets.delete ~bucket ()) in
        Lwt.return (pr "== bucket deleted"))
  in
  let* live =
    Gcloud_lwt.all client
      (S.Buckets.list ~project ~prefix:"gcloud-ocaml-check-" ())
  in
  let* soft =
    Gcloud_lwt.all client
      (S.Buckets.list ~project ~prefix:"gcloud-ocaml-check-" ~soft_deleted:true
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
              prerr_endline
                ("gzip check failed: "
                ^
                match e with
                | Gcloud_runtime.Error e ->
                    Format.asprintf "%a" Gcloud_runtime.pp_error e
                | e -> Printexc.to_string e);
              exit 1))
