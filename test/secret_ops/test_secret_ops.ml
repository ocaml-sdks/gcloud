(* Which generated operations are secret (Openapi_runtime.op.secret:
   their bodies in no log event): IAM Credentials' four that make
   credentials, Secret Manager's that read or add a secret version or
   enable managed rotation, Storage's creation of an HMAC key, Firestore's
   creation of user credentials and reset of their password; not the
   others shown. No request is sent. *)

module I = Gcloud_iamcredentials_v1
module S = Gcloud_secretmanager_v1
module St = Gcloud_storage_v1
module F = Gcloud_firestore_v1

let show what (op : _ Openapi_runtime.op) =
  Printf.printf "%s: %s\n" what (if op.secret then "secret" else "not secret")

let () =
  let name = "projects/-/serviceAccounts/sa@example.invalid" in
  let module A = I.Projects.Service_accounts in
  show "iamcredentials generateAccessToken"
    (A.generate_access_token ~name
       ~body:(I.Generate_access_token_request.make ())
       ());
  show "iamcredentials generateIdToken"
    (A.generate_id_token ~name ~body:(I.Generate_id_token_request.make ()) ());
  show "iamcredentials signBlob"
    (A.sign_blob ~name ~body:(I.Sign_blob_request.make ()) ());
  show "iamcredentials signJwt"
    (A.sign_jwt ~name ~body:(I.Sign_jwt_request.make ()) ());
  show "iamcredentials getAllowedLocations" (A.get_allowed_locations ~name ());
  show "secretmanager projects.secrets.versions.access"
    (S.Projects.Secrets.Versions.access ~name:"projects/p/secrets/s/versions/1"
       ());
  show "secretmanager projects.locations.secrets.versions.access"
    (S.Projects.Locations.Secrets.Versions.access
       ~name:"projects/p/locations/l/secrets/s/versions/1" ());
  show "secretmanager projects.secrets.versions.get"
    (S.Projects.Secrets.Versions.get ~name:"projects/p/secrets/s/versions/1" ());
  show "secretmanager projects.secrets.addVersion"
    (S.Projects.Secrets.add_version ~parent:"projects/p/secrets/s"
       ~body:(S.Add_secret_version_request.make ())
       ());
  show "secretmanager projects.locations.secrets.addVersion"
    (S.Projects.Locations.Secrets.add_version
       ~parent:"projects/p/locations/l/secrets/s"
       ~body:(S.Add_secret_version_request.make ())
       ());
  show "secretmanager projects.secrets.enableManagedRotation"
    (S.Projects.Secrets.enable_managed_rotation ~parent:"projects/p/secrets/s"
       ~body:(S.Enable_managed_rotation_request.make ())
       ());
  show "secretmanager projects.locations.secrets.enableManagedRotation"
    (S.Projects.Locations.Secrets.enable_managed_rotation
       ~parent:"projects/p/locations/l/secrets/s"
       ~body:(S.Enable_managed_rotation_request.make ())
       ());
  show "secretmanager projects.secrets.get"
    (S.Projects.Secrets.get ~name:"projects/p/secrets/s" ());
  show "storage projects.hmacKeys.create"
    (St.Projects.Hmac_keys.create ~project_id:"p"
       ~service_account_email:"sa@example.invalid" ());
  show "storage projects.hmacKeys.get"
    (St.Projects.Hmac_keys.get ~project_id:"p" ~access_id:"a" ());
  let creds = "projects/p/databases/d/userCreds/u" in
  let module U = F.Projects.Databases.User_creds in
  show "firestore userCreds.create"
    (U.create ~parent:"projects/p/databases/d" ~body:(F.User_creds.make ()) ());
  show "firestore userCreds.resetPassword"
    (U.reset_password ~name:creds ~body:(Jsont.Json.object' []) ());
  show "firestore userCreds.get" (U.get ~name:creds ());
  show "firestore userCreds.enable"
    (U.enable ~name:creds ~body:(Jsont.Json.object' []) ())
