(* Application default credentials against Google, written once for every
   runner (checks/auth/live_{lwt,eio}.ml). Prints statuses, counts, expiries
   and project ids, never a token. Read-only: lists Pub/Sub topics and
   Storage buckets of the project. Impersonation and service-account keys
   run only when given their inputs (dev/notes/auth.md). *)

module type RUNNER = sig
  module Io : Gcloud_auth.IO
  module Auth : Gcloud_auth.S with type 'a io = 'a Io.t

  val name : string

  val http :
    log:(Openapi_runner.Log.event -> unit) -> now:(unit -> float) -> Auth.http

  val call :
    log:(Openapi_runner.Log.event -> unit) ->
    Auth.credentials ->
    Jsont.json Gcloud_runtime.op ->
    (Jsont.json, Gcloud_runtime.error) result Io.t

  val all : (unit -> 'a Io.t) list -> 'a list Io.t
end

let mem name = function
  | Jsont.Object (m, _) ->
      List.find_map (fun ((n, _), v) -> if n = name then Some v else None) m
  | _ -> None

let str name j =
  match mem name j with Some (Jsont.String (s, _)) -> Some s | _ -> None

let length name j =
  match mem name j with Some (Jsont.Array (l, _)) -> List.length l | _ -> 0

let getenv k = match Sys.getenv_opt k with Some "" -> None | v -> v

(* The [reason] and [metadata] of a google.rpc.ErrorInfo detail. *)
let error_info (e : Gcloud_runtime.api_error) =
  List.find_map
    (fun d ->
      match str "@type" d with
      | Some t when String.ends_with ~suffix:"google.rpc.ErrorInfo" t ->
          let meta =
            match mem "metadata" d with
            | Some (Jsont.Object (m, _)) ->
                List.filter_map
                  (function
                    | (k, _), Jsont.String (v, _) -> Some (k, v) | _ -> None)
                  m
            | _ -> []
          in
          Some (str "reason" d, meta)
      | _ -> None)
    e.details

let describe_error : Gcloud_runtime.error -> string = function
  | Api e ->
      let reason, meta =
        match error_info e with
        | Some (r, m) -> (r, m)
        | None -> (Gcloud_runtime.error_reason e, [])
      in
      Printf.sprintf "%d %s, reason %s%s" e.code
        (Option.value ~default:"-" e.status)
        (Option.value ~default:"-" reason)
        (String.concat ""
           (List.filter_map
              (fun k ->
                Option.map
                  (fun v -> Printf.sprintf ", %s %s" k v)
                  (List.assoc_opt k meta))
              [ "consumer"; "service"; "containerInfo" ]))
  | e -> Format.asprintf "%a" Gcloud_runtime.pp_error e

module Make (R : RUNNER) = struct
  open R

  let ( let* ) = Io.bind
  let return = Io.return

  (* What the runner reports (URLs and statuses; never headers). *)
  let events = ref []
  let log e = events := e :: !events
  let reset () = events := []

  let requests ?(first = true) prefix =
    List.length
      (List.filter
         (function
           | Openapi_runner.Log.Request { url; attempt; _ } ->
               String.starts_with ~prefix url && ((not first) || attempt = 1)
           | _ -> false)
         !events)

  let token_requests () = requests Gcloud_auth.oauth_token_url

  let trace () =
    List.iter
      (function
        (* Error statuses: the Failure or Retry event that follows. *)
        | Openapi_runner.Log.Response { meth; url; attempt; status; _ }
          when status < 300 ->
            Printf.printf "    %s %s (attempt %d): %d\n" meth url attempt status
        | Failure { meth; url; attempt; error } ->
            Printf.printf "    %s %s (attempt %d): %s\n" meth url attempt
              (describe_error (Gcloud_runtime.of_runner_error error))
        | Retry { meth; url; attempt; _ } ->
            Printf.printf "    %s %s (attempt %d): retried\n" meth url attempt
        | Request _ | Response _ | Redirect _ -> ())
      (List.rev !events)

  let section s = Printf.printf "\n== %s (%s)\n%!" s name
  let real_now = Unix.gettimeofday
  let http ?(now = real_now) () = R.http ~log ~now

  let show_token what = function
    | Error e -> Format.printf "%s: error: %a@." what Gcloud_auth.pp_error e
    | Ok { Gcloud_auth.expiry = None; _ } ->
        Printf.printf "%s: obtained, no expiry\n" what
    | Ok { Gcloud_auth.expiry = Some e; token } ->
        Printf.printf "%s: obtained (%d bytes), expires in %.0f s\n" what
          (String.length token)
          (e -. real_now ())

  (* The scopes of an access token, from tokeninfo (the token in the body,
     not in the logged URL). *)
  let token_scopes h (t : Gcloud_auth.token) =
    let* r =
      h.Auth.send
        {
          meth = "POST";
          url = "https://oauth2.googleapis.com/tokeninfo";
          headers = [ ("Content-Type", "application/x-www-form-urlencoded") ];
          body = Some ("access_token=" ^ t.token);
          secret = true;
        }
    in
    let short s =
      let p = "https://www.googleapis.com/auth/" in
      if String.starts_with ~prefix:p s then
        String.sub s (String.length p) (String.length s - String.length p)
      else s
    in
    return
      (match r with
      | Ok r when r.status = 200 -> (
          match Jsont_bytesrw.decode_string Jsont.json r.body with
          | Ok j ->
              Option.map
                (fun s ->
                  String.concat " "
                    (List.map short
                       (List.filter (( <> ) "") (String.split_on_char ' ' s))))
                (str "scope" j)
          | Error _ -> None)
      | Ok r -> Some (Printf.sprintf "tokeninfo: HTTP %d" r.status)
      | Error e ->
          Some (Format.asprintf "tokeninfo: %a" Openapi_runner.pp_error e))

  let print_scopes h = function
    | Ok t ->
        let* s = token_scopes h t in
        Printf.printf "  scopes: %s\n" (Option.value ~default:"?" s);
        return ()
    | Error _ -> return ()

  (* Hand-written requests (not the generated bindings). *)
  let topics p =
    Gcloud_runtime.make ~meth:`GET ~base_url:"https://pubsub.googleapis.com/"
      ~path:("/v1/projects/" ^ p ^ "/topics")
      ~response:(Json Jsont.json) ()

  let buckets p =
    Gcloud_runtime.make ~meth:`GET ~base_url:"https://storage.googleapis.com/"
      ~path:"/storage/v1/b"
      ~query:[ ("project", p) ]
      ~response:(Json Jsont.json) ()

  let crm_search =
    Gcloud_runtime.make ~meth:`GET
      ~base_url:"https://cloudresourcemanager.googleapis.com/"
      ~path:"/v3/projects:search"
      ~query:[ ("pageSize", "50") ]
      ~response:(Json Jsont.json) ()

  let outcome ?(items = "") what r =
    Printf.printf "  %s: %s\n%!" what
      (match r with
      | Ok _ when items = "" -> "200"
      | Ok j -> Printf.sprintf "200, %d %s" (length items j) items
      | Error e -> describe_error e)

  let call_ ?items what c op =
    let* r = call ~log c op in
    outcome ?items what r;
    return r

  let kind_of_describe d =
    match String.index_opt d ' ' with Some i -> String.sub d 0 i | None -> d

  (* 1. The default chain, and calls with it. *)
  let default_chain () =
    section "default chain";
    reset ();
    Printf.printf "source: %s\n"
      (match Gcloud_auth.adc_source () with
      | Env_file _ -> "GOOGLE_APPLICATION_CREDENTIALS"
      | Well_known_file _ -> "gcloud's well-known file"
      | Metadata_server -> "metadata server");
    let* c = Auth.default (http ()) () in
    match c with
    | Error e ->
        Format.printf "error: %a@." Gcloud_auth.pp_error e;
        return None
    | Ok c ->
        let* p = Auth.project_id c in
        Printf.printf "credentials: %s\nquota project: %s\nproject: %s\n"
          (kind_of_describe (Auth.describe c))
          (Option.value ~default:"-" (Auth.quota_project c))
          (Option.value ~default:"-" p);
        let* t = Auth.token c in
        show_token "token" t;
        let* t' = Auth.token c in
        Printf.printf "same token on the second call: %b; token requests: %d\n"
          (match (t, t') with Ok a, Ok b -> a.token = b.token | _ -> false)
          (token_requests ());
        let project =
          match getenv "GCLOUD_CHECK_PROJECT" with
          | Some p -> Some p
          | None -> p
        in
        return (Option.map (fun p -> (c, p)) project)

  let calls (c, p) =
    section "authenticated calls";
    let* _ = call_ ~items:"topics" "Pub/Sub topics" c (topics p) in
    let* _ = call_ ~items:"items" "Storage buckets" c (buckets p) in
    return ()

  (* 2. x-goog-user-project. *)
  let quota_project (c, p) =
    section "x-goog-user-project";
    let none = Auth.with_quota_project None c in
    Printf.printf "with x-goog-user-project: %s\n"
      (Option.value ~default:"-" (Auth.quota_project c));
    let* _ = call_ "Pub/Sub topics" c (topics p) in
    let* _ = call_ "Storage buckets" c (buckets p) in
    let* _ =
      call_ "Cloud Resource Manager (disabled in the project)" c crm_search
    in
    print_endline "without:";
    let* _ = call_ "Pub/Sub topics" none (topics p) in
    let* _ = call_ "Storage buckets" none (buckets p) in
    let* _ = call_ ~items:"projects" "Cloud Resource Manager" none crm_search in
    return ()

  (* 3. Renewal, with the clock moved forward; one refresh for N callers. *)
  let renewal (_, p) =
    section "forced renewal";
    reset ();
    let offset = ref 0. in
    let now () = real_now () +. !offset in
    let* c = Auth.default (http ~now ()) () in
    match c with
    | Error e ->
        Format.printf "error: %a@." Gcloud_auth.pp_error e;
        return ()
    | Ok c -> (
        let* t1 = Auth.token c in
        match t1 with
        | Error e ->
            Format.printf "token: error: %a@." Gcloud_auth.pp_error e;
            return ()
        | Ok ({ expiry = Some e1; _ } as t1) ->
            Printf.printf "token requests: %d\n" (token_requests ());
            reset ();
            (* 100 s before expiry: within the 225 s margin. *)
            offset := e1 -. real_now () -. 100.;
            Printf.printf "clock moved forward by %.0f s\n" !offset;
            let* t2 = Auth.token c in
            Printf.printf "token requests: %d; " (token_requests ());
            (match t2 with
            | Ok ({ expiry = Some e2; _ } as t2) ->
                Printf.printf "new token: %b; new expiry - old: %.0f s\n"
                  (t2.token <> t1.token) (e2 -. e1)
            | Ok _ -> print_endline "new token without expiry"
            | Error e -> Format.printf "error: %a@." Gcloud_auth.pp_error e);
            let* _ = call_ "Pub/Sub topics with it" c (topics p) in
            reset ();
            let* t3 = Auth.token c in
            Printf.printf "again: token requests %d, same token: %b\n"
              (token_requests ())
              (match (t2, t3) with
              | Ok a, Ok b -> a.token = b.token
              | _ -> false);
            return ()
        | Ok _ ->
            print_endline "token without expiry";
            return ())

  let concurrency (_, p) =
    let n = 10 in
    section (Printf.sprintf "%d concurrent calls, cold cache" n);
    reset ();
    let* c = Auth.default (http ()) () in
    match c with
    | Error e ->
        Format.printf "error: %a@." Gcloud_auth.pp_error e;
        return ()
    | Ok c ->
        let* rs = all (List.init n (fun _ () -> call ~log c (topics p))) in
        Printf.printf "succeeded: %d/%d; token requests: %d; API requests: %d\n"
          (List.length (List.filter Result.is_ok rs))
          n (token_requests ())
          (requests ~first:false "https://pubsub.googleapis.com/");
        return ()

  (* 4. A 401 for real: the first token is not one. *)
  let refused (c, p) =
    section "401: a bogus cached token";
    reset ();
    let calls = ref 0 in
    let provider () =
      incr calls;
      if !calls = 1 then
        return
          (Ok
             {
               Gcloud_auth.token = "ya29.not-a-token";
               expiry = Some (real_now () +. 3600.);
             })
      else Auth.token c
    in
    let bogus =
      Auth.credentials ?quota_project:(Auth.quota_project c) ~now:real_now
        ~describe:"bogus first" provider
    in
    let* _ = call_ ~items:"topics" "Pub/Sub topics" bogus (topics p) in
    Printf.printf "  provider calls: %d; API requests:\n" !calls;
    trace ();
    return ()

  (* 5. Scopes asked for in the refresh-token grant. *)
  let scopes (c, p) =
    section "scopes of user credentials";
    let file =
      match Gcloud_auth.adc_source () with
      | Env_file f | Well_known_file f -> (
          match In_channel.with_open_bin f In_channel.input_all with
          | s -> Gcloud_auth.File.of_string s
          | exception Sys_error m -> Error m)
      | Metadata_server -> Error "no file"
    in
    match file with
    | Ok (Authorized_user u) ->
        let h = http () in
        let scoped what scopes =
          Printf.printf "%s:\n" what;
          let s =
            Auth.credentials ?quota_project:(Auth.quota_project c) ~now:real_now
              ~describe:what
              (Auth.authorized_user h ~scopes u)
          in
          let* t = Auth.token s in
          show_token "  token" t;
          let* () = print_scopes h t in
          if Result.is_error t then return ()
          else
            let* _ = call_ "Storage buckets" s (buckets p) in
            let* _ = call_ "Pub/Sub topics" s (topics p) in
            return ()
        in
        print_endline "the login's (no scope parameter):";
        let* t = Auth.token c in
        let* () = print_scopes h t in
        let* () =
          scoped "userinfo.email (granted at login)"
            [ "https://www.googleapis.com/auth/userinfo.email" ]
        in
        let* () =
          scoped "devstorage.read_only"
            [ "https://www.googleapis.com/auth/devstorage.read_only" ]
        in
        let* () =
          scoped "cloud-platform" [ Gcloud_auth.cloud_platform_scope ]
        in
        let* () =
          scoped "drive (not granted at login)"
            [ "https://www.googleapis.com/auth/drive.readonly" ]
        in
        print_endline "ID token (refresh-token grant):";
        let* t =
          Auth.token
            (Auth.credentials ~now:real_now ~describe:"id token"
               (Auth.authorized_user_id_token h u))
        in
        show_token "  id_token" t;
        (match t with
        | Ok t -> (
            match Openapi_oauth2.Jwt.claims t.token with
            | Ok j ->
                Printf.printf
                  "  iss %s; aud is the client id: %b; email claim: %b\n"
                  (Option.value ~default:"-" (str "iss" j))
                  (str "aud" j = Some u.client_id)
                  (mem "email" j <> None)
            | Error _ -> print_endline "  not a JWT")
        | Error _ -> ());
        return ()
    | Ok f ->
        Printf.printf "skipped: credentials of type %s\n"
          (Gcloud_auth.File.kind f);
        return ()
    | Error m ->
        Printf.printf "skipped: %s\n" m;
        return ()

  (* 6. Project id and quota project, as resolved; no request. *)
  let resolution () =
    section "project id and quota project resolution";
    let h = http () in
    let case extra =
      let getenv k =
        match List.assoc_opt k extra with Some v -> v | None -> getenv k
      in
      let* c = Auth.default h ~getenv () in
      let* p =
        match c with Ok c -> Auth.project_id c | Error _ -> return None
      in
      Printf.printf "  %-55s project %s, quota project %s\n"
        (match extra with
        | [] -> "(environment as is)"
        | l ->
            String.concat " "
              (List.map (fun (k, v) -> k ^ "=" ^ Option.value ~default:"" v) l))
        (Option.value ~default:"-" p)
        (match c with
        | Ok c -> Option.value ~default:"-" (Auth.quota_project c)
        | Error _ -> "error");
      return ()
    in
    List.fold_left
      (fun acc extra ->
        let* () = acc in
        case extra)
      (return ())
      [
        [];
        [ ("CLOUDSDK_CORE_PROJECT", Some "core-x") ];
        [ ("CLOUDSDK_ACTIVE_CONFIG_NAME", Some "missing") ];
        [ ("GOOGLE_CLOUD_PROJECT", Some "env-y") ];
        [
          ("GOOGLE_CLOUD_PROJECT", Some "env-y");
          ("CLOUDSDK_CORE_PROJECT", Some "core-x");
        ];
        [ ("GCLOUD_PROJECT", Some "legacy-z") ];
        [ ("GOOGLE_CLOUD_QUOTA_PROJECT", Some "quota-q") ];
      ]

  (* Impersonation: GCLOUD_CHECK_IMPERSONATE=EMAIL (dev/notes/auth.md). *)
  let impersonation (c, p) =
    section "impersonation";
    match getenv "GCLOUD_CHECK_IMPERSONATE" with
    | None ->
        print_endline "skipped (set GCLOUD_CHECK_IMPERSONATE)";
        return ()
    | Some email -> (
        reset ();
        let h = http () in
        let i =
          (* No quota project: the account would need
             serviceusage.services.use on it. *)
          Auth.credentials ~now:real_now ~describe:"impersonated"
            (Auth.impersonated h ~source:c ~lifetime:600 email)
        in
        let* t = Auth.token i in
        show_token "access token (lifetime 600 s)" t;
        let* _ = call_ ~items:"topics" "Pub/Sub topics" i (topics p) in
        let* t =
          Auth.token
            (Auth.credentials ~now:real_now ~describe:"id token"
               (Auth.impersonated_id_token h ~source:c ~include_email:true
                  ~audience:"https://example.com/check" email))
        in
        show_token "ID token" t;
        (match t with
        | Ok t -> (
            match Openapi_oauth2.Jwt.claims t.token with
            | Ok j ->
                Printf.printf "  aud %s; email is the account: %b\n"
                  (Option.value ~default:"-" (str "aud" j))
                  (str "email" j = Some email)
            | Error _ -> print_endline "  not a JWT")
        | Error _ -> ());
        (* As [gcloud auth application-default login
           --impersonate-service-account] writes it, built in memory. *)
        let file =
          match Gcloud_auth.adc_source () with
          | Env_file f | Well_known_file f -> (
              match In_channel.with_open_bin f In_channel.input_all with
              | s -> Result.to_option (Gcloud_auth.File.of_string s)
              | exception Sys_error _ -> None)
          | Metadata_server -> None
        in
        match file with
        | Some (Authorized_user _ as source) -> (
            let f =
              Gcloud_auth.File.Impersonated
                {
                  service_account_impersonation_url =
                    "https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/"
                    ^ email ^ ":generateAccessToken";
                  source_credentials = source;
                  delegates = [];
                  scopes = None;
                  quota_project_id = None;
                }
            in
            match Auth.of_file h f with
            | Error e ->
                Format.printf "file: error: %a@." Gcloud_auth.pp_error e;
                return ()
            | Ok fc ->
                let* _ =
                  call_ ~items:"topics" "impersonated_service_account file" fc
                    (topics p)
                in
                return ())
        | _ -> return ())

  (* Service-account key: GCLOUD_CHECK_SA_KEY=FILE (dev/notes/auth.md). *)
  let service_account ~signer_of_pem p =
    section "service-account key";
    match getenv "GCLOUD_CHECK_SA_KEY" with
    | None ->
        print_endline "skipped (set GCLOUD_CHECK_SA_KEY)";
        return ()
    | Some path -> (
        reset ();
        let h = http () in
        let getenv k =
          if k = "GOOGLE_APPLICATION_CREDENTIALS" then Some path else getenv k
        in
        let* c = Auth.default h ~getenv ~signer_of_pem () in
        match c with
        | Error e ->
            Format.printf "error: %a@." Gcloud_auth.pp_error e;
            return ()
        | Ok c -> (
            let* kp = Auth.project_id c in
            Printf.printf "project from the key: %s\n"
              (Option.value ~default:"-" kp);
            let* t = Auth.token c in
            show_token "token (JWT grant)" t;
            let* _ = call_ ~items:"topics" "Pub/Sub topics" c (topics p) in
            match
              Result.bind
                (In_channel.with_open_bin path In_channel.input_all
                |> Gcloud_auth.File.of_string)
                (function
                  | Service_account k ->
                      Result.map (fun s -> (k, s)) (signer_of_pem k.private_key)
                  | _ -> Error "not a service_account key")
            with
            | Error m ->
                Printf.printf "self-signed JWT: %s\n" m;
                return ()
            | Ok (k, signer) ->
                let s =
                  Auth.credentials ~now:real_now ~describe:"self-signed"
                    (Auth.self_signed_jwt ~now:real_now ~signer
                       (`Audience "https://pubsub.googleapis.com/") k)
                in
                let* _ =
                  call_ ~items:"topics"
                    "Pub/Sub topics, self-signed JWT (audience)" s (topics p)
                in
                let s =
                  Auth.credentials ~now:real_now ~describe:"self-signed"
                    (Auth.self_signed_jwt ~now:real_now ~signer
                       (`Scopes [ Gcloud_auth.cloud_platform_scope ]) k)
                in
                let* _ =
                  call_ ~items:"topics"
                    "Pub/Sub topics, self-signed JWT (scope)" s (topics p)
                in
                Printf.printf "token requests: %d\n" (token_requests ());
                return ()))

  let main ~signer_of_pem () =
    let* c = default_chain () in
    match c with
    | None ->
        print_endline "no project: set GCLOUD_CHECK_PROJECT";
        return 1
    | Some cp ->
        let* () = calls cp in
        let* () = quota_project cp in
        let* () = renewal cp in
        let* () = concurrency cp in
        let* () = refused cp in
        let* () = scopes cp in
        let* () = resolution () in
        let* () = impersonation cp in
        let* () = service_account ~signer_of_pem (snd cp) in
        return 0
end
