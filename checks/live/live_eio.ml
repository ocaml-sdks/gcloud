(* live_eio: the Discovery API and a public bucket, anonymously, with the
   Eio runner; and Storage's own Discovery document, decoded with the
   generated types. *)

module D = Gcloud_discovery_v1
module S = Gcloud_storage_v1

let () =
  Eio_main.run @@ fun env ->
  let conn =
    Gcloud_eio.conn ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env) ()
  in
  let client = Gcloud_eio.Client.make Gcloud_runtime.Anonymous conn in
  let l = Gcloud_eio.run client (D.Apis.list ~name:"storage" ()) in
  Printf.printf "discovery.apis.list ~name:storage:";
  List.iter
    (fun (a : D.Directory_list_items_item.t) ->
      Printf.printf " %s" (Option.value ~default:"?" a.id))
    (Option.value ~default:[] l.items);
  print_newline ();
  let r =
    Gcloud_eio.run client (D.Apis.get_rest ~api:"storage" ~version:"v1" ())
  in
  let count m =
    Option.fold ~none:0 ~some:Gcloud_runtime.String_map.cardinal m
  in
  Printf.printf
    "discovery.apis.getRest storage v1: revision %s, %d schemas, %d resources, \
     root %s\n"
    (Option.value ~default:"?" r.revision)
    (count r.schemas) (count r.resources)
    (Option.value ~default:"?" r.root_url);
  let p =
    Gcloud_eio.run client
      (S.Objects.list ~bucket:"gcp-public-data-landsat" ~delimiter:"/"
         ~max_results:(Gcloud_runtime.Uint32.of_int_exn 5)
         ())
  in
  Printf.printf
    "storage.objects.list gcp-public-data-landsat ~delimiter:/: prefixes %s\n"
    (String.concat " " (Option.value ~default:[] p.response.prefixes));
  try
    ignore
      (Gcloud_eio.run client
         (S.Buckets.get ~bucket:"gcloud-ocaml-no-such-bucket-4f1c" ()))
  with Gcloud_runtime.Error e ->
    Format.printf "missing bucket: %a@." Gcloud_runtime.pp_error e
