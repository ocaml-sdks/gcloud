(* live_lwt: the Discovery API and a public bucket, anonymously, with the
   Lwt runner (curl backend). Errors on purpose: a missing bucket (Storage's
   older error form), Pub/Sub without credentials, and an invalid API key
   (with an ErrorInfo detail on Discovery, the older form on Storage). *)

module D = Gcloud_discovery_v1
module S = Gcloud_storage_v1
module P = Gcloud_pubsub_v1

let ( let* ) = Lwt.bind
let bucket = "gcp-public-data-landsat"

let expect_error what f =
  Lwt.catch
    (fun () ->
      let* _ = f () in
      Lwt.return (Printf.printf "%s: no error?!\n" what))
    (function
      | Gcloud_runtime.Error e ->
          Lwt.return (Format.printf "%s: %a@." what Gcloud_runtime.pp_error e)
      | e -> Lwt.fail e)

let names (p : (_, S.Object.t) Gcloud_runtime.Page.t) =
  List.iter
    (fun (o : S.Object.t) ->
      Printf.printf "  %s (%s bytes)\n"
        (Option.value ~default:"?" o.name)
        (Option.fold ~none:"?" ~some:Int64.to_string o.size))
    p.items

let () =
  let client = Gcloud_lwt.Client.make Gcloud_runtime.Anonymous in
  Lwt_main.run
    (let* (l : D.Directory_list.t) =
       Gcloud_lwt.run client (D.Apis.list ~preferred:true ())
     in
     let items = Option.value ~default:[] l.items in
     Printf.printf "discovery.apis.list ~preferred:true: %d APIs\n"
       (List.length items);
     List.iter
       (fun (a : D.Directory_list_items_item.t) ->
         match a.id with
         | Some ("discovery:v1" | "storage:v1" | "pubsub:v1") ->
             Printf.printf "  %s: %s\n" (Option.get a.id)
               (Option.value ~default:"" a.title)
         | _ -> ())
       items;
     let* p1 =
       Gcloud_lwt.run client
         (S.Objects.list ~bucket
            ~max_results:(Gcloud_runtime.Uint32.of_int_exn 3)
            ())
     in
     Printf.printf "storage.objects.list %s, page 1:\n" bucket;
     names p1;
     let* () =
       match p1.next_page_token with
       | None -> Lwt.return (print_endline "  (no next page?!)")
       | Some page_token ->
           let* p2 =
             Gcloud_lwt.run client
               (S.Objects.list ~bucket
                  ~max_results:(Gcloud_runtime.Uint32.of_int_exn 3)
                  ~page_token ())
           in
           print_endline "page 2 (pageToken):";
           names p2;
           Lwt.return_unit
     in
     let* () =
       expect_error "missing bucket" (fun () ->
           Gcloud_lwt.run client
             (S.Objects.list ~bucket:"gcloud-ocaml-no-such-bucket-4f1c"
                ~max_results:(Gcloud_runtime.Uint32.of_int_exn 1)
                ()))
     in
     (* Reserved expansion: {+project} keeps its slash; a wrong path would
        give a 404, an anonymous call to the right one a 403. *)
     let* () =
       expect_error "pubsub.projects.topics.list, anonymous" (fun () ->
           Gcloud_lwt.run client
             (P.Projects.Topics.list ~project:"projects/gcloud-ocaml-check" ()))
     in
     let bad_key =
       Gcloud_lwt.Client.make (Gcloud_runtime.Api_key "not-a-valid-key")
     in
     let* () =
       expect_error "invalid API key, discovery" (fun () ->
           Gcloud_lwt.run bad_key (D.Apis.list ~name:"storage" ()))
     in
     expect_error "invalid API key, storage" (fun () ->
         Gcloud_lwt.run bad_key
           (S.Objects.list ~bucket
              ~max_results:(Gcloud_runtime.Uint32.of_int_exn 1)
              ())))
