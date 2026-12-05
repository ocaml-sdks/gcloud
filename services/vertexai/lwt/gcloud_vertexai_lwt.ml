module Runner = struct
  include Gcloud_lwt.Runner

  let default_project = Gcloud_lwt.Client.project
  let retry_policy = Gcloud_lwt.Client.retry_policy
end

include Gcloud_vertexai.Make (Runner)

(* Pulled: a chunk is read when the consumer asks for it, so that nothing
   accumulates. *)
let stream ?system ?config ?tools ?tool_config ?safety client model contents f =
  with_stream ?system ?config ?tools ?tool_config ?safety client model contents
    (fun next -> f (Lwt_stream.from next))

let chat_stream client chat parts f =
  send_stream client chat parts (fun next -> f (Lwt_stream.from next))
