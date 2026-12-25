module Runner = struct
  include Gcloud_grpc_lwt.Runner

  type 'a scoped = 'a

  let scoped f = f ()
end

include Gcloud_pubsub_grpc.Make (Runner) (Gcloud_grpc_lwt)

let emulator_channel ?getenv ?config ?on_event () =
  Option.map
    (fun (host, port) ->
      Gcloud_grpc_lwt.channel ?config ~port ~transport:Gcloud_grpc.Client.Plain
        ?on_event host)
    (Gcloud_pubsub_grpc.emulator_host ?getenv ())

let subscribe ?settings ?project ?on_event ?grace channel subscription handler =
  let t =
    Subscriber.start ?settings ?project ?on_event channel subscription handler
  in
  let p = Lwt.protected (Subscriber.wait t) in
  Lwt.on_cancel p (fun () -> Lwt.async (fun () -> Subscriber.stop ?grace t));
  p
