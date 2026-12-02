open Async_kernel

include Gcloud_storage.Make (struct
  include Gcloud_async.Runner
  module Media = Gcloud_async.Media

  let default_project c =
    match Gcloud_async.Client.credentials c with
    | None -> Deferred.return None
    | Some cr ->
        Deferred.map (Gcloud_async.Auth.project_id cr) ~f:(function
          | Some p -> Some p
          | None -> Gcloud_async.Auth.quota_project cr)
end)

let to_pipe s =
  Pipe.create_reader ~close_on_exception:false (fun w ->
      let rec loop () =
        if Pipe.is_closed w then Deferred.unit
        else
          Deferred.bind
            (Gcloud_async.Io.catch
               (fun () -> Deferred.map (s ()) ~f:(fun x -> Ok x))
               (fun e -> Deferred.return (Error e)))
            ~f:(function
              | Ok None -> Deferred.unit
              | Ok (Some x) ->
                  Deferred.bind (Pipe.write_if_open w (Ok x)) ~f:loop
              | Error e -> Pipe.write_if_open w (Error e))
      in
      loop ())

let of_pipe = Gcloud_async.Media.of_pipe

let get_pipe ?range ?generation ?if_generation_match ?if_generation_not_match
    ?if_metageneration_match ?if_metageneration_not_match ?user_project client
    ~bucket ~name =
  Gcloud_async.Io.catch
    (fun () ->
      Deferred.map ~f:Option.some
        (Gcloud_async.Media.download ?range client
           (Objects.download ?generation ?if_generation_match
              ?if_generation_not_match ?if_metageneration_match
              ?if_metageneration_not_match ?user_project ~bucket ~name ())))
    (fun e ->
      if Gcloud_storage.is_not_found e then Deferred.return None
      else Gcloud_async.Io.fail e)
