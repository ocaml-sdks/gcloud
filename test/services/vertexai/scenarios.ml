(* Gcloud_vertexai against Fake_api scripted per scenario with what Vertex
   AI answers (Fake_vertex), written once for every runner; the output is
   the same for each. Streams wait at gates in the fake, not on sleeps; a
   bounded wait (7 s) only where the fake reports what it saw. *)

module G = Gcloud_runtime

(* String_map.of_list is OCaml 5.1's. *)
let smap l =
  List.fold_left (fun m (k, v) -> G.String_map.add k v m) G.String_map.empty l

module Vx = Gcloud_vertexai
module Api = Vx.Api
module F = Fake_api
module V = Fake_vertex

module type RUNNER = sig
  include Vx.S

  val client :
    ?timeout:float ->
    ?log:(Openapi_runner.Log.event -> unit) ->
    string ->
    client
  (** At a base URL; its project is [p]; retries after 10 ms; [timeout]
      (default 10 s); its log events to [log]. *)

  val with_unready :
    ?log:(Openapi_runner.Log.event -> unit) -> (client -> 'a io) -> 'a io
  (** [with_unready f] is [f c], [c] as {!client} to a port that takes
      connections and never reads ({!Fake_api.silent}), through an httpc
      client that speaks only HTTP/2 without TLS: its connection waits for
      the server's settings, and no request goes out. *)

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val sleep : float -> unit io

  val both : (unit -> unit io) -> (unit -> 'a io) -> 'a io
  (** Both at once ([Lwt.both], [Fiber.pair], [Deferred.both]). *)

  val stream_texts : client -> Vx.model -> Api.Content.t list -> string list io
  (** The chunks' texts, through the instance's stream, read to its end. *)

  val stream_first : client -> Vx.model -> Api.Content.t list -> string io
  (** The first chunk's text, through the instance's stream, then stops
      reading (left, closed: the runner's way). *)

  val cancel_stream :
    client ->
    Vx.model ->
    Api.Content.t list ->
    on_first:(string -> unit) ->
    string io
  (** Reads the first chunk through the instance's stream ([on_first] its
      text), then waits for the next while it is cancelled (Lwt.cancel, a
      fiber cancelled, the pipe closed); how it ended. *)

  val chat_stream_texts :
    client -> Vx.Chat.t -> Api.Part.t list -> string list io
  (** {!send_stream} through the instance's stream, read to its end. *)

  val stream_peek :
    client -> Vx.model -> Api.Content.t list -> (bool * string list) io
  (** Whether the instance's stream is empty (looked at without taking a
      chunk: [Lwt_stream.is_empty], [Seq.is_empty], [Pipe.values_available]),
      then its chunks' texts, read to its end. *)

  val chat_stream_leave :
    client -> Vx.Chat.t -> Api.Part.t list -> int -> string list io
  (** {!send_stream} through the instance's stream: its first [n] chunks'
      texts, then the stream left (Lwt, Eio: [f] returns; Async: the pipe
      closed, then the conversation's release awaited). *)

  val cancel :
    ((unit -> string io) -> after:(unit -> unit io) -> string io) option
  (** [f ()] cancelled once [after ()] is determined ([Lwt.cancel],
      [Fiber.first]): ["cancelled"], or how it ended; [None] without
      cancellation (Async). *)
end

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind
  let pr fmt = Printf.printf (fmt ^^ "\n%!")

  let compact j =
    match Jsont_bytesrw.encode_string Jsont.json j with
    | Ok s -> s
    | Error e -> e

  let rec iter f = function
    | [] -> R.return ()
    | x :: rest ->
        let* () = f x in
        iter f rest

  let attempt f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> R.return (Ok v)))
      (fun e -> R.return (Error e))

  let describe = function
    | Ok _ -> "ok"
    | Error (G.Error e) -> Format.asprintf "%a" G.pp_error e
    | Error (Invalid_argument m) -> "Invalid_argument: " ^ m
    | Error e -> Printexc.to_string e

  (* Unary answers in order (then a 500 saying so); streams in order (then
     the unary answers). Mutated by the server's thread only. *)
  let script server ?(streams = []) answers =
    let q = ref answers and sq = ref streams in
    F.clear server;
    F.set_handler server (fun _ ->
        match !q with
        | [] -> F.json ~status:500 (V.error "unscripted")
        | (status, body) :: rest ->
            q := rest;
            F.json ~status body);
    F.set_streaming server (fun _ ->
        match !sq with
        | [] -> None
        | s :: rest ->
            sq := rest;
            s)

  let path target =
    match String.index_opt target '?' with
    | Some i -> String.sub target 0 i
    | None -> target

  (* The requests since the last script: method, target, body. *)
  let requests ?(body = true) server =
    List.iter
      (fun (r : F.request) ->
        pr "  > %s %s" r.meth r.target;
        if body && r.body <> "" then pr "    %s" r.body)
      (F.requests server);
    F.clear server

  let count server = List.length (F.requests server)

  let rec wait_passed g n =
    if F.passed g || n = 0 then R.return ()
    else
      let* () = R.sleep 0.01 in
      wait_passed g (n - 1)

  let finish r =
    match Vx.Response.finish_reason r with
    | Some f -> Api.Candidate_finish_reason.to_string f
    | None -> "-"

  let usage r =
    match Vx.Response.usage r with
    | Some u ->
        Printf.sprintf "%d+%d=%d" u.prompt_token_count u.candidates_token_count
          u.total_token_count
    | None -> "-"

  let show r =
    Printf.sprintf "text %S, finish %s, usage %s" (Vx.Response.text r)
      (finish r) (usage r)

  let rec drain next acc =
    let* r = next () in
    match r with
    | None -> R.return (List.rev acc)
    | Some r -> drain next (r :: acc)

  let texts l = String.concat "|" (List.map Vx.Response.text l)
  let eu = Vx.model ~location:"eu" "gemini-3.1-flash-lite"

  let models () =
    pr "== models and endpoints";
    List.iter
      (fun m ->
        pr "%s (%s, %s): %s"
          (Vx.model_name ~project:"p" m)
          (Vx.model_id m) (Vx.location m) (Vx.endpoint m))
      [
        Vx.model "gemini-3.1-flash-lite";
        eu;
        Vx.model ~location:"us" "gemini-3.1-flash-lite";
        Vx.model ~project:"q" ~location:"europe-west1" "gemini-embedding-001";
        Vx.model "projects/q/locations/us-central1/publishers/google/models/m";
        Vx.model ~location:"eu" "publishers/acme/models/m";
      ];
    List.iter
      (fun (what, f) ->
        pr "%s: %s" what
          (match f () with
          | m -> Vx.model_name ~project:"p" m
          | exception Invalid_argument m -> "Invalid_argument: " ^ m))
      [
        ("an id with a slash", fun () -> Vx.model "a/b");
        ("a dot location", fun () -> Vx.model ~location:".." "m");
        ("an empty id", fun () -> Vx.model "");
      ]

  let generate server c =
    pr "== generate";
    script server
      [
        ( 200,
          V.response ~finish:"STOP" ~usage:true
            ~parts:[ V.text_part "Red, yellow, blue" ]
            () );
      ];
    let* r = R.generate c eu (Vx.prompt "Name the primary colours.") in
    pr "%s" (show r);
    requests server;
    (* Every option, on the wire. *)
    script server
      [ (200, V.response ~finish:"STOP" ~parts:[ V.text_part "{}" ] ()) ];
    let schema =
      Api.Schema.make ~type_:OBJECT
        ~properties:
          (smap
             [
               ("name", Api.Schema.make ~type_:STRING ());
               ("legs", Api.Schema.make ~type_:INTEGER ());
             ])
        ~required:[ "name"; "legs" ] ()
    in
    let config =
      Vx.json_config ~schema
        ~config:
          (Api.Generation_config.make ~temperature:0. ~max_output_tokens:50
             ~candidate_count:1 ())
        ()
    in
    let weather =
      Api.Function_declaration.make ~name:"get_temperature"
        ~description:"The temperature in a city."
        ~parameters:
          (Api.Schema.make ~type_:OBJECT
             ~properties:(smap [ ("city", Api.Schema.make ~type_:STRING ()) ])
             ~required:[ "city" ] ())
        ()
    in
    let* _ =
      R.generate ~system:"Answer in French." ~config
        ~tools:[ Vx.function_tool [ weather ] ]
        ~tool_config:
          (Api.Tool_config.make
             ~function_calling_config:
               (Api.Function_calling_config.make ~mode:AUTO ())
             ())
        ~safety:
          [
            Api.Safety_setting.make ~category:HARM_CATEGORY_HARASSMENT
              ~threshold:BLOCK_ONLY_HIGH ();
          ]
        c eu
        [
          Vx.user
            [
              Vx.text "Describe this animal.";
              Vx.inline_data ~mime_type:"image/png" "\x89PNG\r\n";
              Vx.file_data ~mime_type:"application/pdf" "gs://b/o.pdf";
            ];
        ]
    in
    requests server;
    pr "-- a function call";
    script server
      [
        ( 200,
          V.response ~finish:"STOP"
            ~parts:
              [
                V.call_part ~id:"call-1" "get_temperature" {|{"city": "Lyon"}|};
              ]
            () );
      ];
    let* r = R.generate c eu (Vx.prompt "Temperature in Lyon?") in
    List.iter
      (fun (f : Api.Function_call.t) ->
        pr "call %s (id %s): %s" f.name
          (Option.value ~default:"-" f.id)
          (String.concat ", "
             (List.map
                (fun (k, v) -> k ^ "=" ^ compact v)
                (G.String_map.bindings
                   (Option.value ~default:G.String_map.empty f.args)))))
      (Vx.Response.function_calls r);
    pr "%s" (show r);
    pr "-- a blocked prompt";
    script server
      [
        ( 200,
          {|{"promptFeedback": {"blockReason": "SAFETY","blockReasonMessage": "blocked"},"usageMetadata": {"promptTokenCount": 4,"totalTokenCount": 4}}|}
        );
      ];
    let* r = R.generate c eu (Vx.prompt "...") in
    pr "blocked: %s; %s"
      (match Vx.Response.blocked r with
      | Some (b, m) ->
          Api.Generate_content_response_prompt_feedback_block_reason.to_string b
          ^ " " ^ m
      | None -> "no")
      (show r);
    pr "-- thoughts, and a candidate stopped by the safety filters";
    script server
      [
        ( 200,
          V.response ~finish:"SAFETY"
            ~parts:
              [
                {|{"text": "The user asks about...","thought": true}|};
                V.text_part "Here is";
              ]
            () );
      ];
    let* r = R.generate c eu (Vx.prompt "...") in
    pr "thoughts %S; %s" (Vx.Response.thoughts r) (show r);
    pr "-- errors";
    script server
      [ (400, V.error ~code:400 ~status:"INVALID_ARGUMENT" "temperature 9") ];
    let* r = attempt (fun () -> R.generate c eu (Vx.prompt "x")) in
    pr "a 400: %s (requests %d)" (describe r) (count server);
    script server [ (403, V.billing_403) ];
    let* r = attempt (fun () -> R.generate c eu (Vx.prompt "x")) in
    pr "a 403: %s (requests %d: not retried)" (describe r) (count server);
    script server
      [
        (503, V.error ~code:503 ~status:"UNAVAILABLE" "overloaded");
        (200, V.response ~parts:[ V.text_part "ok" ] ());
      ];
    let* r = R.generate c eu (Vx.prompt "x") in
    pr "a 503, then: %s (requests %d: retried)" (Vx.Response.text r)
      (count server);
    R.return ()

  let stream server c =
    pr "== stream";
    let p = Vx.prompt "Write a story of about 200 words." in
    (* The first chunk before the fake sends the rest. *)
    let g = F.gate () in
    script server
      ~streams:
        [
          Some
            ( 200,
              V.sse,
              [
                F.Data (V.event (V.chunk "Elias lived"));
                F.Wait g;
                F.Data (V.event (V.chunk " in the stone throat"));
                F.Data (V.event (V.chunk " of the lighthouse"));
                F.Data (V.event (V.last "."));
              ] );
        ]
      [];
    let* () =
      R.with_stream c eu p (fun next ->
          let* first = next () in
          pr "first chunk: %s; before the fake sent the rest: %b"
            (match first with Some r -> show r | None -> "none")
            (not (F.passed g));
          F.open_gate g;
          let* rest = drain next [] in
          pr "then %d chunks: %s" (List.length rest) (texts rest);
          (match List.rev rest with
          | r :: _ -> pr "the last: %s" (show r)
          | [] -> ());
          R.return ())
    in
    requests server;
    (* The bytes cut anywhere: an event split in its middle, \n\n and
       \r\n\r\n, two events in a chunk, a comment, the end without a blank
       line (as fed by a reader; the HTTP stack may join chunks: the pure
       test splits at every byte). *)
    let e1 = "data: " ^ V.chunk "one" and e2 = "data: " ^ V.chunk " two" in
    let e3 = "data: " ^ V.last ~finish:"MAX_TOKENS" " three" in
    script server
      ~streams:
        [
          Some
            ( 200,
              V.sse,
              [
                F.Data (String.sub e1 0 20);
                F.Data
                  (String.sub e1 20 (String.length e1 - 20)
                  ^ "\n\n" ^ ": a comment\n");
                F.Data (e2 ^ "\r\n");
                F.Data ("\r\n" ^ String.sub e3 0 7);
                F.Data (String.sub e3 7 (String.length e3 - 7));
              ] );
        ]
      [];
    let* l = R.fold_stream c eu p (fun acc r -> R.return (r :: acc)) [] in
    let l = List.rev l in
    pr "cut anywhere (fold_stream): %d chunks: %s; the last: %s" (List.length l)
      (texts l)
      (match List.rev l with r :: _ -> show r | [] -> "-");
    F.clear server;
    (* Through the instance's stream. *)
    script server
      ~streams:
        [
          Some
            ( 200,
              V.sse,
              [
                F.Data (V.event (V.chunk "a"));
                F.Data (V.event (V.chunk "b"));
                F.Data (V.event (V.last "c"));
              ] );
        ]
      [];
    let* l = R.stream_texts c eu p in
    pr "the instance's stream: %s" (String.concat "|" l);
    F.clear server;
    (* An error event in the stream, after two chunks (answered 200). *)
    script server
      ~streams:
        [
          Some
            ( 200,
              V.sse,
              [
                F.Data (V.event (V.chunk "a"));
                F.Data (V.event (V.chunk "b"));
                F.Data
                  (V.event
                     (V.error ~code:503 ~status:"UNAVAILABLE"
                        "The model is overloaded."));
                F.Data (V.event (V.chunk "never"));
              ] );
        ]
      [];
    let got = ref [] in
    let* r =
      attempt (fun () ->
          R.fold_stream c eu p
            (fun () r ->
              got := Vx.Response.text r :: !got;
              R.return ())
            ())
    in
    pr "an error event after %s: %s (requests %d: not retried after a chunk)"
      (String.concat "|" (List.rev !got))
      (describe r) (count server);
    (* An error event first: nothing delivered, retried. *)
    script server
      ~streams:
        [
          Some
            ( 200,
              V.sse,
              [
                F.Data
                  (V.event (V.error ~code:503 ~status:"UNAVAILABLE" "busy"));
              ] );
          Some (200, V.sse, [ F.Data (V.event (V.last "fine")) ]);
        ]
      [];
    let* l = R.fold_stream c eu p (fun acc r -> R.return (r :: acc)) [] in
    pr "an error event first, then: %s (requests %d: retried)" (texts l)
      (count server);
    (* HTTP errors before the stream. *)
    script server [ (403, V.billing_403) ];
    let called = ref false in
    let* r =
      attempt (fun () ->
          R.with_stream c eu p (fun _ ->
              called := true;
              R.return ()))
    in
    pr "a 403: %s, f called: %b (requests %d: not retried)" (describe r) !called
      (count server);
    script server
      ~streams:
        [ None; Some (200, V.sse, [ F.Data (V.event (V.last "after a 503")) ]) ]
      [ (503, V.error ~code:503 ~status:"UNAVAILABLE" "overloaded") ];
    let* l = R.fold_stream c eu p (fun acc r -> R.return (r :: acc)) [] in
    pr "a 503, then: %s (requests %d: retried)" (texts l) (count server);
    script server ~streams:[ Some (200, V.sse, []) ] [];
    let* l = R.fold_stream c eu p (fun acc r -> R.return (r :: acc)) [] in
    pr "an empty stream: %d chunks" (List.length l);
    script server
      ~streams:[ Some (200, V.sse, [ F.Data "data: {not json\n\n" ]) ]
      [];
    let* r =
      attempt (fun () -> R.fold_stream c eu p (fun () _ -> R.return ()) ())
    in
    pr "an event not JSON: %s" (describe r);
    (* The consumer stops early: the transfer is released. *)
    let closed = F.gate () in
    script server
      ~streams:
        [
          Some
            ( 200,
              V.sse,
              [
                F.Data (V.event (V.chunk "first"));
                F.Until_closed closed;
                F.Data (V.event (V.last "never read"));
              ] );
        ]
      [];
    let* t =
      R.with_stream c eu p (fun next ->
          let* r = next () in
          R.return (match r with Some r -> Vx.Response.text r | None -> "-"))
    in
    let* () = wait_passed closed 700 in
    pr "stopped after %S; the fake saw the connection closed: %b" t
      (F.opened closed);
    let closed = F.gate () in
    script server
      ~streams:
        [
          Some
            ( 200,
              V.sse,
              [
                F.Data (V.event (V.chunk "first"));
                F.Until_closed closed;
                F.Data (V.event (V.last "never read"));
              ] );
        ]
      [];
    let* t = R.stream_first c eu p in
    let* () = wait_passed closed 700 in
    pr
      "the instance's stream left after %S; the fake saw the connection \
       closed: %b"
      t (F.opened closed);
    (* Cancelled while waiting for the next chunk. *)
    let closed = F.gate () in
    script server
      ~streams:
        [
          Some
            ( 200,
              V.sse,
              [
                F.Data (V.event (V.chunk "first"));
                F.Until_closed closed;
                F.Data (V.event (V.last "never read"));
              ] );
        ]
      [];
    let first = ref "" in
    let* how = R.cancel_stream c eu p ~on_first:(fun t -> first := t) in
    let* () = wait_passed closed 700 in
    (* Each runner its own way (Lwt.cancel, Fiber.first, the pipe closed):
       the same output when it works. *)
    pr "cancelled after %S: %s; the fake saw the connection closed: %b" !first
      (if String.length how >= 9 && String.sub how 0 9 = "cancelled" then
         "cancelled"
       else how)
      (F.opened closed);
    F.clear server;
    R.return ()

  let chat server c =
    pr "== chat";
    let ch = Vx.Chat.create ~system:"Be brief." eu in
    (* The model's turn has a part of an unknown kind and a signature. *)
    let turn1 =
      V.response ~finish:"STOP" ~usage:true
        ~parts:[ V.text_part "7"; V.unknown_part; V.signed_part "" ]
        ()
    in
    script server
      [
        (200, turn1);
        (200, V.response ~finish:"STOP" ~parts:[ V.text_part "14" ] ());
      ];
    let* r = Vx.(R.send c ch [ text "3 + 4?" ]) in
    pr "turn 1: %s" (show r);
    pr "decoded, the unknown part reads as %s"
      (String.concat ", "
         (List.map
            (fun (p : Api.Part.t) ->
              match p.data with
              | Some (Text t) -> Printf.sprintf "%S" t
              | Some _ -> "data"
              | None -> "no data")
            (Vx.Turn.content (List.nth (Vx.Chat.history ch) 1)).parts));
    let* r = Vx.(R.send c ch [ text "Twice that?" ]) in
    pr "turn 2: %s" (show r);
    let sent = List.nth (F.requests server) 1 in
    let has s =
      let n = String.length s in
      let rec go i =
        i + n <= String.length sent.body
        && (String.sub sent.body i n = s || go (i + 1))
      in
      go 0
    in
    pr "turn 2 sent the unknown part: %b, the signature as received: %b"
      (has {|{"newKindOfPart":{"score":0.5,"label":"x"}}|})
      (has (Printf.sprintf {|"thoughtSignature":"%s"|} V.signature));
    requests server;
    pr "history: %s"
      (String.concat " / "
         (List.map
            (fun t -> Vx.Turn.role t ^ ": " ^ Vx.Turn.text t)
            (Vx.Chat.history ch)));
    (* A streamed turn: the parts of every chunk, in order, one turn. *)
    script server
      ~streams:
        [
          Some
            ( 200,
              V.sse,
              [
                F.Data (V.event (V.chunk "2"));
                F.Data (V.event (V.chunk "8"));
                F.Data (V.event (V.last ""));
              ] );
        ]
      [ (200, V.response ~parts:[ V.text_part "ok" ] ()) ];
    let* l = Vx.(R.chat_stream_texts c ch [ text "Twice again?" ]) in
    pr "turn 3, streamed: %s" (String.concat "|" l);
    let* _ = Vx.(R.send c ch [ text "Thanks." ]) in
    (match F.requests server with
    | [ _; r4 ] ->
        pr "turn 4 sent turn 3 as one turn of %s"
          (let j =
             match G.decode_json Jsont.json r4.body with
             | Ok j -> j
             | Error m -> failwith m
           in
           match j with
           | Jsont.Object (m, _) -> (
               match Jsont.Json.find_mem "contents" m with
               | Some (_, Jsont.Array (l, _)) ->
                   let t = List.nth l 5 in
                   compact t
               | _ -> "?")
           | _ -> "?")
    | l -> pr "%d requests?" (List.length l));
    F.clear server;
    pr "history: %d turns" (List.length (Vx.Chat.history ch));
    (* Saved and restored: the same JSON. *)
    let saved = List.map Vx.Turn.to_json (Vx.Chat.history ch) in
    let restored =
      List.map
        (fun j ->
          match Vx.Turn.of_json j with Ok t -> t | Error m -> failwith m)
        saved
    in
    let ch' = Vx.Chat.create ~history:restored eu in
    pr "restored: %d turns, the same JSON: %b"
      (List.length (Vx.Chat.history ch'))
      (List.for_all2 Jsont.Json.equal saved
         (List.map Vx.Turn.to_json (Vx.Chat.history ch')));
    pr "not a turn: %s"
      (match Vx.Turn.of_json (Jsont.Json.string "x") with
      | Ok _ -> "ok"
      | Error m -> m);
    (* Failures and blocked prompts leave the history as it was. *)
    script server
      [ (500, V.error "boom"); (500, V.error "boom"); (500, V.error "boom") ];
    let* r = attempt (fun () -> Vx.(R.send c ch [ text "x" ])) in
    pr "a failure: %s; history: %d turns" (describe r)
      (List.length (Vx.Chat.history ch));
    script server [ (200, {|{"promptFeedback": {"blockReason": "SAFETY"}}|}) ];
    let* _ = Vx.(R.send c ch [ text "x" ]) in
    pr "a blocked prompt: history: %d turns" (List.length (Vx.Chat.history ch));
    (* A stream stopped early leaves it as it was too. *)
    script server
      ~streams:
        [
          Some
            ( 200,
              V.sse,
              [ F.Data (V.event (V.chunk "a")); F.Data (V.event (V.last "b")) ]
            );
        ]
      [];
    let* _ =
      Vx.(
        R.send_stream c ch
          [ text "x" ]
          (fun next ->
            let* _ = next () in
            R.return ()))
    in
    pr "a stream stopped early: history: %d turns"
      (List.length (Vx.Chat.history ch));
    F.clear server;
    R.return ()

  let functions server c =
    pr "== functions";
    let decl name =
      Api.Function_declaration.make ~name
        ~parameters:
          (Api.Schema.make ~type_:OBJECT
             ~properties:(smap [ ("city", Api.Schema.make ~type_:STRING ()) ])
             ())
        ()
    in
    let tools =
      [ Vx.function_tool [ decl "get_temperature"; decl "get_wind" ] ]
    in
    let calls = ref [] in
    let city (f : Api.Function_call.t) =
      match Option.bind f.args (G.String_map.find_opt "city") with
      | Some (Jsont.String (s, _)) -> s
      | _ -> "?"
    in
    let handlers =
      [
        ( "get_temperature",
          fun (f : Api.Function_call.t) ->
            calls := ("get_temperature " ^ city f) :: !calls;
            R.return
              (Ok (G.String_map.singleton "celsius" (Jsont.Json.number 17.))) );
        ( "get_wind",
          fun f ->
            calls := ("get_wind " ^ city f) :: !calls;
            R.return (Error "the wind service is down") );
      ]
    in
    (* Two rounds: one call, then two at once; then the answer. *)
    let ch = Vx.Chat.create ~tools eu in
    script server
      [
        ( 200,
          V.response ~finish:"STOP"
            ~parts:
              [ V.call_part ~id:"c1" "get_temperature" {|{"city": "Lyon"}|} ]
            () );
        ( 200,
          V.response ~finish:"STOP"
            ~parts:
              [
                V.call_part ~id:"c2" "get_wind" {|{"city": "Lyon"}|};
                V.call_part "get_temperature" {|{"city": "Paris"}|};
              ]
            () );
        ( 200,
          V.response ~finish:"STOP"
            ~parts:[ V.text_part "17 in Lyon, windy?" ]
            () );
      ];
    let* r =
      Vx.(
        R.send_with_functions c ch handlers
          [ text "Weather in Lyon and Paris?" ])
    in
    pr "answer: %s" (show r);
    pr "calls: %s" (String.concat ", " (List.rev !calls));
    (* The function responses sent: the last turn of each request. *)
    List.iteri
      (fun i (r : F.request) ->
        match G.decode_json Jsont.json r.body with
        | Ok (Jsont.Object (m, _)) -> (
            match Jsont.Json.find_mem "contents" m with
            | Some (_, Jsont.Array (l, _)) ->
                pr "  request %d (%d turns), its last: %s" (i + 1)
                  (List.length l)
                  (compact (List.nth l (List.length l - 1)))
            | _ -> pr "  request %d: no contents" (i + 1))
        | _ -> pr "  request %d: not an object" (i + 1))
      (F.requests server);
    pr "history: %d turns, pending calls: %d"
      (List.length (Vx.Chat.history ch))
      (List.length (Vx.Chat.pending_calls ch));
    (* The bound: one round, the model still calling. *)
    let again =
      V.response ~finish:"STOP"
        ~parts:[ V.call_part "get_temperature" {|{"city": "Nice"}|} ]
        ()
    in
    calls := [];
    let ch = Vx.Chat.create ~tools eu in
    script server [ (200, again); (200, again); (200, again) ];
    let* r =
      Vx.(R.send_with_functions ~max_rounds:1 c ch handlers [ text "Nice?" ])
    in
    pr
      "max_rounds 1: %d requests, %d calls answered, the last response calls \
       %d; pending: %d"
      (count server) (List.length !calls)
      (List.length (Vx.Response.function_calls r))
      (List.length (Vx.Chat.pending_calls ch));
    (* With no parts, the pending calls are answered. *)
    script server [ (200, V.response ~parts:[ V.text_part "Nice: 17" ] ()) ];
    let* r = R.send_with_functions c ch handlers [] in
    pr "then with no parts: %s (requests %d, calls %d)" (Vx.Response.text r)
      (count server) (List.length !calls);
    (* A handler raising: the exception, the calls left pending. *)
    let ch = Vx.Chat.create ~tools eu in
    script server [ (200, again) ];
    let* r =
      attempt (fun () ->
          Vx.(
            R.send_with_functions c ch
              [
                ("get_temperature", fun _ -> failwith "sensor broken");
                ("get_wind", fun _ -> R.return (Ok G.String_map.empty));
              ]
              [ text "Nice?" ]))
    in
    pr "a handler raising: %s; pending: %d" (describe r)
      (List.length (Vx.Chat.pending_calls ch));
    (* The conversation usable again: its pending calls answered. *)
    script server [ (200, V.response ~parts:[ V.text_part "Nice: 17" ] ()) ];
    let* r = R.send_with_functions c ch handlers [] in
    pr "then answered: %s; pending: %d, turns %d" (Vx.Response.text r)
      (List.length (Vx.Chat.pending_calls ch))
      (List.length (Vx.Chat.history ch));
    (* A handler sending on its own conversation: refused, the loop goes
       on. *)
    let ch = Vx.Chat.create ~tools eu in
    F.clear server;
    script server
      [ (200, again); (200, V.response ~parts:[ V.text_part "done" ] ()) ];
    let inner = ref "not tried" in
    let handler _ =
      let* r = attempt (fun () -> Vx.(R.send c ch [ text "meanwhile" ])) in
      inner := describe r;
      R.return (Ok G.String_map.empty)
    in
    let* r =
      Vx.(
        R.send_with_functions c ch
          [ ("get_temperature", handler); ("get_wind", handler) ]
          [ text "Nice?" ])
    in
    pr "a send from a handler: %s; then %s (requests %d, turns %d)" !inner
      (Vx.Response.text r) (count server)
      (List.length (Vx.Chat.history ch));
    (* A call of a function without handler, and handlers missing. *)
    let ch = Vx.Chat.create eu in
    script server
      [
        (200, V.response ~parts:[ V.call_part "launch" "{}" ] ());
        (200, V.response ~parts:[ V.text_part "cannot" ] ());
      ];
    let* r = Vx.(R.send_with_functions c ch [] [ text "Launch." ]) in
    pr "an unknown function: %s" (Vx.Response.text r);
    (match F.requests server with
    | [ _; r2 ] ->
        pr "  answered: %b"
          (let s = {|"response":{"error":"unknown function: launch"}|} in
           let n = String.length s in
           let rec go i =
             i + n <= String.length r2.body
             && (String.sub r2.body i n = s || go (i + 1))
           in
           go 0)
    | l -> pr "  %d requests?" (List.length l));
    F.clear server;
    let* r =
      attempt (fun () ->
          Vx.(R.send_with_functions c (Chat.create ~tools eu) [] [ text "x" ]))
    in
    pr "no handler for a declared function: %s" (describe r);
    let* r =
      attempt (fun () -> R.send_with_functions c (Vx.Chat.create eu) [] [])
    in
    pr "nothing to send: %s (requests %d)" (describe r) (count server);
    R.return ()

  let tokens_and_embeddings server c =
    pr "== count_tokens";
    script server
      [
        ( 200,
          {|{"totalTokens": 7,"totalBillableCharacters": 28,"promptTokensDetails": [{"modality": "TEXT","tokenCount": 7}]}|}
        );
      ];
    let* t =
      R.count_tokens ~system:"Be brief." c eu (Vx.prompt "Hello there")
    in
    pr "total %d, billable characters %d" t.total_tokens
      t.total_billable_characters;
    requests server;
    pr "== embeddings";
    let emb = Vx.model ~location:"europe-west1" "gemini-embedding-001" in
    pr "endpoint: %s" (Vx.endpoint emb);
    script server
      [
        ( 200,
          {|{"embedding": {"values": [0.25, -0.5, 1]},"usageMetadata": {"promptTokenCount": 4,"totalTokenCount": 4},"truncated": false}|}
        );
      ];
    let* e =
      R.embed ~task:Retrieval_document ~title:"Doc" ~dimensions:3 c emb
        "a short sentence"
    in
    pr "embed: [%s], truncated %b, tokens %s"
      (String.concat "; " (Array.to_list (Array.map string_of_float e.values)))
      e.truncated
      (match e.token_count with Some n -> string_of_int n | None -> "-");
    requests server;
    let gecko = Vx.model ~location:"europe-west1" "text-embedding-005" in
    script server
      [
        ( 200,
          {|{"predictions": [{"embeddings": {"statistics": {"truncated": false,"token_count": 4},"values": [0.5, 0.25]}},{"embeddings": {"statistics": {"truncated": true,"token_count": 2048},"values": [1, 2]}}],"deployedModelId": "","model": "","modelDisplayName": "","modelVersionId": ""}|}
        );
      ];
    let* l =
      R.embed_texts ~task:Semantic_similarity ~dimensions:2 c gecko [ "a"; "b" ]
    in
    List.iter
      (fun (e : Vx.embedding) ->
        pr "embed_texts: [%s], truncated %b, tokens %s"
          (String.concat "; "
             (Array.to_list (Array.map string_of_float e.values)))
          e.truncated
          (match e.token_count with Some n -> string_of_int n | None -> "-"))
      l;
    requests server;
    script server [ (200, {|{"predictions": [{"values": [1]}]}|}) ];
    let* r = attempt (fun () -> R.embed_texts c gecko [ "a" ]) in
    pr "a prediction of another shape: %s" (describe r);
    script server [ (200, {|{"predictions": []}|}) ];
    let* r = attempt (fun () -> R.embed_texts c gecko [ "a" ]) in
    pr "no prediction: %s" (describe r);
    F.clear server;
    R.return ()

  (* Edge cases: cancellation, failures in streams, function answers, finish
     reasons, locations, timeouts and retries. *)

  let hist ch =
    String.concat " / "
      (List.map
         (fun t ->
           let c = Vx.Turn.content t in
           Vx.Turn.role t ^ ": "
           ^ String.concat "+"
               (List.map
                  (fun (p : Api.Part.t) ->
                    match p.data with
                    | Some (Text s) -> Printf.sprintf "%S" s
                    | Some (Function_call f) -> "call " ^ f.name
                    | Some (Function_response f) -> "answer " ^ f.name
                    | Some _ -> "data"
                    | None -> "?")
                  c.parts))
         (Vx.Chat.history ch))

  (* The last turn of a request's contents, compact. *)
  let last_turn (r : F.request) =
    match G.decode_json Jsont.json r.body with
    | Ok (Jsont.Object (m, _)) -> (
        match Jsont.Json.find_mem "contents" m with
        | Some (_, Jsont.Array (l, _)) ->
            Printf.sprintf "%d turns, the last %s" (List.length l)
              (compact (List.nth l (List.length l - 1)))
        | _ -> "no contents")
    | _ -> "not an object"

  let rec wait_until p n =
    if p () || n = 0 then R.return ()
    else
      let* () = R.sleep 0.01 in
      wait_until p (n - 1)

  let ok_body = V.response ~finish:"STOP" ~parts:[ V.text_part "ok" ] ()

  (* A send cancelled (its fibre, its promise) leaves the conversation
     usable. *)
  let cancellation server c =
    pr "== cancellation";
    match R.cancel with
    | None ->
        pr "(no cancellation with this runner)";
        R.return ()
    | Some cancel ->
        let ch = Vx.Chat.create eu in
        let held = F.gate () in
        script server
          ~streams:
            [
              Some
                ( 200,
                  [ ("Content-Type", "application/json") ],
                  [ F.Until_closed held; F.Data ok_body ] );
            ]
          [ (200, ok_body) ];
        let* how =
          cancel
            (fun () ->
              let* _ = Vx.(R.send c ch [ text "x" ]) in
              R.return "answered")
            ~after:(fun () -> wait_until (fun () -> count server >= 1) 500)
        in
        let* r = attempt (fun () -> Vx.(R.send c ch [ text "y" ])) in
        pr "a send cancelled (%s), then a send: %s; history: %s" how
          (describe r) (hist ch);
        (* Cancelled in a handler: the conversation free, the calls
           pending; resumed. *)
        let decl = Api.Function_declaration.make ~name:"f" () in
        let ch = Vx.Chat.create ~tools:[ Vx.function_tool [ decl ] ] eu in
        script server
          [
            (200, V.response ~parts:[ V.call_part ~id:"1" "f" "{}" ] ());
            (200, ok_body);
          ];
        let entered = ref false and ran = ref 0 in
        let* how =
          cancel
            (fun () ->
              let* _ =
                R.send_with_functions c ch
                  [
                    ( "f",
                      fun _ ->
                        incr ran;
                        entered := true;
                        (* Held until cancelled (at most 5 s). *)
                        let* () = R.sleep 5. in
                        R.return (Ok G.String_map.empty) );
                  ]
                  [ Vx.text "go" ]
              in
              R.return "answered")
            ~after:(fun () -> wait_until (fun () -> !entered) 500)
        in
        pr "send_with_functions cancelled in its handler (%s): pending %d" how
          (List.length (Vx.Chat.pending_calls ch));
        let* r =
          attempt (fun () ->
              R.send_with_functions c ch
                [
                  ( "f",
                    fun _ ->
                      incr ran;
                      R.return (Ok G.String_map.empty) );
                ]
                [])
        in
        pr "  resumed: %s; the handler ran %d times; history: %s" (describe r)
          !ran (hist ch);
        (* A streamed send cancelled while it waits for its second chunk. *)
        let ch = Vx.Chat.create eu in
        let held = F.gate () in
        script server
          ~streams:
            [
              Some
                ( 200,
                  V.sse,
                  [
                    F.Data (V.event (V.chunk "a"));
                    F.Until_closed held;
                    F.Data (V.event (V.last "b"));
                  ] );
            ]
          [ (200, ok_body) ];
        let first = ref false in
        let* how =
          cancel
            (fun () ->
              Vx.(
                R.send_stream c ch
                  [ text "x" ]
                  (fun next ->
                    let* _ = next () in
                    first := true;
                    let* _ = next () in
                    R.return "read on")))
            ~after:(fun () -> wait_until (fun () -> !first) 500)
        in
        let* r = attempt (fun () -> Vx.(R.send c ch [ text "y" ])) in
        pr "a streamed send cancelled (%s), then a send: %s; history: %s" how
          (describe r) (hist ch);
        F.clear server;
        R.return ()

  (* A failure in a stream is sticky, and nothing is recorded once one was
     seen. *)
  let sticky server c =
    pr "== a failure in a stream is final";
    let events =
      [
        F.Data (V.event (V.chunk "partial"));
        F.Data (V.event (V.error ~code:503 ~status:"UNAVAILABLE" "overloaded"));
        F.Data (V.event (V.last "after the error"));
      ]
    in
    let read_on next =
      let rec go n acc =
        if n = 0 then R.return (List.rev acc)
        else
          let* r = attempt next in
          match r with
          | Ok None -> R.return (List.rev ("end" :: acc))
          | Ok (Some r) -> go (n - 1) (Vx.Response.text r :: acc)
          | Error _ as e -> go (n - 1) (describe e :: acc)
      in
      go 4 []
    in
    script server ~streams:[ Some (200, V.sse, events) ] [];
    let* l = R.with_stream c eu (Vx.prompt "x") read_on in
    pr "with_stream, reading on after the error: %s" (String.concat " / " l);
    let ch = Vx.Chat.create eu in
    script server ~streams:[ Some (200, V.sse, events) ] [];
    let* l = Vx.(R.send_stream c ch [ text "x" ] read_on) in
    pr "send_stream, reading on: %s; history: [%s]" (String.concat " / " l)
      (hist ch);
    F.clear server;
    R.return ()

  (* The function loop's answers kept in the conversation. *)
  let answers server c =
    pr "== function answers";
    let decl n = Api.Function_declaration.make ~name:n () in
    let tools = [ Vx.function_tool [ decl "charge"; decl "ship" ] ] in
    let charged = ref 0 and shipped = ref 0 in
    let handlers =
      [
        ( "charge",
          fun _ ->
            incr charged;
            R.return
              (Ok
                 (G.String_map.singleton "output" (Jsont.Json.string "charged")))
        );
        ( "ship",
          fun _ ->
            incr shipped;
            R.return (Ok G.String_map.empty) );
      ]
    in
    let calls =
      V.response
        ~parts:[ V.call_part ~id:"1" "charge" "{}"; V.call_part "ship" "{}" ]
        ()
    in
    (* The request carrying the answers fails: resumed, the same answers,
       no handler run again. *)
    let ch = Vx.Chat.create ~tools eu in
    script server
      [
        (200, calls);
        (400, V.error ~code:400 ~status:"INVALID_ARGUMENT" "bad answer");
        (200, ok_body);
      ];
    let* r =
      attempt (fun () -> R.send_with_functions c ch handlers [ Vx.text "buy" ])
    in
    let sent = List.length (F.requests server) in
    let answers_sent =
      match F.requests server with _ :: r :: _ -> last_turn r | _ -> "-"
    in
    pr "the answers' request failing: %s; handlers ran %d+%d; pending %d"
      (describe r) !charged !shipped
      (List.length (Vx.Chat.pending_calls ch));
    let* r = attempt (fun () -> R.send_with_functions c ch handlers []) in
    let resent =
      match List.rev (F.requests server) with
      | r :: _ -> last_turn r
      | [] -> "-"
    in
    pr "  resumed: %s; handlers ran %d+%d; the same answers: %b; history: %s"
      (describe r) !charged !shipped
      (List.length (F.requests server) > sent && resent = answers_sent)
      (hist ch);
    (* A handler raising after the first answered: only the second runs on
       resumption. *)
    charged := 0;
    shipped := 0;
    let ch = Vx.Chat.create ~tools eu in
    script server [ (200, calls); (200, ok_body) ];
    let* r =
      attempt (fun () ->
          R.send_with_functions c ch
            [ List.hd handlers; ("ship", fun _ -> failwith "no truck") ]
            [ Vx.text "buy" ])
    in
    pr "the second handler raising: %s; charged %d" (describe r) !charged;
    let* r = attempt (fun () -> R.send_with_functions c ch handlers []) in
    pr "  resumed: %s; charged %d, shipped %d; history: %s" (describe r)
      !charged !shipped (hist ch);
    (* The model's reply to the answers has no parts: the answers recorded,
       nothing pending; the next send follows them. *)
    let ch = Vx.Chat.create ~tools eu in
    let empty =
      {|{"candidates": [{"content": {"role": "model"},"finishReason": "MAX_TOKENS"}],"usageMetadata": {"promptTokenCount": 5,"totalTokenCount": 25,"thoughtsTokenCount": 20}}|}
    in
    script server [ (200, calls); (200, empty); (200, ok_body) ];
    let* r =
      attempt (fun () -> R.send_with_functions c ch handlers [ Vx.text "buy" ])
    in
    pr "an empty reply to the answers: %s; pending %d; history: %s"
      (match r with Ok r -> show r | Error _ as e -> describe e)
      (List.length (Vx.Chat.pending_calls ch))
      (hist ch);
    F.clear server;
    let* _ = attempt (fun () -> Vx.(R.send c ch [ text "and now?" ])) in
    (match F.requests server with
    | [ r ] -> pr "  the next send: %s" (last_turn r)
    | l -> pr "  %d requests?" (List.length l));
    pr "  history: %s" (hist ch);
    (* A send of other parts while answers are pending: they are dropped
       once it is answered. *)
    let ch = Vx.Chat.create ~tools eu in
    script server
      [
        (200, calls);
        (400, V.error ~code:400 ~status:"INVALID_ARGUMENT" "bad answer");
        (200, ok_body);
      ];
    let* _ =
      attempt (fun () -> R.send_with_functions c ch handlers [ Vx.text "buy" ])
    in
    let* r = attempt (fun () -> Vx.(R.send c ch [ text "never mind" ])) in
    let* r' = attempt (fun () -> R.send_with_functions c ch handlers []) in
    pr "a send while answers are pending: %s; then send_with_functions: %s"
      (describe r) (describe r');
    F.clear server;
    R.return ()

  (* A streamed turn recorded once its finish reason was delivered. *)
  let stopped_at_finish server c =
    pr "== a streamed turn stopped at its finish reason";
    let stream () =
      script server
        ~streams:
          [
            Some
              ( 200,
                V.sse,
                [
                  F.Data (V.event (V.chunk "a")); F.Data (V.event (V.last "b"));
                ] );
          ]
        []
    in
    let ch = Vx.Chat.create eu in
    stream ();
    let* n =
      Vx.(
        R.send_stream c ch
          [ text "x" ]
          (fun next ->
            let* a = next () in
            let* b = next () in
            R.return (List.length (List.filter Option.is_some [ a; b ]))))
    in
    pr
      "%d chunks read, the last with its finish reason, then stopped: history: \
       %s"
      n (hist ch);
    let ch = Vx.Chat.create eu in
    stream ();
    let* r =
      attempt (fun () ->
          Vx.(
            R.send_stream c ch
              [ text "x" ]
              (fun next ->
                let* _ = next () in
                let* _ = next () in
                failwith "the consumer fails")))
    in
    pr "the consumer failing after the finish reason: %s; history: %s"
      (describe r) (hist ch);
    let ch = Vx.Chat.create eu in
    stream ();
    let* _ =
      Vx.(
        R.send_stream c ch
          [ text "x" ]
          (fun next ->
            let* _ = next () in
            R.return ()))
    in
    pr "stopped before the finish reason: history: [%s]" (hist ch);
    F.clear server;
    R.return ()

  (* The instance's stream looked at, then read: every chunk. *)
  let peek server c =
    pr "== the instance's stream looked at first";
    script server
      ~streams:
        [
          Some
            ( 200,
              V.sse,
              [
                F.Data (V.event (V.chunk "a"));
                F.Data (V.event (V.chunk "b"));
                F.Data (V.event (V.last "c"));
              ] );
        ]
      [];
    let* empty, l = R.stream_peek c eu (Vx.prompt "x") in
    pr "empty: %b, then: %s" empty (String.concat "|" l);
    F.clear server;
    R.return ()

  (* Locations: a region the snapshot lacks, names that are not locations. *)
  let locations () =
    pr "== locations";
    List.iter
      (fun l ->
        pr "%s: %s" l
          (match Vx.endpoint (Vx.model ~location:l "m") with
          | e -> e
          | exception Invalid_argument m -> "Invalid_argument: " ^ m))
      [ "europe-west99"; "us-east42"; "asia"; "Europe-west1"; "eu-"; "a:b" ]

  (* Timeouts: the layer's default for generations, [?timeout] per call; a
     generation that timed out (or failed in transport, or a 500) is not sent
     again; count_tokens is, as an idempotent request, with the client's
     timeout. Gates, opened by the
     client closing the connection, or after 1 s. A generation whose
     connection was refused, or whose timeout ran out while its connection
     waited for the server's HTTP/2 settings, never left this machine: it
     is sent again, as the client's policy allows, on every runner (httpc
     times the attempts). *)
  let timeouts server =
    pr "== timeouts and retries";
    let json = [ ("Content-Type", "application/json") ] in
    let c' = R.client (F.base_url server) in
    let short = R.client ~timeout:0.3 (F.base_url server) in
    let g = F.gate () in
    script server ~streams:[ Some (200, json, [ F.Wait g; F.Data ok_body ]) ] [];
    let* r =
      R.both
        (fun () ->
          let* () = R.sleep 1. in
          F.open_gate g;
          R.return ())
        (fun () -> attempt (fun () -> R.generate short eu (Vx.prompt "x")))
    in
    pr
      "a generation answered after 1 s, the client's timeout 0.3 s: %s \
       (requests %d: the layer's default)"
      (describe r) (count server);
    let gs = List.init 3 (fun _ -> F.gate ()) in
    let held body =
      List.map (fun g -> Some (200, json, [ F.Until_closed g; F.Data body ])) gs
    in
    script server ~streams:(held ok_body) [];
    let* r =
      attempt (fun () -> R.generate ~timeout:0.3 c' eu (Vx.prompt "x"))
    in
    pr "generate ~timeout:0.3, the answer held: %s (requests %d: not retried)"
      (describe r) (count server);
    let refused, free = F.refusing () in
    let sent = ref 0 in
    let log = function Openapi_runner.Log.Request _ -> incr sent | _ -> () in
    let* r =
      attempt (fun () -> R.generate (R.client ~log refused) eu (Vx.prompt "x"))
    in
    free ();
    pr "generate, its connection refused: %s (attempts %d: sent again)"
      (match r with
      | Error (G.Error (G.Other (Openapi_runner.Not_sent _))) -> "Not_sent"
      | r -> describe r)
      !sent;
    sent := 0;
    let* r =
      R.with_unready ~log (fun c ->
          attempt (fun () -> R.generate ~timeout:0.3 c eu (Vx.prompt "x")))
    in
    pr
      "generate ~timeout:0.3, its connection not ready: %s (attempts %d: sent \
       again)"
      (describe r) !sent;
    sent := 0;
    let* r =
      R.with_unready ~log (fun c ->
          attempt (fun () ->
              R.fold_stream ~timeout:0.3 c eu (Vx.prompt "x")
                (fun n _ -> R.return (n + 1))
                0))
    in
    pr
      "a stream ~timeout:0.3, its connection not ready: %s (attempts %d: sent \
       again)"
      (describe r) !sent;
    let gs = List.init 3 (fun _ -> F.gate ()) in
    script server
      ~streams:
        (List.map
           (fun g ->
             Some
               (200, V.sse, [ F.Until_closed g; F.Data (V.event (V.last "x")) ]))
           gs)
      [];
    let* r =
      attempt (fun () ->
          R.fold_stream ~timeout:0.3 c' eu (Vx.prompt "x")
            (fun n _ -> R.return (n + 1))
            0)
    in
    pr "a stream ~timeout:0.3, its first chunk held: %s (requests %d)"
      (describe r) (count server);
    let g = F.gate () in
    script server
      ~streams:
        [
          Some
            ( 200,
              V.sse,
              [
                F.Data (V.event (V.chunk "a"));
                F.Until_closed g;
                F.Data (V.event (V.last "c"));
              ] );
        ]
      [];
    let got = ref [] in
    let* r =
      attempt (fun () ->
          R.with_stream ~timeout:0.3 c' eu (Vx.prompt "x") (fun next ->
              let rec go () =
                let* r = next () in
                match r with
                | None -> R.return ()
                | Some r ->
                    got := Vx.Response.text r :: !got;
                    let* () = R.sleep 1. in
                    go ()
              in
              go ()))
    in
    pr "a consumer waiting 1 s, ~timeout:0.3: got %s, then %s"
      (String.concat "|" (List.rev !got))
      (describe r);
    (* A stream that keeps moving while its consumer waits 1 s after each
       chunk: the next chunk is sent at once (the gate opened as the wait
       starts), so that only the consumer's pauses exceed the timeout. *)
    let g1 = F.gate () and g2 = F.gate () in
    script server
      ~streams:
        [
          Some
            ( 200,
              V.sse,
              [
                F.Data (V.event (V.chunk "a"));
                F.Wait g1;
                F.Data (V.event (V.chunk "b"));
                F.Wait g2;
                F.Data (V.event (V.last "c"));
              ] );
        ]
      [];
    let got = ref [] in
    let* r =
      attempt (fun () ->
          R.with_stream ~timeout:0.3 c' eu (Vx.prompt "x") (fun next ->
              let rec go () =
                let* r = next () in
                match r with
                | None -> R.return ()
                | Some r ->
                    got := Vx.Response.text r :: !got;
                    (match !got with
                    | [ _ ] -> F.open_gate g1
                    | [ _; _ ] -> F.open_gate g2
                    | _ -> ());
                    let* () = R.sleep 1. in
                    go ()
              in
              go ()))
    in
    F.open_gate g1;
    F.open_gate g2;
    pr
      "a consumer waiting 1 s after each chunk of a moving stream, \
       ~timeout:0.3: got %s, then %s"
      (String.concat "|" (List.rev !got))
      (describe r);
    script server ~streams:(held {|{"totalTokens": 7}|}) [];
    let* r = attempt (fun () -> R.count_tokens short eu (Vx.prompt "x")) in
    pr
      "count_tokens, the client's timeout 0.3, the answer held: %s (requests \
       %d: retried)"
      (describe r) (count server);
    (* Answers that say the work was not done, and others. *)
    script server [ (500, V.error "boom"); (200, ok_body) ];
    let* r = attempt (fun () -> R.generate c' eu (Vx.prompt "x")) in
    pr "generate, a 500: %s (requests %d: not retried)" (describe r)
      (count server);
    script server
      [
        (429, V.error ~code:429 ~status:"RESOURCE_EXHAUSTED" "quota");
        (408, V.error ~code:408 ~status:"DEADLINE_EXCEEDED" "slow");
        (200, ok_body);
      ];
    let* r = attempt (fun () -> R.generate c' eu (Vx.prompt "x")) in
    pr "generate, a 429 then a 408: %s (requests %d: retried)" (describe r)
      (count server);
    script server [ (500, V.error "boom"); (200, {|{"totalTokens": 7}|}) ];
    let* r = attempt (fun () -> R.count_tokens c' eu (Vx.prompt "x")) in
    pr "count_tokens, a 500: %s (requests %d: retried)" (describe r)
      (count server);
    F.clear server;
    R.return ()

  (* The instance's chat stream left at its finish reason, or before: recorded
     or not, the conversation free at once. *)
  let leave server c =
    pr "== the instance's chat stream left";
    let streams () =
      [
        Some
          ( 200,
            V.sse,
            [ F.Data (V.event (V.chunk "a")); F.Data (V.event (V.last "b")) ] );
      ]
    in
    let ch = Vx.Chat.create eu in
    script server ~streams:(streams ()) [ (200, ok_body) ];
    let* l = Vx.(R.chat_stream_leave c ch [ text "x" ] 2) in
    let* r = attempt (fun () -> Vx.(R.send c ch [ text "y" ])) in
    pr "left after %s (the finish reason): history then: %s"
      (String.concat "|" l) (hist ch);
    pr "  a send at once: %s" (describe r);
    let ch = Vx.Chat.create eu in
    script server ~streams:(streams ()) [ (200, ok_body) ];
    let* l = Vx.(R.chat_stream_leave c ch [ text "x" ] 1) in
    let h = hist ch in
    let* r = attempt (fun () -> Vx.(R.send c ch [ text "y" ])) in
    pr "left after %s: history then: [%s]; a send at once: %s"
      (String.concat "|" l) h (describe r);
    F.clear server;
    R.return ()

  let edge_cases server c =
    locations ();
    let* () = cancellation server c in
    let* () = sticky server c in
    let* () = answers server c in
    let* () = stopped_at_finish server c in
    let* () = peek server c in
    let* () = timeouts server in
    leave server c

  let main server =
    let c = R.client (F.base_url server) in
    models ();
    let* () = generate server c in
    let* () = stream server c in
    let* () = chat server c in
    let* () = functions server c in
    let* () = tokens_and_embeddings server c in
    let* () = edge_cases server c in
    ignore iter;
    R.return ()
end
