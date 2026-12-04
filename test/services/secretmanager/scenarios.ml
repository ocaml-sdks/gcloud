(* Every operation of Gcloud_secretmanager against Fake_secretmanager,
   written once for every runner; the output is the same for each. *)

module G = Gcloud_runtime
module Sm = Gcloud_secretmanager
module V1 = Gcloud_secretmanager_v1

module type RUNNER = sig
  include Sm.S

  val client : base_url:string -> client
  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  val secret_names : client -> string list io
  (** Through the instance's stream. *)

  val version_names : client -> string -> string list io
end

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind
  let pr fmt = Printf.printf (fmt ^^ "\n%!")

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (fun e -> R.return (Error e))

  let describe = function
    | Ok _ -> "ok"
    | Error e when Sm.is_not_found e -> "NOT_FOUND"
    | Error e when Sm.is_already_exists e -> "ALREADY_EXISTS"
    | Error e when Sm.is_failed_precondition e -> "FAILED_PRECONDITION"
    | Error (G.Error e) when Gcloud_media.checksum_mismatch e ->
        "checksum mismatch"
    | Error (Invalid_argument m) -> "Invalid_argument: " ^ m
    | Error e -> Printexc.to_string e

  let state (v : V1.Secret_version.t) =
    V1.Secret_version_state.to_string v.state

  let main server =
    let fake = Fake_secretmanager.create () in
    Fake_api.set_handler server (Fake_secretmanager.handle fake);
    let c = R.client ~base_url:(Fake_api.base_url server) in
    let project = "p" in
    pr "== names";
    pr "%s" (Sm.secret_name ~project "s");
    pr "%s" (Sm.secret_name ~location:"europe-west1" ~project "s");
    pr "%s" (Sm.secret_name ~project "projects/q/secrets/t");
    pr "%s" (Sm.version_name "projects/p/secrets/s" "3");
    (* Where the runners send them (Gcloud_runtime.Endpoint.resolve). *)
    let where name =
      Option.value ~default:"-"
        (Gcloud_runtime.Endpoint.resolve
           (V1.Projects.Locations.Secrets.get ~name ()))
          .base_url
    in
    pr "regional: %s" (where "projects/p/locations/europe-west1/secrets/s");
    pr "global: %s" (where "projects/p/secrets/s");
    pr "crc32c of \"hello\": %Lu, of 0xff bytes: %Lu" (Sm.crc32c "hello")
      (Sm.crc32c (String.make 32 '\xff'));
    pr "== no project";
    let* r = attempt (fun () -> R.get c "s") in
    pr "get without project: %s" (describe r);
    pr "== secrets";
    let* s =
      R.create ~project
        ~labels:[ ("env", "test") ]
        ~ttl:(Ptime.Span.of_int_s 3600) c "s1"
    in
    pr "created %s, labels %d, automatic %b, ttl %s" s.name
      (G.String_map.cardinal s.labels)
      (match s.replication with
      | Some { replication = Some (Automatic _) } -> true
      | _ -> false)
      (match s.expiration with
      | Some (Ttl d) -> G.duration_to_string d
      | Some (Expire_time _) | None -> "-");
    let* s =
      R.create ~project
        ~replication:(User_managed [ "europe-west1"; "us-east1" ])
        c "projects/p/secrets/s2"
    in
    pr "created %s, replicas %d" s.name
      (match s.replication with
      | Some { replication = Some (User_managed u) } -> List.length u.replicas
      | _ -> 0);
    let* s = R.create ~project ~location:"europe-west1" c "s3" in
    pr "created %s, replication %b" s.name (s.replication <> None);
    let* r = attempt (fun () -> R.create ~project c "s1") in
    pr "again: %s" (describe r);
    let* r =
      attempt (fun () ->
          R.create ~project ~location:"l" ~replication:Automatic c "s9")
    in
    pr "regional with replication: %s" (describe r);
    let* r =
      attempt (fun () ->
          R.create ~project ~ttl:(Ptime.Span.of_int_s 60)
            ~expire_time:Ptime.epoch c "s4")
    in
    pr "ttl and expire_time: %s" (describe r);
    let* s =
      R.create ~project ~expire_time:(Ptime.of_float_s 2e9 |> Option.get) c "s5"
    in
    pr "created %s, expire_time %s" s.name
      (match s.expiration with
      | Some (Expire_time t) -> G.date_time_to_string t
      | Some (Ttl _) | None -> "-");
    let* () = R.delete ~project c "s5" in
    let* b = R.exists ~project c "s1" in
    let* b' = R.exists ~project c "nope" in
    pr "exists s1 %b, nope %b" b b';
    let* s = R.get_secret ~project c "s1" in
    pr "get_secret %s" s.name;
    let* s = R.update_labels ~project c "s1" [ ("a", "1"); ("b", "2") ] in
    pr "labels: %s"
      (String.concat ","
         (List.map (fun (k, v) -> k ^ "=" ^ v) (G.String_map.bindings s.labels)));
    let* n = R.fold_secrets ~project c (fun n _ -> R.return (n + 1)) 0 in
    pr "fold_secrets: %d" n;
    let* l = R.secret_names c in
    pr "stream: %s" (String.concat " " l);
    pr "== versions";
    let* v = R.add_version ~project c "s1" "first" in
    pr "added %s %s" v.name (state v);
    let binary = String.init 256 Char.chr in
    let* v = R.add_version ~project c "s1" binary in
    pr "added %s %s" v.name (state v);
    let* p = R.access ~project c "s1" in
    pr "latest: %s, %d bytes, equal %b, crc %s" p.name (String.length p.data)
      (p.data = binary)
      (match p.crc32c with Some c -> Int64.to_string c | None -> "-");
    let* d = R.get ~project ~version:"1" c "s1" in
    pr "get version 1: %s" d;
    let* o = R.get_opt ~project c "nope" in
    let* o' = R.get_opt ~project ~version:"9" c "s1" in
    pr "get_opt nope: %b, version 9: %b" (o = None) (o' = None);
    Fake_secretmanager.(fake.corrupt <- true);
    let* r = attempt (fun () -> R.get ~project c "s1") in
    pr "corrupted: %s" (describe r);
    Fake_secretmanager.(fake.corrupt <- false);
    let* v = R.disable_version ~project c "s1" "1" in
    pr "disabled: %s" (state v);
    let* r = attempt (fun () -> R.get ~project ~version:"1" c "s1") in
    pr "access disabled: %s" (describe r);
    let* r = attempt (fun () -> R.get_opt ~project ~version:"1" c "s1") in
    pr "get_opt disabled: %s" (describe r);
    let* v = R.enable_version ~project c "s1" "1" in
    pr "enabled: %s" (state v);
    let* v = R.destroy_version ~project c "s1" "1" in
    pr "destroyed: %s" (state v);
    let* v = R.get_version ~project ~version:"1" c "s1" in
    pr "get_version 1: %s" (state v);
    (* Review 2, nit: a destroy whose answer is lost is retried; the retry
       finds the version destroyed (FAILED_PRECONDITION). *)
    let* _ = R.add_version ~project c "s1" "to destroy" in
    Fake_secretmanager.(fake.lose <- Some "destroy");
    let* r = attempt (fun () -> R.destroy_version ~project c "s1" "latest") in
    pr "destroyed, the answer lost: %s"
      (match r with Ok v -> state v | Error _ as r -> describe r);
    let* r = attempt (fun () -> R.destroy_version ~project c "s1" "1") in
    pr "destroying a destroyed version: %s"
      (match r with Ok v -> state v | Error _ as r -> describe r);
    let* v = R.get_version ~project c "s1" in
    pr "get_version latest: %s" v.name;
    let* n = R.fold_versions ~project c "s1" (fun n _ -> R.return (n + 1)) 0 in
    pr "fold_versions: %d" n;
    let* l = R.version_names c "projects/p/secrets/s1" in
    pr "stream: %s" (String.concat " " l);
    pr "== delete";
    let* () = R.delete ~project c "s1" in
    let* () = R.delete ~project c "s2" in
    let* () = R.delete ~project ~location:"europe-west1" c "s3" in
    let* r = attempt (fun () -> R.delete ~project c "s1") in
    pr "again: %s" (describe r);
    let* l = R.secret_names c in
    pr "left: %d" (List.length l);
    pr "requests: %d" (List.length (Fake_api.requests server));
    R.return ()
end
