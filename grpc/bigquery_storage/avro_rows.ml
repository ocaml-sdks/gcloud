module B = Gcloud_bigquery
module A = Avro_simple
module G = Gcloud_runtime

let ( let* ) = Result.bind
let errorf fmt = Printf.ksprintf (fun s -> Error s) fmt

(* How a value is read, and turned into a [Gcloud_bigquery.Value.t]. *)
type node =
  | Boolean
  | Long
  | Int  (** int: only within an INTERVAL *)
  | Double
  | Bytes
  | String
  | Timestamp  (** long, timestamp-micros *)
  | Time  (** long, time-micros *)
  | Datetime_micros  (** long, local-timestamp-micros *)
  | Date  (** int, date *)
  | Decimal of int  (** bytes, decimal: the scale *)
  | Text of B.Type.t  (** string: DATETIME, GEOGRAPHY, JSON *)
  | Interval  (** record google.sqlType.INTERVAL: months, days, microseconds *)
  | Nullable of { null : int; node : node }
      (** A union of null (at that index) and another type. *)
  | Array of node
  | Record of { range : bool; fields : (string * node) list }

type t = { schema : B.Schema.t; node : node; avro : A.Resolution.read_schema }

let schema t = t.schema

(* {1 The schema} *)

let max_decimal = 64
let interval_name = "google.sqlType.INTERVAL"

let interval_schema =
  let field field_name field_type =
    {
      A.Schema.field_name;
      field_type;
      field_doc = None;
      field_default = None;
      field_aliases = [];
    }
  in
  A.Schema.Record
    {
      name = A.Type_name.parse interval_name;
      fields =
        [
          field "months" (Int None);
          field "days" (Int None);
          field "microseconds" (Long None);
        ];
      record_doc = None;
      record_aliases = [];
    }

let compile s =
  let named = Hashtbl.create 8 in
  let mem name mems =
    match Jsont.Json.find_mem name mems with
    | Some (_, Jsont.String (s, _)) -> Some s
    | _ -> None
  in
  let primitive = function
    | "boolean" -> Ok (Boolean, A.Schema.Boolean)
    | "long" -> Ok (Long, A.Schema.Long None)
    | "int" -> Ok (Int, A.Schema.Int None)
    | "double" -> Ok (Double, A.Schema.Double)
    | "bytes" -> Ok (Bytes, A.Schema.Bytes None)
    | "string" -> Ok (String, A.Schema.String None)
    | n -> errorf "unsupported Avro type %S" n
  in
  let rec node ns (j : Jsont.json) =
    match j with
    | Jsont.String ("null", _) -> errorf "a null type outside a union"
    | Jsont.String (n, _) -> (
        match primitive n with
        | Ok r -> Ok r
        | Error _ as e -> (
            let full = if String.contains n '.' then n else ns ^ "." ^ n in
            match (Hashtbl.find_opt named full, Hashtbl.find_opt named n) with
            | Some r, _ | None, Some r -> Ok r
            | None, None -> e))
    | Jsont.Array ([ a; b ], _) -> (
        match (a, b) with
        | Jsont.String ("null", _), t ->
            let* n, s = node ns t in
            Ok (Nullable { null = 0; node = n }, A.Schema.Union [ Null; s ])
        | t, Jsont.String ("null", _) ->
            let* n, s = node ns t in
            Ok (Nullable { null = 1; node = n }, A.Schema.Union [ s; Null ])
        | _ -> errorf "a union without null")
    | Jsont.Array _ -> errorf "a union of other than null and a type"
    | Jsont.Object (mems, _) -> (
        let logical = mem "logicalType" mems
        and sql = Option.map String.uppercase_ascii (mem "sqlType" mems) in
        match Jsont.Json.find_mem "type" mems with
        | Some (_, Jsont.String ("record", _)) ->
            let name = Option.value (mem "name" mems) ~default:"" in
            let ns = Option.value (mem "namespace" mems) ~default:ns in
            let full =
              if String.contains name '.' || ns = "" then name
              else ns ^ "." ^ name
            in
            let* fields =
              match Jsont.Json.find_mem "fields" mems with
              | Some (_, Jsont.Array (fs, _)) -> fields ns fs
              | _ -> errorf "record %S without fields" name
            in
            if full = interval_name then
              match List.map (fun (n, _, _, s) -> (n, s)) fields with
              | [
               ("months", A.Schema.Int None);
               ("days", A.Schema.Int None);
               ("microseconds", A.Schema.Long None);
              ] ->
                  let r = (Interval, interval_schema) in
                  Hashtbl.replace named full r;
                  Ok r
              | _ -> errorf "%s: not months, days, microseconds" full
            else if fields = [] then errorf "record %S without fields" name
            else
              let r =
                ( Record
                    {
                      range = sql = Some "RANGE";
                      fields = List.map (fun (n, nd, _, _) -> (n, nd)) fields;
                    },
                  A.Schema.Record
                    {
                      name = A.Type_name.parse full;
                      fields =
                        List.map
                          (fun (_, _, field_name, field_type) ->
                            {
                              A.Schema.field_name;
                              field_type;
                              field_doc = None;
                              field_default = None;
                              field_aliases = [];
                            })
                          fields;
                      record_doc = None;
                      record_aliases = [];
                    } )
              in
              Hashtbl.replace named full r;
              Ok r
        | Some (_, Jsont.String ("array", _)) -> (
            match Jsont.Json.find_mem "items" mems with
            | Some (_, items) ->
                let* n, s = node ns items in
                Ok (Array n, A.Schema.Array s)
            | None -> errorf "array without items")
        | Some (_, Jsont.String (base, _)) -> (
            match (base, logical, sql) with
            | "long", Some "timestamp-micros", _ ->
                Ok (Timestamp, A.Schema.Long logical)
            | "long", Some "time-micros", _ -> Ok (Time, A.Schema.Long logical)
            | "long", Some "local-timestamp-micros", _ ->
                Ok (Datetime_micros, A.Schema.Long logical)
            | "int", Some "date", _ -> Ok (Date, A.Schema.Int logical)
            | "bytes", Some "decimal", _ -> (
                match Jsont.Json.find_mem "scale" mems with
                | None -> Ok (Decimal 0, A.Schema.Bytes logical)
                | Some (_, Jsont.Number (f, _))
                  when Float.is_integer f && f >= 0. && f <= 1000. ->
                    Ok (Decimal (int_of_float f), A.Schema.Bytes logical)
                | Some _ -> errorf "a decimal of scale out of range")
            | "string", Some "datetime", _ ->
                Ok (Text Datetime, A.Schema.String logical)
            | "string", _, Some "GEOGRAPHY" ->
                Ok (Text Geography, A.Schema.String None)
            | "string", _, Some "JSON" -> Ok (Text Json, A.Schema.String None)
            | _ -> primitive base)
        | Some (_, (Jsont.Object _ as t)) -> node ns t
        | Some (_, (Jsont.Array _ as t)) -> node ns t
        | _ -> errorf "an Avro type without type")
    | _ -> errorf "not an Avro type"
  and fields ns fs =
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | Jsont.Object (mems, _) :: l -> (
          match (mem "name" mems, Jsont.Json.find_mem "type" mems) with
          | Some avro_name, Some (_, ty) ->
              let name =
                Option.value (mem "displayName" mems) ~default:avro_name
              in
              let* n, s =
                Result.map_error
                  (fun e -> Printf.sprintf "field %S: %s" name e)
                  (node ns ty)
              in
              go ((name, n, avro_name, s) :: acc) l
          | _ -> errorf "a field without name or type")
      | _ :: _ -> errorf "a field that is not an object"
    in
    go [] fs
  in
  let* j = G.decode_json Jsont.json s in
  node "" j

let of_schema s =
  match
    let* node, avro = compile s in
    let* schema = B.Schema.of_avro s in
    match node with
    | Record { range = false; _ } -> (
        match A.Resolution.resolve_schemas avro avro with
        | Ok avro -> Ok { schema; node; avro }
        | Error e -> Error (A.Resolution.error_to_string e))
    | _ -> Error "not a record of columns"
  with
  | Ok t -> Ok t
  | Error e -> Error ("Avro schema: " ^ e)
  | exception e -> Error ("Avro schema: " ^ Printexc.to_string e)

(* {1 Bounds}

   avro-simple allocates an array of the length a block announces before
   it reads the items, takes a negative length as one, and does not read
   the size that follows a negative block count: the rows are checked
   first, against the schema, so that every length is within the bytes
   left and every count is of items that fit in them. *)

exception Bad of string

let bad fmt = Printf.ksprintf (fun s -> raise (Bad s)) fmt

(* The fewest bytes a value takes. *)
let rec min_size = function
  | Boolean | Long | Int | Bytes | String | Timestamp | Time | Datetime_micros
  | Date | Decimal _ | Text _ | Nullable _ | Array _ ->
      1
  | Interval -> 3
  | Double -> 8
  | Record { fields; _ } ->
      List.fold_left (fun n (_, f) -> n + min_size f) 0 fields

let check_rows node data ~pos ~rows =
  let len = String.length data in
  let pos = ref pos in
  let left () = len - !pos in
  let varint () =
    (* At most 10 bytes, the zigzag encoding of a 64-bit integer. *)
    let rec go acc shift i =
      if !pos >= len then bad "truncated integer"
      else if i >= 10 then bad "integer longer than 10 bytes"
      else
        let b = Char.code data.[!pos] in
        incr pos;
        let acc =
          Int64.logor acc (Int64.shift_left (Int64.of_int (b land 0x7f)) shift)
        in
        if b land 0x80 = 0 then
          Int64.logxor
            (Int64.shift_right_logical acc 1)
            (Int64.neg (Int64.logand acc 1L))
        else go acc (shift + 7) (i + 1)
    in
    go 0L 0 0
  in
  let length what =
    let n = varint () in
    if n < 0L || Int64.compare n (Int64.of_int (left ())) > 0 then
      bad "%s of %Ld bytes, %d left" what n (left ());
    Int64.to_int n
  in
  let skip n = pos := !pos + n in
  let int32 () =
    let d = varint () in
    if Int64.compare d (-2147483648L) < 0 || Int64.compare d 2147483647L > 0
    then bad "int out of range"
  in
  let rec value = function
    | Boolean ->
        if left () < 1 then bad "truncated boolean";
        skip 1
    | Long | Timestamp | Time | Datetime_micros -> ignore (varint ())
    | Date | Int -> int32 ()
    | Interval ->
        int32 ();
        int32 ();
        ignore (varint ())
    | Double ->
        if left () < 8 then bad "truncated double";
        skip 8
    | Bytes | String | Text _ -> skip (length "a string")
    | Decimal _ ->
        let n = length "a decimal" in
        if n > max_decimal then bad "a decimal of %d bytes" n;
        skip n
    | Nullable { null; node } ->
        let i = varint () in
        if i = Int64.of_int null then ()
        else if i = Int64.of_int (1 - null) then value node
        else bad "union index %Ld" i
    | Array item ->
        let size = min_size item in
        let rec blocks () =
          let n = varint () in
          if n = 0L then ()
          else if n < 0L then bad "an array block of negative count"
          else if Int64.compare n (Int64.of_int (left () / size)) > 0 then
            bad "an array block of %Ld items, %d bytes left" n (left ())
          else (
            for _ = 1 to Int64.to_int n do
              value item
            done;
            blocks ())
        in
        blocks ()
    | Record { fields; _ } -> List.iter (fun (_, f) -> value f) fields
  in
  let size = max 1 (min_size node) in
  (match rows with
  | Some n when n < 0 || n > left () / size ->
      bad "%d rows in %d bytes" n (left ())
  | _ -> ());
  let rec go k =
    match rows with
    | Some n when k = n ->
        if !pos <> len then bad "%d bytes after %d rows" (len - !pos) n
    | Some _ ->
        if !pos >= len then bad "truncated: %d rows" k;
        value node;
        go (k + 1)
    | None ->
        if !pos < len then (
          value node;
          go (k + 1))
  in
  go 0

(* {1 Values} *)

let ok_or_bad = function Ok v -> v | Error e -> raise (Bad e)

(* A decimal: big-endian two's complement, unscaled. *)
let decimal scale b =
  let n = Bytes.length b in
  if n = 0 then "0"
  else
    let le = String.init n (fun i -> Bytes.get b (n - 1 - i)) in
    let z = Z.of_bits le in
    let z =
      if Char.code (Bytes.get b 0) >= 128 then
        Z.sub z (Z.shift_left Z.one (8 * n))
      else z
    in
    let neg = Z.sign z < 0 in
    let digits = Z.to_string (Z.abs z) in
    let digits =
      if String.length digits <= scale then
        String.make (scale + 1 - String.length digits) '0' ^ digits
      else digits
    in
    let k = String.length digits - scale in
    let int_part = String.sub digits 0 k and frac = String.sub digits k scale in
    let rec trim i = if i > 0 && frac.[i - 1] = '0' then trim (i - 1) else i in
    let frac = String.sub frac 0 (trim scale) in
    (if neg then "-" else "") ^ int_part ^ if frac = "" then "" else "." ^ frac

let micros_ptime us =
  match B.Value.of_string Timestamp (Int64.to_string us) with
  | Ok (Timestamp t) -> t
  | _ -> bad "timestamp out of range: %Ld" us

let time_of_micros us =
  if us < 0L || us >= 86_400_000_000L then bad "TIME out of range: %Ld" us;
  let us = Int64.to_int us in
  let s = us / 1_000_000 in
  {
    B.Value.hour = s / 3600;
    minute = s / 60 mod 60;
    second = s mod 60;
    nanosecond = us mod 1_000_000 * 1000;
  }

let rec value node (v : A.Value.t) : B.Value.t =
  match (node, v) with
  | Nullable _, A.Value.Union (_, Null) -> Null
  | Nullable { node; _ }, Union (_, v) -> value node v
  | Boolean, Boolean b -> Bool b
  | Long, Long l -> Int64 l
  | Int, Int i -> Int64 (Int64.of_int i)
  | Double, Double f -> Float f
  | Bytes, Bytes b -> Bytes (Bytes.to_string b)
  | String, String s -> String s
  | Timestamp, Long us -> Timestamp (micros_ptime us)
  | Time, Long us -> Time (time_of_micros us)
  | Datetime_micros, Long us ->
      let (y, m, d), ((hh, mm, ss), _) = Ptime.to_date_time (micros_ptime us) in
      let _, ps = Ptime.Span.to_d_ps (Ptime.frac_s (micros_ptime us)) in
      Datetime
        {
          date = (y, m, d);
          time =
            {
              hour = hh;
              minute = mm;
              second = ss;
              nanosecond = Int64.to_int (Int64.div ps 1000L);
            };
        }
  | Date, Int days -> (
      match Ptime.Span.of_d_ps (days, 0L) with
      | Some span -> (
          match Ptime.of_span span with
          | Some t -> Date (Ptime.to_date t)
          | None -> bad "DATE out of range: %d" days)
      | None -> bad "DATE out of range: %d" days)
  | Decimal scale, Bytes b -> Numeric (decimal scale b)
  | Interval, Record [ (_, Int months); (_, Int days); (_, Long us) ] ->
      Interval
        {
          months;
          days;
          seconds = Int64.div us 1_000_000L;
          nanoseconds = Int64.to_int (Int64.rem us 1_000_000L) * 1000;
        }
  | Text ty, String s -> ok_or_bad (B.Value.of_string ty s)
  | Array node, Array a -> Array (Array.to_list (Array.map (value node) a))
  | ( Record { range = true; fields = [ (_, s); (_, e) ] },
      Record [ (_, a); (_, b) ] ) ->
      Range { start = value s a; end_ = value e b }
  | Record { range = false; fields }, Record vs
    when List.compare_lengths fields vs = 0 ->
      Struct (List.map2 (fun (n, f) (_, v) -> (n, value f v)) fields vs)
  | _ -> bad "a value not of its schema's type: %s" (A.Value.to_string v)

let row t (v : A.Value.t) =
  match (t.node, v) with
  | Record { fields; _ }, Record vs when List.compare_lengths fields vs = 0 ->
      B.Row.of_list (List.map2 (fun (n, f) (_, v) -> (n, value f v)) fields vs)
  | _ -> bad "a row not of its schema's type"

let fold ?rows t data f acc =
  let error e = Error ("Avro rows: " ^ e) in
  match check_rows t.node data ~pos:0 ~rows with
  | exception Bad e -> error e
  | () ->
      let input = A.Input.of_string data in
      let rec go acc =
        if A.Input.at_end input then Ok acc
        else
          match row t (A.Decoder.decode_value t.avro input) with
          | r -> go (f acc r)
          | exception Bad e -> error e
          | exception ((Out_of_memory | Stack_overflow) as e) -> raise e
          | exception e -> error (Printexc.to_string e)
      in
      go acc

let decode ?rows t data =
  Result.map List.rev (fold ?rows t data (fun acc r -> r :: acc) [])
