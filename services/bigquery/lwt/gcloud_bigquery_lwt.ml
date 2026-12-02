module Runner = struct
  include Gcloud_lwt.Runner
  module Media = Gcloud_lwt.Media

  let project_id c =
    match Gcloud_lwt.Client.credentials c with
    | Some cr -> Gcloud_lwt.Auth.project_id cr
    | None -> Lwt.return (Sys.getenv_opt "GOOGLE_CLOUD_PROJECT")
end

include Gcloud_bigquery.Make (Runner)

let rows t (page : Gcloud_bigquery.page) =
  let rec from (page : Gcloud_bigquery.page) () =
    Lwt_seq.append
      (Lwt_seq.of_list page.rows)
      (fun () ->
        Lwt.bind (next_page t page) (function
          | None -> Lwt.return Lwt_seq.Nil
          | Some p -> from p ()))
      ()
  in
  from page
