module Runner = struct
  include Gcloud_grpc_async.Runner

  type 'a scoped = 'a

  let scoped f = f ()
end

include Gcloud_pubsub_grpc.Make (Runner) (Gcloud_grpc_async)
