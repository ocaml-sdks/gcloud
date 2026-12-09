(* The authorized_user file of a consent, over openapi-oauth2-loopback's
   0600 file writer and bounded reader; its browser, for Google's
   authorization URLs only. *)

let save path (u : Gcloud_auth.File.authorized_user) =
  Openapi_oauth2_loopback.save_string path
    (Gcloud_auth.File.authorized_user_to_string u)

let load path =
  match Openapi_oauth2_loopback.load_string path with
  | Error _ as e -> e
  | Ok s -> (
      match Gcloud_auth.File.of_string s with
      | Ok (Gcloud_auth.File.Authorized_user u) -> Ok u
      | Ok f ->
          Error
            (path ^ ": a " ^ Gcloud_auth.File.kind f
           ^ " file, not authorized_user")
      | Error m -> Error (path ^ ": " ^ m))

let open_browser url =
  if
    not
      (String.starts_with
         ~prefix:(Gcloud_oauth.authorization_endpoint ^ "?")
         url)
  then
    Error
      "Gcloud_auth_consent.open_browser: not an authorization URL of Google's"
  else Openapi_oauth2_loopback.open_browser url
