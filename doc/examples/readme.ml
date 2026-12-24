(* The README's examples (doc/snippets.ml copies these regions into it). *)

module Lwt_example = struct
  (* BEGIN lwt *)
  let main () =
    let open Lwt.Syntax in
    let* client = Gcloud_lwt.Client.default () in
    let* project = Gcloud_lwt.Client.project client in
    let project = Option.get project in
    let* buckets =
      Gcloud_lwt.all client (Gcloud_storage_v1.Buckets.list ~project ())
    in
    List.iter
      (fun (b : Gcloud_storage_v1.Bucket.t) ->
        print_endline (Option.value b.name ~default:"?"))
      buckets;
    Lwt.return ()

  let () = Lwt_main.run (main ())
  (* END lwt *)
end

module Eio_example = struct
  (* BEGIN eio *)
  let () =
    Eio_main.run @@ fun env ->
    Eio.Switch.run @@ fun sw ->
    let conn =
      Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env)
        ~clock:(Eio.Stdenv.clock env) ()
    in
    let client = Gcloud_eio.Client.default conn in
    let project = Option.get (Gcloud_eio.Client.project client) in
    Seq.iter
      (fun (b : Gcloud_storage_v1.Bucket.t) ->
        print_endline (Option.value b.name ~default:"?"))
      (Gcloud_eio.items client (Gcloud_storage_v1.Buckets.list ~project ()))
  (* END eio *)
end

module Services_example = struct
  (* BEGIN services *)
  let main () =
    let open Lwt.Syntax in
    let* client = Gcloud_lwt.Client.default () in
    let* key = Gcloud_secretmanager_lwt.get client "signing-key" in
    let* _ =
      Gcloud_storage_lwt.Objects.put_string client ~bucket:"my-bucket"
        ~name:"notes/a.txt" "hello"
    in
    let* text =
      Gcloud_storage_lwt.Objects.get_string client ~bucket:"my-bucket"
        ~name:"notes/a.txt"
    in
    let* id =
      Gcloud_pubsub_lwt.publish_one client "events"
        ~attributes:[ ("key-length", string_of_int (String.length key)) ]
        (Option.value text ~default:"")
    in
    Lwt_io.printl id
  (* END services *)
end
