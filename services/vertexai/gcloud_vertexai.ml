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
  m

let model_id m = m.m_id
let location m = m.m_location

let model_name ~project m =
  let project = Option.value ~default:project m.m_project in
  check_id "project" project;
  Printf.sprintf "projects/%s/locations/%s/publishers/%s/models/%s" project
    m.m_location m.m_publisher m.m_id

let empty_request = Api.Generate_content_request.make ()

let endpoint m =
  let op =
    M.generate_content ~model:(model_name ~project:"p" m) ~body:empty_request ()
  in
  Option.value ~default:"" (G.Endpoint.resolve op).base_url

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
    mutable c_busy : bool;
  }

  let create ?system ?config ?tools ?tool_config ?safety ?(history = []) m =
    {
      c_model = m;
      c_settings = settings ?system ?config ?tools ?tool_config ?safety ();
      c_history = List.rev history;
      c_busy = false;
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
    client ->
    model ->
    Api.Content.t list ->
    ('acc -> Response.t -> 'acc io) ->
    'acc ->
    'acc io

  val count_tokens :
    ?system:string ->
    ?tools:Api.Tool.t list ->
    client ->
    model ->
    Api.Content.t list ->
    Api.Count_tokens_response.t io

  val send : client -> Chat.t -> Api.Part.t list -> Response.t io

  val send_stream :
    client ->
    Chat.t ->
    Api.Part.t list ->
    ((unit -> Response.t option io) -> 'a io) ->
    'a io

  type handler = Api.Function_call.t -> (Jsont.json SMap.t, string) result io

  val send_with_functions :
    ?max_rounds:int ->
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
    client ->
    model ->
    string ->
    embedding io

  val embed_texts :
    ?task:task ->
    ?title:string ->
    ?dimensions:int ->
    ?auto_truncate:bool ->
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

(* Bytes of a stream without the end of an event before it fails: no event
   of Gemini's comes near (a chunk is a few KiB; an image's, some MiB). *)
let max_event_bytes = 64 * 1024 * 1024

(* Whether a failure is retried (as Gcloud_media's: the API's rules, for an
   idempotent request): no response, or 408, 429, 5xx; never a 403 but a
   rate limit's. *)
let retryable_status status =
  G.classify ~now:0. ~status ~headers:[] "" <> Openapi_runner.Retry.Fail

let retryable = function
  | G.Error
      (G.Other (Openapi_runner.Transport _ | Openapi_runner.Rate_limited _)) ->
      true
  | G.Error (G.Api ({ code; _ } as a)) ->
      retryable_status code || G.rate_limited_403 a
  | G.Error
      (G.Other
         ( Openapi_runner.Status { status; _ }
         | Openapi_runner.Unexpected { status; _ }
         | Openapi_runner.Api { status; _ } )) ->
      status >= 400 && retryable_status status
  | _ -> false

let retry_after = function
  | G.Error (G.Api a) -> G.Details.retry_delay a
  | G.Error (G.Other (Openapi_runner.Rate_limited { retry_after; _ })) ->
      retry_after
  | _ -> None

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

  (* Generation, the turns as JSON: the response as received and decoded. *)
  let generate_raw client s m turns =
    let* name = resolve client m in
    let* body = guard (fun () -> request_json s turns) in
    let op =
      with_json body (M.generate_content ~model:name ~body:empty_request ())
    in
    let* j =
      R.run ~idempotent:true client { op with G.response = G.Json Jsont.json }
    in
    match decode_response j with Ok r -> R.return r | Error e -> R.fail e

  let generate ?system ?config ?tools ?tool_config ?safety client m contents =
    let s = settings ?system ?config ?tools ?tool_config ?safety () in
    let* turns = guard (fun () -> List.map Turn.of_content contents) in
    let* _, r = generate_raw client s m turns in
    R.return r

  (* The events of an SSE body, as received and decoded: [next ()], [None]
     at its end. *)
  let events read =
    let p = Openapi_runtime.Sse.parser () in
    let queue = Queue.create () in
    let finished = ref false and since_event = ref 0 in
    let rec next () =
      match Queue.take_opt queue with
      | Some (e : Openapi_runtime.Sse.event) -> (
          match G.decode_json Jsont.json e.data with
          | Error m -> R.fail (unexpected ("an event of the stream: " ^ m))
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
              List.iter
                (fun e -> Queue.add e queue)
                (Openapi_runtime.Sse.finish p);
              next ()
          | Some s -> (
              match Openapi_runtime.Sse.feed p s with
              | [] ->
                  since_event := !since_event + String.length s;
                  if !since_event > max_event_bytes then
                    R.fail
                      (unexpected
                         (Printf.sprintf
                            "an event of the stream longer than %d bytes"
                            max_event_bytes))
                  else next ()
              | l ->
                  since_event := 0;
                  List.iter (fun e -> Queue.add e queue) l;
                  next ()))
    in
    next

  (* A stream: [f next] once its first event has arrived, after retries
     before it (none once [f] is called). *)
  let stream_raw client s m turns f =
    let* name = resolve client m in
    let* body = guard (fun () -> request_json s turns) in
    let op =
      with_json body
        (M.stream_generate_content ~model:name ~body:empty_request ())
    in
    let op = { op with G.query = op.G.query @ [ ("alt", "sse") ] } in
    let policy = R.retry_policy client in
    let rec attempt n =
      let delivered = ref false in
      R.catch
        (fun () ->
          R.with_response_body client op (fun _status _headers read ->
              let next = events read in
              let* first = next () in
              delivered := true;
              let first = ref (Some first) in
              f (fun () ->
                  match !first with
                  | Some e ->
                      first := None;
                      R.return e
                  | None -> next ())))
        (fun e ->
          if (not !delivered) && retryable e then
            match
              Openapi_runner.Retry.delay policy ~attempt:n
                ~retry_after:(retry_after e)
            with
            | Some d ->
                let* () = R.sleep client d in
                attempt (n + 1)
            | None -> R.fail e
          else R.fail e)
    in
    attempt 1

  let decoded next () =
    let* e = next () in
    R.return (Option.map snd e)

  let with_stream ?system ?config ?tools ?tool_config ?safety client m contents
      f =
    let s = settings ?system ?config ?tools ?tool_config ?safety () in
    let* turns = guard (fun () -> List.map Turn.of_content contents) in
    stream_raw client s m turns (fun next -> f (decoded next))

  let fold_stream ?system ?config ?tools ?tool_config ?safety client m contents
      f acc =
    with_stream ?system ?config ?tools ?tool_config ?safety client m contents
      (fun next ->
        let rec go acc =
          let* e = next () in
          match e with
          | None -> R.return acc
          | Some r ->
              let* acc = f acc r in
              go acc
        in
        go acc)

  let count_tokens ?system ?(tools = []) client m contents =
    let* name = resolve client m in
    let body =
      Api.Count_tokens_request.make ~contents
        ?system_instruction:
          (Option.map (fun t -> Api.Content.make ~parts:[ text t ] ()) system)
        ~tools ()
    in
    R.run ~idempotent:true client (M.count_tokens ~endpoint:name ~body ())

  (* Conversations *)

  (* One send at a time; the busy mark cleared whatever happens. *)
  let exclusive (c : Chat.t) f =
    if c.c_busy then
      R.fail
        (Invalid_argument "Gcloud_vertexai: a send of this chat is running")
    else (
      c.c_busy <- true;
      R.catch
        (fun () ->
          let* v = f () in
          c.c_busy <- false;
          R.return v)
        (fun e ->
          c.c_busy <- false;
          R.fail e))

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

  (* A send, the chat's mark already taken. *)
  let send_held client (c : Chat.t) parts =
    let* u = guard (fun () -> Turn.user parts) in
    let* j, r =
      generate_raw client c.c_settings c.c_model (List.rev (u :: c.c_history))
    in
    let content, parts = raw_parts j in
    (match model_turn content parts with
    | Some t -> c.c_history <- t :: u :: c.c_history
    | None -> ());
    R.return r

  let send client c parts = exclusive c (fun () -> send_held client c parts)

  let send_stream client (c : Chat.t) parts f =
    exclusive c (fun () ->
        let* u = guard (fun () -> Turn.user parts) in
        let received = ref [] and recorded = ref false in
        stream_raw client c.c_settings c.c_model
          (List.rev (u :: c.c_history))
          (fun next ->
            f (fun () ->
                let* e = next () in
                match e with
                | Some (j, r) ->
                    received := List.rev_append (snd (raw_parts j)) !received;
                    R.return (Some r)
                | None ->
                    (* The end: the turn is complete. *)
                    if not !recorded then (
                      recorded := true;
                      match model_turn None (List.rev !received) with
                      | Some t -> c.c_history <- t :: u :: c.c_history
                      | None -> ());
                    R.return None)))

  type handler = Api.Function_call.t -> (Jsont.json SMap.t, string) result io

  let declared (c : Chat.t) =
    List.concat_map
      (fun (t : Api.Tool.t) ->
        List.map
          (fun (d : Api.Function_declaration.t) -> d.name)
          t.function_declarations)
      c.c_settings.tools

  let answer handlers calls =
    let rec go acc = function
      | [] -> R.return (List.rev acc)
      | (call : Api.Function_call.t) :: rest ->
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
          go
            (function_response ?id:call.id ~name:call.name response :: acc)
            rest
    in
    go [] calls

  let send_with_functions ?(max_rounds = 10) client (c : Chat.t) handlers parts
      =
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
              | _ when n >= max_rounds -> R.return r
              | calls ->
                  let* parts = answer handlers calls in
                  let* r = send_held client c parts in
                  rounds (n + 1) r
            in
            if parts <> [] then
              let* r = send_held client c parts in
              rounds 0 r
            else
              match Chat.pending_calls c with
              | [] ->
                  R.fail
                    (Invalid_argument
                       "Gcloud_vertexai.send_with_functions: nothing to send")
              | calls ->
                  let* parts = answer handlers calls in
                  let* r = send_held client c parts in
                  rounds 1 r)

  (* Embeddings *)

  let embed ?task ?title ?dimensions ?auto_truncate client m s =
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
      R.run ~idempotent:true client (M.embed_content ~model:name ~body ())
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

  let embed_texts ?task ?title ?dimensions ?auto_truncate client m texts =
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
      R.run ~idempotent:true client (M.predict ~endpoint:name ~body ())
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
