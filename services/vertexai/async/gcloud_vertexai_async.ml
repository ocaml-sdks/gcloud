open Async_kernel

module Runner = struct
  include Gcloud_async.Runner

  let default_project = Gcloud_async.Client.project
  let retry_policy = Gcloud_async.Client.retry_policy
end

include Gcloud_vertexai.Make (Runner)

(* Each chunk written once the reader has taken the previous one
   (pushback); closing the pipe ends the transfer, also while a chunk is
   awaited (the read in flight is abandoned, its failure kept from the
   monitor). *)
let pipe start =
  Pipe.create_reader ~close_on_exception:false (fun w ->
      let fail e = Pipe.write_if_open w (Error e) in
      Deferred.bind
        (Monitor.try_with ~extract_exn:true (fun () ->
             start (fun next ->
                 let rec loop () =
                   if Pipe.is_closed w then return ()
                   else
                     Deferred.bind
                       (choose
                          [
                            choice (Monitor.try_with ~extract_exn:true next)
                              (fun r -> `Next r);
                            choice (Pipe.closed w) (fun () -> `Closed);
                          ])
                       ~f:(function
                         | `Closed | `Next (Ok None) -> return ()
                         | `Next (Error e) -> raise e
                         | `Next (Ok (Some r)) ->
                             Deferred.bind (Pipe.write_if_open w (Ok r)) ~f:loop)
                 in
                 loop ())))
        ~f:(function Ok () -> return () | Error e -> fail e))

let stream ?system ?config ?tools ?tool_config ?safety ?timeout client model
    contents =
  pipe
    (with_stream ?system ?config ?tools ?tool_config ?safety ?timeout client
       model contents)

let chat_stream ?timeout client chat parts =
  pipe (send_stream ?timeout client chat parts)

(* The deferred determined once send_stream's is (the turn recorded or not,
   the conversation released), whatever ends it. *)
let chat_stream' ?timeout client chat parts =
  let released = Ivar.create () in
  let start f =
    Monitor.protect ~extract_exn:true
      ~finally:(fun () ->
        Ivar.fill_if_empty released ();
        return ())
      (fun () -> send_stream ?timeout client chat parts f)
  in
  (pipe start, Ivar.read released)
