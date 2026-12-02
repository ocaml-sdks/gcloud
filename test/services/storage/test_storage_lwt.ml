(* The storage scenarios with Gcloud_storage_lwt (curl backend). *)

let retry =
  { Openapi_runtime.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

module S = Storage_scenarios.Make (struct
  type 'a io = 'a Lwt.t
  type client = Gcloud_lwt.Client.t

  let client ?base_url () =
    Gcloud_lwt.Client.make ?base_url ~timeout:10. ~retry
      Gcloud_runtime.Anonymous

  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch

  module St = Gcloud_storage_lwt

  let stream l = Gcloud_storage_lwt.of_stream (Lwt_stream.of_list l)

  let get_stream c ~bucket ~name =
    Lwt.bind (Gcloud_storage_lwt.get_stream c ~bucket ~name) (function
      | None -> Lwt.return None
      | Some (_, body) ->
          Lwt.map (fun l -> Some (String.concat "" l)) (Lwt_stream.to_list body))

  let names s =
    Lwt.map
      (List.map Storage_scenarios.entry_name)
      (Lwt_stream.to_list (Gcloud_storage_lwt.to_stream s))
end)

let () =
  let server = Fake_gcs.start () in
  Fun.protect
    ~finally:(fun () -> Fake_gcs.stop server)
    (fun () -> Lwt_main.run (S.main server))
