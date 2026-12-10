let hex = "0123456789ABCDEF"

let encode ~keep s =
  let b = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if keep c then Buffer.add_char b c
      else (
        Buffer.add_char b '%';
        Buffer.add_char b hex.[Char.code c lsr 4];
        Buffer.add_char b hex.[Char.code c land 15]))
    s;
  Buffer.contents b

let encode_message = encode ~keep:(fun c -> c >= ' ' && c <= '~' && c <> '%')

let encode_param =
  encode ~keep:(function
    | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '-' | '_' | '.' | '~' -> true
    | _ -> false)

let digit = function
  | '0' .. '9' as c -> Some (Char.code c - 48)
  | 'A' .. 'F' as c -> Some (Char.code c - 55)
  | 'a' .. 'f' as c -> Some (Char.code c - 87)
  | _ -> None

let decode s =
  let n = String.length s in
  let b = Buffer.create n in
  let rec go i =
    if i < n then
      if s.[i] = '%' && i + 2 < n then (
        match (digit s.[i + 1], digit s.[i + 2]) with
        | Some h, Some l ->
            Buffer.add_char b (Char.chr ((h lsl 4) lor l));
            go (i + 3)
        | _ ->
            Buffer.add_char b '%';
            go (i + 1))
      else (
        Buffer.add_char b s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents b
