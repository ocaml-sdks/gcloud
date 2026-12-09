(** RS256 signing with service-account keys, for [Gcloud_auth]: the key
    read and the signature made by [openapi-jwt].

    [Gcloud_auth.S.default ~signer_of_pem:Gcloud_auth_service_account.signer]
    makes ADC accept [service_account] files. Natively only (mirage-crypto,
    x509). *)

val signer : string -> (Openapi_oauth2.Jwt.signer, string) result
(** [signer pem]: RSASSA-PKCS1-v1_5 with SHA-256 by the RSA private key in
    [pem] (PKCS#8 [PRIVATE KEY], as in key files, or PKCS#1
    [RSA PRIVATE KEY]), of 2048 bits at least, as RS256 requires:
    [Openapi_jwt.key_of_pem] and [Openapi_jwt.signer].
    RSA blinding takes its random numbers from the system's entropy each
    time; mirage-crypto's default generator is neither needed nor set up. *)
