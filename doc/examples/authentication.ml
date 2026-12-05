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

module Consent = struct
  (* Gmail's methods, generated (in a user's project: gcloud-gen -o gmail;
     here, the guides' library of them). *)
  module Gmail = Gcloud_gmail_v1

  (* BEGIN consent *)
  (* The listener blocks: in a thread of its own. Cancelling the promise
     closes the listener, which ends the wait and frees the port. *)
  let authorize ?login_hint ~scopes client =
    let listener = Gcloud_auth_consent.listen () in
    let p, r = Lwt.task () in
    Lwt.on_cancel p (fun () -> Gcloud_auth_consent.close listener);
    Lwt.on_any
      (Lwt_preemptive.detach
         (fun () ->
           Gcloud_auth_consent.authorize ~listener ?login_hint
             ~show:print_endline ~scopes client)
         ())
      (Lwt.wakeup_later r) (Lwt.wakeup_later_exn r);
    p

  (* A user's consent, once: the URL printed (not opened), the redirect
     to a listener on 127.0.0.1, the account checked, the credentials
     saved with mode 0600. *)
  let login ~client_file ~credentials_file ~user =
    let client =
      match
        Gcloud_auth.Consent.client_of_string
          (In_channel.with_open_bin client_file In_channel.input_all)
      with
      | Ok c -> c
      | Error e -> raise (Gcloud_runtime.Error (Auth e))
    in
    (* openid and email: who consented, to compare with ~login_hint. *)
    let scopes =
      [ "openid"; "email"; "https://www.googleapis.com/auth/gmail.readonly" ]
    in
    let* r = authorize ~login_hint:user ~scopes client in
    let http = Gcloud_lwt.http () in
    let* grant =
      match r with
      | Error e -> Lwt.return (Error e)
      | Ok (session, code) ->
          let* g = Gcloud_lwt.Auth.exchange_code http session code in
          Lwt.return
            (Result.bind g (fun g ->
                 Result.map
                   (fun () -> g)
                   (Gcloud_auth.Consent.check_login_hint session g)))
    in
    match grant with
    | Error e -> Lwt.fail (Gcloud_runtime.Error (Auth e))
    | Ok g -> (
        match Gcloud_auth_consent.save credentials_file g.user with
        | Error msg -> Lwt.fail_with msg
        | Ok () ->
            Lwt.return
              (Gcloud_lwt.Client.of_credentials
                 (Gcloud_lwt.Auth.of_grant http g)))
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
  let authorize_eio ~sw ~scopes client =
    let listener = Gcloud_auth_consent.listen () in
    let p =
      Eio.Fiber.fork_promise ~sw (fun () ->
          Eio_unix.run_in_systhread (fun () ->
              Gcloud_auth_consent.authorize ~listener ~show:print_endline
                ~scopes client))
    in
    match Eio.Promise.await_exn p with
    | r -> r
    | exception e ->
        Gcloud_auth_consent.close listener;
        raise e
  (* END consent-eio *)

  (* BEGIN consent-async *)
  (* Async cannot cancel a deferred: [stop] closes the listener. *)
  let authorize_async ?(stop = Async.Deferred.never ()) ~scopes client =
    let listener = Gcloud_auth_consent.listen () in
    Async.upon stop (fun () -> Gcloud_auth_consent.close listener);
    Async.In_thread.run (fun () ->
        Gcloud_auth_consent.authorize ~listener ~show:print_endline ~scopes
          client)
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
