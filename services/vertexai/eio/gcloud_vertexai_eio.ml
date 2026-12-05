module Runner = struct
  include Gcloud_eio.Runner

  let default_project = Gcloud_eio.Client.project
  let retry_policy = Gcloud_eio.Client.retry_policy
end

include Gcloud_vertexai.Make (Runner)

let seq next =
  let rec go () =
    match next () with None -> Seq.Nil | Some r -> Seq.Cons (r, go)
  in
  go

let stream ?system ?config ?tools ?tool_config ?safety client model contents f =
  with_stream ?system ?config ?tools ?tool_config ?safety client model contents
    (fun next -> f (seq next))

let chat_stream client chat parts f =
  send_stream client chat parts (fun next -> f (seq next))
