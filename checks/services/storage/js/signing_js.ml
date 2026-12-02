(* V4 signing under js_of_ocaml: the canonical request and the string to
   sign of each conformance vector (the file given), as
   test/services/storage/test_storage_pure.ml checks them natively. *)

module Su = Gcloud_storage.Signed_url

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

let pairs j k =
  match get j [ k ] with
  | Some (Jsont.Object (ms, _)) ->
      List.filter_map
        (fun ((n, _), v) ->
          match v with Jsont.String (s, _) -> Some (n, s) | _ -> None)
        ms
  | _ -> []

let () =
  let file = Sys.argv.(1) in
  let j =
    match
      Jsont_bytesrw.decode_string Jsont.json
        (In_channel.with_open_bin file In_channel.input_all)
    with
    | Ok j -> j
    | Error e -> failwith e
  in
  let cases =
    match get j [ "signingV4Tests" ] with
    | Some (Jsont.Array (l, _)) -> l
    | _ -> []
  in
  let ok = ref 0 and failed = ref 0 in
  List.iter
    (fun c ->
      let d = Option.get (str c "description") in
      (* As natively: the same mapping of the client configuration. *)
      if d <> "Universe domain with virtual hosted style" then begin
        let style =
          match str c "urlStyle" with
          | Some "VIRTUAL_HOSTED_STYLE" -> Su.Virtual_hosted
          | Some "BUCKET_BOUND_HOSTNAME" ->
              Su.Bucket_bound (Option.get (str c "bucketBoundHostname"))
          | _ -> Su.Path
        in
        let strip e =
          match String.index_opt e ':' with
          | Some i when String.length e > i + 2 && String.sub e i 3 = "://" ->
              ( Some (String.sub e 0 i),
                String.sub e (i + 3) (String.length e - i - 3) )
          | _ -> (None, e)
        in
        let s, host =
          match
            (str c "hostname", str c "clientEndpoint", str c "emulatorHostname")
          with
          | Some h, _, _ -> (None, Some h)
          | None, Some e, _ | None, None, Some e ->
              let s, h = strip e in
              (s, Some h)
          | _ -> (None, None)
        in
        let scheme = match str c "scheme" with Some s -> Some s | None -> s in
        let meth =
          match str c "method" with
          | Some "PUT" -> `PUT
          | Some "POST" -> `POST
          | _ -> `GET
        in
        let now =
          match Ptime.of_rfc3339 (Option.get (str c "timestamp")) with
          | Ok (t, _, _) -> t
          | Error _ -> failwith "timestamp"
        in
        let expires =
          match get c [ "expiration" ] with
          | Some (Jsont.Number (f, _)) -> int_of_float f
          | _ -> 0
        in
        let p =
          Su.prepare ~meth ?scheme ?host
            ?universe_domain:(str c "universeDomain") ~style
            ~headers:(pairs c "headers")
            ~query:(pairs c "queryParameters")
            ~email:
              "test-iam-credentials@dummy-project-id.iam.gserviceaccount.com"
            ~now ~expires
            ~bucket:(Option.get (str c "bucket"))
            ?name:(str c "object") ()
        in
        if
          Some p.canonical_request = str c "expectedCanonicalRequest"
          && Some p.string_to_sign = str c "expectedStringToSign"
        then incr ok
        else (
          incr failed;
          Printf.printf "FAILED: %s\n" d)
      end)
    cases;
  Printf.printf
    "js_of_ocaml: %d vectors ok, %d failed; SHA-256 of a million a: %s\n" !ok
    !failed
    (Su.hex (Su.sha256 (String.make 1_000_000 'a')));
  exit (if !failed = 0 then 0 else 1)
