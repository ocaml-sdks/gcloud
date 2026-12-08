(* Live check of Gcloud_vertexai, once for every runner, in the project
   GCLOUD_CHECK_PROJECT (Vertex AI enabled, its billing a paid account):
   model calls only, nothing created. gemini-3.1-flash-lite on eu: a
   generation, a system instruction, JSON mode with a schema, a token
   count, a conversation of three turns whose second is streamed through
   the runner's stream (about 200 tokens: the time to the first chunk is
   printed, and checked to be at least 0.2 s before the end, however long
   the model takes to start), a function called and
   answered; one generation on global; embeddings on europe-west1
   (gemini-embedding-001 by embedContent, text-embedding-005 by predict).
   12 requests a runner, small prompts, outputs capped. Printed: the
   answers (made from these prompts), requests sent (every attempt, from
   the client's log), tokens. A 403 "eligible paid billing account" (which
   new paid accounts get on some calls for a while) is reported as such and
   the call tried once more after 5 s; two in a row stop the check (exit
   3). *)

module G = Gcloud_runtime

(* String_map.of_list is OCaml 5.1's. *)
let smap l =
  List.fold_left (fun m (k, v) -> G.String_map.add k v m) G.String_map.empty l

module Vx = Gcloud_vertexai
module Api = Vx.Api

module type RUNNER = sig
  include Vx.S

  val name : string
  val client : client
  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val fail : exn -> 'a io
  val now : unit -> float
  val sleep : float -> unit io

  val chat_stream_iter :
    client -> Vx.Chat.t -> Api.Part.t list -> (Vx.Response.t -> unit) -> unit io
  (** Through the instance's stream (Lwt_stream, Seq, Pipe). *)
end

let project () =
  match Sys.getenv_opt "GCLOUD_CHECK_PROJECT" with
  | Some p when p <> "" -> p
  | _ ->
      prerr_endline "Set GCLOUD_CHECK_PROJECT.";
      exit 2

(* The client's log: every attempt counted; retries printed without their
   URL (it names the project). *)
let requests = ref 0
let hosts = Hashtbl.create 8

let host url =
  match String.index_opt url '/' with
  | Some i when i + 1 < String.length url && url.[i + 1] = '/' -> (
      let rest = String.sub url (i + 2) (String.length url - i - 2) in
      match String.index_opt rest '/' with
      | Some j -> String.sub rest 0 j
      | None -> rest)
  | _ -> "?"

let log : Openapi_runner.Log.event -> unit = function
  | Request { url; _ } ->
      incr requests;
      let h = host url in
      Hashtbl.replace hosts h
        (1 + Option.value (Hashtbl.find_opt hosts h) ~default:0)
  | Retry { meth; attempt; delay; _ } ->
      Printf.printf "  (a %s retried after attempt %d, in %.1f s)\n%!" meth
        attempt delay
  | _ -> ()

let by_host () =
  Hashtbl.fold (fun h n acc -> Printf.sprintf "%s %d" h n :: acc) hosts []
  |> List.sort compare |> String.concat ", "

exception Stop

let contains ~sub s =
  let s = String.lowercase_ascii s and sub = String.lowercase_ascii sub in
  let n = String.length sub in
  let rec go i =
    i + n <= String.length s && (String.sub s i n = sub || go (i + 1))
  in
  go 0

let billing = function
  | G.Error (Api { code = 403; message; _ }) -> contains ~sub:"billing" message
  | _ -> false

(* An error as printed: the project id as PROJECT, a project number
   ([projects/123...]) as [projects/NUMBER] (Google's messages name them;
   the logs of CI are public). *)
let scrub ~project s =
  let b = Buffer.create (String.length s) in
  let n = String.length project and prefix = "projects/" in
  let at i sub =
    i + String.length sub <= String.length s
    && String.sub s i (String.length sub) = sub
  in
  let is_digit c = c >= '0' && c <= '9' in
  let rec go i =
    if i >= String.length s then ()
    else if n > 0 && at i project then (
      Buffer.add_string b "PROJECT";
      go (i + n))
    else if
      at i prefix
      && i + String.length prefix < String.length s
      && is_digit s.[i + String.length prefix]
    then (
      Buffer.add_string b "projects/NUMBER";
      let j = ref (i + String.length prefix) in
      while !j < String.length s && is_digit s.[!j] do
        incr j
      done;
      go !j)
    else (
      Buffer.add_char b s.[i];
      go (i + 1))
  in
  go 0;
  Buffer.contents b

let describe ~project = function
  | G.Error e -> scrub ~project (Format.asprintf "%a" G.pp_error e)
  | e -> scrub ~project (Printexc.to_string e)

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind
  let project = project ()
  let describe = describe ~project
  let pr fmt = Printf.printf (fmt ^^ "\n%!")
  let failures = ref 0
  let tokens = ref 0
  let billing_in_a_row = ref 0
  let c = R.client

  (* The model's text on one line. *)
  let line s = String.map (function '\n' | '\r' -> ' ' | c -> c) s

  let check what b =
    if not b then (
      incr failures;
      pr "FAILED: %s" what)
    else pr "ok: %s" what

  let usage r =
    match Vx.Response.usage r with
    | Some u ->
        tokens := !tokens + u.total_token_count;
        u.total_token_count
    | None -> 0

  (* [f ()], its failure reported; a billing 403 tried once more ([again],
     by default [f]) after 5 s, two in a row raising Stop. *)
  let call what ?again f =
    let rec go f again_ =
      R.catch
        (fun () ->
          let* v = f () in
          billing_in_a_row := 0;
          R.return (Some v))
        (fun e ->
          if billing e then (
            incr billing_in_a_row;
            pr "BILLING 403 (%s): %s" what (describe e);
            if !billing_in_a_row >= 2 then (
              pr "two billing 403s in a row: stopping";
              R.fail Stop)
            else
              match again_ with
              | Some g ->
                  let* () = R.sleep 5. in
                  go g None
              | None -> R.return None)
          else (
            incr failures;
            pr "FAILED: %s: %s" what (describe e);
            R.return None))
    in
    go f (Some (Option.value again ~default:f))

  let eu = Vx.model ~project ~location:"eu" "gemini-3.1-flash-lite"
  let global = Vx.model ~project "gemini-3.1-flash-lite"

  let cfg ?(t = 0.) n =
    Api.Generation_config.make ~temperature:t ~max_output_tokens:n ()

  let obj l =
    Api.Schema.make ~type_:OBJECT ~properties:(smap l)
      ~required:(List.map fst l) ()

  let generate () =
    pr "== generate (eu)";
    let* r =
      call "generate" (fun () ->
          R.generate ~config:(cfg 20) c eu
            (Vx.prompt
               "Name the three primary colours of paint, comma-separated, \
                nothing else."))
    in
    (match r with
    | Some r ->
        pr "  \"%s\", %d tokens" (line (Vx.Response.text r)) (usage r);
        check "an answer naming red" (contains ~sub:"red" (Vx.Response.text r))
    | None -> ());
    pr "== system instruction";
    let* r =
      call "system instruction" (fun () ->
          R.generate ~system:"Answer with one word, in French, lowercase."
            ~config:(cfg 10) c eu
            (Vx.prompt "What colour is the sky on a clear day?"))
    in
    (match r with
    | Some r ->
        pr "  \"%s\", %d tokens" (line (Vx.Response.text r)) (usage r);
        check "answered in French" (contains ~sub:"bleu" (Vx.Response.text r))
    | None -> ());
    R.return ()

  let json_mode () =
    pr "== JSON mode";
    let schema =
      obj
        [
          ("name", Api.Schema.make ~type_:STRING ());
          ("year", Api.Schema.make ~type_:INTEGER ());
        ]
    in
    let* r =
      call "JSON mode" (fun () ->
          R.generate
            ~config:(Vx.json_config ~schema ~config:(cfg 60) ())
            c eu
            (Vx.prompt
               "Who first walked on the Moon (full name), and in which year?"))
    in
    (match r with
    | Some r -> (
        let t = Vx.Response.text r in
        pr "  %s, %d tokens" (line t) (usage r);
        match Jsont_bytesrw.decode_string Jsont.json t with
        | Ok (Jsont.Object (m, _)) ->
            let mem k =
              Option.map snd (List.find_opt (fun ((n, _), _) -> n = k) m)
            in
            check "the schema's members"
              (match (mem "name", mem "year") with
              | Some (Jsont.String (n, _)), Some (Jsont.Number (y, _)) ->
                  contains ~sub:"armstrong" n && y = 1969.
              | _ -> false)
        | Ok _ | Error _ -> check "a JSON object" false)
    | None -> ());
    pr "== count_tokens";
    let* n =
      call "count_tokens" (fun () ->
          R.count_tokens ~system:"Be brief." c eu (Vx.prompt "Hello, world"))
    in
    (match n with
    | Some n ->
        pr "  %d tokens (not billed)" n.total_tokens;
        check "counted" (n.total_tokens > 0)
    | None -> ());
    R.return ()

  let chat () =
    pr "== conversation (the second turn streamed)";
    let ch = Vx.Chat.create ~config:(cfg ~t:0.2 400) eu in
    let* r =
      call "turn 1" (fun () ->
          R.send c ch [ Vx.text "My name is Ada. Reply with just: OK." ])
    in
    (match r with
    | Some r -> pr "  \"%s\", %d tokens" (line (Vx.Response.text r)) (usage r)
    | None -> ());
    let t0 = ref (R.now ()) in
    let first = ref None and n = ref 0 and len = ref 0 and last = ref None in
    let* s =
      call "turn 2 (streamed)" (fun () ->
          t0 := R.now ();
          first := None;
          n := 0;
          len := 0;
          R.chat_stream_iter c ch
            [
              Vx.text
                "In about 150 words, explain what causes ocean tides. Plain \
                 prose.";
            ]
            (fun r ->
              if !first = None then first := Some (R.now () -. !t0);
              incr n;
              len := !len + String.length (Vx.Response.text r);
              last := Some r))
    in
    let total = R.now () -. !t0 in
    (match (s, !first) with
    | Some (), Some f ->
        let toks = match !last with Some r -> usage r | None -> 0 in
        pr
          "  %d chunks, %d characters, %d tokens; first chunk at %.2f s, end \
           at %.2f s"
          !n !len toks f total;
        check "several chunks" (!n >= 3);
        check "the first chunk before the end" (total -. f >= 0.2)
    | Some (), None -> check "a chunk" false
    | None, _ -> ());
    let* r =
      call "turn 3" (fun () ->
          R.send c ch [ Vx.text "What is my name? One word." ])
    in
    (match r with
    | Some r ->
        pr "  \"%s\", %d tokens" (line (Vx.Response.text r)) (usage r);
        check "remembered across the streamed turn"
          (contains ~sub:"ada" (Vx.Response.text r))
    | None -> ());
    check "six turns" (List.length (Vx.Chat.history ch) = 6);
    R.return ()

  let functions () =
    pr "== function calling";
    let weather =
      Api.Function_declaration.make ~name:"get_weather"
        ~description:"The current weather in a city."
        ~parameters:(obj [ ("city", Api.Schema.make ~type_:STRING ()) ])
        ()
    in
    let ch =
      Vx.Chat.create ~config:(cfg 100)
        ~tools:[ Vx.function_tool [ weather ] ]
        eu
    in
    let asked = ref [] in
    let handlers =
      [
        ( "get_weather",
          fun (f : Api.Function_call.t) ->
            let city =
              match Option.bind f.args (G.String_map.find_opt "city") with
              | Some (Jsont.String (s, _)) -> s
              | _ -> "?"
            in
            asked := city :: !asked;
            R.return
              (Ok
                 (G.String_map.singleton "output"
                    (Jsont.Json.object'
                       [
                         Jsont.Json.mem
                           (Jsont.Json.name "temperature_c")
                           (Jsont.Json.number 21.);
                         Jsont.Json.mem (Jsont.Json.name "sky")
                           (Jsont.Json.string "clear");
                       ]))) );
      ]
    in
    let parts =
      [
        Vx.text
          "What is the weather in Lyon right now? Use the tool, then answer in \
           one sentence with the temperature.";
      ]
    in
    let* r =
      call "send_with_functions"
        ~again:(fun () ->
          R.send_with_functions c ch handlers
            (if Vx.Chat.pending_calls ch = [] && Vx.Chat.history ch = [] then
               parts
             else []))
        (fun () -> R.send_with_functions c ch handlers parts)
    in
    (match r with
    | Some r ->
        pr "  calls: %s; \"%s\", %d tokens (the last round)"
          (String.concat ", " (List.rev !asked))
          (line (Vx.Response.text r))
          (usage r);
        check "the function called for Lyon"
          (List.exists (contains ~sub:"lyon") !asked);
        check "the answer uses its result"
          (contains ~sub:"21" (Vx.Response.text r));
        check "no call pending" (Vx.Chat.pending_calls ch = [])
    | None -> ());
    R.return ()

  let global_ () =
    pr "== generate (global)";
    let* r =
      call "generate on global" (fun () ->
          R.generate ~config:(cfg 10) c global
            (Vx.prompt "Reply with just the word: hello"))
    in
    (match r with
    | Some r ->
        pr "  \"%s\", %d tokens (%s)"
          (line (Vx.Response.text r))
          (usage r) (Vx.endpoint global);
        check "answered" (contains ~sub:"hello" (Vx.Response.text r))
    | None -> ());
    R.return ()

  let embeddings () =
    pr "== embeddings (europe-west1)";
    let m = Vx.model ~project ~location:"europe-west1" "gemini-embedding-001" in
    let* e =
      call "embed" (fun () ->
          R.embed ~task:Retrieval_query ~dimensions:8 c m "a short sentence")
    in
    (match e with
    | Some e ->
        let t = Option.value e.token_count ~default:0 in
        tokens := !tokens + t;
        pr "  gemini-embedding-001: %d values, %d tokens"
          (Array.length e.values) t;
        check "8 values" (Array.length e.values = 8)
    | None -> ());
    let m = Vx.model ~project ~location:"europe-west1" "text-embedding-005" in
    let* l =
      call "embed_texts" (fun () ->
          R.embed_texts ~task:Retrieval_document ~dimensions:8 c m
            [ "the first text"; "a second, longer text" ])
    in
    (match l with
    | Some l ->
        List.iter
          (fun (e : Vx.embedding) ->
            let t = Option.value e.token_count ~default:0 in
            tokens := !tokens + t;
            pr "  text-embedding-005: %d values, %d tokens"
              (Array.length e.values) t)
          l;
        check "two embeddings of 8 values"
          (List.length l = 2
          && List.for_all
               (fun (e : Vx.embedding) -> Array.length e.values = 8)
               l)
    | None -> ());
    R.return ()

  let main () =
    pr "Vertex AI live check (%s)" R.name;
    let t0 = R.now () in
    R.catch
      (fun () ->
        let* () = generate () in
        let* () = json_mode () in
        let* () = chat () in
        let* () = functions () in
        let* () = global_ () in
        let* () = embeddings () in
        pr "requests sent: %d (%s); tokens: %d; %.1f s" !requests (by_host ())
          !tokens
          (R.now () -. t0);
        if !failures = 0 then (
          pr "all passed";
          R.return 0)
        else (
          pr "%d FAILED" !failures;
          R.return 1))
      (function
        | Stop ->
            pr "requests sent: %d (%s); tokens: %d" !requests (by_host ())
              !tokens;
            R.return 3
        | e -> R.fail e)
end
