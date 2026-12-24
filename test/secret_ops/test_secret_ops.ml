(* Which generated operations of IAM Credentials and Secret Manager are
   secret (Openapi_runtime.op.secret: their bodies in no log event): the
   four that make credentials and the two that read a secret version, not
   the others shown. No request is sent. *)

module I = Gcloud_iamcredentials_v1
module S = Gcloud_secretmanager_v1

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
       ())
