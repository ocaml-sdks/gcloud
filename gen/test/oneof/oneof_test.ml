(* Proto oneof groups as unions: the generated types, values decoded and
   encoded back, constructors, patches, and the bodies the PATCH methods
   send. Every input is a literal: the test ends. *)

module P = Gcloud_oneoftest_v1
module T = P.Thing
module N = P.Node

let json j =
  match Jsont_bytesrw.encode_string Jsont.json j with
  | Ok s -> s
  | Error e -> "error: " ^ e

let encode c v =
  match Jsont_bytesrw.encode_string c v with
  | Ok s -> s
  | Error e -> "error: " ^ e

let body what op =
  match Openapi_runner.to_http ~base_url:"https://x/" ~auth:(Headers []) op with
  | r ->
      Printf.printf "%s: %s %s %s\n" what r.meth r.url
        (Option.value ~default:"(no body)" r.body)
  | exception Invalid_argument m ->
      Printf.printf "%s: Invalid_argument %s\n" what m

let section f first last =
  let lines =
    String.split_on_char '\n' (In_channel.with_open_bin f In_channel.input_all)
  in
  let rec drop = function
    | [] -> []
    | l :: r as all ->
        if String.starts_with ~prefix:first l then all else drop r
  in
  let rec take = function
    | [] -> []
    | l :: r -> if String.starts_with ~prefix:last l then [ l ] else l :: take r
  in
  List.iter print_endline
    (match drop lines with [] -> [] | l :: r -> l :: take r)

let time s =
  match Ptime.of_rfc3339 s with Ok (t, _, _) -> t | Error _ -> assert false

let span s = Ptime.Span.of_int_s s
let opt f = function None -> "-" | Some v -> f v

(* The groups of a decoded Thing, by constructor. *)
let groups (t : T.t) =
  Printf.sprintf
    "expiration=%s source=%s retries=%s kind=%s result=%s type=%s origin=%s \
     status=%s only_one=%s spare=%s region=%s zone=%s unannotated=%s"
    (opt
       (function
         | T.Expire_time t -> "Expire_time " ^ Ptime.to_rfc3339 t
         | Ttl s -> Format.asprintf "Ttl %a" Ptime.Span.pp s)
       t.expiration)
    (opt
       (function
         | T.Gcs_uri s -> Printf.sprintf "Gcs_uri %S" s
         | Blob b -> "Blob " ^ encode P.Blob.jsont b
         | Size n -> Printf.sprintf "Size %LdL" n)
       t.source)
    (opt
       (function
         | T.Max_retries n -> Printf.sprintf "Max_retries %d" n
         | No_retry b -> Printf.sprintf "No_retry %b" b)
       t.retries)
    (opt
       (function
         | T.Null_value -> "Null_value"
         | String_value s -> Printf.sprintf "String_value %S" s
         | List_value l -> Printf.sprintf "List_value (%d)" (List.length l)
         | Struct_value m ->
             Printf.sprintf "Struct_value (%d)"
               (Gcloud_runtime.String_map.cardinal m))
       t.kind)
    (opt
       (function
         | T.Error s -> "Error " ^ encode P.Status.jsont s
         | Response _ -> "Response")
       t.result)
    (opt
       (function
         | T.By_user s -> "By_user " ^ s | By_group s -> "By_group " ^ s)
       t.type_)
    (opt
       (function
         | T.Created_by s -> "Created_by " ^ s
         | Created_from s -> "Created_from " ^ s)
       t.origin)
    (opt
       (function
         | T.Code c -> "Code " ^ P.Thing_code.to_string c
         | Detail s -> Printf.sprintf "Detail %S" s)
       t.status)
    (opt Fun.id t.only_one) (opt Fun.id t.spare) (opt Fun.id t.region)
    (opt Fun.id t.zone) (opt Fun.id t.unannotated)

let decode what s =
  match Jsont_bytesrw.decode_string T.jsont s with
  | Ok t ->
      Printf.printf "%s: %s\n  %s\n  encoded back: %s\n" what s (groups t)
        (encode T.jsont t)
  | Error _ -> Printf.printf "%s: %s\n  error (as for any member)\n" what s

let rec node (n : N.t) =
  Printf.sprintf "{%s%s}"
    (if n.label = "" then "" else n.label ^ " ")
    (opt
       (function N.Leaf s -> "Leaf " ^ s | Node n -> "Node " ^ node n)
       n.kind)

let () =
  print_endline "== report";
  print_string (In_channel.with_open_bin "gen.log" In_channel.input_all);
  print_endline "== unions in the --names file";
  List.iter
    (fun l -> if String.starts_with ~prefix:"+oneof" l then print_endline l)
    (String.split_on_char '\n'
       (In_channel.with_open_bin "oneoftest.names" In_channel.input_all));
  print_endline "== interfaces";
  section "schemas_things.mli" "module Thing : sig" "  val jsont";
  section "schemas_things.mli" "  val make :" "    t";
  section "schemas_things.mli" "  val patch :" "    patch";
  section "schemas_things.mli" "module Node : sig" "  val jsont"

let () =
  print_endline "== decoding";
  decode "none" {|{"name":"a"}|};
  decode "one" {|{"ttl":"3.5s"}|};
  decode "one" {|{"expireTime":"2026-12-03T10:00:00Z"}|};
  decode "one, a message" {|{"blob":{"contentType":"text/plain"}}|};
  decode "one, int64" {|{"size":"9007199254740993"}|};
  decode "several (invalid): the first in the members' order is kept"
    {|{"ttl":"1s","expireTime":"2026-12-03T10:00:00Z","gcsUri":"gs://b/o","size":"1"}|};
  decode "null alternatives are absent" {|{"expireTime":null,"ttl":"2s"}|};
  decode "all null" {|{"expireTime":null,"ttl":null}|};
  decode "zeros are values (oneof members have presence)"
    {|{"maxRetries":0,"gcsUri":""}|};
  decode "false" {|{"noRetry":false}|};
  decode "NullValue: null is the value" {|{"nullValue":null}|};
  decode "NullValue as a string" {|{"nullValue":"NULL_VALUE"}|};
  decode "ListValue" {|{"listValue":[1,"a",null]}|};
  decode "Struct" {|{"structValue":{"a":1}}|};
  decode "result" {|{"error":{"code":5,"message":"not found"}}|};
  decode "result" {|{"response":{"@type":"x"}}|};
  decode
    "unknown alternative (not in the document): skipped, as any unknown member"
    {|{"ttlDays":3}|};
  decode "unknown alternative and a known one" {|{"ttlDays":3,"ttl":"4s"}|};
  decode "read-only alternatives" {|{"byGroup":"g","createdFrom":"f"}|};
  decode "an enum alternative" {|{"code":"FAILED"}|};
  decode "an enum alternative at its value 0 (present: sent back)"
    {|{"code":"CODE_UNSPECIFIED"}|};
  decode "an enum alternative, unknown value" {|{"code":"NEW_CODE"}|};
  decode "outside groups" {|{"onlyOne":"o","spare":"s","unannotated":"u"}|};
  decode "a partial group (placement, cluster missing): options"
    {|{"region":"r","zone":"z"}|};
  decode "wrong type in an alternative" {|{"ttl":true}|};
  List.iter
    (fun s ->
      match Jsont_bytesrw.decode_string N.jsont s with
      | Ok n ->
          Printf.printf "node: %s\n  %s\n  encoded back: %s\n" s (node n)
            (encode N.jsont n)
      | Error _ -> Printf.printf "node: %s\n  error\n" s)
    [
      {|{"label":"a","node":{"label":"b","node":{"leaf":"c"}}}|};
      {|{"leaf":"x","node":{"leaf":"y"}}|};
    ]

let () =
  print_endline "== encoding";
  let show what t = Printf.printf "%s: %s\n" what (encode T.jsont t) in
  show "make" (T.make ());
  show "make ~expiration:(Ttl 90s)" (T.make ~expiration:(Ttl (span 90)) ());
  show "make ~expiration:(Expire_time _)"
    (T.make ~expiration:(Expire_time (time "2026-12-03T10:00:00Z")) ());
  show "make ~retries:(Max_retries 0) ~source:(Gcs_uri \"\")"
    (T.make ~retries:(Max_retries 0) ~source:(Gcs_uri "") ());
  show "make ~kind:Null_value" (T.make ~kind:Null_value ());
  show "make ~status:(Code CODE_UNSPECIFIED)"
    (T.make ~status:(Code CODE_UNSPECIFIED) ());
  show "make ~result:(Error _)"
    (T.make ~result:(Error (P.Status.make ~code:5 ~message:"m" ())) ());
  show "make ~tree:(Node (Leaf _))"
    (T.make ~tree:(N.make ~kind:(Node (N.make ~kind:(Leaf "l") ())) ()) ());
  show "a record literal"
    { (T.make ()) with name = "n"; source = Some (Size 3L) }

let () =
  print_endline "== patches";
  let show what (p : T.patch) =
    Printf.printf "%s: %s\n" what (json (p :> Jsont.json))
  in
  show "patch ~expiration:(Some (Ttl 3s))"
    (T.patch ~expiration:(Some (Ttl (span 3))) ());
  show "patch ~expiration:None" (T.patch ~expiration:None ());
  show "patch ~kind:(Some Null_value)" (T.patch ~kind:(Some Null_value) ());
  show "patch ~kind:None" (T.patch ~kind:None ());
  show "patch ~type_:(Some (By_group _)) (read-only: only removes the others)"
    (T.patch ~type_:(Some (By_group "g")) ());
  show "patch ~type_:(Some (By_user _))"
    (T.patch ~type_:(Some (By_user "u")) ());
  let before =
    T.make ~expiration:(Expire_time (time "2026-12-03T10:00:00Z")) ()
  in
  show "patch_of ~before:(Expire_time _) (Ttl _)"
    (T.patch_of ~before { before with expiration = Some (Ttl (span 3)) });
  show "patch_of ~before:(Expire_time _) (no expiration)"
    (T.patch_of ~before { before with expiration = None });
  show "patch_of (origin read-only, by_group read-only)"
    (T.patch_of
       (T.make ~origin:(Created_by "u") ~type_:(By_group "g") ~name:"n" ()))

let () =
  print_endline "== bodies";
  let name = "things/t" in
  body "patch (merge patch)"
    (P.Things.patch ~name
       ~body:(T.patch ~expiration:(Some (Ttl (span 5))) ~source:None ())
       ());
  body "update (field mask: unchanged, the mask names JSON members)"
    (P.Things.update ~name ~update_mask:[ "ttl"; "expireTime" ]
       ~body:(T.make ~expiration:(Ttl (span 5)) ())
       ())
