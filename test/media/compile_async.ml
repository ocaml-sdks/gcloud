(* The scenarios with Gcloud_async: compiled, not run (as the other Async
   code). *)

open Async_kernel

module _ = Scenarios.Make (struct
  type 'a io = 'a Deferred.t
  type client = Gcloud_async.Client.t

  let client ?(auth = Gcloud_runtime.Anonymous) ?base_url () =
    Gcloud_async.Client.make ?base_url auth

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let catch = Gcloud_async.Io.catch

  module Media = Gcloud_async.Media

  let stream l = Gcloud_async.Media.of_pipe (Pipe.of_list l)

  let download_stream c d =
    Deferred.bind (Gcloud_async.Media.download c d) ~f:(fun (m, body) ->
        Deferred.map (Pipe.to_list body) ~f:(fun l -> (m, String.concat "" l)))
end)
