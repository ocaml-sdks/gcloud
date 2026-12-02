include Gcloud_storage.Make (struct
  include Gcloud_eio.Runner
  module Media = Gcloud_eio.Media

  let default_project c =
    match Gcloud_eio.Client.credentials c with
    | None -> None
    | Some cr -> (
        match Gcloud_eio.Auth.project_id cr with
        | Some p -> Some p
        | None -> Gcloud_eio.Auth.quota_project cr)
end)

let to_seq s =
  let rec next () =
    match s () with None -> Seq.Nil | Some x -> Seq.Cons (x, next)
  in
  next

let of_flow = Gcloud_eio.Media.of_flow

let get_flow ?range ?generation ?if_generation_match ?if_generation_not_match
    ?if_metageneration_match ?if_metageneration_not_match ?user_project client
    ~bucket ~name f =
  (* A 404 raised by [f] reading the flow (a resumption whose generation is
     gone) is not an absent object. *)
  let started = ref false in
  try
    Some
      (Gcloud_eio.Media.download ?range client
         (Objects.download ?generation ?if_generation_match
            ?if_generation_not_match ?if_metageneration_match
            ?if_metageneration_not_match ?user_project ~bucket ~name ())
         (fun m src ->
           started := true;
           f m src))
  with e when Gcloud_storage.is_not_found e && not !started -> None

let get_into ?range ?generation ?if_generation_match ?if_generation_not_match
    ?if_metageneration_match ?if_metageneration_not_match ?user_project client
    ~bucket ~name sink =
  Objects.get_to ?range ?generation ?if_generation_match
    ?if_generation_not_match ?if_metageneration_match
    ?if_metageneration_not_match ?user_project client ~bucket ~name (fun s ->
      Eio.Flow.copy_string s sink)
