(* Examples of doc/generated-api.md. *)

let ( let* ) = Lwt.bind

module Records = struct
  (* BEGIN records *)
  let topic =
    Gcloud_pubsub_v1.Topic.make ~name:"projects/p/topics/t"
      ~labels:(Gcloud_runtime.String_map.singleton "env" "dev")
      ()

  (* Plain members (proto3 fields without presence): *)
  let _ : string = topic.name
  let _ : string Gcloud_runtime.String_map.t = topic.labels

  (* A message, a duration: options. *)
  let _ : Ptime.Span.t option = topic.message_retention_duration

  (* Storage is REST-first: every member is an option. *)
  let bucket = Gcloud_storage_v1.Bucket.make ~name:"b" ~location:"EU" ()
  let _ : string option = bucket.name
  (* END records *)
end

module Unions = struct
  (* BEGIN unions *)
  module Sm = Gcloud_secretmanager_v1

  (* A secret expires at a time or after a duration: one field. *)
  let secret =
    Sm.Secret.make
      ~replication:
        (Sm.Replication.make ~replication:(Automatic (Sm.Automatic.make ())) ())
      ~expiration:(Ttl (Ptime.Span.of_int_s 3600))
      ()

  (* The server answers with the time (expireTime), whichever was sent. *)
  let expires (s : Sm.Secret.t) =
    match s.expiration with
    | Some (Expire_time t) -> Some t
    | Some (Ttl _) | None -> None

  (* A log entry's payload: text, a JSON object or a protocol buffer. *)
  let entry =
    Gcloud_logging_v2.Log_entry.make ~payload:(Text_payload "started") ()
  (* END unions *)
end

module Pages = struct
  (* BEGIN pages *)
  let topics client ~project =
    (* One page: the items, the next page token and the whole response. *)
    let* page =
      Gcloud_lwt.run client
        (Gcloud_pubsub_v1.Projects.Topics.list ~project ~page_size:10 ())
    in
    Printf.printf "%d topics on the first page\n" (List.length page.items);
    (* Every page, as a list or as they come. *)
    let* all =
      Gcloud_lwt.all client (Gcloud_pubsub_v1.Projects.Topics.list ~project ())
    in
    let* () =
      Lwt_seq.iter
        (fun (t : Gcloud_pubsub_v1.Topic.t) -> print_endline t.name)
        (Gcloud_lwt.items client
           (Gcloud_pubsub_v1.Projects.Topics.list ~project ()))
    in
    Lwt.return all
  (* END pages *)

  (* BEGIN fields *)
  (* A partial response: the names only (labels and the rest read as
     absent), nextPageToken kept in the mask for the pages. *)
  let topic_names client ~project =
    Gcloud_lwt.all client
      (Gcloud_runtime.Page.with_fields "topics(name)"
         (Gcloud_pubsub_v1.Projects.Topics.list ~project ()))
  (* END fields *)
end

module Operations = struct
  (* BEGIN operations *)
  let deploy client ~parent ~image =
    let service =
      Gcloud_run_v2.Service.make
        ~template:
          (Gcloud_run_v2.Revision_template.make
             ~containers:[ Gcloud_run_v2.Container.make ~image () ]
             ())
        ()
    in
    (* Gcloud_runtime.Operation.t, typed by its result: the service. *)
    let* (s : Gcloud_run_v2.Service.t) =
      Gcloud_lwt.Operation.run_and_wait ~deadline:600. client
        (Gcloud_run_v2.Projects.Locations.Services.create ~parent
           ~service_id:"hello" ~body:service ())
    in
    Lwt.return s.uri
  (* END operations *)
end

module Errors = struct
  (* BEGIN errors *)
  let create_topic client ~name =
    Lwt.catch
      (fun () ->
        Gcloud_lwt.run client
          (Gcloud_pubsub_v1.Projects.Topics.create ~name
             ~body:(Gcloud_pubsub_v1.Topic.make ~name ())
             ()))
      (function
        | Gcloud_runtime.Error (Api e) when e.status = Some "ALREADY_EXISTS" ->
            Gcloud_lwt.run client
              (Gcloud_pubsub_v1.Projects.Topics.get ~topic:name ())
        | Gcloud_runtime.Error (Api e) ->
            (match Gcloud_runtime.Details.error_info e with
            | Some { reason = "SERVICE_DISABLED"; metadata; _ } ->
                prerr_endline
                  ("enable "
                  ^ Option.value
                      (List.assoc_opt "service" metadata)
                      ~default:"?")
            | _ -> ());
            Format.eprintf "%a@." Gcloud_runtime.pp_api_error e;
            Lwt.fail (Gcloud_runtime.Error (Api e))
        | e -> Lwt.fail e)
  (* END errors *)
end

module Retries = struct
  (* BEGIN retries *)
  let client () =
    Gcloud_lwt.Client.default
      ~retry:(Gcloud_runtime.Retry.make ~max_retries:5 ~max_delay:30. ())
      ~log:(Gcloud_runtime.Log.to_stderr ~name:"my-app")
      ~cache:(Gcloud_runtime.Cache.lru ())
      ()
  (* END retries *)
end

module Patches = struct
  (* BEGIN patch *)
  module S = Gcloud_storage_v1
  module String_map = Gcloud_runtime.String_map

  (* Remove the label env and the lifecycle rules, set the label team,
     change nothing else. *)
  let clean client ~bucket =
    Gcloud_lwt.run client
      (S.Buckets.patch ~bucket
         ~body:
           (S.Bucket.patch
              ~labels:
                (Some
                   String_map.(empty |> add "env" None |> add "team" (Some "a")))
              ~lifecycle:None ())
         ())

  (* The difference of two records: the bucket read, then changed. *)
  let unlabel client ~bucket =
    let* (b : S.Bucket.t) = Gcloud_lwt.run client (S.Buckets.get ~bucket ()) in
    let after =
      { b with labels = Option.map (String_map.remove "env") b.labels }
    in
    (* {"labels":{"env":null}} *)
    let body = S.Bucket.patch_of ~before:b after in
    Gcloud_lwt.run client
      (S.Buckets.patch ~bucket ?if_metageneration_match:b.metageneration ~body
         ())
  (* END patch *)

  (* BEGIN mask *)
  (* Proto-backed APIs update what the mask names, zero values included. *)
  let clear_labels client ~name =
    Gcloud_lwt.run client
      (Gcloud_pubsub_v1.Projects.Topics.patch ~name
         ~body:
           (Gcloud_pubsub_v1.Update_topic_request.make
              ~topic:(Gcloud_pubsub_v1.Topic.make ~name ())
              ~update_mask:[ "labels" ] ())
         ())
  (* END mask *)
end

module Endpoints = struct
  (* BEGIN endpoints *)
  let regional creds ~topic ~body =
    (* Every request of this client goes to its API's endpoint in
       europe-west1 (or fails if the API has none there). *)
    let client =
      Gcloud_lwt.Client.of_credentials ~location:"europe-west1" creds
    in
    Gcloud_lwt.run client
      (Gcloud_pubsub_v1.Projects.Topics.publish ~topic ~body ())

  (* One operation at a chosen endpoint. *)
  let one client ~topic ~body =
    Gcloud_lwt.run client
      (Gcloud_runtime.Endpoint.at "europe-west1"
         (Gcloud_pubsub_v1.Projects.Topics.publish ~topic ~body ()))
  (* END endpoints *)
end

module Client_settings = struct
  (* BEGIN client-settings *)
  let get client ~bucket =
    let client =
      Gcloud_lwt.Client.with_ ~timeout:5.
        ~headers:[ ("x-goog-request-params", "bucket=" ^ bucket) ]
        ~on_response:(fun ~status ~headers:_ -> Printf.eprintf "%d\n" status)
        ~on_retry:(fun ~attempt ~delay _ ->
          Printf.eprintf "attempt %d failed, next in %.1f s\n" attempt delay)
        client
    in
    Gcloud_lwt.run client (Gcloud_storage_v1.Buckets.get ~bucket ())
  (* END client-settings *)
end

module Client_headers = struct
  (* BEGIN client-headers *)
  (* Every request of this client, and the polls of its operations, under
     Compute's version 2026-09-01. *)
  let client () =
    Gcloud_lwt.Client.default
      ~headers:[ ("x-goog-api-version", "2026-09-01") ]
      ()
  (* END client-headers *)
end
