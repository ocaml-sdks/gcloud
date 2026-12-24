(** The TLS client configuration of gRPC connections: certificates checked
    against trust anchors for the host name (also sent as SNI), and ALPN
    [h2], which the server must choose. *)

type t

val system : unit -> (t, string) result
(** The operating system's trust anchors ([ca-certs]), read once per
    process. *)

val of_authenticator : X509.Authenticator.t -> t
(** Other trust anchors (a test CA: [X509.Authenticator.chain_of_trust]),
    or another check of the server's certificate. *)

val authenticator : t -> X509.Authenticator.t
(** What checks the server's certificate. *)

val client : t -> host:string -> (Tls.Config.client, string) result
(** The configuration of a connection to [host] (a domain name, not an IP
    address): its name for SNI and for the check of the certificate, ALPN
    [h2] only. *)

val ensure_rng : unit -> unit
(** Sets mirage-crypto-rng's default generator up
    ([Mirage_crypto_rng_unix.use_default]) unless it is: TLS needs it.
    {!client} calls it. *)
