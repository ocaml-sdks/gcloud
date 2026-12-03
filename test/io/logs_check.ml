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

let messages = ref []

let record () =
  messages := [];
  Logs.set_level (Some Logs.Debug);
  Logs.set_reporter
    {
      Logs.report =
        (fun src _level ~over k msgf ->
          msgf (fun ?header:_ ?tags:_ fmt ->
              Format.kasprintf
                (fun s ->
                  messages := (Logs.Src.name src, s) :: !messages;
                  over ();
                  k ())
                fmt));
    }

let contains s sub =
  let n = String.length sub in
  let rec go i =
    i + n <= String.length s && (String.sub s i n = sub || go (i + 1))
  in
  go 0

(* [known]: the upstream issue a leak is, until fixed (the expected output
   then changes). *)
let report ?known name =
  Logs.set_reporter Logs.nop_reporter;
  let all = List.rev !messages in
  let sources = List.sort_uniq compare (List.map fst all) in
  let count sub =
    List.length (List.filter (fun (_, s) -> contains s sub) all)
  in
  Printf.printf "%s: messages from %s\n" name
    (if sources = [] then "no source" else String.concat ", " sources);
  List.iter
    (fun (what, sub) ->
      match count sub with
      | 0 -> Printf.printf "  %s: in no message\n" what
      | n -> Printf.printf "  %s: in %d messages\n" what n)
    [
      ("bearer token", token);
      ("request body", request_marker);
      ("response body", response_marker);
    ];
  match known with
  | Some k when List.exists (fun (_, s) -> contains s token) all ->
      Printf.printf "  KNOWN UPSTREAM ISSUE: %s\n" k
  | _ -> ()
