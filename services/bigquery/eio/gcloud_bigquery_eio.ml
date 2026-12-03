module Runner = struct
  include Gcloud_eio.Runner
  module Media = Gcloud_eio.Media

  let project_id = Gcloud_eio.Client.project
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
