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
  mutable domain : unit Domain.t option;
}

let json ?(status = 200) ?(headers = []) body =
  { status; headers = ("Content-Type", "application/json") :: headers; body }

let rec write_all fd s off len =
  if len > 0 then
    let n = Unix.write_substring fd s off len in
    write_all fd s (off + n) (len - n)

let find_head s =
  let rec go i =
    if i + 3 >= String.length s then None
    else if String.sub s i 4 = "\r\n\r\n" then Some i
    else go (i + 1)
  in
  go 0

(* A request: its head, then a Content-Length body. *)
let read_request fd =
  let buf = Buffer.create 1024 and chunk = Bytes.create 4096 in
  let rec fill pred =
    pred ()
    ||
    let n = Unix.read fd chunk 0 (Bytes.length chunk) in
    n > 0
    &&
    (Buffer.add_subbytes buf chunk 0 n;
     fill pred)
  in
  if not (fill (fun () -> find_head (Buffer.contents buf) <> None)) then None
  else
    let s = Buffer.contents buf in
    let e = Option.get (find_head s) in
    match
      List.map String.trim (String.split_on_char '\n' (String.sub s 0 e))
    with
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
          write_all fd "HTTP/1.1 100 Continue\r\n\r\n" 0 25;
        let start = e + 4 in
        ignore (fill (fun () -> Buffer.length buf - start >= length));
        Some
          {
            meth;
            target;
            headers;
            body = Buffer.sub buf start (min length (Buffer.length buf - start));
          }

let serve t fd =
  match read_request fd with
  | None -> ()
  | Some r ->
      let rec push () =
        let l = Atomic.get t.log in
        if not (Atomic.compare_and_set t.log l (r :: l)) then push ()
      in
      push ();
      let resp =
        try (Atomic.get t.handler) r
        with e -> { status = 500; headers = []; body = Printexc.to_string e }
      in
      let b = Buffer.create 256 in
      Printf.bprintf b "HTTP/1.1 %d Status\r\n" resp.status;
      List.iter (fun (k, v) -> Printf.bprintf b "%s: %s\r\n" k v) resp.headers;
      Printf.bprintf b "Content-Length: %d\r\nConnection: close\r\n\r\n%s"
        (String.length resp.body) resp.body;
      let s = Buffer.contents b in
      write_all fd s 0 (String.length s)

let start () =
  (* A client may close its connection before the answer is written (a
     cancelled download: the curl backend drops it at once): EPIPE, not a
     SIGPIPE ending the test. *)
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let socket = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt socket Unix.SO_REUSEADDR true;
  Unix.bind socket (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen socket 128;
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
      domain = None;
    }
  in
  let loop () =
    while not (Atomic.get t.stopping) do
      match Unix.accept socket with
      | fd, _ -> (
          (* A silent client must not hang the tests. *)
          Unix.setsockopt_float fd Unix.SO_RCVTIMEO 10.;
          (try serve t fd with Unix.Unix_error _ -> ());
          try Unix.close fd with Unix.Unix_error _ -> ())
      | exception Unix.Unix_error _ -> ()
    done
  in
  t.domain <- Some (Domain.spawn loop);
  t

let base_url t = Printf.sprintf "http://127.0.0.1:%d" t.port
let set_handler t h = Atomic.set t.handler h
let requests t = List.rev (Atomic.get t.log)
let clear t = Atomic.set t.log []

let stop t =
  Atomic.set t.stopping true;
  (try
     let s = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
     Unix.connect s (Unix.ADDR_INET (Unix.inet_addr_loopback, t.port));
     Unix.close s
   with Unix.Unix_error _ -> ());
  Option.iter Domain.join t.domain;
  Unix.close t.socket
