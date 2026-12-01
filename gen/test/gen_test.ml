(* The library generated from discovery.json: the generator's report,
   requests (reserved expansion, query parameters, base URLs, credentials),
   and an item decoded and encoded back. *)

module Ex = Gcloud_example_v1
module Items = Ex.Projects.Items

let request ?base_url ?(auth = Gcloud_runtime.Anonymous) op =
  let r =
    Cloudflare_runtime.to_http ?base_url
      ~auth:(Gcloud_runtime.runner_auth auth)
      (Gcloud_runtime.authorize auth op)
  in
  Printf.printf "%s %s\n" r.meth r.url;
  List.iter
    (fun (k, v) -> if k <> "User-Agent" then Printf.printf "  %s: %s\n" k v)
    r.headers;
  Option.iter (Printf.printf "  %s\n") r.body

let () =
  print_endline "== generator report";
  print_string (In_channel.with_open_bin "gen.log" In_channel.input_all);
  print_endline "== requests";
  request (Items.get ~name:"projects/p 1/items/a/b" ());
  request ~base_url:"http://localhost:8085/"
    (Items.get ~name:"projects/p/items/i" ());
  request ~auth:(Gcloud_runtime.Api_key "k&y")
    (Items.list ~parent:"projects/p" ~page_size:2 ~min_size:"9007199254740993"
       ~tags:[ "a"; "b" ] ~view:FULL ());
  request ~auth:(Gcloud_runtime.Bearer "tok")
    (Items.create ~parent:"projects/p" ~item_id:"i"
       ~body:
         (Items.Item.make ~name:"n"
            ~labels:(Gcloud_runtime.String_map.singleton "k" "v")
            ())
       ());
  request (Items.delete ~name:"projects/p/items/i" ());
  request
    (Items.get_iam_policy ~resource:"projects/p/items/i"
       ~body:(Items.Get_iam_policy_request.make ())
       ());
  request
    (Ex.Projects.Others.get_iam_policy ~resource:"projects/p/others/o"
       ~body:(Ex.Projects.Others.Get_iam_policy_request.make ())
       ());
  request (Ex.Projects.Items.Notes.list ~parent:"projects/p/items/i" ());
  request
    (Ex.Files.insert ~bucket:"b/c" ~name:"x"
       ~body:(Ex.Files.File.make ~name:"x" ())
       ());
  request (Ex.Files.get ~bucket:"b" ~file:"d/e" ());
  print_endline "== decode, encode";
  let s =
    {|{"name":"projects/p/items/i","size":"9007199254740993","count":3,"ratio":0.5,"createTime":"2026-12-01T00:00:00Z",
       "labels":{"env":"prod"},"payload":{"any":[1,"x",null]},"tags":["a"],"state":"ARCHIVED",
       "parent":{"name":"projects/p/items/h","state":"ACTIVE"},"children":[{"name":"c"}],
       "owner":{"email":"e@example.com"},"unknown":1}|}
  in
  match Gcloud_runtime.decode_json Items.Item.jsont s with
  | Error e -> print_endline ("decode error: " ^ e)
  | Ok (i : Items.Item.t) ->
      Printf.printf "size: %s, state: %s, parent's state: %s\n"
        (Option.get i.size)
        (Items.Item_state.to_string (Option.get i.state))
        (match i.parent with
        | Some { state = Some s; _ } -> Items.Item_state.to_string s
        | _ -> "?");
      print_endline
        (Result.get_ok (Jsont_bytesrw.encode_string Items.Item.jsont i))
