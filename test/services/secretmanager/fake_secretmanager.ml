(* An in-memory Secret Manager behind Fake_api: secrets, versions (data,
   CRC32C, state), pages of one item, labels patched with updateMask; and
   a switch to corrupt the CRC32C of accessed data. *)

module V1 = Gcloud_secretmanager_v1
module F = Fake_api
module G = Gcloud_runtime

type version = {
  num : int;
  data : string;
  crc : int64;
  mutable state : V1.Secret_version_state.t;
}

type secret = { mutable meta : V1.Secret.t; mutable versions : version list }

type t = {
  secrets : (string, secret) Hashtbl.t;
  mutable corrupt : bool;  (** Access answers a wrong CRC32C. *)
  mutable lose : string option;
      (** The next request of this verb is performed, its answer lost
          (503). *)
}

let create () = { secrets = Hashtbl.create 7; corrupt = false; lose = None }

let encode c v =
  match Jsont_bytesrw.encode_string c v with Ok s -> s | Error e -> failwith e

let decode c s =
  match Jsont_bytesrw.decode_string c s with Ok v -> v | Error e -> failwith e

let error code message status =
  F.json ~status:code
    (Printf.sprintf {|{"error":{"code":%d,"message":"%s","status":"%s"}}|} code
       message status)

let not_found () = error 404 "not found" "NOT_FOUND"

let split_target t =
  match String.index_opt t '?' with
  | None -> (t, [])
  | Some i ->
      ( String.sub t 0 i,
        List.filter_map
          (fun kv ->
            match String.index_opt kv '=' with
            | Some j ->
                Some
                  ( String.sub kv 0 j,
                    String.sub kv (j + 1) (String.length kv - j - 1) )
            | None -> None)
          (String.split_on_char '&'
             (String.sub t (i + 1) (String.length t - i - 1))) )

let version_json s v =
  encode V1.Secret_version.jsont
    (V1.Secret_version.make
       ~name:(Printf.sprintf "%s/versions/%d" s v.num)
       ~state:v.state ~client_specified_payload_checksum:true ())

(* One item per page: the token is the index of the next. *)
let page member to_json items query =
  let start =
    Option.value ~default:0
      (Option.bind (List.assoc_opt "pageToken" query) int_of_string_opt)
  in
  let item = List.nth_opt items start in
  let next =
    if start + 1 < List.length items then
      Printf.sprintf {|,"nextPageToken":"%d"|} (start + 1)
    else ""
  in
  F.json
    (Printf.sprintf {|{"%s":[%s]%s}|} member
       (match item with Some i -> to_json i | None -> "")
       next)

let handle t (r : F.request) =
  let path, query = split_target r.target in
  let path =
    if String.starts_with ~prefix:"/v1/" path then
      String.sub path 4 (String.length path - 4)
    else path
  in
  let verb, path =
    match String.rindex_opt path ':' with
    | Some i ->
        ( String.sub path (i + 1) (String.length path - i - 1),
          String.sub path 0 i )
    | None -> ("", path)
  in
  let segs = String.split_on_char '/' path in
  let secret_of segs = String.concat "/" segs in
  let find s = Hashtbl.find_opt t.secrets s in
  match (r.meth, segs, verb) with
  | ( "POST",
      ( [ "projects"; _; "secrets" ]
      | [ "projects"; _; "locations"; _; "secrets" ] ),
      "" ) -> (
      let id = Option.value ~default:"" (List.assoc_opt "secretId" query) in
      let name = path ^ "/" ^ id in
      match find name with
      | Some _ -> error 409 "exists" "ALREADY_EXISTS"
      | None ->
          let s = decode V1.Secret.jsont r.body in
          let meta = { s with name } in
          Hashtbl.replace t.secrets name { meta; versions = [] };
          F.json (encode V1.Secret.jsont meta))
  | ( "GET",
      ( [ "projects"; _; "secrets" ]
      | [ "projects"; _; "locations"; _; "secrets" ] ),
      "" ) ->
      let l =
        Hashtbl.fold
          (fun n s acc ->
            if String.starts_with ~prefix:path n then s.meta :: acc else acc)
          t.secrets []
      in
      let l = List.sort (fun (a : V1.Secret.t) b -> compare a.name b.name) l in
      page "secrets" (encode V1.Secret.jsont) l query
  | ( m,
      ( [ "projects"; _; "secrets"; _ ]
      | [ "projects"; _; "locations"; _; "secrets"; _ ] ),
      verb ) -> (
      let name = secret_of segs in
      match (find name, m, verb) with
      | None, _, _ -> not_found ()
      | Some s, "GET", "" -> F.json (encode V1.Secret.jsont s.meta)
      | Some _, "DELETE", "" ->
          Hashtbl.remove t.secrets name;
          F.json "{}"
      | Some s, "PATCH", "" ->
          let b = decode V1.Secret.jsont r.body in
          if List.assoc_opt "updateMask" query <> Some "labels" then
            error 400 "mask" "INVALID_ARGUMENT"
          else (
            s.meta <- { s.meta with labels = b.labels };
            F.json (encode V1.Secret.jsont s.meta))
      | Some s, "POST", "addVersion" ->
          let b = decode V1.Add_secret_version_request.jsont r.body in
          let p = Option.get b.payload in
          let crc = Gcloud_secretmanager.crc32c p.data in
          if p.data_crc32c <> Some crc then
            error 400 "checksum" "INVALID_ARGUMENT"
          else
            let v =
              {
                num = List.length s.versions + 1;
                data = p.data;
                crc;
                state = ENABLED;
              }
            in
            s.versions <- v :: s.versions;
            F.json (version_json name v)
      | _ -> error 400 "bad request" "INVALID_ARGUMENT")
  | ( "GET",
      ( [ "projects"; _; "secrets"; _; "versions" ]
      | [ "projects"; _; "locations"; _; "secrets"; _; "versions" ] ),
      "" ) -> (
      let name =
        secret_of (List.filteri (fun i _ -> i < List.length segs - 1) segs)
      in
      match find name with
      | None -> not_found ()
      | Some s -> page "versions" (version_json name) s.versions query)
  | ( m,
      ( [ "projects"; _; "secrets"; _; "versions"; v ]
      | [ "projects"; _; "locations"; _; "secrets"; _; "versions"; v ] ),
      verb ) -> (
      let name =
        secret_of (List.filteri (fun i _ -> i < List.length segs - 2) segs)
      in
      let version s =
        match (v, s.versions) with
        | "latest", x :: _ -> Some x
        | n, l -> List.find_opt (fun x -> string_of_int x.num = n) l
      in
      match find name with
      | None -> not_found ()
      | Some s -> (
          match (version s, m, verb) with
          | None, _, _ -> not_found ()
          | Some x, "GET", "" -> F.json (version_json name x)
          | Some x, "GET", "access" ->
              if x.state <> ENABLED then
                error 400 "version disabled" "FAILED_PRECONDITION"
              else
                F.json
                  (encode V1.Access_secret_version_response.jsont
                     (V1.Access_secret_version_response.make
                        ~name:(Printf.sprintf "%s/versions/%d" name x.num)
                        ~payload:
                          (V1.Secret_payload.make ~data:x.data
                             ~data_crc32c:
                               (if t.corrupt then Int64.logxor x.crc 1L
                                else x.crc)
                             ())
                        ()))
          | Some x, "POST", ("enable" | "disable" | "destroy") ->
              if x.state = DESTROYED then
                error 400 "destroyed" "FAILED_PRECONDITION"
              else (
                x.state <-
                  (match verb with
                  | "enable" -> ENABLED
                  | "disable" -> DISABLED
                  | _ -> DESTROYED);
                if t.lose = Some verb then (
                  t.lose <- None;
                  error 503 "unavailable" "UNAVAILABLE")
                else F.json (version_json name x))
          | _ -> error 400 "bad request" "INVALID_ARGUMENT"))
  | _ -> not_found ()
