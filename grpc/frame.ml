let encode msg =
  let n = String.length msg in
  let b = Bytes.create (5 + n) in
  Bytes.set b 0 '\000';
  Bytes.set_int32_be b 1 (Int32.of_int n);
  Bytes.blit_string msg 0 b 5 n;
  Bytes.unsafe_to_string b

type error = Compressed | Too_large of { size : int; max : int }

let error_to_string = function
  | Compressed -> "a compressed message (no compression was negotiated)"
  | Too_large { size; max } ->
      Printf.sprintf "a message of %d bytes, over the limit of %d" size max

type decoder = {
  max_size : int;
  header : Bytes.t;
  mutable hfill : int; (* bytes of the prefix received *)
  mutable body : Bytes.t; (* the message being received, once its prefix is *)
  mutable bfill : int;
  mutable reading_body : bool;
  mutable failed : error option;
}

let decoder ~max_size =
  {
    max_size;
    header = Bytes.create 5;
    hfill = 0;
    body = Bytes.empty;
    bfill = 0;
    reading_body = false;
    failed = None;
  }

let max_size d = d.max_size
let pending d = if d.reading_body then 5 + d.bfill else d.hfill

let feed d bs ~off ~len =
  match d.failed with
  | Some e -> Error e
  | None -> (
      let msgs = ref [] in
      let pos = ref off and stop = off + len in
      let result = ref None in
      while !result = None && !pos < stop do
        if not d.reading_body then (
          let n = min (5 - d.hfill) (stop - !pos) in
          Bigstringaf.blit_to_bytes bs ~src_off:!pos d.header ~dst_off:d.hfill
            ~len:n;
          d.hfill <- d.hfill + n;
          pos := !pos + n;
          if d.hfill = 5 then
            let size =
              Int32.to_int (Bytes.get_int32_be d.header 1) land 0xFFFF_FFFF
            in
            if Bytes.get d.header 0 <> '\000' then result := Some Compressed
            else if size > d.max_size then
              result := Some (Too_large { size; max = d.max_size })
            else (
              d.hfill <- 0;
              if size = 0 then msgs := "" :: !msgs
              else (
                d.body <- Bytes.create size;
                d.bfill <- 0;
                d.reading_body <- true)))
        else
          let size = Bytes.length d.body in
          let n = min (size - d.bfill) (stop - !pos) in
          Bigstringaf.blit_to_bytes bs ~src_off:!pos d.body ~dst_off:d.bfill
            ~len:n;
          d.bfill <- d.bfill + n;
          pos := !pos + n;
          if d.bfill = size then (
            msgs := Bytes.unsafe_to_string d.body :: !msgs;
            d.body <- Bytes.empty;
            d.bfill <- 0;
            d.reading_body <- false)
      done;
      match !result with
      | Some e ->
          d.failed <- Some e;
          d.body <- Bytes.empty;
          Error e
      | None -> Ok (List.rev !msgs))

let feed_string d s =
  feed d
    (Bigstringaf.of_string s ~off:0 ~len:(String.length s))
    ~off:0 ~len:(String.length s)
