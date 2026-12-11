(* The descriptor of a method from the plugin's module for it. *)

let make (type req resp k)
    (module R : Ocaml_protoc_plugin.Service.Rpc
      with type Request.t = req
       and type Response.t = resp) (kind : k Gcloud_grpc.Method.kind) :
    (req, resp, k) Gcloud_grpc.Method.t =
  let service =
    match R.package_name with
    | Some p -> p ^ "." ^ R.service_name
    | None -> R.service_name
  in
  let encode v = Ocaml_protoc_plugin.Writer.contents (R.Request.to_proto v) in
  let decode s =
    match R.Response.from_proto (Ocaml_protoc_plugin.Reader.create s) with
    | Ok v -> Ok v
    | Error e -> Error (Ocaml_protoc_plugin.Result.show_error e)
  in
  let m =
    Gcloud_grpc.Method.make ~service ~name:R.method_name ~kind ~encode ~decode
  in
  if Gcloud_grpc.Method.path m <> R.name then
    invalid_arg
      (Printf.sprintf "Gcloud_proto_bigquery_storage: %s is %s for the plugin"
         (Gcloud_grpc.Method.path m)
         R.name);
  m
