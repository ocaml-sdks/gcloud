(* Gcloud_storage without I/O: SHA-256, V4 signed URLs against Google's
   conformance vectors (v4_signatures.json, signed with the dummy key of
   the same repository), names and URIs, error recognisers. *)

module St = Gcloud_storage
module Su = Gcloud_storage.Signed_url

let pr fmt = Printf.printf (fmt ^^ "\n%!")
let read_file f = In_channel.with_open_bin f In_channel.input_all

(* SHA-256: NIST's examples, and lengths around the block boundaries
   (expected values from Python's hashlib). *)
let sha256 () =
  pr "SHA-256";
  let pattern n = String.init n (fun i -> Char.chr (((i * 7) + 3) mod 256)) in
  List.iter
    (fun (what, s, want) ->
      let got = Su.hex (Su.sha256 s) in
      pr "  %s: %s" what (if got = want then "ok" else "FAILED " ^ got))
    ([
       ( "abc",
         "abc",
         "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" );
       ( "448 bits",
         "abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq",
         "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1" );
       ( "a million a",
         String.make 1_000_000 'a',
         "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0" );
     ]
    @ List.map
        (fun (n, h) -> (Printf.sprintf "%d bytes" n, pattern n, h))
        [
          (0, "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855");
          (1, "084fed08b978af4d7d196a7446a86b58009e636b611db16211b65a9aadff29c5");
          ( 55,
            "e7313d333c272e639f790978283f9eb392e843d0f29b7016828bb1daa4aac70b"
          );
          ( 56,
            "4324d65f3c103567f5589c710bc08f8523f929a9272e3af36fc968e52abc6c27"
          );
          ( 63,
            "81c80242132f230c3bd41b3e63bbcff16107339549214a99614ff26664625055"
          );
          ( 64,
            "39e3d7b6b5d075d37d053ad89b24b41bef4f3c29760c84447cab3f3be1882241"
          );
          ( 65,
            "aacca6ff74fdbb296d165a45cecfa04e5127bc008770fbbdd48006f2d2fae95e"
          );
          ( 119,
            "9ce7368e4daf32341631b492e80359dc9f594b48453cd0dd5bf0b19279cc177e"
          );
          ( 120,
            "7836b787757e95e58b3ca5aec90b1b004e8deba1e50e9675af9cabf1a13a04b5"
          );
          ( 127,
            "a8d23e75d936f303d248888d9b165ee543f4cbafcad3c9dd2a79bd84faa11d07"
          );
          ( 128,
            "d2742f1f4ac6bb7ca2b239ee18402ba8b3f9f8e652d2a72973c2b9ba11c08cf6"
          );
          ( 1000,
            "1e9bc38cbf860b9ec31918b065f9b52476c549a782e0e7990bed8ce3868d2371"
          );
        ])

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
         (Openapi_runtime.Unexpected
            { status; reason = "r"; body = "Not Found" }))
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
             (Openapi_runtime.Rate_limited
                {
                  error =
                    Openapi_runtime.Unexpected
                      { status = 429; reason = "r"; body = "" };
                  retry_after = None;
                  reset = None;
                  headers = [];
                })) );
      ( "Transport",
        Gcloud_runtime.Error
          (Gcloud_runtime.Other (Openapi_runtime.Transport "x")) );
      ("Not_found", Not_found);
    ]

let () =
  sha256 ();
  vectors ();
  names ();
  errors ()
