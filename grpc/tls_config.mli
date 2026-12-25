(** What a channel's TLS checks the server's certificate against: the
    system's trust anchors, or others. httpc makes the connections (the
    host name sent as SNI and checked, ALPN [h2], which the server must
    choose). *)

type t

val system : unit -> (t, string) result
(** The operating system's trust anchors ([ca-certs]), read once per
    process. *)

val of_authenticator : X509.Authenticator.t -> t
(** Other trust anchors (a test CA: [X509.Authenticator.chain_of_trust]),
    or another check of the server's certificate. *)

val authenticator : t -> X509.Authenticator.t
(** What checks the server's certificate. *)

val ensure_rng : unit -> unit
(** Sets mirage-crypto-rng's default generator up
    ([Mirage_crypto_rng_unix.use_default]) unless it is: making keys
    needs it (a test CA's). *)
