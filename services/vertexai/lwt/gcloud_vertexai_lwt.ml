module Runner = struct
  include Gcloud_lwt.Runner

  let default_project = Gcloud_lwt.Client.project
  let retry_policy = Gcloud_lwt.Client.retry_policy
end

include Gcloud_vertexai.Make (Runner)

(* Pulled: a chunk is read when the consumer asks for it, so that nothing
   accumulates. After a failure, every read fails with it (the layer's
   next): the stream is not closed, so that a consumer that catches it
   does not take what follows for the end of the answer. *)
let stream ?system ?config ?tools ?tool_config ?safety ?timeout client model
    contents f =
  with_stream ?system ?config ?tools ?tool_config ?safety ?timeout client model
    contents (fun next -> f (Lwt_stream.from next))

let chat_stream ?timeout client chat parts f =
  send_stream ?timeout client chat parts (fun next -> f (Lwt_stream.from next))
