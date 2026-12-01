(** RS256 signing with service-account keys, for {!Gcloud_auth}.

    [Gcloud_auth.S.default ~signer_of_pem:Gcloud_auth_service_account.signer]
    makes ADC accept [service_account] files. Natively only (mirage-crypto,
    x509); Web Crypto would be the JavaScript backends' (PLAN 6.8). *)

val signer : string -> (Gcloud_auth.Jwt.signer, string) result
(** [signer pem]: RSASSA-PKCS1-v1_5 with SHA-256 by the RSA private key in
    [pem] (PKCS#8 [PRIVATE KEY], as in key files, or PKCS#1
    [RSA PRIVATE KEY]). Seeds mirage-crypto's default RNG from the system if
    none is set: RSA blinding uses it. *)
