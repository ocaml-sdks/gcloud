(* Pages, long-running operations and retries against a local fake of
   Google's APIs (Fake_api), written once for every runner, through
   generated operations where the committed APIs have them (Pub/Sub and
   Logging pages, Run, Logging, Storage and Compute operations). The output
   is the same for every runner. *)

module type RUNNER = sig
  type 'a io
  type client

  val client : base_url:string -> client
  (** Anonymous, retrying after 10 ms. *)

  val client_with :
    ?allow_http:bool ->
    ?log:(Openapi_runner.Log.event -> unit) ->
    ?retries:bool ->
    ?headers:(string * string) list ->
    ?quota_project:string ->
    base_url:string ->
    Gcloud_runtime.auth ->
    client
  (** With these credentials, no retry (with [retries], after 10 ms), these
      client headers ([Client.make ~headers]), this quota project. *)

  val with_unready : (client -> 'a io) -> 'a io
  (** [with_unready f] is [f c], [c] an anonymous client with retries (as
      {!client_with}[ ~retries:true]) to a port that takes connections and
      never reads ({!Fake_api.silent}), through an httpc client that speaks
      only HTTP/2 without TLS: its connection waits for the server's
      settings, and no request goes out. *)

  val provided :
    ?headers:(string * string) list ->
    base_url:string ->
    (unit -> string) ->
    client
  (** [Client.of_credentials] of credentials ([Auth.credentials]) whose
      token, fetched again after a 401, is [token ()] each time; no retry. *)

  val default_with : headers:(string * string) list -> unit -> client io
  (** [Client.default ~headers]. *)

  val with_response_body :
    ?deadline:float ->
    client ->
    'a Gcloud_runtime.op ->
    (int -> (string * string) list -> (unit -> string option io) -> 'b io) ->
    'b io
  (** The runner's [with_response_body]. *)

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val run : client -> 'a Gcloud_runtime.op -> 'a io

  val with_ :
    ?timeout:float ->
    ?retry:Openapi_runner.Retry.t ->
    ?headers:(string * string) list ->
    ?follow_redirects:bool ->
    ?base_url:string ->
    ?credentials:bool ->
    ?on_response:(status:int -> headers:(string * string) list -> unit) ->
    ?on_retry:(attempt:int -> delay:float -> Openapi_runner.error -> unit) ->
    ?verdict:
      (Openapi_runner.error ->
      Openapi_runner.Retry.verdict ->
      Openapi_runner.Retry.verdict) ->
    client ->
    client
  (** The runner's [Client.with_]. *)

  val cached_client : base_url:string -> Gcloud_runtime.auth -> client
  (** As [client_with], with an in-memory cache ([Client.make ~cache]). *)

  val project_of :
    ?project:string -> ?quota_project:string -> unit -> string option io
  (** [Client.project] of an anonymous client made with these. *)

  val fold_pages :
    client ->
    ('acc -> ('r, 'i) Gcloud_runtime.Page.t -> 'acc io) ->
    'acc ->
    ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
    'acc io

  val fold_pages_until :
    client ->
    ('acc ->
    ('r, 'i) Gcloud_runtime.Page.t ->
    [ `Continue of 'acc | `Stop of 'acc ] io) ->
    'acc ->
    ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
    'acc io

  val all :
    client -> ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op -> 'i list io

  val first_items :
    client ->
    int ->
    ('r, 'i) Gcloud_runtime.Page.t Gcloud_runtime.op ->
    'i list io
  (** Through the runner's iterator ([items]). *)

  val wait :
    ?deadline:float ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    ?cancel_on_timeout:bool ->
    client ->
    'a Gcloud_runtime.Operation.t ->
    'a io

  val cancel : client -> _ Gcloud_runtime.Operation.t -> unit io

  val poll :
    ?deadline:float ->
    ?min_timeout:float ->
    ?backoff:Openapi_runner.Poll.backoff ->
    ?first:'a ->
    client ->
    ('a -> 'b option) ->
    'a Gcloud_runtime.op ->
    'b io
  (** The runner's [poll]. *)

  val stream_with :
    ?deadline:float ->
    ?count_pauses:bool ->
    ?on_item:('i -> unit io) ->
    ?whole:('a -> 'r) ->
    client ->
    (unit -> ('i, 'r) Openapi_runner.Stream.t) ->
    'a Gcloud_runtime.op ->
    'r io
  (** The runner's [stream_with]. *)

  val stop_stream :
    waiting:bool ->
    client ->
    (unit -> ('i, 'r) Openapi_runner.Stream.t) ->
    'a Gcloud_runtime.op ->
    string io
  (** A [stream_with] stopped the runner's way once its first item has
      come: Lwt cancels its promise, Eio its fiber, Async raises from
      [on_item]; with [waiting], while [on_item] waits for that first item
      (at most 10 s), else while the stream waits for the next. ["stopped"]
      if it ended so, else what happened. Bounded: 10 s. *)

  val sleep : float -> unit io

  val cancels_on_item : bool
  (** Whether a [stream_with]'s deadline cancels an [on_item] that waits
      (Lwt, Eio), or fails the call once it returns (Async). *)

  type ('i, 'r) reader
  (** The runner's [reader]. *)

  val next : ('i, 'r) reader -> 'i option io
  val result : ('i, 'r) reader -> 'r

  val with_stream :
    ?deadline:float ->
    ?count_pauses:bool ->
    ?whole:('a -> 'r) ->
    client ->
    (unit -> ('i, 'r) Openapi_runner.Stream.t) ->
    'a Gcloud_runtime.op ->
    (('i, 'r) reader -> 'b io) ->
    'b io
  (** The runner's [with_stream]. *)

  val leave_waiting :
    client ->
    (unit -> ('i, 'r) Openapi_runner.Stream.t) ->
    'a Gcloud_runtime.op ->
    string io
  (** A [with_stream] whose function reads the first item, starts reading
      the next, and returns 0.1 s later, while that read waits (Eio: the
      read in a fiber of [Fiber.first], which cancels it): how that read
      ended once [with_stream] has returned (["gave no item"], or what it
      did). Bounded: 10 s. *)
end

module F = Fake_api
module G = Gcloud_runtime
module P = Gcloud_pubsub_v1
module L = Gcloud_logging_v2
module Run = Gcloud_run_v2
module S = Gcloud_storage_v1
module C = Gcloud_compute_v1

let pr fmt = Printf.printf (fmt ^^ "\n%!")

let pct_decode s =
  let b = Buffer.create (String.length s) in
  let rec go i =
    if i < String.length s then
      match s.[i] with
      | '%' when i + 2 < String.length s ->
          Buffer.add_char b
            (Char.chr (int_of_string ("0x" ^ String.sub s (i + 1) 2)));
          go (i + 3)
      | c ->
          Buffer.add_char b c;
          go (i + 1)
  in
  go 0;
  Buffer.contents b

let path_of target =
  match String.index_opt target '?' with
  | Some i -> String.sub target 0 i
  | None -> target

let query_of target =
  match String.index_opt target '?' with
  | None -> []
  | Some i ->
      List.filter_map
        (fun kv ->
          match String.index_opt kv '=' with
          | Some j ->
              Some
                ( pct_decode (String.sub kv 0 j),
                  pct_decode (String.sub kv (j + 1) (String.length kv - j - 1))
                )
          | None -> None)
        (String.split_on_char '&'
           (String.sub target (i + 1) (String.length target - i - 1)))

(* Requests, with their query sorted (runners order it differently). *)
let show_requests server =
  List.iter
    (fun (r : F.request) ->
      let q = List.sort compare (query_of r.target) in
      pr "  > %s %s%s%s" r.meth
        (pct_decode (path_of r.target))
        (if q = [] then ""
         else "?" ^ String.concat "&" (List.map (fun (k, v) -> k ^ "=" ^ v) q))
        (if r.body = "" then "" else " " ^ r.body))
    (F.requests server);
  F.clear server

(* A JSON member of a request body. *)
let body_member k (r : F.request) =
  match Jsont_bytesrw.decode_string Jsont.json r.body with
  | Ok (Jsont.Object (ms, _)) -> (
      match List.find_opt (fun ((n, _), _) -> n = k) ms with
      | Some (_, Jsont.String (s, _)) -> Some s
      | _ -> None)
  | _ -> None

(* A runner's error and a verdict, as a verdict function gets them. *)
let runner_error : Openapi_runner.error -> string = function
  | Status { status; _ } -> Printf.sprintf "Status %d" status
  | Rate_limited { retry_after; _ } ->
      Printf.sprintf "Rate_limited (retry after %s)"
        (match retry_after with Some d -> Printf.sprintf "%g" d | None -> "-")
  | Unexpected { status; _ } -> Printf.sprintf "Unexpected %d" status
  | Transport _ -> "Transport"
  | Not_sent _ -> "Not_sent"
  | _ -> "another error"

let verdict : Openapi_runner.Retry.verdict -> string =
  let delay = function Some d -> Printf.sprintf "%g" d | None -> "-" in
  function
  | Fail -> "Fail"
  | Retry { delay = d; safe } ->
      Printf.sprintf "Retry (delay %s, safe %b)" (delay d) safe
  | Rate_limit { delay = d; _ } ->
      Printf.sprintf "Rate_limit (delay %s)" (delay d)

let counter () = Atomic.make 0
let next c = Atomic.fetch_and_add c 1
let fast = { G.Operation.initial = 0.01; multiplier = 1.; max_delay = 0.01 }

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind

  let result f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (function
        | G.Error (G.Operation_timeout { name; _ }) ->
            (* Not the time waited, which varies. *)
            R.return (Error ("operation " ^ name ^ " not done by the deadline"))
        | G.Error e -> R.return (Error (Format.asprintf "%a" G.pp_error e))
        | Invalid_argument m -> R.return (Error ("Invalid_argument: " ^ m))
        | e -> R.return (Error (Printexc.to_string e)))

  let show what pp f =
    let* r = result f in
    (match r with
    | Ok v -> pr "%s: %s" what (pp v)
    | Error e -> pr "%s: error: %s" what e);
    R.return ()

  let names l = String.concat " " l

  let rec iter_s f = function
    | [] -> R.return ()
    | x :: l -> R.bind (f x) (fun () -> iter_s f l)

  (* Pages *)

  let topics_page token =
    let names = function
      | None -> ([ "t1"; "t2" ], Some "A")
      | Some "A" -> ([ "t3"; "t4" ], Some "B")
      | Some "B" -> ([ "t5" ], Some "")
      | Some _ -> ([], None)
    in
    let items, next = names token in
    Printf.sprintf {|{"topics":[%s]%s}|}
      (String.concat ","
         (List.map (Printf.sprintf {|{"name":"projects/p/topics/%s"}|}) items))
      (match next with
      | Some n -> Printf.sprintf {|,"nextPageToken":"%s"|} n
      | None -> "")

  let pages server client =
    pr "== pages, token in the query (pubsub topics.list)";
    F.set_handler server (fun r ->
        F.json (topics_page (List.assoc_opt "pageToken" (query_of r.target))));
    let list = P.Projects.Topics.list ~project:"projects/p" ~page_size:2 () in
    let topic_names =
      List.map (fun (t : P.Topic.t) -> Filename.basename t.name)
    in
    let* () =
      show "all" (fun l -> names (topic_names l)) (fun () -> R.all client list)
    in
    show_requests server;
    let* () =
      show "fold_pages" string_of_int (fun () ->
          R.fold_pages client
            (fun n (_ : _ G.Page.t) -> R.return (n + 1))
            0 list)
    in
    F.clear server;
    let* () =
      show "the iterator's first 3 items"
        (fun l -> names (topic_names l))
        (fun () -> R.first_items client 3 list)
    in
    show_requests server;
    let* () =
      show "one page (run)"
        (fun (p : _ G.Page.t) ->
          Printf.sprintf "%s, next %s"
            (names (topic_names p.items))
            (Option.value ~default:"-" p.next_page_token))
        (fun () -> R.run client list)
    in
    F.clear server;
    pr "== pages, token in the body (logging entries.list)";
    F.set_handler server (fun r ->
        let token = body_member "pageToken" r in
        let ids, next =
          match token with
          | None -> ([ "e1"; "e2" ], {|,"nextPageToken":"X"|})
          | Some "X" -> ([ "e3" ], "")
          | Some _ -> ([], "")
        in
        F.json
          (Printf.sprintf {|{"entries":[%s]%s}|}
             (String.concat ","
                (List.map (Printf.sprintf {|{"insertId":"%s"}|}) ids))
             next));
    let list =
      L.Entries.list
        ~body:
          (L.List_log_entries_request.make ~resource_names:[ "projects/p" ]
             ~page_size:2 ())
        ()
    in
    let* () =
      show "all"
        (fun l -> names (List.map (fun (e : L.Log_entry.t) -> e.insert_id) l))
        (fun () -> R.all client list)
    in
    show_requests server;
    pr "== pages, a token repeated";
    F.set_handler server (fun _ ->
        F.json {|{"topics":[{"name":"t"}],"nextPageToken":"same"}|});
    let* () =
      show "all"
        (fun l -> string_of_int (List.length l))
        (fun () ->
          R.all client
            (P.Projects.Topics.list ~project:"projects/p" ~page_token:"same" ()))
    in
    show_requests server;
    F.set_handler server (fun r ->
        match body_member "pageToken" r with
        | None -> F.json {|{"entries":[{}],"nextPageToken":"same"}|}
        | Some _ -> F.json {|{"entries":[{}],"nextPageToken":"same"}|});
    let* () =
      show "all, in the body"
        (fun l -> string_of_int (List.length l))
        (fun () -> R.all client list)
    in
    show_requests server;
    pr "== pages, a cycle of tokens";
    F.set_handler server (fun r ->
        let next =
          match List.assoc_opt "pageToken" (query_of r.target) with
          | None -> "A"
          | Some "A" -> "B"
          | Some _ -> "A"
        in
        F.json
          (Printf.sprintf {|{"topics":[{"name":"t"}],"nextPageToken":"%s"}|}
             next));
    let cycle = P.Projects.Topics.list ~project:"projects/p" () in
    let* () =
      show "all"
        (fun l -> string_of_int (List.length l))
        (fun () -> R.all client cycle)
    in
    show_requests server;
    let* () =
      show "the iterator's first 10 items"
        (fun l -> string_of_int (List.length l))
        (fun () -> R.first_items client 10 cycle)
    in
    show_requests server;
    F.set_handler server (fun r ->
        F.json
          (match body_member "pageToken" r with
          | None -> {|{"entries":[{}],"nextPageToken":"X"}|}
          | Some "X" -> {|{"entries":[{}],"nextPageToken":"Y"}|}
          | Some _ -> {|{"entries":[{}],"nextPageToken":"X"}|}));
    let* () =
      show "all, in the body"
        (fun l -> string_of_int (List.length l))
        (fun () -> R.all client list)
    in
    show_requests server;
    pr "== pages, no nextPageToken";
    F.set_handler server (fun _ -> F.json {|{"topics":[{"name":"t"}]}|});
    let* () =
      show "all"
        (fun l -> string_of_int (List.length l))
        (fun () ->
          R.all client (P.Projects.Topics.list ~project:"projects/p" ()))
    in
    show_requests server;
    R.return ()

  (* Retries *)

  let retries server client =
    let get = P.Projects.Topics.get ~topic:"projects/p/topics/t" () in
    let publish =
      P.Projects.Topics.publish ~topic:"projects/p/topics/t"
        ~body:(P.Publish_request.make ())
        ()
    in
    let fail_first ?(headers = []) status body =
      let n = counter () in
      F.set_handler server (fun _ ->
          if next n = 0 then F.json ~status ~headers body
          else F.json {|{"name":"t","messageIds":["1"]}|})
    in
    let unavailable =
      {|{"error":{"code":503,"message":"try again","status":"UNAVAILABLE"}}|}
    in
    let attempts () =
      let n = List.length (F.requests server) in
      F.clear server;
      string_of_int n
    in
    pr "== retries";
    fail_first 503 unavailable;
    let* () =
      show "GET, 503 once"
        (fun _ -> "ok, attempts " ^ attempts ())
        (fun () -> R.run client get)
    in
    fail_first 503 unavailable;
    let* () =
      show "POST, 503 once" (fun _ -> "ok?!") (fun () -> R.run client publish)
    in
    pr "  attempts %s" (attempts ());
    fail_first 503 unavailable;
    let* () =
      show "POST with_idempotent true, 503 once"
        (fun _ -> "ok, attempts " ^ attempts ())
        (fun () -> R.run client (G.with_idempotent true publish))
    in
    let retry_info d =
      Printf.sprintf
        {|{"error":{"code":429,"message":"slow down","status":"RESOURCE_EXHAUSTED","details":[{"@type":"type.googleapis.com/google.rpc.RetryInfo","retryDelay":"%s"}]}}|}
        d
    in
    let timed what ?headers
        ?(run = fun () -> R.bind (R.run client get) (fun _ -> R.return ()))
        status body ~at_least =
      fail_first ?headers status body;
      let t0 = Unix.gettimeofday () in
      let* r = result (fun () -> R.bind (run ()) (fun _ -> R.return ())) in
      let dt = Unix.gettimeofday () -. t0 in
      (match r with
      | Ok _ ->
          pr "%s: ok, attempts %s, waited at least %gs: %b" what (attempts ())
            at_least (dt >= at_least)
      | Error e -> pr "%s: error: %s (attempts %s)" what e (attempts ()));
      R.return ()
    in
    let* () =
      timed "429 with RetryInfo 0.3s" 429 (retry_info "0.3s") ~at_least:0.3
    in
    let* () =
      timed "503 with Retry-After 0.5 and RetryInfo 0.1s"
        ~headers:[ ("Retry-After", "0.5") ]
        503 (retry_info "0.1s") ~at_least:0.5
    in
    let* () =
      timed "429 with RetryInfo 120s (beyond max_retry_after)" 429
        (retry_info "120s") ~at_least:0.
    in
    (* An HTTP date 2 s ahead: at least 1 s once rounded down. *)
    let http_date t =
      let tm = Unix.gmtime t in
      Printf.sprintf "%s, %02d %s %d %02d:%02d:%02d GMT"
        [| "Sun"; "Mon"; "Tue"; "Wed"; "Thu"; "Fri"; "Sat" |].(tm.tm_wday)
        tm.tm_mday
        [|
          "Jan";
          "Feb";
          "Mar";
          "Apr";
          "May";
          "Jun";
          "Jul";
          "Aug";
          "Sep";
          "Oct";
          "Nov";
          "Dec";
        |].(tm.tm_mon)
        (tm.tm_year + 1900) tm.tm_hour tm.tm_min tm.tm_sec
    in
    let* () =
      timed "503 with Retry-After as an HTTP date (2 s ahead)"
        ~headers:[ ("Retry-After", http_date (Unix.gettimeofday () +. 2.)) ]
        503 unavailable ~at_least:1.
    in
    (* A 403 is not retried, even with upstream's rate limit signs, but
       for Google's rate limit reasons (the older form). *)
    let denied =
      {|{"error":{"code":403,"message":"Permission denied","status":"PERMISSION_DENIED"}}|}
    in
    let* () =
      timed "403 PERMISSION_DENIED with Retry-After"
        ~headers:[ ("Retry-After", "0") ]
        403 denied ~at_least:0.
    in
    let* () =
      timed "403 PERMISSION_DENIED, POST with_idempotent true"
        ~run:(fun () ->
          R.bind
            (R.run client (G.with_idempotent true publish))
            (fun _ -> R.return ()))
        403 denied ~at_least:0.
    in
    timed "403 rateLimitExceeded, POST"
      ~run:(fun () -> R.bind (R.run client publish) (fun _ -> R.return ()))
      403
      {|{"error":{"code":403,"message":"Rate Limit Exceeded","errors":[{"domain":"usageLimits","reason":"rateLimitExceeded","message":"Rate Limit Exceeded"}]}}|}
      ~at_least:0.

  (* Operations *)

  let op_json ?(extra = "") name done_ =
    Printf.sprintf {|{"name":"%s","done":%b%s}|} name done_ extra

  (* The operation starts, then is polled: [states] are the answers to
     the polls (the last one repeated). *)
  let serve_operation server ~name states =
    let n = counter () in
    F.set_handler server (fun r ->
        if
          r.meth = "POST"
          && String.ends_with ~suffix:":cancel" (path_of r.target)
        then F.json "{}"
        else
          let i = next n in
          if i = 0 then F.json (op_json name false)
          else F.json (List.nth states (min (i - 1) (List.length states - 1))))

  let service_name = "projects/p/locations/l/services/s"
  let run_op = "projects/p/locations/l/operations/op1"

  let operations server client =
    pr "== operations (run services.delete: a Service)";
    let done_service =
      op_json run_op true
        ~extra:
          (Printf.sprintf
             {|,"response":{"@type":"type.googleapis.com/google.cloud.run.v2.Service","name":"%s","uid":"u1"}|}
             service_name)
    in
    serve_operation server ~name:run_op
      [ op_json run_op false; op_json run_op false; done_service ];
    let delete = Run.Projects.Locations.Services.delete ~name:service_name () in
    let* () =
      show "wait"
        (fun (s : Run.Service.t) -> Printf.sprintf "%s (uid %s)" s.name s.uid)
        (fun () ->
          let* op = R.run client delete in
          pr "  started: %s, done %b" (G.Operation.name op)
            (G.Operation.is_done op);
          R.wait ~backoff:fast client op)
    in
    show_requests server;
    pr "== operations, ending with an error";
    serve_operation server ~name:run_op
      [
        op_json run_op true
          ~extra:
            {|,"error":{"code":9,"message":"not now","details":[{"@type":"type.googleapis.com/google.rpc.ErrorInfo","reason":"BUSY","domain":"run.googleapis.com"}]}|};
      ];
    let* () =
      show "wait"
        (fun _ -> "ok?!")
        (fun () ->
          let* op = R.run client delete in
          R.wait ~backoff:fast client op)
    in
    F.clear server;
    pr "== operations, timeout (no operations.cancel in Run)";
    serve_operation server ~name:run_op [ op_json run_op false ];
    let* () =
      show "wait ~deadline:0.3 ~cancel_on_timeout:true"
        (fun _ -> "ok?!")
        (fun () ->
          let* op = R.run client delete in
          R.wait ~deadline:0.3 ~backoff:fast ~cancel_on_timeout:true client op)
    in
    let polls = List.length (F.requests server) - 1 in
    let cancels =
      List.filter (fun (r : F.request) -> r.meth = "POST") (F.requests server)
    in
    pr "  polled: %b, cancel requests: %d" (polls >= 2) (List.length cancels);
    F.clear server;
    pr "== operations, timeout and cancel (logging buckets.createAsync)";
    let log_op = "projects/p/locations/global/operations/op2" in
    let create =
      L.Projects.Locations.Buckets.create_async
        ~parent:"projects/p/locations/global" ~bucket_id:"b"
        ~body:(L.Log_bucket.make ()) ()
    in
    serve_operation server ~name:log_op [ op_json log_op false ];
    let* () =
      show "wait ~deadline:0.3 ~cancel_on_timeout:true"
        (fun _ -> "ok?!")
        (fun () ->
          let* op = R.run client create in
          R.wait ~deadline:0.3 ~backoff:fast ~cancel_on_timeout:true client op)
    in
    List.iter
      (fun (r : F.request) ->
        if r.meth = "POST" && r.body = "{}" then
          pr "  > %s %s %s" r.meth (pct_decode r.target) r.body)
      (F.requests server);
    F.clear server;
    let cancelled =
      op_json log_op true
        ~extra:{|,"error":{"code":1,"message":"Operation was cancelled."}|}
    in
    serve_operation server ~name:log_op [ op_json log_op false; cancelled ];
    let* () =
      show "cancel, then wait"
        (fun _ -> "ok?!")
        (fun () ->
          let* op = R.run client create in
          let* () = R.cancel client op in
          R.wait ~backoff:fast client op)
    in
    show_requests server;
    pr
      "== operations without result (logging links.delete: \
       google.protobuf.Empty)";
    F.set_handler server (fun _ ->
        F.json
          (op_json log_op true
             ~extra:
               {|,"response":{"@type":"type.googleapis.com/google.protobuf.Empty"}|}));
    let* () =
      show "wait"
        (fun () -> "()")
        (fun () ->
          let* op =
            R.run client
              (L.Projects.Locations.Buckets.Links.delete
                 ~name:"projects/p/locations/global/buckets/b/links/l" ())
          in
          R.wait client op)
    in
    F.clear server;
    pr "== operations, untyped then typed by the caller";
    F.set_handler server (fun _ ->
        F.json
          (op_json log_op true
             ~extra:{|,"response":{"name":"x","retentionDays":7}|}));
    let* () =
      show "with_result"
        (fun (b : L.Log_bucket.t) ->
          Printf.sprintf "%s, %d days" b.name b.retention_days)
        (fun () ->
          let* op = R.run client create in
          R.wait client
            (G.Operation.with_result L.Log_bucket.jsont (G.Operation.untyped op)))
    in
    F.clear server;
    pr "== operations, Storage's (named projects/_/buckets/B/operations/ID)";
    let st_op = "projects/_/buckets/b1/operations/xyz" in
    serve_operation server ~name:st_op
      [
        op_json st_op false;
        op_json st_op true
          ~extra:{|,"response":{"name":"projects/_/buckets/b1/folders/two/"}|};
      ];
    let* () =
      show "rename, cancel then wait (untyped)"
        (fun (f : Jsont.json) ->
          match f with
          | Jsont.Object (ms, _) -> (
              match List.find_opt (fun ((n, _), _) -> n = "name") ms with
              | Some (_, Jsont.String (s, _)) -> s
              | _ -> "?")
          | _ -> "?")
        (fun () ->
          let* op =
            R.run client
              (S.Folders.rename ~bucket:"b1" ~source_folder:"one/"
                 ~destination_folder:"two/" ())
          in
          let* () = R.cancel client op in
          R.wait ~backoff:fast client op)
    in
    show_requests server;
    pr "== operations, Compute's (status, selfLink, wait)";
    let self =
      "https://www.googleapis.com/compute/v1/projects/p/zones/z/operations/op-3"
    in
    let compute_op status extra =
      Printf.sprintf
        {|{"kind":"compute#operation","name":"op-3","status":"%s","selfLink":"%s","targetLink":"https://www.googleapis.com/compute/v1/projects/p/zones/z/instances/i"%s}|}
        status self extra
    in
    let n = counter () in
    F.set_handler server (fun _ ->
        match next n with
        | 0 -> F.json (compute_op "PENDING" "")
        | 1 -> F.json (compute_op "RUNNING" "")
        | _ -> F.json (compute_op "DONE" {|,"progress":100|}));
    let insert =
      C.Instances.insert ~project:"p" ~zone:"z"
        ~body:(C.Instance.make ~name:"i" ())
        ()
    in
    let* () =
      show "insert, wait"
        (fun (o : C.Operation.t) ->
          Printf.sprintf "%s, target %s"
            (Option.value ~default:"?" o.name)
            (Option.fold ~none:"?" ~some:Filename.basename o.target_link))
        (fun () ->
          let* op = R.run client insert in
          R.wait ~backoff:fast client op)
    in
    show_requests server;
    F.set_handler server (fun _ ->
        F.json
          (compute_op "DONE"
             {|,"httpErrorStatusCode":403,"httpErrorMessage":"FORBIDDEN","error":{"errors":[{"code":"QUOTA_EXCEEDED","message":"Quota 'CPUS' exceeded."}]}|}));
    let* () =
      show "insert, failed"
        (fun _ -> "ok?!")
        (fun () ->
          let* op = R.run client insert in
          R.wait client op)
    in
    F.clear server;
    (* Merge patches (Compute): the body a patch constructor builds, as
       sent; a method with updateMask keeps its record. *)
    pr "== operations, Compute's merge patches";
    F.set_handler server (fun _ -> F.json (compute_op "DONE" ""));
    let patch what op =
      show what
        (fun (o : C.Operation.t) -> Option.value ~default:"?" o.name)
        (fun () ->
          let* op = R.run client op in
          R.wait ~backoff:fast client op)
    in
    let* () =
      patch "firewalls.patch"
        (C.Firewalls.patch ~project:"p" ~firewall:"f"
           ~body:
             (C.Firewall.patch ~description:None
                ~source_ranges:(Some [ "10.0.0.0/8" ])
                ~log_config:
                  (Some (C.Firewall_log_config.patch ~enable:(Some true) ()))
                ~params:
                  (Some
                     (C.Firewall_params.patch
                        ~resource_manager_tags:
                          (Some
                             (G.String_map.empty
                             |> G.String_map.add "tagKeys/1" None
                             |> G.String_map.add "tagKeys/2"
                                  (Some "tagValues/3")))
                        ()))
                ())
           ())
    in
    let* () =
      patch "securityPolicies.patch (updateMask: a record)"
        (C.Security_policies.patch ~project:"p" ~security_policy:"sp"
           ~update_mask:[ "description" ]
           ~body:(C.Security_policy.make ~description:"d" ())
           ())
    in
    show_requests server;
    pr "== operations, not a match of the pattern";
    F.set_handler server (fun _ -> F.json (op_json "elsewhere/op" false));
    show "rename, wait"
      (fun _ -> "ok?!")
      (fun () ->
        let* op =
          R.run client
            (S.Folders.rename ~bucket:"b1" ~source_folder:"a/"
               ~destination_folder:"b/" ())
        in
        R.wait ~backoff:fast client op)

  (* A wait's deadline bounds the wait, with Compute's blocking wait method
     too, and Operation_timeout says how long it waited. *)
  let deadlines server client =
    pr "== operations, deadlines";
    let timeout what ~deadline ~at_most f =
      let t0 = Unix.gettimeofday () in
      let* r =
        R.catch
          (fun () -> R.bind (f ()) (fun _ -> R.return "ok?!"))
          (function
            | G.Error (G.Operation_timeout { name; waited }) ->
                R.return
                  (Printf.sprintf
                     "Operation_timeout %s, waited at least the deadline: %b, \
                      at most %gs: %b"
                     name (waited >= deadline) at_most (waited <= at_most))
            | G.Error e -> R.return (Format.asprintf "error: %a" G.pp_error e)
            | e -> R.return (Printexc.to_string e))
      in
      pr "%s: %s; returned within %gs: %b" what r at_most
        (Unix.gettimeofday () -. t0 <= at_most);
      R.return ()
    in
    serve_operation server ~name:run_op [ op_json run_op false ];
    let* () =
      timeout "run, wait ~deadline:0.3" ~deadline:0.3 ~at_most:1. (fun () ->
          let* op =
            R.run client
              (Run.Projects.Locations.Services.delete ~name:service_name ())
          in
          R.wait ~deadline:0.3 ~backoff:fast client op)
    in
    F.clear server;
    (* The wait method answers after 1.5 s (Compute's after up to 2 min). *)
    let self =
      "https://www.googleapis.com/compute/v1/projects/p/zones/z/operations/op-4"
    in
    F.set_handler server (fun r ->
        if String.ends_with ~suffix:"/wait" (path_of r.target) then
          Unix.sleepf 1.5;
        F.json
          (Printf.sprintf
             {|{"kind":"compute#operation","name":"op-4","status":"RUNNING","selfLink":"%s"}|}
             self));
    let* () =
      timeout "compute, wait ~deadline:0.5" ~deadline:0.5 ~at_most:1.2
        (fun () ->
          let* op =
            R.run client
              (C.Instances.insert ~project:"p" ~zone:"z"
                 ~body:(C.Instance.make ~name:"i" ())
                 ())
          in
          R.wait ~deadline:0.5 client op)
    in
    (* The server finishes the request it was in. *)
    Unix.sleepf 1.5;
    F.clear server;
    R.return ()

  (* openapi-gen's poll through the runner: its requests as run sends them
     (the client's credentials, or none), an answer in hand, and its errors
     as Gcloud_runtime's, the deadline's as Operation_timeout (named after
     the request's path). Bounded: a deadline of 0.3 s at most, a request
     held 1 s at most. *)
  let polls server =
    pr "== poll";
    let job =
      G.make ~meth:`GET ~path:"/v1/projects/p/jobs/j1"
        ~response:(G.Json Jsont.json) ()
    in
    let state = function
      | Jsont.Object (ms, _) -> (
          match List.find_opt (fun ((n, _), _) -> n = "state") ms with
          | Some (_, Jsont.String (s, _)) -> s
          | _ -> "?")
      | _ -> "?"
    in
    let ready j = if state j = "DONE" then Some "done" else None in
    let job_state st = Printf.sprintf {|{"name":"j1","state":"%s"}|} st in
    let job_json st =
      match Jsont_bytesrw.decode_string Jsont.json (job_state st) with
      | Ok j -> j
      | Error e -> failwith e
    in
    (* The answers to the polls, the last one repeated. *)
    let answers states =
      let n = counter () in
      F.set_handler server (fun _ ->
          let i = next n in
          F.json (job_state (List.nth states (min i (List.length states - 1)))))
    in
    let shown () =
      List.iter
        (fun (r : F.request) ->
          pr "  > %s %s, authorization: %s" r.meth r.target
            (if List.mem_assoc "authorization" r.headers then "yes" else "no"))
        (F.requests server);
      F.clear server
    in
    let client = R.client_with ~base_url:(F.base_url server) (G.Bearer "t") in
    answers [ "RUNNING"; "RUNNING"; "DONE" ];
    let* () =
      show "until done" Fun.id (fun () -> R.poll ~backoff:fast client ready job)
    in
    shown ();
    let* () =
      show "~credentials:false" Fun.id (fun () ->
          R.poll ~backoff:fast (R.with_ ~credentials:false client) ready job)
    in
    shown ();
    let* () =
      show "~first done" Fun.id (fun () ->
          R.poll ~first:(job_json "DONE") ~backoff:fast client ready job)
    in
    pr "  requests: %d" (List.length (F.requests server));
    F.clear server;
    answers [ "DONE" ];
    let t0 = Unix.gettimeofday () in
    let* () =
      show "~first running" Fun.id (fun () ->
          R.poll ~first:(job_json "RUNNING")
            ~backoff:
              { G.Operation.initial = 0.2; multiplier = 1.; max_delay = 0.2 }
            client ready job)
    in
    pr "  requests: %d, the first after the first delay: %b"
      (List.length (F.requests server))
      (Unix.gettimeofday () -. t0 >= 0.15);
    F.clear server;

    answers [ "RUNNING" ];
    let* () =
      show "~deadline:0.3" Fun.id (fun () ->
          R.poll ~deadline:0.3 ~backoff:fast client ready job)
    in
    pr "  polled: %b" (List.length (F.requests server) >= 2);
    F.clear server;
    F.set_handler server (fun _ ->
        F.json ~status:404
          {|{"error":{"code":404,"message":"no such job","status":"NOT_FOUND"}}|});
    let* () =
      show "a 404" Fun.id (fun () -> R.poll ~backoff:fast client ready job)
    in
    F.clear server;
    (* A request that gets no answer by the deadline, its timeout cut to
       the time left, down to min_timeout. *)
    F.set_handler server (fun _ ->
        Unix.sleepf 1.;
        F.json (job_state "RUNNING"));
    let t0 = Unix.gettimeofday () in
    let* () =
      show "~deadline:0.05 ~min_timeout:0.1, no answer" Fun.id (fun () ->
          R.poll ~deadline:0.05 ~min_timeout:0.1 client ready job)
    in
    pr "  returned within 0.6s: %b" (Unix.gettimeofday () -. t0 <= 0.6);
    (* The server finishes the request it was in. *)
    Unix.sleepf 1.;
    F.clear server;
    R.return ()

  (* Plain http: credentials go to this machine only, other requests to
     this machine and its local link (the runner's rule), unless the
     client allows plain http. 127.1, which the resolver takes for
     127.0.0.1, is not a loopback address for either rule (they read
     dotted quads only): another host, which the fake answers offline. *)
  let plain_http server =
    pr "== plain http";
    let local = F.base_url server in
    let other = "http://127.1:" ^ List.nth (String.split_on_char ':' local) 2 in
    let get = P.Projects.Topics.get ~topic:"projects/p/topics/t" () in
    let try_ what ?allow_http base_url auth =
      let* r =
        R.catch
          (fun () ->
            R.bind
              (R.run (R.client_with ?allow_http ~base_url auth) get)
              (fun _ -> R.return "answered"))
          (function
            | Invalid_argument m -> R.return ("refused: " ^ m)
            | G.Error (G.Other (Openapi_runner.Transport m))
              when String.starts_with ~prefix:"plain http to " m ->
                R.return ("refused by the runner: " ^ m)
            | G.Error
                (G.Other (Openapi_runner.Transport _ | Openapi_runner.Not_sent _))
              ->
                R.return "sent (no such host)"
            | e -> R.return (Printexc.to_string e))
      in
      pr "%s: %s" what r;
      show_requests server;
      R.return ()
    in
    F.set_handler server (fun _ -> F.json {|{"name":"t"}|});
    let remote = "http://emulator.invalid:8085" in
    let* () = try_ "a token, remote" remote (G.Bearer "secret-token") in
    let* () = try_ "an API key, remote" remote (G.Api_key "secret-key") in
    let* () =
      try_ "a token, remote, ~allow_http:true" ~allow_http:true remote
        (G.Bearer "secret-token")
    in
    let* () = try_ "anonymous, remote" remote G.Anonymous in
    let* () = try_ "a token, https" "https://emulator.invalid" (G.Bearer "t") in
    let* () = try_ "a token, loopback" local (G.Bearer "secret-token") in
    let* () = try_ "anonymous, another host" other G.Anonymous in
    let* () = try_ "a token, another host" other (G.Bearer "secret-token") in
    let* () =
      try_ "anonymous, another host, ~allow_http:true" ~allow_http:true other
        G.Anonymous
    in
    let* () =
      try_ "a token, another host, ~allow_http:true" ~allow_http:true other
        (G.Bearer "secret-token")
    in
    (* Redirects to plain http: checked again, whatever the first URL. *)
    F.set_handler server (fun r ->
        if
          List.assoc_opt "host" r.headers
          = Some (String.sub other 7 (String.length other - 7))
        then F.json {|{"name":"t"}|}
        else
          F.json ~status:302
            ~headers:[ ("Location", other ^ "/v1/projects/p/topics/t") ]
            "");
    let* () = try_ "anonymous, redirected to another host" local G.Anonymous in
    let* () =
      try_ "a token, redirected to another host" local (G.Bearer "secret-token")
    in
    let* () =
      try_ "anonymous, redirected to another host, ~allow_http:true"
        ~allow_http:true local G.Anonymous
    in
    F.set_handler server (fun _ -> F.json {|{"name":"t"}|});
    R.return ()

  (* What logs and errors show of credentials. *)
  let secrets server =
    pr "== credentials in logs and errors";
    let get = P.Projects.Topics.get ~topic:"projects/p/topics/t" () in
    let contains ~sub s =
      let n = String.length sub in
      let rec go i =
        i + n <= String.length s && (String.sub s i n = sub || go (i + 1))
      in
      go 0
    in
    let case what ?(base_url = F.base_url server) auth secret handler =
      F.set_handler server handler;
      let events = ref [] in
      let client =
        R.client_with ~retries:true ~base_url
          ~log:(fun e ->
            events := Format.asprintf "%a" Openapi_runner.Log.pp e :: !events)
          auth
      in
      let* r =
        R.catch
          (fun () -> R.bind (R.run client get) (fun _ -> R.return "ok"))
          (function
            | G.Error e -> R.return (Format.asprintf "%a" G.pp_error e)
            | e -> R.return (Printexc.to_string e))
      in
      pr "%s: %d events, the secret in: logs %b, the error %b" what
        (List.length !events)
        (List.exists (contains ~sub:secret) !events)
        (r <> "ok" && contains ~sub:secret r);
      F.clear server;
      R.return ()
    in
    let token = G.Bearer "ya29.secret-token" and key = G.Api_key "secret-key" in
    let ok _ = F.json {|{"name":"t"}|} in
    let unauthenticated _ =
      F.json ~status:401
        {|{"error":{"code":401,"message":"Request had invalid authentication credentials.","status":"UNAUTHENTICATED"}}|}
    in
    let n = counter () in
    let flaky _ =
      if next n = 0 then
        F.json ~status:503 {|{"error":{"code":503,"message":"later"}}|}
      else ok ()
    in
    let* () = case "a token, 200" token "secret-token" ok in
    let* () = case "a token, 401" token "secret-token" unauthenticated in
    let* () = case "a token, 503 then 200" token "secret-token" flaky in
    let* () =
      case "a token, no server" ~base_url:"http://127.0.0.1:9" token
        "secret-token" ok
    in
    let* () = case "an API key, 401" key "secret-key" unauthenticated in
    case "an API key, no server" ~base_url:"http://127.0.0.1:9" key "secret-key"
      ok

  (* Per-call headers and response hook; conditional requests with a
     client's cache. *)
  let per_call server =
    pr "== per-call headers, responses, a cache";
    let get = P.Projects.Topics.get ~topic:"projects/p/topics/t" () in
    F.set_handler server (fun (r : F.request) ->
        match List.assoc_opt "if-none-match" r.headers with
        | Some "\"e1\"" ->
            { F.status = 304; headers = [ ("etag", "\"e1\"") ]; body = "" }
        | _ ->
            F.json
              ~headers:[ ("etag", "\"e1\"") ]
              {|{"name":"projects/p/topics/t","labels":{"k":"v"}}|});
    let seen = ref [] in
    let on_response ~status ~headers:_ = seen := status :: !seen in
    let client = R.client_with ~base_url:(F.base_url server) G.Anonymous in
    let* t =
      R.run (R.with_ ~headers:[ ("X-Check", "1") ] ~on_response client) get
    in
    let header name (r : F.request) =
      Option.value ~default:"-" (List.assoc_opt name r.headers)
    in
    let shown () =
      List.iter
        (fun (r : F.request) ->
          pr "  > %s x-check: %s, if-none-match: %s, authorization: %s" r.meth
            (header "x-check" r) (header "if-none-match" r)
            (if List.mem_assoc "authorization" r.headers then "yes" else "no"))
        (F.requests server);
      F.clear server
    in
    pr "headers, on_response: %s, statuses %s" (t : P.Topic.t).name
      (String.concat " " (List.rev_map string_of_int !seen));
    shown ();
    let cached =
      R.cached_client ~base_url:(F.base_url server) (G.Bearer "t1")
    in
    seen := [];
    let cached = R.with_ ~on_response cached in
    let* a = R.run cached get in
    let* b = R.run cached get in
    let other = R.cached_client ~base_url:(F.base_url server) (G.Bearer "t2") in
    let* _ = R.run other get in
    pr "cache: statuses %s, the stored response decoded: %b"
      (String.concat " " (List.rev_map string_of_int !seen))
      (a = b);
    shown ();
    R.return ()

  (* The settings of every SDK built on openapi-gen (Openapi_*.CALLS and
     PAGES): a call without credentials, redirects, the retries seen, and
     the settings of each page's request. *)
  let calls server =
    pr "== calls without credentials";
    let get = P.Projects.Topics.get ~topic:"projects/p/topics/t" () in
    let base_url = F.base_url server in
    F.set_handler server (fun _ -> F.json {|{"name":"t"}|});
    let yes_no b = if b then "yes" else "no" in
    let sent () =
      List.iter
        (fun (r : F.request) ->
          let has h = yes_no (List.mem_assoc h r.headers) in
          pr "  > %s authorization: %s, x-goog-user-project: %s, key: %s" r.meth
            (has "authorization")
            (has "x-goog-user-project")
            (yes_no (List.mem_assoc "key" (query_of r.target))))
        (F.requests server);
      F.clear server
    in
    let case what ?credentials client =
      let* () =
        show what
          (fun (t : P.Topic.t) -> t.name)
          (fun () -> R.run (R.with_ ?credentials client) get)
      in
      sent ();
      R.return ()
    in
    let token =
      R.client_with ~quota_project:"quota-p" ~base_url (G.Bearer "secret-token")
    in
    let key = R.client_with ~base_url (G.Api_key "secret-key") in
    let fetched = counter () in
    let provided =
      R.provided ~base_url (fun () ->
          ignore (next fetched);
          "provided-token")
    in
    let* () = case "a token and a quota project" token in
    let* () =
      case "a token and a quota project, ~credentials:false" ~credentials:false
        token
    in
    let* () = case "an API key" key in
    let* () = case "an API key, ~credentials:false" ~credentials:false key in
    let* () =
      case "credentials, ~credentials:false" ~credentials:false provided
    in
    pr "tokens fetched: %d" (Atomic.get fetched);
    let* () = case "credentials" provided in
    pr "tokens fetched: %d" (Atomic.get fetched);
    (* No credentials to refuse over plain http to another machine: the
       runner's rule alone, which ~allow_http lifts. *)
    let remote ?credentials ?allow_http what =
      let* r =
        R.catch
          (fun () ->
            R.bind
              (R.run
                 (R.with_ ?credentials
                    (R.client_with ?allow_http
                       ~base_url:"http://emulator.invalid:8085"
                       (G.Bearer "secret-token")))
                 get)
              (fun _ -> R.return "sent"))
          (function
            | Invalid_argument _ -> R.return "refused"
            | G.Error (G.Other (Openapi_runner.Transport m))
              when String.starts_with ~prefix:"plain http to " m ->
                R.return "refused by the runner"
            | G.Error
                (G.Other (Openapi_runner.Transport _ | Openapi_runner.Not_sent _))
              ->
                R.return "sent (no such host)"
            | e -> R.return (Printexc.to_string e))
      in
      pr "%s: %s" what r;
      R.return ()
    in
    let* () = remote "a token, remote http" in
    let* () =
      remote ~credentials:false "a token, remote http, ~credentials:false"
    in
    let* () =
      remote ~credentials:false ~allow_http:true
        "a token, remote http, ~credentials:false ~allow_http:true"
    in
    pr "== redirects";
    F.set_handler server (fun r ->
        if path_of r.target = "/v1/projects/p/topics/t" then
          {
            F.status = 302;
            headers = [ ("location", "/v1/projects/p/topics/moved") ];
            body = "";
          }
        else F.json {|{"name":"projects/p/topics/moved"}|});
    let client = R.client_with ~base_url G.Anonymous in
    let statuses = ref [] in
    let on_response ~status ~headers:_ = statuses := status :: !statuses in
    let redirect what ?follow_redirects () =
      statuses := [];
      let* () =
        show what
          (fun (t : P.Topic.t) -> t.name)
          (fun () -> R.run (R.with_ ?follow_redirects ~on_response client) get)
      in
      pr "  statuses: %s"
        (String.concat " " (List.rev_map string_of_int !statuses));
      show_requests server;
      R.return ()
    in
    let* () = redirect "a 302" () in
    let* () =
      redirect "a 302, ~follow_redirects:false" ~follow_redirects:false ()
    in
    pr "== on_retry";
    let n = counter () in
    F.set_handler server (fun _ ->
        if next n < 2 then
          F.json ~status:503
            {|{"error":{"code":503,"message":"later","status":"UNAVAILABLE"}}|}
        else F.json {|{"name":"t"}|});
    let seen = ref [] in
    let on_retry ~attempt ~delay e = seen := (attempt, delay, e) :: !seen in
    let retried what ~zero client =
      seen := [];
      let* () =
        show what
          (fun (t : P.Topic.t) -> t.name)
          (fun () -> R.run (R.with_ ~on_retry client) get)
      in
      List.iter
        (fun (attempt, delay, e) ->
          pr "  on_retry: attempt %d, delay %s, %s" attempt
            (if zero then if delay = 0. then "0" else "not 0"
             else if delay > 0. && delay < 1. then "> 0"
             else string_of_float delay)
            (Format.asprintf "%a" G.pp_error (G.of_runner_error e)))
        (List.rev !seen);
      F.clear server;
      R.return ()
    in
    let* () =
      retried "a GET, 503 twice" ~zero:false
        (R.client_with ~retries:true ~base_url G.Anonymous)
    in
    F.set_handler server (fun r ->
        match List.assoc_opt "authorization" r.headers with
        | Some "Bearer old" ->
            F.json ~status:401
              {|{"error":{"code":401,"message":"expired","status":"UNAUTHENTICATED"}}|}
        | _ -> F.json {|{"name":"t"}|});
    let tokens = counter () in
    let* () =
      retried "a 401, the token renewed" ~zero:true
        (R.provided ~base_url (fun () ->
             if next tokens = 0 then "old" else "new"))
    in
    pr "== pages: the client's settings on each page";
    F.set_handler server (fun r ->
        F.json (topics_page (List.assoc_opt "pageToken" (query_of r.target))));
    let list = P.Projects.Topics.list ~project:"projects/p" ~page_size:2 () in
    let client = R.client_with ~base_url (G.Bearer "secret-token") in
    let headers = [ ("X-Check", "1") ] in
    let pages_sent () =
      List.iter
        (fun (r : F.request) ->
          pr "  > %s page %s, x-check: %s, authorization: %s" r.meth
            (Option.value ~default:"first"
               (List.assoc_opt "pageToken" (query_of r.target)))
            (Option.value ~default:"-" (List.assoc_opt "x-check" r.headers))
            (yes_no (List.mem_assoc "authorization" r.headers)))
        (F.requests server);
      F.clear server
    in
    let count l = string_of_int (List.length l) in
    let* () =
      show "all ~headers" count (fun () -> R.all (R.with_ ~headers client) list)
    in
    pages_sent ();
    let* () =
      show "fold_pages ~headers" string_of_int (fun () ->
          R.fold_pages (R.with_ ~headers client)
            (fun n (_ : _ G.Page.t) -> R.return (n + 1))
            0 list)
    in
    pages_sent ();
    let* () =
      show "fold_pages_until ~headers, stopped after the first page"
        string_of_int (fun () ->
          R.fold_pages_until (R.with_ ~headers client)
            (fun n (_ : _ G.Page.t) -> R.return (`Stop (n + 1)))
            0 list)
    in
    pages_sent ();
    let* () =
      show "items ~headers" count (fun () ->
          R.first_items (R.with_ ~headers client) 10 list)
    in
    pages_sent ();
    let* () =
      show "all ~credentials:false" count (fun () ->
          R.all (R.with_ ~credentials:false client) list)
    in
    pages_sent ();
    (* The second page answers after the client's timeout (released then,
       1 s at most): the timeout applies to each page. *)
    let current = Atomic.make (Atomic.make true) in
    F.set_handler server (fun r ->
        let token = List.assoc_opt "pageToken" (query_of r.target) in
        (if token = Some "A" then
           let released = Atomic.get current in
           let rec wait n =
             if n > 0 && not (Atomic.get released) then (
               Unix.sleepf 0.005;
               wait (n - 1))
           in
           wait 200);
        F.json (topics_page token));
    let short = R.with_ ~timeout:0.3 ~retry:Openapi_runner.Retry.none client in
    let timed what f =
      Atomic.set current (Atomic.make false);
      let* r =
        R.catch
          (fun () -> R.bind (f ()) (fun _ -> R.return "no timeout"))
          (function
            | G.Error (G.Other (Openapi_runner.Transport _)) ->
                R.return "a transport error (the timeout)"
            | e -> R.return (Printexc.to_string e))
      in
      Atomic.set (Atomic.get current) true;
      pr "%s: %s" what r;
      pages_sent ();
      R.return ()
    in
    let* () = timed "all ~timeout" (fun () -> R.all short list) in
    let* () =
      timed "fold_pages ~timeout" (fun () ->
          R.fold_pages short (fun n (_ : _ G.Page.t) -> R.return (n + 1)) 0 list)
    in
    timed "items ~timeout" (fun () -> R.first_items short 10 list)

  (* A method's apiVersion (Compute's 2026-11-01): x-goog-api-version on
     its request, its next pages and its operation's polls, once; a call's
     header of that name (with_headers, the client's Client.with_ ~headers),
     in any case,
     replaces it, without reaching the polls. *)
  let api_versions server client =
    pr "== api versions (Compute: x-goog-api-version)";
    let shown () =
      List.iter
        (fun (r : F.request) ->
          pr "  > %s %s: x-goog-api-version [%s]" r.meth
            (pct_decode (path_of r.target))
            (String.concat "; "
               (List.filter_map
                  (fun (k, v) ->
                    if k = "x-goog-api-version" then Some v else None)
                  r.headers)))
        (F.requests server);
      F.clear server
    in
    F.set_handler server (fun (r : F.request) ->
        match List.assoc_opt "pageToken" (query_of r.target) with
        | Some _ -> F.json {|{"items":[{"name":"b"}]}|}
        | None when String.ends_with ~suffix:"/zones" (path_of r.target) ->
            F.json {|{"items":[{"name":"a"}],"nextPageToken":"t"}|}
        | None -> F.json {|{"name":"z"}|});
    let get = C.Zones.get ~project:"p" ~zone:"z" () in
    let* _ = R.run client get in
    let* _ =
      R.run client (G.with_headers [ ("X-Goog-Api-Version", "2026-09-01") ] get)
    in
    let* _ =
      R.run (R.with_ ~headers:[ ("X-GOOG-API-VERSION", "v1") ] client) get
    in
    let* _ =
      R.run
        (R.with_ ~headers:[ ("x-goog-api-version", "v1") ] client)
        (G.with_headers [ ("X-Goog-Api-Version", "2026-09-01") ] get)
    in

    pr "zones.get: as generated, with_headers, ?headers, both";
    shown ();
    let* l = R.all client (C.Zones.list ~project:"p" ()) in
    pr "zones.list, two pages: %s"
      (String.concat " "
         (List.map (fun (z : C.Zone.t) -> Option.value ~default:"?" z.name) l));
    shown ();
    let self =
      "https://www.googleapis.com/compute/v1/projects/p/zones/z/operations/op-4"
    in
    let n = counter () in
    F.set_handler server (fun _ ->
        F.json
          (Printf.sprintf
             {|{"kind":"compute#operation","name":"op-4","status":"%s","selfLink":"%s"}|}
             (match next n with 0 -> "PENDING" | 1 -> "RUNNING" | _ -> "DONE")
             self));
    let insert =
      C.Instances.insert ~project:"p" ~zone:"z"
        ~body:(C.Instance.make ~name:"i" ())
        ()
    in
    let wait op =
      let* o = R.run client op in
      let* (o : C.Operation.t) = R.wait ~backoff:fast client o in
      pr "instances.insert, wait: %s"
        (Option.fold ~none:"?" ~some:C.Operation_status.to_string o.status);
      shown ();
      R.return ()
    in
    let* () = wait insert in
    Atomic.set n 0;
    pr "the insert with version v1 (its polls keep the method's):";
    wait (G.with_headers [ ("x-goog-api-version", "v1") ] insert)

  (* Client.project, without credentials: the explicit one, the
     environment's, the quota project. *)
  let projects () =
    pr "== Client.project";
    let show what r =
      pr "%s: %s" what (Option.value ~default:"none" r);
      R.return ()
    in
    Unix.putenv "GCLOUD_PROJECT" "";
    Unix.putenv "GOOGLE_CLOUD_PROJECT" "env-p";
    let* r = R.project_of ~project:"p" ~quota_project:"q" () in
    let* () = show "~project, GOOGLE_CLOUD_PROJECT, ~quota_project" r in
    let* r = R.project_of ~quota_project:"q" () in
    let* () = show "GOOGLE_CLOUD_PROJECT, ~quota_project" r in
    Unix.putenv "GOOGLE_CLOUD_PROJECT" "";
    let* r = R.project_of ~quota_project:"q" () in
    let* () = show "~quota_project" r in
    let* r = R.project_of () in
    show "nothing" r

  (* Client headers (Client.make ~headers): on every request, pages and
     polls included, replacing the operation's (its generated version and
     with_headers'), replaced by a call's ?headers; a User-Agent ignored;
     credentials and the quota project refused. *)
  let client_headers server =
    pr "== client headers";
    let all k (r : F.request) =
      String.concat "; "
        (List.filter_map
           (fun (n, v) -> if n = k then Some v else None)
           r.headers)
    in
    let shown () =
      List.iter
        (fun (r : F.request) ->
          pr "  > %s %s: x-client [%s], x-goog-api-version [%s]%s" r.meth
            (pct_decode (path_of r.target))
            (all "x-client" r)
            (all "x-goog-api-version" r)
            (if List.mem_assoc "authorization" r.headers then ", authorization"
             else ""))
        (F.requests server);
      F.clear server
    in
    F.set_handler server (fun (r : F.request) ->
        let path = path_of r.target in
        match List.assoc_opt "pageToken" (query_of r.target) with
        | Some _ -> F.json {|{"items":[{"name":"b"}]}|}
        | None when String.ends_with ~suffix:"/zones" path ->
            F.json {|{"items":[{"name":"a"}],"nextPageToken":"t"}|}
        | None when String.ends_with ~suffix:"/topics/t" path ->
            F.json {|{"name":"projects/p/topics/t"}|}
        | None -> F.json {|{"name":"z"}|});
    let client =
      R.client_with
        ~headers:
          [
            ("X-Client", "c");
            ("X-Goog-Api-Version", "v1");
            ("User-Agent", "replaced");
          ]
        ~base_url:(F.base_url server) G.Anonymous
    in
    let* _ =
      R.run client (P.Projects.Topics.get ~topic:"projects/p/topics/t" ())
    in
    pr "topics.get (no version of its own), user agent gcloud's: %b"
      (List.exists
         (fun (r : F.request) ->
           match List.assoc_opt "user-agent" r.headers with
           | Some ua -> String.starts_with ~prefix:"gcloud-ocaml/" ua
           | None -> false)
         (F.requests server));
    shown ();
    let* l = R.all client (C.Zones.list ~project:"p" ()) in
    pr "zones.list, two pages: %d zones" (List.length l);
    shown ();
    let get = C.Zones.get ~project:"p" ~zone:"z" () in
    let* _ =
      R.run client (G.with_headers [ ("x-goog-api-version", "2026-09-01") ] get)
    in
    pr "zones.get with_headers 2026-09-01: the client's replace it";
    shown ();
    let* _ =
      R.run
        (R.with_
           ~headers:
             [ ("X-GOOG-API-VERSION", "2026-09-01"); ("x-client", "call") ]
           client)
        get
    in
    pr "zones.get, Client.with_ ~headers: they replace the client's";
    shown ();
    let n = counter () in
    let self =
      "https://www.googleapis.com/compute/v1/projects/p/zones/z/operations/op-5"
    in
    F.set_handler server (fun _ ->
        F.json
          (Printf.sprintf
             {|{"kind":"compute#operation","name":"op-5","status":"%s","selfLink":"%s"}|}
             (match next n with 0 -> "PENDING" | 1 -> "RUNNING" | _ -> "DONE")
             self));
    let* o =
      R.run client
        (C.Instances.insert ~project:"p" ~zone:"z"
           ~body:(C.Instance.make ~name:"i" ())
           ())
    in
    let* (o : C.Operation.t) = R.wait ~backoff:fast client o in
    pr "instances.insert, wait: %s"
      (Option.fold ~none:"?" ~some:C.Operation_status.to_string o.status);
    shown ();
    (* The message without the runner's name. *)
    let message m =
      match String.index_opt m ':' with
      | Some i -> String.trim (String.sub m (i + 1) (String.length m - i - 1))
      | None -> m
    in
    let refused what f =
      let* r =
        R.catch
          (fun () -> R.bind (f ()) (fun _ -> R.return "accepted"))
          (function
            | Invalid_argument m -> R.return ("Invalid_argument: " ^ message m)
            | e -> R.return (Printexc.to_string e))
      in
      pr "%s: %s" what r;
      R.return ()
    in
    let base_url = F.base_url server in
    let* () =
      iter_s
        (fun name ->
          refused ("Client.make ~headers " ^ name) (fun () ->
              R.return
                (R.client_with ~headers:[ (name, "v") ] ~base_url G.Anonymous)))
        [ "Authorization"; "x-goog-api-key"; "X-Goog-User-Project" ]
    in
    let* () =
      refused "Client.of_credentials ~headers authorization" (fun () ->
          R.return
            (R.provided
               ~headers:[ ("authorization", "Bearer x") ]
               ~base_url
               (fun () -> "t")))
    in
    let* () =
      refused "Client.default ~headers authorization (before credentials)"
        (R.default_with ~headers:[ ("authorization", "Bearer x") ])
    in
    let* () =
      refused "Client.with_ ~headers x-goog-user-project" (fun () ->
          R.return
            (R.with_
               ~headers:[ ("x-goog-user-project", "p") ]
               (R.client_with ~base_url G.Anonymous)))
    in
    shown ();
    R.return ()

  (* with_response_body: a body read as it comes (the server writes its
     last chunk once the client has read the first), a non-2xx answer, a
     401 renewed before the first byte; the client's headers. *)
  let response_body server =
    pr "== with_response_body";
    let op = P.Projects.Topics.get ~topic:"projects/p/topics/t" () in
    let base_url = F.base_url server in
    let rec drain read acc =
      let* c = read () in
      match c with None -> R.return acc | Some s -> drain read (acc ^ s)
    in
    let rec until n read acc =
      if String.length acc >= n then R.return acc
      else
        let* c = read () in
        match c with None -> R.return acc | Some s -> until n read (acc ^ s)
    in
    let g = F.gate () in
    let first = "data: {\"n\":1}\n\n" in
    F.set_streaming server (fun _ ->
        Some
          ( 200,
            [ ("Content-Type", "text/event-stream") ],
            [
              F.Data first;
              F.Wait g;
              F.Data "data: {\"n\":2}\n\n";
              F.Data "data: {\"n\":3}\n\n";
            ] ));
    let client =
      R.client_with ~headers:[ ("X-Client", "c") ] ~base_url (G.Bearer "tok")
    in
    let* () =
      R.with_response_body client op (fun status headers read ->
          let* got = until (String.length first) read "" in
          pr "status %d, %s; first: %S, the server past its gate: %b" status
            (Option.value ~default:"-" (List.assoc_opt "content-type" headers))
            got (F.passed g);
          F.open_gate g;
          let* rest = drain read "" in
          pr "then: %S" rest;
          R.return ())
    in
    List.iter
      (fun (r : F.request) ->
        pr "  > %s %s: x-client [%s], authorization %b" r.meth
          (path_of r.target)
          (Option.value ~default:"" (List.assoc_opt "x-client" r.headers))
          (List.assoc_opt "authorization" r.headers = Some "Bearer tok"))
      (F.requests server);
    F.clear server;
    F.set_streaming server (fun _ -> None);
    F.set_handler server (fun _ ->
        F.json ~status:403
          {|{"error":{"code":403,"message":"denied","status":"PERMISSION_DENIED"}}|});
    let called = ref false in
    let* r =
      result (fun () ->
          R.with_response_body client op (fun _ _ _ ->
              called := true;
              R.return ()))
    in
    pr "a 403: %s, f called: %b"
      (match r with Ok () -> "ok" | Error e -> e)
      !called;
    F.clear server;
    let tokens = counter () in
    F.set_handler server (fun _ ->
        F.json ~status:401
          {|{"error":{"code":401,"message":"expired","status":"UNAUTHENTICATED"}}|});
    F.set_streaming server (fun (r : F.request) ->
        if List.assoc_opt "authorization" r.headers = Some "Bearer t1" then None
        else Some (200, [], [ F.Data "renewed" ]));
    let provided =
      R.provided ~base_url (fun () -> Printf.sprintf "t%d" (1 + next tokens))
    in
    let* r =
      result (fun () ->
          R.with_response_body provided op (fun status _ read ->
              let* body = drain read "" in
              R.return (Printf.sprintf "%d %S" status body)))
    in
    pr "a 401, then: %s" (match r with Ok s -> s | Error e -> "error: " ^ e);
    List.iter
      (fun (r : F.request) ->
        pr "  > %s %s: authorization %s" r.meth (path_of r.target)
          (Option.value ~default:"-" (List.assoc_opt "authorization" r.headers)))
      (F.requests server);
    F.clear server;
    F.set_streaming server (fun _ -> None);
    R.return ()

  (* stream_with: openapi-gen's decoders on gcloud's requests, with bodies
     written in pieces (an item given before the rest is sent, chunks cut
     within events), a failing status, a body broken off, the size cap,
     credentials, retries before the body, the idle timeout, and a stream
     stopped the runner's way, the server telling whether the connection
     was closed. Each case shows the items given to on_item, the result or
     the error, whether the decoder was fed and whether its finish was
     called. Bounded: each wait for the server 5 s at most. *)
  let streams server =
    pr "== stream_with";
    let base_url = F.base_url server in
    let client = R.client_with ~base_url G.Anonymous in
    let retrying = R.client_with ~retries:true ~base_url G.Anonymous in
    let n_codec =
      Jsont.Object.map Fun.id
      |> Jsont.Object.mem "n" Jsont.int ~enc:Fun.id
      |> Jsont.Object.finish
    in
    let op =
      G.make ~meth:`GET ~path:"/v1/stream" ~response:(G.Json n_codec) ()
    in
    let event n = Printf.sprintf "data: {\"n\":%d}\n\n" n in
    let sse = [ ("Content-Type", "text/event-stream") ] in
    let serve ?(headers = sse) parts =
      F.set_streaming server (fun _ -> Some (200, headers, parts))
    in
    let error_kind = function
      | G.Error (G.Other (Openapi_runner.Transport _)) -> "transport error"
      | G.Error e -> Format.asprintf "%a" G.pp_error e
      | Invalid_argument m -> "Invalid_argument: " ^ m
      | Failure m -> "Failure " ^ m
      | e -> Printexc.to_string e
    in
    (* The decoder made by [d], noting whether it was fed and whether its
       finish was called. *)
    let fed = ref false and finished = ref false in
    let traced d () =
      let (s : _ Openapi_runner.Stream.t) = d () in
      {
        s with
        feed =
          (fun c ->
            fed := true;
            s.feed c);
        finish =
          (fun () ->
            finished := true;
            s.finish ());
      }
    in
    let summed d =
      traced (fun () -> Openapi_runner.Stream.fold ( + ) 0 (d ()))
    in
    let sse_json ?max_size () =
      Openapi_runner.Stream.sse_json ?max_size ~stop:"[DONE]" n_codec
    in
    let lines ?max_size () =
      Openapi_runner.Stream.json_lines ?max_size n_codec
    in
    let rec until n f =
      if f () || n = 0 then R.return (f ())
      else
        let* () = R.sleep 0.01 in
        until (n - 1) f
    in
    let case name ?(after = fun () -> "") show f =
      fed := false;
      finished := false;
      let seen = ref [] in
      let on_item n =
        seen := n :: !seen;
        R.return ()
      in
      let* r =
        R.catch
          (fun () -> R.bind (f on_item) (fun v -> R.return (Ok v)))
          (fun e -> R.return (Error e))
      in
      let items =
        if !seen = [] then "none"
        else String.concat " " (List.rev_map string_of_int !seen)
      in
      pr "%s: %s; items %s; fed %b, finish %b%s" name
        (match r with Ok v -> show v | Error e -> "error: " ^ error_kind e)
        items !fed !finished (after ());
      F.clear server;
      F.set_streaming server (fun _ -> None);
      R.return ()
    in
    let sum (s, stopped) = Printf.sprintf "sum %d, stopped %b" s stopped in
    let sum_lines (s, ()) = Printf.sprintf "sum %d" s in
    (* The first event given before the server sends the rest (it waits
       at a gate that on_item opens); the rest cut within an event, a CRLF
       across two chunks; [DONE], then an event never given. *)
    let g = F.gate () in
    serve
      [
        F.Data (event 1 ^ "event: two\nda");
        F.Wait g;
        F.Data "ta: {\"n\":2}\r";
        F.Data "\n\r\n";
        F.Data "data: [DONE]\n\n";
        F.Data (event 100);
      ];
    let early = ref false in
    let* () =
      case "server-sent events" sum (fun on_item ->
          R.stream_with client (summed sse_json) op ~on_item:(fun n ->
              if n = 1 then (
                early := not (F.passed g);
                F.open_gate g);
              on_item n))
    in
    pr "  the first item before the rest was sent: %b" !early;
    serve
      ~headers:[ ("Content-Type", "application/jsonl") ]
      [ F.Data "{\"n\":1}\r\n\n{\"n\""; F.Data ":2}\n{\"n\":3}" ];
    let* () =
      case "JSON Lines, the last without a newline" sum_lines (fun on_item ->
          R.stream_with ~on_item client (summed lines) op)
    in
    F.set_handler server (fun _ -> F.json {|{"n":42}|});
    let* () =
      case "~whole, a JSON answer" sum (fun on_item ->
          R.stream_with ~on_item
            ~whole:(fun n -> (n, false))
            client (summed sse_json) op)
    in
    serve [ F.Data (event 1 ^ event 2) ];
    let* () =
      case "~whole, events" sum (fun on_item ->
          R.stream_with ~on_item
            ~whole:(fun n -> (n, false))
            client (summed sse_json) op)
    in

    (* Raising from on_item: the body closed, the exception given. *)
    let closed = F.gate () in
    serve [ F.Data (event 1); F.Until_closed closed; F.Data (event 2) ];
    let* () =
      case "on_item raising" sum (fun _ ->
          R.stream_with client (summed sse_json) op ~on_item:(fun _ ->
              failwith "on_item"))
    in
    let* closed = until 500 (fun () -> F.opened closed) in
    pr "  the connection closed: %b" closed;
    F.set_handler server (fun _ ->
        F.json ~status:403
          {|{"error":{"code":403,"message":"denied","status":"PERMISSION_DENIED"}}|});
    let* () =
      case "a 403" sum (fun on_item ->
          R.stream_with ~on_item client (summed sse_json) op)
    in
    (* Broken off within the second event: not retried, finish not called. *)
    serve [ F.Data (event 1); F.Data "data: {\"n\":2"; F.Cut ];
    let* () =
      case "a body broken off"
        ~after:(fun () ->
          Printf.sprintf "; requests %d" (List.length (F.requests server)))
        sum
        (fun on_item -> R.stream_with ~on_item retrying (summed sse_json) op)
    in
    (* A 503 before the body: retried. *)
    let attempts = counter () in
    F.set_handler server (fun _ ->
        F.json ~status:503
          {|{"error":{"code":503,"message":"later","status":"UNAVAILABLE"}}|});
    F.set_streaming server (fun _ ->
        if next attempts = 0 then None
        else Some (200, sse, [ F.Data (event 1 ^ event 2) ]));
    let* () =
      case "a 503, then the stream"
        ~after:(fun () ->
          Printf.sprintf "; requests %d" (List.length (F.requests server)))
        sum
        (fun on_item -> R.stream_with ~on_item retrying (summed sse_json) op)
    in
    serve [ F.Data "data: {\"n\":\"one\"}\n\n" ];
    let* () =
      case "an event that does not decode" sum (fun on_item ->
          R.stream_with ~on_item client (summed sse_json) op)
    in
    (* Over the cap: the rest sent once the first item has come. *)
    let then_open g on_item n =
      F.open_gate g;
      on_item n
    in
    let g = F.gate () in
    serve
      [ F.Data (event 1); F.Wait g; F.Data ("data: " ^ String.make 100 'x') ];
    let* () =
      case "an event over max_size (64)" sum (fun on_item ->
          R.stream_with ~on_item:(then_open g on_item) client
            (summed (sse_json ~max_size:64))
            op)
    in
    let g = F.gate () in
    serve
      ~headers:[ ("Content-Type", "application/jsonl") ]
      [ F.Data "{\"n\":1}\n"; F.Wait g; F.Data (String.make 100 ' ') ];
    let* () =
      case "a line over max_size (64)" sum_lines (fun on_item ->
          R.stream_with ~on_item:(then_open g on_item) client
            (summed (lines ~max_size:64))
            op)
    in
    (* The client's credentials, or none; an API key. *)
    let bearer = R.client_with ~base_url (G.Bearer "tok") in
    let sent () =
      String.concat ", "
        (List.map
           (fun (r : F.request) ->
             let q = List.sort compare (query_of r.target) in
             Printf.sprintf "authorization %b, query [%s]"
               (List.mem_assoc "authorization" r.headers)
               (String.concat "&" (List.map (fun (k, v) -> k ^ "=" ^ v) q)))
           (F.requests server))
    in
    let after () =
      "; sent: " ^ if F.requests server = [] then "nothing" else sent ()
    in
    serve [ F.Data (event 1) ];
    let* () =
      case "a bearer token" ~after sum (fun on_item ->
          R.stream_with ~on_item bearer (summed sse_json) op)
    in
    serve [ F.Data (event 1) ];
    let* () =
      case "~credentials:false" ~after sum (fun on_item ->
          R.stream_with ~on_item
            (R.with_ ~credentials:false bearer)
            (summed sse_json) op)
    in
    serve [ F.Data (event 1) ];
    let* () =
      case "an API key" ~after sum (fun on_item ->
          R.stream_with ~on_item
            (R.client_with ~base_url (G.Api_key "k"))
            (summed sse_json) op)
    in
    let* () =
      case "a token over plain http" ~after sum (fun on_item ->
          R.stream_with ~on_item
            (R.client_with ~base_url:"http://stream.invalid" (G.Bearer "t"))
            (summed sse_json) op)
    in
    (* The timeout bounds each wait, not the whole stream: three events
       over 1.2 s with a timeout of 1 s, then a stream stalled for longer
       than 0.3 s. *)
    let g1 = F.gate () and g2 = F.gate () in
    serve
      [
        F.Data (event 1);
        F.Wait g1;
        F.Data (event 2);
        F.Wait g2;
        F.Data (event 3);
      ];
    let* () =
      case "~timeout:1., 0.6 s between events" sum (fun on_item ->
          R.stream_with (R.with_ ~timeout:1. client) (summed sse_json) op
            ~on_item:(fun n ->
              let* () = on_item n in
              let* () = R.sleep 0.6 in
              (match n with
              | 1 -> F.open_gate g1
              | 2 -> F.open_gate g2
              | _ -> ());
              R.return ()))
    in
    let stalled = F.gate () in
    serve [ F.Data (event 1); F.Wait stalled; F.Data (event 2) ];
    let* () =
      case "~timeout:0.3, stalled" sum (fun on_item ->
          R.stream_with ~on_item
            (R.with_ ~timeout:0.3 client)
            (summed sse_json) op)
    in
    F.open_gate stalled;
    (* With ~count_pauses:true, on_item's time counts: on_item waits 1 s
       after the first item, the next one sent as it starts, with a timeout
       of 0.3 s; then a body read without pauses (an event every 0.1 s, a
       timeout of 1 s). Only the first case's outcome is shown: whether
       an item that came during the pause is given before the failure
       depends on the runner. *)
    let g = F.gate () in
    serve [ F.Data (event 1); F.Wait g; F.Data (event 2); F.Data (event 3) ];
    let* r =
      R.catch
        (fun () ->
          R.bind
            (R.stream_with ~count_pauses:true (R.with_ ~timeout:0.3 client)
               (summed sse_json) op ~on_item:(fun _ ->
                 F.open_gate g;
                 R.sleep 1.))
            (fun v -> R.return (sum v)))
        (fun e -> R.return ("error: " ^ error_kind e))
    in
    F.open_gate g;
    pr "~timeout:0.3 ~count_pauses:true, on_item waiting 1 s: %s" r;
    F.clear server;
    F.set_streaming server (fun _ -> None);
    serve
      [
        F.Data (event 1);
        F.Sleep 0.1;
        F.Data (event 2);
        F.Sleep 0.1;
        F.Data (event 3);
      ];
    let* () =
      case "~timeout:1. ~count_pauses:true, no pause" sum (fun on_item ->
          R.stream_with ~count_pauses:true ~on_item
            (R.with_ ~timeout:1. client)
            (summed sse_json) op)
    in
    (* Stopped the runner's way once the first item has come. *)
    let stop ~waiting =
      let closed = F.gate () in
      serve [ F.Data (event 1); F.Until_closed closed; F.Data (event 2) ];
      let* s = R.stop_stream ~waiting client (summed sse_json) op in
      let* closed = until 500 (fun () -> F.opened closed) in
      pr "stopped%s: %s, the connection closed: %b"
        (if waiting then ", on_item waiting" else "")
        s closed;
      F.clear server;
      F.set_streaming server (fun _ -> None);
      R.return ()
    in
    let* () = stop ~waiting:false in
    stop ~waiting:true

  (* A deadline for the whole call (~deadline:0.35): during a body that
     keeps moving (an event every 0.1 s, then held until the client closes
     the connection), while on_item waits, before the headers (one request,
     with retries), with_response_body's body; a stream that ends in time,
     a 403 that came in time. The call fails with Deadline, no item comes
     after it, the server sees the connection closed. Bounded: each wait
     for the server 5 s at most, on_item's 10 s. *)
  let stream_deadlines server =
    pr "== stream_with ~deadline";
    let base_url = F.base_url server in
    let client = R.client_with ~base_url G.Anonymous in
    let retrying = R.client_with ~retries:true ~base_url G.Anonymous in
    let n_codec =
      Jsont.Object.map Fun.id
      |> Jsont.Object.mem "n" Jsont.int ~enc:Fun.id
      |> Jsont.Object.finish
    in
    let op =
      G.make ~meth:`GET ~path:"/v1/stream" ~response:(G.Json n_codec) ()
    in
    let event n = Printf.sprintf "data: {\"n\":%d}\n\n" n in
    let sse = [ ("Content-Type", "text/event-stream") ] in
    let decoder () =
      Openapi_runner.Stream.fold ( + ) 0
        (Openapi_runner.Stream.sse_json ~stop:"[DONE]" n_codec)
    in
    let kind = function
      | G.Error (G.Other (Openapi_runner.Deadline _)) -> "Deadline"
      | G.Error (G.Other (Openapi_runner.Transport _)) -> "transport error"
      | G.Error e -> Format.asprintf "%a" G.pp_error e
      | e -> Printexc.to_string e
    in
    let rec until n f =
      if f () || n = 0 then R.return (f ())
      else
        let* () = R.sleep 0.01 in
        until (n - 1) f
    in
    let outcome f =
      R.catch
        (fun () -> R.bind (f ()) (fun _ -> R.return "succeeded?!"))
        (fun e -> R.return (kind e))
    in
    let trickle closed =
      [
        F.Data (event 1);
        F.Sleep 0.1;
        F.Data (event 2);
        F.Sleep 0.1;
        F.Data (event 3);
        F.Sleep 0.1;
        F.Data (event 4);
        F.Until_closed closed;
        F.Data (event 5);
      ]
    in
    let done_ () =
      F.clear server;
      F.set_streaming server (fun _ -> None)
    in
    (* During the body, on_item returning at once or waiting: Lwt and
       Eio cancel a waiting on_item, Async fails once it returns (0.6 s
       later). *)
    let in_body ~waiting =
      let closed = F.gate () in
      F.set_streaming server (fun _ -> Some (200, sse, trickle closed));
      let over = ref false and late = ref 0 and seen = ref 0 in
      let start = Unix.gettimeofday () in
      let* r =
        outcome (fun () ->
            R.stream_with ~deadline:0.35 client decoder op ~on_item:(fun _ ->
                if !over then incr late else incr seen;
                if waiting then R.sleep (if R.cancels_on_item then 10. else 0.6)
                else R.return ()))
      in
      let elapsed = Unix.gettimeofday () -. start in
      over := true;
      let* closed = until 500 (fun () -> F.opened closed) in
      pr
        "during the body%s: %s, items before it: %b, after it: %d%s, the \
         connection closed: %b"
        (if waiting then ", on_item waiting" else "")
        r (!seen > 0) !late
        (if waiting then
           Printf.sprintf ", %s"
             (if elapsed < 0.55 = R.cancels_on_item then
                if R.cancels_on_item then "at once (on_item cancelled)"
                else "once on_item returned"
              else Printf.sprintf "after %.2f s?!" elapsed)
         else "")
        closed;
      done_ ();
      R.return ()
    in
    let* () = in_body ~waiting:false in
    let* () = in_body ~waiting:true in
    (* Before the headers: the answer comes after 1.5 s; no retry. *)
    (* The requests counted once the server has answered (any other
       request it got meanwhile is then logged). *)
    let late what f =
      let answered = Atomic.make false in
      F.set_handler server (fun _ ->
          Unix.sleepf 1.5;
          Atomic.set answered true;
          { F.status = 200; headers = sse; body = event 1 });
      let* r = outcome f in
      let* _ = until 500 (fun () -> Atomic.get answered) in
      let* () = R.sleep 0.2 in
      pr "%s, before the headers: %s, requests: %d" what r
        (List.length (F.requests server));
      done_ ();
      R.return ()
    in
    let* () =
      late "stream_with" (fun () ->
          R.stream_with ~deadline:0.35 retrying decoder op)
    in
    let* () =
      late "with_response_body" (fun () ->
          R.with_response_body ~deadline:0.35 retrying op (fun _ _ _ ->
              R.return ()))
    in
    (* with_response_body's body: read until it fails. *)
    let closed = F.gate () in
    F.set_streaming server (fun _ -> Some (200, sse, trickle closed));
    let rec drain read =
      let* c = read () in
      match c with None -> R.return () | Some _ -> drain read
    in
    let* r =
      outcome (fun () ->
          R.with_response_body ~deadline:0.35 client op (fun _ _ read ->
              drain read))
    in
    let* closed = until 500 (fun () -> F.opened closed) in
    pr "with_response_body, its body: %s, the connection closed: %b" r closed;
    done_ ();
    F.set_streaming server (fun _ ->
        Some (200, sse, [ F.Data (event 1 ^ event 2 ^ "data: [DONE]\n\n") ]));
    let* r =
      R.catch
        (fun () ->
          let* sum, stopped = R.stream_with ~deadline:5. client decoder op in
          R.return (Printf.sprintf "sum %d, stopped %b" sum stopped))
        (fun e -> R.return (kind e))
    in
    pr "ended in time: %s" r;
    done_ ();
    F.set_handler server (fun _ ->
        F.json ~status:403
          {|{"error":{"code":403,"message":"denied","status":"PERMISSION_DENIED"}}|});
    let* r = outcome (fun () -> R.stream_with ~deadline:5. client decoder op) in
    pr "a 403 in time: %s" r;
    done_ ();
    R.return ()

  (* with_stream: the items pulled by the caller, with openapi-gen's
     decoders on gcloud's requests. A body written in pieces (the first
     item read before the rest is sent), left before its end (also while
     a read waits: the server tells whether the connection was closed), a
     failure read again, ~whole, the deadline, the timeout against the
     reader's pauses and against a stalled body, and the retries before
     the first item as the call's verdict says, none after it. Bounded:
     each wait for the server 5 s at most. *)
  let with_streams server =
    pr "== with_stream";
    let base_url = F.base_url server in
    let client = R.client_with ~base_url G.Anonymous in
    let retrying = R.client_with ~retries:true ~base_url G.Anonymous in
    let n_codec =
      Jsont.Object.map Fun.id
      |> Jsont.Object.mem "n" Jsont.int ~enc:Fun.id
      |> Jsont.Object.finish
    in
    let op =
      G.make ~meth:`GET ~path:"/v1/stream" ~response:(G.Json n_codec) ()
    in
    let event n = Printf.sprintf "data: {\"n\":%d}\n\n" n in
    let bad = "data: {\"n\":\"one\"}\n\n" in
    let sse = [ ("Content-Type", "text/event-stream") ] in
    let serve parts =
      F.set_streaming server (fun _ -> Some (200, sse, parts))
    in
    let decoder () =
      Openapi_runner.Stream.fold ( + ) 0
        (Openapi_runner.Stream.sse_json ~stop:"[DONE]" n_codec)
    in
    let kind = function
      | G.Error (G.Other (Openapi_runner.Deadline _)) -> "Deadline"
      | G.Error (G.Other (Openapi_runner.Transport m))
        when String.starts_with ~prefix:"timed out" m ->
          m
      | G.Error (G.Other (Openapi_runner.Transport _)) -> "transport error"
      | G.Error e -> Format.asprintf "%a" G.pp_error e
      | Invalid_argument _ -> "Invalid_argument"
      | e -> Printexc.to_string e
    in
    let attempt f =
      R.catch
        (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
        (fun e -> R.return (Error e))
    in
    let outcome = function Ok s -> s | Error e -> "error: " ^ kind e in
    let rec until n f =
      if f () || n = 0 then R.return (f ())
      else
        let* () = R.sleep 0.01 in
        until (n - 1) f
    in
    let done_ () =
      F.clear server;
      F.set_streaming server (fun _ -> None)
    in
    let requests () = List.length (F.requests server) in
    (* The items until the end or a failure, the reader's pauses [pause]
       after each (and [after n] called before it). *)
    let read ?(pause = 0.) ?(after = ignore) r =
      let rec go acc =
        let* x = attempt (fun () -> R.next r) in
        match x with
        | Ok None -> R.return (List.rev acc, "the end")
        | Ok (Some n) ->
            after n;
            let* () = if pause > 0. then R.sleep pause else R.return () in
            go (n :: acc)
        | Error e -> R.return (List.rev acc, kind e)
      in
      go []
    in
    let items l =
      if l = [] then "none" else String.concat " " (List.map string_of_int l)
    in
    let sum (s, stopped) = Printf.sprintf "sum %d, stopped %b" s stopped in
    (* Pulled: the first item before the rest was sent; the result asked
       for before the end; None at the end, then again. *)
    let g = F.gate () in
    serve
      [
        F.Data (event 1);
        F.Wait g;
        F.Data (event 2 ^ event 3);
        F.Data "data: [DONE]\n\n";
        F.Data (event 100);
      ];
    let* r =
      attempt (fun () ->
          R.with_stream client decoder op (fun r ->
              let* first = R.next r in
              let early = not (F.passed g) in
              let before =
                match R.result r with
                | _ -> "a result?!"
                | exception e -> kind e
              in
              F.open_gate g;
              let* rest, ended = read r in
              let* again = R.next r in
              R.return
                (Printf.sprintf
                   "first %s, before the rest was sent: %b; the result then: \
                    %s; then %s, %s; next again: %s; the result: %s"
                   (match first with Some n -> string_of_int n | None -> "-")
                   early before (items rest) ended
                   (match again with Some _ -> "an item?!" | None -> "None")
                   (sum (R.result r)))))
    in
    pr "pulled: %s" (outcome r);
    done_ ();
    (* Left after the first item, and while a read waits. *)
    let closed = F.gate () in
    serve [ F.Data (event 1); F.Until_closed closed; F.Data (event 2) ];
    let* r =
      attempt (fun () ->
          R.with_stream client decoder op (fun r ->
              let* first = R.next r in
              R.return
                (match first with Some n -> string_of_int n | None -> "-")))
    in
    let* closed = until 500 (fun () -> F.opened closed) in
    pr "left after the first item (%s): the connection closed: %b" (outcome r)
      closed;
    done_ ();
    let closed = F.gate () in
    serve [ F.Data (event 1); F.Until_closed closed; F.Data (event 2) ];
    let* r = attempt (fun () -> R.leave_waiting client decoder op) in
    let* closed = until 500 (fun () -> F.opened closed) in
    pr "left while a read waits: that read %s, the connection closed: %b"
      (outcome r) closed;
    done_ ();
    (* A failure, then the same at each read; ~whole. *)
    serve [ F.Data (event 1 ^ bad ^ event 3) ];
    let* r =
      attempt (fun () ->
          R.with_stream client decoder op (fun r ->
              let* l, e = read r in
              let* again = attempt (fun () -> R.next r) in
              R.return
                (Printf.sprintf "items %s, then %s; read again: %s" (items l) e
                   (match again with
                   | Ok _ -> "no failure?!"
                   | Error e' -> if kind e' = e then "the same" else kind e'))))
    in
    pr "a failure: %s" (outcome r);
    done_ ();
    F.set_handler server (fun _ -> F.json {|{"n":42}|});
    let* r =
      attempt (fun () ->
          R.with_stream
            ~whole:(fun n -> (n, false))
            client decoder op
            (fun r ->
              let* l, e = read r in
              R.return
                (Printf.sprintf "items %s, %s; the result: %s" (items l) e
                   (sum (R.result r)))))
    in
    pr "~whole, a JSON answer: %s" (outcome r);
    done_ ();
    (* ~whole, the JSON answer held after its headers for longer than the
       timeout (at most 5 s): stream_with's, then with_stream's. The
       timeout cuts it. *)
    let held () =
      let g = F.gate () in
      F.set_streaming server (fun _ ->
          Some
            ( 200,
              [ ("Content-Type", "application/json") ],
              [ F.Until_closed g; F.Data {|{"n":42}|} ] ))
    in
    held ();
    let* r1 =
      attempt (fun () ->
          R.stream_with
            ~whole:(fun n -> (n, false))
            (R.with_ ~timeout:0.3 client)
            decoder op)
    in
    done_ ();
    held ();
    let* r2 =
      attempt (fun () ->
          R.with_stream
            ~whole:(fun n -> (n, false))
            (R.with_ ~timeout:0.3 client)
            decoder op
            (fun r ->
              let* _ = R.next r in
              R.return (R.result r)))
    in
    let shown = function Ok v -> sum v | Error e -> "error: " ^ kind e in
    pr "~whole, the answer held, ~timeout:0.3: stream_with: %s; with_stream: %s"
      (shown r1) (shown r2);
    done_ ();
    (* The deadline during a body that keeps moving (an event every 0.1 s,
       then held until the connection is closed). *)
    let closed = F.gate () in
    serve
      [
        F.Data (event 1);
        F.Sleep 0.1;
        F.Data (event 2);
        F.Sleep 0.1;
        F.Data (event 3);
        F.Sleep 0.1;
        F.Data (event 4);
        F.Until_closed closed;
        F.Data (event 5);
      ];
    let seen = ref 0 in
    let* r =
      attempt (fun () ->
          R.with_stream ~deadline:0.35 client decoder op (fun r ->
              let* _, e = read ~after:(fun _ -> incr seen) r in
              R.return e))
    in
    let* closed = until 500 (fun () -> F.opened closed) in
    pr "~deadline:0.35: %s, items before it: %b, the connection closed: %b"
      (match r with Ok e -> e | Error e -> kind e)
      (!seen > 0) closed;
    done_ ();
    (* The timeout against the reader's pauses (1 s after each item, the
       next one sent as the pause starts) and against a stalled body. *)
    let g1 = F.gate () and g2 = F.gate () in
    serve
      [
        F.Data (event 1);
        F.Wait g1;
        F.Data (event 2);
        F.Wait g2;
        F.Data (event 3);
      ];
    let* r =
      attempt (fun () ->
          R.with_stream (R.with_ ~timeout:0.3 client) decoder op (fun r ->
              let* l, e =
                read ~pause:1.
                  ~after:(function
                    | 1 -> F.open_gate g1 | 2 -> F.open_gate g2 | _ -> ())
                  r
              in
              R.return (Printf.sprintf "items %s, %s" (items l) e)))
    in
    F.open_gate g1;
    F.open_gate g2;
    pr "~timeout:0.3, the reader waiting 1 s after each item: %s" (outcome r);
    done_ ();
    (* With ~count_pauses:true, the reader's pauses count: the same body
       and reader time out (Eio cancels f, and the call raises; Lwt and
       Async fail the read); a reader without pauses reads to the end of a
       body that moves every 0.1 s, with a timeout of 1 s. *)
    let g1 = F.gate () and g2 = F.gate () in
    serve
      [
        F.Data (event 1);
        F.Wait g1;
        F.Data (event 2);
        F.Wait g2;
        F.Data (event 3);
      ];
    let* r =
      attempt (fun () ->
          R.with_stream ~count_pauses:true (R.with_ ~timeout:0.3 client)
            decoder op (fun r ->
              let* _, e =
                read ~pause:1.
                  ~after:(function
                    | 1 -> F.open_gate g1 | 2 -> F.open_gate g2 | _ -> ())
                  r
              in
              R.return e))
    in
    F.open_gate g1;
    F.open_gate g2;
    pr "~timeout:0.3 ~count_pauses:true, the reader waiting 1 s: %s"
      (match r with Ok e -> e | Error e -> kind e);
    done_ ();
    serve
      [
        F.Data (event 1);
        F.Sleep 0.1;
        F.Data (event 2);
        F.Sleep 0.1;
        F.Data (event 3);
      ];
    let* r =
      attempt (fun () ->
          R.with_stream ~count_pauses:true (R.with_ ~timeout:1. client)
            decoder op (fun r ->
              let* l, e = read r in
              R.return
                (Printf.sprintf "items %s, %s; the result: %s" (items l) e
                   (sum (R.result r)))))
    in
    pr "~timeout:1. ~count_pauses:true, no pause: %s" (outcome r);
    done_ ();
    (* Eio cancels f, and the call raises; Lwt and Async fail the read. *)
    let stalled = F.gate () in
    serve [ F.Data (event 1); F.Wait stalled; F.Data (event 2) ];
    let seen = ref [] in
    let* r =
      attempt (fun () ->
          R.with_stream (R.with_ ~timeout:0.3 client) decoder op (fun r ->
              let* _, e = read ~after:(fun n -> seen := n :: !seen) r in
              R.return e))
    in
    F.open_gate stalled;
    pr "~timeout:0.3, the body stalled: items %s, then %s"
      (items (List.rev !seen))
      (match r with Ok e -> e | Error e -> kind e);
    done_ ();
    (* Retries before the first item, as the verdict says. *)
    let seen = ref [] in
    let retry_errors e v =
      seen := Printf.sprintf "%s: %s" (runner_error e) (verdict v) :: !seen;
      match e with
      | Openapi_runner.Unexpected { status = 200; _ } | Transport _ ->
          Openapi_runner.Retry.Retry { delay = Some 0.; safe = true }
      | _ -> v
    in
    let verdicts () =
      let l = List.rev !seen in
      seen := [];
      if l = [] then "none" else String.concat ", " l
    in
    let twice first =
      let attempts = counter () in
      F.set_streaming server (fun _ ->
          if next attempts = 0 then Some (200, sse, first)
          else Some (200, sse, [ F.Data (event 1 ^ event 2) ]))
    in
    let case what ?verdict first =
      twice first;
      let* r =
        attempt (fun () ->
            R.with_stream (R.with_ ?verdict retrying) decoder op (fun r ->
                let* l, e = read r in
                R.return (Printf.sprintf "items %s, %s" (items l) e)))
      in
      pr "%s: %s; requests %d; the verdict saw: %s" what (outcome r)
        (requests ()) (verdicts ());
      done_ ();
      R.return ()
    in
    let* () = case "an event that does not decode first" [ F.Data bad ] in
    let* () =
      case "an event that does not decode first, retried by the verdict"
        ~verdict:retry_errors [ F.Data bad ]
    in
    let* () =
      case "broken before the first item" [ F.Data "data: {\"n\""; F.Cut ]
    in
    let* () =
      case "broken before the first item, retried by the verdict"
        ~verdict:retry_errors
        [ F.Data "data: {\"n\""; F.Cut ]
    in
    case "broken after the first item, the verdict retrying"
      ~verdict:retry_errors
      [ F.Data (event 1); F.Data "data: {\"n\""; F.Cut ]

  (* ?verdict on run: a POST answered 503 (Retry-After: 0.05) retried when
     the verdict says the request was not performed, with the server's
     delay; Fail overriding the retry of an idempotent request; a rate
     limit as the verdict sees it; pages. *)
  let verdicts server =
    pr "== ?verdict";
    let base_url = F.base_url server in
    let retrying = R.client_with ~retries:true ~base_url G.Anonymous in
    let n_codec =
      Jsont.Object.map Fun.id
      |> Jsont.Object.mem "n" Jsont.int ~enc:Fun.id
      |> Jsont.Object.finish
    in
    let post = G.make ~meth:`POST ~path:"/v1/x" ~response:(G.Json n_codec) () in
    let get = G.make ~meth:`GET ~path:"/v1/x" ~response:(G.Json n_codec) () in
    let failing ?(status = 503) ?(headers = [ ("Retry-After", "0.05") ]) () =
      let attempts = counter () in
      F.set_handler server (fun _ ->
          if next attempts = 0 then
            F.json ~status ~headers
              (Printf.sprintf
                 {|{"error":{"code":%d,"message":"later","status":"%s"}}|}
                 status
                 (if status = 429 then "RESOURCE_EXHAUSTED" else "UNAVAILABLE"))
          else F.json {|{"n":1}|})
    in
    let seen = ref [] and delays = ref [] in
    let on_retry ~attempt:_ ~delay _ = delays := delay :: !delays in
    let noted f e v =
      seen := Printf.sprintf "%s: %s" (runner_error e) (verdict v) :: !seen;
      f v
    in
    let case what ?verdict op =
      seen := [];
      delays := [];
      let* r =
        result (fun () -> R.run (R.with_ ~on_retry ?verdict retrying) op)
      in

      pr "%s: %s; requests %d; the verdict saw: %s; delays: %s" what
        (match r with Ok n -> Printf.sprintf "ok %d" n | Error e -> e)
        (List.length (F.requests server))
        (match List.rev !seen with [] -> "none" | l -> String.concat ", " l)
        (match List.rev !delays with
        | [] -> "none"
        | l -> String.concat ", " (List.map (Printf.sprintf "%.2f") l));
      F.clear server;
      R.return ()
    in
    let performed_not = function
      | Openapi_runner.Retry.Retry r ->
          Openapi_runner.Retry.Retry { r with safe = true }
      | v -> v
    in
    failing ();
    let* () = case "a POST, a 503" post in
    failing ();
    let* () =
      case "a POST, a 503, the verdict: safe" ~verdict:(noted performed_not)
        post
    in
    failing ();
    let* () = case "a GET, a 503" get in
    failing ();
    let* () =
      case "a GET, a 503, the verdict: Fail"
        ~verdict:(noted (fun _ -> Openapi_runner.Retry.Fail))
        get
    in
    failing ~status:429 ~headers:[ ("Retry-After", "0.02") ] ();
    let* () = case "a POST, a 429" ~verdict:(noted Fun.id) post in
    (* Pages: the verdict of each page's request. *)
    let attempts = counter () in
    F.set_handler server (fun _ ->
        if next attempts = 0 then
          F.json ~status:503
            {|{"error":{"code":503,"message":"later","status":"UNAVAILABLE"}}|}
        else F.json {|{"topics":[{"name":"projects/p/topics/t1"}]}|});
    let* r =
      result (fun () ->
          R.all
            (R.with_ ~verdict:(fun _ _ -> Openapi_runner.Retry.Fail) retrying)
            (P.Projects.Topics.list ~project:"projects/p" ()))
    in
    pr "pages, a 503, the verdict: Fail: %s; requests %d"
      (match r with
      | Ok l -> String.concat " " (List.map (fun (t : P.Topic.t) -> t.name) l)
      | Error e -> e)
      (List.length (F.requests server));
    F.clear server;
    R.return ()

  (* A request that never left this machine (its connection refused, or
     the attempt's timeout ran out while its connection waited for the
     server's HTTP/2 settings) is Not_sent: the runner retries it whatever
     its method, and the caller of a single attempt gets Not_sent, which
     failure_verdict says is safe to send again. A POST that reached the
     server, which did not answer within the timeout, is a Transport
     error: not retried, and not safe to send again. The same on every
     runner: httpc times the attempts. *)
  let unsent server =
    pr "== not sent";
    let n_codec =
      Jsont.Object.map Fun.id
      |> Jsont.Object.mem "n" Jsont.int ~enc:Fun.id
      |> Jsont.Object.finish
    in
    let post = G.make ~meth:`POST ~path:"/v1/x" ~response:(G.Json n_codec) () in
    let retried = ref [] in
    let on_retry ~attempt:_ ~delay:_ e =
      retried := runner_error e :: !retried
    in
    let outcome ?(message = false) f =
      retried := [];
      R.catch
        (fun () -> R.bind (f ()) (fun _ -> R.return "ok"))
        (function
          | G.Error (G.Other e) as x ->
              R.return
                (Printf.sprintf "%s%s, failure_verdict: %s" (runner_error e)
                   (match e with
                   | (Openapi_runner.Transport m | Openapi_runner.Not_sent m)
                     when message ->
                       Printf.sprintf " %S" m
                   | _ -> "")
                   (verdict (G.failure_verdict ~now:0. x)))
          | e -> R.return (Printexc.to_string e))
    in
    let refused, free = F.refusing () in
    let retrying = R.client_with ~retries:true ~base_url:refused G.Anonymous in
    let* r = outcome (fun () -> R.run (R.with_ ~on_retry retrying) post) in
    pr "a POST, its connection refused: %s; retried after: %s" r
      (String.concat ", " (List.rev !retried));
    let* r =
      outcome (fun () ->
          R.run (R.with_ ~retry:G.Retry.none ~on_retry retrying) post)
    in
    pr "the same, one attempt: %s; retries %d" r (List.length !retried);
    let* () =
      R.with_unready (fun unready ->
          let* r =
            outcome ~message:true (fun () ->
                R.run (R.with_ ~timeout:0.3 ~on_retry unready) post)
          in
          pr
            "a POST, its connection not ready within 0.3 s: %s; retried after: \
             %s"
            r
            (String.concat ", " (List.rev !retried));
          let* r =
            outcome ~message:true (fun () ->
                R.run
                  (R.with_ ~timeout:0.3 ~retry:G.Retry.none ~on_retry unready)
                  post)
          in
          pr "the same, one attempt: %s; retries %d" r (List.length !retried);
          R.return ())
    in
    F.clear server;
    F.set_handler server (fun _ -> F.json {|{"n":1}|});
    let* r =
      outcome (fun () ->
          R.run (R.with_ ~base_url:(F.base_url server) retrying) post)
    in
    pr "the same, with_ ~base_url to the server: %s; requests %d" r
      (List.length (F.requests server));
    F.clear server;
    free ();
    F.set_handler server (fun _ ->
        Unix.sleepf 0.6;
        F.json {|{"n":1}|});
    let answering =
      R.client_with ~retries:true ~base_url:(F.base_url server) G.Anonymous
    in
    let* r =
      outcome ~message:true (fun () ->
          R.run (R.with_ ~timeout:0.3 ~on_retry answering) post)
    in
    pr "a POST sent, not answered within 0.3 s: %s; retries %d; requests %d" r
      (List.length !retried)
      (List.length (F.requests server));
    F.clear server;
    R.return ()

  let main server =
    let client = R.client ~base_url:(F.base_url server) in
    let* () = projects () in
    let* () = per_call server in
    let* () = calls server in
    let* () = api_versions server client in
    let* () = client_headers server in
    let* () = response_body server in
    let* () = streams server in
    let* () = stream_deadlines server in
    let* () = with_streams server in
    let* () = verdicts server in
    let* () = unsent server in
    let* () = secrets server in
    let* () = plain_http server in
    let* () = pages server client in
    let* () = retries server client in
    let* () = operations server client in
    let* () = deadlines server client in
    let* () = polls server in
    F.clear server;
    R.return ()
end
