(* Live check of V4 signed URLs (opt-in, not run by dune test): writes
   signed URLs for an object of an existing bucket to files, for another
   program (curl) to use without credentials.

   GCLOUD_CHECK_SIGN_BUCKET  the bucket (the signing account needs object
                             access to it)
   GCLOUD_CHECK_SIGN_OUT     a directory for the URLs (they are secrets
                             while they last: 5 minutes)
   GCLOUD_CHECK_SA_KEY       a service-account key file: signed locally
   GCLOUD_CHECK_IMPERSONATE  a service account's email: signed by IAM
                             Credentials' signBlob with the default
                             credentials (roles/iam.serviceAccountTokenCreator)

   Files: key-put, key-get, key-get-other (another object's name with the
   first one's signature must be refused), iam-put, iam-get. *)

module St = Gcloud_storage_lwt

let ( let* ) = Lwt.bind

let read file =
  let ic = open_in_bin file in
  Fun.protect
    ~finally:(fun () -> close_in ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let write dir name s =
  let oc =
    open_out_gen
      [ Open_wronly; Open_creat; Open_trunc ]
      0o600 (Filename.concat dir name)
  in
  output_string oc s;
  close_out oc

let urls client dir prefix signer ~bucket =
  let name = "gcloud-ocaml-check-signed-" ^ prefix ^ ".txt" in
  let* put =
    St.signed_url ~meth:`PUT ~expires:300
      ~headers:[ ("content-type", "text/plain") ]
      client signer ~bucket ~name ()
  in
  let* get = St.signed_url ~expires:300 client signer ~bucket ~name () in
  write dir (prefix ^ "-put") put;
  write dir (prefix ^ "-get") get;
  Printf.printf "%s: signed as %s, PUT and GET URLs written (%d and %d bytes)\n"
    prefix
    (if String.length signer.St.email > 0 then "the account given" else "?")
    (String.length put) (String.length get);
  Lwt.return (name, get)

let main () =
  match
    ( Sys.getenv_opt "GCLOUD_CHECK_SIGN_BUCKET",
      Sys.getenv_opt "GCLOUD_CHECK_SIGN_OUT" )
  with
  | None, _ | _, None ->
      print_endline
        "skipped (set GCLOUD_CHECK_SIGN_BUCKET and GCLOUD_CHECK_SIGN_OUT)";
      Lwt.return 0
  | Some bucket, Some dir ->
      let* client = Gcloud_lwt.Client.default () in
      let* () =
        match Sys.getenv_opt "GCLOUD_CHECK_SA_KEY" with
        | None ->
            print_endline "key: skipped (set GCLOUD_CHECK_SA_KEY)";
            Lwt.return ()
        | Some file -> (
            match
              St.key_signer ~signer_of_pem:Gcloud_auth_service_account.signer
                (read file)
            with
            | Error e -> failwith ("key: " ^ e)
            | Ok signer ->
                let* name, get = urls client dir "key" signer ~bucket in
                (* The same signature for another object. *)
                let other =
                  let i =
                    match String.index_opt get '?' with
                    | Some i -> i
                    | None -> 0
                  in
                  ignore name;
                  String.sub get 0 (i - 4)
                  ^ "-x.txt"
                  ^ String.sub get i (String.length get - i)
                in
                write dir "key-get-other" other;
                Lwt.return ())
      in
      let* () =
        match Sys.getenv_opt "GCLOUD_CHECK_IMPERSONATE" with
        | None ->
            print_endline "iam: skipped (set GCLOUD_CHECK_IMPERSONATE)";
            Lwt.return ()
        | Some email ->
            let* _ =
              urls client dir "iam" (St.iam_signer client ~email) ~bucket
            in
            Lwt.return ()
      in
      Lwt.return 0

let () =
  exit
    (Lwt_main.run
       (Lwt.catch main (fun e ->
            prerr_endline ("FAILED: " ^ Printexc.to_string e);
            Lwt.return 1)))
