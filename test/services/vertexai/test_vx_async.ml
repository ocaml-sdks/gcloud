(* Scenarios with Gcloud_vertexai_async. *)

open Async_kernel
module Vx = Gcloud_vertexai_async

module S = Vx_scenarios.Scenarios.Make (struct
  include Vx

  let client ?(timeout = 10.) ?log base_url =
    Gcloud_async.Client.make ~base_url ~timeout ?log ~project:"p"
      ~retry:
        (Gcloud_runtime.Retry.make ~initial_delay:0.01 ~max_delay:0.01
           ~rate_limit_delay:0.01 ())
      Gcloud_runtime.Anonymous

  (* Fake_api.silent's port, through the backend's HTTP/2 client. *)
  let with_unready ?log f =
    let base_url, free = Fake_api.silent () in
    Offline_http_async.with_h2c (fun () ->
        Monitor.protect
          (fun () -> f (client ?log base_url))
          ~finally:(fun () ->
            free ();
            Deferred.return ()))

  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let catch = Gcloud_async.Io.catch
  let sleep d = Async_unix.after (Core.Time_float.Span.of_sec d)

  let both f g =
    Deferred.map (Deferred.both (f ()) (g ())) ~f:(fun ((), v) -> v)

  let text = Gcloud_vertexai.Response.text

  let stream_texts c m p =
    Deferred.map
      (Pipe.to_list (Vx.stream c m p))
      ~f:(List.map (function Ok r -> text r | Error e -> raise e))

  (* The pipe closed after its first chunk. *)
  let stream_first c m p =
    let pipe = Vx.stream c m p in
    Deferred.map (Pipe.read pipe) ~f:(fun r ->
        Pipe.close_read pipe;
        match r with
        | `Ok (Ok r) -> text r
        | `Ok (Error e) -> raise e
        | `Eof -> "-")

  (* No cancellation in Async: the pipe closed while its producer waits
     for the second chunk. *)
  let cancel_stream c m p ~on_first =
    let pipe = Vx.stream c m p in
    Deferred.bind (Pipe.read pipe) ~f:(fun r ->
        (match r with
        | `Ok (Ok r) -> on_first (text r)
        | `Ok (Error e) -> raise e
        | `Eof -> on_first "-");
        Pipe.close_read pipe;
        return "cancelled (the pipe closed)")

  let chat_stream_texts c ch parts =
    Deferred.map
      (Pipe.to_list (Vx.chat_stream c ch parts))
      ~f:(List.map (function Ok r -> text r | Error e -> raise e))

  let stream_peek c m p =
    let pipe = Vx.stream c m p in
    Deferred.bind (Pipe.values_available pipe) ~f:(fun v ->
        Deferred.map (Pipe.to_list pipe) ~f:(fun l ->
            ( v = `Eof,
              List.map (function Ok r -> text r | Error e -> raise e) l )))

  (* The pipe closed after n chunks, then the release awaited. *)
  let chat_stream_leave c ch parts n =
    let pipe, released = Vx.chat_stream' c ch parts in
    let rec go k acc =
      if k = 0 then return (List.rev acc)
      else
        Deferred.bind (Pipe.read pipe) ~f:(function
          | `Ok (Ok r) -> go (k - 1) (text r :: acc)
          | `Ok (Error e) -> raise e
          | `Eof -> return (List.rev acc))
    in
    Deferred.bind (go n []) ~f:(fun l ->
        Pipe.close_read pipe;
        Deferred.map released ~f:(fun () -> l))

  (* Async has no cancellation. *)
  let cancel = None
end)

let () =
  let server = Fake_api.start () in
  Async_unix.Thread_safe.block_on_async_exn (fun () -> S.main server);
  Fake_api.stop server
