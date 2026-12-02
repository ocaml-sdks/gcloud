(* The live storage checks (storage_live.ml) with Gcloud_storage_lwt
   (curl backend). *)

let events = ref []

let () =
  let module S = Storage_live.Make (struct
    type 'a io = 'a Lwt.t
    type client = Gcloud_lwt.Client.t

    let name = "lwt"

    let client () =
      Gcloud_lwt.Client.default ~log:(fun e -> events := e :: !events) ()

    let return = Lwt.return
    let bind = Lwt.bind
    let catch = Lwt.catch

    module St = Gcloud_storage_lwt

    let run c op = Gcloud_lwt.run c op
    let all c op = Gcloud_lwt.all c op
    let stream l = Gcloud_storage_lwt.of_stream (Lwt_stream.of_list l)

    let get_stream c ~bucket ~name =
      Lwt.bind (Gcloud_storage_lwt.get_stream c ~bucket ~name) (function
        | None -> Lwt.return None
        | Some (_, body) ->
            Lwt.map
              (fun l -> Some (String.concat "" l))
              (Lwt_stream.to_list body))

    let names s =
      Lwt.map
        (List.map Storage_live.entry_name)
        (Lwt_stream.to_list (Gcloud_storage_lwt.to_stream s))

    let events () =
      let l = !events in
      events := [];
      l
  end) in
  exit (Lwt_main.run (S.main ()))
