module Runner = struct
  include Gcloud_grpc_lwt.Runner

  type 'a scoped = 'a

  let scoped f = f ()
  let with_scope f = f ()
  let on_release () _ = ()
end

include Gcloud_bigquery_storage.Make (Runner) (Gcloud_grpc_lwt)
