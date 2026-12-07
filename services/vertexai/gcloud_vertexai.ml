module G = Gcloud_runtime
module Api = Gcloud_vertexai_api
module M = Api.Projects.Locations.Publishers.Models
module SMap = G.String_map

let invalid fmt = Printf.ksprintf invalid_arg ("Gcloud_vertexai: " ^^ fmt)

(* Models *)

type model = {
  m_project : string option;
  m_location : string;
  m_publisher : string;
  m_id : string;
}

(* One path segment: not empty, no slash, not a dot segment (it would name
   another resource once the request's path is resolved). *)
let check_id what s =
  if s = "" || String.contains s '/' || s = "." || s = ".." then
    invalid "%s %S is not an id" what s

let empty_request = Api.Generate_content_request.make ()

let model_name ~project m =
  let project = Option.value ~default:project m.m_project in
  check_id "project" project;
  Printf.sprintf "projects/%s/locations/%s/publishers/%s/models/%s" project
    m.m_location m.m_publisher m.m_id

let endpoint m =
  let op =
    M.generate_content ~model:(model_name ~project:"p" m) ~body:empty_request ()
  in
  Option.value ~default:"" (G.Endpoint.resolve op).base_url

let model ?project ?(location = "global") ?(publisher = "google") id =
  let m =
    match String.split_on_char '/' id with
    | [ "projects"; p; "locations"; l; "publishers"; g; "models"; m ] ->
        { m_project = Some p; m_location = l; m_publisher = g; m_id = m }
    | [ "publishers"; g; "models"; m ] ->
        {
          m_project = project;
          m_location = location;
          m_publisher = g;
          m_id = m;
        }
    | _ ->
        {
          m_project = project;
          m_location = location;
          m_publisher = publisher;
          m_id = id;
        }
  in
  Option.iter (check_id "project") m.m_project;
  check_id "location" m.m_location;
  check_id "publisher" m.m_publisher;
  check_id "model" m.m_id;
  (* A location with an endpoint (Gcloud_runtime.Endpoint.resolve: listed,
     or a region's name), refused here rather than at the first call. *)
  (match endpoint m with
  | _ -> ()
  | exception Invalid_argument _ ->
      invalid
        "location %S: not global, a location the API lists (eu, us, \
         europe-west1, ...), nor a region's name (L-aiplatform.googleapis.com)"
        m.m_location);
  m

let model_id m = m.m_id
let location m = m.m_location

(* Requests *)

let text s = Api.Part.make ~data:(Text s) ()

let inline_data ~mime_type data =
  Api.Part.make ~data:(Inline_data (Api.Blob.make ~mime_type ~data ())) ()

let file_data ~mime_type uri =
  Api.Part.make
    ~data:(File_data (Api.File_data.make ~mime_type ~file_uri:uri ()))
    ()

let function_response ?id ~name response =
  Api.Part.make
    ~data:
      (Function_response (Api.Function_response.make ?id ~name ~response ()))
    ()

let user parts = Api.Content.make ~role:"user" ~parts ()
let prompt s = [ user [ text s ] ]

let function_tool declarations =
  Api.Tool.make ~function_declarations:declarations ()

let json_config ?schema ?config () =
  let c = Option.value ~default:(Api.Generation_config.make ()) config in
  {
    c with
    Api.Generation_config.response_mime_type = "application/json";
    response_schema =
      (match schema with Some _ -> schema | None -> c.response_schema);
  }

(* Responses *)

module Response = struct
  type t = Api.Generate_content_response.t

  let first (r : t) : Api.Candidate.t option =
    match r.candidates with c :: _ -> Some c | [] -> None

  let parts r : Api.Part.t list =
    match first r with
    | Some { content = Some c; _ } -> c.parts
    | Some { content = None; _ } | None -> []

  let texts ~thought r =
    String.concat ""
      (List.filter_map
         (fun (p : Api.Part.t) ->
           match p.data with
           | Some (Text s) when p.thought = thought -> Some s
           | _ -> None)
         (parts r))

  let text r = texts ~thought:false r
  let thoughts r = texts ~thought:true r

  let function_calls r =
    List.filter_map
      (fun (p : Api.Part.t) ->
        match p.data with Some (Function_call c) -> Some c | _ -> None)
      (parts r)

  let finish_reason r =
    match first r with
    | Some { finish_reason = FINISH_REASON_UNSPECIFIED; _ } | None -> None
    | Some c -> Some c.finish_reason

  let usage (r : t) = r.usage_metadata

  let blocked (r : t) =
    match r.prompt_feedback with
    | Some { block_reason = BLOCKED_REASON_UNSPECIFIED; _ } | None -> None
    | Some f -> Some (f.block_reason, f.block_reason_message)
end

(* JSON values *)

let mems = function Jsont.Object (m, _) -> Some m | _ -> None

let member n j =
  match mems j with
  | None -> None
  | Some m -> Option.map snd (Jsont.Json.find_mem n m)

let jobject l =
  Jsont.Json.object'
    (List.map (fun (n, v) -> Jsont.Json.mem (Jsont.Json.name n) v) l)

let encode codec v =
  match Jsont.Json.encode' codec v with
  | Ok j -> j
  | Error e -> invalid "cannot encode: %s" (G.json_error e)

let unexpected reason =
  G.Error
    (G.Other (Openapi_runner.Unexpected { status = 200; reason; body = "" }))

(* Conversations *)

module Turn = struct
  type t = Jsont.json

  let of_content c = encode Api.Content.jsont c
  let user parts = of_content (Api.Content.make ~role:"user" ~parts ())

  let role t =
    match member "role" t with Some (Jsont.String (s, _)) -> s | _ -> "user"

  let content t =
    match Jsont.Json.decode' Api.Content.jsont t with
    | Ok c -> c
    | Error e -> invalid "a turn that does not decode: %s" (G.json_error e)

  let text t =
    String.concat ""
      (List.filter_map
         (fun (p : Api.Part.t) ->
           match p.data with
           | Some (Text s) when not p.thought -> Some s
           | _ -> None)
         (content t).parts)

  let to_json t = t

  let of_json j =
    match member "parts" j with
    | Some (Jsont.Array _) -> Ok j
    | _ -> Error "a turn is an object with parts"
end

type settings = {
  system : string option;
  config : Api.Generation_config.t option;
  tools : Api.Tool.t list;
  tool_config : Api.Tool_config.t option;
  safety : Api.Safety_setting.t list;
}

let settings ?system ?config ?(tools = []) ?tool_config ?(safety = []) () =
  { system; config; tools; tool_config; safety }

(* The request's JSON: the settings encoded by the generated codec, and
   the turns as they are (raw for the model's). *)
let request_json s (turns : Turn.t list) =
  let r =
    Api.Generate_content_request.make
      ?system_instruction:
        (Option.map (fun t -> Api.Content.make ~parts:[ text t ] ()) s.system)
      ?generation_config:s.config ~tools:s.tools ?tool_config:s.tool_config
      ~safety_settings:s.safety ()
  in
  match encode Api.Generate_content_request.jsont r with
  | Jsont.Object (m, meta) ->
      Jsont.Object
        ( Jsont.Json.mem (Jsont.Json.name "contents") (Jsont.Json.list turns)
          :: m,
          meta )
  | j -> j

module Chat = struct
  type t = {
    c_model : model;
    c_settings : settings;
    mutable c_history : Turn.t list;  (** Newest first. *)
    c_busy : bool Atomic.t;
    mutable c_answers : (Turn.t * Api.Part.t list) option;
        (** The answers computed for the first calls of a model's turn (the
            history's head, physically), not yet accepted by the server. *)
  }

  let create ?system ?config ?tools ?tool_config ?safety ?(history = []) m =
    {
      c_model = m;
      c_settings = settings ?system ?config ?tools ?tool_config ?safety ();
      c_history = List.rev history;
      c_busy = Atomic.make false;
      c_answers = None;
    }

  let history c = List.rev c.c_history
  let model c = c.c_model

  let pending_calls c =
    match c.c_history with
    | t :: _ when Turn.role t = "model" ->
        List.filter_map
          (fun (p : Api.Part.t) ->
            match p.data with Some (Function_call c) -> Some c | _ -> None)
          (Turn.content t).parts
    | _ -> []
end

(* Embeddings *)

type embedding = {
  values : float array;
  truncated : bool;
  token_count : int option;
}

type task =
  | Retrieval_query
  | Retrieval_document
  | Semantic_similarity
  | Classification
  | Clustering
  | Question_answering
  | Fact_verification
  | Code_retrieval_query

let task_name = function
  | Retrieval_query -> "RETRIEVAL_QUERY"
  | Retrieval_document -> "RETRIEVAL_DOCUMENT"
  | Semantic_similarity -> "SEMANTIC_SIMILARITY"
  | Classification -> "CLASSIFICATION"
  | Clustering -> "CLUSTERING"
  | Question_answering -> "QUESTION_ANSWERING"
  | Fact_verification -> "FACT_VERIFICATION"
  | Code_retrieval_query -> "CODE_RETRIEVAL_QUERY"

(* A prediction of the text embedding models (Google's documentation of
   text-embedding-005; live, dev/notes/vertex.md): {"embeddings":
   {"values": [...], "statistics": {"token_count": n, "truncated": b}}}. *)
let prediction_jsont =
  let statistics =
    Jsont.Object.map (fun t n -> (t, n))
    |> Jsont.Object.opt_mem "truncated" Jsont.bool ~enc:(fun (t, _) -> t)
    |> Jsont.Object.opt_mem "token_count" Jsont.number ~enc:(fun (_, n) -> n)
    |> Jsont.Object.skip_unknown |> Jsont.Object.finish
  in
  let embeddings =
    Jsont.Object.map (fun values s -> (values, s))
    |> Jsont.Object.mem "values" (Jsont.list Jsont.number) ~enc:fst
    |> Jsont.Object.opt_mem "statistics" statistics ~enc:snd
    |> Jsont.Object.skip_unknown |> Jsont.Object.finish
  in
  Jsont.Object.map (fun (values, s) ->
      let truncated, tokens =
        match s with Some (t, n) -> (t, n) | None -> (None, None)
      in
      {
        values = Array.of_list values;
        truncated = Option.value ~default:false truncated;
        token_count = Option.map int_of_float tokens;
      })
  |> Jsont.Object.mem "embeddings" embeddings ~enc:(fun e ->
      (Array.to_list e.values, None))
  |> Jsont.Object.skip_unknown |> Jsont.Object.finish

(* Runners *)

module type RUNNER = sig
  include G.RUNNER

  val default_project : client -> string option io
  val retry_policy : client -> Openapi_runner.Retry.t
end

module type S = sig
  type 'a io
  type client

  val generate :
    ?system:string ->
    ?config:Api.Generation_config.t ->
    ?tools:Api.Tool.t list ->
    ?tool_config:Api.Tool_config.t ->
    ?safety:Api.Safety_setting.t list ->
    ?timeout:float ->
    client ->
    model ->
    Api.Content.t list ->
    Response.t io

  val with_stream :
    ?system:string ->
    ?config:Api.Generation_config.t ->
    ?tools:Api.Tool.t list ->
    ?tool_config:Api.Tool_config.t ->
    ?safety:Api.Safety_setting.t list ->
    ?timeout:float ->
    client ->
    model ->
    Api.Content.t list ->
    ((unit -> Response.t option io) -> 'a io) ->
    'a io

  val fold_stream :
    ?system:string ->
    ?config:Api.Generation_config.t ->
    ?tools:Api.Tool.t list ->
    ?tool_config:Api.Tool_config.t ->
    ?safety:Api.Safety_setting.t list ->
    ?timeout:float ->
    client ->
    model ->
    Api.Content.t list ->
    ('acc -> Response.t -> 'acc io) ->
    'acc ->
    'acc io

  val count_tokens :
    ?system:string ->
    ?tools:Api.Tool.t list ->
    ?timeout:float ->
    client ->
    model ->
    Api.Content.t list ->
    Api.Count_tokens_response.t io

  val send :
    ?timeout:float -> client -> Chat.t -> Api.Part.t list -> Response.t io

  val send_stream :
    ?timeout:float ->
    client ->
    Chat.t ->
    Api.Part.t list ->
    ((unit -> Response.t option io) -> 'a io) ->
    'a io

  type handler = Api.Function_call.t -> (Jsont.json SMap.t, string) result io

  val send_with_functions :
    ?max_rounds:int ->
    ?timeout:float ->
    client ->
    Chat.t ->
    (string * handler) list ->
    Api.Part.t list ->
    Response.t io

  val embed :
    ?task:task ->
    ?title:string ->
    ?dimensions:int ->
    ?auto_truncate:bool ->
    ?timeout:float ->
    client ->
    model ->
    string ->
    embedding io

  val embed_texts :
    ?task:task ->
    ?title:string ->
    ?dimensions:int ->
    ?auto_truncate:bool ->
    ?timeout:float ->
    client ->
    model ->
    string list ->
    embedding list io

  val resolve : client -> model -> string io
end

(* An event's JSON with an [error] member (or an array whose first element
   has one: a stream's error without alt=sse): the status the stream ends
   with, answered 200 (as Firestore's run_stream reads them). *)
let stream_error j =
  let has_error j =
    match mems j with
    | Some m -> List.exists (fun ((n, _), _) -> n = "error") m
    | None -> false
  in
  let j = match j with Jsont.Array (j :: _, _) -> j | j -> j in
  if not (has_error j) then None
  else
    match Jsont.Json.decode' G.api_error_jsont j with
    | Ok e -> Some (G.Error (Api e))
    | Error e ->
        Some
          (unexpected ("an error in the stream, not read: " ^ G.json_error e))

(* An event (or a response) as received and decoded. *)
let decode_response j =
  match stream_error j with
  | Some e -> Error e
  | None -> (
      match Jsont.Json.decode' Api.Generate_content_response.jsont j with
      | Ok r -> Ok (j, r)
      | Error e -> Error (unexpected (G.json_error e)))

(* The parts of the first candidate's content, as received. *)
let raw_parts j =
  match member "candidates" j with
  | Some (Jsont.Array (c :: _, _)) -> (
      match member "content" c with
      | Some content -> (
          match member "parts" content with
          | Some (Jsont.Array (l, _)) -> (Some content, l)
          | _ -> (Some content, []))
      | None -> (None, []))
  | _ -> (None, [])

(* Bytes of a stream after the end of its last event (what the parser
   holds) before it fails: no event of Gemini's comes near (a chunk is a few
   KiB; an image's, some MiB). *)
let max_event_bytes = 16 * 1024 * 1024

exception Event_too_long

(* A generation's default timeout, per attempt: the wait for the response
   (a non-streamed generation's whole), then for each read of a stream. *)
let generation_timeout = 600.

let has_function_responses parts =
  List.exists
    (fun (p : Api.Part.t) ->
      match p.data with Some (Function_response _) -> true | _ -> false)
    parts

(* The HTTP status of a failure, if it is one. *)
let status_of = function
  | G.Error (G.Api { code; _ }) -> Some code
  | G.Error
      (G.Other
         ( Openapi_runner.Status { status; _ }
         | Openapi_runner.Unexpected { status; _ }
         | Openapi_runner.Api { status; _ } )) ->
      Some status
  | _ -> None

(* Whether a generation that failed before anything was delivered is sent
   again, and after what delay: only when the server said it did not do
   the work (a rate limit: 429, a rate limit's 403; 503 UNAVAILABLE; 408),
   never after a transport error or a timeout, nor another 5xx: the
   request may have reached the model, and a generation is billed. The
   delay as the client's rules give it (Retry-After, RetryInfo). *)
let not_performed ~now ~headers e =
  match G.failure_verdict ~now ~headers e with
  | Rate_limit { delay; _ } | Retry { delay; safe = true } -> Some delay
  | Retry { delay; safe = false } -> (
      match status_of e with Some (408 | 503) -> Some delay | _ -> None)
  | Fail -> None

module Make (R : RUNNER) = struct
  type 'a io = 'a R.io
  type client = R.client

  let ( let* ) = R.bind
  let guard f = match f () with v -> R.return v | exception e -> R.fail e

  let resolve client m =
    match m.m_project with
    | Some p -> guard (fun () -> model_name ~project:p m)
    | None -> (
        let* p = R.default_project client in
        match p with
        | None ->
            R.fail
              (Invalid_argument
                 "Gcloud_vertexai: no project given, and the client knows none")
        | Some p -> guard (fun () -> model_name ~project:p m))

  let with_json body (op : _ G.op) =
    { op with G.body = Some (G.Json_body (Jsont.json, body)) }

  (* A generation's request: [f delivered status headers read] with its
     response, sent again (not_performed) while it fails before [f] sets
     [delivered]. *)
  let generation ?(timeout = generation_timeout) client op f =
    let policy = R.retry_policy client in
    let rec attempt n =
      let delivered = ref false and failed = ref [] in
      let on_response ~status ~headers =
        failed := if status >= 400 then headers else []
      in
      R.catch
        (fun () ->
          R.with_response_body ~timeout ~on_response client op (f delivered))
        (fun e ->
          if !delivered then R.fail e
          else
            match not_performed ~now:(R.now client) ~headers:!failed e with
            | None -> R.fail e
            | Some retry_after -> (
                match
                  Openapi_runner.Retry.delay policy ~attempt:n ~retry_after
                with
                | Some d ->
                    let* () = R.sleep client d in
                    attempt (n + 1)
                | None -> R.fail e))
    in
    attempt 1

  (* Generation, the turns as JSON: the response as received and decoded. *)
  let generate_raw ?timeout client s m turns =
    let* name = resolve client m in
    let* body = guard (fun () -> request_json s turns) in
    let op =
      with_json body (M.generate_content ~model:name ~body:empty_request ())
    in
    let* text =
      generation ?timeout client op (fun _ _ _ read ->
          let b = Buffer.create 4096 in
          let rec loop () =
            let* c = read () in
            match c with
            | None -> R.return (Buffer.contents b)
            | Some c ->
                Buffer.add_string b c;
                loop ()
          in
          loop ())
    in
    match G.decode_json Jsont.json text with
    | Error m -> R.fail (unexpected m)
    | Ok j -> (
        match decode_response j with Ok r -> R.return r | Error e -> R.fail e)

  let generate ?system ?config ?tools ?tool_config ?safety ?timeout client m
      contents =
    let s = settings ?system ?config ?tools ?tool_config ?safety () in
    let* turns = guard (fun () -> List.map Turn.of_content contents) in
    let* _, r = generate_raw ?timeout client s m turns in
    R.return r

  (* The events of an SSE body, as received and decoded: [next ()], [None]
     at its end; after a failure, every [next ()] fails with it. *)
  let events read =
    let module Sse = Openapi_runtime.Sse in
    let p = Sse.parser () in
    (* Each event, and whether the body ended in it (no blank line). *)
    let queue = Queue.create () in
    let finished = ref false and failure = ref None in
    (* The bytes fed since the end of the last event: fed a line at a time,
       an event ends with a part, so that this is what the parser holds,
       and the cap is checked before it grows. *)
    let pending = ref 0 in
    let feed_part s a b =
      if !pending + (b - a) > max_event_bytes then raise Event_too_long;
      match
        Sse.feed p
          (if a = 0 && b = String.length s then s else String.sub s a (b - a))
      with
      | [] -> pending := !pending + (b - a)
      | l ->
          pending := 0;
          List.iter (fun e -> Queue.add (e, false) queue) l
    in
    let feed s =
      let n = String.length s in
      let rec go start i =
        if i >= n then (if start < n then feed_part s start n)
        else
          match s.[i] with
          | '\n' ->
              feed_part s start (i + 1);
              go (i + 1) (i + 1)
          | '\r' when i + 1 < n && s.[i + 1] = '\n' ->
              feed_part s start (i + 2);
              go (i + 2) (i + 2)
          | '\r' ->
              feed_part s start (i + 1);
              go (i + 1) (i + 1)
          | _ -> go start (i + 1)
      in
      go 0 0
    in
    (* An event whose data is empty or blanks ([data:] and a blank line, a
       keep-alive) carries no response: skipped. *)
    let blank =
      String.for_all (function ' ' | '\t' | '\n' | '\r' -> true | _ -> false)
    in
    let rec next () =
      match Queue.take_opt queue with
      | Some ((e : Sse.event), _) when blank e.data -> next ()
      | Some ((e : Sse.event), unterminated) -> (
          match G.decode_json Jsont.json e.data with
          | Error m ->
              R.fail
                (unexpected
                   (if unterminated then
                      "the stream ended in the middle of an event: " ^ m
                    else "an event of the stream: " ^ m))
          | Ok j -> (
              match decode_response j with
              | Ok r -> R.return (Some r)
              | Error e -> R.fail e))
      | None when !finished -> R.return None
      | None -> (
          let* chunk = read () in
          match chunk with
          | None ->
              finished := true;
              List.iter (fun e -> Queue.add (e, true) queue) (Sse.finish p);
              next ()
          | Some s -> (
              match feed s with
              | () -> next ()
              | exception Event_too_long ->
                  R.fail
                    (unexpected
                       (Printf.sprintf
                          "an event of the stream longer than %d bytes"
                          max_event_bytes))))
    in
    fun () ->
      match !failure with
      | Some e -> R.fail e
      | None ->
          R.catch next (fun e ->
              failure := Some e;
              R.fail e)

  (* A stream: [f next] once its first event has arrived, after retries
     before it (none once [f] is called). *)
  let stream_raw ?timeout client s m turns f =
    let* name = resolve client m in
    let* body = guard (fun () -> request_json s turns) in
    let op =
      with_json body
        (M.stream_generate_content ~model:name ~body:empty_request ())
    in
    let op = { op with G.query = op.G.query @ [ ("alt", "sse") ] } in
    generation ?timeout client op (fun delivered _status _headers read ->
        let next = events read in
        let* first = next () in
        delivered := true;
        let first = ref (Some first) in
        f (fun () ->
            match !first with
            | Some e ->
                first := None;
                R.return e
            | None -> next ()))

  let decoded next () =
    let* e = next () in
    R.return (Option.map snd e)

  let with_stream ?system ?config ?tools ?tool_config ?safety ?timeout client m
      contents f =
    let s = settings ?system ?config ?tools ?tool_config ?safety () in
    let* turns = guard (fun () -> List.map Turn.of_content contents) in
    stream_raw ?timeout client s m turns (fun next -> f (decoded next))

  let fold_stream ?system ?config ?tools ?tool_config ?safety ?timeout client m
      contents f acc =
    with_stream ?system ?config ?tools ?tool_config ?safety ?timeout client m
      contents (fun next ->
        let rec go acc =
          let* e = next () in
          match e with
          | None -> R.return acc
          | Some r ->
              let* acc = f acc r in
              go acc
        in
        go acc)

  let count_tokens ?system ?(tools = []) ?timeout client m contents =
    let* name = resolve client m in
    let body =
      Api.Count_tokens_request.make ~contents
        ?system_instruction:
          (Option.map (fun t -> Api.Content.make ~parts:[ text t ] ()) system)
        ~tools ()
    in
    R.run ?timeout ~idempotent:true client
      (M.count_tokens ~endpoint:name ~body ())

  (* Conversations *)

  (* One send at a time (the mark taken atomically); the mark released
     however the send ends, cancellation included. *)
  let exclusive (c : Chat.t) f =
    if not (Atomic.compare_and_set c.c_busy false true) then
      R.fail
        (Invalid_argument "Gcloud_vertexai: a send of this chat is running")
    else R.protect ~finally:(fun () -> Atomic.set c.c_busy false) f

  let model_turn content parts =
    match (content, parts) with
    | _, [] -> None
    | Some (Jsont.Object _ as c), _ -> Some c
    | _ ->
        Some
          (jobject
             [
               ("role", Jsont.Json.string "model");
               ("parts", Jsont.Json.list parts);
             ])

  (* An exchange the server answered: the user's turn and the model's, or
     the user's alone if it carries function answers (they were accepted:
     sending them again would answer the calls twice); else nothing. *)
  let record (c : Chat.t) parts u model =
    match model with
    | Some t ->
        c.c_history <- t :: u :: c.c_history;
        c.c_answers <- None
    | None when has_function_responses parts ->
        c.c_history <- u :: c.c_history;
        c.c_answers <- None
    | None -> ()

  (* A send, the chat's mark already taken. *)
  let send_held ?timeout client (c : Chat.t) parts =
    let* u = guard (fun () -> Turn.user parts) in
    let* j, r =
      generate_raw ?timeout client c.c_settings c.c_model
        (List.rev (u :: c.c_history))
    in
    let content, raw = raw_parts j in
    record c parts u (model_turn content raw);
    R.return r

  let send ?timeout client c parts =
    exclusive c (fun () -> send_held ?timeout client c parts)

  (* The turns are recorded when [f]'s result is determined (however: a
     result, a failure, a cancellation), if the stream was complete (a
     chunk with a finish reason, or the end, delivered) and no failure was
     seen. *)
  let send_stream ?timeout client (c : Chat.t) parts f =
    exclusive c (fun () ->
        let* u = guard (fun () -> Turn.user parts) in
        let received = ref [] and complete = ref false and failed = ref false in
        let finally () =
          if !complete && not !failed then
            record c parts u (model_turn None (List.rev !received))
        in
        stream_raw ?timeout client c.c_settings c.c_model
          (List.rev (u :: c.c_history))
          (fun next ->
            R.protect ~finally (fun () ->
                f (fun () ->
                    let* e =
                      R.catch next (fun e ->
                          failed := true;
                          R.fail e)
                    in
                    match e with
                    | Some (j, r) ->
                        received :=
                          List.rev_append (snd (raw_parts j)) !received;
                        if Response.finish_reason r <> None then
                          complete := true;
                        R.return (Some r)
                    | None ->
                        complete := true;
                        R.return None))))

  type handler = Api.Function_call.t -> (Jsont.json SMap.t, string) result io

  let declared (c : Chat.t) =
    List.concat_map
      (fun (t : Api.Tool.t) ->
        List.map
          (fun (d : Api.Function_declaration.t) -> d.name)
          t.function_declarations)
      c.c_settings.tools

  let answer_one handlers (call : Api.Function_call.t) =
    let* result =
      match List.assoc_opt call.name handlers with
      | Some h -> h call
      | None -> R.return (Error ("unknown function: " ^ call.name))
    in
    let response =
      match result with
      | Ok r -> r
      | Error m -> SMap.singleton "error" (Jsont.Json.string m)
    in
    R.return (function_response ?id:call.id ~name:call.name response)

  let rec drop n l =
    match l with _ :: rest when n > 0 -> drop (n - 1) rest | _ -> l

  (* The answers to the calls of the history's last turn, in order: those
     an earlier attempt computed (kept in the chat), then the handlers' of
     the others, each kept as soon as it is computed; sent in one turn. *)
  let answer_pending ?timeout client (c : Chat.t) handlers =
    let head = List.hd c.c_history in
    let calls = Chat.pending_calls c in
    let kept =
      match c.c_answers with Some (t, l) when t == head -> l | _ -> []
    in
    let rec go acc = function
      | [] -> R.return (List.rev acc)
      | call :: rest ->
          let* a = answer_one handlers call in
          let acc = a :: acc in
          c.c_answers <- Some (head, List.rev acc);
          go acc rest
    in
    let* answers = go (List.rev kept) (drop (List.length kept) calls) in
    send_held ?timeout client c answers

  let send_with_functions ?(max_rounds = 10) ?timeout client (c : Chat.t)
      handlers parts =
    match
      List.filter (fun n -> not (List.mem_assoc n handlers)) (declared c)
    with
    | n :: _ ->
        R.fail
          (Invalid_argument
             ("Gcloud_vertexai.send_with_functions: no handler for " ^ n))
    | [] ->
        (* The chat's mark held throughout, handlers included: no other
           turn between the calls and their answers. *)
        exclusive c (fun () ->
            let rec rounds n (r : Response.t) =
              match Response.function_calls r with
              | [] -> R.return r
              | _ when n >= max_rounds || Chat.pending_calls c = [] ->
                  R.return r
              | _ ->
                  let* r = answer_pending ?timeout client c handlers in
                  rounds (n + 1) r
            in
            if parts <> [] then
              let* r = send_held ?timeout client c parts in
              rounds 0 r
            else
              match Chat.pending_calls c with
              | [] ->
                  R.fail
                    (Invalid_argument
                       "Gcloud_vertexai.send_with_functions: nothing to send")
              | _ ->
                  let* r = answer_pending ?timeout client c handlers in
                  rounds 1 r)

  (* Embeddings *)

  let embed ?task ?title ?dimensions ?auto_truncate ?timeout client m s =
    let* name = resolve client m in
    let body =
      Api.Embed_content_request.make
        ~content:(user [ text s ])
        ~embed_content_config:
          (Api.Embed_content_request_embed_content_config.make
             ?task_type:
               (Option.map
                  (fun t ->
                    Api.Embed_content_request_embed_content_config_task_type
                    .of_string (task_name t))
                  task)
             ?title ?output_dimensionality:dimensions ?auto_truncate ())
        ()
    in
    let* (r : Api.Embed_content_response.t) =
      R.run ?timeout ~idempotent:true client
        (M.embed_content ~model:name ~body ())
    in
    R.return
      {
        values =
          (match r.embedding with
          | Some e -> Array.of_list e.values
          | None -> [||]);
        truncated = r.truncated;
        token_count =
          Option.map
            (fun (u : Api.Usage_metadata.t) -> u.prompt_token_count)
            r.usage_metadata;
      }

  let embed_texts ?task ?title ?dimensions ?auto_truncate ?timeout client m
      texts =
    let* name = resolve client m in
    let opt n f = function None -> [] | Some v -> [ (n, f v) ] in
    let instance s =
      jobject
        (("content", Jsont.Json.string s)
         :: opt "task_type" (fun t -> Jsont.Json.string (task_name t)) task
        @ opt "title" Jsont.Json.string title)
    in
    let parameters =
      match
        opt "outputDimensionality" Jsont.Json.int dimensions
        @ opt "autoTruncate" Jsont.Json.bool auto_truncate
      with
      | [] -> None
      | l -> Some (jobject l)
    in
    let body =
      Api.Predict_request.make ~instances:(List.map instance texts) ?parameters
        ()
    in
    let* (r : Api.Predict_response.t) =
      R.run ?timeout ~idempotent:true client (M.predict ~endpoint:name ~body ())
    in
    let rec decode acc = function
      | [] -> R.return (List.rev acc)
      | p :: rest -> (
          match Jsont.Json.decode' prediction_jsont p with
          | Ok e -> decode (e :: acc) rest
          | Error e ->
              R.fail (unexpected ("an embedding prediction: " ^ G.json_error e))
          )
    in
    if List.length r.predictions <> List.length texts then
      R.fail
        (unexpected
           (Printf.sprintf "%d predictions for %d texts"
              (List.length r.predictions)
              (List.length texts)))
    else decode [] r.predictions
end
