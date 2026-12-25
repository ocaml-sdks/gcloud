(* Scenarios with Gcloud_vertexai_lwt. *)

module Vx = Gcloud_vertexai_lwt

let ( let* ) = Lwt.bind

module S = Vx_scenarios.Scenarios.Make (struct
  include Vx

  let client ?(timeout = 10.) ?log base_url =
    Gcloud_lwt.Client.make ~base_url ~timeout ?log ~project:"p"
      ~retry:
        (Gcloud_runtime.Retry.make ~initial_delay:0.01 ~max_delay:0.01
           ~rate_limit_delay:0.01 ())
      Gcloud_runtime.Anonymous

  (* Fake_api.silent's port, through the backend's HTTP/2 client. *)
  let with_unready ?log f =
    let base_url, free = Fake_api.silent () in
    Offline_http_lwt.with_h2c (fun () ->
        Lwt.finalize
          (fun () -> f (client ?log base_url))
          (fun () ->
            free ();
            Lwt.return ()))

  let return = Lwt.return
  let bind = Lwt.bind
  let catch = Lwt.catch
  let sleep = Lwt_unix.sleep

  let both f g =
    let* (), v = Lwt.both (f ()) (g ()) in
    Lwt.return v

  let text = Gcloud_vertexai.Response.text

  let stream_texts c m p =
    Vx.stream c m p (fun s -> Lwt.map (List.map text) (Lwt_stream.to_list s))

  (* The stream left after its first chunk: f's promise determined. *)
  let stream_first c m p =
    Vx.stream c m p (fun s ->
        Lwt.map (function Some r -> text r | None -> "-") (Lwt_stream.get s))

  (* Lwt.cancel on the stream's promise while it waits for the second
     chunk. Bounded: 5 s. *)
  let cancel_stream c m p ~on_first =
    let started, wake = Lwt.wait () in
    let s =
      Vx.stream c m p (fun s ->
          let* r = Lwt_stream.get s in
          on_first (match r with Some r -> text r | None -> "-");
          Lwt.wakeup_later wake ();
          Lwt.map (fun _ -> ()) (Lwt_stream.get s))
    in
    let* () = started in
    let* () = Lwt.pause () in
    Lwt.cancel s;
    Lwt.pick
      [
        Lwt.catch
          (fun () -> Lwt.map (fun () -> "not cancelled") s)
          (function
            | Lwt.Canceled -> Lwt.return "cancelled (Lwt.cancel)"
            | e -> Lwt.return (Printexc.to_string e));
        Lwt.map (fun () -> "not cancelled after 5 s") (Lwt_unix.sleep 5.);
      ]

  let chat_stream_texts c ch parts =
    Vx.chat_stream c ch parts (fun s ->
        Lwt.map (List.map text) (Lwt_stream.to_list s))

  let stream_peek c m p =
    Vx.stream c m p (fun s ->
        let* empty = Lwt_stream.is_empty s in
        let* l = Lwt_stream.to_list s in
        Lwt.return (empty, List.map text l))

  (* f's promise determined after n chunks. *)
  let chat_stream_leave c ch parts n =
    Vx.chat_stream c ch parts (fun s ->
        let rec go k acc =
          if k = 0 then Lwt.return (List.rev acc)
          else
            let* r = Lwt_stream.get s in
            match r with
            | Some r -> go (k - 1) (text r :: acc)
            | None -> Lwt.return (List.rev acc)
        in
        go n [])

  (* Lwt.cancel on f's promise. *)
  let cancel =
    Some
      (fun f ~after ->
        let p = f () in
        let* () = after () in
        Lwt.cancel p;
        Lwt.catch
          (fun () -> Lwt.map (fun s -> "not cancelled: " ^ s) p)
          (function
            | Lwt.Canceled -> Lwt.return "cancelled"
            | e -> Lwt.return (Printexc.to_string e)))
end)

let () =
  let server = Fake_api.start () in
  Lwt_main.run (S.main server);
  Fake_api.stop server
