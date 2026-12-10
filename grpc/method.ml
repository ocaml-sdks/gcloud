type unary = [ `Unary ]
type server_streaming = [ `Server_streaming ]
type client_streaming = [ `Client_streaming ]
type bidi_streaming = [ `Bidi_streaming ]

type _ kind =
  | Unary : unary kind
  | Server_streaming : server_streaming kind
  | Client_streaming : client_streaming kind
  | Bidi_streaming : bidi_streaming kind

type ('req, 'resp, 'k) t = {
  service : string;
  name : string;
  kind : 'k kind;
  encode : 'req -> string;
  decode : string -> ('resp, string) result;
}

let check what s =
  if s = "" || String.contains s '/' then
    invalid_arg (Printf.sprintf "Gcloud_grpc.Method.make: %s %S" what s)

let make ~service ~name ~kind ~encode ~decode =
  check "service" service;
  check "name" name;
  { service; name; kind; encode; decode }

let service t = t.service
let name t = t.name
let path t = "/" ^ t.service ^ "/" ^ t.name
let kind t = t.kind
let encode t = t.encode
let decode t = t.decode

let kind_to_string : type k. k kind -> string = function
  | Unary -> "unary"
  | Server_streaming -> "server streaming"
  | Client_streaming -> "client streaming"
  | Bidi_streaming -> "bidi streaming"
