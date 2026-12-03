(* Merge patches: the generated patch constructors and patch_of, and the
   JSON bodies the PATCH methods send. *)

module P = Gcloud_patchtest_v1
module W = P.Widgets
module M = Gcloud_runtime.String_map

let json j =
  match Jsont_bytesrw.encode_string Jsont.json j with
  | Ok s -> s
  | Error e -> "error: " ^ e

let show what (p : P.Widget.patch) =
  Printf.printf "%s: %s\n" what (json (p :> Jsont.json))

(* The body a method sends, as a runner sends it. *)
let body what op =
  match Openapi_runner.to_http ~base_url:"https://x/" ~auth:(Headers []) op with
  | r ->
      Printf.printf "%s: %s %s %s\n" what r.meth r.url
        (Option.value ~default:"(no body)" r.body)
  | exception Invalid_argument m ->
      Printf.printf "%s: Invalid_argument %s\n" what m

(* The lines of a file from the one starting with [first] to the next one
   starting with [last]. *)
let section f first last =
  let lines =
    String.split_on_char '\n' (In_channel.with_open_bin f In_channel.input_all)
  in
  let rec drop = function
    | [] -> []
    | l :: r as all ->
        if String.starts_with ~prefix:first l then all else drop r
  in
  let rec take = function
    | [] -> []
    | l :: r -> if String.starts_with ~prefix:last l then [ l ] else l :: take r
  in
  List.iter print_endline
    (match drop lines with [] -> [] | l :: r -> l :: take r)

let map l = List.fold_left (fun m (k, v) -> M.add k v m) M.empty l

let time s =
  match Ptime.of_rfc3339 s with Ok (t, _, _) -> t | Error _ -> assert false

let () =
  print_endline "== report";
  print_string (In_channel.with_open_bin "gen.log" In_channel.input_all);
  print_endline "== interfaces";
  section "schemas_widgets.mli" "module Widget : sig" "end";
  section "widgets.mli" "val patch :" "  Schemas_widgets";
  section "widgets.mli" "val patch_masked :" "  Schemas_widgets";
  section "widgets.mli" "val patch_wrapped :" "  Schemas_widgets";
  section "widgets.mli" "val patch_settings :" "  (string";
  section "widgets.mli" "val update :" "  Schemas_widgets";
  section "widgets.mli" "val attach_media :" "  Schemas_widgets"

let () =
  print_endline "== constructors";
  show "nothing" (P.Widget.patch ());
  show "scalars set"
    (P.Widget.patch ~name:(Some "w") ~size:(Some 3)
       ~count:(Some 9007199254740993L) ~ratio:(Some 0.5) ~enabled:(Some false)
       ~expire_time:(Some (time "2026-12-03T10:00:00.5Z"))
       ~ttl:(Some (Ptime.Span.of_int_s 90))
       ~state:(Some P.Widget_state.ACTIVE)
       ~extra:(Some (Jsont.Json.list [ Jsont.Json.number 1. ]))
       ());
  show "scalars removed"
    (P.Widget.patch ~name:None ~size:None ~count:None ~expire_time:None
       ~ttl:None ~state:None ~extra:None ());
  show "an entry removed, one set"
    (P.Widget.patch
       ~labels:(Some (map [ ("env", None); ("team", Some "a") ]))
       ());
  show "a key with a dot removed"
    (P.Widget.patch ~labels:(Some (map [ ("a.b", None) ])) ());
  show "the whole map removed" (P.Widget.patch ~labels:None ());
  show "no entry: nothing changes" (P.Widget.patch ~labels:(Some M.empty) ());
  show "int64 values"
    (P.Widget.patch ~limits:(Some (map [ ("cpu", Some 4L); ("ram", None) ])) ());
  show "objects in a map, sent whole"
    (P.Widget.patch
       ~attrs:
         (Some (map [ ("x", Some (P.Part.make ~weight:2 ())); ("y", None) ]))
       ());
  show "an array replaced"
    (P.Widget.patch
       ~parts:(Some [ P.Part.make ~name:"a" (); P.Part.make ~weight:1 () ])
       ());
  show "an array removed" (P.Widget.patch ~parts:None ());
  show "nested objects patched"
    (P.Widget.patch
       ~config:
         (Some
            (P.Widget_config.patch ~depth:None ~tags:(Some [ "t" ])
               ~inner:(Some (P.Widget_config_inner.patch ~flag:(Some true) ()))
               ()))
       ());
  show "a nested object removed" (P.Widget.patch ~owner:None ());
  show "a nested object set from a record (merged)"
    (P.Widget.patch
       ~owner:(Some (P.Owner.patch_of (P.Owner.make ~email:"e@x" ())))
       ());
  show "a nested object replaced (diffed)"
    (P.Widget.patch
       ~owner:
         (Some
            (P.Owner.patch_of
               ~before:(P.Owner.make ~email:"e@x" ~team:"t" ())
               (P.Owner.make ~email:"f@x" ())))
       ());
  show "recursion"
    (P.Widget.patch
       ~tree:
         (Some
            (P.Node.patch
               ~child:(Some (P.Node.patch ~value:(Some "c") ~child:None ()))
               ~children:(Some [ P.Node.make ~value:"d" () ])
               ()))
       ());
  show "mutual recursion"
    (P.Widget.patch
       ~ping:
         (Some
            (P.Ping.patch
               ~pong:
                 (Some (P.Pong.patch ~ping:(Some (P.Ping.patch ~n:None ())) ()))
               ()))
       ())

let () =
  print_endline "== patch_of";
  let before =
    P.Widget.make ~name:"w" ~id:"1" ~size:3
      ~labels:(map [ ("env", "dev"); ("team", "a"); ("keep", "k") ])
      ~config:
        (P.Widget_config.make ~mode:"m" ~depth:2
           ~inner:
             (P.Widget_config_inner.make ~flag:true
                ~update_time:(Ptime.v (20000, 0L))
                ())
           ())
      ~parts:[ P.Part.make ~name:"a" () ]
      ~owner:(P.Owner.make ~email:"e@x" ())
      ()
  in
  show "unchanged" (P.Widget.patch_of ~before before);
  show "changed"
    (P.Widget.patch_of ~before
       {
         before with
         size = Some 4;
         labels = Some (map [ ("env", "prod"); ("keep", "k") ]);
         config =
           Some
             (P.Widget_config.make ~mode:"m"
                ~inner:(P.Widget_config_inner.make ())
                ());
         parts = Some [ P.Part.make ~name:"a" (); P.Part.make ~name:"b" () ];
         owner = None;
         count = Some 5L;
       });
  (* Review 2, finding 9: read-only members (id, config.inner.updateTime)
     are left out, as patch leaves them out. *)
  show "without before" (P.Widget.patch_of before);
  show "a read-only member changed"
    (P.Widget.patch_of ~before { before with id = Some "2" })

(* The read-only paths patch_of leaves out. A read-only member reached
   through a group of mutually recursive schemas (Ping, Pong) is not among
   them (openapi-gen 75cae67): ping.pong.etag is sent. In api/ no
   read-only member is reached that way. *)
let () =
  print_endline "== patch_read_only";
  let paths l = String.concat " " (List.map (String.concat ".") l) in
  Printf.printf "Widget: [%s]\nPing: [%s]\nPong: [%s]\n"
    (paths P.Widget.patch_read_only)
    (paths P.Ping.patch_read_only)
    (paths P.Pong.patch_read_only);
  let w etag =
    P.Widget.make ~ping:(P.Ping.make ~pong:(P.Pong.make ~etag ~n:1 ()) ()) ()
  in
  show "read-only through mutual recursion"
    (P.Widget.patch_of ~before:(w "a") (w "b"));
  show "read-only, the recursive schema's own"
    (P.Widget.patch
       ~ping:
         (Some
            (P.Ping.patch_of (P.Ping.make ~pong:(P.Pong.make ~etag:"b" ()) ())))
       ());
  Printf.printf "Pong alone: %s\n"
    (json (P.Pong.patch_of (P.Pong.make ~etag:"b" ~n:2 ()) :> Jsont.json))

let () =
  print_endline "== requests";
  let name = "widgets/w" in
  body "patch"
    (W.patch ~name
       ~body:
         (P.Widget.patch
            ~labels:(Some (map [ ("env", None) ]))
            ~owner:None ~size:(Some 1) ())
       ());
  body "patch, and with_nulls"
    (Gcloud_runtime.with_nulls
       [ [ "labels"; "team" ] ]
       (W.patch ~name ~body:(P.Widget.patch ~size:(Some 1) ()) ()));
  body "patch_masked (unchanged)"
    (W.patch_masked ~name ~update_mask:[ "size"; "labels" ]
       ~body:(P.Widget.make ~size:1 ()) ());
  body "patch_wrapped (unchanged)"
    (W.patch_wrapped ~name
       ~body:
         (P.Update_widget_request.make ~widget:(P.Widget.make ~size:1 ())
            ~update_mask:[ "size" ] ())
       ());
  (* Members named patch, self and jsont, in a schema named Patch: the
     generated code's names are not shadowed. *)
  body "patch_notes"
    (W.patch_notes ~name
       ~body:
         (P.Patch.patch ~patch:(Some "p") ~self:(Some "s") ~jsont:(Some "j")
            ~items:(Some [ P.Patch.make ~jsont:"i" () ])
            ~next:(Some (P.Patch.patch ~self:None ()))
            ())
       ());
  body "patch_notes, patch_of"
    (W.patch_notes ~name
       ~body:
         (P.Patch.patch_of
            ~before:(P.Patch.make ~jsont:"a" ~self:"s" ())
            (P.Patch.make ~jsont:"b"
               ~items:[ P.Patch.make ~patch:"x" () ]
               ~next:(P.Patch.make ~patch:"n" ())
               ()))
       ());
  body "update (PUT, unchanged)"
    (W.update ~name ~body:(P.Widget.make ~size:1 ()) ());
  print_endline "== codec";
  Printf.printf "patch_jsont: %s\n"
    (match
       Jsont_bytesrw.encode_string P.Widget.patch_jsont
         (P.Widget.patch ~size:(Some 2) ())
     with
    | Ok s -> s
    | Error e -> e)
