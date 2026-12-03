(* What reaches Logs at Debug while a runner performs requests with a
   bearer token: a recording reporter; a check that no message carries the
   token, the request body or the response body (the transport's IO
   logging them, review 2 finding 1). *)

let token = "ya29.LOGS-CHECK-TOKEN"
let request_marker = "REQUEST-BODY-MARKER"
let response_marker = "RESPONSE-BODY-MARKER"

let handler (_ : Fake_api.request) =
  Fake_api.json
    (Printf.sprintf {|{"name":"projects/p/topics/t","labels":{"k":"%s"}}|}
       response_marker)

(* A GET, and a POST with a body. *)
let get = Gcloud_pubsub_v1.Projects.Topics.get ~topic:"projects/p/topics/t" ()

let post =
  Gcloud_pubsub_v1.Projects.Topics.patch ~name:"projects/p/topics/t"
    ~body:
      (Gcloud_pubsub_v1.Update_topic_request.make
         ~topic:
           (Gcloud_pubsub_v1.Topic.make ~name:"projects/p/topics/t"
              ~labels:(Gcloud_runtime.String_map.singleton "k" request_marker)
              ())
         ~update_mask:[ "labels" ] ())
    ()

(* Counts only, nothing kept but the source names (at most 20): bounded
   whatever the runner logs. *)
let total = ref 0
let sources = ref []
let hits = [| 0; 0; 0 |]
let markers = [| token; request_marker; response_marker |]

let contains s sub =
  let n = String.length sub in
  let rec go i =
    i + n <= String.length s && (String.sub s i n = sub || go (i + 1))
  in
  go 0

let record () =
  total := 0;
  sources := [];
  Array.fill hits 0 3 0;
  Logs.set_level (Some Logs.Debug);
  Logs.set_reporter
    {
      Logs.report =
        (fun src _level ~over k msgf ->
          msgf (fun ?header:_ ?tags:_ fmt ->
              Format.kasprintf
                (fun s ->
                  incr total;
                  let name = Logs.Src.name src in
                  if (not (List.mem name !sources)) && List.length !sources < 20
                  then sources := name :: !sources;
                  Array.iteri
                    (fun i m -> if contains s m then hits.(i) <- hits.(i) + 1)
                    markers;
                  over ();
                  k ())
                fmt));
    }

(* [known]: the upstream issue a leak is, until fixed (the expected output
   then changes). *)
let report ?known name =
  Logs.set_reporter Logs.nop_reporter;
  Logs.set_level None;
  let sources = List.sort compare !sources in
  Printf.printf "%s: messages from %s\n" name
    (if sources = [] then "no source" else String.concat ", " sources);
  List.iteri
    (fun i what ->
      match hits.(i) with
      | 0 -> Printf.printf "  %s: in no message\n" what
      | n -> Printf.printf "  %s: in %d messages\n" what n)
    [ "bearer token"; "request body"; "response body" ];
  match known with
  | Some k when hits.(0) > 0 -> Printf.printf "  KNOWN UPSTREAM ISSUE: %s\n" k
  | _ -> ()
