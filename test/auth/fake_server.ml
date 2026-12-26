type request = {
  meth : string;
  target : string;
  headers : (string * string) list;
  body : string;
}

type response = {
  status : int;
  headers : (string * string) list;
  body : string;
}

type t = {
  socket : Unix.file_descr;
  port : int;
  handler : (request -> response) Atomic.t;
  log : request list Atomic.t;
  stopping : bool Atomic.t;
  mutable thread : Thread.t option;
}

let json ?(status = 200) ?(headers = []) body =
  { status; headers = ("Content-Type", "application/json") :: headers; body }

let header (r : request) k = List.assoc_opt k r.headers

let reason = function
  | 200 -> "OK"
  | 400 -> "Bad Request"
  | 401 -> "Unauthorized"
  | 403 -> "Forbidden"
  | 404 -> "Not Found"
  | 500 -> "Internal Server Error"
  | 503 -> "Service Unavailable"
  | _ -> "Status"

let rec write_all fd s off len =
  if len > 0 then
    let n = Unix.write_substring fd s off len in
    write_all fd s (off + n) (len - n)

let send fd s = write_all fd s 0 (String.length s)

(* Reads a request: head, then a Content-Length body. *)
let read_request fd =
  let buf = Buffer.create 1024 and chunk = Bytes.create 4096 in
  let rec fill_until pred =
    if pred () then true
    else
      let n = Unix.read fd chunk 0 (Bytes.length chunk) in
      if n = 0 then false
      else (
        Buffer.add_subbytes buf chunk 0 n;
        fill_until pred)
  in
  let head_end () =
    let s = Buffer.contents buf in
    let rec find i =
      if i + 3 >= String.length s then None
      else if String.sub s i 4 = "\r\n\r\n" then Some i
      else find (i + 1)
    in
    find 0
  in
  if not (fill_until (fun () -> head_end () <> None)) then None
  else
    let e = Option.get (head_end ()) in
    let s = Buffer.contents buf in
    let lines = String.split_on_char '\n' (String.sub s 0 e) in
    let lines = List.map String.trim lines in
    match lines with
    | [] -> None
    | first :: rest ->
        let meth, target =
          match String.split_on_char ' ' first with
          | m :: t :: _ -> (m, t)
          | _ -> ("?", "?")
        in
        let headers =
          List.filter_map
            (fun l ->
              match String.index_opt l ':' with
              | Some i ->
                  Some
                    ( String.lowercase_ascii (String.sub l 0 i),
                      String.trim
                        (String.sub l (i + 1) (String.length l - i - 1)) )
              | None -> None)
            rest
        in
        let length =
          Option.value ~default:0
            (Option.bind
               (List.assoc_opt "content-length" headers)
               int_of_string_opt)
        in
        if List.assoc_opt "expect" headers = Some "100-continue" then
          send fd "HTTP/1.1 100 Continue\r\n\r\n";
        let start = e + 4 in
        ignore (fill_until (fun () -> Buffer.length buf - start >= length));
        let body =
          Buffer.sub buf start (min length (Buffer.length buf - start))
        in
        Some { meth; target; headers; body }

exception Drop

let serve t fd =
  match read_request fd with
  | None -> ()
  | Some r -> (
      let rec push () =
        let l = Atomic.get t.log in
        if not (Atomic.compare_and_set t.log l (r :: l)) then push ()
      in
      push ();
      match
        try Some ((Atomic.get t.handler) r) with
        | Drop -> None
        | e -> Some { status = 500; headers = []; body = Printexc.to_string e }
      with
      | None -> ()
      | Some resp ->
          let b = Buffer.create 256 in
          Printf.bprintf b "HTTP/1.1 %d %s\r\n" resp.status (reason resp.status);
          List.iter
            (fun (k, v) -> Printf.bprintf b "%s: %s\r\n" k v)
            resp.headers;
          Printf.bprintf b "Content-Length: %d\r\nConnection: close\r\n\r\n%s"
            (String.length resp.body) resp.body;
          send fd (Buffer.contents b))

let loop t () =
  while not (Atomic.get t.stopping) do
    match Unix.accept t.socket with
    | fd, _ -> (
        (* A silent client must not hang the tests. *)
        Unix.setsockopt_float fd Unix.SO_RCVTIMEO 10.;
        (try serve t fd with Unix.Unix_error _ -> ());
        try Unix.close fd with Unix.Unix_error _ -> ())
    | exception Unix.Unix_error _ -> ()
  done

let listen_ t =
  if t.thread = None then (
    Unix.listen t.socket 128;
    t.thread <- Some (Thread.create (loop t) ()))

let start ?(listen = true) () =
  (* A client may close its connection before the answer is written (a
     cancelled download: httpc drops the connection at once): EPIPE, not a
     SIGPIPE ending the test. *)
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let socket = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt socket Unix.SO_REUSEADDR true;
  Unix.bind socket (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  let port =
    match Unix.getsockname socket with Unix.ADDR_INET (_, p) -> p | _ -> 0
  in
  let t =
    {
      socket;
      port;
      handler = Atomic.make (fun _ -> { status = 404; headers = []; body = "" });
      log = Atomic.make [];
      stopping = Atomic.make false;
      thread = None;
    }
  in
  if listen then listen_ t;
  t

let listen = listen_
let address t = Printf.sprintf "127.0.0.1:%d" t.port
let set_handler t h = Atomic.set t.handler h
let requests t = List.rev (Atomic.get t.log)
let clear t = Atomic.set t.log []

let stop t =
  Atomic.set t.stopping true;
  (* Unblocks accept. *)
  (try
     let s = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
     Unix.connect s (Unix.ADDR_INET (Unix.inet_addr_loopback, t.port));
     Unix.close s
   with Unix.Unix_error _ -> ());
  Option.iter Thread.join t.thread;
  Unix.close t.socket
