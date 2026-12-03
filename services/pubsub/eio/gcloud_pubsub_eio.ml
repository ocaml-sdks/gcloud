module Runner = struct
  include Gcloud_eio.Runner

  let default_project c =
    match Gcloud_eio.Client.credentials c with
    | None -> None
    | Some cr -> (
        match Gcloud_eio.Auth.project_id cr with
        | Some p -> Some p
        | None -> Gcloud_eio.Auth.quota_project cr)

  type 'a promise = 'a Eio.Promise.or_exn
  type 'a resolver = ('a, exn) result Eio.Promise.u

  let promise () = Eio.Promise.create ()
  let resolve r v = ignore (Eio.Promise.try_resolve r v : bool)
  let await = Eio.Promise.await_exn

  type scope = Eio.Switch.t
  type 'a scoped = sw:Eio.Switch.t -> 'a

  let scoped f ~sw = f sw
  let spawn sw f = Eio.Fiber.fork ~sw f

  let spawn_daemon sw f =
    Eio.Fiber.fork_daemon ~sw (fun () ->
        f ();
        `Stop_daemon)
end

include Gcloud_pubsub.Make (Runner)

let emulator_client ?getenv conn =
  Option.map
    (fun base_url ->
      Gcloud_eio.Client.make ~base_url Gcloud_runtime.Anonymous conn)
    (Gcloud_pubsub.emulator_base_url ?getenv ())

let seq op client () = Gcloud_eio.items client (op ()) ()

let topics ?project ?page_size client =
  seq (fun () -> list_topics_op ?project ?page_size client) client

let subscriptions ?project ?page_size client =
  seq (fun () -> list_subscriptions_op ?project ?page_size client) client
