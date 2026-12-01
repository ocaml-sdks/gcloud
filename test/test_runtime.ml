(* Gcloud_runtime without network: errors as the runners report them,
   credentials, and the URLs of generated operations. *)

module S = Gcloud_storage_v1
module P = Gcloud_pubsub_v1

(* An error response, through the runners' decoding (Cloudflare_runtime) and
   Gcloud_runtime's. *)
let error ~status body =
  let op = S.Buckets.get ~bucket:"b" () in
  match Cloudflare_runtime.of_http op ~status body with
  | Ok _ -> print_endline "ok?!"
  | Error e -> (
      match Gcloud_runtime.of_runner_error e with
      | Gcloud_runtime.Api a as e ->
          Format.printf "%a@.  status %s, %d details, %d errors@."
            Gcloud_runtime.pp_error e
            (Option.value ~default:"-" a.status)
            (List.length a.details) (List.length a.errors)
      | e -> Format.printf "%a@." Gcloud_runtime.pp_error e)

let request ?base_url ?(auth = Gcloud_runtime.Anonymous) ?user_agent op =
  let r =
    Cloudflare_runtime.to_http ?base_url
      ~auth:(Gcloud_runtime.runner_auth ?user_agent auth)
      (Gcloud_runtime.authorize auth op)
  in
  Printf.printf "%s %s\n" r.meth r.url;
  List.iter
    (fun (k, v) ->
      (* Versions vary. *)
      let ua = Gcloud_runtime.user_agent in
      let v =
        if k = "User-Agent" && String.ends_with ~suffix:ua v then
          String.sub v 0 (String.length v - String.length ua) ^ "GCLOUD"
        else v
      in
      Printf.printf "  %s: %s\n" k v)
    r.headers

let () =
  print_endline "== errors";
  (* Storage, missing bucket (older form). *)
  error ~status:404
    {|{"error":{"code":404,"message":"The specified bucket does not exist.","errors":[{"message":"The specified bucket does not exist.","domain":"global","reason":"notFound"}]}}|};
  (* Discovery, invalid API key (google.rpc.Status, with details). *)
  error ~status:400
    {|{"error":{"code":400,"message":"API key not valid. Please pass a valid API key.","status":"INVALID_ARGUMENT","details":[{"@type":"type.googleapis.com/google.rpc.ErrorInfo","reason":"API_KEY_INVALID","domain":"googleapis.com","metadata":{"service":"discovery.googleapis.com"}},{"@type":"type.googleapis.com/google.rpc.LocalizedMessage","locale":"en-US","message":"API key not valid. Please pass a valid API key."}]}}|};
  (* Without code: the HTTP status. *)
  error ~status:503 {|{"error":{"message":"Service unavailable"}}|};
  (* Not Google's form. *)
  error ~status:404 "<html><body>Not Found</body></html>";
  print_endline "== requests";
  request
    (S.Objects.get ~bucket:"gcp-public-data-landsat"
       ~object_:"LC08/01/index.csv" ());
  request ~base_url:"http://localhost:4443"
    (S.Buckets.list ~project:"p" ~max_results:2 ());
  request ~auth:(Gcloud_runtime.Bearer "ya29.token") ~user_agent:"my-app/1.0"
    (P.Projects.Topics.get ~topic:"projects/p/topics/t" ());
  request ~auth:(Gcloud_runtime.Api_key "AIza")
    (P.Projects.Topics.list ~project:"projects/p" ~page_size:10 ())
