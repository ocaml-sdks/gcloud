(** The headers Google's front end reads on gRPC calls, beyond
    credentials. *)

val request_params : (string * string) list -> string * string
(** [x-goog-request-params]: the request's routing parameters
    ([[("subscription", "projects/p/subscriptions/s")]]), as
    [name=value] pairs joined by [&], each value percent-encoded
    ({!Percent.encode_param}:
    [subscription=projects%2Fp%2Fsubscriptions%2Fs]). Google's clients
    send it for unary and server-streaming methods from their [http]
    annotations and, for some bidirectional ones, by hand (Pub/Sub's
    [StreamingPull]: [subscription]). Raises [Invalid_argument] on an
    empty list or a name with a byte outside [a–z A–Z 0–9 _ .]. *)

val api_client : ?extra:string list -> unit -> string * string
(** [x-goog-api-client]: [gl-ocaml/OCAML_VERSION gccl/VERSION
    grpc/VERSION] (this library's version), then [extra] tokens
    ([name/version]), separated by spaces. *)

val user_agent : string
(** [gcloud-ocaml-grpc/VERSION], the default [user-agent]. *)
