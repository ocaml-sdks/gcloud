(* The protobuf wire format, the little that google.rpc.Status and its
   details need: fields as (number, value), read leniently (an unknown wire
   type ends the message with an error), written in the order given. *)

type value =
  | Varint of int64
  | Fixed64 of int64
  | Bytes of string
  | Fixed32 of int32

let read_varint s pos =
  let n = String.length s in
  let rec go pos shift acc =
    if pos >= n then Error "truncated varint"
    else if shift > 63 then Error "varint too long"
    else
      let b = Char.code s.[pos] in
      let acc =
        Int64.logor acc (Int64.shift_left (Int64.of_int (b land 0x7f)) shift)
      in
      if b land 0x80 = 0 then Ok (acc, pos + 1)
      else go (pos + 1) (shift + 7) acc
  in
  go pos 0 0L

let fields s : ((int * value) list, string) result =
  let n = String.length s in
  let rec go pos acc =
    if pos = n then Ok (List.rev acc)
    else
      match read_varint s pos with
      | Error e -> Error e
      | Ok (key, pos) -> (
          let field = Int64.to_int (Int64.shift_right_logical key 3) in
          match Int64.to_int key land 7 with
          | 0 -> (
              match read_varint s pos with
              | Error e -> Error e
              | Ok (v, pos) -> go pos ((field, Varint v) :: acc))
          | 1 ->
              if pos + 8 > n then Error "truncated fixed64"
              else
                go (pos + 8)
                  ((field, Fixed64 (String.get_int64_le s pos)) :: acc)
          | 2 -> (
              match read_varint s pos with
              | Error e -> Error e
              | Ok (len, pos) ->
                  let len = Int64.to_int len in
                  if len < 0 || pos + len > n then Error "truncated bytes"
                  else
                    go (pos + len) ((field, Bytes (String.sub s pos len)) :: acc)
              )
          | 5 ->
              if pos + 4 > n then Error "truncated fixed32"
              else
                go (pos + 4)
                  ((field, Fixed32 (String.get_int32_le s pos)) :: acc)
          | w -> Error (Printf.sprintf "wire type %d" w))
  in
  go 0 []

(* Accessors: the last occurrence of a singular field wins, as protobuf
   reads them; a field of another wire type is absent. *)

let string fs k =
  List.fold_left
    (fun acc (f, v) -> match v with Bytes s when f = k -> s | _ -> acc)
    "" fs

let strings fs k =
  List.filter_map
    (fun (f, v) -> match v with Bytes s when f = k -> Some s | _ -> None)
    fs

let varint fs k =
  List.fold_left
    (fun acc (f, v) -> match v with Varint i when f = k -> Some i | _ -> acc)
    None fs

let messages fs k =
  List.filter_map (fun s -> Result.to_option (fields s)) (strings fs k)

let message fs k =
  match List.rev (strings fs k) with
  | s :: _ -> Result.to_option (fields s)
  | [] -> None

(* A map<string, string>: entries with a key (1) and a value (2). *)
let map fs k = List.map (fun e -> (string e 1, string e 2)) (messages fs k)

(* Writing. *)

let add_varint b v =
  let rec go v =
    let low = Int64.to_int (Int64.logand v 0x7fL) in
    let rest = Int64.shift_right_logical v 7 in
    if rest = 0L then Buffer.add_char b (Char.chr low)
    else (
      Buffer.add_char b (Char.chr (low lor 0x80));
      go rest)
  in
  go v

let encode (fs : (int * value) list) =
  let b = Buffer.create 64 in
  List.iter
    (fun (f, v) ->
      match v with
      | Varint i ->
          add_varint b (Int64.of_int (f lsl 3));
          add_varint b i
      | Fixed64 i ->
          add_varint b (Int64.of_int ((f lsl 3) lor 1));
          let s = Bytes.create 8 in
          Bytes.set_int64_le s 0 i;
          Buffer.add_bytes b s
      | Bytes s ->
          add_varint b (Int64.of_int ((f lsl 3) lor 2));
          add_varint b (Int64.of_int (String.length s));
          Buffer.add_string b s
      | Fixed32 i ->
          add_varint b (Int64.of_int ((f lsl 3) lor 5));
          let s = Bytes.create 4 in
          Bytes.set_int32_le s 0 i;
          Buffer.add_bytes b s)
    fs;
  Buffer.contents b

(* Fields left out when they hold their default, as proto3 writes them. *)
let str k s = if s = "" then [] else [ (k, Bytes s) ]
let int k i = if i = 0L then [] else [ (k, Varint i) ]
let msg k fs = [ (k, Bytes (encode fs)) ]

let map_entries k l =
  List.concat_map (fun (key, v) -> msg k (str 1 key @ str 2 v)) l
