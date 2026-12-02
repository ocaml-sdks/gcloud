(* js_of_ocaml smoke test: node checks/js/smoke.bc.js. A public bucket
   listed anonymously (sizes as int64, times as Ptime values), and a
   missing bucket's error decoded. *)

module S = Gcloud_storage_v1

let ( let* ) = Lwt.bind

let () =
  let client = Gcloud_lwt.Client.make Gcloud_runtime.Anonymous in
  Lwt.async (fun () ->
      Lwt.catch
        (fun () ->
          let* (p : (_, S.Object.t) Gcloud_runtime.Page.t) =
            Gcloud_lwt.run client
              (S.Objects.list ~bucket:"gcp-public-data-landsat"
                 ~max_results:(Gcloud_runtime.Uint32.of_int_exn 2)
                 ())
          in
          List.iter
            (fun (o : S.Object.t) ->
              Printf.printf "%s: %s bytes, created %s\n"
                (Option.value ~default:"?" o.name)
                (Option.fold ~none:"?" ~some:Int64.to_string o.size)
                (Option.fold ~none:"?" ~some:Gcloud_runtime.date_time_to_string
                   o.time_created))
            p.items;
          let* () =
            Lwt.catch
              (fun () ->
                let* _ =
                  Gcloud_lwt.run client
                    (S.Buckets.get ~bucket:"gcloud-ocaml-check-no-such-bucket"
                       ())
                in
                Lwt.return (print_endline "missing bucket: no error?!"))
              (function
                | Gcloud_runtime.Error e ->
                    Lwt.return
                      (Format.printf "missing bucket: %a@."
                         Gcloud_runtime.pp_error e)
                | e -> Lwt.fail e)
          in
          Lwt.return (print_endline "js smoke test: ok"))
        (fun e ->
          prerr_endline ("js smoke test failed: " ^ Printexc.to_string e);
          exit 1))
