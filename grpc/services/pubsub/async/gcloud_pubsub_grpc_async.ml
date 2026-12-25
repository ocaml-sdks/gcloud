module Runner = struct
  include Gcloud_grpc_async.Runner

  type 'a scoped = 'a

  let scoped f = f ()
end

include Gcloud_pubsub_grpc.Make (Runner) (Gcloud_grpc_async)

let emulator_channel ?getenv ?config ?on_event () =
  Option.map
    (fun (host, port) ->
      Gcloud_grpc_async.channel ?config ~port
        ~transport:Gcloud_grpc.Client.Plain ?on_event host)
    (Gcloud_pubsub_grpc.emulator_host ?getenv ())
