(* Live check of the generated Compute Engine API (gcloud_compute_v1, the
   methods test/apis/compute generates: gen/methods/compute.v1), once for
   every runner, in the project GCLOUD_CHECK_PROJECT, zone
   GCLOUD_CHECK_COMPUTE_ZONE (default europe-west1-b):

   - read only: zones.list by pages (all, fold_pages, the runner's
     iterator), zones.get, regions.get (quotas: doubles),
     machineTypes.get, an aggregated list (machineTypes, filtered) by small
     pages: what pages of a map give;
   - API versions: the version the generated operations send
     (x-goog-api-version, the methods' apiVersion), that aggregated list
     with and without returnPartialSuccess, with other versions
     (2026-09-01, 2026-11-01, the legacy v1, none), and a method of the
     dated version only, also through a client whose headers choose v1;
     each operation's version and its polls';
   - responses decoded with the generated codecs and encoded back,
     compared with the raw JSON (members the schema lacks, values written
     otherwise: int64 as strings, enums);
   - Compute's own operations (not google.longrunning: Operation polled at
     its selfLink, with the blocking POST .../wait): a custom-mode VPC
     network (a global operation), a 10 GB pd-standard disk (zonal), and an
     e2-micro instance without external IP nor service account (zonal; a
     cent or so; GCLOUD_CHECK_COMPUTE_INSTANCE=no skips it), each created,
     read and deleted, every operation waited for with the runner's
     Operation.wait; the requests a wait makes are printed; labels set on
     the disk with fingerprints (bytes) sent back as decoded;
   - errors: 404 (a missing instance), 409 (a network that exists), 400
     (an invalid name), what deleting an attached disk gives, a firewall
     rule on a deleted network, and an n2-standard-48 beyond the
     project's CPU quota (only where CPUS_ALL_REGIONS is below 48:
     nothing created; skipped with the instance).

   Every resource is named gcloud-ocaml-check-RUNNER-RANDOM-* and deleted
   at the end, also on failure (each deletion registered before its
   insert, a 404 counting as deleted); then the project's networks,
   firewalls, disks and instances named gcloud-ocaml-check-* are listed.
   The project id is printed as PROJECT. *)

module C = Gcloud_compute_v1
module G = Gcloud_runtime

module type RUNNER = sig
  type 'a io

  val name : string
  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val fail : exn -> 'a io
  val run : 'a G.op -> 'a io

  val run_v1 : 'a G.op -> 'a io
  (** Through a client of the same credentials made with
      [~headers:[ ("x-goog-api-version", "v1") ]]. *)

  val all : ('r, 'i) G.Page.t G.op -> 'i list io

  val fold_pages :
    ('a -> ('r, 'i) G.Page.t -> 'a io) -> 'a -> ('r, 'i) G.Page.t G.op -> 'a io

  val first_items : int -> ('r, 'i) G.Page.t G.op -> 'i list io
  (** Through the runner's iterator. *)

  val wait : 'a G.Operation.t -> 'a io
  val now : unit -> float

  val events : unit -> Openapi_runner.Log.event list
  (** The client's log since the last call, oldest first. *)
end

let project () =
  match Sys.getenv_opt "GCLOUD_CHECK_PROJECT" with
  | Some p when p <> "" -> p
  | _ ->
      prerr_endline
        "Set GCLOUD_CHECK_PROJECT to the project to create and delete \
         resources in.";
      exit 2

let zone =
  match Sys.getenv_opt "GCLOUD_CHECK_COMPUTE_ZONE" with
  | Some z when z <> "" -> z
  | _ -> "europe-west1-b"

let region = String.sub zone 0 (String.rindex zone '-')
let with_instance = Sys.getenv_opt "GCLOUD_CHECK_COMPUTE_INSTANCE" <> Some "no"

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind
  let project = project ()
  let () = Random.self_init ()

  let prefix =
    Printf.sprintf "gcloud-ocaml-check-%s-%08x" R.name
      (Random.bits () land 0xffffffff)

  let pr fmt = Printf.printf (fmt ^^ "\n%!")

  (* The project id as PROJECT, and selfLinks' hosts dropped. *)
  let scrub s =
    let replace ~sub ~by s =
      let n = String.length sub in
      let b = Buffer.create (String.length s) in
      let rec go i =
        if i > String.length s - n then
          Buffer.add_string b (String.sub s i (String.length s - i))
        else if String.sub s i n = sub then (
          Buffer.add_string b by;
          go (i + n))
        else (
          Buffer.add_char b s.[i];
          go (i + 1))
      in
      if n = 0 then s
      else (
        go 0;
        Buffer.contents b)
    in
    s
    |> replace ~sub:project ~by:"PROJECT"
    |> replace ~sub:"https://www.googleapis.com" ~by:""
    |> replace ~sub:"https://compute.googleapis.com" ~by:""

  let rec iter f = function
    | [] -> R.return ()
    | x :: l -> R.bind (f x) (fun () -> iter f l)

  let failures = ref 0

  let check what ok =
    if not ok then incr failures;
    pr "%s: %s" what (if ok then "ok" else "MISMATCH")

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (function G.Error e -> R.return (Error e) | e -> R.fail e)

  let show_error e = scrub (Format.asprintf "%a" G.pp_error e)
  let opt f = function Some x -> f x | None -> "-"
  let str = opt Fun.id

  (* Deletions to run at the end, last registered first. *)
  let cleanups = ref []
  let on_cleanup what f = cleanups := (what, f) :: !cleanups
  let cleaned what = cleanups := List.filter (fun (w, _) -> w <> what) !cleanups
  let is_not_found = function G.Api { code = 404; _ } -> true | _ -> false

  let cleanup () =
    let l = !cleanups in
    cleanups := [];
    iter
      (fun (what, f) ->
        let* r = attempt f in
        (match r with
        | Ok () -> pr "deleted %s" what
        | Error e when is_not_found e -> pr "%s: gone already (404)" what
        | Error e ->
            incr failures;
            pr "NOT DELETED %s: %s" what (show_error e));
        R.return ())
      l

  (* The requests made since the last call: method, path, status, time. *)
  let requests () =
    List.filter_map
      (function
        | Openapi_runner.Log.Response { meth; url; status; duration; _ } ->
            let path =
              match String.index_opt url '?' with
              | Some i -> String.sub url 0 i
              | None -> url
            in
            Some
              (Printf.sprintf "%s %s %d %.1fs" meth (scrub path) status duration)
        | Retry { meth; url; attempt; delay; _ } ->
            Some
              (Printf.sprintf "%s %s: attempt %d failed, again in %.1fs" meth
                 (scrub url) attempt delay)
        | _ -> None)
      (R.events ())

  let show_requests () = List.iter (pr "    %s") (requests ())

  let standard_alphabet =
    String.map (function '-' -> '+' | '_' -> '/' | c -> c)

  let other_alphabet = ": the same bytes, in the standard alphabet"

  (* The generated types against real responses: the raw JSON, decoded
     with the codec and encoded back; what differs is printed. *)
  let rec diff path (a : Jsont.json) (b : Jsont.json) acc =
    match (a, b) with
    | Object (ma, _), Object (mb, _) ->
        List.fold_left
          (fun acc ((n, _), va) ->
            let p = path ^ "." ^ n in
            match List.find_opt (fun ((n', _), _) -> n' = n) mb with
            | Some (_, vb) -> diff p va vb acc
            | None -> (p ^ ": not in the schema") :: acc)
          acc ma
    | Array (la, _), Array (lb, _) when List.length la = List.length lb ->
        List.fold_left2 (fun acc x y -> diff (path ^ "[]") x y acc) acc la lb
    | String (x, _), String (y, _) when x = y -> acc
    | String (x, _), String (y, _) when standard_alphabet x = y ->
        (* Compute writes bytes (fingerprints) in the URL-safe alphabet;
           the codec reads either and writes the standard one. *)
        (path ^ other_alphabet) :: acc
    | Number (x, _), Number (y, _) when x = y -> acc
    | Bool (x, _), Bool (y, _) when x = y -> acc
    | Null _, Null _ -> acc
    | _ ->
        let show = function
          | Jsont.Object _ -> "an object"
          | Array _ -> "an array"
          | String (s, _) -> Printf.sprintf "%S" s
          | Number (x, _) -> Printf.sprintf "%.17g" x
          | Bool (b, _) -> string_of_bool b
          | Null _ -> "null"
        in
        Printf.sprintf "%s: %s read back as %s" path (show a) (show b) :: acc

  let shape_of what codec raw =
    match Jsont.Json.decode codec raw with
    | Error e ->
        incr failures;
        pr "shape of %s: does not decode: %s" what e
    | Ok v -> (
        match Jsont.Json.encode codec v with
        | Error e ->
            incr failures;
            pr "shape of %s: does not encode: %s" what e
        | Ok back -> (
            let notes, l =
              List.partition
                (String.ends_with ~suffix:other_alphabet)
                (List.sort_uniq compare (diff "" raw back []))
            in
            List.iter (fun d -> pr "shape of %s: %s" what d) notes;
            match l with
            | [] -> pr "shape of %s: as generated" what
            | l ->
                incr failures;
                List.iter (fun d -> pr "shape of %s: %s" what d) l))

  (* With GCLOUD_CHECK_DUMP=DIR, raw responses are written there
     (RUNNER-N-WHAT.json, the project id as PROJECT), to compare the shapes
     of two runs. *)
  let dumped = ref 0

  let dump what (raw : Jsont.json) =
    match Sys.getenv_opt "GCLOUD_CHECK_DUMP" with
    | Some dir when dir <> "" ->
        incr dumped;
        let safe =
          String.map
            (fun c ->
              match c with
              | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '-' | '.' -> c
              | _ -> '_')
            what
        in
        let f =
          Filename.concat dir
            (Printf.sprintf "%s-%02d-%s.json" R.name !dumped safe)
        in
        Out_channel.with_open_bin f (fun oc ->
            output_string oc
              (scrub
                 (Result.get_ok (Jsont_bytesrw.encode_string Jsont.json raw))))
    | _ -> ()

  (* The API version an operation is sent with (its x-goog-api-version). *)
  let version_of (op : _ G.op) =
    match
      List.find_opt
        (fun (k, _) -> String.lowercase_ascii k = "x-goog-api-version")
        op.headers
    with
    | Some (_, v) -> v
    | None -> "none"

  (* A response, raw and decoded; its shape printed. *)
  let fetch what (op : 'a G.op) : 'a R.io =
    match op.response with
    | G.Json codec -> (
        let* raw = R.run { op with response = G.Json Jsont.json } in
        dump what raw;
        shape_of what codec raw;
        match Jsont.Json.decode codec raw with
        | Ok v -> R.return v
        | Error e -> R.fail (Failure e))
    | _ -> R.run op

  let expect_error what ~code f =
    let* r = attempt f in
    (match r with
    | Ok _ ->
        incr failures;
        pr "%s: no error?!" what
    | Error e -> (
        pr "%s: %s" what (show_error e);
        match e with
        | G.Api a ->
            pr "    code %d, status %s, errors[] %s, details [%s]" a.code
              (str a.status)
              (String.concat ", "
                 (List.map
                    (fun (i : G.error_item) ->
                      Printf.sprintf "%s/%s" (str i.domain) (str i.reason))
                    a.errors))
              (String.concat "; "
                 (List.map
                    (function
                      | G.Details.Error_info i ->
                          Printf.sprintf "ErrorInfo %s %s" i.reason i.domain
                      | Bad_request l ->
                          Printf.sprintf "BadRequest (%d)" (List.length l)
                      | Localized_message _ -> "LocalizedMessage"
                      | Help _ -> "Help"
                      | _ -> "other")
                    (G.Details.of_error a)));
            check (Printf.sprintf "%s: HTTP %d" what code) (a.code = code)
        | _ -> check (what ^ ": an API error") false));
    R.return ()

  let base s =
    match String.rindex_opt s '/' with
    | Some i -> String.sub s (i + 1) (String.length s - i - 1)
    | None -> s

  let member n : Jsont.json -> string option = function
    | Object (ms, _) -> (
        match List.find_opt (fun ((m, _), _) -> m = n) ms with
        | Some (_, String (s, _)) -> Some s
        | _ -> None)
    | _ -> None

  (* An operation as last seen, through the generated type. *)
  let op_line (op : _ G.Operation.t) =
    match Jsont.Json.decode C.Operation.jsont (G.Operation.raw op) with
    | Error e -> "undecodable: " ^ e
    | Ok (o : C.Operation.t) ->
        Printf.sprintf "%s %s, status %s, progress %s, target %s"
          (str o.operation_type) (str o.name)
          (opt C.Operation_status.to_string o.status)
          (opt string_of_int o.progress)
          (opt (fun s -> scrub (base s)) o.target_link)

  (* Runs an operation's request and waits for it, printing each step. *)
  let run_wait what op =
    ignore (R.events ());
    let t0 = R.now () in
    let* o = R.run op in
    dump (what ^ " (operation)") (G.Operation.raw o);
    pr "%s: %s" what (op_line o);
    pr "  sent with version %s, polled with version %s" (version_of op)
      (match G.Operation.get o with
      | get -> version_of get
      | exception Invalid_argument _ -> "(no poll)");
    pr "  kind %s, scope %s"
      (str (member "kind" (G.Operation.raw o)))
      (scrub (Filename.dirname (str (member "selfLink" (G.Operation.raw o)))));
    let* (r : C.Operation.t) = R.wait o in
    pr "  waited: %.1fs, status %s, error %s, http status %s"
      (R.now () -. t0)
      (opt C.Operation_status.to_string r.status)
      (match r.error with None -> "none" | Some _ -> "SOME")
      (opt string_of_int r.http_error_status_code);
    show_requests ();
    shape_of (what ^ "'s operation") C.Operation.jsont
      (Jsont.Json.encode C.Operation.jsont r |> Result.get_ok);
    R.return r

  let delete_wait what op =
    let* _ = run_wait what op in
    R.return ()

  (* Read only. *)
  let read_only () =
    let* sizes =
      R.fold_pages
        (fun acc (p : _ G.Page.t) -> R.return (List.length p.items :: acc))
        []
        (C.Zones.list ~project ~max_results:20 ())
    in
    let sizes = List.rev sizes in
    let* all = R.all (C.Zones.list ~project ()) in
    let* first = R.first_items 25 (C.Zones.list ~project ~max_results:20 ()) in
    pr "zones.list: %d zones; pages of 20: %d (%s); the iterator's first 25: %d"
      (List.length all) (List.length sizes)
      (String.concat "+" (List.map string_of_int sizes))
      (List.length first);
    check "zones: the pages hold what all gives"
      (List.fold_left ( + ) 0 sizes = List.length all && List.length sizes > 1);
    check "zones: the iterator crosses a page" (List.length first = 25);
    check
      ("zones: " ^ zone ^ " listed")
      (List.exists (fun (z : C.Zone.t) -> z.name = Some zone) all);
    let* _ =
      fetch "zones.list (a page of 3)" (C.Zones.list ~project ~max_results:3 ())
    in
    let* (z : C.Zone.t) = fetch "zones.get" (C.Zones.get ~project ~zone ()) in
    pr "zone %s: status %s, id %s, region %s, %d CPU platforms" (str z.name)
      (opt C.Zone_status.to_string z.status)
      (opt Int64.to_string z.id) (opt base z.region)
      (List.length (Option.value ~default:[] z.available_cpu_platforms));
    let* (r : C.Region.t) =
      fetch "regions.get" (C.Regions.get ~project ~region ())
    in
    let quotas = Option.value ~default:[] r.quotas in
    let non_integral =
      List.filter
        (fun (q : C.Quota.t) ->
          match (q.limit, q.usage) with
          | Some l, Some u ->
              Float.of_int (Float.to_int l) <> l
              || Float.of_int (Float.to_int u) <> u
          | _ -> false)
        quotas
    in
    pr "region %s: status %s, %d zones, %d quotas (doubles; %d not integral)"
      (str r.name)
      (opt C.Region_status.to_string r.status)
      (List.length (Option.value ~default:[] r.zones))
      (List.length quotas) (List.length non_integral);
    List.iter
      (fun (q : C.Quota.t) ->
        match q.metric with
        | Some (C.Quota_metric.CPUS | DISKS_TOTAL_GB | INSTANCES) ->
            pr "  quota %s: usage %s of %s"
              (opt C.Quota_metric.to_string q.metric)
              (opt (Printf.sprintf "%g") q.usage)
              (opt (Printf.sprintf "%g") q.limit)
        | _ -> ())
      quotas;
    let unknown =
      List.filter_map
        (fun (q : C.Quota.t) ->
          match q.metric with
          | Some (C.Quota_metric.Other s) -> Some s
          | _ -> None)
        quotas
    in
    pr "  quota metrics unknown to the generated enum: %d%s"
      (List.length unknown)
      (if unknown = [] then "" else " (" ^ String.concat ", " unknown ^ ")");
    let* (m : C.Machine_type.t) =
      fetch "machineTypes.get"
        (C.Machine_types.get ~project ~zone ~machine_type:"e2-micro" ())
    in
    pr "machine type %s: %s CPUs, %s MB, shared %s, id %s, max disks %s (%s GB)"
      (str m.name)
      (opt string_of_int m.guest_cpus)
      (opt string_of_int m.memory_mb)
      (opt string_of_bool m.is_shared_cpu)
      (opt Int64.to_string m.id)
      (opt string_of_int m.maximum_persistent_disks)
      (opt Int64.to_string m.maximum_persistent_disks_size_gb);
    check "e2-micro: 2 shared vCPUs, 1024 MB"
      (m.guest_cpus = Some 2 && m.memory_mb = Some 1024
      && m.is_shared_cpu = Some true);
    (* An aggregated list: items are a map, scope -> scoped list; a page is
       the map's bindings. By small pages, what do they hold? *)
    let filter = "name = e2-micro" in
    let* one =
      R.run
        (C.Machine_types.aggregated_list ~project ~filter ~max_results:500 ())
    in
    let count_types bindings =
      List.fold_left
        (fun n (_, (s : C.Machine_types_scoped_list.t)) ->
          n + List.length (Option.value ~default:[] s.machine_types))
        0 bindings
    in
    let warned bindings =
      List.length
        (List.filter
           (fun (_, (s : C.Machine_types_scoped_list.t)) ->
             s.machine_types = None && s.warning <> None)
           bindings)
    in
    pr
      "machineTypes.aggregatedList (%s), one page of 500: %d scopes (%d with a \
       warning only), %d machine types, next page %s"
      filter (List.length one.items) (warned one.items) (count_types one.items)
      (str one.next_page_token);
    let* pages =
      R.fold_pages
        (fun acc (p : _ G.Page.t) -> R.return (p.items :: acc))
        []
        (C.Machine_types.aggregated_list ~project ~filter ~max_results:10 ())
    in
    let pages = List.rev pages in
    let bindings = List.concat pages in
    let scopes = List.sort_uniq compare (List.map fst bindings) in
    pr
      "  by pages of 10: %d pages, %d bindings, %d distinct scopes, %d machine \
       types; bindings per page %s; machine types per page %s"
      (List.length pages) (List.length bindings) (List.length scopes)
      (count_types bindings)
      (String.concat "+"
         (List.map (fun p -> string_of_int (List.length p)) pages))
      (String.concat "+"
         (List.map (fun p -> string_of_int (count_types p)) pages));
    check "aggregated pages: the machine types of the single page"
      (count_types bindings = count_types one.items);
    let* all_b =
      R.all
        (C.Machine_types.aggregated_list ~project ~filter ~max_results:10 ())
    in
    check "aggregated: all gives the bindings of the pages"
      (List.length all_b = List.length bindings);
    let* _ =
      fetch "machineTypes.aggregatedList (a page of 2)"
        (C.Machine_types.aggregated_list ~project ~filter ~max_results:2 ())
    in
    R.return ()

  (* API versions (dev/notes/compute.md, "API versions"): the committed
     Discovery document is Compute's dated version 2026-11-01 (its methods'
     apiVersion), which has no returnPartialSuccess; the generated
     operations send it as x-goog-api-version (without it, Compute answers
     as its legacy v1, which has the parameter). An aggregated list with
     and without the parameter, with other versions (by with_headers, which
     replaces the generated one, in any case) and with none; a misspelt
     parameter, a value not a boolean and an unknown version as controls;
     a method of the dated version only; a filter (zones), with the
     version and with v1. Read only. Checked: the version the generated
     operations send, the dated method known with it, an unknown version
     refused, the filter's zones (the leftovers' filters rely on filters);
     the rest printed. With GCLOUD_CHECK_DUMP, the raw responses are
     kept. *)
  let api_versions () =
    let filter = "name = e2-micro" in
    let agg = C.Machine_types.aggregated_list ~project ~filter () in
    pr "aggregatedList as generated: x-goog-api-version %s" (version_of agg);
    check "the generated operations send x-goog-api-version 2026-11-01"
      (version_of agg = "2026-11-01");
    (* [version]: the header, by [with_headers] ([name]: its spelling);
       [""]: none (the generated one removed). *)
    let variant ?version ?(name = "x-goog-api-version") ?(query = [])
        (op : _ G.op) =
      let op = { op with query = query @ op.query } in
      match version with
      | None -> op
      | Some "" ->
          {
            op with
            headers =
              List.filter
                (fun (k, _) -> String.lowercase_ascii k <> "x-goog-api-version")
                op.headers;
          }
      | Some v -> G.with_headers [ (name, v) ] op
    in
    let keys : Jsont.json -> string list = function
      | Object (ms, _) -> List.map (fun ((n, _), _) -> n) ms
      | _ -> []
    in
    let codec = match agg.response with G.Json c -> c in
    let scopes = ref [] and last_error = ref None in
    let probe what ?version ?name ?query () =
      let op = variant ?version ?name ?query agg in
      let* r =
        attempt (fun () -> R.run { op with response = G.Json Jsont.json })
      in
      (last_error := match r with Error e -> Some e | Ok _ -> None);
      (match r with
      | Error e -> pr "%s: %s" what (show_error e)
      | Ok raw -> (
          dump ("aggregatedList " ^ what) raw;
          match Jsont.Json.decode codec raw with
          | Error e ->
              incr failures;
              pr "%s: does not decode: %s" what e
          | Ok (p : (C.Machine_type_aggregated_list.t, _) G.Page.t) ->
              let s = List.sort compare (List.map fst p.items) in
              scopes := (what, s) :: !scopes;
              pr "%s: %d scopes, members %s, unreachables %s" what
                (List.length s)
                (String.concat " " (keys raw))
                (match p.response.unreachables with
                | None -> "absent"
                | Some l -> Printf.sprintf "[%s]" (String.concat " " l))));
      R.return ()
    in
    let rps = [ ("returnPartialSuccess", "true") ] in
    let* () = probe "aggregatedList, as generated" () in
    let* () = probe "  with returnPartialSuccess=true" ~query:rps () in
    let* () =
      probe "  with returnPartialSucces=true (misspelt)"
        ~query:[ ("returnPartialSucces", "true") ]
        ()
    in
    let* () =
      probe "  with returnPartialSuccess=maybe (not a boolean)"
        ~query:[ ("returnPartialSuccess", "maybe") ]
        ()
    in
    let* () = probe "  version 2026-09-01" ~version:"2026-09-01" () in
    let* () =
      probe "  version 2026-09-01, returnPartialSuccess=true"
        ~version:"2026-09-01" ~query:rps ()
    in
    let* () =
      probe "  version 2026-09-01, returnPartialSuccess=maybe"
        ~version:"2026-09-01"
        ~query:[ ("returnPartialSuccess", "maybe") ]
        ()
    in
    let* () = probe "  version 2026-11-01" ~version:"2026-11-01" () in
    let* () =
      probe "  version 2026-11-01, returnPartialSuccess=true"
        ~version:"2026-11-01" ~query:rps ()
    in
    let* () =
      probe "  version 1999-01-01 (none such)" ~version:"1999-01-01" ()
    in
    check "an unknown version: 400"
      (match !last_error with
      | Some (G.Api { code = 400; _ }) -> true
      | _ -> false);
    let* () = probe "  version v1 (the legacy one)" ~version:"v1" () in
    let* () =
      probe "  version v1, as X-Goog-Api-Version" ~version:"v1"
        ~name:"X-Goog-Api-Version" ()
    in
    let* () =
      probe "  version v1, returnPartialSuccess=true" ~version:"v1" ~query:rps
        ()
    in
    let* () = probe "  no version header" ~version:"" () in
    (match List.rev !scopes with
    | (_, s0) :: rest ->
        check "api versions: the same scopes in every successful answer"
          (List.for_all (fun (_, s) -> s = s0) rest)
    | [] -> check "api versions: the aggregated list as generated" false);
    (* sslPolicies.getIamPolicy is in the dated document only. *)
    let iam ?version what =
      let op =
        variant ?version
          (C.Ssl_policies.get_iam_policy ~project
             ~resource:(prefix ^ "-missing") ())
      in
      let* r =
        attempt (fun () -> R.run { op with response = G.Json Jsont.json })
      in
      match r with
      | Ok raw ->
          pr "%s: answered, members %s" what (String.concat " " (keys raw));
          R.return "answered"
      | Error e ->
          pr "%s: %s" what (show_error e);
          R.return (show_error e)
    in
    let contains s sub =
      let n = String.length sub in
      let rec at i =
        i + n <= String.length s && (String.sub s i n = sub || at (i + 1))
      in
      at 0
    in
    let* r = iam "sslPolicies.getIamPolicy (a missing policy), as generated" in
    check "getIamPolicy as generated: a method of the version sent"
      (not (contains r "api_version"));
    (* The filters of the listings at the end (leftovers) under the
       version sent: the same zones as under v1, some. *)
    let zones ?version () =
      R.all
        (variant ?version
           (C.Zones.list ~project ~filter:("name eq " ^ region ^ "-.*") ()))
    in
    let* dated = zones () in
    let* legacy = zones ~version:"v1" () in
    pr "zones.list (name eq %s-.*): %d zones as generated, %d in v1" region
      (List.length dated) (List.length legacy);
    check "a filter: the same zones, some"
      (dated <> [] && List.length dated = List.length legacy);
    let* _ =
      iam ~version:"2026-11-01"
        "sslPolicies.getIamPolicy (a missing policy), version 2026-11-01"
    in
    let* _ =
      iam ~version:"v1"
        "sslPolicies.getIamPolicy (a missing policy), version v1"
    in
    let* _ =
      iam ~version:"" "sslPolicies.getIamPolicy (a missing policy), no version"
    in
    (* A client header replaces the generated one. *)
    let* r =
      attempt (fun () ->
          R.run_v1
            (C.Ssl_policies.get_iam_policy ~project
               ~resource:(prefix ^ "-missing") ()))
    in
    let legacy, r =
      match r with
      | Ok _ -> (false, "answered")
      | Error e ->
          let m = show_error e in
          (is_not_found e && contains m "not found for api_version: v1", m)
    in
    pr "sslPolicies.getIamPolicy (a missing policy), a client with v1: %s" r;
    check "a client's x-goog-api-version v1: the legacy 404" legacy;
    R.return ()

  let network () =
    let net = prefix ^ "-net" in
    let what = "network " ^ net in
    on_cleanup what (fun () ->
        delete_wait "networks.delete (cleanup)"
          (C.Networks.delete ~project ~network:net ()));
    let body =
      C.Network.make ~name:net ~auto_create_subnetworks:false
        ~description:"gcloud-ocaml live check" ()
    in
    let* _ = run_wait "networks.insert" (C.Networks.insert ~project ~body ()) in
    let* (n : C.Network.t) =
      fetch "networks.get" (C.Networks.get ~project ~network:net ())
    in
    pr
      "network %s: auto subnetworks %s, subnetworks %d, routing %s, mtu %s, id \
       %s"
      (str n.name)
      (opt string_of_bool n.auto_create_subnetworks)
      (List.length (Option.value ~default:[] n.subnetworks))
      (opt
         (fun (r : C.Network_routing_config.t) ->
           opt C.Network_routing_config_routing_mode.to_string r.routing_mode)
         n.routing_config)
      (opt string_of_int n.mtu)
      (if n.id = None then "-" else "(an int64)");
    check "custom mode, no subnetwork"
      (n.auto_create_subnetworks = Some false
      && Option.value ~default:[] n.subnetworks = []);
    let* () =
      expect_error "networks.insert of an existing name" ~code:409 (fun () ->
          R.run (C.Networks.insert ~project ~body ()))
    in
    let* () =
      expect_error "networks.insert of an invalid name" ~code:400 (fun () ->
          R.run
            (C.Networks.insert ~project
               ~body:
                 (C.Network.make ~name:(prefix ^ "-Bad_Name")
                    ~auto_create_subnetworks:false ())
               ()))
    in
    let* () =
      delete_wait "networks.delete" (C.Networks.delete ~project ~network:net ())
    in
    cleaned what;
    let* () =
      expect_error "networks.get after the delete" ~code:404 (fun () ->
          R.run (C.Networks.get ~project ~network:net ()))
    in
    (* A firewall rule on the network just deleted (ICMP from a
       documentation range): refused at once, or by its operation? *)
    let fw = prefix ^ "-fw" in
    let fw_what = "firewall " ^ fw in
    on_cleanup fw_what (fun () ->
        delete_wait "firewalls.delete (cleanup)"
          (C.Firewalls.delete ~project ~firewall:fw ()));
    let body =
      C.Firewall.make ~name:fw ~network:("global/networks/" ^ net)
        ~allowed:[ C.Firewall_allowed_item.make ~ip_protocol:"icmp" () ]
        ~source_ranges:[ "192.0.2.0/24" ] ()
    in
    let* r =
      attempt (fun () ->
          run_wait "firewalls.insert on the deleted network"
            (C.Firewalls.insert ~project ~body ()))
    in
    (match r with
    | Ok _ -> check "firewalls.insert on a deleted network: refused" false
    | Error (G.Operation_failed { error = a; _ } as e) ->
        cleaned fw_what;
        pr "  its operation failed: %s" (show_error e);
        pr "    code %d, errors[] %s, details %d" a.code
          (String.concat ", "
             (List.map
                (fun (i : G.error_item) ->
                  Printf.sprintf "%s (at %s)" (str i.reason) (str i.location))
                a.errors))
          (List.length a.details);
        check "Operation_failed with the operation's HTTP status"
          (a.code = 404 || a.code = 400)
    | Error e ->
        cleaned fw_what;
        pr "  refused at once: %s" (show_error e));
    show_requests ();
    R.return ()

  let disk () =
    let name = prefix ^ "-disk" in
    let what = "disk " ^ name in
    on_cleanup what (fun () ->
        delete_wait "disks.delete (cleanup)"
          (C.Disks.delete ~project ~zone ~disk:name ()));
    let body =
      C.Disk.make ~name ~size_gb:10L
        ~type_:(Printf.sprintf "zones/%s/diskTypes/pd-standard" zone)
        ~labels:(G.String_map.singleton "gcloud-ocaml-check" "1")
        ()
    in
    let* _ = run_wait "disks.insert" (C.Disks.insert ~project ~zone ~body ()) in
    let* (d : C.Disk.t) =
      fetch "disks.get" (C.Disks.get ~project ~zone ~disk:name ())
    in
    pr "disk %s: %s GB, type %s, status %s, physical block %s, labels %s"
      (str d.name)
      (opt Int64.to_string d.size_gb)
      (opt base d.type_)
      (opt C.Disk_status.to_string d.status)
      (opt Int64.to_string d.physical_block_size_bytes)
      (opt
         (fun m ->
           String.concat ","
             (List.map (fun (k, v) -> k ^ "=" ^ v) (G.String_map.bindings m)))
         d.labels);
    check "10 GB pd-standard, READY"
      (d.size_gb = Some 10L
      && Option.map base d.type_ = Some "pd-standard"
      && d.status = Some C.Disk_status.READY);
    (* Fingerprints (format byte): Compute writes them in the URL-safe
       alphabet, the codec sends them back in the standard one. Labels set
       with the fingerprint as decoded, until one written by Compute has a
       '-' or '_' (about a third of them): is it taken? *)
    let rec relabel k =
      let get = C.Disks.get ~project ~zone ~disk:name () in
      let* raw = R.run { get with response = G.Json Jsont.json } in
      let text = Option.value ~default:"" (member "labelFingerprint" raw) in
      let url_safe = String.exists (fun c -> c = '-' || c = '_') text in
      let* (d : C.Disk.t) = R.run get in
      let body =
        C.Zone_set_labels_request.make ?label_fingerprint:d.label_fingerprint
          ~labels:
            G.String_map.(
              empty |> add "gcloud-ocaml-check" "1" |> add "n" (string_of_int k))
          ()
      in
      let sent =
        Option.value ~default:""
          (member "labelFingerprint"
             (Result.get_ok
                (Jsont.Json.encode C.Zone_set_labels_request.jsont body)))
      in
      let* r =
        attempt (fun () ->
            R.bind
              (R.run
                 (C.Disks.set_labels ~project ~zone ~resource:name ~body ()))
              R.wait)
      in
      ignore (R.events ());
      let outcome = match r with Ok _ -> "taken" | Error e -> show_error e in
      pr
        "  setLabels %d: fingerprint %s as sent by Compute, %s as sent back: %s"
        k
        (if url_safe then "with - or _" else "without - or _")
        (if sent = text then "the same" else "otherwise")
        outcome;
      match r with
      | Error _ ->
          check "setLabels with the fingerprint re-encoded" false;
          R.return ()
      | Ok _ when url_safe ->
          check
            "a fingerprint in the URL-safe alphabet, sent back in the standard \
             one: taken"
            true;
          R.return ()
      | Ok _ when k >= 12 ->
          pr "  (no fingerprint with - or _ in 12 tries)";
          R.return ()
      | Ok _ -> relabel (k + 1)
    in
    let* () = relabel 1 in
    let* () =
      delete_wait "disks.delete" (C.Disks.delete ~project ~zone ~disk:name ())
    in
    cleaned what;
    R.return ()

  let instance () =
    let name = prefix ^ "-vm" in
    let what = "instance " ^ name in
    on_cleanup what (fun () ->
        delete_wait "instances.delete (cleanup)"
          (C.Instances.delete ~project ~zone ~instance:name ()));
    let body =
      C.Instance.make ~name
        ~machine_type:(Printf.sprintf "zones/%s/machineTypes/e2-micro" zone)
        ~disks:
          [
            C.Attached_disk.make ~boot:true ~auto_delete:true
              ~initialize_params:
                (C.Attached_disk_initialize_params.make
                   ~source_image:
                     "projects/debian-cloud/global/images/family/debian-12"
                   ~disk_size_gb:10L
                   ~disk_type:
                     (Printf.sprintf "zones/%s/diskTypes/pd-standard" zone)
                   ())
              ();
          ]
        ~network_interfaces:
          [ C.Network_interface.make ~network:"global/networks/default" () ]
        ~labels:(G.String_map.singleton "gcloud-ocaml-check" "1")
        ()
    in
    let* _ =
      run_wait "instances.insert" (C.Instances.insert ~project ~zone ~body ())
    in
    let* (i : C.Instance.t) =
      fetch "instances.get" (C.Instances.get ~project ~zone ~instance:name ())
    in
    let nic =
      match i.network_interfaces with Some (n :: _) -> Some n | _ -> None
    in
    pr
      "instance %s: status %s, machine type %s, %d disks, network %s, internal \
       IP %s, access configs %s, service accounts %d, CPU platform %s"
      (str i.name)
      (opt C.Instance_status.to_string i.status)
      (opt base i.machine_type)
      (List.length (Option.value ~default:[] i.disks))
      (opt (fun (n : C.Network_interface.t) -> opt base n.network) nic)
      (opt
         (fun (n : C.Network_interface.t) ->
           if n.network_ip = None then "-" else "(set)")
         nic)
      (opt
         (fun (n : C.Network_interface.t) ->
           List.length (Option.value ~default:[] n.access_configs)
           |> string_of_int)
         nic)
      (List.length (Option.value ~default:[] i.service_accounts))
      (str i.cpu_platform);
    check "e2-micro, one boot disk, no external IP"
      (Option.map base i.machine_type = Some "e2-micro"
      && List.length (Option.value ~default:[] i.disks) = 1
      &&
      match nic with
      | Some n -> Option.value ~default:[] n.access_configs = []
      | None -> false);
    (* The instance in an aggregated list, under its zone. *)
    let* found =
      R.all (C.Instances.aggregated_list ~project ~filter:("name = " ^ name) ())
    in
    let scopes =
      List.filter_map
        (fun (scope, (s : C.Instances_scoped_list.t)) ->
          match s.instances with
          | Some l
            when List.exists (fun (j : C.Instance.t) -> j.name = Some name) l ->
              Some scope
          | _ -> None)
        found
    in
    pr "instances.aggregatedList (name = it): %d scopes, the instance under %s"
      (List.length found)
      (String.concat ", " scopes);
    check "aggregated: the instance under its zone"
      (scopes = [ "zones/" ^ zone ]);
    (* Its boot disk (named as the instance), attached: a delete refused. *)
    let* () =
      let* r =
        attempt (fun () ->
            run_wait "disks.delete of the attached boot disk"
              (C.Disks.delete ~project ~zone ~disk:name ()))
      in
      (match r with
      | Ok _ -> pr "  deleting the attached boot disk: accepted?!"
      | Error e -> (
          pr "  deleting the attached boot disk: %s" (show_error e);
          match e with
          | G.Operation_failed { error = a; _ } ->
              pr "    (the operation failed: code %d, errors[] %s)" a.code
                (String.concat ", "
                   (List.map (fun (i : G.error_item) -> str i.reason) a.errors))
          | G.Api a -> pr "    (the request failed: code %d)" a.code
          | _ -> ()));
      show_requests ();
      R.return ()
    in
    let* () =
      delete_wait "instances.delete"
        (C.Instances.delete ~project ~zone ~instance:name ())
    in
    cleaned what;
    let* () =
      expect_error "disks.get of the boot disk (auto-delete)" ~code:404
        (fun () -> R.run (C.Disks.get ~project ~zone ~disk:name ()))
    in
    R.return ()

  (* An instance beyond the project's CPU quota: an n2-standard-48 when the
     project's CPUS_ALL_REGIONS is below 48 (32 in a new project), else
     skipped (it would be created). Refused at once, or by its operation,
     with Compute's error shape (error.errors[], httpErrorStatusCode)? *)
  let over_quota limit =
    pr "quota: CPUS_ALL_REGIONS %g, an n2-standard-48 asked" limit;
    let name = prefix ^ "-big" in
    let what = "instance " ^ name in
    on_cleanup what (fun () ->
        delete_wait "instances.delete (cleanup)"
          (C.Instances.delete ~project ~zone ~instance:name ()));
    let body =
      C.Instance.make ~name
        ~machine_type:
          (Printf.sprintf "zones/%s/machineTypes/n2-standard-48" zone)
        ~disks:
          [
            C.Attached_disk.make ~boot:true ~auto_delete:true
              ~initialize_params:
                (C.Attached_disk_initialize_params.make
                   ~source_image:
                     "projects/debian-cloud/global/images/family/debian-12"
                   ~disk_size_gb:10L ())
              ();
          ]
        ~network_interfaces:
          [ C.Network_interface.make ~network:"global/networks/default" () ]
        ()
    in
    let* r =
      attempt (fun () ->
          run_wait "instances.insert beyond the CPU quota"
            (C.Instances.insert ~project ~zone ~body ()))
    in
    (match r with
    | Ok _ -> check "an instance beyond the CPU quota: refused" false
    | Error (G.Operation_failed { error = a; _ } as e) ->
        pr "  its operation failed: %s" (show_error e);
        pr "    code %d, status %s, errors[] %s, details [%s]" a.code
          (str a.status)
          (String.concat ", "
             (List.map
                (fun (i : G.error_item) ->
                  Printf.sprintf "%s (location %s)" (str i.reason)
                    (str i.location))
                a.errors))
          (String.concat "; "
             (List.map
                (function
                  | G.Details.Error_info i ->
                      Printf.sprintf "ErrorInfo %s %s" i.reason i.domain
                  | Quota_failure l ->
                      Printf.sprintf "QuotaFailure (%d)" (List.length l)
                  | Localized_message _ -> "LocalizedMessage"
                  | Help _ -> "Help"
                  | _ -> "other")
                (G.Details.of_error a)));
        check "Operation_failed: a 4xx" (a.code >= 400 && a.code < 500)
    | Error e -> pr "  refused at once: %s" (show_error e));
    show_requests ();
    R.return ()

  let quota () =
    let* (p : C.Project.t) = R.run (C.Projects.get ~project ()) in
    let limit =
      List.find_map
        (fun (q : C.Quota.t) ->
          if q.metric = Some C.Quota_metric.CPUS_ALL_REGIONS then q.limit
          else None)
        (Option.value ~default:[] p.quotas)
    in
    match limit with
    | Some l when l < 48. -> over_quota l
    | l ->
        pr
          "quota: skipped (CPUS_ALL_REGIONS %s: an n2-standard-48 would be \
           created)"
          (opt (Printf.sprintf "%g") l);
        R.return ()

  let errors () =
    expect_error "instances.get of a missing instance" ~code:404 (fun () ->
        R.run
          (C.Instances.get ~project ~zone ~instance:(prefix ^ "-missing") ()))

  (* After the cleanup: what is named gcloud-ocaml-check-*, this run's (a
     failure) and others' (printed). *)
  let leftovers () =
    let filter = "name eq gcloud-ocaml-check-.*" in
    let ours n = String.starts_with ~prefix n in
    let count names =
      (List.length (List.filter ours names), List.length names)
    in
    let* nets = R.all (C.Networks.list ~project ~filter ()) in
    let* fws = R.all (C.Firewalls.list ~project ~filter ()) in
    let* disks = R.all (C.Disks.aggregated_list ~project ~filter ()) in
    let* insts = R.all (C.Instances.aggregated_list ~project ~filter ()) in
    let names f l = List.map (fun x -> Option.value ~default:"" (f x)) l in
    let scoped f l =
      List.concat_map (fun (_, s) -> Option.value ~default:[] (f s)) l
    in
    let n =
      [
        ("networks", count (names (fun (x : C.Network.t) -> x.name) nets));
        ("firewalls", count (names (fun (x : C.Firewall.t) -> x.name) fws));
        ( "disks",
          count
            (names
               (fun (x : C.Disk.t) -> x.name)
               (scoped (fun (s : C.Disks_scoped_list.t) -> s.disks) disks)) );
        ( "instances",
          count
            (names
               (fun (x : C.Instance.t) -> x.name)
               (scoped
                  (fun (s : C.Instances_scoped_list.t) -> s.instances)
                  insts)) );
      ]
    in
    List.iter
      (fun (what, (mine, any)) ->
        if mine > 0 then incr failures;
        pr "left: %s gcloud-ocaml-check-*: %d (this run's: %d)" what any mine)
      n;
    R.return ()

  let main () =
    pr "== %s, resources %s-*, zone %s" R.name prefix zone;
    let part name f =
      let* r =
        R.catch
          (fun () -> R.bind (f ()) (fun () -> R.return None))
          (fun e -> R.return (Some e))
      in
      (match r with
      | None -> ()
      | Some (G.Error e) ->
          incr failures;
          pr "%s FAILED: %s" name (show_error e)
      | Some e ->
          incr failures;
          pr "%s FAILED: %s" name (scrub (Printexc.to_string e)));
      R.return ()
    in
    let* () = part "read only" read_only in
    let* () = part "api versions" api_versions in
    let* () = part "errors" errors in
    let* () = part "network" network in
    let* () = part "disk" disk in
    let* () =
      if with_instance then
        let* () = part "instance" instance in
        part "quota" quota
      else (
        pr "instances: skipped (GCLOUD_CHECK_COMPUTE_INSTANCE=no)";
        R.return ())
    in
    let* () = cleanup () in
    let* () = part "leftovers" leftovers in
    pr "== %s: %d failures" R.name !failures;
    R.return !failures
end
