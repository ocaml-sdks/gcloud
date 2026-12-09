(* Gcloud_storage without I/O: V4 signed URLs against Google's
   conformance vectors (v4_signatures.json, signed with the dummy key of
   the same repository), names and URIs, error recognisers. *)

module St = Gcloud_storage
module Su = Gcloud_storage.Signed_url

let pr fmt = Printf.printf (fmt ^^ "\n%!")
let read_file f = In_channel.with_open_bin f In_channel.input_all

(* The vectors, read as JSON. *)
let rec get j = function
  | [] -> Some j
  | k :: rest -> (
      match j with
      | Jsont.Object (ms, _) ->
          Option.bind
            (List.find_map
               (fun ((n, _), v) -> if n = k then Some v else None)
               ms)
            (fun v -> get v rest)
      | _ -> None)

let str j k =
  match get j [ k ] with Some (Jsont.String (s, _)) -> Some s | _ -> None

let num j k =
  match get j [ k ] with
  | Some (Jsont.Number (f, _)) -> Some (int_of_float f)
  | _ -> None

let pairs j k =
  match get j [ k ] with
  | Some (Jsont.Object (ms, _)) ->
      List.filter_map
        (fun ((n, _), v) ->
          match v with Jsont.String (s, _) -> Some (n, s) | _ -> None)
        ms
  | _ -> []

(* [scheme://host] or [host]. *)
let split_endpoint e =
  match String.index_opt e ':' with
  | Some i when String.length e > i + 2 && String.sub e i 3 = "://" ->
      (Some (String.sub e 0 i), String.sub e (i + 3) (String.length e - i - 3))
  | _ -> (None, e)

let sign =
  match
    Gcloud_auth.File.of_string
      (read_file "test_service_account.not-a-test.json")
  with
  | Ok (Gcloud_auth.File.Service_account k) -> (
      match Gcloud_auth_service_account.signer k.private_key with
      | Ok f -> fun s -> Result.get_ok (f s)
      | Error e -> failwith e)
  | _ -> failwith "the dummy key"

let vectors () =
  pr "V4 signing vectors";
  let j =
    match
      Jsont_bytesrw.decode_string Jsont.json (read_file "v4_signatures.json")
    with
    | Ok j -> j
    | Error e -> failwith e
  in
  let cases =
    match get j [ "signingV4Tests" ] with
    | Some (Jsont.Array (l, _)) -> l
    | _ -> []
  in
  List.iter
    (fun c ->
      let d = Option.get (str c "description") in
      if d = "Universe domain with virtual hosted style" then
        pr
          "  %s: skipped (its canonical request signs the path style's path, \
           its URL has the virtual-hosted one)"
          d
      else
        let style =
          match str c "urlStyle" with
          | Some "VIRTUAL_HOSTED_STYLE" -> Su.Virtual_hosted
          | Some "BUCKET_BOUND_HOSTNAME" ->
              Su.Bucket_bound (Option.get (str c "bucketBoundHostname"))
          | _ -> Su.Path
        in
        (* The client configuration of Google's libraries, as this
           interface takes it: the host that wins, its scheme. *)
        let endpoint_scheme, host =
          match
            (str c "hostname", str c "clientEndpoint", str c "emulatorHostname")
          with
          | Some h, _, _ -> (None, Some h)
          | None, Some e, _ | None, None, Some e ->
              let s, h = split_endpoint e in
              (s, Some h)
          | None, None, None -> (None, None)
        in
        let scheme =
          match str c "scheme" with Some s -> Some s | None -> endpoint_scheme
        in
        let meth =
          match str c "method" with
          | Some "PUT" -> `PUT
          | Some "POST" -> `POST
          | Some "DELETE" -> `DELETE
          | Some "HEAD" -> `HEAD
          | _ -> `GET
        in
        let now =
          Result.get_ok (Ptime.of_rfc3339 (Option.get (str c "timestamp")))
          |> fun (t, _, _) -> t
        in
        let p =
          Su.prepare ~meth ?scheme ?host
            ?universe_domain:(str c "universeDomain") ~style
            ~headers:(pairs c "headers")
            ~query:(pairs c "queryParameters")
            ~email:
              "test-iam-credentials@dummy-project-id.iam.gserviceaccount.com"
            ~now
            ~expires:(Option.get (num c "expiration"))
            ~bucket:(Option.get (str c "bucket"))
            ?name:(str c "object") ()
        in
        let url = Su.finish p ~signature:(sign p.string_to_sign) in
        let check what got want =
          if Some got = want then None else Some (what, got, want)
        in
        match
          List.filter_map Fun.id
            [
              check "canonical request" p.canonical_request
                (str c "expectedCanonicalRequest");
              check "string to sign" p.string_to_sign
                (str c "expectedStringToSign");
              check "URL" url (str c "expectedUrl");
            ]
        with
        | [] -> pr "  %s: ok" d
        | l ->
            List.iter
              (fun (what, got, want) ->
                pr "  %s: %s FAILED\n    got  %S\n    want %S" d what got
                  (Option.value ~default:"-" want))
              l)
    cases;
  pr "  expires 0: %s"
    (match Su.prepare ~email:"e" ~now:Ptime.epoch ~expires:0 ~bucket:"b" () with
    | _ -> "accepted"
    | exception Invalid_argument _ -> "Invalid_argument");
  pr "  expires 604801: %s"
    (match
       Su.prepare ~email:"e" ~now:Ptime.epoch ~expires:604801 ~bucket:"b" ()
     with
    | _ -> "accepted"
    | exception Invalid_argument _ -> "Invalid_argument")

let show n =
  if String.length n > 40 then Printf.sprintf "(%d bytes)" (String.length n)
  else Printf.sprintf "%S" n

let names () =
  pr "Names and URIs";
  let res = function Ok () -> "ok" | Error e -> "Error: " ^ e in
  List.iter
    (fun n -> pr "  bucket %s: %s" (show n) (res (St.check_bucket_name n)))
    [
      "my-bucket";
      "a.b_c-d";
      "ab";
      "Upper";
      "-dash";
      "dash-";
      String.make 64 'a';
      String.concat "." [ String.make 63 'a'; "b" ];
      "a..b";
      "192.168.5.4";
      "goog-x";
      "my-google-bucket";
      "with space";
    ];
  List.iter
    (fun n -> pr "  object %s: %s" (show n) (res (St.check_object_name n)))
    [
      "a/b/c.txt";
      "";
      String.make 1025 'x';
      "\xff\xfe";
      "a\nb";
      ".";
      "..";
      ".well-known/acme-challenge/x";
      "été/★";
    ];
  List.iter
    (fun u ->
      pr "  %s: %s" u
        (match St.parse_uri u with
        | Ok (b, n) -> Printf.sprintf "Ok (%S, %S)" b n
        | Error e -> "Error: " ^ e))
    [
      "gs://b-1/a/b.txt";
      "gs://b-1";
      "gs://b-1/";
      "s3://b/x";
      "gs://Bucket/x";
      "gs://bucket/a%20b";
    ];
  pr "  uri: %s" (St.uri ~bucket:"b-1" "a/b c");
  pr "  public_url: %s" (St.public_url ~bucket:"b-1" "dir/a b+c?#é.txt");
  pr "  encode_path: %s" (St.encode_path "~a-b_c.d/é%")

let errors () =
  pr "Error recognisers";
  let api code =
    Gcloud_runtime.Error
      (Gcloud_runtime.Api
         { code; message = "m"; status = None; details = []; errors = [] })
  and unexpected status =
    Gcloud_runtime.Error
      (Gcloud_runtime.Other
         (Openapi_runner.Unexpected { status; reason = "r"; body = "Not Found" }))
  in
  List.iter
    (fun (what, e) ->
      pr "  %s: status %s, not found %b, precondition %b, conflict %b" what
        (match St.status e with Some s -> string_of_int s | None -> "-")
        (St.is_not_found e)
        (St.is_precondition_failed e)
        (St.is_conflict e))
    [
      ("Api 404", api 404);
      ("Api 412", api 412);
      ("Api 409", api 409);
      ("Unexpected 404 (a text body)", unexpected 404);
      ("Unexpected 200 (undecodable)", unexpected 200);
      ( "Rate_limited 429",
        Gcloud_runtime.Error
          (Gcloud_runtime.Other
             (Openapi_runner.Rate_limited
                {
                  error =
                    Openapi_runner.Unexpected
                      { status = 429; reason = "r"; body = "" };
                  retry_after = None;
                  reset = None;
                  headers = [];
                })) );
      ( "Transport",
        Gcloud_runtime.Error
          (Gcloud_runtime.Other (Openapi_runner.Transport "x")) );
      ("Not_found", Not_found);
    ]

let () =
  vectors ();
  names ();
  errors ()
