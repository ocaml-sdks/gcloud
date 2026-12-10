type t = (string * string) list (* in order, names in lowercase *)

let empty = []

let is_bin name =
  let n = String.length name in
  n > 4 && String.sub name (n - 4) 4 = "-bin"

let protocol =
  [
    "content-type";
    "te";
    "user-agent";
    "host";
    "connection";
    "keep-alive";
    "proxy-connection";
    "transfer-encoding";
    "upgrade";
    "content-length";
  ]

let credentials = [ "authorization"; "x-goog-user-project"; "x-goog-api-key" ]

let is_reserved name =
  let name = String.lowercase_ascii name in
  (String.length name >= 5 && String.sub name 0 5 = "grpc-")
  || (String.length name > 0 && name.[0] = ':')
  || List.mem name protocol || List.mem name credentials

let valid_name name =
  name <> ""
  && String.for_all
       (function
         | 'a' .. 'z' | '0' .. '9' | '_' | '-' | '.' -> true | _ -> false)
       name

let add name value t =
  let name = String.lowercase_ascii name in
  if not (valid_name name) then
    invalid_arg
      (Printf.sprintf "Gcloud_grpc.Metadata.add: malformed name %S" name);
  if is_reserved name then
    invalid_arg
      (Printf.sprintf "Gcloud_grpc.Metadata.add: reserved name %S" name);
  if
    (not (is_bin name))
    && not (String.for_all (fun c -> c >= ' ' && c <= '~') value)
  then
    invalid_arg
      (Printf.sprintf
         "Gcloud_grpc.Metadata.add: the value of %S is not printable ASCII \
          (use a -bin name for bytes)"
         name);
  t @ [ (name, value) ]

let of_list l = List.fold_left (fun t (n, v) -> add n v t) empty l
let to_list t = t
let find name t = List.assoc_opt (String.lowercase_ascii name) t

let find_all name t =
  let name = String.lowercase_ascii name in
  List.filter_map (fun (n, v) -> if n = name then Some v else None) t

let to_headers t =
  List.map
    (fun (n, v) ->
      if is_bin n then (n, Base64.encode_string ~pad:false v) else (n, v))
    t

let own =
  [
    "grpc-status";
    "grpc-message";
    "grpc-status-details-bin";
    "grpc-encoding";
    "grpc-accept-encoding";
    "content-type";
  ]

let of_headers headers =
  List.filter_map
    (fun (n, v) ->
      let n = String.lowercase_ascii n in
      if n = "" || n.[0] = ':' || List.mem n own then None
      else if is_bin n then (
        let v = String.trim v in
        let len = ref (String.length v) in
        while !len > 0 && v.[!len - 1] = '=' do
          decr len
        done;
        match Base64.decode ~pad:false (String.sub v 0 !len) with
        | Ok b -> Some (n, b)
        | Error _ -> None)
      else Some (n, v))
    headers

let pp ppf t =
  Format.pp_print_list
    ~pp_sep:(fun ppf () -> Format.pp_print_string ppf ", ")
    (fun ppf (n, v) ->
      if is_bin n then Format.fprintf ppf "%s: <%d bytes>" n (String.length v)
      else Format.fprintf ppf "%s: %s" n v)
    ppf t
