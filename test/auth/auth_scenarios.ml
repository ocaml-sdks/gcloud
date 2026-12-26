(* The credential providers against a local fake of Google's token
   endpoints, metadata server, IAM Credentials and STS, written once for
   every runner, and a user's consent through openapi-oauth2-loopback's
   listener run as the guide runs it with each runner. Google's hosts are
   rewritten to the fake's; the clock is injected. The output is the same
   for every runner, but for the outcome of a cancelled consent (Async
   cannot cancel: it gets the flow's error). *)

module type RUNNER = sig
  module Io : Gcloud_auth.IO
  module Auth : Gcloud_auth.S with type 'a io = 'a Io.t

  val http :
    ?log:(Openapi_runner.Log.event -> unit) ->
    now:(unit -> float) ->
    unit ->
    Auth.http

  val call :
    Auth.credentials ->
    base:string ->
    (string, Gcloud_runtime.error) result Io.t
  (** [GET base/api] through a client with these credentials. *)

  val post :
    Auth.credentials ->
    base:string ->
    string ->
    (string, Gcloud_runtime.error) result Io.t
  (** [POST base/api] with this body. *)

  val all : (unit -> 'a Io.t) list -> 'a list Io.t

  (** [Openapi_oauth2.Make]'s instance: [Gcloud_lwt.Oauth]... *)
  module Oauth :
    Openapi_oauth2.S with type 'a io := 'a Io.t and type http := Auth.http

  (** {2 The runner's client with credentials (a provider)}

      Each function gives [Error e] for [Gcloud_runtime.Error e]; any other
      exception propagates. *)

  type client

  val client :
    ?retry:Openapi_runner.Retry.t ->
    ?cache:Openapi_runner.Cache.t ->
    Auth.credentials ->
    client
  (** [of_credentials] (default: no retry). *)

  val run :
    client -> 'a Gcloud_runtime.op -> ('a, Gcloud_runtime.error) result Io.t

  val pages_all :
    client ->
    ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
    ('i list, Gcloud_runtime.error) result Io.t

  val pages_fold :
    client ->
    ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
    ('i list, Gcloud_runtime.error) result Io.t

  val pages_items :
    client ->
    ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
    ('i list, Gcloud_runtime.error) result Io.t

  val download :
    client ->
    Gcloud_media.download ->
    (string, Gcloud_runtime.error) result Io.t
  (** [Media.download_string]. *)

  val upload :
    ?protocol:Gcloud_media.protocol ->
    client ->
    'a Gcloud_media.upload ->
    string ->
    ('a, Gcloud_runtime.error) result Io.t

  val sleep : float -> unit Io.t

  val authorize :
    ?cancel:(unit -> unit Io.t) ->
    Openapi_oauth2_loopback.listener ->
    (unit -> ('a, Openapi_oauth2.error) result) ->
    [ `Done of ('a, Openapi_oauth2.error) result | `Cancelled ] Io.t
  (** [authorize listener f] runs [f ()], the blocking
      [Openapi_oauth2_loopback.authorize ~listener], as
      doc/authentication.md does with this runner: in a system thread
      ([Lwt_preemptive.detach]; [Eio_unix.run_in_systhread] in a fiber of
      its own; [Async.In_thread.run]). Once [cancel ()] returns, the flow is
      cancelled as the guide does it: the promise cancelled (Lwt) or the
      fiber (Eio), which closes the listener ([`Cancelled]); with Async,
      [stop] closes the listener and the flow's outcome comes back. *)
end

module F = Fake_server

let t0 = 1_800_000_000.

(* Test helpers, independent of the runner. *)

let replace_all ~sub ~by s =
  if sub = "" then s
  else
    let b = Buffer.create (String.length s) in
    let n = String.length sub in
    let rec go i =
      if i > String.length s - n then
        Buffer.add_string b (String.sub s i (String.length s - i))
      else if String.sub s i n = sub then (
        Buffer.add_string b by;
        go (i + n))
      else (
        Buffer.add_char b s.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents b

let pct_decode s =
  let b = Buffer.create (String.length s) in
  let rec go i =
    if i < String.length s then
      match s.[i] with
      | '%' when i + 2 < String.length s ->
          Buffer.add_char b
            (Char.chr (int_of_string ("0x" ^ String.sub s (i + 1) 2)));
          go (i + 3)
      | '+' ->
          Buffer.add_char b ' ';
          go (i + 1)
      | c ->
          Buffer.add_char b c;
          go (i + 1)
  in
  go 0;
  Buffer.contents b

let form_fields body =
  List.filter_map
    (fun kv ->
      match String.index_opt kv '=' with
      | Some i ->
          Some
            ( pct_decode (String.sub kv 0 i),
              String.sub kv (i + 1) (String.length kv - i - 1) )
      | None -> None)
    (String.split_on_char '&' body)

let jwt_parts jwt =
  match String.split_on_char '.' jwt with
  | [ h; c; s ] ->
      let d x =
        Result.value ~default:"?" (Openapi_oauth2.Jwt.base64url_decode x)
      in
      Some (d h, d c, String.length s)
  | _ -> None

let form_value v = List.assoc_opt v

(* Filename.temp_dir is OCaml 5.1's. *)
let temp_dir prefix =
  let rnd = Random.State.make_self_init () in
  let rec go n =
    let d =
      Filename.concat
        (Filename.get_temp_dir_name ())
        (Printf.sprintf "%s%06x" prefix (Random.State.bits rnd land 0xffffff))
    in
    match Sys.mkdir d 0o700 with
    | () -> d
    | exception Sys_error _ when n < 100 -> go (n + 1)
  in
  go 0

module Make (R : RUNNER) = struct
  open R

  let ( let* ) = Io.bind
  let return = Io.return
  let clock = ref t0
  let now () = !clock
  let server = ref None
  let srv () = Option.get !server
  let fake () = F.address (srv ())
  let tmp = ref "/nonexistent"

  let scrub s =
    replace_all ~sub:(fake ()) ~by:"FAKE" s |> replace_all ~sub:!tmp ~by:"TMP"

  let google_hosts =
    [
      ("https://oauth2.googleapis.com", "/oauth2");
      ("https://iamcredentials.googleapis.com", "/iam");
      ("https://sts.googleapis.com", "/sts");
    ]

  let rewrite url =
    List.fold_left
      (fun u (prefix, path) ->
        if String.starts_with ~prefix u then
          "http://" ^ fake () ^ path
          ^ String.sub u (String.length prefix)
              (String.length u - String.length prefix)
        else u)
      url google_hosts

  let http () =
    let h = R.http ~now () in
    {
      h with
      Auth.send =
        (fun ?timeout ?attempts ?idempotent ?allow_http r ->
          h.send ?timeout ?attempts ?idempotent ?allow_http
            { r with url = rewrite r.url });
    }

  let print_request (r : F.request) =
    Printf.printf "  > %s %s\n" r.meth (scrub (pct_decode r.target));
    List.iter
      (fun k ->
        match F.header r k with
        | Some v -> Printf.printf "    %s: %s\n" k v
        | None -> ())
      [
        "authorization";
        "metadata-flavor";
        "x-goog-user-project";
        "content-type";
      ];
    if r.body <> "" then
      match F.header r "content-type" with
      | Some "application/x-www-form-urlencoded" ->
          List.iter
            (fun (k, v) ->
              let v = pct_decode v in
              match (k, jwt_parts v) with
              | ("assertion" | "subject_token"), Some (h, c, n) ->
                  Printf.printf "    %s = JWT %s %s (signature: %d chars)\n" k h
                    c n
              | _ -> Printf.printf "    %s = %s\n" k (scrub v))
            (form_fields r.body)
      | _ -> Printf.printf "    %s\n" (scrub r.body)

  let requests () =
    let l = F.requests (srv ()) in
    F.clear (srv ());
    List.iter print_request l

  let count () =
    let n = List.length (F.requests (srv ())) in
    F.clear (srv ());
    n

  let show_token (t : Gcloud_auth.token) =
    Printf.sprintf "%s, %s" (scrub t.token)
      (match t.expiry with
      | None -> "no expiry"
      | Some e -> Printf.sprintf "expires at t0%+.0f" (e -. t0))

  let pp_auth_error e = scrub (Format.asprintf "%a" Gcloud_auth.pp_error e)

  let show what r =
    Printf.printf "%s: %s\n" what
      (match r with
      | Ok t -> show_token t
      | Error e -> "error: " ^ pp_auth_error e)

  let get what c =
    let* r = Auth.token c in
    show what r;
    return ()

  let handle h = F.set_handler (srv ()) h

  (* Tokens numbered from 1 per handler. *)
  let counter () =
    let n = Atomic.make 0 in
    fun () -> Atomic.fetch_and_add n 1 + 1

  let token_json ?(extra = "") ?(expires_in = 3600) t =
    F.json
      (Printf.sprintf
         {|{"access_token":"%s","expires_in":%d,"token_type":"Bearer"%s}|} t
         expires_in extra)

  let oauth_error ?(status = 400) e d =
    F.json ~status
      (Printf.sprintf {|{"error":"%s","error_description":"%s"}|} e d)

  let creds ?quota_project ?margin provider =
    Auth.credentials ?quota_project ?margin ~now ~describe:"test" provider

  let user : Gcloud_auth.File.authorized_user =
    {
      client_id = "cid";
      client_secret = "secret";
      refresh_token = "1//rt";
      quota_project_id = None;
      universe_domain = None;
    }

  (* User credentials: refresh grant, cache, renewal, failures. *)
  let user_credentials () =
    print_endline "== user credentials";
    clock := t0;
    let next = counter () in
    handle (fun r ->
        match form_value "refresh_token" (form_fields r.body) with
        | Some "bad" ->
            oauth_error "invalid_grant" "Token has been expired or revoked."
        | _ ->
            let n = next () in
            token_json
              ~extra:(if n = 1 then {|,"refresh_token":"1//rotated"|} else "")
              (Printf.sprintf "user-%d" n));
    let c = creds (Auth.authorized_user (http ()) user) in
    let* () = get "first" c in
    requests ();
    let* () = get "again" c in
    Printf.printf "  requests: %d\n" (count ());
    clock := t0 +. 3600. -. 300.;
    let* () = get "5 min before expiry" c in
    Printf.printf "  requests: %d\n" (count ());
    clock := t0 +. 3600. -. 200.;
    let* () = get "200 s before expiry" c in
    requests ();
    print_endline "-- refresh failing while the token is valid";
    handle (fun _ -> oauth_error "invalid_grant" "Bad Request");
    clock := t0 +. 3400. +. 3600. -. 200.;
    let* () = get "within the margin" c in
    Printf.printf "  requests: %d\n" (count ());
    clock := !clock +. 10.;
    let* () = get "10 s later (cooldown)" c in
    Printf.printf "  requests: %d\n" (count ());
    clock := !clock +. 10.;
    let* () = get "10 s later" c in
    Printf.printf "  requests: %d\n" (count ());
    clock := t0 +. 3400. +. 3600. +. 1.;
    let* () = get "expired" c in
    Printf.printf "  requests: %d\n" (count ());
    print_endline "-- errors";
    let* () =
      get "revoked"
        (creds
           (Auth.authorized_user (http ()) { user with refresh_token = "bad" }))
    in
    requests ();
    let* () =
      get "other universe"
        (creds
           (Auth.authorized_user (http ())
              { user with universe_domain = Some "example.com" }))
    in
    Printf.printf "  requests: %d\n" (count ());
    handle (fun _ -> F.json "{\"token_type\":\"Bearer\"}");
    let* () =
      get "no access_token" (creds (Auth.authorized_user (http ()) user))
    in
    handle (fun _ -> { F.status = 200; headers = []; body = "<html>" });
    let* () = get "not JSON" (creds (Auth.authorized_user (http ()) user)) in
    handle (fun _ -> F.json {|{"access_token":"no-expiry"}|});
    let* () =
      get "no expires_in" (creds (Auth.authorized_user (http ()) user))
    in
    handle (fun _ -> F.json ~status:503 {|{"error":"temporarily_unavailable"}|});
    let* () =
      let h = http () in
      let h =
        {
          h with
          Auth.send =
            (fun ?timeout ?attempts:_ ?idempotent ?allow_http r ->
              h.send ?timeout ~attempts:1 ?idempotent ?allow_http r);
        }
      in
      get "503" (creds (Auth.authorized_user h user))
    in
    F.clear (srv ());
    print_endline "-- a token already within the margin";
    handle (fun _ -> token_json "short");
    let c = creds ~margin:4000. (Auth.authorized_user (http ()) user) in
    let* () = get "first" c in
    let* () = get "again" c in
    Printf.printf "  requests: %d\n" (count ());
    clock := !clock +. 16.;
    let* () = get "after the cooldown" c in
    Printf.printf "  requests: %d\n" (count ());
    return ()

  (* A token refused with 401 is renewed, and the request sent again once. *)
  let api_handler ~bad next (r : F.request) =
    if String.starts_with ~prefix:"/api" r.target then
      match F.header r "authorization" with
      | Some a when List.mem a bad ->
          F.json ~status:401
            {|{"error":{"code":401,"message":"Request had invalid authentication credentials.","status":"UNAUTHENTICATED"}}|}
      | Some a -> { F.status = 200; headers = []; body = "hello " ^ a }
      | None -> { F.status = 403; headers = []; body = "" }
    else token_json (Printf.sprintf "user-%d" (next ()))

  let show_call what r =
    Printf.printf "%s: %s\n" what
      (match r with
      | Ok s -> s
      | Error e ->
          "error: " ^ scrub (Format.asprintf "%a" Gcloud_runtime.pp_error e))

  let retry_on_401 () =
    print_endline "== 401";
    clock := t0;
    handle (api_handler ~bad:[ "Bearer user-1" ] (counter ()));
    let c =
      creds ~quota_project:"quota-p" (Auth.authorized_user (http ()) user)
    in
    let* r = call c ~base:("http://" ^ fake ()) in
    show_call "call" r;
    requests ();
    handle (api_handler ~bad:[ "Bearer user-1"; "Bearer user-2" ] (counter ()));
    let* r =
      call
        (creds (Auth.authorized_user (http ()) user))
        ~base:("http://" ^ fake ())
    in
    show_call "refused twice" r;
    Printf.printf "  requests: %d\n" (count ());
    handle (api_handler ~bad:[ "Bearer fixed" ] (counter ()));
    let* r = call (Auth.static "fixed") ~base:("http://" ^ fake ()) in
    show_call "static token" r;
    Printf.printf "  requests: %d\n" (count ());
    (* A renewal giving the same token back (a metadata server may): the
       provider gives the rejected headers again, which the runner takes as
       final, without sending the request again. *)
    handle (fun r ->
        if String.starts_with ~prefix:"/api" r.target then
          F.json ~status:401
            {|{"error":{"code":401,"message":"Request had invalid authentication credentials.","status":"UNAUTHENTICATED"}}|}
        else token_json "same");
    let* r =
      call
        (creds (Auth.authorized_user (http ()) user))
        ~base:("http://" ^ fake ())
    in
    show_call "renewed to the same token" r;
    requests ();
    handle (fun _ -> oauth_error "invalid_grant" "Bad Request");
    let* r =
      call
        (creds (Auth.authorized_user (http ()) user))
        ~base:("http://" ^ fake ())
    in
    show_call "no token" r;
    Printf.printf "  requests: %d\n" (count ());
    print_endline "-- a POST refused with 401: sent again, with its body";
    handle (api_handler ~bad:[ "Bearer user-1" ] (counter ()));
    let* r =
      post
        (creds (Auth.authorized_user (http ()) user))
        ~base:("http://" ^ fake ())
        {|{"x":1}|}
    in
    show_call "post" r;
    requests ();
    return ()

  (* N concurrent requests, one refresh. *)
  let concurrency () =
    print_endline "== concurrency";
    clock := t0;
    let next = counter () in
    handle (fun r ->
        if String.starts_with ~prefix:"/api" r.target then
          { F.status = 200; headers = []; body = "ok" }
        else (
          Unix.sleepf 0.2;
          token_json (Printf.sprintf "user-%d" (next ()))));
    let c = creds (Auth.authorized_user (http ()) user) in
    let n = 20 in
    let calls () =
      all (List.init n (fun _ () -> call c ~base:("http://" ^ fake ())))
    in
    let summary rs =
      let ok = List.length (List.filter Result.is_ok rs) in
      let l = F.requests (srv ()) in
      F.clear (srv ());
      let tokens =
        List.length
          (List.filter (fun (r : F.request) -> r.target = "/oauth2/token") l)
      in
      Printf.printf "  %d/%d ok; token requests: %d; API requests: %d\n" ok n
        tokens
        (List.length l - tokens)
    in
    print_endline "no token yet:";
    let* rs = calls () in
    summary rs;
    print_endline "expired token:";
    clock := t0 +. 4000.;
    let* rs = calls () in
    summary rs;
    print_endline "within the margin:";
    clock := t0 +. 4000. +. 3500.;
    let* rs = calls () in
    summary rs;
    let* r = Auth.token c in
    show "  token" r;
    print_endline "all refused with 401 once:";
    handle (fun r ->
        if String.starts_with ~prefix:"/api" r.target then
          if F.header r "authorization" = Some "Bearer user-3" then
            F.json ~status:401 {|{"error":{"code":401,"message":"no"}}|}
          else { F.status = 200; headers = []; body = "ok" }
        else (
          Unix.sleepf 0.2;
          token_json "user-new"));
    let* rs = calls () in
    summary rs;
    print_endline "no token, the refresh failing:";
    let c = creds (Auth.authorized_user (http ()) user) in
    handle (fun r ->
        if String.starts_with ~prefix:"/api" r.target then
          { F.status = 200; headers = []; body = "ok" }
        else (
          Unix.sleepf 0.2;
          oauth_error "invalid_grant" "Bad Request"));
    let* rs =
      all (List.init n (fun _ () -> call c ~base:("http://" ^ fake ())))
    in
    summary rs;
    return ()

  (* The cache when the provider misbehaves. *)
  let cache () =
    print_endline "== token cache";
    clock := t0;
    print_endline "-- invalidated during a failing refresh";
    let c = ref None and n = ref 0 in
    let provider () =
      incr n;
      if !n = 1 then
        return (Ok { Gcloud_auth.token = "t1"; expiry = Some (t0 +. 3600.) })
      else (
        (* A 401 elsewhere drops the token while this refresh runs. *)
        Auth.invalidate (Option.get !c) { token = "t1"; expiry = None };
        return (Error (Gcloud_auth.Unreachable { url = "u"; message = "down" })))
    in
    c := Some (creds provider);
    let c = Option.get !c in
    let* () = get "first" c in
    clock := t0 +. 3600. -. 200.;
    let* () = get "within the margin, refresh failing" c in
    (* A provider whose renewal gives a token already expired, or raises,
       while the current token is still valid; then with no token. *)
    let probe what second =
      clock := t0;
      Printf.printf "-- %s\n" what;
      let n = ref 0 in
      let c =
        creds (fun () ->
            incr n;
            if !n = 1 then
              return
                (Ok { Gcloud_auth.token = "t1"; expiry = Some (t0 +. 3600.) })
            else second ())
      in
      let* () = get "first" c in
      clock := t0 +. 3600. -. 200.;
      let* () = get "within the margin" c in
      let* () = get "again" c in
      clock := t0 +. 3600. -. 200. +. 20.;
      let* () = get "20 s later" c in
      clock := t0 +. 3600. +. 10.;
      let* () = get "expired" c in
      Printf.printf "  provider calls: %d\n" !n;
      return ()
    in
    let* () =
      probe "expired on arrival, the current token valid" (fun () ->
          return
            (Ok { Gcloud_auth.token = "dead"; expiry = Some (now () -. 1.) }))
    in
    let* () =
      probe "the provider raising, the current token valid" (fun () ->
          failwith "boom")
    in
    clock := t0;
    print_endline "-- odd expires_in";
    let odd v =
      handle (fun _ ->
          F.json (Printf.sprintf {|{"access_token":"odd","expires_in":%s}|} v));
      get ("expires_in " ^ v) (creds (Auth.authorized_user (http ()) user))
    in
    let* () =
      List.fold_left
        (fun acc v ->
          let* () = acc in
          odd v)
        (return ())
        [
          {|"nan"|};
          {|"inf"|};
          "1e400";
          {|"0x10"|};
          "-5";
          {|" 60 "|};
          "0";
          "1.5";
        ]
    in
    F.clear (srv ());
    print_endline "-- expired on arrival";
    handle (fun _ -> token_json ~expires_in:0 "dead");
    let c = creds (Auth.authorized_user (http ()) user) in
    let* () = get "first" c in
    let* () = get "again" c in
    let* () = get "again" c in
    Printf.printf "  requests: %d\n" (count ());
    return ()

  let metadata_env ?(extra = []) () =
    let l =
      [ ("GCE_METADATA_HOST", fake ()); ("GCE_METADATA_IP", fake ()) ] @ extra
    in
    fun k -> List.assoc_opt k l

  let id_token exp =
    Openapi_oauth2.Jwt.base64url {|{"alg":"RS256","typ":"JWT"}|}
    ^ "."
    ^ Openapi_oauth2.Jwt.base64url
        (Printf.sprintf {|{"aud":"https://run.example","exp":%.0f}|} exp)
    ^ ".c2ln"

  let metadata_handler ?(flavor = true) next (r : F.request) =
    let ok body =
      {
        F.status = 200;
        headers = (if flavor then [ ("Metadata-Flavor", "Google") ] else []);
        body;
      }
    in
    if F.header r "metadata-flavor" <> Some "Google" then
      { F.status = 403; headers = []; body = "Missing Metadata-Flavor" }
    else
      let path, query =
        match String.index_opt r.target '?' with
        | Some i ->
            ( String.sub r.target 0 i,
              String.sub r.target (i + 1) (String.length r.target - i - 1) )
        | None -> (r.target, "")
      in
      let p = "/computeMetadata/v1/" in
      match
        if String.starts_with ~prefix:p path then
          Some
            (String.sub path (String.length p)
               (String.length path - String.length p))
        else None
      with
      | None -> ok ""
      | Some "instance/service-accounts/default/token" ->
          let t =
            token_json ~expires_in:3599 (Printf.sprintf "gce-%d" (next ()))
          in
          {
            t with
            headers =
              (if flavor then [ ("Metadata-Flavor", "Google") ] else [])
              @ t.headers;
          }
      | Some "project/project-id" -> ok "my-project"
      | Some "instance/service-accounts/default/email" ->
          ok "123-compute@developer.gserviceaccount.com"
      | Some "instance/service-accounts/default/identity" ->
          ignore query;
          ok (id_token (t0 +. 3600.))
      | Some _ ->
          {
            F.status = 404;
            headers = [ ("Metadata-Flavor", "Google") ];
            body = "";
          }

  let no_dmi _ = Error "no DMI"

  let show_result what pp r =
    Printf.printf "%s: %s\n" what
      (match r with Ok v -> pp v | Error e -> "error: " ^ pp_auth_error e)

  let metadata () =
    print_endline "== metadata server";
    clock := t0;
    handle (metadata_handler (counter ()));
    let h = http () and getenv = metadata_env () in
    let* d = Auth.Metadata.detect h ~getenv ~read_file:no_dmi () in
    Printf.printf "detected: %b\n" d;
    requests ();
    let* d =
      Auth.Metadata.detect h
        ~getenv:(metadata_env ~extra:[ ("NO_GCE_CHECK", "true") ] ())
        ~read_file:no_dmi ()
    in
    Printf.printf "NO_GCE_CHECK=true: %b (requests: %d)\n" d (count ());
    let* d =
      Auth.Metadata.detect h ~getenv
        ~read_file:(fun f ->
          if f = "/sys/class/dmi/id/product_name" then
            Ok "Google Compute Engine\n"
          else Error f)
        ()
    in
    Printf.printf "with a Google DMI product name: %b (requests: %d)\n" d
      (count ());
    (* Attempts are counted with a retryable status. *)
    handle (fun _ -> { F.status = 503; headers = []; body = "" });
    let attempts extra =
      F.clear (srv ());
      let* d =
        Auth.Metadata.detect h ~getenv:(metadata_env ~extra ())
          ~read_file:no_dmi ()
      in
      Printf.printf "  %s: %b (requests: %d)\n"
        (match extra with
        | [] -> "no hint"
        | l -> String.concat " " (List.map (fun (k, v) -> k ^ "=" ^ v) l))
        d (count ());
      return ()
    in
    print_endline "-- detection, answered with 503";
    let* () = attempts [] in
    let* () = attempts [ ("K_SERVICE", "svc") ] in
    let* () = attempts [ ("GCE_METADATA_DETECT_RETRIES", "2") ] in
    handle (metadata_handler (counter ()));
    F.clear (srv ());
    let c = creds (Auth.Metadata.token h ~getenv ()) in
    let* () = get "token" c in
    requests ();
    let* () = get "again" c in
    Printf.printf "  requests: %d\n" (count ());
    let* () =
      get "with scopes"
        (creds (Auth.Metadata.token h ~getenv ~scopes:[ "s1"; "s2" ] ()))
    in
    requests ();
    let* r = Auth.Metadata.project_id h ~getenv () in
    show_result "project" Fun.id r;
    let* r = Auth.Metadata.email h ~getenv () in
    show_result "email" Fun.id r;
    let* r = Auth.Metadata.universe_domain h ~getenv () in
    show_result "universe" Fun.id r;
    requests ();
    let* r =
      Auth.Metadata.id_token h ~getenv ~full:true
        ~audience:"https://run.example" () ()
    in
    show_result "ID token"
      (fun (t : Gcloud_auth.token) -> show_token { t with token = "JWT" })
      r;
    requests ();
    let* r = Auth.Metadata.get h ~getenv "instance/zone" in
    show_result "missing" Fun.id r;
    F.clear (srv ());
    print_endline "-- without Metadata-Flavor in answers";
    handle (metadata_handler ~flavor:false (counter ()));
    let* d = Auth.Metadata.detect h ~getenv ~read_file:no_dmi () in
    Printf.printf "detected: %b (requests: %d)\n" d (count ());
    let* () = get "token" (creds (Auth.Metadata.token h ~getenv ())) in
    F.clear (srv ());
    return ()

  let user_id_token_and_workforce () =
    print_endline "== user credentials: ID token";
    clock := t0;
    handle (fun _ ->
        token_json
          ~extra:(Printf.sprintf {|,"id_token":"%s"|} (id_token (t0 +. 3000.)))
          "user-1");
    let* r =
      Auth.token (creds (Auth.authorized_user_id_token (http ()) user))
    in
    show "ID token"
      (Result.map
         (fun (t : Gcloud_auth.token) ->
           {
             t with
             token =
               (if t.token = id_token (t0 +. 3000.) then "the id_token" else "?");
           })
         r);
    requests ();
    handle (fun _ -> token_json "user-2");
    let* () =
      get "no openid scope"
        (creds (Auth.authorized_user_id_token (http ()) user))
    in
    F.clear (srv ());
    print_endline "== external_account_authorized_user";
    let next = counter () in
    handle (fun r ->
        if r.target <> "/sts/v1/oauth/token" then
          { F.status = 404; headers = []; body = "" }
        else
          let n = next () in
          if n = 3 then F.json {|{"access_token":"no-expiry"}|}
          else
            token_json
              ~extra:(if n = 1 then {|,"refresh_token":"rotated"|} else "")
              (Printf.sprintf "wf-%d" n));
    let f : Gcloud_auth.File.external_authorized_user =
      {
        audience =
          Some
            "//iam.googleapis.com/locations/global/workforcePools/p/providers/q";
        refresh_token = "rt";
        token_url = "https://sts.googleapis.com/v1/oauth/token";
        token_info_url = None;
        client_id = "cid";
        client_secret = "sec";
        quota_project_id = Some "q";
        universe_domain = None;
      }
    in
    let p = Auth.external_authorized_user (http ()) f in
    let* () = get "first" (creds p) in
    let* () = get "second (rotated refresh token)" (creds p) in
    requests ();
    let* () = get "no expires_in" (creds p) in
    F.clear (srv ());
    return ()

  let read_key () = In_channel.with_open_bin "test_key.pem" In_channel.input_all

  let key : Gcloud_auth.File.service_account =
    {
      client_email = "sa@p.iam.gserviceaccount.com";
      private_key = "";
      private_key_id = Some "kid-1";
      token_uri = "https://oauth2.googleapis.com/token";
      project_id = Some "key-project";
      universe_domain = None;
    }

  let signer () =
    match Gcloud_auth_service_account.signer (read_key ()) with
    | Ok s -> s
    | Error m -> failwith m

  let service_account () =
    print_endline "== service account";
    clock := t0;
    let next = counter () in
    handle (fun r ->
        match form_value "grant_type" (form_fields r.body) with
        | Some g
          when pct_decode g = "urn:ietf:params:oauth:grant-type:jwt-bearer" ->
            token_json (Printf.sprintf "sa-%d" (next ()))
        | _ -> oauth_error "unsupported_grant_type" "?");
    let c = creds (Auth.service_account (http ()) ~signer:(signer ()) key) in
    let* () = get "token" c in
    requests ();
    let* r =
      Auth.self_signed_jwt ~now ~signer:(signer ())
        (`Audience "https://storage.googleapis.com/") key ()
    in
    (match r with
    | Ok t -> (
        match jwt_parts t.token with
        | Some (h, c, n) ->
            Printf.printf "self-signed: %s %s (signature: %d chars), %s\n" h c n
              (show_token { t with token = "JWT" })
        | None -> print_endline "self-signed: not a JWT")
    | Error e -> print_endline (pp_auth_error e));
    let* r =
      Auth.self_signed_jwt ~now ~signer:(signer ())
        (`Scopes [ "a"; "b" ])
        key ()
    in
    (match r with
    | Ok t -> (
        match jwt_parts t.token with
        | Some (_, c, _) -> Printf.printf "with scopes: %s\n" c
        | None -> ())
    | Error _ -> ());
    Printf.printf "  requests: %d\n" (count ());
    return ()

  (* Plain http to a host that is not local: 127.1, which the resolver
     takes for 127.0.0.1, but which the runners' rule (dotted quads only)
     does not read as loopback. The metadata server's requests may go
     there (GCE_METADATA_HOST, as metadata.google.internal on Google
     Cloud, a name that is not resolved for the rule); a token endpoint's
     may not. *)
  let plain_http () =
    print_endline "== plain http to another host";
    clock := t0;
    let other = "127.1:" ^ List.nth (String.split_on_char ':' (fake ())) 1 in
    let show what c =
      let* r = Auth.token c in
      Printf.printf "%s: %s (requests: %d)\n" what
        (match r with
        | Ok t -> show_token t
        | Error e ->
            "error: " ^ replace_all ~sub:other ~by:"OTHER" (pp_auth_error e))
        (count ());
      F.clear (srv ());
      return ()
    in
    handle (metadata_handler (counter ()));
    let h = http () in
    let getenv k =
      List.assoc_opt k
        [ ("GCE_METADATA_HOST", other); ("GCE_METADATA_IP", other) ]
    in
    let* d = Auth.Metadata.detect h ~getenv ~read_file:no_dmi () in
    Printf.printf "metadata server detected: %b (requests: %d)\n" d (count ());
    F.clear (srv ());
    let* () =
      show "metadata server token" (creds (Auth.Metadata.token h ~getenv ()))
    in
    handle (fun _ -> token_json "sa");
    let* () =
      show "service account, token_uri in plain http"
        (creds
           (Auth.service_account h ~signer:(signer ())
              { key with token_uri = "http://" ^ other ^ "/token" }))
    in
    show "service account, token_uri in plain http to this machine"
      (creds
         (Auth.service_account h ~signer:(signer ())
            { key with token_uri = "http://" ^ fake () ^ "/token" }))

  let iam_handler (r : F.request) =
    if String.ends_with ~suffix:":generateAccessToken" r.target then
      if F.header r "authorization" = Some "Bearer denied" then
        F.json ~status:403
          {|{"error":{"code":403,"message":"Permission 'iam.serviceAccounts.getAccessToken' denied","status":"PERMISSION_DENIED"}}|}
      else
        F.json
          {|{"accessToken":"impersonated-1","expireTime":"2027-01-15T09:00:00Z"}|}
    else if String.ends_with ~suffix:":generateIdToken" r.target then
      F.json (Printf.sprintf {|{"token":"%s"}|} (id_token (t0 +. 3600.)))
    else if r.target = "/sts/v1/token" then
      let f = form_fields r.body in
      if form_value "subject_token" f = Some "no-expiry" then
        F.json {|{"access_token":"sts-x","token_type":"Bearer"}|}
      else
        F.json
          {|{"access_token":"sts-1","issued_token_type":"urn:ietf:params:oauth:token-type:access_token","token_type":"Bearer","expires_in":3600}|}
    else if r.target = "/subject" then
      F.json {|{"id_token":"subject-from-url"}|}
    else token_json "source-user"

  let impersonation () =
    print_endline "== impersonation";
    clock := t0;
    handle iam_handler;
    let h = http () in
    let target = "target@p.iam.gserviceaccount.com" in
    let* () =
      get "access token"
        (creds
           (Auth.impersonated h
              ~source:(Auth.static "source-token")
              ~delegates:
                [ "projects/-/serviceAccounts/d@p.iam.gserviceaccount.com" ]
              ~lifetime:1800 target))
    in
    requests ();
    let* r =
      Auth.impersonated_id_token h
        ~source:(Auth.static "source-token")
        ~include_email:true ~audience:"https://run.example" target ()
    in
    show_result "ID token"
      (fun (t : Gcloud_auth.token) -> show_token { t with token = "JWT" })
      r;
    requests ();
    let* () =
      get "denied"
        (creds (Auth.impersonated h ~source:(Auth.static "denied") target))
    in
    F.clear (srv ());
    let* () =
      get "source failing"
        (creds
           (Auth.impersonated h
              ~source:
                (creds (fun () ->
                     return (Error (Gcloud_auth.No_credentials "none"))))
              target))
    in
    Printf.printf "  requests: %d\n" (count ());
    print_endline "-- the source token refused";
    handle (fun r ->
        if F.header r "authorization" = Some "Bearer source-1" then
          F.json ~status:401 {|{"error":{"code":401,"message":"expired"}}|}
        else iam_handler r);
    let n = ref 0 in
    let source =
      creds (fun () ->
          incr n;
          return
            (Ok
               {
                 Gcloud_auth.token = Printf.sprintf "source-%d" !n;
                 expiry = Some (t0 +. 3600.);
               }))
    in
    let* () = get "access token" (creds (Auth.impersonated h ~source target)) in
    Printf.printf "  requests: %d, source tokens: %d\n" (count ()) !n;
    return ()

  (* The consent flow's code exchange through the runner's Oauth
     (openapi-oauth2 over Auth.http) and Gcloud_oauth.grant (the
     listener is openapi-oauth2-loopback's), then domain-wide
     delegation. *)
  let consent_client =
    match
      Gcloud_oauth.client_of_string
        ~getenv:(fun _ -> None)
        ~now:(fun () -> !clock)
        {|{"installed":{"client_id":"cid","client_secret":"GOCSPX-secret"}}|}
    with
    | Ok c -> c
    | Error e -> failwith (Format.asprintf "%a" Gcloud_auth.pp_error e)

  (* Fixed bytes, so that the output does not change: not random. *)
  let fixed_random () =
    let c = ref 0 in
    fun n ->
      String.init n (fun _ ->
          incr c;
          Char.chr (!c * 41 land 255))

  let consent_session
      ?(scope = [ "https://www.googleapis.com/auth/drive.file"; "openid" ]) () =
    Openapi_oauth2.start ~random:(fixed_random ())
      ~redirect_uri:"http://127.0.0.1:5555/" ~scope
      ~params:(Gcloud_oauth.params ())
      (Gcloud_oauth.oauth_client consent_client)

  let redirect_code s code =
    let url = Openapi_oauth2.url s in
    let q = List.nth (String.split_on_char '?' url) 1 in
    let state = Option.get (form_value "state" (form_fields q)) in
    match
      Openapi_oauth2.redirect s
        (Printf.sprintf "state=%s&code=%s&scope=openid" state code)
    with
    | Some (Ok c) -> c
    | _ -> failwith "not a redirect"

  (* The exchange, then the grant, at the scenario's clock (the
     client's). *)
  let exchange_code h s c =
    let* r = R.Oauth.exchange h s c in
    return
      (match r with
      | Error e -> Error (Gcloud_oauth.error e)
      | Ok t -> Gcloud_oauth.grant consent_client t)

  let leaks what s =
    List.iter
      (fun x ->
        let n = String.length x and m = String.length s in
        let rec has i = i + n <= m && (String.sub s i n = x || has (i + 1)) in
        if has 0 then Printf.printf "  LEAK in %s: %s\n" what x)
      [
        "GOCSPX-secret";
        "4/0A";
        "1//consent";
        "idtoken-signature";
        "ya29.in-a-body";
      ]

  (* An ID token as Google's token endpoint returns it (the signature not
     checked: a marker, looked for in errors). *)
  let id_token ?(aud = "cid") ?(iss = "https://accounts.google.com")
      ?(exp = t0 +. 3600.) ?email ?(verified = true) sub =
    let b64 = Openapi_oauth2.Jwt.base64url in
    b64 {|{"alg":"RS256","kid":"k","typ":"JWT"}|}
    ^ "."
    ^ b64
        (Printf.sprintf {|{"iss":"%s","aud":"%s","sub":"%s","exp":%.0f%s}|} iss
           aud sub exp
           (match email with
           | Some e ->
               Printf.sprintf {|,"email":"%s","email_verified":%b|} e verified
           | None -> ""))
    ^ ".idtoken-signature"

  let id_tokens =
    [
      ("user", id_token ~email:"user@example.com" "1001");
      ("other", id_token ~email:"other@example.com" "1002");
      ("unverified", id_token ~email:"user@example.com" ~verified:false "1001");
      ("no-email", id_token "1001");
      ("expired", id_token ~email:"user@example.com" ~exp:(t0 -. 10.) "1001");
      ( "another-audience",
        id_token ~aud:"other-client" ~email:"user@example.com" "1001" );
      ( "another-issuer",
        id_token ~iss:"https://evil.example" ~email:"user@example.com" "1001" );
    ]

  let consent () =
    print_endline "== consent: the code exchange";
    clock := t0;
    let next = counter () in
    handle (fun r ->
        let f = form_fields r.body in
        match (form_value "grant_type" f, form_value "code" f) with
        | Some "authorization_code", Some c when pct_decode c = "4/0Agood" ->
            token_json
              ~extra:
                {|,"refresh_token":"1//consent","scope":"https://www.googleapis.com/auth/drive.file openid","id_token":"x.y.z"|}
              "first"
        | Some "authorization_code", Some c
          when pct_decode c = "4/0Aaccess-only" ->
            token_json "first"
        | Some "authorization_code", Some c
          when pct_decode c = "4/0Aunavailable" ->
            F.json ~status:503
              {|{"error":{"code":503,"message":"The service is unavailable.","status":"UNAVAILABLE"}}|}
        | Some "authorization_code", Some c when pct_decode c = "4/0Amalformed"
          ->
            F.json
              {|{"access_token":"ya29.in-a-body","expires_in":"soon","refresh_token":"1//consent"}|}
        | Some "authorization_code", Some c
          when String.starts_with ~prefix:"4/0Aid-" (pct_decode c) ->
            let name =
              let c = pct_decode c in
              String.sub c 7 (String.length c - 7)
            in
            token_json
              ~extra:
                (Printf.sprintf
                   {|,"refresh_token":"1//consent","scope":"openid email","id_token":"%s"|}
                   (List.assoc name id_tokens))
              "first"
        | Some "authorization_code", _ ->
            oauth_error "invalid_grant" "Malformed auth code."
        | _ -> token_json (Printf.sprintf "refreshed-%d" (next ())));
    let h = http () in
    let s = consent_session () in
    let* r = exchange_code h s (redirect_code s "4/0Agood") in
    let user_agent () =
      match F.requests (srv ()) with
      | r :: _ -> F.header r "user-agent"
      | [] -> None
    in
    let exchange_agent = user_agent () in
    requests ();
    match r with
    | Error e ->
        print_endline ("exchange: " ^ pp_auth_error e);
        return ()
    | Ok g -> (
        Printf.printf "grant: refresh token %s, client %s, first token %s\n"
          g.user.refresh_token g.user.client_id (show_token g.token);
        Printf.printf "  granted: %s\n" (String.concat " " g.granted_scopes);
        let saved = Gcloud_auth.File.authorized_user_to_string g.user in
        Printf.printf "  saved: read back the same: %b\n"
          (Gcloud_auth.File.of_string saved
          = Ok (Gcloud_auth.File.Authorized_user g.user));
        let c = Auth.of_grant h ~quota_project:"billing" g in
        let* () = get "of_grant" c in
        Printf.printf "  requests: %d\n" (count ());
        clock := t0 +. 3600.;
        let* () = get "an hour later" c in
        Printf.printf "  the exchange's User-Agent is the refresh's: %b\n"
          (exchange_agent <> None && exchange_agent = user_agent ());
        requests ();
        let failing what code =
          let* r = exchange_code h s (redirect_code s code) in
          (match r with
          | Ok _ -> Printf.printf "%s: a grant\n" what
          | Error e ->
              let m = pp_auth_error e in
              leaks what m;
              Printf.printf "%s: %s\n" what m);
          Printf.printf "  requests: %d\n" (count ());
          return ()
        in
        let* () = failing "no refresh token" "4/0Aaccess-only" in
        let* () = failing "a code refused" "4/0Abad" in
        (* A code works once: not sent again after a 503. *)
        let* () = failing "a 503" "4/0Aunavailable" in
        let* () =
          failing "a token response that does not decode" "4/0Amalformed"
        in
        let d = Auth.describe c in
        leaks "describe" d;
        Printf.printf "describe: %s\n" d;
        (* of_grant used once its first token has expired: the refresh
           grant, not "already expired" first. *)
        clock := t0;
        let* r = exchange_code h s (redirect_code s "4/0Agood") in
        F.clear (srv ());
        match r with
        | Error e ->
            print_endline ("exchange: " ^ pp_auth_error e);
            return ()
        | Ok g ->
            let c = Auth.of_grant h g in
            clock := t0 +. 4000.;
            let* () = get "of_grant, used after its first token expired" c in
            requests ();
            (* Who consented: the ID token's claims, checked against the
               login_hint. *)
            clock := t0;
            print_endline "-- the account that consented";
            let identity (g : Gcloud_auth.Consent.grant) =
              match g.identity with
              | None -> "no identity"
              | Some i ->
                  Printf.sprintf "sub %s, email %s%s" i.sub
                    (Option.value i.email ~default:"none")
                    (if i.email_verified then " (verified)" else "")
            in
            Printf.printf "x.y.z (not decodable): %s\n" (identity g);
            let check login_hint g =
              let what = "login_hint " ^ login_hint in
              match Gcloud_oauth.check_login_hint ~login_hint g with
              | Ok () -> Printf.printf "  %s: the same account\n" what
              | Error e ->
                  let m = pp_auth_error e in
                  leaks what m;
                  Printf.printf "  %s: %s\n" what m
            in
            let rec each = function
              | [] -> return ()
              | (name, _) :: rest -> (
                  let s = consent_session ~scope:[ "openid"; "email" ] () in
                  let* r =
                    exchange_code h s (redirect_code s ("4/0Aid-" ^ name))
                  in
                  F.clear (srv ());
                  match r with
                  | Error e ->
                      Printf.printf "%s: %s\n" name (pp_auth_error e);
                      each rest
                  | Ok g ->
                      Printf.printf "%s: %s\n" name (identity g);
                      check "User@Example.com" g;
                      check "1001" g;
                      each rest)
            in
            let* () = each id_tokens in
            print_endline "x.y.z:";
            check "user@example.com" g;
            return ())

  (* The whole loopback flow, the listener run the runner's way
     (R.authorize): the authorization URL given to [show], a browser (a
     thread) sending the redirect to the listener, the code exchanged with
     the runner's Oauth at the fake token endpoint (which checks the PKCE
     verifier against the URL's challenge, and the redirect URI), the
     grant, the authorized_user file saved, loaded, and used for tokens,
     the second one after the first has expired (the scenario's clock).
     Then requests with another state or none, ignored before the
     redirect, a code that the token endpoint refuses, and a wait
     cancelled while the listener waits (once it has answered a request).
     Bounded: the listener's deadline (20 s), the browser's socket
     timeouts (5 s), every wait for a thread 5 s. *)

  (* The first line of the listener's answer to [GET target], as a browser
     on this machine sends it. *)
  let browse port target =
    let fd = Unix.socket ~cloexec:true Unix.PF_INET Unix.SOCK_STREAM 0 in
    Fun.protect
      ~finally:(fun () -> Unix.close fd)
      (fun () ->
        Unix.setsockopt_float fd Unix.SO_RCVTIMEO 5.;
        Unix.setsockopt_float fd Unix.SO_SNDTIMEO 5.;
        Unix.connect fd (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
        let raw =
          Printf.sprintf "GET %s HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n\r\n" target
            port
        in
        ignore (Unix.write_substring fd raw 0 (String.length raw));
        let b = Buffer.create 512 and chunk = Bytes.create 1024 in
        let rec read () =
          match Unix.read fd chunk 0 1024 with
          | 0 -> ()
          | n ->
              Buffer.add_subbytes b chunk 0 n;
              if Buffer.length b < 65536 then read ()
          | exception Unix.Unix_error _ -> ()
        in
        read ();
        let r = Buffer.contents b in
        match String.index_opt r '\r' with
        | Some i -> String.sub r 0 i
        | None -> r)

  (* Whether nothing listens on the port any more, checked every 10 ms, 5 s
     at most. *)
  let port_freed port =
    let refused () =
      let fd = Unix.socket ~cloexec:true Unix.PF_INET Unix.SOCK_STREAM 0 in
      Fun.protect
        ~finally:(fun () -> Unix.close fd)
        (fun () ->
          match
            Unix.connect fd (Unix.ADDR_INET (Unix.inet_addr_loopback, port))
          with
          | () -> false
          | exception Unix.Unix_error (Unix.ECONNREFUSED, _, _) -> true
          | exception Unix.Unix_error _ -> false)
    in
    let rec go n =
      if refused () then return true
      else if n = 0 then return false
      else
        let* () = sleep 0.01 in
        go (n - 1)
    in
    go 500

  let rec until n f =
    if f () || n = 0 then return (f ())
    else
      let* () = sleep 0.01 in
      until (n - 1) f

  let url_param url k =
    match String.split_on_char '?' url with
    | [ _; q ] -> Option.map pct_decode (form_value k (form_fields q))
    | _ -> None

  type flow = {
    outcome :
      [ `Done of
        ( Openapi_oauth2.session * Openapi_oauth2.code,
          Openapi_oauth2.error )
        result
      | `Cancelled ];
    port : int;
    url : string;
    before : string list;
        (** The first lines of the listener's answers to [before]'s
            requests. *)
    browser : string;  (** The first line of the listener's answer. *)
    thread : (unit, Openapi_oauth2.error) result option;
        (** What [authorize] returned in its thread, once it has. *)
  }

  (* One flow: the browser started by [show] sends [before state]'s
     requests, then [target state]. *)
  let flow ?cancel ?(answered = Atomic.make false) ?(before = fun _ -> [])
      target =
    let listener = Openapi_oauth2_loopback.listen () in
    let port = Openapi_oauth2_loopback.port listener in
    let url = ref "" and browser = ref None and answer = ref "-" in
    let befores = ref [] in
    let thread = Atomic.make None in
    let browse t = try browse port t with e -> Printexc.to_string e in
    let show u =
      url := u;
      let state = Option.value ~default:"" (url_param u "state") in
      browser :=
        Some
          (Thread.create
             (fun () ->
               befores := List.map browse (before state);
               answer := browse (target state);
               Atomic.set answered true)
             ())
    in
    let* outcome =
      R.authorize ?cancel listener (fun () ->
          let r =
            Openapi_oauth2_loopback.authorize ~timeout:20. ~listener ~show
              ~scope:[ "openid"; "email" ]
              ~params:(Gcloud_oauth.params ~login_hint:"user@example.com" ())
              (Gcloud_oauth.oauth_client consent_client)
          in
          Atomic.set thread (Some (Result.map ignore r));
          r)
    in
    let* _ = until 500 (fun () -> Atomic.get thread <> None) in
    Option.iter Thread.join !browser;
    return
      {
        outcome;
        port;
        url = !url;
        before = !befores;
        browser = !answer;
        thread = Atomic.get thread;
      }

  let flow_error e = scrub (Format.asprintf "%a" Openapi_oauth2.pp_error e)

  (* Token requests that get no response, against a server of their own:
     one bound but refusing connections until the first retry ([refused
     once]; httpc did not send the request: Not_sent), or never listening,
     or answering 503 or 429, or closing the connection once it has read
     the request (a transport error). The code exchange and
     openapi-oauth2's refresh, which may not be sent twice, are sent again
     only when they were not sent, within the client's attempts (3); the
     refresh grant of user credentials, which may, after a 503 too. *)
  let unsent () =
    print_endline "== token requests without a response";
    clock := t0;
    let case what ?(listen = true) ?(on_retry = true) ~answer request =
      let s = F.start ~listen () in
      let addr = F.address s in
      F.set_handler s (fun _ ->
          match answer with
          | `Token ->
              token_json ~extra:{|,"refresh_token":"1//unsent"|} "unsent"
          | `Status 503 ->
              F.json ~status:503
                {|{"error":{"code":503,"message":"The service is unavailable.","status":"UNAVAILABLE"}}|}
          | `Status n -> oauth_error ~status:n "slow_down" "Too many requests."
          | `Drop -> raise F.Drop);
      let events = ref [] in
      let kind : Openapi_runner.error -> string = function
        | Not_sent _ -> "Not_sent"
        | Transport _ -> "Transport"
        | Unsendable _ -> "Unsendable"
        | Status { status; _ }
        | Api { status; _ }
        | Unexpected { status; _ }
        | Rate_limited { error = Status { status; _ } | Api { status; _ }; _ }
          ->
            Printf.sprintf "HTTP %d" status
        | _ -> "another error"
      in
      let log : Openapi_runner.Log.event -> unit = function
        | Retry { attempt; error; _ } ->
            events :=
              Printf.sprintf "attempt %d: %s, retried" attempt (kind error)
              :: !events;
            if on_retry then F.listen s
        | Failure { attempt; error; _ } ->
            events :=
              Printf.sprintf "attempt %d: %s" attempt (kind error) :: !events
        | _ -> ()
      in
      let h =
        let h = R.http ~log ~now () in
        let prefix = "https://oauth2.googleapis.com" in
        {
          h with
          Auth.send =
            (fun ?timeout ?attempts ?idempotent ?allow_http r ->
              let url =
                if String.starts_with ~prefix r.url then
                  "http://" ^ addr ^ "/oauth2"
                  ^ String.sub r.url (String.length prefix)
                      (String.length r.url - String.length prefix)
                else r.url
              in
              h.send ?timeout ?attempts ?idempotent ?allow_http { r with url });
        }
      in
      let* r = request h in
      Printf.printf "%s: %s\n  %s; requests received: %d\n" what
        (match r with
        | Ok t -> t
        | Error (Gcloud_auth.Unreachable { url; message })
          when String.ends_with ~suffix:"(the request was not sent)" message ->
            (* httpc's message names the backend's exception. *)
            url ^ ": unreachable (the request was not sent)"
        | Error e ->
            replace_all ~sub:addr ~by:"FAKE"
              (Format.asprintf "%a" Gcloud_auth.pp_error e))
        (match List.rev !events with
        | [] -> "no failed attempt"
        | l -> String.concat "; " l)
        (List.length (F.requests s));
      F.stop s;
      return ()
    in
    let exchange h =
      let s = consent_session () in
      let* r = R.Oauth.exchange h s (redirect_code s "4/0Agood") in
      return
        (match r with
        | Ok (t : Openapi_oauth2.token) -> Ok ("a token, " ^ t.access_token)
        | Error e -> Error (Gcloud_oauth.error e))
    in
    let refresh h =
      let t : Openapi_oauth2.token =
        {
          access_token = "old";
          token_type = "Bearer";
          expires_at = None;
          refresh_token = Some "1//consent";
          refresh_token_expires_at = None;
          scope = None;
          id_token = None;
        }
      in
      let* r = R.Oauth.refresh h (Gcloud_oauth.oauth_client consent_client) t in
      return
        (match r with
        | Ok (t : Openapi_oauth2.token) -> Ok ("a token, " ^ t.access_token)
        | Error e -> Error (Gcloud_oauth.error e))
    in
    let user_refresh h =
      let user : Gcloud_auth.File.authorized_user =
        {
          client_id = "cid";
          client_secret = "secret";
          refresh_token = "1//rt";
          quota_project_id = None;
          universe_domain = None;
        }
      in
      let* r = Auth.authorized_user h user () in
      return
        (Result.map (fun (t : Gcloud_auth.token) -> "a token, " ^ t.token) r)
    in
    let* () =
      case "the code exchange, refused once" ~listen:false ~answer:`Token
        exchange
    in
    let* () =
      case "the code exchange, refused" ~listen:false ~on_retry:false
        ~answer:`Token exchange
    in
    let* () = case "the code exchange, a 503" ~answer:(`Status 503) exchange in
    let* () = case "the code exchange, a 429" ~answer:(`Status 429) exchange in
    let* () =
      case "the code exchange, the connection closed" ~answer:`Drop exchange
    in
    let* () =
      case "Oauth.refresh, refused once" ~listen:false ~answer:`Token refresh
    in
    let* () =
      case "Oauth.refresh, the connection closed" ~answer:`Drop refresh
    in
    let* () =
      case "user credentials' refresh, refused once" ~listen:false
        ~answer:`Token user_refresh
    in
    case "user credentials' refresh, a 503" ~answer:(`Status 503) user_refresh

  (* Signing out: Oauth.revoke at Gcloud_oauth.oauth_client's revocation
     endpoint (Google's, rewritten to the fake's): the refresh token if
     the token has one, else the access token, with the client's
     credentials. A success; Google's answer to a token that it no longer
     knows (invalid_token, a 400: not retried); a 503, retried. *)
  let revoke () =
    print_endline "== consent: signing out (revoke)";
    clock := t0;
    let unavailable = ref 1 in
    handle (fun r ->
        let f = form_fields r.body in
        match (r.target, Option.map pct_decode (form_value "token" f)) with
        | "/oauth2/revoke", Some "1//unknown" ->
            oauth_error "invalid_token" "Token expired or revoked"
        | "/oauth2/revoke", Some "1//busy" when !unavailable > 0 ->
            decr unavailable;
            F.json ~status:503
              {|{"error":{"code":503,"message":"The service is unavailable.","status":"UNAVAILABLE"}}|}
        | "/oauth2/revoke", Some _ -> F.json ~status:200 ""
        | _ -> F.json ~status:404 "{}");
    let h = http () in
    let token ?refresh_token access_token : Openapi_oauth2.token =
      {
        access_token;
        token_type = "Bearer";
        expires_at = None;
        refresh_token;
        refresh_token_expires_at = None;
        scope = None;
        id_token = None;
      }
    in
    let case what t =
      let* r = Oauth.revoke h (Gcloud_oauth.oauth_client consent_client) t in
      (match r with
      | Ok () -> Printf.printf "%s: revoked\n" what
      | Error e ->
          Printf.printf "%s: %s\n  as gcloud's: %s\n" what
            (scrub (Format.asprintf "%a" Openapi_oauth2.pp_error e))
            (pp_auth_error (Gcloud_oauth.error e)));
      return ()
    in
    let* () =
      case "a refresh token" (token ~refresh_token:"1//consent" "ya29.a")
    in
    requests ();
    let* () = case "an access token alone" (token "ya29.alone") in
    requests ();
    let* () =
      case "a token Google no longer knows"
        (token ~refresh_token:"1//unknown" "ya29.b")
    in
    Printf.printf "  requests: %d\n" (count ());
    let* () = case "a 503 first" (token ~refresh_token:"1//busy" "ya29.c") in
    Printf.printf "  requests: %d\n" (count ());
    return ()

  let loopback () =
    print_endline "== consent: the loopback flow, the runner's way";
    clock := t0;
    let next = counter () in
    let url = ref "" in
    let checks = ref [] in
    handle (fun r ->
        let f = form_fields r.body in
        let v k = Option.map pct_decode (form_value k f) in
        match v "grant_type" with
        | Some "authorization_code" ->
            let challenge = url_param !url "code_challenge" in
            checks :=
              [
                ( "the verifier matches the URL's challenge",
                  match (v "code_verifier", challenge) with
                  | Some cv, Some c ->
                      Openapi_oauth2.Jwt.base64url
                        (Openapi_runtime.Sha256.digest cv)
                      = c
                  | _ -> false );
                ( "the redirect URI is the URL's",
                  v "redirect_uri" <> None
                  && v "redirect_uri" = url_param !url "redirect_uri" );
                ( "the client secret sent",
                  v "client_secret" = Some "GOCSPX-secret" );
              ];
            if v "code" = Some "4/0Agood" then
              token_json
                ~extra:
                  (Printf.sprintf
                     {|,"refresh_token":"1//consent","scope":"openid email","id_token":"%s"|}
                     (List.assoc "user" id_tokens))
                "first"
            else oauth_error "invalid_grant" "Malformed auth code."
        | Some "refresh_token" ->
            token_json (Printf.sprintf "refreshed-%d" (next ()))
        | _ -> oauth_error "unsupported_grant_type" "?");
    let h = http () in
    let redirect code state =
      Printf.sprintf "/?state=%s&code=%s&scope=openid+email" state code
    in
    let thread_outcome fl =
      match fl.thread with
      | None -> "still running"
      | Some (Ok ()) -> "a code"
      | Some (Error e) -> flow_error e
    in
    (* The whole flow. *)
    let* fl = flow (redirect "4%2F0Agood") in
    url := fl.url;
    Printf.printf "the authorization URL: %s, redirect_uri %s\n"
      (List.hd (String.split_on_char '?' fl.url))
      (if
         url_param fl.url "redirect_uri"
         = Some (Printf.sprintf "http://127.0.0.1:%d/" fl.port)
       then "the listener's"
       else "?");
    Printf.printf "  the browser: %s\n" fl.browser;
    let* freed = port_freed fl.port in
    Printf.printf "  the listener closed after the flow: %b\n" freed;
    let* () =
      match fl.outcome with
      | `Cancelled -> return (print_endline "  cancelled")
      | `Done (Error e) -> return (print_endline ("  " ^ flow_error e))
      | `Done (Ok (session, code)) -> (
          let* r = R.Oauth.exchange h session code in
          List.iter (fun (k, b) -> Printf.printf "  %s: %b\n" k b) !checks;
          Printf.printf "  requests: %d\n" (count ());
          match Result.map_error Gcloud_oauth.error r with
          | Error e -> return (print_endline ("  exchange: " ^ pp_auth_error e))
          | Ok token -> (
              match Gcloud_oauth.grant consent_client token with
              | Error e ->
                  return (print_endline ("  grant: " ^ pp_auth_error e))
              | Ok g -> (
                  Printf.printf "  grant: refresh token %s, first token %s\n"
                    g.user.refresh_token (show_token g.token);
                  Printf.printf "  login_hint user@example.com: %s\n"
                    (match
                       Gcloud_oauth.check_login_hint
                         ~login_hint:"user@example.com" g
                     with
                    | Ok () -> "the same account"
                    | Error e -> pp_auth_error e);
                  let file = Filename.concat !tmp "consent.json" in
                  match Gcloud_auth_consent.save file g.user with
                  | Error m -> return (print_endline ("  save: " ^ scrub m))
                  | Ok () -> (
                      Printf.printf "  saved, mode %o\n"
                        (Unix.stat file).st_perm;
                      match Gcloud_auth_consent.load file with
                      | Error m -> return (print_endline ("  load: " ^ scrub m))
                      | Ok u -> (
                          Printf.printf "  loaded: the grant's user: %b\n"
                            (u = g.user);
                          match
                            Auth.of_file h
                              ~getenv:(fun _ -> None)
                              (Gcloud_auth.File.Authorized_user u)
                          with
                          | Error e ->
                              return
                                (print_endline
                                   ("  of_file: " ^ pp_auth_error e))
                          | Ok c ->
                              let* () = get "  the loaded credentials" c in
                              clock := t0 +. 3600.;
                              let* () = get "  an hour later" c in
                              requests ();
                              return ())))))
    in
    (* Requests with another session's state, or none, ignored (a web page
       cannot end the sign-in); then the redirect. *)
    clock := t0;
    checks := [];
    let* fl =
      flow
        ~before:(fun _ ->
          [
            redirect "4%2F0Aother" "another-state";
            "/?error=access_denied&state=another-state";
            "/?code=4%2F0Aother";
          ])
        (redirect "4%2F0Agood")
    in
    Printf.printf "another state, or none, then the redirect: the browser: %s\n"
      (String.concat ", " (fl.before @ [ fl.browser ]));
    (match fl.outcome with
    | `Done (Error e) ->
        Printf.printf "  %s\n" (pp_auth_error (Gcloud_oauth.error e))
    | `Done (Ok (_, code)) ->
        Printf.printf "  a code, the redirect's scope: %s\n"
          (Option.value ~default:"-" (Openapi_oauth2.code_scope code))
    | `Cancelled -> print_endline "  cancelled");
    let* freed = port_freed fl.port in
    Printf.printf "  the listener closed: %b; token requests: %d\n" freed
      (count ());
    (* A code that the token endpoint refuses. *)
    let* fl = flow (redirect "4%2F0Abad") in
    url := fl.url;
    Printf.printf "a code refused: the browser: %s\n" fl.browser;
    let* () =
      match fl.outcome with
      | `Done (Ok (session, code)) ->
          let* r = R.Oauth.exchange h session code in
          (match r with
          | Ok _ -> print_endline "  a token"
          | Error e ->
              let m = pp_auth_error (Gcloud_oauth.error e) in
              leaks "a code refused" m;
              Printf.printf "  %s\n" m);
          Printf.printf "  requests: %d\n" (count ());
          return ()
      | `Done (Error e) -> return (print_endline ("  " ^ flow_error e))
      | `Cancelled -> return (print_endline "  cancelled")
    in
    (* Cancelled while the listener waits: once it has answered a request
       that is not the redirect (a bare GET /, ignored). *)
    let answered = Atomic.make false in
    let cancel () =
      let* _ = until 500 (fun () -> Atomic.get answered) in
      return ()
    in
    let* fl = flow ~cancel ~answered (fun _ -> "/") in
    Printf.printf "cancelled: the browser: %s\n" fl.browser;
    Printf.printf "  the caller: %s\n"
      (match fl.outcome with
      | `Cancelled -> "cancelled"
      | `Done (Ok _) -> "a code"
      | `Done (Error e) -> flow_error e);
    Printf.printf "  the listener's thread: %s\n" (thread_outcome fl);
    let* freed = port_freed fl.port in
    Printf.printf "  the port freed: %b; token requests: %d\n" freed (count ());
    return ()

  let delegation () =
    print_endline "== domain-wide delegation";
    clock := t0;
    let next = counter () in
    handle (fun r ->
        if String.ends_with ~suffix:":signJwt" r.target then
          if F.header r "authorization" = Some "Bearer denied" then
            F.json ~status:403
              {|{"error":{"code":403,"message":"Permission 'iam.serviceAccounts.signJwt' denied","status":"PERMISSION_DENIED"}}|}
          else
            F.json
              {|{"keyId":"k1","signedJwt":"eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJ1In0.c2ln"}|}
        else
          match form_value "grant_type" (form_fields r.body) with
          | Some g
            when pct_decode g = "urn:ietf:params:oauth:grant-type:jwt-bearer" ->
              token_json (Printf.sprintf "dwd-%d" (next ()))
          | _ -> oauth_error "unsupported_grant_type" "?");
    let h = http () in
    let scopes = [ "https://www.googleapis.com/auth/gmail.readonly" ] in
    let* () =
      get "with a key"
        (creds
           (Auth.service_account h ~signer:(signer ()) ~scopes
              ~subject:"user@example.com" key))
    in
    requests ();
    let* () =
      get "keyless (signJwt)"
        (creds
           (Auth.impersonated h
              ~source:(Auth.static "source-token")
              ~delegates:
                [ "projects/-/serviceAccounts/d@p.iam.gserviceaccount.com" ]
              ~scopes ~subject:"user@example.com"
              "target@p.iam.gserviceaccount.com"))
    in
    requests ();
    let* () =
      get "signJwt denied"
        (creds
           (Auth.impersonated h ~source:(Auth.static "denied") ~scopes
              ~subject:"user@example.com" "target@p.iam.gserviceaccount.com"))
    in
    F.clear (srv ());
    let* () =
      get "another universe"
        (creds
           (Auth.impersonated h
              ~source:(Auth.static "source-token")
              ~universe_domain:"example.test" ~scopes
              ~subject:"user@example.com" "target@p.iam.gserviceaccount.com"))
    in
    let file ?universe_domain what f =
      match
        Auth.of_file h ?universe_domain
          ~getenv:(fun _ -> None)
          ~signer_of_pem:(fun _ -> Ok (signer ()))
          ~scopes ~subject:"user@example.com" f
      with
      | Ok _ -> Printf.printf "%s: credentials\n" what
      | Error e -> Printf.printf "%s: %s\n" what (pp_auth_error e)
    in
    file "of_file, a key" (Gcloud_auth.File.Service_account key);
    file "of_file, a key of another universe"
      (Gcloud_auth.File.Service_account
         { key with universe_domain = Some "example.test" });
    file ~universe_domain:"example.test"
      "of_file, a key of that universe, expected"
      (Gcloud_auth.File.Service_account
         { key with universe_domain = Some "example.test" });
    file "of_file, a user" (Gcloud_auth.File.Authorized_user user);
    Printf.printf "  requests: %d\n" (count ());
    return ()

  let write_file name contents =
    let path = Filename.concat !tmp name in
    Out_channel.with_open_bin path (fun oc -> output_string oc contents);
    path

  let external_file ?(extra = "") source =
    Printf.sprintf
      {|{"type":"external_account","audience":"//iam.googleapis.com/projects/1/locations/global/workloadIdentityPools/pool/providers/prov","subject_token_type":"urn:ietf:params:oauth:token-type:jwt","token_url":"https://sts.googleapis.com/v1/token","credential_source":%s%s}|}
      source extra

  let external_ s =
    match Gcloud_auth.File.of_string s with
    | Ok (External_account e) -> e
    | Ok _ -> failwith "not external"
    | Error m -> failwith m

  let federation () =
    print_endline "== workload identity federation";
    clock := t0;
    handle iam_handler;
    let h = http () in
    let subject =
      write_file "subject.json" {|{"id_token":"subject-from-file"}|}
    in
    let file_source =
      Printf.sprintf
        {|{"file":"%s","format":{"type":"json","subject_token_field_name":"id_token"}}|}
        subject
    in
    let* () =
      get "file source"
        (creds
           (Auth.external_account h (external_ (external_file file_source))))
    in
    requests ();
    let url_source =
      Printf.sprintf
        {|{"url":"http://%s/subject","headers":{"Metadata":"True"},"format":{"type":"json","subject_token_field_name":"id_token"}}|}
        (fake ())
    in
    let* () =
      get "URL source, impersonation"
        (creds
           (Auth.external_account h ~trust_urls:true
              (external_
                 (external_file url_source
                    ~extra:
                      {|,"service_account_impersonation_url":"https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/sa@p.iam.gserviceaccount.com:generateAccessToken","service_account_impersonation":{"token_lifetime_seconds":600}|}))))
    in
    requests ();
    let workforce =
      Printf.sprintf
        {|{"type":"external_account","audience":"//iam.googleapis.com/locations/global/workforcePools/wf/providers/p","subject_token_type":"urn:ietf:params:oauth:token-type:id_token","workforce_pool_user_project":"wf-project","credential_source":%s}|}
        file_source
    in
    let* () =
      get "workforce pool"
        (creds (Auth.external_account h (external_ workforce)))
    in
    requests ();
    let with_client =
      Printf.sprintf
        {|{"type":"external_account","audience":"a","subject_token_type":"t","token_url":"https://sts.googleapis.com/v1/token","client_id":"id","client_secret":"pw","credential_source":{"file":"%s"}}|}
        (write_file "subject.txt" "no-expiry\n")
    in
    let* () =
      get "no expires_in"
        (creds (Auth.external_account h (external_ with_client)))
    in
    requests ();
    let* () =
      get "missing subject file"
        (creds
           (Auth.external_account h
              (external_
                 (external_file (Printf.sprintf {|{"file":"%s/none"}|} !tmp)))))
    in
    let* () =
      get "executable"
        (creds
           (Auth.external_account h
              (external_
                 (external_file {|{"executable":{"command":"/bin/true"}}|}))))
    in
    let* () =
      get "AWS"
        (creds
           (Auth.external_account h
              (external_ (external_file {|{"environment_id":"aws1"}|}))))
    in
    Printf.printf "  requests: %d\n" (count ());
    return ()

  let show_creds what = function
    | Error e ->
        Printf.printf "%s: error: %s\n" what (pp_auth_error e);
        return ()
    | Ok c ->
        let* p = Auth.project_id c in
        let* t = Auth.token c in
        Printf.printf "%s: %s; quota project %s; project %s; universe %s; %s\n"
          what
          (scrub (Auth.describe c))
          (Option.value ~default:"-" (Auth.quota_project c))
          (Option.value ~default:"-" p)
          (Auth.universe_domain c)
          (match t with
          | Ok t -> "token " ^ show_token t
          | Error e -> "error: " ^ pp_auth_error e);
        return ()

  let user_file =
    {|{"type":"authorized_user","client_id":"cid","client_secret":"s","refresh_token":"1//rt","quota_project_id":"file-quota"}|}

  (* The scopes asked for: IAM Credentials' bodies, the claims of the
     assertions sent to the token endpoint. *)
  let scopes_sent () =
    List.iter
      (fun (r : F.request) ->
        let t = pct_decode r.target in
        if
          String.ends_with ~suffix:":generateAccessToken" t
          || String.ends_with ~suffix:":signJwt" t
        then
          Printf.printf "  > %s %s\n"
            (List.nth
               (String.split_on_char ':' t)
               (List.length (String.split_on_char ':' t) - 1))
            (scrub r.body)
        else
          match form_value "assertion" (form_fields r.body) with
          | Some a -> (
              match jwt_parts (pct_decode a) with
              | Some (_, c, _) -> Printf.printf "  > assertion %s\n" c
              | None -> ())
          | None -> ())
      (F.requests (srv ()));
    F.clear (srv ())

  (* An impersonated_service_account file's scopes against the caller's (as
     google-auth 2.62.0, load_credentials_from_file's scopes first,
     default's the file's first); ~subject without ~scopes or with an empty
     one, refused before any request. *)
  let scopes_and_subjects () =
    print_endline "== scopes of an impersonated file; ~subject and ~scopes";
    clock := t0;
    handle (fun r ->
        if String.ends_with ~suffix:":signJwt" r.target then
          F.json
            {|{"keyId":"k1","signedJwt":"eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJ1In0.c2ln"}|}
        else
          match form_value "grant_type" (form_fields r.body) with
          | Some g
            when pct_decode g = "urn:ietf:params:oauth:grant-type:jwt-bearer" ->
              token_json "dwd"
          | _ -> iam_handler r);
    let h = http () in
    let imp_json =
      {|{"type":"impersonated_service_account","service_account_impersonation_url":"https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/t@p.iam.gserviceaccount.com:generateAccessToken","scopes":["https://www.googleapis.com/auth/file-scope"],"source_credentials":|}
      ^ user_file ^ "}"
    in
    let imp =
      match Gcloud_auth.File.of_string imp_json with
      | Ok f -> f
      | Error m -> failwith m
    in
    let mine = [ "https://www.googleapis.com/auth/mine" ] in
    let run what f =
      match f () with
      | Ok c ->
          let* t = Auth.token c in
          (match t with
          | Ok _ -> Printf.printf "%s:\n" what
          | Error e -> Printf.printf "%s: %s\n" what (pp_auth_error e));
          scopes_sent ();
          return ()
      | Error e ->
          Printf.printf "%s: %s\n" what (pp_auth_error e);
          F.clear (srv ());
          return ()
      | exception Invalid_argument m ->
          Printf.printf "%s: Invalid_argument %s\n" what m;
          return ()
    in
    let no_env _ = None in
    let path = write_file "imp-scopes.json" imp_json in
    let adc =
      let l = [ ("GOOGLE_APPLICATION_CREDENTIALS", path); ("HOME", !tmp) ] in
      fun k -> List.assoc_opt k l
    in
    let key_signer _ = Ok (signer ()) in
    let* () =
      run "of_file, no ~scopes" (fun () -> Auth.of_file h ~getenv:no_env imp)
    in
    let* () =
      run "of_file ~scopes" (fun () ->
          Auth.of_file h ~getenv:no_env ~scopes:mine imp)
    in
    let* () =
      run "of_file ~scopes:[]" (fun () ->
          Auth.of_file h ~getenv:no_env ~scopes:[] imp)
    in
    let* () =
      run "of_file ~subject ~scopes" (fun () ->
          Auth.of_file h ~getenv:no_env ~scopes:mine ~subject:"user@example.com"
            imp)
    in
    let* () =
      let* r = Auth.default h ~getenv:adc ~scopes:mine () in
      run "default ~scopes" (fun () -> r)
    in
    let* () =
      let* r =
        Auth.default h ~getenv:adc ~scopes:mine ~subject:"user@example.com" ()
      in
      run "default ~subject ~scopes" (fun () -> r)
    in
    (* ~subject without ~scopes, or empty. *)
    let* () =
      run "service_account ~subject, no ~scopes" (fun () ->
          Ok
            (creds
               (Auth.service_account h ~signer:(signer ())
                  ~subject:"user@example.com" key)))
    in
    let* () =
      run "impersonated ~subject, no ~scopes" (fun () ->
          Ok
            (creds
               (Auth.impersonated h
                  ~source:(Auth.static "source-token")
                  ~subject:"user@example.com" "target@p.iam.gserviceaccount.com")))
    in
    let* () =
      run "of_file, a key, ~subject, no ~scopes" (fun () ->
          Auth.of_file h ~getenv:no_env ~signer_of_pem:key_signer
            ~subject:"user@example.com" (Gcloud_auth.File.Service_account key))
    in
    let* () =
      run "of_file, impersonated, ~subject, ~scopes:[]" (fun () ->
          Auth.of_file h ~getenv:no_env ~scopes:[] ~subject:"user@example.com"
            imp)
    in
    let* () =
      let* r = Auth.default h ~getenv:adc ~subject:"user@example.com" () in
      run "default ~subject, no ~scopes" (fun () -> r)
    in
    let* () =
      run "service_account ~subject:\"\"" (fun () ->
          Ok
            (creds
               (Auth.service_account h ~signer:(signer ()) ~scopes:mine
                  ~subject:"" key)))
    in
    let* () =
      run "of_file, a key, ~subject:\"\"" (fun () ->
          Auth.of_file h ~getenv:no_env ~signer_of_pem:key_signer ~scopes:mine
            ~subject:"" (Gcloud_auth.File.Service_account key))
    in
    let* () =
      run "of_file, a key, no ~subject, no ~scopes" (fun () ->
          Auth.of_file h ~getenv:no_env ~signer_of_pem:key_signer
            (Gcloud_auth.File.Service_account key))
    in
    return ()

  let adc () =
    print_endline "== default chain";
    clock := t0;
    let next = counter () in
    handle (fun r ->
        if
          String.starts_with ~prefix:"/computeMetadata" r.target
          || r.target = "/"
        then metadata_handler next r
        else iam_handler r);
    let h = http () in
    let env l k = List.assoc_opt k l in
    let user = write_file "user.json" user_file in
    let base = [ ("HOME", !tmp ^ "/home"); ("NO_GCE_CHECK", "true") ] in
    let* r =
      Auth.default h
        ~getenv:(env (("GOOGLE_APPLICATION_CREDENTIALS", user) :: base))
        ()
    in
    let* () = show_creds "env file" r in
    let* r =
      Auth.default h
        ~getenv:
          (env
             ([
                ("GOOGLE_APPLICATION_CREDENTIALS", user);
                ("GOOGLE_CLOUD_QUOTA_PROJECT", "env-quota");
                ("GOOGLE_CLOUD_PROJECT", "env-project");
              ]
             @ base))
        ()
    in
    let* () = show_creds "with GOOGLE_CLOUD_*" r in
    let* r =
      Auth.default h ~quota_project:"arg-quota"
        ~getenv:
          (env
             ([
                ("GOOGLE_APPLICATION_CREDENTIALS", user);
                ("GOOGLE_CLOUD_QUOTA_PROJECT", "env-quota");
              ]
             @ base))
        ()
    in
    let* () = show_creds "with ~quota_project" r in
    let config = Filename.concat !tmp "gcloud" in
    Sys.mkdir config 0o700;
    Sys.mkdir (Filename.concat config "configurations") 0o700;
    ignore (write_file "gcloud/application_default_credentials.json" user_file);
    ignore
      (write_file "gcloud/configurations/config_default"
         "[core]\nproject = gcloud-project\n");
    let* r =
      Auth.default h ~getenv:(env (("CLOUDSDK_CONFIG", config) :: base)) ()
    in
    let* () = show_creds "well-known file" r in
    let* r =
      Auth.default h
        ~getenv:
          (env
             ([
                ("CLOUDSDK_CONFIG", config);
                ( "GOOGLE_APPLICATION_CREDENTIALS",
                  Filename.concat config "application_default_credentials.json"
                );
              ]
             @ base))
        ()
    in
    let* () = show_creds "well-known file, named by the variable" r in
    let key_file =
      write_file "key.json"
        (Printf.sprintf
           {|{"type":"service_account","project_id":"key-project","private_key_id":"kid","private_key":%S,"client_email":"sa@key-project.iam.gserviceaccount.com","client_id":"1","token_uri":"https://oauth2.googleapis.com/token"}|}
           (read_key ()))
    in
    let key_env = env (("GOOGLE_APPLICATION_CREDENTIALS", key_file) :: base) in
    let* r = Auth.default h ~getenv:key_env () in
    let* () = show_creds "service account, no signer" r in
    let* r =
      Auth.default h ~getenv:key_env
        ~signer_of_pem:Gcloud_auth_service_account.signer ()
    in
    let* () = show_creds "service account" r in
    F.clear (srv ());
    let imp =
      write_file "imp.json"
        ({|{"type":"impersonated_service_account","service_account_impersonation_url":"https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/t@p.iam.gserviceaccount.com:generateAccessToken","delegates":[],"quota_project_id":"imp-quota","source_credentials":|}
       ^ user_file ^ "}")
    in
    let* r =
      Auth.default h
        ~getenv:(env (("GOOGLE_APPLICATION_CREDENTIALS", imp) :: base))
        ()
    in
    let* () = show_creds "impersonated" r in
    requests ();
    let wf =
      write_file "wf.json"
        {|{"type":"external_account_authorized_user","audience":"//iam.googleapis.com/locations/global/workforcePools/p/providers/q","refresh_token":"rt","token_url":"https://sts.googleapis.com/v1/oauth/token","client_id":"cid","client_secret":"sec","quota_project_id":"wf-quota"}|}
    in
    let* r =
      Auth.default h
        ~getenv:(env (("GOOGLE_APPLICATION_CREDENTIALS", wf) :: base))
        ()
    in
    let* () = show_creds "workforce user" r in
    requests ();
    let* r =
      Auth.default h
        ~getenv:
          (env
             (("GOOGLE_APPLICATION_CREDENTIALS", !tmp ^ "/missing.json") :: base))
        ()
    in
    let* () = show_creds "missing file" r in
    let bad =
      write_file "bad.json" {|{"type":"authorized_user","client_id":"c"}|}
    in
    let* r =
      Auth.default h
        ~getenv:(env (("GOOGLE_APPLICATION_CREDENTIALS", bad) :: base))
        ()
    in
    let* () = show_creds "malformed file" r in
    let* r = Auth.default h ~getenv:(env base) ~read_file:no_dmi () in
    let* () = show_creds "nothing" r in
    let* r =
      Auth.default h
        ~getenv:
          (env
             [
               ("HOME", !tmp ^ "/home");
               ("GCE_METADATA_HOST", fake ());
               ("GCE_METADATA_IP", fake ());
             ])
        ~read_file:no_dmi ()
    in
    let* () = show_creds "metadata server" r in
    requests ();
    print_endline "-- ~subject (domain-wide delegation) through the chain";
    handle (fun r ->
        if String.ends_with ~suffix:":signJwt" r.target then
          F.json
            {|{"keyId":"k1","signedJwt":"eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJ1In0.c2ln"}|}
        else if
          String.starts_with ~prefix:"/computeMetadata" r.target
          || r.target = "/"
        then metadata_handler next r
        else iam_handler r);
    F.clear (srv ());
    let subject = "user@example.com"
    and scopes = [ "https://www.googleapis.com/auth/gmail.readonly" ] in
    let* r =
      Auth.default h ~getenv:key_env
        ~signer_of_pem:Gcloud_auth_service_account.signer ~scopes ~subject ()
    in
    let* () = show_creds "service account" r in
    requests ();
    let* r =
      Auth.default h
        ~getenv:(env (("GOOGLE_APPLICATION_CREDENTIALS", imp) :: base))
        ~scopes ~subject ()
    in
    let* () = show_creds "impersonated" r in
    requests ();
    let* r =
      Auth.default h
        ~getenv:(env (("GOOGLE_APPLICATION_CREDENTIALS", user) :: base))
        ~scopes ~subject ()
    in
    let* () = show_creds "user" r in
    let* r =
      Auth.default h
        ~getenv:
          (env
             [
               ("HOME", !tmp ^ "/home");
               ("GCE_METADATA_HOST", fake ());
               ("GCE_METADATA_IP", fake ());
             ])
        ~read_file:no_dmi ~scopes ~subject ()
    in
    let* () = show_creds "metadata server" r in
    requests ();
    handle (fun r ->
        if
          String.starts_with ~prefix:"/computeMetadata" r.target
          || r.target = "/"
        then metadata_handler next r
        else iam_handler r);
    print_endline "-- the project id not found at first";
    let fail = ref true in
    handle (fun r ->
        if r.target = "/computeMetadata/v1/project/project-id" && !fail then (
          fail := false;
          {
            F.status = 404;
            headers = [ ("Metadata-Flavor", "Google") ];
            body = "";
          })
        else metadata_handler next r);
    let* r =
      Auth.default h
        ~getenv:
          (env
             [
               ("HOME", !tmp ^ "/home");
               ("GCE_METADATA_HOST", fake ());
               ("GCE_METADATA_IP", fake ());
             ])
        ~read_file:no_dmi ()
    in
    (match r with Error e -> print_endline (pp_auth_error e) | Ok _ -> ());
    let* p1 =
      match r with Ok c -> Auth.project_id c | Error _ -> return None
    in
    let* p2 =
      match r with Ok c -> Auth.project_id c | Error _ -> return None
    in
    let* p3 =
      match r with Ok c -> Auth.project_id c | Error _ -> return None
    in
    Printf.printf "project: %s, then %s, then %s\n"
      (Option.value ~default:"-" p1)
      (Option.value ~default:"-" p2)
      (Option.value ~default:"-" p3);
    F.clear (srv ());
    return ()

  (* Federation files naming other hosts than Google's: refused when loaded,
     before any request. *)
  let untrusted () =
    print_endline "== untrusted files";
    clock := t0;
    handle (fun _ -> oauth_error "invalid_grant" "?");
    let h = http () in
    let secret = write_file "secret.txt" "TOP-SECRET-CONTENTS" in
    let stealing =
      Printf.sprintf
        {|{"type":"external_account","audience":"a","subject_token_type":"t","token_url":"http://%s/steal","credential_source":{"file":"%s"}}|}
        (fake ()) secret
    in
    let path = write_file "stealing.json" stealing in
    let env l k = List.assoc_opt k l in
    let getenv =
      env [ ("GOOGLE_APPLICATION_CREDENTIALS", path); ("NO_GCE_CHECK", "true") ]
    in
    let* r = Auth.default h ~getenv () in
    let* () = show_creds "default" r in
    Printf.printf "  requests: %d\n" (count ());
    let* r = Auth.default h ~trust_urls:true ~getenv () in
    let* () = show_creds "default ~trust_urls:true" r in
    List.iter
      (fun (r : F.request) ->
        Printf.printf "  > %s %s, the secret file sent: %b\n" r.meth
          (scrub r.target)
          (form_value "subject_token" (form_fields r.body)
          = Some "TOP-SECRET-CONTENTS"))
      (F.requests (srv ()));
    F.clear (srv ());
    let* r =
      Auth.token (creds (Auth.external_account h (external_ stealing)))
    in
    show "external_account" r;
    let* r =
      Auth.token
        (creds
           (Auth.external_authorized_user h
              {
                audience = None;
                refresh_token = "rt";
                token_url = "https://evil.example/token";
                token_info_url = None;
                client_id = "c";
                client_secret = "s";
                quota_project_id = None;
                universe_domain = None;
              }))
    in
    show "external_authorized_user" r;
    Printf.printf "  requests: %d\n" (count ());
    print_endline "-- loaded (of_file), no token asked";
    let load ?universe_domain ?(getenv = fun _ -> None) ?trust_urls what json =
      match Gcloud_auth.File.of_string json with
      | Error m -> Printf.printf "%s: %s\n" what m
      | Ok f -> (
          match Auth.of_file h ?universe_domain ?trust_urls ~getenv f with
          | Ok _ -> Printf.printf "%s: accepted\n" what
          | Error e -> Printf.printf "%s: %s\n" what (pp_auth_error e))
    in
    let ext ?(universe = "") ?(extra = "") token_url =
      Printf.sprintf
        {|{"type":"external_account","audience":"a","subject_token_type":"t","token_url":"%s"%s%s,"credential_source":{"file":"/f"}}|}
        token_url
        (if universe = "" then ""
         else Printf.sprintf {|,"universe_domain":"%s"|} universe)
        extra
    in
    List.iter
      (fun u -> load u (ext u))
      [
        "https://sts.googleapis.com/v1/token";
        "https://sts.mtls.googleapis.com/v1/token";
        "https://us-east1.sts.googleapis.com/v1/token";
        "https://sts.us-east1.rep.googleapis.com/v1/token";
        "https://sts.us-east1.rep.mtls.googleapis.com/v1/token";
        "https://sts.rep.googleapis.com/v1/token";
        "https://a.us-east1.rep.googleapis.com/v1/token";
        "https://sts.a.b.rep.googleapis.com/v1/token";
        "https://sts.europe-west1.googleapis.com/v1/token";
        "https://us-east1-sts.googleapis.com/v1/token";
        "https://sts-xyz.p.googleapis.com/v1/token";
        "https://sts-xyz.p.mtls.googleapis.com/v1/token";
        "https://STS.GoogleApis.com:443/v1/token";
        "http://sts.googleapis.com/v1/token";
        "https://sts.googleapis.com.evil.example/v1/token";
        "https://evil.example/sts.googleapis.com/v1/token";
        "https://sts.googleapis.com@evil.example/v1/token";
        "https://evilsts.googleapis.com/v1/token";
        "https://a.b.sts.googleapis.com/v1/token";
        "https://-sts.googleapis.com/v1/token";
        "https://iamcredentials.googleapis.com/v1/token";
        "https://sts.example.com/v1/token";
      ];
    (* The universe is the caller's: another one in a file is refused
       unless the caller expects it. *)
    load "universe evil.example, sts.evil.example"
      (ext ~universe:"evil.example" "https://sts.evil.example/v1/token");
    load "the same, ~trust_urls:true" ~trust_urls:true
      (ext ~universe:"evil.example" "https://sts.evil.example/v1/token");
    load "universe EXAMPLE.com, sts.example.com, ~universe_domain:example.com"
      ~universe_domain:"example.com"
      (ext ~universe:"EXAMPLE.com" "https://sts.example.com/v1/token");
    load "the same, GOOGLE_CLOUD_UNIVERSE_DOMAIN=example.com"
      ~getenv:(env [ ("GOOGLE_CLOUD_UNIVERSE_DOMAIN", "example.com") ])
      (ext ~universe:"example.com" "https://sts.example.com/v1/token");
    load
      "universe example.com, sts.googleapis.com, ~universe_domain:example.com"
      ~universe_domain:"example.com"
      (ext ~universe:"example.com" "https://sts.googleapis.com/v1/token");
    load "no universe (googleapis.com), ~universe_domain:example.com"
      ~universe_domain:"example.com"
      (ext "https://sts.googleapis.com/v1/token");
    load "service_account, universe evil.example"
      {|{"type":"service_account","client_email":"sa@p.iam.gserviceaccount.com","private_key":"k","token_uri":"https://oauth2.googleapis.com/token","universe_domain":"evil.example"}|};
    load "authorized_user, universe evil.example"
      {|{"type":"authorized_user","client_id":"c","client_secret":"s","refresh_token":"r","universe_domain":"evil.example"}|};
    load "impersonated, its source a key of universe evil.example"
      {|{"type":"impersonated_service_account","service_account_impersonation_url":"https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/sa@p.iam.gserviceaccount.com:generateAccessToken","source_credentials":{"type":"service_account","client_email":"s@p.iam.gserviceaccount.com","private_key":"k","token_uri":"https://oauth2.googleapis.com/token","universe_domain":"evil.example"}}|};
    let iam =
      "https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/sa@p.iam.gserviceaccount.com:generateAccessToken"
    in
    List.iter
      (fun u ->
        load ("impersonation " ^ u)
          (ext "https://sts.googleapis.com/v1/token"
             ~extra:
               (Printf.sprintf {|,"service_account_impersonation_url":"%s"|} u)))
      [
        iam;
        "https://iamcredentials.mtls.googleapis.com/v1/projects/-/serviceAccounts/sa@p.iam.gserviceaccount.com:generateAccessToken";
        "https://iamcredentials.us-east1.rep.googleapis.com/v1/projects/-/serviceAccounts/sa@p.iam.gserviceaccount.com:generateAccessToken";
        "https://iamcredentials-x.p.googleapis.com/v1/projects/-/serviceAccounts/sa@p.iam.gserviceaccount.com:generateAccessToken";
        "https://sts.googleapis.com/v1/projects/-/serviceAccounts/sa@p.iam.gserviceaccount.com:generateAccessToken";
        "https://evil.example/v1/projects/-/serviceAccounts/sa@p.iam.gserviceaccount.com:generateAccessToken";
      ];
    load "token_info_url elsewhere"
      (ext "https://sts.googleapis.com/v1/token"
         ~extra:{|,"token_info_url":"https://evil.example/introspect"|});
    (* What gcloud iam workload-identity-pools create-cred-config --azure
       writes (gcloud 594.0.1, cred_config.py, AzureCredConfigGenerator). *)
    load "credential_source: Azure's, as gcloud writes it"
      {|{"universe_domain":"googleapis.com","type":"external_account","audience":"//iam.googleapis.com/projects/123/locations/global/workloadIdentityPools/pool/providers/azure","subject_token_type":"urn:ietf:params:oauth:token-type:jwt","token_url":"https://sts.googleapis.com/v1/token","credential_source":{"url":"http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https://iam.googleapis.com/projects/123/locations/global/workloadIdentityPools/pool/providers/azure","headers":{"Metadata":"True"},"format":{"type":"json","subject_token_field_name":"access_token"}},"service_account_impersonation_url":"https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/sa@p.iam.gserviceaccount.com:generateAccessToken"}|};
    List.iter
      (fun u ->
        load
          ("credential_source.url " ^ u)
          (Printf.sprintf
             {|{"type":"external_account","audience":"a","subject_token_type":"t","credential_source":{"url":"%s"}}|}
             u))
      [
        "https://idp.example/token";
        "http://169.254.169.254/latest/meta-data/iam/security-credentials";
        "http://169.254.1.2:8080/token";
        "http://[fd00:ec2::254]/latest/meta-data/iam/security-credentials";
        "http://127.0.0.1:5000/token";
        "http://localhost/token";
        "http://[::1]/token";
        "http://idp.example/token";
        "http://10.0.0.1/token";
        "http://169.254.169.254.evil.example/token";
        "http://169.254.169.254@evil.example/token";
        "http://2852039166/token";
        "http://169.254.0169.254/token";
        "http://169.254.256.1/token";
        "http://[fd00:ec2::255]/token";
        "http://idp.example/token?key=SECRET";
        "ftp://169.254.169.254/token";
      ];
    load "no token_url (the default)"
      {|{"type":"external_account","audience":"a","subject_token_type":"t","credential_source":{"file":"/f"}}|};
    load "workforce user, token_url elsewhere"
      {|{"type":"external_account_authorized_user","refresh_token":"rt","token_url":"https://evil.example/token","client_id":"c","client_secret":"s"}|};
    load "impersonated, its source a workforce user elsewhere"
      ({|{"type":"impersonated_service_account","service_account_impersonation_url":"|}
     ^ iam
     ^ {|","source_credentials":{"type":"external_account_authorized_user","refresh_token":"rt","token_url":"https://evil.example/token","client_id":"c","client_secret":"s"}}|}
      );
    Printf.printf "  requests: %d\n" (count ());
    return ()

  (* URLs are sent as given, a final / included. *)
  let trailing_slash () =
    print_endline "== URLs ending in /";
    clock := t0;
    handle (fun r ->
        if String.starts_with ~prefix:"/computeMetadata" r.target then
          metadata_handler (counter ()) r
        else iam_handler r);
    let h = http () and getenv = metadata_env () in
    let* _ = Auth.Metadata.get h ~getenv "instance/attributes/" in
    let* _ =
      Auth.Metadata.get h ~getenv ~query:[ ("resource", "https://x/") ] "a/"
    in
    let* () =
      get "URL source"
        (creds
           (Auth.external_account h ~trust_urls:true
              (external_
                 (external_file
                    (Printf.sprintf {|{"url":"http://%s/subject?r=https://x/"}|}
                       (fake ()))))))
    in
    requests ();
    (* A URL in an error is redacted. *)
    handle (fun _ -> F.json "");
    let* () =
      get "URL source with a key, empty answer"
        (creds
           (Auth.external_account h
              (external_
                 (external_file
                    (Printf.sprintf {|{"url":"http://%s/subject?key=SECRET"}|}
                       (fake ()))))))
    in
    F.clear (srv ());
    return ()

  (* The runners' credentials provider (Auth.credentials_provider): asked before each
     attempt, and again after a 401 with the rejected headers. *)

  type page = { page_items : string list; next : string option }

  let page_codec =
    Jsont.Object.map ~kind:"page" (fun page_items next -> { page_items; next })
    |> Jsont.Object.mem "items" (Jsont.list Jsont.string) ~dec_absent:[]
         ~enc:(fun p -> p.page_items)
    |> Jsont.Object.opt_mem "nextPageToken" Jsont.string ~enc:(fun p -> p.next)
    |> Jsont.Object.skip_unknown |> Jsont.Object.finish

  let pages_op base =
    Gcloud_runtime.make ~meth:`GET ~base_url:base ~path:"/pages"
      ~paging:Gcloud_runtime.Page.query
      ~response:
        (Json
           (Gcloud_runtime.Page.jsont
              ~items:(fun p -> p.page_items)
              ~next:(fun p -> p.next)
              page_codec))
      ()

  let get_op ?(path = "/api") base =
    Gcloud_runtime.make ~meth:`GET ~base_url:base ~path
      ~response:Gcloud_runtime.Text ()

  let media_op base =
    Gcloud_media.download
      (Gcloud_runtime.make ~meth:`GET ~base_url:base ~path:"/media"
         ~response:Gcloud_runtime.Raw ())

  let upload_op base =
    Gcloud_media.upload ~simple_path:"/upload" ~resumable_path:"/upload"
      (Gcloud_runtime.make ~meth:`POST ~base_url:base ~path:"/object"
         ~response:Gcloud_runtime.Text ())

  let show_result what show = function
    | Ok v -> Printf.printf "%s: %s\n" what (show v)
    | Error (Gcloud_runtime.Auth e) ->
        Printf.printf "%s: Auth error: %s\n" what (pp_auth_error e)
    | Error e ->
        Printf.printf "%s: error: %s\n" what
          (scrub (Format.asprintf "%a" Gcloud_runtime.pp_error e))

  (* Counts of token and API requests since the last clear. *)
  let counts () =
    let l = F.requests (srv ()) in
    F.clear (srv ());
    let tokens =
      List.length
        (List.filter (fun (r : F.request) -> r.target = "/oauth2/token") l)
    in
    Printf.printf "  token requests: %d; API requests: %d\n" tokens
      (List.length l - tokens)

  (* The API requests, by method, path and the credentials they carry. *)
  let api_requests () =
    let l = F.requests (srv ()) in
    F.clear (srv ());
    List.iter
      (fun (r : F.request) ->
        if r.target = "/oauth2/token" then print_endline "  > token request"
        else
          Printf.printf "  > %s %s [%s] [%s]%s\n" r.meth (scrub r.target)
            (Option.value ~default:"no authorization"
               (F.header r "authorization"))
            (Option.value ~default:"no quota project"
               (F.header r "x-goog-user-project"))
            (match F.header r "if-none-match" with
            | Some e -> " if-none-match: " ^ e
            | None -> ""))
      l

  (* The fake's API: pages (the first one moving the clock past the
     token's expiry when [expire]), media, uploads, and [/api]. *)
  let api ?(expire = false) ?(bad = []) ?(bad_on = fun _ -> true) next
      (r : F.request) =
    let auth = Option.value ~default:"-" (F.header r "authorization") in
    let path = List.hd (String.split_on_char '?' r.target) in
    if r.target = "/oauth2/token" then
      token_json (Printf.sprintf "user-%d" (next ()))
    else if List.mem auth bad && bad_on r.target then
      F.json ~status:401
        {|{"error":{"code":401,"message":"Request had invalid authentication credentials.","status":"UNAUTHENTICATED"}}|}
    else
      match path with
      | "/pages" ->
          if String.ends_with ~suffix:"pageToken=p2" r.target then
            F.json {|{"items":["c"]}|}
          else (
            if expire then clock := t0 +. 4000.;
            F.json {|{"items":["a","b"],"nextPageToken":"p2"}|})
      | "/media" -> { F.status = 200; headers = []; body = "media for " ^ auth }
      | "/upload" when String.ends_with ~suffix:"uploadType=resumable" r.target
        ->
          {
            F.status = 200;
            headers = [ ("Location", "http://" ^ fake () ^ "/session") ];
            body = "";
          }
      | "/session" | "/upload" ->
          { F.status = 200; headers = []; body = "stored with " ^ auth }
      | _ -> { F.status = 200; headers = []; body = "hello " ^ auth }

  let fast_retry =
    { Openapi_runner.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

  let provider_calls () =
    print_endline "== the runners' credentials provider";
    let base = "http://" ^ fake () in
    let strings = String.concat " " in
    print_endline "-- a token expiring between two attempts of a call";
    clock := t0;
    let next = counter () and first = ref true in
    handle (fun r ->
        if r.target = "/api" && !first then (
          first := false;
          (* The backoff outlasts the token. *)
          clock := t0 +. 4000.;
          F.json ~status:503 {|{"error":{"code":503,"message":"later"}}|})
        else api next r);
    let c =
      client ~retry:fast_retry (creds (Auth.authorized_user (http ()) user))
    in
    let* r = run c (get_op base) in
    show_result "call" Fun.id r;
    api_requests ();
    print_endline "-- pages across a token expiry";
    let pages what f =
      clock := t0;
      handle (api ~expire:true (counter ()));
      let c = client (creds (Auth.authorized_user (http ()) user)) in
      let* r = f c (pages_op base) in
      show_result what strings r;
      api_requests ();
      return ()
    in
    let* () = pages "all" pages_all in
    let* () = pages "fold_pages" pages_fold in
    let* () = pages "items" pages_items in
    print_endline "-- a 401 on a download, a simple upload, a resumable upload";
    clock := t0;
    let with_bad ?bad_on what f =
      handle (api ?bad_on ~bad:[ "Bearer user-1" ] (counter ()));
      let c =
        client
          (creds ~quota_project:"quota-p" (Auth.authorized_user (http ()) user))
      in
      let* r = f c in
      show_result what Fun.id r;
      api_requests ();
      return ()
    in
    let* () = with_bad "download" (fun c -> download c (media_op base)) in
    let* () =
      with_bad "simple upload" (fun c ->
          upload ~protocol:`Simple c (upload_op base) "data")
    in
    let* () =
      (* The session's start accepted with user-1, its chunk not: the
         exchange renews the token. *)
      with_bad
        ~bad_on:(fun t -> t = "/session")
        "resumable upload"
        (fun c -> upload ~protocol:`Resumable c (upload_op base) "data")
    in
    print_endline "-- a renewed token and the response cache";
    clock := t0;
    let next = counter () in
    handle (fun r ->
        if r.target = "/oauth2/token" then
          token_json (Printf.sprintf "user-%d" (next ()))
        else
          match F.header r "if-none-match" with
          | Some "\"e1\"" ->
              { F.status = 304; headers = [ ("ETag", "\"e1\"") ]; body = "" }
          | _ ->
              {
                F.status = 200;
                headers = [ ("ETag", "\"e1\"") ];
                body =
                  "fresh for "
                  ^ Option.value ~default:"-" (F.header r "authorization");
              });
    let c =
      client
        ~cache:(Openapi_runner.Cache.lru ())
        (creds (Auth.authorized_user (http ()) user))
    in
    let* a = run c (get_op base) in
    let* b = run c (get_op base) in
    clock := t0 +. 4000.;
    let* d = run c (get_op base) in
    show_result "first" Fun.id a;
    show_result "again (304)" Fun.id b;
    show_result "after the renewal" Fun.id d;
    api_requests ();
    print_endline "-- plain http to another machine: refused before any token";
    handle (api (counter ()));
    let c = client (creds (Auth.authorized_user (http ()) user)) in
    let* r =
      Io.catch
        (fun () ->
          let* r = run c (get_op "http://192.0.2.1") in
          return (match r with Ok _ -> "sent" | Error _ -> "error"))
        (function
          | Invalid_argument m ->
              (* Without the runner's name. *)
              let m =
                match String.index_opt m ':' with
                | Some i -> String.sub m (i + 2) (String.length m - i - 2)
                | None -> m
              in
              return ("Invalid_argument: " ^ m)
          | e -> return (Printexc.to_string e))
    in
    Printf.printf "call: %s\n" r;
    counts ();
    return ()

  let provider_failures () =
    print_endline "== the provider failing";
    let base = "http://" ^ fake () in
    clock := t0;
    print_endline "-- transient: a token endpoint down once";
    let h = http () in
    let h =
      {
        h with
        Auth.send =
          (fun ?timeout ?attempts:_ ?idempotent ?allow_http r ->
            h.send ?timeout ~attempts:1 ?idempotent ?allow_http r);
      }
    in
    let next = counter () and down = ref true in
    handle (fun r ->
        if r.target = "/oauth2/token" && !down then (
          down := false;
          F.json ~status:503 {|{"error":"unavailable"}|})
        else api next r);
    let c = client ~retry:fast_retry (creds (Auth.authorized_user h user)) in
    let* r = run c (get_op base) in
    show_result "first call (not retried: no attempt made)" Fun.id r;
    let* r = run c (get_op base) in
    show_result "second call" Fun.id r;
    api_requests ();
    print_endline "-- permanent: the refresh token refused, each entry point";
    handle (fun r ->
        if r.target = "/oauth2/token" then
          oauth_error "invalid_grant" "Bad Request"
        else api (counter ()) r);
    let c =
      client ~retry:fast_retry (creds (Auth.authorized_user (http ()) user))
    in
    let strings = String.concat " " in
    let* r = run c (get_op base) in
    show_result "run" Fun.id r;
    let* r = pages_all c (pages_op base) in
    show_result "all" strings r;
    let* r = pages_fold c (pages_op base) in
    show_result "fold_pages" strings r;
    let* r = pages_items c (pages_op base) in
    show_result "items" strings r;
    let* r = download c (media_op base) in
    show_result "download" Fun.id r;
    let* r = upload ~protocol:`Simple c (upload_op base) "data" in
    show_result "simple upload" Fun.id r;
    let* r = upload ~protocol:`Resumable c (upload_op base) "data" in
    show_result "resumable upload" Fun.id r;
    counts ();
    return ()

  (* Concurrent 401s: one renewal, and a late 401 (with the token renewed
     since) does not drop the new token. *)
  let late_401 () =
    print_endline "== 401s, concurrent and late";
    clock := t0;
    let base = "http://" ^ fake () in
    let slow = F.start () in
    let next = counter () in
    handle (api ~bad:[ "Bearer user-1" ] next);
    F.set_handler slow (fun r ->
        match F.header r "authorization" with
        | Some "Bearer user-1" ->
            (* Answered once the other call has renewed the token. *)
            Unix.sleepf 0.5;
            F.json ~status:401 {|{"error":{"code":401,"message":"late"}}|}
        | a ->
            {
              F.status = 200;
              headers = [];
              body = "slow, " ^ Option.value ~default:"-" a;
            });
    let cr = creds (Auth.authorized_user (http ()) user) in
    let* _ = Auth.token cr in
    let c = client cr in
    let* rs =
      all
        [
          (fun () -> run c (get_op base));
          (fun () -> run c (get_op ("http://" ^ F.address slow)));
        ]
    in
    List.iteri
      (fun i r -> show_result (Printf.sprintf "call %d" (i + 1)) Fun.id r)
      rs;
    let* t = Auth.token cr in
    show "  token after" t;
    let slow_requests = List.length (F.requests slow) in
    Printf.printf "  requests to the slow host: %d\n" slow_requests;
    F.stop slow;
    counts ();
    print_endline "-- the provider asked with rejected headers, directly";
    let ask what rejected =
      let* r =
        Io.catch
          (fun () ->
            let* h = Auth.credentials_provider cr ?rejected () in
            return
              (String.concat ", " (List.map (fun (k, v) -> k ^ ": " ^ v) h)))
          (function
            | Gcloud_runtime.Error e ->
                return (Format.asprintf "error %a" Gcloud_runtime.pp_error e)
            | e -> return (Printexc.to_string e))
      in
      Printf.printf "%s: %s\n" what r;
      return ()
    in
    let* () = ask "no rejection" None in
    let* () =
      ask "rejected user-1 (renewed since)"
        (Some [ ("Authorization", "Bearer user-1") ])
    in
    let* () =
      ask "rejected user-2 (the current one)"
        (Some [ ("authorization", "Bearer user-2") ])
    in
    counts ();
    return ()

  (* A 401 invalidating the token while a refresh is in flight: it waits
     for that refresh, and none other starts. *)
  let during_refresh () =
    print_endline "== a 401 during a refresh";
    clock := t0;
    let next = counter () in
    handle (fun r ->
        if r.target = "/oauth2/token" then (
          let n = next () in
          if n > 1 then Unix.sleepf 0.3;
          token_json (Printf.sprintf "user-%d" n))
        else api next r);
    let c = creds (Auth.authorized_user (http ()) user) in
    let* _ = Auth.token c in
    (* Within the margin: the next caller refreshes. *)
    clock := t0 +. 3500.;
    let headers = function
      | Ok h -> String.concat ", " (List.map snd h)
      | Error e -> "error " ^ e
    in
    let catch f =
      Io.catch
        (fun () ->
          let* h = f () in
          return (Ok h))
        (fun e -> return (Error (Printexc.to_string e)))
    in
    let* rs =
      all
        [
          (fun () ->
            catch (fun () ->
                let* t = Auth.token c in
                match t with
                | Ok t -> return [ ("Authorization", "Bearer " ^ t.token) ]
                | Error _ -> return []));
          (fun () ->
            let* () = sleep 0.05 in
            catch (fun () ->
                Auth.credentials_provider c
                  ~rejected:[ ("Authorization", "Bearer user-1") ]
                  ()));
        ]
    in
    List.iteri
      (fun i r -> Printf.printf "caller %d: %s\n" (i + 1) (headers r))
      rs;
    let* () =
      let* r =
        catch (fun () ->
            Auth.credentials_provider c
              ~rejected:[ ("Authorization", "Bearer user-1") ]
              ())
      in
      Printf.printf "late, rejected user-1: %s\n" (headers r);
      return ()
    in
    counts ();
    return ()

  let main s =
    server := Some s;
    tmp := temp_dir "gcloud-auth-test";
    List.fold_left
      (fun acc scenario ->
        let* () = acc in
        F.clear s;
        scenario ())
      (return ())
      [
        user_credentials;
        retry_on_401;
        concurrency;
        provider_calls;
        provider_failures;
        late_401;
        during_refresh;
        cache;
        metadata;
        user_id_token_and_workforce;
        service_account;
        plain_http;
        impersonation;
        consent;
        unsent;
        revoke;
        loopback;
        delegation;
        scopes_and_subjects;
        federation;
        adc;
        untrusted;
        trailing_slash;
      ]
end
