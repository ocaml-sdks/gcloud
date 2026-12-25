type t = {
  typ : int;
  flags : int;
  stream : int;
  length : int;
  code : int option;
}

let header b ~len ~typ ~stream =
  Bytes.set_uint8 b 0 (len lsr 16);
  Bytes.set_uint16_be b 1 (len land 0xFFFF);
  Bytes.set_uint8 b 3 typ;
  Bytes.set_uint8 b 4 0;
  Bytes.set_int32_be b 5 (Int32.of_int stream)

let rst_stream ~stream ~code =
  let b = Bytes.create 13 in
  header b ~len:4 ~typ:3 ~stream;
  Bytes.set_int32_be b 9 (Int32.of_int code);
  Bytes.to_string b

let goaway ?(debug = "") ~last_stream ~code () =
  let len = 8 + String.length debug in
  let b = Bytes.create (9 + len) in
  header b ~len ~typ:7 ~stream:0;
  Bytes.set_int32_be b 9 (Int32.of_int last_stream);
  Bytes.set_int32_be b 13 (Int32.of_int code);
  Bytes.blit_string debug 0 b 17 (String.length debug);
  Bytes.to_string b

let parse s =
  let n = String.length s in
  let rec go pos acc =
    if n - pos < 9 then (List.rev acc, pos)
    else
      let length =
        (Char.code s.[pos] lsl 16) lor String.get_uint16_be s (pos + 1)
      in
      if n - pos < 9 + length then (List.rev acc, pos)
      else
        let typ = Char.code s.[pos + 3] in
        let flags = Char.code s.[pos + 4] in
        let stream =
          Int32.to_int (String.get_int32_be s (pos + 5)) land 0x7fffffff
        in
        let p = pos + 9 in
        let code =
          match typ with
          | 3 when length >= 4 -> Some (Int32.to_int (String.get_int32_be s p))
          | 7 when length >= 8 ->
              Some (Int32.to_int (String.get_int32_be s (p + 4)))
          | 8 when length >= 4 ->
              Some (Int32.to_int (String.get_int32_be s p) land 0x7fffffff)
          | _ -> None
        in
        go (p + length) ({ typ; flags; stream; length; code } :: acc)
  in
  go 0 []
