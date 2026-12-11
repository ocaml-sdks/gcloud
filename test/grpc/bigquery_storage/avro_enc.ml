(* Avro's binary encoding, written by hand for the tests (independent of
   the decoder under test): zigzag varints, lengths, unions, arrays. *)

let long b (n : int64) =
  let z = Int64.logxor (Int64.shift_left n 1) (Int64.shift_right n 63) in
  let rec go z =
    let low = Int64.to_int (Int64.logand z 0x7fL) in
    let rest = Int64.shift_right_logical z 7 in
    if rest = 0L then Buffer.add_char b (Char.chr low)
    else (
      Buffer.add_char b (Char.chr (low lor 0x80));
      go rest)
  in
  go z

let int b n = long b (Int64.of_int n)

let string b s =
  int b (String.length s);
  Buffer.add_string b s

let double b f = Buffer.add_int64_le b (Int64.bits_of_float f)
let boolean b v = Buffer.add_char b (if v then '\001' else '\000')

(* A nullable value: a union whose branch 0 is null. *)
let null b = int b 0

let some b f =
  int b 1;
  f b

(* An array in one block. *)
let array b f items =
  if items <> [] then (
    int b (List.length items);
    List.iter (f b) items);
  int b 0

(* A decimal's unscaled value: big-endian two's complement, shortest. *)
let decimal b (z : Z.t) =
  let n = (Z.numbits z / 8) + 1 in
  let m = Z.shift_left Z.one (8 * n) in
  let u = if Z.sign z < 0 then Z.add m z else z in
  let le = Z.to_bits u in
  let bytes =
    String.init n (fun i ->
        let j = n - 1 - i in
        if j < String.length le then le.[j] else '\000')
  in
  string b bytes

let to_string f =
  let b = Buffer.create 64 in
  f b;
  Buffer.contents b
