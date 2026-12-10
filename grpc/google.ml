let request_params = function
  | [] -> invalid_arg "Gcloud_grpc.Google.request_params: no parameter"
  | params ->
      List.iter
        (fun (k, _) ->
          if
            k = ""
            || not
                 (String.for_all
                    (function
                      | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' | '.' -> true
                      | _ -> false)
                    k)
          then
            invalid_arg
              (Printf.sprintf
                 "Gcloud_grpc.Google.request_params: malformed name %S" k))
        params;
      ( "x-goog-request-params",
        String.concat "&"
          (List.map (fun (k, v) -> k ^ "=" ^ Percent.encode_param v) params) )

let ocaml_version =
  (* "5.4.0+dev" -> "5.4.0" *)
  match String.index_opt Sys.ocaml_version '+' with
  | Some i -> String.sub Sys.ocaml_version 0 i
  | None -> Sys.ocaml_version

let api_client ?(extra = []) () =
  let v = Gcloud_runtime.version in
  ( "x-goog-api-client",
    String.concat " "
      ([ "gl-ocaml/" ^ ocaml_version; "gccl/" ^ v; "grpc/" ^ v ] @ extra) )

let user_agent = "gcloud-ocaml-grpc/" ^ Gcloud_runtime.version
