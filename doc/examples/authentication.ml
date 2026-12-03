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
