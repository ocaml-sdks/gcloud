module Runner = struct
  include Gcloud_eio.Runner
  module Media = Gcloud_eio.Media

  let project_id c =
    match Gcloud_eio.Client.credentials c with
    | Some cr -> (
        match Gcloud_eio.Auth.project_id cr with
        | Some _ as p -> p
        | None -> Gcloud_eio.Auth.quota_project cr)
    | None -> Sys.getenv_opt "GOOGLE_CLOUD_PROJECT"
end

include Gcloud_bigquery.Make (Runner)

let rows t (page : Gcloud_bigquery.page) =
  let rec from (page : Gcloud_bigquery.page) () =
    Seq.append (List.to_seq page.rows)
      (fun () ->
        match next_page t page with None -> Seq.Nil | Some p -> from p ())
      ()
  in
  from page
