(* Examples of doc/getting-started.md. *)

module Anonymous = struct
  (* BEGIN anonymous *)
  let main () =
    let open Lwt.Syntax in
    let client = Gcloud_lwt.Client.make Gcloud_runtime.Anonymous in
    let* page =
      Gcloud_lwt.run client
        (Gcloud_storage_v1.Objects.list ~bucket:"gcp-public-data-landsat"
           ~max_results:3 ())
    in
    List.iter
      (fun (o : Gcloud_storage_v1.Object.t) ->
        print_endline (Option.value o.name ~default:"?"))
      page.items;
    Lwt.return ()
  (* END anonymous *)
end

module Async_example = struct
  (* BEGIN async *)
  open Async

  let main () =
    Gcloud_async.Client.default () >>= fun client ->
    Gcloud_async.Client.project client >>= fun project ->
    Gcloud_async.all client
      (Gcloud_pubsub_v1.Projects.Topics.list
         ~project:("projects/" ^ Option.get project)
         ())
    >>| List.iter (fun (t : Gcloud_pubsub_v1.Topic.t) -> print_endline t.name)
  (* END async *)
end

module Http_client = struct
  (* BEGIN http-client *)
  (* More connections per host; plain http to any host, as the client made
     by default, so that ~allow_http alone decides. *)
  let more_connections () =
    Openapi_lwt_navette.set_client
      (Httpc_lwt.create
         ~config:
           {
             Httpc.Client.default_config with
             max_connections = 16;
             cleartext = Cleartext_anywhere;
           }
         ())
  (* END http-client *)
end

module Errors = struct
  (* BEGIN errors *)
  let exists client ~bucket =
    Lwt.catch
      (fun () ->
        let open Lwt.Syntax in
        let+ _ =
          Gcloud_lwt.run client (Gcloud_storage_v1.Buckets.get ~bucket ())
        in
        true)
      (function
        | Gcloud_runtime.Error (Api { code = 404; _ }) -> Lwt.return false
        | e -> Lwt.fail e)
  (* END errors *)
end
