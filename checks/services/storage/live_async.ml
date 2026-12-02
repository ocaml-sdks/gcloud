(* The live storage checks (storage_live.ml) with Gcloud_storage_async. *)

open Async_kernel

let events = ref []

let () =
  let module S = Storage_live.Make (struct
    type 'a io = 'a Deferred.t
    type client = Gcloud_async.Client.t

    let name = "async"

    let client () =
      Gcloud_async.Client.default ~log:(fun e -> events := e :: !events) ()

    let return = Deferred.return
    let bind x f = Deferred.bind x ~f
    let catch = Gcloud_async.Io.catch

    module St = Gcloud_storage_async

    let run c op = Gcloud_async.run c op
    let all c op = Gcloud_async.all c op
    let stream l = Gcloud_storage_async.of_pipe (Pipe.of_list l)

    let get_stream c ~bucket ~name =
      Deferred.bind (Gcloud_storage_async.get_pipe c ~bucket ~name) ~f:(function
        | None -> Deferred.return None
        | Some (_, body) ->
            Deferred.map (Pipe.to_list body) ~f:(fun l ->
                Some
                  (String.concat ""
                     (List.map (function Ok s -> s | Error e -> raise e) l))))

    let names s =
      Deferred.map
        (Pipe.to_list (Gcloud_storage_async.to_pipe s))
        ~f:(fun l ->
          List.map
            (function Ok e -> Storage_live.entry_name e | Error e -> raise e)
            l)

    let events () =
      let l = !events in
      events := [];
      l
  end) in
  exit (Async_unix.Thread_safe.block_on_async_exn S.main)
