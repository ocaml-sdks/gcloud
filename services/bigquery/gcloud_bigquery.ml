module V2 = Gcloud_bigquery_v2
module G = Gcloud_runtime
module Smap = Gcloud_runtime.String_map

let ( let* ) = Result.bind
let errorf fmt = Printf.ksprintf (fun s -> Error s) fmt

(* Types *)

module Type = struct
  type t =
    | Bool
    | Int64
    | Float64
    | Numeric
    | Bignumeric
    | String
    | Bytes
    | Timestamp
    | Date
    | Time
    | Datetime
    | Geography
    | Json
    | Interval
    | Range of t
    | Array of t
    | Struct of field list
    | Other of string

  and field = {
    name : string;
    type_ : t;
    required : bool;
    description : string option;
  }

  let field ?(required = false) ?description name type_ =
    { name; type_; required; description }

  let scalar_name = function
    | Bool -> "BOOL"
    | Int64 -> "INT64"
    | Float64 -> "FLOAT64"
    | Numeric -> "NUMERIC"
    | Bignumeric -> "BIGNUMERIC"
    | String -> "STRING"
    | Bytes -> "BYTES"
    | Timestamp -> "TIMESTAMP"
    | Date -> "DATE"
    | Time -> "TIME"
    | Datetime -> "DATETIME"
    | Geography -> "GEOGRAPHY"
    | Json -> "JSON"
    | Interval -> "INTERVAL"
    | Range _ -> "RANGE"
    | Array _ -> "ARRAY"
    | Struct _ -> "STRUCT"
    | Other s -> s

  let rec to_string = function
    | Range t -> "RANGE<" ^ to_string t ^ ">"
    | Array t -> "ARRAY<" ^ to_string t ^ ">"
    | Struct fs ->
        "STRUCT<"
        ^ String.concat ", "
            (List.map (fun f -> f.name ^ " " ^ to_string f.type_) fs)
        ^ ">"
    | t -> scalar_name t

  let of_name s =
    match String.uppercase_ascii s with
    | "BOOL" | "BOOLEAN" -> Bool
    | "INT64" | "INTEGER" -> Int64
    | "FLOAT64" | "FLOAT" -> Float64
    | "NUMERIC" | "DECIMAL" -> Numeric
    | "BIGNUMERIC" | "BIGDECIMAL" -> Bignumeric
    | "STRING" -> String
    | "BYTES" -> Bytes
    | "TIMESTAMP" -> Timestamp
    | "DATE" -> Date
    | "TIME" -> Time
    | "DATETIME" -> Datetime
    | "GEOGRAPHY" -> Geography
    | "JSON" -> Json
    | "INTERVAL" -> Interval
    | "RECORD" | "STRUCT" -> Struct []
    | _ -> Other s

  let rec equal a b =
    match (a, b) with
    | Range a, Range b | Array a, Array b -> equal a b
    | Struct a, Struct b ->
        List.length a = List.length b
        && List.for_all2
             (fun x y -> x.name = y.name && equal x.type_ y.type_)
             a b
    | Other a, Other b -> a = b
    | a, b -> a = b

  let pp ppf t = Format.pp_print_string ppf (to_string t)
end

module Schema = struct
  type t = Type.field list

  let rec field_of_raw (f : V2.Table_field_schema.t) : Type.field =
    let name = Option.value f.name ~default:"" in
    let base =
      match Option.map String.uppercase_ascii f.type_ with
      | Some ("RECORD" | "STRUCT") ->
          Type.Struct
            (List.map field_of_raw (Option.value f.fields ~default:[]))
      | Some "RANGE" ->
          Type.Range
            (match f.range_element_type with
            | Some { type_ = Some t } -> Type.of_name t
            | _ -> Type.Other "")
      | Some t -> Type.of_name t
      | None -> Type.Other ""
    in
    match Option.map String.uppercase_ascii f.mode with
    | Some "REPEATED" ->
        {
          name;
          type_ = Array base;
          required = false;
          description = f.description;
        }
    | Some "REQUIRED" ->
        { name; type_ = base; required = true; description = f.description }
    | _ -> { name; type_ = base; required = false; description = f.description }

  let of_raw (s : V2.Table_schema.t) =
    List.map field_of_raw (Option.value s.fields ~default:[])

  let rec field_to_raw (f : Type.field) =
    let mode, t =
      match f.type_ with
      | Array (Array _) ->
          invalid_arg
            ("Gcloud_bigquery.Schema.to_raw: an array of arrays (" ^ f.name
           ^ ")")
      | Array t -> ("REPEATED", t)
      | t -> ((if f.required then "REQUIRED" else "NULLABLE"), t)
    in
    let fields, range_element_type =
      match t with
      | Struct fs -> (Some (List.map field_to_raw fs), None)
      | Range e ->
          ( None,
            Some
              (V2.Table_field_schema_range_element_type.make
                 ~type_:(Type.scalar_name e) ()) )
      | Other s ->
          invalid_arg
            ("Gcloud_bigquery.Schema.to_raw: unknown type " ^ s ^ " (" ^ f.name
           ^ ")")
      | _ -> (None, None)
    in
    V2.Table_field_schema.make ~name:f.name ~type_:(Type.scalar_name t) ~mode
      ?description:f.description ?fields ?range_element_type ()

  let to_raw t = V2.Table_schema.make ~fields:(List.map field_to_raw t) ()

  (* BigQuery's Avro schema of rows: a record whose fields are the
     columns, with the annotations of BigQuery's Avro mapping. *)
  let of_avro s =
    let named = Hashtbl.create 8 in
    let mem name mems =
      match Jsont.Json.find_mem name mems with
      | Some (_, Jsont.String (s, _)) -> Some s
      | _ -> None
    in
    let primitive = function
      | "boolean" -> Ok Type.Bool
      | "int" | "long" -> Ok Int64
      | "float" | "double" -> Ok Float64
      | "bytes" -> Ok Bytes
      | "string" -> Ok String
      | n -> errorf "unknown Avro type %S" n
    in
    (* The type of a node (None: null), and whether it may be null. *)
    let rec node ns (j : Jsont.json) =
      match j with
      | Jsont.String ("null", _) -> Ok (None, true)
      | Jsont.String (n, _) -> (
          match primitive n with
          | Ok t -> Ok (Some t, false)
          | Error _ as e -> (
              let full = if String.contains n '.' then n else ns ^ "." ^ n in
              match (Hashtbl.find_opt named full, Hashtbl.find_opt named n) with
              | Some t, _ | None, Some t -> Ok (Some t, false)
              | None, None -> Result.map (fun t -> (Some t, false)) e))
      | Jsont.Array (l, _) ->
          let rec go ty null = function
            | [] -> Ok (ty, null)
            | b :: l -> (
                let* t, n = node ns b in
                match (t, ty) with
                | Some _, Some _ -> errorf "a union of several types"
                | Some t, None -> go (Some t) null l
                | None, _ -> go ty (null || n) l)
          in
          go None false l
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
              let* t =
                if full = "google.sqlType.INTERVAL" then Ok Type.Interval
                else if sql = Some "RANGE" then
                  match fields with
                  | { Type.name = "start"; type_; _ } :: _ ->
                      Ok (Type.Range type_)
                  | _ -> errorf "RANGE record %S without start" name
                else Ok (Type.Struct fields)
              in
              Hashtbl.replace named full t;
              Ok (Some t, false)
          | Some (_, Jsont.String ("array", _)) -> (
              match Jsont.Json.find_mem "items" mems with
              | Some (_, items) -> (
                  let* t, _ = node ns items in
                  match t with
                  | Some t -> Ok (Some (Type.Array t), false)
                  | None -> errorf "an array of nulls")
              | None -> errorf "array without items")
          | Some (_, Jsont.String (base, _)) ->
              let* t =
                match (base, logical, sql) with
                | "long", Some "timestamp-micros", _ -> Ok Type.Timestamp
                | "long", Some "time-micros", _ -> Ok Time
                | "long", Some "local-timestamp-micros", _ -> Ok Datetime
                | "int", Some "date", _ -> Ok Date
                | "bytes", Some "decimal", _ -> (
                    let num name =
                      match Jsont.Json.find_mem name mems with
                      | Some (_, Jsont.Number (f, _)) -> f
                      | _ -> 0.
                    in
                    match sql with
                    | Some "BIGNUMERIC" -> Ok Bignumeric
                    | Some "NUMERIC" -> Ok Numeric
                    | _ ->
                        if num "precision" > 38. || num "scale" > 9. then
                          Ok Bignumeric
                        else Ok Numeric)
                | "string", Some "datetime", _ -> Ok Datetime
                | "string", _, Some "GEOGRAPHY" -> Ok Geography
                | "string", _, Some "JSON" -> Ok Json
                | "string", _, Some "INTERVAL" -> Ok Interval
                | _ -> primitive base
              in
              Ok (Some t, false)
          | Some (_, (Jsont.Object _ as t)) -> node ns t
          | _ -> errorf "an Avro type without type")
      | _ -> errorf "not an Avro type"
    and fields ns fs =
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | Jsont.Object (mems, _) :: l -> (
            let name =
              match (mem "displayName" mems, mem "name" mems) with
              | Some n, _ | None, Some n -> Some n
              | None, None -> None
            in
            match (name, Jsont.Json.find_mem "type" mems) with
            | Some name, Some (_, ty) -> (
                let* t, null =
                  Result.map_error
                    (fun e -> Printf.sprintf "field %S: %s" name e)
                    (node ns ty)
                in
                match t with
                | None -> errorf "field %S: null" name
                | Some t ->
                    let required =
                      (not null) && match t with Array _ -> false | _ -> true
                    in
                    let f =
                      {
                        Type.name;
                        type_ = t;
                        required;
                        description = mem "doc" mems;
                      }
                    in
                    go (f :: acc) l)
            | _ -> errorf "a field without name or type")
        | _ :: _ -> errorf "a field that is not an object"
      in
      go [] fs
    in
    let* j = G.decode_json Jsont.json s in
    match node "" j with
    | Ok (Some (Type.Struct fields), false) -> Ok fields
    | Ok _ -> Error "Avro schema: not a record of columns"
    | Error e -> Error ("Avro schema: " ^ e)

  let pp ppf t =
    Format.fprintf ppf "@[<hv>%a@]"
      (Format.pp_print_list
         ~pp_sep:(fun ppf () -> Format.fprintf ppf ",@ ")
         (fun ppf (f : Type.field) ->
           Format.fprintf ppf "%s %a%s" f.name Type.pp f.type_
             (if f.required then " NOT NULL" else "")))
      t
end

(* Values *)

module Value = struct
  type time = { hour : int; minute : int; second : int; nanosecond : int }
  type datetime = { date : Ptime.date; time : time }

  type interval = {
    months : int;
    days : int;
    seconds : int64;
    nanoseconds : int;
  }

  type t =
    | Null
    | Bool of bool
    | Int64 of int64
    | Float of float
    | Numeric of string
    | String of string
    | Bytes of string
    | Timestamp of Ptime.t
    | Date of Ptime.date
    | Time of time
    | Datetime of datetime
    | Geography of string
    | Json of string
    | Interval of interval
    | Range of { start : t; end_ : t }
    | Array of t list
    | Struct of (string * t) list

  let rec equal a b =
    match (a, b) with
    | Float a, Float b -> Float.equal a b
    | Timestamp a, Timestamp b -> Ptime.equal a b
    | Range a, Range b -> equal a.start b.start && equal a.end_ b.end_
    | Array a, Array b ->
        List.length a = List.length b && List.for_all2 equal a b
    | Struct a, Struct b ->
        List.length a = List.length b
        && List.for_all2 (fun (n, x) (m, y) -> n = m && equal x y) a b
    | a, b -> a = b

  (* Integers of a fixed number of digits, in a string. *)
  let digits s ~pos ~len =
    if pos + len > String.length s then None
    else
      let rec go i acc =
        if i = pos + len then Some acc
        else
          match s.[i] with
          | '0' .. '9' as c -> go (i + 1) ((acc * 10) + Char.code c - 48)
          | _ -> None
      in
      go pos 0

  let all_digits s = s <> "" && String.for_all (fun c -> c >= '0' && c <= '9') s

  (* A fraction's digits as nanoseconds. *)
  let nanos_of_frac f =
    if String.length f > 9 || not (all_digits f) then None
    else Some (int_of_string (f ^ String.make (9 - String.length f) '0'))

  let time_of_string s =
    let fail () = errorf "invalid TIME %S" s in
    let n = String.length s in
    if n < 8 || s.[2] <> ':' || s.[5] <> ':' then fail ()
    else
      match
        (digits s ~pos:0 ~len:2, digits s ~pos:3 ~len:2, digits s ~pos:6 ~len:2)
      with
      | Some hour, Some minute, Some second
        when hour < 24 && minute < 60 && second < 60 -> (
          let frac =
            if n = 8 then Some 0
            else if s.[8] = '.' then nanos_of_frac (String.sub s 9 (n - 9))
            else None
          in
          match frac with
          | Some nanosecond -> Ok { hour; minute; second; nanosecond }
          | None -> fail ())
      | _ -> fail ()

  let frac_string ns =
    if ns = 0 then ""
    else if ns mod 1000 = 0 then Printf.sprintf ".%06d" (ns / 1000)
    else Printf.sprintf ".%09d" ns

  let time_to_string t =
    Printf.sprintf "%02d:%02d:%02d%s" t.hour t.minute t.second
      (frac_string t.nanosecond)

  let date_of_string s =
    match G.date_of_string s with
    | Ok d -> Ok d
    | Error _ -> errorf "invalid DATE %S" s

  let date_to_string = G.date_to_string

  let datetime_of_string s =
    if String.length s < 19 || (s.[10] <> 'T' && s.[10] <> ' ') then
      errorf "invalid DATETIME %S" s
    else
      match
        ( date_of_string (String.sub s 0 10),
          time_of_string (String.sub s 11 (String.length s - 11)) )
      with
      | Ok date, Ok time -> Ok { date; time }
      | _ -> errorf "invalid DATETIME %S" s

  let datetime_to_string d = date_to_string d.date ^ "T" ^ time_to_string d.time

  let interval_of_string s =
    let fail () = errorf "invalid INTERVAL %S" s in
    let signed p =
      if p <> "" && p.[0] = '-' then (-1, String.sub p 1 (String.length p - 1))
      else (1, p)
    in
    let int p = if all_digits p then int_of_string_opt p else None in
    match String.split_on_char ' ' s with
    | [ ym; d; hms ] -> (
        let sy, ym = signed ym and sd, d = signed d and st, hms = signed hms in
        match
          (String.split_on_char '-' ym, int d, String.split_on_char ':' hms)
        with
        | [ y; m ], Some days, [ h; mi; sec ] -> (
            let sec, frac =
              match String.index_opt sec '.' with
              | Some i ->
                  ( String.sub sec 0 i,
                    nanos_of_frac
                      (String.sub sec (i + 1) (String.length sec - i - 1)) )
              | None -> (sec, Some 0)
            in
            match (int y, int m, int h, int mi, int sec, frac) with
            | Some y, Some m, Some h, Some mi, Some sec, Some frac ->
                let seconds =
                  Int64.(add (mul (of_int h) 3600L) (of_int ((mi * 60) + sec)))
                in
                Ok
                  {
                    months = sy * ((y * 12) + m);
                    days = sd * days;
                    seconds = (if st < 0 then Int64.neg seconds else seconds);
                    nanoseconds = st * frac;
                  }
            | _ -> fail ())
        | _ -> fail ())
    | _ -> fail ()

  let interval_to_string i =
    let sign n = if n < 0 then "-" else "" in
    let m = abs i.months in
    let secs = Int64.abs i.seconds and ns = abs i.nanoseconds in
    let frac =
      if ns = 0 then ""
      else
        let f = Printf.sprintf "%09d" ns in
        let n = ref 9 in
        while f.[!n - 1] = '0' do
          decr n
        done;
        "." ^ String.sub f 0 !n
    in
    Printf.sprintf "%s%d-%d %d %s%Ld:%Ld:%Ld%s" (sign i.months) (m / 12)
      (m mod 12) i.days
      (if i.seconds < 0L || i.nanoseconds < 0 then "-" else "")
      (Int64.div secs 3600L)
      (Int64.rem (Int64.div secs 60L) 60L)
      (Int64.rem secs 60L) frac

  (* Timestamps: seconds and picoseconds, made exactly. *)

  let ps_per_s = 1_000_000_000_000L

  let of_seconds_ps ~neg secs ps =
    let days = Int64.div secs 86400L and rem = Int64.rem secs 86400L in
    match
      Ptime.Span.of_d_ps
        (Int64.to_int days, Int64.add (Int64.mul rem ps_per_s) ps)
    with
    | None -> None
    | Some span -> Ptime.of_span (if neg then Ptime.Span.neg span else span)

  let timestamp_of_micros us =
    let neg = us < 0L in
    let a = if neg then Int64.neg us else us in
    of_seconds_ps ~neg (Int64.div a 1_000_000L)
      (Int64.mul (Int64.rem a 1_000_000L) 1_000_000L)

  (* "1.704164645123456E9", "-1.0E-6", "1704164645.5": exactly, from the
     digits. *)
  let timestamp_of_decimal s =
    let neg = s <> "" && s.[0] = '-' in
    let s =
      if neg || (s <> "" && s.[0] = '+') then
        String.sub s 1 (String.length s - 1)
      else s
    in
    let mant, exp =
      match String.index_from_opt (String.lowercase_ascii s) 0 'e' with
      | Some i ->
          ( String.sub s 0 i,
            int_of_string_opt (String.sub s (i + 1) (String.length s - i - 1))
          )
      | None -> (s, Some 0)
    in
    let int_part, frac_part =
      match String.index_opt mant '.' with
      | Some i ->
          ( String.sub mant 0 i,
            String.sub mant (i + 1) (String.length mant - i - 1) )
      | None -> (mant, "")
    in
    match exp with
    | Some exp
      when (int_part <> "" || frac_part <> "")
           && (int_part = "" || all_digits int_part)
           && (frac_part = "" || all_digits frac_part)
           && abs exp < 40 ->
        let ds = int_part ^ frac_part in
        let point = String.length int_part + exp in
        let ds, point =
          if point < 0 then (String.make (-point) '0' ^ ds, 0) else (ds, point)
        in
        let ds =
          if point > String.length ds then
            ds ^ String.make (point - String.length ds) '0'
          else ds
        in
        let whole = String.sub ds 0 point
        and frac = String.sub ds point (String.length ds - point) in
        let frac =
          if String.length frac >= 12 then String.sub frac 0 12
          else frac ^ String.make (12 - String.length frac) '0'
        in
        if String.length whole > 15 then None
        else
          let secs = if whole = "" then 0L else Int64.of_string whole in
          of_seconds_ps ~neg secs (Int64.of_string frac)
    | _ -> None

  let timestamp_of_string s =
    let r =
      if String.length s >= 10 && s.[4] = '-' then
        Result.to_option (G.date_time_of_string s)
      else if
        all_digits s
        || s <> ""
           && s.[0] = '-'
           && all_digits (String.sub s 1 (String.length s - 1))
      then Option.bind (Int64.of_string_opt s) timestamp_of_micros
      else timestamp_of_decimal s
    in
    match r with Some t -> Ok t | None -> errorf "invalid TIMESTAMP %S" s

  let micros_of_ptime t =
    let d, ps = Ptime.Span.to_d_ps (Ptime.to_span t) in
    Int64.(add (mul (of_int d) 86_400_000_000L) (div ps 1_000_000L))

  let timestamp_to_string t =
    let (y, m, d), ((hh, mm, ss), _) = Ptime.to_date_time t in
    let _, ps = Ptime.Span.to_d_ps (Ptime.frac_s t) in
    Printf.sprintf "%04d-%02d-%02d %02d:%02d:%02d.%06Ld+00:00" y m d hh mm ss
      (Int64.div ps 1_000_000L)

  let timestamp_rfc3339 t =
    let (y, m, d), ((hh, mm, ss), _) = Ptime.to_date_time t in
    let _, ps = Ptime.Span.to_d_ps (Ptime.frac_s t) in
    Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02d.%06LdZ" y m d hh mm ss
      (Int64.div ps 1_000_000L)

  let float_of_string s =
    match s with
    | "NaN" -> Some Float.nan
    | "Infinity" -> Some Float.infinity
    | "-Infinity" -> Some Float.neg_infinity
    | s -> Stdlib.float_of_string_opt s

  let float_to_string f =
    if Float.is_nan f then "NaN"
    else if f = Float.infinity then "Infinity"
    else if f = Float.neg_infinity then "-Infinity"
    else Printf.sprintf "%.17g" f

  let base64_decode s =
    match Jsont.Json.decode G.base64 (Jsont.Json.string s) with
    | Ok b -> Ok b
    | Error _ -> errorf "invalid BYTES (base64) %S" s

  let rec scalar_of_string (ty : Type.t) s =
    match ty with
    | Bool -> (
        match s with
        | "true" -> Ok (Bool true)
        | "false" -> Ok (Bool false)
        | _ -> errorf "invalid BOOL %S" s)
    | Int64 -> (
        match Int64.of_string_opt s with
        | Some i
          when all_digits
                 (if s <> "" && s.[0] = '-' then
                    String.sub s 1 (String.length s - 1)
                  else s) ->
            Ok (Int64 i)
        | _ -> errorf "invalid INT64 %S" s)
    | Float64 -> (
        match float_of_string s with
        | Some f -> Ok (Float f)
        | None -> errorf "invalid FLOAT64 %S" s)
    | Numeric | Bignumeric -> Ok (Numeric s)
    | String | Other _ -> Ok (String s)
    | Bytes -> Result.map (fun b -> Bytes b) (base64_decode s)
    | Timestamp -> Result.map (fun t -> Timestamp t) (timestamp_of_string s)
    | Date -> Result.map (fun d -> Date d) (date_of_string s)
    | Time -> Result.map (fun t -> Time t) (time_of_string s)
    | Datetime -> Result.map (fun d -> Datetime d) (datetime_of_string s)
    | Geography -> Ok (Geography s)
    | Json -> Ok (Json s)
    | Interval -> Result.map (fun i -> Interval i) (interval_of_string s)
    | Range elt -> range_of_string elt s
    | Array _ | Struct _ ->
        errorf "expected %s, got a string" (Type.to_string ty)

  and range_of_string elt s =
    let n = String.length s in
    if n < 2 || s.[0] <> '[' || s.[n - 1] <> ')' then
      errorf "invalid RANGE %S" s
    else
      let bound b =
        match String.trim b with
        | "UNBOUNDED" | "NULL" -> Ok Null
        | b -> scalar_of_string elt b
      in
      match String.split_on_char ',' (String.sub s 1 (n - 2)) with
      | [ a; b ] ->
          let* start = bound a in
          let* end_ = bound b in
          Ok (Range { start; end_ })
      | _ -> errorf "invalid RANGE %S" s

  let of_string = scalar_of_string

  let cell_v = function
    | Jsont.Object (mems, _) -> (
        match Jsont.Json.find_mem "v" mems with
        | Some (_, Jsont.Null _) | None -> None
        | Some (_, v) -> Some v)
    | _ -> None

  let rec of_json (ty : Type.t) (j : Jsont.json option) =
    match (ty, j) with
    | _, (None | Some (Jsont.Null _)) -> Ok Null
    | Array elt, Some (Jsont.Array (cells, _)) ->
        let rec go acc = function
          | [] -> Ok (Array (List.rev acc))
          | c :: l ->
              let* v = of_json elt (cell_v c) in
              go (v :: acc) l
        in
        go [] cells
    | Struct fields, Some (Jsont.Object (mems, _)) -> (
        match Jsont.Json.find_mem "f" mems with
        | Some (_, Jsont.Array (cells, _)) -> struct_of_cells fields cells
        | _ -> errorf "expected a STRUCT ({\"f\": [...]})")
    | (Array _ | Struct _), Some j ->
        errorf "expected %s, got %s" (Type.to_string ty)
          (Format.asprintf "%a" Jsont.Json.pp j)
    | _, Some (Jsont.String (s, _)) -> scalar_of_string ty s
    | _, Some (Jsont.Bool (b, _)) when ty = Bool -> Ok (Bool b)
    | _, Some (Jsont.Number (f, _)) when ty = Float64 -> Ok (Float f)
    | _, Some j ->
        errorf "expected %s, got %s" (Type.to_string ty)
          (Format.asprintf "%a" Jsont.Json.pp j)

  and struct_of_cells fields cells =
    if List.compare_lengths fields cells <> 0 then
      errorf "%d values for %d fields" (List.length cells) (List.length fields)
    else
      let rec go acc fields cells =
        match (fields, cells) with
        | (f : Type.field) :: fs, c :: cs ->
            let* v =
              Result.map_error
                (fun e -> f.name ^ ": " ^ e)
                (of_json f.type_ (cell_v c))
            in
            go ((f.name, v) :: acc) fs cs
        | _ -> Ok (Struct (List.rev acc))
      in
      go [] fields cells

  let rec to_json = function
    | Null -> Jsont.Json.null ()
    | Bool b -> Jsont.Json.bool b
    | Int64 i -> Jsont.Json.string (Int64.to_string i)
    | Float f when Float.is_finite f -> Jsont.Json.number f
    | Float f -> Jsont.Json.string (float_to_string f)
    | Numeric s | String s | Geography s | Json s -> Jsont.Json.string s
    | Bytes b -> Jsont.Json.string (G.base64_encode b)
    | Timestamp t -> Jsont.Json.string (timestamp_rfc3339 t)
    | Date d -> Jsont.Json.string (date_to_string d)
    | Time t -> Jsont.Json.string (time_to_string t)
    | Datetime d -> Jsont.Json.string (datetime_to_string d)
    | Interval i -> Jsont.Json.string (interval_to_string i)
    | Range { start; end_ } ->
        Jsont.Json.object'
          [
            Jsont.Json.mem (Jsont.Json.name "start") (to_json start);
            Jsont.Json.mem (Jsont.Json.name "end") (to_json end_);
          ]
    | Array l -> Jsont.Json.list (List.map to_json l)
    | Struct l ->
        Jsont.Json.object'
          (List.map
             (fun (n, v) -> Jsont.Json.mem (Jsont.Json.name n) (to_json v))
             l)

  let type_name = function
    | Null -> "NULL"
    | Bool _ -> "BOOL"
    | Int64 _ -> "INT64"
    | Float _ -> "FLOAT64"
    | Numeric _ -> "NUMERIC"
    | String _ -> "STRING"
    | Bytes _ -> "BYTES"
    | Timestamp _ -> "TIMESTAMP"
    | Date _ -> "DATE"
    | Time _ -> "TIME"
    | Datetime _ -> "DATETIME"
    | Geography _ -> "GEOGRAPHY"
    | Json _ -> "JSON"
    | Interval _ -> "INTERVAL"
    | Range _ -> "RANGE"
    | Array _ -> "ARRAY"
    | Struct _ -> "STRUCT"

  let rec pp ppf = function
    | Null -> Format.pp_print_string ppf "NULL"
    | Bool b -> Format.pp_print_bool ppf b
    | Int64 i -> Format.fprintf ppf "%Ld" i
    | Float f -> Format.pp_print_string ppf (float_to_string f)
    | Numeric s -> Format.pp_print_string ppf s
    | String s | Geography s | Json s -> Format.fprintf ppf "%S" s
    | Bytes b -> Format.fprintf ppf "b%S" b
    | Timestamp t -> Format.pp_print_string ppf (timestamp_rfc3339 t)
    | Date d -> Format.pp_print_string ppf (date_to_string d)
    | Time t -> Format.pp_print_string ppf (time_to_string t)
    | Datetime d -> Format.pp_print_string ppf (datetime_to_string d)
    | Interval i -> Format.pp_print_string ppf (interval_to_string i)
    | Range { start; end_ } ->
        let b ppf = function
          | Null -> Format.pp_print_string ppf "UNBOUNDED"
          | v -> pp ppf v
        in
        Format.fprintf ppf "[%a, %a)" b start b end_
    | Array l ->
        Format.fprintf ppf "@[<hov 1>[%a]@]"
          (Format.pp_print_list
             ~pp_sep:(fun ppf () -> Format.fprintf ppf ",@ ")
             pp)
          l
    | Struct l ->
        Format.fprintf ppf "@[<hov 1>{%a}@]"
          (Format.pp_print_list
             ~pp_sep:(fun ppf () -> Format.fprintf ppf ",@ ")
             (fun ppf (n, v) -> Format.fprintf ppf "%s: %a" n pp v))
          l
end

(* Rows *)

module Row = struct
  type t = { names : string array; values : Value.t array }

  let of_raw (schema : Schema.t) (r : V2.Table_row.t) =
    let cells = Option.value r.f ~default:[] in
    if List.compare_lengths schema cells <> 0 then
      errorf "a row of %d values for %d columns" (List.length cells)
        (List.length schema)
    else
      let rec go acc fields (cells : V2.Table_cell.t list) =
        match (fields, cells) with
        | (f : Type.field) :: fs, c :: cs ->
            let* v =
              Result.map_error
                (fun e -> Printf.sprintf "column %S: %s" f.name e)
                (Value.of_json f.type_ c.v)
            in
            go (v :: acc) fs cs
        | _ -> Ok (Array.of_list (List.rev acc))
      in
      let* values = go [] schema cells in
      Ok
        {
          names =
            Array.of_list (List.map (fun (f : Type.field) -> f.name) schema);
          values;
        }

  let of_list l =
    {
      names = Array.of_list (List.map fst l);
      values = Array.of_list (List.map snd l);
    }

  let columns r = Array.to_list r.names
  let values r = Array.to_list r.values
  let to_list r = List.combine (columns r) (values r)

  let index r name =
    let rec go i =
      if i >= Array.length r.names then None
      else if r.names.(i) = name then Some i
      else go (i + 1)
    in
    go 0

  let get r name = Option.map (fun i -> r.values.(i)) (index r name)

  let nth r i =
    if i >= 0 && i < Array.length r.values then Some r.values.(i) else None

  let pp ppf r = Value.pp ppf (Value.Struct (to_list r))

  (* Decoders *)

  type step = Name of string | Index of int

  exception Decode of step list * string

  type 'a decoder = t -> 'a
  type 'a field = Value.t -> 'a

  let path_to_string steps =
    let b = Buffer.create 16 in
    List.iteri
      (fun i -> function
        | Name n ->
            if i > 0 then Buffer.add_char b '.';
            Buffer.add_string b n
        | Index j -> Printf.bprintf b "[%d]" j)
      steps;
    Buffer.contents b

  let decode d r =
    match d r with
    | v -> Ok v
    | exception Decode (path, msg) ->
        Error (Printf.sprintf "column %S: %s" (path_to_string path) msg)

  let decode_exn d r =
    match decode d r with Ok v -> v | Error msg -> failwith msg

  let at step f v =
    try f v with Decode (path, msg) -> raise (Decode (step :: path, msg))

  let col name (f : 'a field) r =
    match index r name with
    | Some i -> at (Name name) f r.values.(i)
    | None ->
        raise
          (Decode
             ( [ Name name ],
               "no such column (columns: "
               ^ String.concat ", " (columns r)
               ^ ")" ))

  let pos i (f : 'a field) r =
    if i < 0 || i >= Array.length r.values then
      raise
        (Decode
           ( [ Name ("#" ^ string_of_int i) ],
             Printf.sprintf "no such column (%d columns)"
               (Array.length r.values) ))
    else at (Name r.names.(i)) f r.values.(i)

  let return x _ = x
  let map f d r = f (d r)

  let both a b r =
    let x = a r in
    (x, b r)

  let ( let+ ) d f = map f d
  let ( and+ ) = both

  let describe v =
    let s = Format.asprintf "%a" Value.pp v in
    let s = if String.length s > 60 then String.sub s 0 57 ^ "..." else s in
    match v with Value.Null -> "NULL" | _ -> Value.type_name v ^ " " ^ s

  let mismatch expected v =
    raise
      (Decode ([], Printf.sprintf "expected %s, got %s" expected (describe v)))

  let custom expected f v =
    match f v with Some x -> x | None -> mismatch expected v

  let value v = v
  let bool = custom "BOOL" (function Value.Bool b -> Some b | _ -> None)
  let int64 = custom "INT64" (function Value.Int64 i -> Some i | _ -> None)

  let int =
    custom "INT64 within int's range" (function
      | Value.Int64 i ->
          let n = Int64.to_int i in
          if Int64.of_int n = i then Some n else None
      | _ -> None)

  let float = custom "FLOAT64" (function Value.Float f -> Some f | _ -> None)

  let numeric =
    custom "NUMERIC or BIGNUMERIC" (function
      | Value.Numeric s -> Some s
      | _ -> None)

  let string = custom "STRING" (function Value.String s -> Some s | _ -> None)
  let bytes = custom "BYTES" (function Value.Bytes s -> Some s | _ -> None)

  let timestamp =
    custom "TIMESTAMP" (function Value.Timestamp t -> Some t | _ -> None)

  let date = custom "DATE" (function Value.Date d -> Some d | _ -> None)
  let time = custom "TIME" (function Value.Time t -> Some t | _ -> None)

  let datetime =
    custom "DATETIME" (function Value.Datetime d -> Some d | _ -> None)

  let geography =
    custom "GEOGRAPHY" (function Value.Geography s -> Some s | _ -> None)

  let json = custom "JSON" (function Value.Json s -> Some s | _ -> None)

  let interval =
    custom "INTERVAL" (function Value.Interval i -> Some i | _ -> None)

  let option f = function Value.Null -> None | v -> Some (f v)

  let range f = function
    | Value.Range { start; end_ } ->
        (at (Name "start") (option f) start, at (Name "end") (option f) end_)
    | v -> mismatch "RANGE" v

  let list f = function
    | Value.Array l -> List.mapi (fun i v -> at (Index i) f v) l
    | v -> mismatch "ARRAY" v

  let struct_ d = function
    | Value.Struct l ->
        d
          {
            names = Array.of_list (List.map fst l);
            values = Array.of_list (List.map snd l);
          }
    | v -> mismatch "STRUCT" v
end

(* Parameters *)

module Param = struct
  type t = { type_ : Type.t; value : Value.t }

  let rec fits (ty : Type.t) (v : Value.t) =
    match (ty, v) with
    | _, Null -> true
    | Bool, Bool _
    | Int64, Int64 _
    | Float64, Float _
    | (Numeric | Bignumeric), Numeric _
    | String, String _
    | Bytes, Bytes _
    | Timestamp, Timestamp _
    | Date, Date _
    | Time, Time _
    | Datetime, Datetime _
    | Geography, Geography _
    | Json, Json _
    | Interval, Interval _ ->
        true
    | Range ((Date | Datetime | Timestamp) as e), Range { start; end_ } ->
        fits e start && fits e end_
    | Array e, Array l -> List.for_all (fun v -> v <> Value.Null && fits e v) l
    | Struct fs, Struct vs ->
        List.compare_lengths fs vs = 0
        && List.for_all2
             (fun (f : Type.field) (n, v) -> f.name = n && fits f.type_ v)
             fs vs
    | _ -> false

  let v type_ value =
    if fits type_ value then { type_; value }
    else
      invalid_arg
        (Format.asprintf "Gcloud_bigquery.Param.v: %a is not a %a" Value.pp
           value Type.pp type_)

  let null t = { type_ = t; value = Null }
  let bool b = { type_ = Bool; value = Bool b }
  let int64 i = { type_ = Int64; value = Int64 i }
  let int i = int64 (Int64.of_int i)
  let float f = { type_ = Float64; value = Float f }
  let numeric s = { type_ = Numeric; value = Numeric s }
  let bignumeric s = { type_ = Bignumeric; value = Numeric s }
  let string s = { type_ = String; value = String s }
  let bytes s = { type_ = Bytes; value = Bytes s }
  let timestamp t = { type_ = Timestamp; value = Timestamp t }
  let date d = { type_ = Date; value = Date d }
  let time t = { type_ = Time; value = Time t }
  let datetime d = { type_ = Datetime; value = Datetime d }
  let geography s = { type_ = Geography; value = Geography s }
  let json s = { type_ = Json; value = Json s }
  let interval i = { type_ = Interval; value = Interval i }
  let range elt start end_ = v (Range elt) (Range { start; end_ })

  let array elt l =
    List.iter
      (fun p ->
        if (not (Type.equal p.type_ elt)) || p.value = Value.Null then
          invalid_arg
            (Format.asprintf
               "Gcloud_bigquery.Param.array: an element of type %a (%a) in an \
                ARRAY<%a>"
               Type.pp p.type_ Value.pp p.value Type.pp elt))
      l;
    { type_ = Array elt; value = Array (List.map (fun p -> p.value) l) }

  let struct_ l =
    {
      type_ = Struct (List.map (fun (n, p) -> Type.field n p.type_) l);
      value = Struct (List.map (fun (n, p) -> (n, p.value)) l);
    }

  let rec raw_type (t : Type.t) =
    match t with
    | Array e ->
        V2.Query_parameter_type.make ~type_:"ARRAY" ~array_type:(raw_type e) ()
    | Range e ->
        V2.Query_parameter_type.make ~type_:"RANGE"
          ~range_element_type:(raw_type e) ()
    | Struct fs ->
        V2.Query_parameter_type.make ~type_:"STRUCT"
          ~struct_types:
            (List.map
               (fun (f : Type.field) ->
                 V2.Query_parameter_type_struct_types_item.make ~name:f.name
                   ~type_:(raw_type f.type_) ?description:f.description ())
               fs)
          ()
    | t -> V2.Query_parameter_type.make ~type_:(Type.scalar_name t) ()

  let scalar_string : Value.t -> string option = function
    | Null | Range _ | Array _ | Struct _ -> None
    | Bool b -> Some (if b then "true" else "false")
    | Int64 i -> Some (Int64.to_string i)
    | Float f -> Some (Value.float_to_string f)
    | Numeric s | String s | Geography s | Json s -> Some s
    | Bytes b -> Some (G.base64_encode b)
    | Timestamp t -> Some (Value.timestamp_to_string t)
    | Date d -> Some (Value.date_to_string d)
    | Time t -> Some (Value.time_to_string t)
    | Datetime d ->
        Some (Value.date_to_string d.date ^ " " ^ Value.time_to_string d.time)
    | Interval i -> Some (Value.interval_to_string i)

  let rec raw_value (v : Value.t) =
    match v with
    | Array l ->
        V2.Query_parameter_value.make ~array_values:(List.map raw_value l) ()
    | Struct l ->
        V2.Query_parameter_value.make
          ~struct_values:
            (List.fold_left
               (fun m (n, v) -> Smap.add n (raw_value v) m)
               Smap.empty l)
          ()
    | Range { start; end_ } ->
        let bound = function Value.Null -> None | v -> Some (raw_value v) in
        V2.Query_parameter_value.make
          ~range_value:
            (V2.Range_value.make ?start:(bound start) ?end_:(bound end_) ())
          ()
    | v -> V2.Query_parameter_value.make ?value:(scalar_string v) ()

  let to_raw ?name p =
    V2.Query_parameter.make ?name ~parameter_type:(raw_type p.type_)
      ~parameter_value:(raw_value p.value) ()
end

type params = [ `Named of (string * Param.t) list | `Positional of Param.t list ]

(* Jobs *)

type job_ref = { project : string; job_id : string; location : string option }

let job_ref_of_raw (r : V2.Job_reference.t) =
  match (r.project_id, r.job_id) with
  | Some project, Some job_id -> Some { project; job_id; location = r.location }
  | _ -> None

let job_ref_to_raw j =
  V2.Job_reference.make ~project_id:j.project ~job_id:j.job_id
    ?location:j.location ()

let job_name j =
  match j.location with
  | Some l -> Printf.sprintf "%s:%s.%s" j.project l j.job_id
  | None -> Printf.sprintf "%s:%s" j.project j.job_id

let pp_job_ref ppf j = Format.pp_print_string ppf (job_name j)

type job_failure = {
  job : job_ref;
  error : V2.Error_proto.t;
  errors : V2.Error_proto.t list;
}

exception Job_failed of job_failure

let pp_error_proto ppf (e : V2.Error_proto.t) =
  let o = Option.value ~default:"" in
  Format.fprintf ppf "%s (%s%s)" (o e.message) (o e.reason)
    (match e.location with Some l -> ", at " ^ l | None -> "")

let pp_job_failure ppf f =
  Format.fprintf ppf "@[<v 2>BigQuery job %a failed: %a%a@]" pp_job_ref f.job
    pp_error_proto f.error
    (fun ppf l ->
      List.iter
        (fun e ->
          if e <> f.error then Format.fprintf ppf "@,%a" pp_error_proto e)
        l)
    f.errors

let () =
  Printexc.register_printer (function
    | Job_failed f ->
        Some (Format.asprintf "Gcloud_bigquery.Job_failed: %a" pp_job_failure f)
    | _ -> None)

let job_failure = function Job_failed f -> Some f | _ -> None

let is_not_found = function
  | G.Error (Api { code = 404; _ }) -> true
  | _ -> false

(* Results *)

type source =
  | Job_results of job_ref
  | Table_rows of {
      project : string;
      dataset : string;
      table : string;
      selected_fields : string list option;
    }

type cursor = {
  source : source;
  token : string;
  page_size : int option;
  sent : string list;
}

type page = {
  schema : Schema.t;
  rows : Row.t list;
  total_rows : int64 option;
  next : cursor option;
}

type query_result = {
  page : page;
  job : job_ref option;
  bytes_processed : int64 option;
  bytes_billed : int64 option;
  cache_hit : bool;
  dml_affected_rows : int64 option;
  statement_type : string option;
  warnings : V2.Error_proto.t list;
}

type estimate = {
  bytes_processed : int64;
  schema : Schema.t;
  statement_type : string option;
  raw : V2.Query_response.t;
}

type insert_row = { insert_id : string option; json : Jsont.json }

let insert_row ?insert_id l =
  { insert_id; json = Value.to_json (Value.Struct l) }

type insert_error = { index : int; errors : V2.Error_proto.t list }
type format = Csv | Ndjson | Avro | Parquet | Orc
type write_disposition = Append | Truncate | Empty

let format_name = function
  | Csv -> "CSV"
  | Ndjson -> "NEWLINE_DELIMITED_JSON"
  | Avro -> "AVRO"
  | Parquet -> "PARQUET"
  | Orc -> "ORC"

let write_name = function
  | Append -> "WRITE_APPEND"
  | Truncate -> "WRITE_TRUNCATE"
  | Empty -> "WRITE_EMPTY"

module type RUNNER = sig
  include Gcloud_runtime.RUNNER
  module Media : Gcloud_media.S with type 'a io = 'a io and type client = client

  val project_id : client -> string option io
end

module type S = sig
  type 'a io
  type client
  type t

  val v : ?project:string -> ?location:string -> client -> t
  val client : t -> client
  val project : t -> string io

  val query :
    ?params:params ->
    ?default_dataset:string ->
    ?maximum_bytes_billed:int64 ->
    ?labels:(string * string) list ->
    ?use_legacy_sql:bool ->
    ?use_query_cache:bool ->
    ?location:string ->
    ?page_size:int ->
    ?timeout:float ->
    ?deadline:float ->
    ?request:(V2.Query_request.t -> V2.Query_request.t) ->
    t ->
    string ->
    query_result io

  val dry_run :
    ?params:params ->
    ?default_dataset:string ->
    ?use_legacy_sql:bool ->
    ?location:string ->
    ?request:(V2.Query_request.t -> V2.Query_request.t) ->
    t ->
    string ->
    estimate io

  val next_page : t -> page -> page option io
  val fold_rows : t -> ('a -> Row.t -> 'a io) -> 'a -> page -> 'a io
  val all_rows : t -> page -> Row.t list io

  val create_dataset :
    ?project:string ->
    ?location:string ->
    ?description:string ->
    ?labels:(string * string) list ->
    ?default_table_expiration:float ->
    ?raw:V2.Dataset.t ->
    t ->
    string ->
    V2.Dataset.t io

  val get_dataset : ?project:string -> t -> string -> V2.Dataset.t option io

  val list_datasets :
    ?project:string ->
    ?filter:string ->
    t ->
    V2.Dataset_list_datasets_item.t list io

  val delete_dataset :
    ?project:string -> ?delete_contents:bool -> t -> string -> unit io

  val create_table :
    ?project:string ->
    ?description:string ->
    ?labels:(string * string) list ->
    ?expiration:Ptime.t ->
    ?raw:V2.Table.t ->
    t ->
    dataset:string ->
    schema:Schema.t ->
    string ->
    V2.Table.t io

  val get_table :
    ?project:string -> t -> dataset:string -> string -> V2.Table.t option io

  val list_tables :
    ?project:string ->
    t ->
    dataset:string ->
    V2.Table_list_tables_item.t list io

  val delete_table : ?project:string -> t -> dataset:string -> string -> unit io

  val list_rows :
    ?project:string ->
    ?page_size:int ->
    ?start_index:int64 ->
    ?selected_fields:string list ->
    t ->
    dataset:string ->
    string ->
    page io

  val insert_all :
    ?project:string ->
    ?skip_invalid_rows:bool ->
    ?ignore_unknown_values:bool ->
    ?template_suffix:string ->
    t ->
    dataset:string ->
    string ->
    insert_row list ->
    insert_error list io

  type source =
    | Uris of string list
    | String of string
    | Stream of { read : unit -> string option io; length : int64 option }

  val load :
    ?project:string ->
    ?format:format ->
    ?schema:Schema.t ->
    ?autodetect:bool ->
    ?write:write_disposition ->
    ?create:bool ->
    ?skip_leading_rows:int ->
    ?max_bad_records:int ->
    ?labels:(string * string) list ->
    ?job_id:string ->
    ?location:string ->
    ?deadline:float ->
    ?configure:(V2.Job_configuration_load.t -> V2.Job_configuration_load.t) ->
    t ->
    dataset:string ->
    string ->
    source ->
    V2.Job.t io

  val job_ref : V2.Job.t -> job_ref
  val get_job : t -> job_ref -> V2.Job.t io

  val wait_job :
    ?deadline:float ->
    ?backoff:Gcloud_runtime.Operation.backoff ->
    t ->
    job_ref ->
    V2.Job.t io

  val cancel_job : t -> job_ref -> unit io
end

let labels_map l = List.fold_left (fun m (k, v) -> Smap.add k v m) Smap.empty l

(* Datasets ids have no dot: "project.dataset" is split at the last one
   (domain-scoped project ids have dots). *)
let dataset_ref ~project s =
  match String.rindex_opt s '.' with
  | Some i ->
      V2.Dataset_reference.make ~project_id:(String.sub s 0 i)
        ~dataset_id:(String.sub s (i + 1) (String.length s - i - 1))
        ()
  | None -> V2.Dataset_reference.make ~project_id:project ~dataset_id:s ()

let random_hex n =
  let st = G.rng () in
  String.init n (fun _ -> "0123456789abcdef".[Random.State.int st 16])

(* A version 4 UUID: request ids are at most 36 characters. *)
let uuid () =
  let h = random_hex 32 in
  let variant = "89ab".[Random.State.int (G.rng ()) 4] in
  Printf.sprintf "%s-%s-4%s-%c%s-%s" (String.sub h 0 8) (String.sub h 8 4)
    (String.sub h 13 3) variant (String.sub h 17 3) (String.sub h 20 12)

let uint32 n = G.Uint32.of_int64_exn (Int64.of_int (max 0 n))

let ms seconds =
  G.Uint32.of_int64_exn
    (Int64.of_float
       (Float.min 4e9 (Float.max 0. (Float.ceil (seconds *. 1000.)))))

(* uint32 parameters are ints (members are Uint32.t); at most 2e9 ms, which
   an int holds on every target. *)
let ms_param seconds =
  int_of_float (Float.min 2e9 (Float.max 0. (Float.ceil (seconds *. 1000.))))

let bad_response reason =
  G.Error (Other (Unexpected { status = 200; reason; body = "" }))

module Make (R : RUNNER) = struct
  type 'a io = 'a R.io
  type client = R.client

  type t = {
    client : client;
    project : string option;
    location : string option;
    mutable resolved : string option;
  }

  module H = Gcloud_runtime.Helpers (R)

  let ( let* ) = R.bind
  let return = R.return

  let v ?project ?location client =
    { client; project; location; resolved = None }

  let client t = t.client

  let project t =
    match (t.project, t.resolved) with
    | Some p, _ | None, Some p -> return p
    | None, None -> (
        let* p = R.project_id t.client in
        match p with
        | Some p ->
            t.resolved <- Some p;
            return p
        | None ->
            R.fail
              (Invalid_argument
                 "Gcloud_bigquery: no project (give ~project, or set \
                  GOOGLE_CLOUD_PROJECT)"))

  let default_project = project

  let resolve ?project t =
    match project with Some p -> return p | None -> default_project t

  let catch_not_found f =
    R.catch
      (fun () -> R.bind (f ()) (fun v -> return (Some v)))
      (fun e -> if is_not_found e then return None else R.fail e)

  let rows_of schema raw =
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | r :: l -> (
          match Row.of_raw schema r with
          | Ok r -> go (r :: acc) l
          | Error e -> Error e)
    in
    match go [] (Option.value raw ~default:[]) with
    | Ok rows -> return rows
    | Error e -> R.fail (bad_response ("BigQuery row: " ^ e))

  (* The next cursor after a page fetched with [c] (or the first). *)
  let next_cursor ?prev source ~page_size token =
    match token with
    | None | Some "" -> return None
    | Some token -> (
        match prev with
        | Some c when token = c.token || List.mem token c.sent ->
            R.fail (G.Error (Page_cycle { token }))
        | Some c -> return (Some { c with token; sent = c.token :: c.sent })
        | None -> return (Some { source; token; page_size; sent = [] }))

  let format_options () =
    V2.Data_format_options.make ~use_int64_timestamp:true ()

  let params_raw = function
    | None -> (None, None)
    | Some (`Named l) ->
        (Some "NAMED", Some (List.map (fun (n, p) -> Param.to_raw ~name:n p) l))
    | Some (`Positional l) ->
        (Some "POSITIONAL", Some (List.map (fun p -> Param.to_raw p) l))

  let query_request ~project ?params ?default_dataset ?maximum_bytes_billed
      ?labels ?use_legacy_sql ?use_query_cache ?location ?page_size ?timeout
      ?dry_run sql =
    let parameter_mode, query_parameters = params_raw params in
    V2.Query_request.make ~query:sql
      ~use_legacy_sql:(Option.value use_legacy_sql ~default:false)
      ?parameter_mode ?query_parameters
      ?default_dataset:(Option.map (dataset_ref ~project) default_dataset)
      ?maximum_bytes_billed
      ?labels:(Option.map labels_map labels)
      ?location ?use_query_cache
      ?max_results:(Option.map uint32 page_size)
      ?timeout_ms:(Option.map ms timeout) ?dry_run
      ~format_options:(format_options ()) ~request_id:(uuid ()) ()

  let get_job t (j : job_ref) =
    R.run t.client
      (V2.Jobs.get ~project_id:j.project ~job_id:j.job_id ?location:j.location
         ())

  let failure_of_job job (j : V2.Job.t) =
    match j.status with
    | Some { error_result = Some error; errors; _ } ->
        Some { job; error; errors = Option.value errors ~default:[ error ] }
    | _ -> None

  let job_ref (j : V2.Job.t) =
    match Option.bind j.job_reference job_ref_of_raw with
    | Some r -> r
    | None -> invalid_arg "Gcloud_bigquery.job_ref: a job without reference"

  let timeout_error job waited =
    G.Error (Operation_timeout { name = job_name job; waited })

  module P = Openapi_runner.Poll.Make (struct
    type 'a t = 'a R.io

    let return = R.return
    let bind = R.bind
    let fail = R.fail
    let catch = R.catch
  end)

  (* Openapi_runner's poll loop: jobs.get at once, then after each of
     [backoff]'s delays, with the client's timeout and retry policy. *)
  let wait_job ?(deadline = 3600.) ?(backoff = G.Operation.default_backoff) t
      job =
    let ready (j : V2.Job.t) =
      match (j.status, failure_of_job job j) with
      | _, Some f -> Some (Error f)
      | Some { state = Some "DONE"; _ }, None -> Some (Ok j)
      | _ -> None
    in
    let* r =
      R.catch
        (fun () ->
          P.poll ~sleep:(R.sleep t.client)
            ~now:(fun () -> R.now t.client)
            ~deadline ~backoff ~path:(job_name job)
            ~send:(fun ~timeout:_ ~retry:_ -> get_job t job)
            ready)
        (function
          | Openapi_runner.Error (Poll_timeout { waited; _ }) ->
              R.fail (timeout_error job waited)
          | e -> R.fail e)
    in
    match r with Ok j -> return j | Error f -> R.fail (Job_failed f)

  let cancel_job t (j : job_ref) =
    R.bind
      (R.run t.client
         (G.with_idempotent true
            (V2.Jobs.cancel ~project_id:j.project ~job_id:j.job_id
               ?location:j.location ())))
      (fun _ -> return ())

  (* An API error while polling a job's results: the job's own failure, if
     it failed (getQueryResults then answers with its error), else the
     error. *)
  let job_or_error t job e =
    let* j =
      R.catch
        (fun () -> R.bind (get_job t job) (fun j -> return (Some j)))
        (fun _ -> return None)
    in
    match Option.bind j (failure_of_job job) with
    | Some f -> R.fail (Job_failed f)
    | None -> R.fail e

  (* A poll that answers at once is no wait: back off then. *)
  let poll_backoff =
    { G.Operation.initial = 0.5; multiplier = 1.5; max_delay = 5. }

  let query ?params ?default_dataset ?maximum_bytes_billed ?labels
      ?use_legacy_sql ?use_query_cache ?location ?page_size ?(timeout = 10.)
      ?(deadline = 3600.) ?(request = Fun.id) t sql =
    let* project = project t in
    let location =
      match location with Some _ -> location | None -> t.location
    in
    let body =
      request
        (query_request ~project ?params ?default_dataset ?maximum_bytes_billed
           ?labels ?use_legacy_sql ?use_query_cache ?location ?page_size
           ~timeout sql)
    in
    let start = R.now t.client in
    (* jobs.query is idempotent with its requestId. *)
    let* r =
      R.run
        (R.Client.with_ ~timeout:(timeout +. 30.) t.client)
        (G.with_idempotent true (V2.Jobs.query ~project_id:project ~body ()))
    in
    let job = Option.bind r.job_reference job_ref_of_raw in
    let source j = Job_results j in
    if r.job_complete = Some true then
      let schema =
        Schema.of_raw (Option.value r.schema ~default:(V2.Table_schema.make ()))
      in
      let* rows = rows_of schema r.rows in
      let* next =
        match job with
        | Some j -> next_cursor (source j) ~page_size r.page_token
        | None -> (
            match r.page_token with
            | None | Some "" -> return None
            | Some _ ->
                (* Rows left, but no job to read them from. *)
                R.fail
                  (bad_response "BigQuery: a page token without a job reference")
            )
      in
      return
        {
          page = { schema; rows; total_rows = r.total_rows; next };
          job;
          bytes_processed = r.total_bytes_processed;
          bytes_billed = r.total_bytes_billed;
          cache_hit = Option.value r.cache_hit ~default:false;
          dml_affected_rows = r.num_dml_affected_rows;
          statement_type = r.statement_type;
          warnings = Option.value r.errors ~default:[];
        }
    else
      match job with
      | None ->
          R.fail (bad_response "BigQuery: a query not complete, without job")
      | Some job ->
          let rec poll attempt =
            let waited = R.now t.client -. start in
            if waited >= deadline then R.fail (timeout_error job waited)
            else
              let wait = Float.min timeout (deadline -. waited) in
              let t0 = R.now t.client in
              let* p =
                R.catch
                  (fun () ->
                    R.run
                      (R.Client.with_ ~timeout:(wait +. 30.) t.client)
                      (G.with_idempotent true
                         (V2.Jobs.get_query_results ~project_id:job.project
                            ~job_id:job.job_id ?location:job.location
                            ~timeout_ms:(ms_param wait)
                            ?max_results:(Option.map (max 0) page_size)
                            ~format_options_use_int64_timestamp:true ())))
                  (function
                    | G.Error (Api _) as e -> job_or_error t job e
                    | e -> R.fail e)
              in
              let resp : V2.Get_query_results_response.t = p.response in
              if resp.job_complete = Some true then
                (* The statistics getQueryResults lacks. *)
                let* j = get_job t job in
                match failure_of_job job j with
                | Some f -> R.fail (Job_failed f)
                | None ->
                    let stats =
                      Option.bind j.statistics (fun (s : V2.Job_statistics.t) ->
                          s.query)
                    in
                    let stat f = Option.bind stats f in
                    let schema =
                      Schema.of_raw
                        (Option.value resp.schema
                           ~default:(V2.Table_schema.make ()))
                    in
                    let* rows = rows_of schema resp.rows in
                    let* next =
                      next_cursor (source job) ~page_size resp.page_token
                    in
                    return
                      {
                        page =
                          { schema; rows; total_rows = resp.total_rows; next };
                        job = Some job;
                        bytes_processed = resp.total_bytes_processed;
                        bytes_billed = stat (fun s -> s.total_bytes_billed);
                        cache_hit = Option.value resp.cache_hit ~default:false;
                        dml_affected_rows =
                          (match resp.num_dml_affected_rows with
                          | Some _ as n -> n
                          | None -> stat (fun s -> s.num_dml_affected_rows));
                        statement_type = stat (fun s -> s.statement_type);
                        warnings =
                          (match j.status with
                          | Some { errors = Some l; _ } -> l
                          | _ -> []);
                      }
              else
                let* () =
                  if R.now t.client -. t0 < 1. then
                    R.sleep t.client
                      (Float.min
                         (Openapi_runner.Poll.delay poll_backoff ~attempt)
                         (Float.max 0. (deadline -. (R.now t.client -. start))))
                  else return ()
                in
                poll (attempt + 1)
          in
          poll 1

  let dry_run ?params ?default_dataset ?use_legacy_sql ?location
      ?(request = Fun.id) t sql =
    let* project = project t in
    let location =
      match location with Some _ -> location | None -> t.location
    in
    let body =
      request
        (query_request ~project ?params ?default_dataset ?use_legacy_sql
           ?location ~dry_run:true sql)
    in
    let* r =
      R.run t.client
        (G.with_idempotent true (V2.Jobs.query ~project_id:project ~body ()))
    in
    return
      {
        bytes_processed = Option.value r.total_bytes_processed ~default:0L;
        schema =
          Schema.of_raw
            (Option.value r.schema ~default:(V2.Table_schema.make ()));
        statement_type = r.statement_type;
        raw = r;
      }

  let next_page t page =
    match page.next with
    | None -> return None
    | Some c -> (
        match c.source with
        | Job_results job ->
            let* p =
              R.run t.client
                (G.with_idempotent true
                   (V2.Jobs.get_query_results ~project_id:job.project
                      ~job_id:job.job_id ?location:job.location
                      ~page_token:c.token
                      ?max_results:(Option.map (max 0) c.page_size)
                      ~format_options_use_int64_timestamp:true ()))
            in
            let resp : V2.Get_query_results_response.t = p.response in
            let* rows = rows_of page.schema resp.rows in
            let* next =
              next_cursor ~prev:c c.source ~page_size:c.page_size
                resp.page_token
            in
            return
              (Some
                 {
                   page with
                   rows;
                   total_rows =
                     (match resp.total_rows with
                     | Some _ as n -> n
                     | None -> page.total_rows);
                   next;
                 })
        | Table_rows { project; dataset; table; selected_fields } ->
            let* p =
              R.run t.client
                (V2.Tabledata.list ~project_id:project ~dataset_id:dataset
                   ~table_id:table ~page_token:c.token
                   ?max_results:(Option.map (max 0) c.page_size)
                   ?selected_fields:
                     (Option.map (String.concat ",") selected_fields)
                   ~format_options_use_int64_timestamp:true ())
            in
            let resp : V2.Table_data_list.t = p.response in
            let* rows = rows_of page.schema resp.rows in
            let* next =
              next_cursor ~prev:c c.source ~page_size:c.page_size
                resp.page_token
            in
            return
              (Some
                 {
                   page with
                   rows;
                   total_rows =
                     (match resp.total_rows with
                     | Some _ as n -> n
                     | None -> page.total_rows);
                   next;
                 }))

  let fold_rows t f acc page =
    let rec rows acc = function
      | [] -> return acc
      | r :: l ->
          let* acc = f acc r in
          rows acc l
    in
    let rec pages acc page =
      let* acc = rows acc page.rows in
      let* next = next_page t page in
      match next with None -> return acc | Some p -> pages acc p
    in
    pages acc page

  let all_rows t page =
    let* l = fold_rows t (fun acc r -> return (r :: acc)) [] page in
    return (List.rev l)

  (* Datasets *)

  let create_dataset ?project ?location ?description ?labels
      ?default_table_expiration ?raw t id =
    let* project = resolve ?project t in
    let d = Option.value raw ~default:(V2.Dataset.make ()) in
    let location =
      match (location, t.location) with
      | (Some _ as l), _ | None, (Some _ as l) -> l
      | None, None -> d.location
    in
    let body =
      {
        d with
        dataset_reference =
          Some (V2.Dataset_reference.make ~project_id:project ~dataset_id:id ());
        location;
        description =
          (match description with
          | Some _ -> description
          | None -> d.description);
        labels =
          (match labels with Some l -> Some (labels_map l) | None -> d.labels);
        default_table_expiration_ms =
          (match default_table_expiration with
          | Some s -> Some (Int64.of_float (s *. 1000.))
          | None -> d.default_table_expiration_ms);
      }
    in
    R.run t.client (V2.Datasets.insert ~project_id:project ~body ())

  let get_dataset ?project t id =
    let* project = resolve ?project t in
    catch_not_found (fun () ->
        R.run t.client (V2.Datasets.get ~project_id:project ~dataset_id:id ()))

  let list_datasets ?project ?filter t =
    let* project = resolve ?project t in
    H.all t.client (V2.Datasets.list ~project_id:project ?filter ())

  let delete_dataset ?project ?delete_contents t id =
    let* project = resolve ?project t in
    R.run t.client
      (V2.Datasets.delete ~project_id:project ~dataset_id:id ?delete_contents ())

  (* Tables *)

  let create_table ?project ?description ?labels ?expiration ?raw t ~dataset
      ~schema id =
    let* project = resolve ?project t in
    let tb = Option.value raw ~default:(V2.Table.make ()) in
    let body =
      {
        tb with
        table_reference =
          Some
            (V2.Table_reference.make ~project_id:project ~dataset_id:dataset
               ~table_id:id ());
        schema = Some (Schema.to_raw schema);
        description =
          (match description with
          | Some _ -> description
          | None -> tb.description);
        labels =
          (match labels with
          | Some l -> Some (labels_map l)
          | None -> tb.labels);
        expiration_time =
          (match expiration with
          | Some e -> Some (Int64.div (Value.micros_of_ptime e) 1000L)
          | None -> tb.expiration_time);
      }
    in
    R.run t.client
      (V2.Tables.insert ~project_id:project ~dataset_id:dataset ~body ())

  let get_table ?project t ~dataset id =
    let* project = resolve ?project t in
    catch_not_found (fun () ->
        R.run t.client
          (V2.Tables.get ~project_id:project ~dataset_id:dataset ~table_id:id ()))

  let list_tables ?project t ~dataset =
    let* project = resolve ?project t in
    H.all t.client (V2.Tables.list ~project_id:project ~dataset_id:dataset ())

  let delete_table ?project t ~dataset id =
    let* project = resolve ?project t in
    R.run t.client
      (V2.Tables.delete ~project_id:project ~dataset_id:dataset ~table_id:id ())

  let list_rows ?project ?page_size ?start_index ?selected_fields t ~dataset
      table =
    let* project = resolve ?project t in
    let* tb =
      R.run t.client
        (V2.Tables.get ~project_id:project ~dataset_id:dataset ~table_id:table
           ())
    in
    let schema =
      Schema.of_raw (Option.value tb.schema ~default:(V2.Table_schema.make ()))
    in
    let schema =
      match selected_fields with
      | None -> schema
      | Some l -> List.filter (fun (f : Type.field) -> List.mem f.name l) schema
    in
    let* p =
      R.run t.client
        (V2.Tabledata.list ~project_id:project ~dataset_id:dataset
           ~table_id:table ?start_index
           ?max_results:(Option.map (max 0) page_size)
           ?selected_fields:(Option.map (String.concat ",") selected_fields)
           ~format_options_use_int64_timestamp:true ())
    in
    let resp : V2.Table_data_list.t = p.response in
    let* rows = rows_of schema resp.rows in
    let* next =
      next_cursor
        (Table_rows { project; dataset; table; selected_fields })
        ~page_size resp.page_token
    in
    return { schema; rows; total_rows = resp.total_rows; next }

  (* Loading *)

  let insert_all ?project ?skip_invalid_rows ?ignore_unknown_values
      ?template_suffix t ~dataset table rows =
    let* project = resolve ?project t in
    let item r =
      match r.json with
      | Jsont.Object (mems, _) ->
          V2.Table_data_insert_all_request_rows_item.make ?insert_id:r.insert_id
            ~json:
              (List.fold_left
                 (fun m ((n, _), v) -> Smap.add n v m)
                 Smap.empty mems)
            ()
      | _ ->
          invalid_arg "Gcloud_bigquery.insert_all: a row that is not an object"
    in
    match List.map item rows with
    | exception e -> R.fail e
    | items ->
        let body =
          V2.Table_data_insert_all_request.make ~rows:items ?skip_invalid_rows
            ?ignore_unknown_values ?template_suffix ()
        in
        (* With insert ids, BigQuery drops the duplicates of a retry. *)
        let idempotent = List.for_all (fun r -> r.insert_id <> None) rows in
        let* r =
          R.run t.client
            (G.with_idempotent idempotent
               (V2.Tabledata.insert_all ~project_id:project ~dataset_id:dataset
                  ~table_id:table ~body ()))
        in
        return
          (List.map
             (fun (e : V2.Table_data_insert_all_response_insert_errors_item.t)
                ->
               {
                 index =
                   (match e.index with
                   | Some i -> Int64.to_int (G.Uint32.to_int64 i)
                   | None -> -1);
                 errors = Option.value e.errors ~default:[];
               })
             (Option.value r.insert_errors ~default:[]))

  type source =
    | Uris of string list
    | String of string
    | Stream of { read : unit -> string option io; length : int64 option }

  let is_conflict = function
    | G.Error (Api { code = 409; _ }) -> true
    | _ -> false

  let load ?project ?format ?schema ?autodetect ?write ?(create = true)
      ?skip_leading_rows ?max_bad_records ?labels ?job_id ?location ?deadline
      ?(configure = Fun.id) t ~dataset table source =
    let* project = resolve ?project t in
    (* A job id of the call's own: a 409 can then only be an earlier
       attempt of this call, retried after its answer was lost. *)
    let own_id = job_id = None in
    let job_id =
      match job_id with Some j -> j | None -> "gcloud_ocaml_" ^ random_hex 24
    in
    let location =
      match location with Some _ -> location | None -> t.location
    in
    let load =
      configure
        (V2.Job_configuration_load.make
           ~destination_table:
             (V2.Table_reference.make ~project_id:project ~dataset_id:dataset
                ~table_id:table ())
           ?source_format:(Option.map format_name format)
           ?schema:(Option.map Schema.to_raw schema)
           ?autodetect
           ?write_disposition:(Option.map write_name write)
           ~create_disposition:
             (if create then "CREATE_IF_NEEDED" else "CREATE_NEVER")
           ?skip_leading_rows ?max_bad_records
           ?source_uris:(match source with Uris l -> Some l | _ -> None)
           ())
    in
    let jref = { project; job_id; location } in
    let body =
      V2.Job.make ~job_reference:(job_ref_to_raw jref)
        ~configuration:
          (V2.Job_configuration.make ~load
             ?labels:(Option.map labels_map labels)
             ())
        ()
    in
    let ours (j : V2.Job.t) =
      match j.configuration with
      | Some { load = Some { destination_table = Some d; _ }; _ } ->
          d.project_id = Some project
          && d.dataset_id = Some dataset
          && d.table_id = Some table
      | _ -> false
    in
    (* A 409 with the call's own job id: the job the first attempt created
       (as google-cloud-python's query_jobs_insert, which reads back only
       the ids it generated). A caller's id may be anyone's: the 409. *)
    let* inserted =
      R.catch
        (fun () ->
          match source with
          | Uris _ ->
              R.run t.client
                (G.with_idempotent true
                   (V2.Jobs.insert ~project_id:project ~body ()))
          | String s ->
              R.Media.upload ~idempotent:true t.client
                (V2.Jobs.insert_media ~project_id:project ~body ())
                (R.Media.String s)
          | Stream { read; length } ->
              R.Media.upload ~idempotent:true t.client
                (V2.Jobs.insert_media ~project_id:project ~body ())
                (R.Media.Stream { read; length }))
        (fun e ->
          if is_conflict e && own_id then
            let* j = get_job t jref in
            if ours j then return j else R.fail e
          else R.fail e)
    in
    let jref =
      match Option.bind inserted.job_reference job_ref_of_raw with
      | Some r -> r
      | None -> jref
    in
    wait_job ?deadline t jref
end
