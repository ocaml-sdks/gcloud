open Async_kernel

module Runner = struct
  include Gcloud_async.Runner

  let default_project c =
    match Gcloud_async.Client.credentials c with
    | None -> return None
    | Some cr ->
        Deferred.map (Gcloud_async.Auth.project_id cr) ~f:(function
          | Some p -> Some p
          | None -> Gcloud_async.Auth.quota_project cr)

  type 'a promise = ('a, exn) result Deferred.t
  type 'a resolver = ('a, exn) result Ivar.t

  let promise () =
    let i = Ivar.create () in
    (Ivar.read i, i)

  let resolve r v = Ivar.fill_if_empty r v

  let await p =
    Deferred.bind p ~f:(function Ok v -> return v | Error e -> fail e)

  type scope = unit
  type 'a scoped = 'a

  let scoped f = f ()
  let spawn () f = don't_wait_for (f ())
  let spawn_daemon = spawn
end

include Gcloud_pubsub.Make (Runner)

let emulator_client ?getenv () =
  Option.map
    (fun base_url ->
      Gcloud_async.Client.make ~base_url Gcloud_runtime.Anonymous)
    (Gcloud_pubsub.emulator_base_url ?getenv ())

let pipe op client =
  Pipe.create_reader ~close_on_exception:false (fun w ->
      Deferred.bind (Monitor.try_with ~extract_exn:true op) ~f:(function
        | Error e -> Pipe.write_if_open w (Error e)
        | Ok op -> Pipe.transfer_id (Gcloud_async.items client op) w))

let topics ?project ?page_size client =
  pipe (fun () -> list_topics_op ?project ?page_size client) client

let subscriptions ?project ?page_size client =
  pipe (fun () -> list_subscriptions_op ?project ?page_size client) client
