(* Application default credentials on this machine, with Gcloud_lwt. *)

module Auth = Gcloud_lwt.Auth

let ( let* ) = Lwt.bind

let main () =
  (match Gcloud_auth.adc_source () with
  | Env_file f ->
      Printf.printf "source: GOOGLE_APPLICATION_CREDENTIALS (%s)\n" f
  | Well_known_file f ->
      Printf.printf "source: gcloud's well-known file (%s)\n" f
  | Metadata_server ->
      Printf.printf "source: metadata server, if one answers (%s)\n"
        (Auth.Metadata.host ()));
  let* c =
    Auth.default (Gcloud_lwt.http ())
      ~signer_of_pem:Gcloud_auth_service_account.signer ()
  in
  match c with
  | Error e ->
      Format.printf "%a@." Gcloud_auth.pp_error e;
      Lwt.return 1
  | Ok c ->
      Printf.printf "credentials: %s\n" (Auth.describe c);
      Printf.printf "quota project: %s\n"
        (Option.value ~default:"-" (Auth.quota_project c));
      Printf.printf "universe: %s\n" (Auth.universe_domain c);
      let* p = Auth.project_id c in
      Printf.printf "project: %s\n" (Option.value ~default:"-" p);
      let* t = Auth.token c in
      (match t with
      | Error e -> Format.printf "token: %a@." Gcloud_auth.pp_error e
      | Ok { expiry = None; _ } -> print_endline "token: obtained, no expiry"
      | Ok { expiry = Some e; _ } ->
          Printf.printf "token: obtained, expires in %.0f s\n"
            (e -. Unix.gettimeofday ()));
      Lwt.return (if Result.is_ok t then 0 else 1)

let () = exit (Lwt_main.run (main ()))
