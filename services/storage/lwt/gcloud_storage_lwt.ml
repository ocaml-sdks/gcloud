include Gcloud_storage.Make (struct
  include Gcloud_lwt.Runner
  module Media = Gcloud_lwt.Media

  let default_project c =
    match Gcloud_lwt.Client.credentials c with
    | None -> Lwt.return None
    | Some cr ->
        Lwt.map
          (function
            | Some p -> Some p | None -> Gcloud_lwt.Auth.quota_project cr)
          (Gcloud_lwt.Auth.project_id cr)
end)

let to_stream s = Lwt_stream.from s
let of_stream = Gcloud_lwt.Media.of_stream

let get_stream ?range ?generation ?if_generation_match ?if_generation_not_match
    ?if_metageneration_match ?if_metageneration_not_match ?user_project client
    ~bucket ~name =
  Lwt.catch
    (fun () ->
      Lwt.map Option.some
        (Gcloud_lwt.Media.download ?range client
           (Objects.download ?generation ?if_generation_match
              ?if_generation_not_match ?if_metageneration_match
              ?if_metageneration_not_match ?user_project ~bucket ~name ())))
    (fun e ->
      if Gcloud_storage.is_not_found e then Lwt.return None else Lwt.fail e)
