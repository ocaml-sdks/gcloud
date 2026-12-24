module Runner = struct
  include Gcloud_lwt.Runner

  let default_project = Gcloud_lwt.Client.project

  type 'a promise = 'a Lwt.t
  type 'a resolver = 'a Lwt.u

  let promise = Lwt.wait

  let resolve r v =
    try Lwt.wakeup_later_result r v with Invalid_argument _ -> ()

  let await p = p

  type scope = unit
  type 'a scoped = 'a

  let scoped f = f ()
  let spawn () f = Lwt.async f
  let spawn_daemon = spawn
end

include Gcloud_pubsub.Make (Runner)

let emulator_client ?getenv () =
  Option.map
    (fun base_url ->
      Gcloud_lwt.Client.make ~allow_http:true ~base_url Gcloud_runtime.Anonymous)
    (Gcloud_pubsub.emulator_base_url ?getenv ())

let seq op client () =
  Lwt.bind (op ()) (fun op -> Gcloud_lwt.items client op ())

let topics ?project ?page_size client =
  seq (fun () -> list_topics_op ?project ?page_size client) client

let subscriptions ?project ?page_size client =
  seq (fun () -> list_subscriptions_op ?project ?page_size client) client
