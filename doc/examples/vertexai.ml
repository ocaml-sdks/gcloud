(* Examples of doc/services/vertexai.md. *)

module Lwt_example = struct
  let ( let* ) = Lwt.bind

  let first () =
    (* BEGIN first *)
    let* client = Gcloud_lwt.Client.default () in
    let model = Gcloud_vertexai.model ~location:"eu" "gemini-3.1-flash-lite" in
    let* r =
      Gcloud_vertexai_lwt.generate client model
        (Gcloud_vertexai.prompt "Name the three primary colours.")
    in
    print_endline (Gcloud_vertexai.Response.text r);
    (* END first *)
    Lwt.return ()

  let options client model =
    (* BEGIN options *)
    let config =
      Gcloud_vertexai.Api.Generation_config.make ~temperature:0.2
        ~max_output_tokens:200 ()
    in
    let* r =
      Gcloud_vertexai_lwt.generate ~system:"Answer in French." ~config client
        model
        (Gcloud_vertexai.prompt "What colour is the sky?")
    in
    (match Gcloud_vertexai.Response.usage r with
    | Some u -> Printf.printf "%d tokens\n" u.total_token_count
    | None -> ());
    (* END options *)
    Lwt.return ()

  let stream client model =
    (* BEGIN lwt-stream *)
    Gcloud_vertexai_lwt.stream client model
      (Gcloud_vertexai.prompt "Explain the tides in 150 words.") (fun chunks ->
        Lwt_stream.iter
          (fun r -> print_string (Gcloud_vertexai.Response.text r))
          chunks)
  (* END lwt-stream *)

  let fold client model =
    (* BEGIN fold *)
    Gcloud_vertexai_lwt.fold_stream client model
      (Gcloud_vertexai.prompt "Explain the tides in 150 words.")
      (fun n r ->
        print_string (Gcloud_vertexai.Response.text r);
        Lwt.return (n + 1))
      0
  (* END fold *)

  let chat client model =
    (* BEGIN chat *)
    let chat = Gcloud_vertexai.Chat.create ~system:"Be brief." model in
    let* _ =
      Gcloud_vertexai_lwt.send client chat
        [ Gcloud_vertexai.text "My name is Ada." ]
    in
    let* () =
      Gcloud_vertexai_lwt.chat_stream client chat
        [ Gcloud_vertexai.text "Explain the tides." ]
        (Lwt_stream.iter (fun r ->
             print_string (Gcloud_vertexai.Response.text r)))
    in
    let* r =
      Gcloud_vertexai_lwt.send client chat
        [ Gcloud_vertexai.text "What is my name?" ]
    in
    print_endline (Gcloud_vertexai.Response.text r);
    (* END chat *)
    Lwt.return chat

  let save model chat =
    (* BEGIN save *)
    let saved =
      List.map Gcloud_vertexai.Turn.to_json (Gcloud_vertexai.Chat.history chat)
    in
    let history =
      List.map
        (fun j ->
          match Gcloud_vertexai.Turn.of_json j with
          | Ok t -> t
          | Error e -> failwith e)
        saved
    in
    let chat = Gcloud_vertexai.Chat.create ~system:"Be brief." ~history model in
    (* END save *)
    chat

  let functions client model =
    (* BEGIN functions *)
    let module Api = Gcloud_vertexai.Api in
    let weather =
      Api.Function_declaration.make ~name:"get_weather"
        ~description:"The current weather in a city."
        ~parameters:
          (Api.Schema.make ~type_:OBJECT
             ~properties:
               (Gcloud_runtime.String_map.singleton "city"
                  (Api.Schema.make ~type_:STRING ()))
             ~required:[ "city" ] ())
        ()
    in
    let chat =
      Gcloud_vertexai.Chat.create
        ~tools:[ Gcloud_vertexai.function_tool [ weather ] ]
        model
    in
    let get_weather (call : Api.Function_call.t) =
      match
        Option.bind call.args (Gcloud_runtime.String_map.find_opt "city")
      with
      | Some (Jsont.String (city, _)) ->
          Lwt.return
            (Ok
               (Gcloud_runtime.String_map.singleton "output"
                  (Jsont.Json.string (city ^ ": 21 °C, clear"))))
      | _ -> Lwt.return (Error "no city given")
    in
    let* r =
      Gcloud_vertexai_lwt.send_with_functions client chat
        [ ("get_weather", get_weather) ]
        [ Gcloud_vertexai.text "What is the weather in Lyon?" ]
    in
    print_endline (Gcloud_vertexai.Response.text r);
    (* END functions *)
    Lwt.return ()

  let json client model =
    (* BEGIN json *)
    let module Api = Gcloud_vertexai.Api in
    let schema =
      Api.Schema.make ~type_:OBJECT
        ~properties:
          Gcloud_runtime.String_map.(
            empty
            |> add "name" (Api.Schema.make ~type_:STRING ())
            |> add "year" (Api.Schema.make ~type_:INTEGER ()))
        ~required:[ "name"; "year" ] ()
    in
    let* r =
      Gcloud_vertexai_lwt.generate
        ~config:(Gcloud_vertexai.json_config ~schema ())
        client model
        (Gcloud_vertexai.prompt "Who first walked on the Moon, and when?")
    in
    let answer =
      Jsont_bytesrw.decode_string Jsont.json (Gcloud_vertexai.Response.text r)
    in
    (* END json *)
    Lwt.return answer

  let embed client =
    (* BEGIN embed *)
    let gemini =
      Gcloud_vertexai.model ~location:"europe-west1" "gemini-embedding-001"
    in
    let* e =
      Gcloud_vertexai_lwt.embed ~task:Retrieval_query ~dimensions:256 client
        gemini "How do tides work?"
    in
    Printf.printf "%d values\n" (Array.length e.values);
    let text =
      Gcloud_vertexai.model ~location:"europe-west1" "text-embedding-005"
    in
    let* l =
      Gcloud_vertexai_lwt.embed_texts ~task:Retrieval_document client text
        [ "The Moon pulls the oceans."; "The Sun does too, less." ]
    in
    (* END embed *)
    Lwt.return (e, l)

  let generated client model =
    (* BEGIN generated *)
    let module Api = Gcloud_vertexai.Api in
    let* endpoint = Gcloud_vertexai_lwt.resolve client model in
    let* t =
      Gcloud_lwt.run client
        (Api.Projects.Locations.Publishers.Models.compute_tokens ~endpoint
           ~body:
             (Api.Compute_tokens_request.make ~model:endpoint
                ~contents:(Gcloud_vertexai.prompt "Hello, world")
                ())
           ())
    in
    (* END generated *)
    Lwt.return t
end

module Eio_example = struct
  let stream client model =
    (* BEGIN eio-stream *)
    Gcloud_vertexai_eio.stream client model
      (Gcloud_vertexai.prompt "Explain the tides in 150 words.")
      (Seq.iter (fun r -> print_string (Gcloud_vertexai.Response.text r)))
  (* END eio-stream *)
end

module Async_example = struct
  open Async

  let stream client model =
    (* BEGIN async-stream *)
    let chunks =
      Gcloud_vertexai_async.stream client model
        (Gcloud_vertexai.prompt "Explain the tides in 150 words.")
    in
    Pipe.iter_without_pushback chunks ~f:(function
      | Ok r -> print_string (Gcloud_vertexai.Response.text r)
      | Error e -> raise e)
  (* END async-stream *)
end
