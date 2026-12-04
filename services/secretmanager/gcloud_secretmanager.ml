module V1 = Gcloud_secretmanager_v1
module G = Gcloud_runtime

let is_full name = String.starts_with ~prefix:"projects/" name

(* Ids come from callers: one with a '/', or a full name with a "." or
   ".." segment, would name another resource once the path is resolved
   (curl and fetch remove dot segments; review 2, finding 3). *)
let check_full name =
  if List.exists (fun s -> s = "." || s = "..") (String.split_on_char '/' name)
  then
    invalid_arg
      (Printf.sprintf
         "Gcloud_secretmanager: %S: a name without . or .. segments" name)

let check_id ~what id =
  if id = "" || id = "." || id = ".." || String.contains id '/' then
    invalid_arg
      (Printf.sprintf
         "Gcloud_secretmanager: %S is not a %s id (not empty, no /, not . nor \
          ..; a full name starts with projects/)"
         id what)

let secret_name ?location ~project id =
  if is_full id then (
    check_full id;
    id)
  else (
    check_id ~what:"project" project;
    Option.iter (check_id ~what:"location") location;
    check_id ~what:"secret" id;
    match location with
    | None -> Printf.sprintf "projects/%s/secrets/%s" project id
    | Some l ->
        Printf.sprintf "projects/%s/locations/%s/secrets/%s" project l id)

let version_name secret v =
  if is_full v then (
    check_full v;
    v)
  else (
    check_full secret;
    check_id ~what:"version" v;
    Printf.sprintf "%s/versions/%s" secret v)

let location_of_name name =
  match String.split_on_char '/' name with
  | "projects" :: _ :: "locations" :: l :: _ when l <> "" -> Some l
  | _ -> None

type replication = Automatic | User_managed of string list
type payload = { name : string; data : string; crc32c : int64 option }

let crc32c s =
  Int64.logand
    (Int64.of_int32
       (Gcloud_media.Crc32c.to_int32 (Gcloud_media.Crc32c.string s)))
    0xFFFFFFFFL

let api_status status = function
  | G.Error (Api { status = Some s; _ }) -> s = status
  | _ -> false

let is_not_found = function
  | G.Error (Api { code = 404; _ }) -> true
  | e -> api_status "NOT_FOUND" e

let is_already_exists = function
  | G.Error (Api { code = 409; status = None | Some "ALREADY_EXISTS"; _ }) ->
      true
  | e -> api_status "ALREADY_EXISTS" e

let is_failed_precondition = api_status "FAILED_PRECONDITION"

module type RUNNER = sig
  include G.RUNNER

  val default_project : client -> string option io
end

module type S = sig
  type 'a io
  type client

  val create :
    ?project:string ->
    ?location:string ->
    ?replication:replication ->
    ?labels:(string * string) list ->
    ?ttl:Ptime.Span.t ->
    ?expire_time:Ptime.t ->
    client ->
    string ->
    V1.Secret.t io

  val get_secret :
    ?project:string -> ?location:string -> client -> string -> V1.Secret.t io

  val exists :
    ?project:string -> ?location:string -> client -> string -> bool io

  val update_labels :
    ?project:string ->
    ?location:string ->
    ?etag:string ->
    client ->
    string ->
    (string * string) list ->
    V1.Secret.t io

  val delete :
    ?project:string ->
    ?location:string ->
    ?etag:string ->
    client ->
    string ->
    unit io

  val fold_secrets :
    ?project:string ->
    ?location:string ->
    ?filter:string ->
    ?page_size:int ->
    client ->
    ('a -> V1.Secret.t -> 'a io) ->
    'a ->
    'a io

  val list_secrets_op :
    ?project:string ->
    ?location:string ->
    ?filter:string ->
    ?page_size:int ->
    client ->
    (V1.List_secrets_response.t, V1.Secret.t) G.Page.t G.op io

  val add_version :
    ?project:string ->
    ?location:string ->
    client ->
    string ->
    string ->
    V1.Secret_version.t io

  val access :
    ?project:string ->
    ?location:string ->
    ?version:string ->
    client ->
    string ->
    payload io

  val get :
    ?project:string ->
    ?location:string ->
    ?version:string ->
    client ->
    string ->
    string io

  val get_opt :
    ?project:string ->
    ?location:string ->
    ?version:string ->
    client ->
    string ->
    string option io

  val get_version :
    ?project:string ->
    ?location:string ->
    ?version:string ->
    client ->
    string ->
    V1.Secret_version.t io

  val enable_version :
    ?project:string ->
    ?location:string ->
    ?etag:string ->
    client ->
    string ->
    string ->
    V1.Secret_version.t io

  val disable_version :
    ?project:string ->
    ?location:string ->
    ?etag:string ->
    client ->
    string ->
    string ->
    V1.Secret_version.t io

  val destroy_version :
    ?project:string ->
    ?location:string ->
    ?etag:string ->
    client ->
    string ->
    string ->
    V1.Secret_version.t io

  val fold_versions :
    ?project:string ->
    ?location:string ->
    ?filter:string ->
    ?page_size:int ->
    client ->
    string ->
    ('a -> V1.Secret_version.t -> 'a io) ->
    'a ->
    'a io

  val list_versions_op :
    ?project:string ->
    ?location:string ->
    ?filter:string ->
    ?page_size:int ->
    client ->
    string ->
    (V1.List_secret_versions_response.t, V1.Secret_version.t) G.Page.t G.op io

  val resolve :
    ?project:string -> ?location:string -> client -> string -> string io
end

module Make (R : RUNNER) = struct
  type 'a io = 'a R.io
  type client = R.client

  module H = G.Helpers (R)
  module Secrets = V1.Projects.Secrets
  module Versions = V1.Projects.Secrets.Versions

  let ( let* ) = R.bind

  let project ?project client =
    match project with
    | Some p -> R.return p
    | None -> (
        let* p = R.default_project client in
        match p with
        | Some p -> R.return p
        | None ->
            R.fail
              (Invalid_argument
                 "Gcloud_secretmanager: no project given, and the client knows \
                  none"))

  let guard f = match f () with v -> R.return v | exception e -> R.fail e

  let resolve ?project:p ?location client id =
    if is_full id then guard (fun () -> secret_name ~project:"" id)
    else
      let* project = project ?project:p client in
      guard (fun () -> secret_name ?location ~project id)

  (* The parent of a list or create: [projects/P] or
     [projects/P/locations/L]. *)
  let parent ?project:p ?location client =
    let* project = project ?project:p client in
    guard (fun () ->
        check_id ~what:"project" project;
        Option.iter (check_id ~what:"location") location;
        match location with
        | None -> "projects/" ^ project
        | Some l -> Printf.sprintf "projects/%s/locations/%s" project l)

  let run ?idempotent client op = R.run ?idempotent client op
  let string_map l = G.String_map.of_seq (List.to_seq l)

  (* A full secret name as its parent and id. *)
  let split_secret name =
    if not (is_full name) then None
    else
      match String.rindex_opt name '/' with
      | Some i when String.ends_with ~suffix:"/secrets" (String.sub name 0 i) ->
          Some
            ( String.sub name 0 (i - String.length "/secrets"),
              String.sub name (i + 1) (String.length name - i - 1) )
      | _ -> None

  let replication_of ?replication ?location () =
    match (replication, location) with
    | (None | Some Automatic), None ->
        Ok
          (Some
             (V1.Replication.make
                ~replication:(V1.Replication.Automatic (V1.Automatic.make ()))
                ()))
    | Some (User_managed ls), None ->
        let replicas =
          List.map (fun location -> V1.Replica.make ~location ()) ls
        in
        Ok
          (Some
             (V1.Replication.make
                ~replication:
                  (V1.Replication.User_managed
                     (V1.User_managed.make ~replicas ()))
                ()))
    | None, Some _ -> Ok None
    | Some _, Some _ ->
        Error
          (Invalid_argument
             "Gcloud_secretmanager.create: a regional secret has no replication")

  (* The secret's expiration: a oneof (V1.Secret.expiration). *)
  let expiration_of ?ttl ?expire_time () =
    match (ttl, expire_time) with
    | None, None -> Ok None
    | Some d, None -> Ok (Some (V1.Secret.Ttl d))
    | None, Some t -> Ok (Some (V1.Secret.Expire_time t))
    | Some _, Some _ ->
        Error
          (Invalid_argument
             "Gcloud_secretmanager.create: ttl and expire_time are exclusive")

  let create ?project ?location ?replication ?(labels = []) ?ttl ?expire_time
      client id =
    match
      ( replication_of ?replication ?location (),
        expiration_of ?ttl ?expire_time () )
    with
    | Error e, _ | _, Error e -> R.fail e
    | Ok replication, Ok expiration ->
        let* parent, id =
          match split_secret id with
          | Some pi -> R.return pi
          | None ->
              let* parent = parent ?project ?location client in
              R.return (parent, id)
        in
        let body =
          V1.Secret.make ?replication ~labels:(string_map labels) ?expiration ()
        in
        run client (Secrets.create ~parent ~secret_id:id ~body ())

  let get_secret ?project ?location client id =
    let* name = resolve ?project ?location client id in
    run client (Secrets.get ~name ())

  let catch_not_found f none =
    R.catch f (fun e -> if is_not_found e then R.return none else R.fail e)

  let exists ?project ?location client id =
    catch_not_found
      (fun () ->
        let* _ = get_secret ?project ?location client id in
        R.return true)
      false

  let update_labels ?project ?location ?(etag = "") client id l =
    let* name = resolve ?project ?location client id in
    run client
      (Secrets.patch ~name ~update_mask:[ "labels" ]
         ~body:(V1.Secret.make ~labels:(string_map l) ~etag ())
         ())

  let delete ?project ?location ?etag client id =
    let* name = resolve ?project ?location client id in
    run client (Secrets.delete ~name ?etag ())

  let list_secrets_op ?project ?location ?filter ?page_size client =
    let* parent = parent ?project ?location client in
    R.return (Secrets.list ~parent ?filter ?page_size ())

  let fold_pages client f acc op =
    H.fold_pages client
      (fun acc (p : _ G.Page.t) ->
        let rec go acc = function
          | [] -> R.return acc
          | x :: l ->
              let* acc = f acc x in
              go acc l
        in
        go acc p.items)
      acc op

  let fold_secrets ?project ?location ?filter ?page_size client f acc =
    let* op = list_secrets_op ?project ?location ?filter ?page_size client in
    fold_pages client f acc op

  let add_version ?project ?location client id data =
    let* name = resolve ?project ?location client id in
    let payload = V1.Secret_payload.make ~data ~data_crc32c:(crc32c data) () in
    run client
      (Secrets.add_version ~parent:name
         ~body:(V1.Add_secret_version_request.make ~payload ())
         ())

  let mismatch name expected got =
    G.Error
      (G.Other
         (Openapi_runner.Unexpected
            {
              status = 200;
              reason =
                Printf.sprintf
                  "crc32c mismatch: %s: the server gives %Lu, the data has %Lu"
                  name expected got;
              body = "";
            }))

  let access ?project ?location ?(version = "latest") client id =
    let* secret = resolve ?project ?location client id in
    let* name = guard (fun () -> version_name secret version) in
    let* r = run client (Versions.access ~name ()) in
    let data, crc =
      match r.payload with
      | Some p -> (p.data, p.data_crc32c)
      | None -> ("", None)
    in
    match crc with
    | Some c when c <> crc32c data -> R.fail (mismatch r.name c (crc32c data))
    | _ -> R.return { name = r.name; data; crc32c = crc }

  let get ?project ?location ?version client id =
    let* p = access ?project ?location ?version client id in
    R.return p.data

  let get_opt ?project ?location ?version client id =
    catch_not_found
      (fun () ->
        let* p = access ?project ?location ?version client id in
        R.return (Some p.data))
      None

  let get_version ?project ?location ?(version = "latest") client id =
    let* secret = resolve ?project ?location client id in
    let* name = guard (fun () -> version_name secret version) in
    run client (Versions.get ~name ())

  let state_change op ?project ?location ?(etag = "") client id version =
    let* secret = resolve ?project ?location client id in
    let* name = guard (fun () -> version_name secret version) in
    run ~idempotent:true client (op ~name ~etag)

  let enable_version =
    state_change (fun ~name ~etag ->
        Versions.enable ~name
          ~body:(V1.Enable_secret_version_request.make ~etag ())
          ())

  let disable_version =
    state_change (fun ~name ~etag ->
        Versions.disable ~name
          ~body:(V1.Disable_secret_version_request.make ~etag ())
          ())

  (* Retried: a retry whose first attempt went through finds the version
     destroyed (or scheduled), FAILED_PRECONDITION (review 2, nit): it is
     what was asked, read back. *)
  let destroy_version ?project ?location ?etag client id version =
    R.catch
      (fun () ->
        state_change
          (fun ~name ~etag ->
            Versions.destroy ~name
              ~body:(V1.Destroy_secret_version_request.make ~etag ())
              ())
          ?project ?location ?etag client id version)
      (fun e ->
        if not (is_failed_precondition e) then R.fail e
        else
          let* (v : V1.Secret_version.t) =
            get_version ?project ?location ~version client id
          in
          match v.state with
          | DESTROYED -> R.return v
          | DISABLED when v.scheduled_destroy_time <> None -> R.return v
          | _ -> R.fail e)

  let list_versions_op ?project ?location ?filter ?page_size client id =
    let* parent = resolve ?project ?location client id in
    R.return (Versions.list ~parent ?filter ?page_size ())

  let fold_versions ?project ?location ?filter ?page_size client id f acc =
    let* op =
      list_versions_op ?project ?location ?filter ?page_size client id
    in
    fold_pages client f acc op
end
