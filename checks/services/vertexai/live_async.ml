(* The live check (scenario.ml) with Gcloud_vertexai_async. *)

open Async_kernel

let () =
  exit
    (Async_unix.Thread_safe.block_on_async_exn (fun () ->
         Deferred.bind
           (Gcloud_async.Client.default ~log:Vx_live_scenario.Scenario.log ())
           ~f:(fun client ->
             let module S = Vx_live_scenario.Scenario.Make (struct
               include Gcloud_vertexai_async

               let name = "async"
               let client = client
               let return = Deferred.return
               let bind x f = Deferred.bind x ~f
               let catch = Gcloud_async.Io.catch
               let fail = Gcloud_async.Io.fail
               let now = Unix.gettimeofday
               let sleep d = Async_unix.after (Core.Time_float.Span.of_sec d)

               (* Read one element at a time: the next is taken from the
                  transfer once this one is. *)
               let chat_stream_iter c ch parts f =
                 let r = chat_stream c ch parts in
                 let rec loop () =
                   Deferred.bind (Pipe.read r) ~f:(function
                     | `Eof -> Deferred.return ()
                     | `Ok (Ok x) ->
                         f x;
                         loop ()
                     | `Ok (Error e) -> Gcloud_async.Io.fail e)
                 in
                 loop ()
             end) in
             S.main ())))
