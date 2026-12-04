(* Examples of doc/services/datastore.md. *)

module Lwt_example = struct
  let ( let* ) = Lwt.bind

  let main () =
    (* BEGIN lwt *)
    let open Gcloud_datastore in
    let* client = Gcloud_lwt.Client.default () in
    let* p = Gcloud_datastore_lwt.partition client in
    let task = key p [ ("Task", Name "t1") ] in
    let* _ =
      Gcloud_datastore_lwt.upsert client
        (entity ~unindexed:[ "notes" ] task
           [
             ("title", String "Write the guide");
             ("priority", int 2);
             ("done", Bool false);
             ("notes", String "long text, not indexed");
           ])
    in
    let* _ =
      Gcloud_datastore_lwt.update ~mask:[]
        ~transforms:[ ("edits", Increment (int 1)); ("at", Server_time) ]
        client (entity task [])
    in
    let* r = Gcloud_datastore_lwt.get client task in
    (* END lwt *)
    Lwt.return r

  (* BEGIN decode *)
  type task = { title : string; priority : int; done_ : bool }

  let task =
    Gcloud_datastore.Decode.(
      let+ title = property "title" string
      and+ priority = property "priority" int
      and+ done_ = property "done" bool in
      { title; priority; done_ })

  let read client key =
    Lwt.map
      (Option.map (fun (r : Gcloud_datastore.entity_result) ->
           Gcloud_datastore.Decode.entity_exn task r.entity))
      (Gcloud_datastore_lwt.get client key)
  (* END decode *)

  let query client p =
    (* BEGIN query *)
    let open Gcloud_datastore in
    let urgent =
      Query.(
        kind p "Task"
        |> where (Filter.eq "done" (Bool false))
        |> where (Filter.ge "priority" (int 3))
        |> order_by ~direction:Descending "priority"
        |> limit 10)
    in
    let* first = Gcloud_datastore_lwt.run_query client urgent in
    let* n = Gcloud_datastore_lwt.count client (Query.kind p "Task") in
    (* Any number of results, a batch at a time: *)
    let* total =
      Gcloud_datastore_lwt.fold_query client (Query.kind p "Task")
        (fun acc (r : entity_result) ->
          match property r.entity "priority" with
          | Some (Int n) -> Lwt.return (Int64.add acc n)
          | _ -> Lwt.return acc)
        0L
    in
    (* END query *)
    Lwt.return (first, n, total)

  let ids client p =
    (* BEGIN ids *)
    let open Gcloud_datastore in
    (* Datastore picks the id: *)
    let* r =
      Gcloud_datastore_lwt.insert client
        (entity (incomplete p "Task") [ ("title", String "New") ])
    in
    Printf.printf "inserted as %s\n" (Format.asprintf "%a" pp_key r.key);
    (* Ids first, to know the keys before writing (a transaction needs
       them): *)
    let* keys =
      Gcloud_datastore_lwt.allocate_ids client
        [ incomplete p "Task"; incomplete p "Task" ]
    in
    (* END ids *)
    Lwt.return keys

  let generated client p =
    (* BEGIN generated *)
    let open Gcloud_datastore in
    Gcloud_lwt.run client
      (Gcloud_runtime.with_headers (routing_header p)
         (Gcloud_datastore_v1.Projects.run_query ~project_id:p.project
            ~body:
              (Gcloud_datastore_v1.Run_query_request.make
                 ~database_id:p.database ~partition_id:(partition_to_raw p)
                 ~query_type:(Query (Query.to_raw (Query.kind p "Task")))
                 ())
            ()))
  (* END generated *)
end

module Eio_example = struct
  let main conn =
    (* BEGIN eio *)
    let open Gcloud_datastore in
    let client = Gcloud_eio.Client.default conn in
    let p = Gcloud_datastore_eio.partition ~database:"orders" client in
    let a = key p [ ("Account", Name "a") ]
    and b = key p [ ("Account", Name "b") ] in
    let amount = 10L in
    Gcloud_datastore_eio.run_transaction client p (fun tx ->
        let balance k =
          match Gcloud_datastore_eio.Tx.get tx k with
          | Some r -> (
              match property r.entity "balance" with
              | Some (Int n) -> n
              | _ -> 0L)
          | None -> 0L
        in
        let from = balance a and to_ = balance b in
        if from < amount then failwith "insufficient funds";
        Gcloud_datastore_eio.Tx.upsert tx
          (entity a [ ("balance", Int (Int64.sub from amount)) ]);
        Gcloud_datastore_eio.Tx.upsert tx
          (entity b [ ("balance", Int (Int64.add to_ amount)) ]))
  (* END eio *)
end

module Async_example = struct
  open Async

  let main client task =
    (* BEGIN async *)
    Gcloud_datastore_async.get client task >>| function
    | Some r -> Gcloud_datastore.property r.entity "title"
    | None -> None
  (* END async *)
end
