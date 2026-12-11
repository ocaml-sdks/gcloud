open Async_kernel

module Runner = struct
  include Gcloud_grpc_async.Runner

  type 'a scoped = 'a

  let scoped f = f ()
  let with_scope f = f ()
  let on_release () _ = ()
end

include Gcloud_bigquery_storage.Make (Runner) (Gcloud_grpc_async)

exception Pipe_closed

let rows ?settings ?on_event ?streams ch session =
  let r, w = Pipe.create () in
  let ended =
    Monitor.try_with ~extract_exn:true (fun () ->
        fold_rows ?settings ?on_event ?streams ch session
          (fun () row ->
            (* The reader closed the pipe: the fold stops, its calls
               cancelled. *)
            if Pipe.is_closed w then raise Pipe_closed else Pipe.write w row)
          ())
    >>| fun result ->
    Pipe.close w;
    match result with Error Pipe_closed -> Ok () | r -> r
  in
  (r, ended)
