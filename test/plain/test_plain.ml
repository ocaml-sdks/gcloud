(* Error messages that gcloud renders from a jsont error, with jsont styling
   its own (see dune): none holds an ANSI escape, and each is one line. The
   output shows them without escapes either way, flagged STYLED if they had
   any. *)
module G = Gcloud_runtime

let styled s = String.contains s '\027'

let show name s =
  Printf.printf "%-26s %s%s: %s\n" name
    (if styled s then "STYLED" else "plain")
    (if String.contains s '\n' then ", several lines" else "")
    (String.map (function '\n' -> '|' | c -> c) (G.plain s))

let invalid name f =
  match f () with
  | _ -> Printf.printf "%-26s no error\n" name
  | exception Invalid_argument m -> show name m

let decoded name codec s f =
  match G.decode_json codec s with Error e -> show name e | Ok v -> f v

(* A codec that cannot encode, in a member: jsont adds the path to the
   member to the message, styled. *)
let refused =
  Jsont.map ~kind:"refused" ~dec:Fun.id
    ~enc:(fun _ -> Jsont.Error.msg Jsont.Meta.none "cannot encode")
    Jsont.string

let box =
  Jsont.Object.map ~kind:"box" Fun.id
  |> Jsont.Object.mem "inside" refused ~enc:Fun.id
  |> Jsont.Object.finish

type thing = { name : string }

let thing =
  Jsont.Object.map ~kind:"thing" (fun name -> { name })
  |> Jsont.Object.mem "name" Jsont.string ~enc:(fun t -> t.name)
  |> Jsont.Object.finish

let raw =
  Jsont.Object.map ~kind:"raw" Fun.id
  |> Jsont.Object.mem "raw" G.base64url ~enc:Fun.id
  |> Jsont.Object.finish

let () =
  (* That jsont styles its messages here, else this test checks nothing. *)
  Printf.printf "jsont styles its messages: %b\n"
    (match Jsont.Json.decode thing (Jsont.Json.object' []) with
    | Error e -> styled e
    | Ok _ -> false);
  invalid "with_nulls" (fun () ->
      G.with_nulls [ [ "inside" ] ]
        (G.make ~meth:`POST ~path:"/x"
           ~body:(G.Json_body (box, "x"))
           ~response:G.Text ()));
  invalid "Page.next, a body token" (fun () ->
      G.Page.next
        (G.make ~meth:`POST ~path:"/x"
           ~body:(G.Json_body (box, "x"))
           ~paging:G.Page.body
           ~response:
             (G.Json
                (G.Page.jsont ~items:(fun _ -> []) ~next:(fun _ -> None) thing))
           ())
        { response = { name = "" }; items = []; next_page_token = Some "t" });
  decoded "base64url" raw {|{"raw": "!!"}|} (fun _ ->
      print_endline "base64url: decoded?");
  decoded "stream, an element" (G.stream thing) {|[{"name": "a"}, {"name": 1}]|}
    (fun _ -> print_endline "stream: decoded?");
  decoded "stream, an error not read" (G.stream thing)
    {|[{"name": "a"}, {"error": {"code": "x"}}]|} (fun _ ->
      print_endline "stream: decoded?");
  decoded "an operation"
    (G.Operation.jsont (G.Operation.no_poll "tests") thing)
    {|{"name": "operations/1", "done": true, "metadata": {"name": 2},
       "response": {"name": 3}}|}
    (fun op ->
      (match G.Operation.metadata_as thing op with
      | Some (Error m) -> show "Operation.metadata_as" m
      | _ -> print_endline "metadata_as: decoded?");
      match G.Operation.result op with
      | Some (Error e) ->
          show "Operation.result" (Format.asprintf "%a" G.pp_error e)
      | _ -> print_endline "result: decoded?");
  match Gcloud_auth.File.of_string {|{"type": "authorized_user",|} with
  | Error m -> show "a credential file" m
  | Ok _ -> print_endline "credential file: read?"
