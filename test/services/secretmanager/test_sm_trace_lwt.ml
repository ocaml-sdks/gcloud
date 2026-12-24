(* What reaches stderr with GCLOUD_LOG=trace (the test's action sets it)
   while Secret Manager's access is called, through
   Gcloud_secretmanager_lwt and through the generated operations, global
   and regional, then get_version: access is a secret operation, so its
   bodies, the payload's, must be in no line; get_version's response
   body must be there. The secrets and their versions are made first, out
   of the lines read. *)

module Sm = Gcloud_secretmanager_lwt
module V1 = Gcloud_secretmanager_v1

let ( let* ) = Lwt.bind

(* 21 bytes: its base64, as the JSON carries it, has no padding. *)
let payload = "SECRET-PAYLOAD-MARKER"
let forms = [ payload; Openapi_runtime.base64_encode payload ]

let project = "p"
and location = "europe-west1"

let report ~base err =
  let lines =
    List.filter (( <> ) "") (String.split_on_char '\n' err)
    |> List.filteri (fun i _ -> i < 100)
  in
  let count p = List.length (List.filter p lines) in
  Printf.printf "%d lines on stderr\n" (List.length lines);
  (match
     count (fun l -> List.exists (fun f -> Logs_check.contains l f) forms)
   with
  | 0 -> print_endline "  payload: in no line"
  | n -> Printf.printf "  payload: in %d lines\n" n);
  Printf.printf "  bodies: %d lines\n"
    (count (fun l -> Logs_check.contains l "  body: "));
  List.iter
    (fun l -> Printf.printf "  | %s\n" (Trace_check.normalize ~base l))
    lines

let () =
  let server = Fake_api.start () in
  let fake = Sm_scenarios.Fake_secretmanager.create () in
  Fake_api.set_handler server (Sm_scenarios.Fake_secretmanager.handle fake);
  let base = Fake_api.base_url server in
  let c =
    Gcloud_lwt.Client.make ~base_url:base ~timeout:10. Gcloud_runtime.Anonymous
  in
  let setup () =
    Lwt_main.run
      (let* _ = Sm.create ~project c "s" in
       let* _ = Sm.add_version ~project c "s" payload in
       let* _ = Sm.create ~project ~location c "r" in
       Lwt.map ignore (Sm.add_version ~project ~location c "r" payload))
  in
  (* Out of the lines read: add_version's request carries the payload. *)
  ignore (Trace_check.capture setup);
  let check what data =
    Printf.printf "%s: %s\n" what
      (if data = Some payload then "the payload" else "not the payload")
  in
  let data (r : V1.Access_secret_version_response.t) =
    Option.map (fun (p : V1.Secret_payload.t) -> p.data) r.payload
  in
  let calls () =
    Lwt_main.run
      (let* p = Sm.access ~project c "s" in
       check "Gcloud_secretmanager_lwt.access" (Some p.data);
       let* p = Sm.access ~project ~location c "r" in
       check "Gcloud_secretmanager_lwt.access ~location" (Some p.data);
       let* r =
         Gcloud_lwt.run c
           (V1.Projects.Secrets.Versions.access
              ~name:"projects/p/secrets/s/versions/1" ())
       in
       check "Projects.Secrets.Versions.access" (data r);
       let* r =
         Gcloud_lwt.run c
           (V1.Projects.Locations.Secrets.Versions.access
              ~name:"projects/p/locations/europe-west1/secrets/r/versions/1" ())
       in
       check "Projects.Locations.Secrets.Versions.access" (data r);
       let* v = Sm.get_version ~project c "s" in
       Printf.printf "get_version: %s\n" v.name;
       Lwt.return ())
  in
  let err = Trace_check.capture calls in
  report ~base err;
  Fake_api.stop server
