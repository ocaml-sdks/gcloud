(* Examples of doc/authentication.md. *)

let ( let* ) = Lwt.bind

module Adc = struct
  (* BEGIN default *)
  let client () =
    Gcloud_lwt.Client.default
      ~signer_of_pem:Gcloud_auth_service_account.signer (* keys only *)
      ~quota_project:"my-billing-project" (* else the credentials' *) ()
  (* END default *)
end

module Static = struct
  (* BEGIN static *)
  let anonymous = Gcloud_lwt.Client.make Gcloud_runtime.Anonymous
  let with_key = Gcloud_lwt.Client.make (Gcloud_runtime.Api_key "AIza...")

  let with_token =
    (* e.g. gcloud auth print-access-token: not refreshed *)
    Gcloud_lwt.Client.make (Gcloud_runtime.Bearer (Sys.getenv "TOKEN"))
  (* END static *)
end

module Impersonation = struct
  (* BEGIN impersonate *)
  let as_service_account email =
    let http = Gcloud_lwt.http () in
    let* source = Gcloud_lwt.Auth.default http () in
    match source with
    | Error e -> Lwt.fail (Gcloud_runtime.Error (Auth e))
    | Ok source ->
        let provider =
          Gcloud_lwt.Auth.impersonated http ~source ~lifetime:600 email
        in
        let creds =
          Gcloud_lwt.Auth.credentials ~now:Unix.gettimeofday
            ~describe:("impersonated " ^ email) provider
        in
        Lwt.return (Gcloud_lwt.Client.of_credentials creds)
  (* END impersonate *)
end

module Id_token = struct
  (* BEGIN id-token *)
  (* On Google Cloud: an ID token for a Cloud Run service, from the
     metadata server, to call it with. *)
  let call_run_service ~url =
    let http = Gcloud_lwt.http () in
    let creds =
      Gcloud_lwt.Auth.credentials ~now:Unix.gettimeofday ~describe:"ID token"
        (Gcloud_lwt.Auth.Metadata.id_token http ~audience:url ())
    in
    let* token = Gcloud_lwt.Auth.token creds in
    match token with
    | Ok t -> Lwt.return (Gcloud_lwt.Auth.headers creds t)
    | Error e -> Lwt.fail (Gcloud_runtime.Error (Auth e))
  (* END id-token *)
end

module From_file = struct
  (* BEGIN file *)
  (* A credential file given by the program, checked as ADC checks it. *)
  let of_json json =
    match Gcloud_auth.File.of_string json with
    | Error msg -> Error msg
    | Ok file -> (
        match Gcloud_lwt.Auth.of_file (Gcloud_lwt.http ()) file with
        | Ok creds -> Ok (Gcloud_lwt.Client.of_credentials creds)
        | Error e ->
            Error (Format.asprintf "%a" Gcloud_runtime.pp_error (Auth e)))
  (* END file *)
end

module Emulator = struct
  (* BEGIN emulator *)
  (* An emulator: an anonymous client, every request to its address. *)
  let pubsub_emulator () =
    Gcloud_lwt.Client.make ~base_url:"http://localhost:8085/" ~project:"test"
      Gcloud_runtime.Anonymous
  (* END emulator *)
end

module Logs_debug = struct
  (* BEGIN logs-debug *)
  (* Logs at Debug, but for the TLS records' dump (the cohttp backend). *)
  let debug_logs () =
    Logs.set_reporter (Logs.format_reporter ());
    Logs.set_level (Some Logs.Debug);
    Gcloud_runtime.quiet_tls_tracing ()
  (* END logs-debug *)
end

module Consent = struct
  (* Gmail's methods, generated (in a user's project: gcloud-gen -o gmail;
     here, the guides' library of them). *)
  module Gmail = Gcloud_gmail_v1

  (* BEGIN consent *)
  (* The listener blocks: in a thread of its own. Cancelling the promise
     closes the listener, which ends the wait and frees the port. *)
  let authorize ~scope ~params app =
    let listener = Openapi_oauth2_loopback.listen () in
    let p, r = Lwt.task () in
    Lwt.on_cancel p (fun () -> Openapi_oauth2_loopback.close listener);
    Lwt.on_any
      (Lwt_preemptive.detach
         (fun () ->
           Openapi_oauth2_loopback.authorize ~listener ~show:print_endline
             ~scope ~params
             (Gcloud_oauth.oauth_client app))
         ())
      (Lwt.wakeup_later r) (Lwt.wakeup_later_exn r);
    p

  let ok = function
    | Ok v -> Lwt.return v
    | Error e -> Lwt.fail (Gcloud_runtime.Error (Auth e))

  let oauth r = ok (Result.map_error Gcloud_oauth.error r)

  (* A user's consent, once: the URL printed (not opened), the redirect
     to a listener on 127.0.0.1, the account checked, the credentials
     saved with mode 0600. *)
  let login ~client_file ~credentials_file ~user =
    let* app =
      ok
        (Gcloud_oauth.client_of_string
           (In_channel.with_open_bin client_file In_channel.input_all))
    in
    (* openid and email: who consented, to compare with the login_hint. *)
    let scope =
      [ "openid"; "email"; "https://www.googleapis.com/auth/gmail.readonly" ]
    in
    let params = Gcloud_oauth.params ~login_hint:user () in
    let* r = authorize ~scope ~params app in
    let* session, code = oauth r in
    let http = Gcloud_lwt.http () in
    let* token = Gcloud_lwt.Oauth.exchange http session code in
    let* token = oauth token in
    let* grant = ok (Gcloud_oauth.grant app token) in
    let* () = ok (Gcloud_oauth.check_login_hint ~login_hint:user grant) in
    match Gcloud_auth_consent.save credentials_file grant.user with
    | Error msg -> Lwt.fail_with msg
    | Ok () ->
        Lwt.return
          (Gcloud_lwt.Client.of_credentials
             (Gcloud_lwt.Auth.of_grant http grant))
  (* END consent *)

  (* BEGIN consent-load *)
  (* Later: the saved file, an authorized_user file like gcloud's. *)
  let client ~credentials_file =
    match Gcloud_auth_consent.load credentials_file with
    | Error msg -> failwith msg
    | Ok user -> (
        match
          Gcloud_lwt.Auth.of_file (Gcloud_lwt.http ())
            (Gcloud_auth.File.Authorized_user user)
        with
        | Ok creds -> Gcloud_lwt.Client.of_credentials creds
        | Error e -> raise (Gcloud_runtime.Error (Auth e)))

  let unread client =
    Gcloud_lwt.all client (Gmail.Users.Messages.list ~q:"is:unread" ())
  (* END consent-load *)

  (* BEGIN consent-eio *)
  (* Cancelled, the fiber closes the listener: the thread's wait ends. *)
  let authorize_eio ~sw ~scope ~params app =
    let listener = Openapi_oauth2_loopback.listen () in
    let p =
      Eio.Fiber.fork_promise ~sw (fun () ->
          Eio_unix.run_in_systhread (fun () ->
              Openapi_oauth2_loopback.authorize ~listener ~show:print_endline
                ~scope ~params
                (Gcloud_oauth.oauth_client app)))
    in
    match Eio.Promise.await_exn p with
    | r -> r
    | exception e ->
        Openapi_oauth2_loopback.close listener;
        raise e

  (* The code exchanged with Eio's instance. *)
  let login_eio ~sw ~conn ~scope ~params app =
    match authorize_eio ~sw ~scope ~params app with
    | Error e -> Error (Gcloud_oauth.error e)
    | Ok (session, code) -> (
        match Gcloud_eio.Oauth.exchange (Gcloud_eio.http conn) session code with
        | Error e -> Error (Gcloud_oauth.error e)
        | Ok token -> Gcloud_oauth.grant app token)
  (* END consent-eio *)

  (* BEGIN consent-async *)
  (* Async cannot cancel a deferred: [stop] closes the listener. *)
  let authorize_async ?(stop = Async.Deferred.never ()) ~scope ~params app =
    let listener = Openapi_oauth2_loopback.listen () in
    Async.upon stop (fun () -> Openapi_oauth2_loopback.close listener);
    Async.In_thread.run (fun () ->
        Openapi_oauth2_loopback.authorize ~listener ~show:print_endline ~scope
          ~params
          (Gcloud_oauth.oauth_client app))

  (* The code exchanged with Async's instance. *)
  let login_async ?stop ~scope ~params app =
    Async.Deferred.bind (authorize_async ?stop ~scope ~params app) ~f:(function
      | Error e -> Async.return (Error (Gcloud_oauth.error e))
      | Ok (session, code) ->
          Async.Deferred.map
            (Gcloud_async.Oauth.exchange (Gcloud_async.http ()) session code)
            ~f:(function
              | Error e -> Error (Gcloud_oauth.error e)
              | Ok token -> Gcloud_oauth.grant app token))
  (* END consent-async *)
end

module Delegation = struct
  (* BEGIN delegation *)
  (* Domain-wide delegation: a service account acting as a Workspace user,
     keyless (signJwt, with the default credentials as the source). *)
  let as_user ~service_account ~user =
    let http = Gcloud_lwt.http () in
    let* source = Gcloud_lwt.Auth.default http () in
    match source with
    | Error e -> Lwt.fail (Gcloud_runtime.Error (Auth e))
    | Ok source ->
        let provider =
          Gcloud_lwt.Auth.impersonated http ~source ~subject:user
            ~scopes:[ "https://www.googleapis.com/auth/gmail.readonly" ]
            service_account
        in
        Lwt.return
          (Gcloud_lwt.Client.of_credentials
             (Gcloud_lwt.Auth.credentials ~now:Unix.gettimeofday
                ~describe:("delegated " ^ user) provider))
  (* END delegation *)
end
