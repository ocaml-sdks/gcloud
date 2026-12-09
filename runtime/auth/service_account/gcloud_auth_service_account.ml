let signer pem = Result.map Openapi_jwt.signer (Openapi_jwt.key_of_pem pem)
