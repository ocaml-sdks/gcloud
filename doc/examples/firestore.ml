(* Examples of doc/services/firestore.md. *)

module Lwt_example = struct
  let ( let* ) = Lwt.bind

  let main () =
    (* BEGIN lwt *)
    let open Gcloud_firestore in
    let* client = Gcloud_lwt.Client.default () in
    let* db = Gcloud_firestore_lwt.database client in
    let users = collection db "users" in
    let alice = doc users "alice" in
    let* _ =
      Gcloud_firestore_lwt.set client alice
        [
          ("name", String "Alice");
          ("age", int 30);
          ("address", Map [ ("city", String "Paris") ]);
        ]
    in
    let* _ =
      Gcloud_firestore_lwt.update client alice
        [
          (Field_path.of_string "address.city", Set (String "Lyon"));
          (Field_path.of_string "visits", Transform (Increment (int 1)));
          (Field_path.of_string "seen", Transform Server_timestamp);
        ]
    in
    let* d = Gcloud_firestore_lwt.get client alice in
    (* END lwt *)
    Lwt.return d

  (* BEGIN decode *)
  type person = { name : string; age : int; city : string option }

  let person =
    Gcloud_firestore.Decode.(
      let+ name = field "name" string
      and+ age = field "age" int
      and+ city = field_opt "address" (record (field "city" string)) in
      { name; age; city })

  let read client alice =
    Lwt.map
      (Option.map (Gcloud_firestore.Decode.document_exn person))
      (Gcloud_firestore_lwt.get client alice)
  (* END decode *)

  let query client users =
    (* BEGIN query *)
    let open Gcloud_firestore in
    let age = Field_path.of_string "age" in
    let adults =
      Query.(
        collection users
        |> where (Filter.ge age (int 18))
        |> order_by ~direction:Descending age
        |> limit 10)
    in
    let* oldest = Gcloud_firestore_lwt.run_query client adults in
    let* n = Gcloud_firestore_lwt.count client (Query.collection users) in
    (* Any number of results, 500 at a time: *)
    let* total =
      Gcloud_firestore_lwt.fold_query client (Query.collection users)
        (fun acc (d : document) ->
          match field d.fields age with
          | Some (Int a) -> Lwt.return (Int64.add acc a)
          | _ -> Lwt.return acc)
        0L
    in
    (* END query *)
    Lwt.return (oldest, n, total)

  let generated client db =
    (* BEGIN generated *)
    Gcloud_lwt.run client
      (Gcloud_firestore_v1.Projects.Databases.Collection_groups.Indexes.list
         ~parent:(Gcloud_firestore.database_name db ^ "/collectionGroups/users")
         ())
  (* END generated *)
end

module Eio_example = struct
  let main conn =
    (* BEGIN eio *)
    let open Gcloud_firestore in
    let client = Gcloud_eio.Client.default conn in
    let db = Gcloud_firestore_eio.database ~database:"orders" client in
    let accounts = collection db "accounts" in
    let a = doc accounts "a" and b = doc accounts "b" in
    let balance = Field_path.of_string "balance" in
    let amount = 10L in
    Gcloud_firestore_eio.run_transaction client db (fun tx ->
        let read d =
          match Gcloud_firestore_eio.Tx.get tx d with
          | Some d -> (
              match field d.fields balance with Some (Int n) -> n | _ -> 0L)
          | None -> 0L
        in
        let from = read a in
        if from < amount then failwith "insufficient funds";
        Gcloud_firestore_eio.Tx.update tx a
          [ (balance, Set (Int (Int64.sub from amount))) ];
        Gcloud_firestore_eio.Tx.update tx b
          [ (balance, Transform (Increment (Int amount))) ])
  (* END eio *)
end

module Async_example = struct
  open Async

  let main client alice =
    (* BEGIN async *)
    Gcloud_firestore_async.get client alice >>| function
    | Some d ->
        Gcloud_firestore.field d.fields
          (Gcloud_firestore.Field_path.v [ "name" ])
    | None -> None
  (* END async *)
end
