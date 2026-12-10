(* The fake gRPC server (gcloud-grpc.fake) on a localhost TCP port, in a
   thread: each connection gets a Gcloud_grpc_fake.t of its own, fed by a
   select loop. The thread stops on [stop], or after [lifetime] seconds
   whatever happens. *)

module Fake = Gcloud_grpc_fake

type t = {
  port : int;
  mutex : Mutex.t;
  mutable servers : Fake.t list; (* newest first *)
  mutable stopping : bool;
  thread : Thread.t option ref;
}

let locked t f =
  Mutex.lock t.mutex;
  match f () with
  | v ->
      Mutex.unlock t.mutex;
      v
  | exception e ->
      Mutex.unlock t.mutex;
      raise e

let servers t = locked t (fun () -> List.rev t.servers)

let rec write_all fd s off =
  if off < String.length s then
    let n = Unix.write_substring fd s off (String.length s - off) in
    write_all fd s (off + n)

let loop t listen make lifetime =
  let deadline = Unix.gettimeofday () +. lifetime in
  let conns = ref [] in
  let buf = Bytes.create 65536 in
  let close_conn (fd, _) =
    (try Unix.close fd with Unix.Unix_error _ -> ());
    conns := List.filter (fun (f, _) -> f != fd) !conns
  in
  let flush (fd, server) =
    let out = locked t (fun () -> Fake.output server) in
    match write_all fd out 0 with
    | () ->
        if locked t (fun () -> Fake.is_closed server) then
          close_conn (fd, server)
    | exception Unix.Unix_error _ -> close_conn (fd, server)
  in
  while
    (not (locked t (fun () -> t.stopping))) && Unix.gettimeofday () < deadline
  do
    let fds = listen :: List.map fst !conns in
    let ready, _, _ =
      try Unix.select fds [] [] 0.02
      with Unix.Unix_error (Unix.EINTR, _, _) -> ([], [], [])
    in
    List.iter
      (fun fd ->
        if fd == listen then (
          let c, _ = Unix.accept listen in
          Unix.setsockopt c Unix.TCP_NODELAY true;
          let server =
            locked t (fun () ->
                let s = make () in
                t.servers <- s :: t.servers;
                s)
          in
          conns := (c, server) :: !conns;
          flush (c, server))
        else
          match List.find_opt (fun (f, _) -> f == fd) !conns with
          | None -> ()
          | Some ((_, server) as conn) -> (
              match Unix.read fd buf 0 (Bytes.length buf) with
              | 0 ->
                  locked t (fun () -> Fake.input_eof server);
                  close_conn conn
              | n ->
                  locked t (fun () ->
                      Fake.input server (Bytes.sub_string buf 0 n));
                  flush conn
              | exception Unix.Unix_error _ -> close_conn conn))
      ready;
    (* Output made outside of input (e.g. by [with_servers]). *)
    List.iter flush !conns
  done;
  List.iter
    (fun (fd, _) -> try Unix.close fd with Unix.Unix_error _ -> ())
    !conns;
  Unix.close listen

let start ?tls ?(lifetime = 60.) handler =
  let listen = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listen Unix.SO_REUSEADDR true;
  Unix.bind listen (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listen 16;
  let port =
    match Unix.getsockname listen with
    | Unix.ADDR_INET (_, p) -> p
    | _ -> assert false
  in
  let t =
    {
      port;
      mutex = Mutex.create ();
      servers = [];
      stopping = false;
      thread = ref None;
    }
  in
  let make () = Fake.create ?tls handler in
  t.thread := Some (Thread.create (fun () -> loop t listen make lifetime) ());
  t

let port t = t.port

(* [f] with the servers, the lock held (the servers' state is changed by
   the server's thread otherwise). *)
let with_servers t f = locked t (fun () -> f (List.rev t.servers))

let stop t =
  locked t (fun () -> t.stopping <- true);
  Option.iter Thread.join !(t.thread)
