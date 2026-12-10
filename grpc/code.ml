type t =
  | Ok
  | Cancelled
  | Unknown
  | Invalid_argument
  | Deadline_exceeded
  | Not_found
  | Already_exists
  | Permission_denied
  | Resource_exhausted
  | Failed_precondition
  | Aborted
  | Out_of_range
  | Unimplemented
  | Internal
  | Unavailable
  | Data_loss
  | Unauthenticated

let all =
  [|
    Ok;
    Cancelled;
    Unknown;
    Invalid_argument;
    Deadline_exceeded;
    Not_found;
    Already_exists;
    Permission_denied;
    Resource_exhausted;
    Failed_precondition;
    Aborted;
    Out_of_range;
    Unimplemented;
    Internal;
    Unavailable;
    Data_loss;
    Unauthenticated;
  |]

let to_int = function
  | Ok -> 0
  | Cancelled -> 1
  | Unknown -> 2
  | Invalid_argument -> 3
  | Deadline_exceeded -> 4
  | Not_found -> 5
  | Already_exists -> 6
  | Permission_denied -> 7
  | Resource_exhausted -> 8
  | Failed_precondition -> 9
  | Aborted -> 10
  | Out_of_range -> 11
  | Unimplemented -> 12
  | Internal -> 13
  | Unavailable -> 14
  | Data_loss -> 15
  | Unauthenticated -> 16

let of_int i = if i >= 0 && i < Array.length all then all.(i) else Unknown

let to_string = function
  | Ok -> "OK"
  | Cancelled -> "CANCELLED"
  | Unknown -> "UNKNOWN"
  | Invalid_argument -> "INVALID_ARGUMENT"
  | Deadline_exceeded -> "DEADLINE_EXCEEDED"
  | Not_found -> "NOT_FOUND"
  | Already_exists -> "ALREADY_EXISTS"
  | Permission_denied -> "PERMISSION_DENIED"
  | Resource_exhausted -> "RESOURCE_EXHAUSTED"
  | Failed_precondition -> "FAILED_PRECONDITION"
  | Aborted -> "ABORTED"
  | Out_of_range -> "OUT_OF_RANGE"
  | Unimplemented -> "UNIMPLEMENTED"
  | Internal -> "INTERNAL"
  | Unavailable -> "UNAVAILABLE"
  | Data_loss -> "DATA_LOSS"
  | Unauthenticated -> "UNAUTHENTICATED"

let of_string s = Array.find_opt (fun c -> to_string c = s) all

let of_http_status = function
  | 400 -> Internal
  | 401 -> Unauthenticated
  | 403 -> Permission_denied
  | 404 -> Unimplemented
  | 429 | 502 | 503 | 504 -> Unavailable
  | _ -> Unknown

let pp ppf c = Format.pp_print_string ppf (to_string c)
