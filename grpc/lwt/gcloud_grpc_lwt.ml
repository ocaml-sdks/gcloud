module Runner = struct
  type 'a io = 'a Lwt.t

  let return = Lwt.return
  let bind = Lwt.bind
  let fail = Lwt.fail
  let catch = Lwt.catch

  let wait register =
    let p, r = Lwt.task () in
    let undo =
      register (fun v -> if Lwt.is_sleeping p then Lwt.wakeup_later r v)
    in
    Lwt.on_cancel p undo;
    p

  let now = Unix.gettimeofday

  type scope = unit

  let spawn () f = Lwt.async f

  let timer () d f =
    let p = Lwt_unix.sleep d in
    Lwt.on_success p f;
    fun () -> Lwt.cancel p

  type socket = { fd : Lwt_unix.file_descr; mutable closed : bool }

  let ignore_sigpipe = lazy (Sys.set_signal Sys.sigpipe Sys.Signal_ignore)

  let connect () ~host ~port =
    Lazy.force ignore_sigpipe;
    let open Lwt.Syntax in
    let* addrs =
      Lwt_unix.getaddrinfo host (string_of_int port)
        [ Unix.AI_SOCKTYPE Unix.SOCK_STREAM ]
    in
    (* The addresses in order, until one connects. *)
    let rec try_ = function
      | [] -> Lwt.fail (Failure (Printf.sprintf "%s: no address" host))
      | (ai : Unix.addr_info) :: rest ->
          let fd = Lwt_unix.socket ai.ai_family ai.ai_socktype ai.ai_protocol in
          Lwt.catch
            (fun () ->
              let* () = Lwt_unix.connect fd ai.ai_addr in
              Lwt_unix.setsockopt fd Unix.TCP_NODELAY true;
              Lwt.return { fd; closed = false })
            (fun e ->
              let* () =
                Lwt.catch
                  (fun () -> Lwt_unix.close fd)
                  (fun _ -> Lwt.return_unit)
              in
              if rest = [] then Lwt.fail e else try_ rest)
    in
    try_ addrs

  let read s buf ~off ~len =
    if s.closed then Lwt.return 0
    else
      Lwt.catch
        (fun () -> Lwt_bytes.read s.fd buf off len)
        (function
          | Unix.Unix_error
              ((Unix.EBADF | Unix.ECONNRESET | Unix.ENOTCONN), _, _)
            when s.closed ->
              Lwt.return 0
          | e -> Lwt.fail e)

  let write s strings =
    let open Lwt.Syntax in
    let rec all str off =
      if off >= String.length str then Lwt.return_unit
      else
        let* n = Lwt_unix.write_string s.fd str off (String.length str - off) in
        all str (off + n)
    in
    let rec each = function
      | [] -> Lwt.return_unit
      | str :: rest ->
          let* () = all str 0 in
          each rest
    in
    each strings

  let close s =
    if not s.closed then (
      s.closed <- true;
      (try Lwt_unix.shutdown s.fd Unix.SHUTDOWN_ALL
       with Unix.Unix_error _ -> ());
      Lwt.async (fun () ->
          Lwt.catch (fun () -> Lwt_unix.close s.fd) (fun _ -> Lwt.return_unit)))
end

module C = Gcloud_grpc.Client.Make (Runner)
include C

let credentials_of ?quota_project c =
  let c =
    match quota_project with
    | Some _ -> Gcloud_lwt.Auth.with_quota_project quota_project c
    | None -> c
  in
  Gcloud_lwt.Auth.credentials_provider c

let channel ?config ?port ?transport ?credentials ?quota_project ?on_event host
    =
  let credentials = Option.map (credentials_of ?quota_project) credentials in
  Channel.create ?config ?port ?transport ?credentials ?on_event () host

let default_channel ?config ?port ?scopes ?quota_project ?on_event host =
  Lwt.bind
    (Gcloud_lwt.Auth.default (Gcloud_lwt.http ()) ?scopes ?quota_project ())
    (function
      | Ok c -> Lwt.return (channel ?config ?port ?on_event ~credentials:c host)
      | Error e -> Lwt.fail (Gcloud_runtime.Error (Gcloud_runtime.Auth e)))
