(* Live check of Gcloud_secretmanager, once for every runner, in the project
   GCLOUD_CHECK_PROJECT: a global secret (labels, ttl, versions with
   binary data, CRC32C both ways, disable, enable, destroy, lists) and a
   regional one (its endpoint), each named gcloud-ocaml-check-sm-RUNNER-RANDOM
   and deleted at the end, also on failure; then the secrets of the project
   named gcloud-ocaml-check-* are listed (in both locations), to see that
   none is left. Secret data printed is only the test strings made here. *)

module G = Gcloud_runtime
module Sm = Gcloud_secretmanager
module V1 = Gcloud_secretmanager_v1

module type RUNNER = sig
  include Sm.S

  val name : string
  val client : client
  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val now : unit -> float
  val run_op : 'a G.op -> 'a io

  val secret_names :
    ?location:string ->
    project:string ->
    filter:string ->
    unit ->
    string list io
  (** Through the instance's stream. *)
end

let project () =
  match Sys.getenv_opt "GCLOUD_CHECK_PROJECT" with
  | Some p when p <> "" -> p
  | _ ->
      prerr_endline "Set GCLOUD_CHECK_PROJECT.";
      exit 2

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind
  let project = project ()
  let () = Random.self_init ()

  let id =
    Printf.sprintf "gcloud-ocaml-check-sm-%s-%08x" R.name
      (Random.bits () land 0xffffffff)

  let location = "europe-west1"
  let pr fmt = Printf.printf (fmt ^^ "\n%!")
  let failures = ref 0

  let check what b =
    if not b then (
      incr failures;
      pr "FAILED: %s" what)
    else pr "ok: %s" what

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (fun e -> R.return (Error e))

  let describe = function
    | Ok _ -> "ok"
    | Error e when Sm.is_not_found e -> "NOT_FOUND"
    | Error e when Sm.is_already_exists e -> "ALREADY_EXISTS"
    | Error e when Sm.is_failed_precondition e -> "FAILED_PRECONDITION"
    | Error (G.Error (Api { status = Some s; _ })) -> s
    | Error e -> Printexc.to_string e

  let state (v : V1.Secret_version.t) =
    V1.Secret_version_state.to_string v.state

  let c = R.client
  let t0 = R.now ()

  let global () =
    pr "== global secret %s" id;
    let* s =
      R.create ~project
        ~labels:[ ("check", "sm") ]
        ~ttl:(Ptime.Span.of_int_s 3600) c id
    in
    (* Names come back with the project's number. *)
    pr "created %s" s.name;
    check "created, automatic replication, an expire time from the ttl"
      (String.ends_with ~suffix:("/secrets/" ^ id) s.name
      && (match s.replication with
        | Some { replication = Some (Automatic _) } -> true
        | _ -> false)
      && match s.expiration with Some (Expire_time _) -> true | _ -> false);
    let* r = attempt (fun () -> R.create ~project c id) in
    check "created again: ALREADY_EXISTS" (describe r = "ALREADY_EXISTS");
    let* b = R.exists ~project c id in
    let* b' = R.exists ~project c (id ^ "-none") in
    check "exists" (b && not b');
    let* s = R.update_labels ~project c id [ ("check", "sm"); ("step", "2") ] in
    check "labels replaced" (G.String_map.cardinal s.labels = 2);
    let* r =
      attempt (fun () ->
          R.update_labels ~project ~etag:"\"bogus\"" c id [ ("x", "y") ])
    in
    pr "update_labels with a wrong etag: %s" (describe r);
    let* v1 = R.add_version ~project c id "gcloud-ocaml-check value 1" in
    check "version 1, the client's checksum received"
      (v1.client_specified_payload_checksum && v1.state = ENABLED);
    let binary = String.init 256 Char.chr in
    let* v2 = R.add_version ~project c id binary in
    pr "versions: %s, %s" v1.name v2.name;
    let* p = R.access ~project c id in
    check "latest is version 2, bytes equal, CRC32C given and equal"
      (p.name = v2.name && p.data = binary && p.crc32c = Some (Sm.crc32c binary));
    pr "CRC32C of the 256 bytes: %Lu (high bit set: %b)" (Sm.crc32c binary)
      (Int64.logand (Sm.crc32c binary) 0x80000000L <> 0L);
    (* The server checks the checksum it is sent. *)
    let* r =
      attempt (fun () ->
          let name = Sm.secret_name ~project id in
          R.run_op
            (V1.Projects.Secrets.add_version ~parent:name
               ~body:
                 (V1.Add_secret_version_request.make
                    ~payload:
                      (V1.Secret_payload.make ~data:"abc"
                         ~data_crc32c:(Int64.logxor (Sm.crc32c "abc") 1L)
                         ())
                    ())
               ()))
    in
    pr "a version with a wrong CRC32C: %s" (describe r);
    check "refused" (r |> Result.is_error);
    let* d = R.get ~project ~version:"1" c id in
    check "get version 1" (d = "gcloud-ocaml-check value 1");
    let* o = R.get_opt ~project c (id ^ "-none") in
    let* o' = R.get_opt ~project ~version:"99" c id in
    check "get_opt: no secret, no version" (o = None && o' = None);
    let* v = R.disable_version ~project c id "1" in
    check "disabled" (v.state = DISABLED);
    let* r = attempt (fun () -> R.get ~project ~version:"1" c id) in
    pr "access a disabled version: %s" (describe r);
    let* v = R.enable_version ~project c id "1" in
    check "enabled" (v.state = ENABLED);
    let* v = R.destroy_version ~project c id "1" in
    pr "destroyed: %s, destroy time %b" (state v) (v.destroy_time <> None);
    let* r = attempt (fun () -> R.get ~project ~version:"1" c id) in
    pr "access a destroyed version: %s" (describe r);
    let* r = attempt (fun () -> R.enable_version ~project c id "1") in
    pr "enable a destroyed version: %s" (describe r);
    let* v = R.get_version ~project ~version:"1" c id in
    check "get_version 1: DESTROYED" (v.state = DESTROYED);
    let* n =
      R.fold_versions ~project ~page_size:1 c id (fun n _ -> R.return (n + 1)) 0
    in
    check "fold_versions, pages of 1: 2" (n = 2);
    let* n =
      R.fold_versions ~project ~filter:"state:ENABLED" c id
        (fun n _ -> R.return (n + 1))
        0
    in
    check "fold_versions state:ENABLED: 1" (n = 1);
    let* l = R.secret_names ~project ~filter:("name:" ^ id) () in
    check "listed by the stream"
      (match l with
      | [ n ] -> String.ends_with ~suffix:("/secrets/" ^ id) n
      | _ -> false);
    let* () = R.delete ~project c id in
    let* r = attempt (fun () -> R.get ~project c id) in
    check "deleted" (describe r = "NOT_FOUND");
    R.return ()

  let regional () =
    pr "== regional secret %s in %s" id location;
    let* s = R.create ~project ~location c id in
    check "created, no replication" (s.replication = None);
    pr "name %s" s.name;
    let* v =
      R.add_version ~project ~location c id "gcloud-ocaml-check regional"
    in
    pr "version %s" v.name;
    let* p = R.access c (Sm.secret_name ~location ~project id) in
    check "access by full name, CRC32C given and equal"
      (p.data = "gcloud-ocaml-check regional"
      && p.crc32c = Some (Sm.crc32c p.data));
    let* l = R.secret_names ~location ~project ~filter:("name:" ^ id) () in
    check "listed in the location" (List.length l = 1);
    let* r =
      attempt (fun () ->
          R.run_op
            (V1.Projects.Locations.Secrets.get
               ~name:(Sm.secret_name ~location ~project id)
               ()))
    in
    pr "the generated get (to the regional endpoint by name): %s" (describe r);
    check "the generated get" (Result.is_ok r);
    let* () = R.delete ~project ~location c id in
    let* b = R.exists ~project ~location c id in
    check "deleted" (not b);
    R.return ()

  let cleanup () =
    let del ?location () =
      let* r = attempt (fun () -> R.delete ~project ?location c id) in
      (match r with
      | Ok () ->
          pr "cleanup: deleted %s %s" id (Option.value ~default:"" location)
      | Error e when Sm.is_not_found e -> ()
      | Error e ->
          incr failures;
          pr "NOT DELETED %s: %s" id (Printexc.to_string e));
      R.return ()
    in
    let* () = del () in
    del ~location ()

  let leftovers () =
    let* g = R.secret_names ~project ~filter:"name:gcloud-ocaml-check-" () in
    let* r =
      R.secret_names ~location ~project ~filter:"name:gcloud-ocaml-check-" ()
    in
    pr "secrets named gcloud-ocaml-check-* left: %d global, %d in %s%s"
      (List.length g) (List.length r) location
      (match g @ r with [] -> "" | l -> ": " ^ String.concat " " l);
    if List.exists (fun n -> String.ends_with ~suffix:id n) (g @ r) then
      incr failures;
    R.return ()

  let main () =
    let* r =
      attempt (fun () ->
          let* () = global () in
          regional ())
    in
    (match r with
    | Ok () -> ()
    | Error e ->
        incr failures;
        pr "FAILED with %s" (Printexc.to_string e));
    let* () = cleanup () in
    let* () = leftovers () in
    pr "%s: %d failures, %.1f s" R.name !failures (R.now () -. t0);
    R.return (if !failures = 0 then 0 else 1)
end
