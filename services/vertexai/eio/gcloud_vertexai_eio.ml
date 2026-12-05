module Runner = struct
  include Gcloud_eio.Runner

  let default_project = Gcloud_eio.Client.project
  let retry_policy = Gcloud_eio.Client.retry_policy
end

include Gcloud_vertexai.Make (Runner)

(* Memoised: forced again, a node gives the same chunk (or raises the same
   exception) without reading the transfer again. *)
let seq next =
  let rec go () =
    match next () with None -> Seq.Nil | Some r -> Seq.Cons (r, go)
  in
  Seq.memoize go

let stream ?system ?config ?tools ?tool_config ?safety ?timeout client model
    contents f =
  with_stream ?system ?config ?tools ?tool_config ?safety ?timeout client model
    contents (fun next -> f (seq next))

let chat_stream ?timeout client chat parts f =
  send_stream ?timeout client chat parts (fun next -> f (seq next))
