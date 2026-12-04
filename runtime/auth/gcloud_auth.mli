(** Google credentials: application default credentials (ADC) and the
    sources they are made of.

    Providers are written once, over a runner's I/O ({!Make}), and an HTTP
    [send] the runner supplies: [Gcloud_lwt.Auth], [Gcloud_eio.Auth] and
    [Gcloud_async.Auth] are this functor applied. A provider fetches a
    token; {!S.val-credentials} caches it, renews it {!refresh_margin} seconds
    before it expires with one refresh in flight, and keeps serving the
    current token while a refresh fails and the token is still valid.

    What is pure (credential files, where ADC looks, JWTs, dates) is here,
    outside the functor. RS256 signing is not: service-account keys need
    [gcloud-auth-service-account] ({!Jwt.signer}). *)

(** {1 Tokens and errors} *)

type token = {
  token : string;  (** An access token, or an ID token. *)
  expiry : float option;
      (** Seconds since the epoch; [None] if unknown (then the token is used
          until a request is refused with 401). *)
}

type error = Gcloud_runtime.auth_error =
  | No_credentials of string
  | Invalid_credentials of string
  | Unsupported of string
  | Refused of {
      url : string;
      status : int;
      error : string option;
      message : string;
    }
  | Unreachable of { url : string; message : string }

val pp_error : Format.formatter -> error -> unit

(** {1 Constants} *)

val cloud_platform_scope : string
(** [https://www.googleapis.com/auth/cloud-platform]: the default scope. *)

val iam_scope : string
(** [https://www.googleapis.com/auth/iam]: what source credentials of an
    impersonation are given, as the Python library does. *)

val default_universe_domain : string
(** [googleapis.com]. *)

val oauth_token_url : string
(** [https://oauth2.googleapis.com/token]. *)

val refresh_margin : float
(** 225 seconds (3 min 45 s): how long before its expiry a token is
    renewed, as the Python and Go libraries do. *)

(** {1 Credential files}

    The JSON files of ADC, dispatched on their [type]. Fields not listed are
    ignored. *)

module File : sig
  type format =
    | Text
    | Json of string  (** The member holding the subject token. *)

  (** Where an [external_account] gets its subject token
      ([credential_source]). *)
  type subject_source =
    | File_source of { path : string; format : format }
    | Url_source of {
        url : string;
        headers : (string * string) list;
        format : format;
      }
    | Executable_source of {
        command : string;
        timeout_millis : int option;
        output_file : string option;
      }  (** Parsed; not implemented ({!Unsupported}). *)
    | Aws_source of {
        environment_id : string;
        region_url : string option;
        url : string option;
        regional_cred_verification_url : string option;
        imdsv2_session_token_url : string option;
      }  (** Parsed; not implemented (needs SigV4). *)

  type authorized_user = {
    client_id : string;
    client_secret : string;
    refresh_token : string;
    quota_project_id : string option;
    universe_domain : string option;
  }
  (** What [gcloud auth application-default login] writes. A [token_uri]
      member is ignored, as by the Python and Go libraries:
      {!oauth_token_url} is always used. *)

  type service_account = {
    client_email : string;
    private_key : string;  (** PEM, PKCS#8. *)
    private_key_id : string option;  (** The JWT's [kid]. *)
    token_uri : string;
    project_id : string option;
    universe_domain : string option;
  }
  (** A service-account key. ([quota_project_id] is not read from it, as by
      the Python library.) *)

  type external_account = {
    audience : string;
    subject_token_type : string;
    token_url : string option;  (** Default [https://sts.UNIVERSE/v1/token]. *)
    token_info_url : string option;  (** Checked ({!check_urls}), not used. *)
    service_account_impersonation_url : string option;
    token_lifetime_seconds : int option;
        (** [service_account_impersonation.token_lifetime_seconds]. *)
    credential_source : subject_source;
    quota_project_id : string option;
    workforce_pool_user_project : string option;
    client_id : string option;
    client_secret : string option;
    universe_domain : string option;
  }
  (** Workload or workforce identity federation. *)

  type external_authorized_user = {
    audience : string option;  (** The workforce pool provider; not used. *)
    refresh_token : string;
    token_url : string;  (** [https://sts.googleapis.com/v1/oauth/token]. *)
    token_info_url : string option;  (** Checked ({!check_urls}), not used. *)
    client_id : string;
    client_secret : string;
    quota_project_id : string option;
    universe_domain : string option;
  }
  (** [external_account_authorized_user]: what
      [gcloud auth application-default login] writes for a workforce
      identity federation user. [revoke_url], and a [token] with its
      [expiry] are ignored. *)

  type t =
    | Authorized_user of authorized_user
    | Service_account of service_account
    | Impersonated of impersonated
    | External_account of external_account
    | External_authorized_user of external_authorized_user

  and impersonated = {
    service_account_impersonation_url : string;
    source_credentials : t;
    delegates : string list;
    scopes : string list option;
    quota_project_id : string option;
  }
  (** [impersonated_service_account], what
      [gcloud auth application-default login --impersonate-service-account]
      writes. *)

  val of_string : string -> (t, string) result
  (** A credential file's contents. Other types ([gdch_service_account])
      are errors. *)

  val kind : t -> string
  (** Its [type]. *)

  val impersonation_target : string -> string option
  (** The service account of an impersonation URL
      ([.../serviceAccounts/EMAIL:generateAccessToken]). *)

  val authorized_user_to_string : authorized_user -> string
  (** The JSON of an [authorized_user] file, which {!of_string} reads back
      (e.g. what {!Consent} obtained, to save: [Gcloud_auth_consent.save]
      writes it readable by its owner only). It holds the client secret and
      the refresh token. *)
end

(** {1:untrusted Untrusted files}

    A credential file names URLs the library sends requests to, with
    secrets: an [external_account] file's subject token (read from a local
    file or a URL it names) goes to its [token_url]. Google's warning
    (cloud.google.com/docs/authentication/client-libraries, "Security
    requirements when using credential configurations from an external
    source", 2026-12-01): "When you accept credential configurations from
    an external source, you must validate the configuration before using
    it. If you don't validate the configuration, a malicious actor could
    use the credential to compromise your systems and data." Google's
    libraries do not check the URLs; this one does, by default
    ({!check_urls}), with [~trust_urls:true] to skip it, and accepts only
    files of the universe the caller expects ({!check_universe}). The
    subject token's own source ([credential_source.file], a local path,
    and [credential_source.url], an identity provider's endpoint) cannot
    be checked that way: do not load a file of [external_account] type
    from a source you do not trust. *)

val check_universe : universe_domain:string -> File.t -> (unit, error) result
(** What {!S.of_file}, the default chain and the federation providers
    check, whatever [~trust_urls]: the file's [universe_domain] (absent:
    {!default_universe_domain}; an impersonation's, its source's) is
    [universe_domain] (case aside). The universe a file names decides
    where its credentials go (the STS, IAM Credentials and API hosts); a
    file naming another universe than the caller's is
    {!Invalid_credentials}, saying how to accept it. The caller's
    universe is the [~universe_domain] argument, else
    [GOOGLE_CLOUD_UNIVERSE_DOMAIN], else [googleapis.com], as Google's
    client libraries determine the universe a client targets (and fail
    when the credentials' differs: google-api-core's
    [UniverseMismatchError]). *)

val check_urls : ?universe_domain:string -> File.t -> (unit, error) result
(** What the default chain, {!S.of_file}, {!S.external_account} and
    {!S.external_authorized_user} check unless [~trust_urls:true], after
    {!check_universe}: in [external_account] and
    [external_account_authorized_user] files (also as the source of an
    impersonation),
    - [token_url], [token_info_url] and [service_account_impersonation_url]
      are [https] URLs of STS and IAM Credentials hosts in [universe_domain]
      (UNIVERSE, default {!default_universe_domain}): [sts.UNIVERSE],
      [L.sts.UNIVERSE], [sts.L.UNIVERSE], [L-sts.UNIVERSE],
      [sts-L.p.UNIVERSE] ([L] one DNS label; the patterns
      google-auth-library-python applied from 2.7.0 to 2.16.0, which Google
      removed to support other universes), [sts.L.rep.UNIVERSE] (regional
      STS endpoints, documented since), and the same with
      [iamcredentials] but the regional one; [.mtls] may precede
      [.UNIVERSE] ([sts.mtls.UNIVERSE], [sts.L.rep.mtls.UNIVERSE],
      [iamcredentials.mtls.UNIVERSE]);
    - [credential_source.url] is an [https] URL (an identity provider's
      endpoint, anywhere), or an [http] URL of a metadata server: a
      literal address in [169.254.0.0/16] (Azure's and AWS's
      [169.254.169.254], as [gcloud iam workload-identity-pools
      create-cred-config --azure] writes), [[fd00:ec2::254]] (AWS's
      IPv6), or a loopback address or name.
    A refused file is {!Invalid_credentials} naming the field (the URL
    redacted, {!Gcloud_runtime.redact_url}). AWS sources (not implemented)
    are not checked. Sources: [dev/notes/review.md]. *)

(** {1 Where ADC looks} *)

type source =
  | Env_file of string  (** [GOOGLE_APPLICATION_CREDENTIALS]. *)
  | Well_known_file of string
      (** gcloud's [application_default_credentials.json]. *)
  | Metadata_server  (** Neither file: the metadata server, if detected. *)

val well_known_file :
  ?getenv:(string -> string option) -> ?windows:bool -> unit -> string option
(** [$CLOUDSDK_CONFIG/application_default_credentials.json], else
    [~/.config/gcloud/...] ([%APPDATA%\gcloud\...] on Windows); [None]
    without [HOME] ([APPDATA]). [getenv] defaults to [Sys.getenv_opt],
    [windows] to [Sys.win32]. *)

val adc_source :
  ?getenv:(string -> string option) ->
  ?file_exists:(string -> bool) ->
  ?windows:bool ->
  unit ->
  source
(** The source the default chain uses first: [GOOGLE_APPLICATION_CREDENTIALS]
    if set (whether or not the file exists: a missing file is an error, not
    a reason to look further), else the well-known file if it exists, else
    the metadata server. *)

val env_project : ?getenv:(string -> string option) -> unit -> string option
(** [GOOGLE_CLOUD_PROJECT], else [GCLOUD_PROJECT] (empty values ignored):
    the project the environment names, as credentials read it
    ({!S.project_id}). *)

val gcloud_project :
  ?getenv:(string -> string option) ->
  ?read_file:(string -> (string, string) result) ->
  ?windows:bool ->
  unit ->
  string option
(** [CLOUDSDK_CORE_PROJECT], else the [project] of the [[core]] section of
    gcloud's active configuration ([$CLOUDSDK_CONFIG/active_config], file
    [configurations/config_NAME]). The Python library runs
    [gcloud config get project] instead. *)

(** {1 JSON Web Tokens} *)

module Jwt : sig
  type signer = string -> (string, string) result
  (** The RS256 signature (RSASSA-PKCS1-v1_5 with SHA-256) of the bytes
      given: [Gcloud_auth_service_account.signer]. *)

  val base64url : string -> string
  (** Without padding. *)

  val base64url_decode : string -> string option
  (** With or without padding. *)

  val signing_input : header:Jsont.json -> claims:Jsont.json -> string
  (** [base64url(header).base64url(claims)]. *)

  val encode :
    signer -> header:Jsont.json -> claims:Jsont.json -> (string, string) result
  (** A signed JWT. *)

  val header : ?kid:string -> unit -> Jsont.json
  (** [{"alg":"RS256","typ":"JWT","kid":kid}]. *)

  val claims : string -> Jsont.json option
  (** The claims of a JWT, not verified. *)

  val expiry : string -> float option
  (** Its [exp] claim, not verified. *)
end

val parse_rfc3339 : string -> float option
(** [2026-12-01T16:00:00Z], with optional fractional seconds and offset, in
    seconds since the epoch. *)

val sha256 : string -> string
(** SHA-256 (FIPS 180-4) of a string: 32 raw bytes (PKCE's challenge; the
    Storage layer's signed URLs). *)

(** {1:consent User consent (installed applications)}

    The OAuth 2.0 flow of a command-line or desktop program obtaining a
    user's consent with its own OAuth client (a Desktop app client of the
    Cloud console, whose [client_secret_*.json] file {!Consent.client_of_string}
    reads), as Google documents it for desktop applications
    (developers.google.com/identity/protocols/oauth2/native-app, 2026-11-19):
    the authorization code flow with PKCE (S256) and a loopback redirect to
    [http://127.0.0.1:PORT/], the port chosen by the system (RFC 8252, 7.3
    and 8.3; custom schemes and the out-of-band copy and paste are no longer
    supported for desktop clients).

    What is pure is here: the client file, the session (its [state], PKCE
    verifier and authorization URL) and what to answer each request
    reaching the loopback listener ({!Consent.handle}). The listener and the
    randomness ([gcloud-auth-consent], natively), and the code exchange
    ({!S.exchange_code}, over a runner) do the I/O. The library never opens
    a browser: the URL goes to the caller. *)

module Consent : sig
  val authorization_endpoint : string
  (** [https://accounts.google.com/o/oauth2/v2/auth]. *)

  type client = {
    client_id : string;
    client_secret : string;
        (** Never printed by this library (an installed application's is
            not confidential, but it identifies the application). *)
    project_id : string option;
        (** The project of the OAuth client: not a quota project. *)
  }

  val client_of_string :
    ?trust_urls:bool ->
    ?universe_domain:string ->
    ?getenv:(string -> string option) ->
    string ->
    (client, error) result
  (** A Desktop app client's file ([{"installed": {...}}]), an untrusted
      input like a credential file ({{!untrusted}untrusted files}). Its
      [auth_uri] and [token_uri] are never used: the flow goes to
      {!authorization_endpoint} and {!Gcloud_auth.oauth_token_url}, where
      the refresh of the {!File.authorized_user} credentials it gives goes
      too. A file naming other URLs than Google's
      ([https://accounts.google.com/o/oauth2/auth] or [.../v2/auth];
      [https://oauth2.googleapis.com/token],
      [https://accounts.google.com/o/oauth2/token],
      [https://www.googleapis.com/oauth2/v4/token]) is refused
      ([Invalid_credentials], the URL redacted) unless [trust_urls]
      (default [false]: then they are accepted, and still not used). A
      [universe_domain] other than the caller's ([universe_domain], else
      [GOOGLE_CLOUD_UNIVERSE_DOMAIN], else [googleapis.com]) is refused as
      {!check_universe} refuses credential files; any other than
      [googleapis.com] is {!Unsupported} (user credentials, as
      {!S.authorized_user}). A web application client (["web"]) is
      {!Unsupported}. *)

  val verifier : random:(int -> string) -> string
  (** A PKCE code verifier: 32 bytes of [random] in base64url, 43
      characters of [[A-Za-z0-9_-]] (RFC 7636 4.1's recommendation, and
      Go's [oauth2.GenerateVerifier]). [random n] must give [n] bytes from
      a cryptographically secure generator
      ([Gcloud_auth_consent.random]); [Invalid_argument] if it gives
      another number of bytes. *)

  val challenge : string -> string
  (** Its S256 challenge: base64url (unpadded) of its SHA-256. *)

  type session
  (** One authorization: the client, the scopes, the listener's port, a
      [state] and a PKCE verifier (each from 32 bytes of [random]). *)

  val start :
    random:(int -> string) ->
    ?login_hint:string ->
    ?prompt:string list ->
    ?params:(string * string) list ->
    port:int ->
    scopes:string list ->
    client ->
    session
  (** A session whose redirect URI is [http://127.0.0.1:PORT/] ([port]: the
      loopback listener's). [login_hint]: the account to propose (an
      e-mail address or a [sub]; the user may still choose another:
      {!check_login_hint}); [prompt]: e.g. [["consent"]],
      [["select_account"]]; [params]: other parameters of the authorization
      URL, e.g. [include_granted_scopes] (not those {!start} sets,
      [login_hint] and [prompt] included, nor [response_mode],
      which would make the redirect a [POST], nor [client_secret]:
      [Invalid_argument]). [Invalid_argument] without scopes, for a port
      outside \[1, 65535\], or when [random] gives the same bytes twice. *)

  val url : session -> string
  (** The authorization URL, for the user's browser: [client_id],
      [redirect_uri], [response_type=code], [scope], [state],
      [code_challenge], [code_challenge_method=S256], [access_type=offline]
      (Google's pages disagree on whether installed applications get a
      refresh token without it; google-auth-oauthlib always sends it),
      then [login_hint], [prompt], [params]. Give it to the user; opening a
      browser is the caller's choice. *)

  val redirect_uri : session -> string
  val port : session -> int
  val client : session -> client
  val scopes : session -> string list
  val login_hint : session -> string option

  type code
  (** An authorization code from the redirect: no printer (it is a secret
      until exchanged). *)

  type outcome =
    | Ignored  (** Not the redirect: answered, keep listening. *)
    | Code of code  (** The redirect, with this session's [state]. *)
    | Failed of error
        (** The redirect, refused: no [state], another session's, a
            parameter given twice, no [code] ([Invalid_credentials]); an
            [error] parameter ([Refused] with {!authorization_endpoint},
            status 302, the error and its description reduced to printable
            ASCII and cut). *)

  val handle : session -> string -> outcome * string
  (** [handle session head]: what to do with a request that reached the
      listener ([head]: its request line and headers), and the response
      to send: a fixed page, nothing of the request in it. The redirect is
      a [GET] of the path [/] with [Host: 127.0.0.1:PORT]; another path, a
      [Host] of another name (a page reaching the port through DNS
      rebinding) or another method is {!Ignored}, and so is a request
      for [/] with none of [state], [code] and [error] (what a web page's
      [<img src="http://127.0.0.1:PORT/">] sends, with the right [Host]).
      The [state] is checked before anything else, in constant time. *)

  val max_request : int
  (** 8192: the most a listener reads of a request's head; beyond, it
      answers {!page_too_large}. *)

  val page_too_large : string
  (** The answer to a head larger than {!max_request} (431). *)

  type grant = {
    user : File.authorized_user;
        (** The client and the refresh token: what to save
            ({!File.authorized_user_to_string}) and load later as any
            [authorized_user] file. *)
    token : token;  (** The first access token. *)
    granted_scopes : string list;
        (** The scopes granted ([scope] of the token response): the user may
            have unticked some (granular consent). *)
    identity : identity option;
        (** Who consented: the claims of the token response's [id_token],
            which Google returns when the scopes include an identity scope
            ([openid], [email], [profile]; [email] for the address). *)
  }

  and identity = {
    sub : string;  (** The account's identifier, never reused. *)
    email : string option;  (** With the [email] scope. *)
    email_verified : bool;
    hosted_domain : string option;  (** [hd]: the Workspace domain. *)
  }
  (** The claims of the ID token received with a grant. Read, not
      verified by signature: the token comes from Google's token endpoint
      over TLS, in exchange for the code, the client secret and the PKCE
      verifier, the case where OpenID Connect Core 1.0 (3.1.3.7, item 6)
      allows TLS server validation in place of checking the signature, as
      Google's OpenID Connect page says too ("since you are communicating
      directly with Google over an intermediary-free HTTPS channel ... you
      can be confident that the token you receive really comes from
      Google"). Its issuer ([https://accounts.google.com]), audience (the
      client id) and expiry are checked; an ID token failing them, or not
      decodable, gives no identity (the grant is kept). Do not pass the ID
      token on as a proof of identity to others: they must verify it. *)

  val check_login_hint : session -> grant -> (unit, error) result
  (** Whether the account that consented is the session's [login_hint]:
      the ID token's [sub] if the hint has no [@], else its [email]
      (verified, compared without case: an alias or another address of the
      same account is refused). Ask for the scopes [openid] and [email]
      to make it possible. [Invalid_credentials] when it is not, and when
      it cannot be told (no hint, no identity, no e-mail, an e-mail not
      verified): it fails closed.

      Why: the authorization URL is visible to other users of the machine
      while the browser runs (its command line); one of them can open it,
      consent with an account of their own, and the redirect reaches this
      listener with the right [state]: the refresh token obtained would be
      theirs (PKCE does not prevent it). With a [login_hint], this check
      refuses such a grant. *)
end

(** {1 Providers, over an I/O library} *)

(** What a runner provides. *)
module type IO = sig
  include Openapi_runner.IO

  val protect : 'a t -> 'a t
  (** A waiter on a shared computation whose cancellation does not cancel
      the computation ([Lwt.protected]; the identity elsewhere). *)

  type mutex

  val mutex : unit -> mutex

  val with_lock : mutex -> (unit -> 'a t) -> 'a t
  (** Serialise refreshes where concurrent callers cannot share a promise
      (Eio: [Eio.Mutex]). The identity for promise-based libraries, whose
      callers share the refresh in flight. *)
end

module type S = sig
  type 'a io

  (** {2 HTTP} *)

  type http = {
    send :
      ?timeout:float ->
      ?attempts:int ->
      Openapi_runner.http_request ->
      (Gcloud_runtime.raw, string) result io;
        (** Perform a request (default: the runner's timeout, 3 attempts on
            408, 429 and 5xx, as an idempotent request whatever its
            method), returning any response, or [Error] when there
            is none. Header names are in lowercase in 2xx responses; error
            responses have none. *)
    now : unit -> float;  (** Seconds since the epoch. *)
  }
  (** How providers reach token endpoints: the runners build one
      ([Gcloud_lwt.http], ...). Never through a client's base URL. *)

  val make_http :
    now:(unit -> float) ->
    run:
      (timeout:float option ->
      retry:Openapi_runner.Retry.t ->
      Gcloud_runtime.raw Gcloud_runtime.op ->
      (Gcloud_runtime.raw, Openapi_runner.error) result io) ->
    http
  (** An {!type-http} from a runner's [run] of a raw operation. *)

  (** {2 Credentials} *)

  type provider = unit -> (token, error) result io
  (** Fetches a new token each time. *)

  type credentials
  (** A provider, cached, with what goes with it: quota project, project id,
      universe domain. *)

  val credentials :
    ?margin:float ->
    ?cooldown:float ->
    ?quota_project:string ->
    ?project_id:(unit -> string option io) ->
    ?universe_domain:string ->
    now:(unit -> float) ->
    describe:string ->
    provider ->
    credentials
  (** Cache [provider]'s token: renewed [margin] (default {!Gcloud_auth.refresh_margin})
      seconds before its expiry, with a single refresh in flight, whose
      result (a failure too) goes to every caller waiting for it. If a
      refresh fails while the token has not expired (and was not
      invalidated meanwhile), the token is kept, and no refresh is tried
      for [cooldown] (default 15) seconds; likewise when a refresh brings a
      token already within the margin. A token already expired when it
      arrives is an error ([Invalid_credentials]); so is a token response
      with a malformed [expires_in] (not a finite number of seconds, at
      least 0, or a string of digits). [project_id] is called until it
      gives a project (default: none). [describe] says where the credentials come from,
      for messages. *)

  val static : ?quota_project:string -> string -> credentials
  (** A fixed access token, never renewed (e.g. from
      [gcloud auth print-access-token]). *)

  val token : credentials -> (token, error) result io
  (** The current token, renewed if needed. *)

  val invalidate : credentials -> token -> unit
  (** This token was refused (HTTP 401): if it is still the current one, the
      next {!val-token} fetches a new one. *)

  val headers : credentials -> token -> (string * string) list
  (** [Authorization: Bearer], and [x-goog-user-project] if a quota project
      is known. *)

  val credentials_provider :
    credentials ->
    ?rejected:(string * string) list ->
    unit ->
    (string * string) list io
  (** The credentials as a runner client's credentials provider (the
      [credentials] of [Openapi_lwt]'s, [Openapi_eio]'s and
      [Openapi_async]'s [Client.make], which the runners ask before each
      attempt of a request): their {!headers}, with the current
      {!val-token}. With [rejected], the headers sent with a request
      refused with 401: their token is {!invalidate}d first, if it is
      still the current one, so that requests refused with the same token
      renew it once, and a request refused with a token renewed since gets
      the new one. Fails with [Gcloud_runtime.Error (Auth e)] without a
      token. *)

  val fixed_headers : credentials -> (string * string) list option
  (** The {!headers} of {!static} credentials, never renewed (a client
      sends them without a provider, so that a 401 is final); [None] for
      others. *)

  val with_quota_project : string option -> credentials -> credentials
  val quota_project : credentials -> string option
  val project_id : credentials -> string option io
  val universe_domain : credentials -> string
  val describe : credentials -> string

  val authorize :
    credentials ->
    ((string * string) list -> ('a, Openapi_runner.error) result io) ->
    ('a, Gcloud_runtime.error) result io
  (** [authorize c send]: [send] with the credentials' {!headers}. If it is
      refused with 401, the token is {!invalidate}d and [send] is tried once
      more with a new one ({!static} credentials: not retried). For a
      request sent without a runner's client; the runners' clients use
      {!credentials_provider}, per attempt. *)

  (** {2 Sources} *)

  val authorized_user :
    http -> ?scopes:string list -> File.authorized_user -> provider
  (** User credentials: a refresh-token grant at {!Gcloud_auth.oauth_token_url}. No
      [scope] is sent unless [scopes] is given (the grant keeps the scopes
      of the login). A rotated refresh token is used from then on. Fails
      outside the default universe, as the Python library does. *)

  val authorized_user_id_token : http -> File.authorized_user -> provider
  (** The ID token of user credentials: the [id_token] of the refresh-token
      grant's answer, present when the login included the [openid] scope
      (gcloud's does). Its audience is the OAuth client id; its expiry, its
      [exp] claim. (The Python library's [Credentials.id_token].) *)

  val exchange_code :
    http -> Consent.session -> Consent.code -> (Consent.grant, error) result io
  (** The authorization code of a consent ({!Gcloud_auth.Consent.handle}) exchanged for
      tokens at {!Gcloud_auth.oauth_token_url} ([grant_type=
      authorization_code], with the client id and secret, the redirect URI
      and the PKCE verifier). A response without [refresh_token] is an
      error ([Unreachable], naming what is missing, not the body). Its
      [id_token], if any, gives the grant's {!Gcloud_auth.Consent.type-identity}. *)

  val of_grant :
    http ->
    ?quota_project:string ->
    ?describe:string ->
    Consent.grant ->
    credentials
  (** Credentials from a consent: its access token first (unless it has
      expired by then), then the refresh grant of {!authorized_user}
      (renewed as any credentials). *)

  val external_authorized_user :
    http ->
    ?trust_urls:bool ->
    ?universe_domain:string ->
    File.external_authorized_user ->
    provider
  (** Workforce identity federation users
      ([gcloud auth application-default login] with a login configuration):
      a refresh-token grant at the file's [token_url] (STS), with the client
      id and secret by HTTP basic authentication. [expires_in] is required
      in the answer. A rotated refresh token is used from then on. The
      file's universe is checked first ({!Gcloud_auth.check_universe}:
      [universe_domain], default {!Gcloud_auth.default_universe_domain}),
      then its URLs ({!Gcloud_auth.check_urls}) unless [trust_urls]
      (default [false]). *)

  val service_account :
    http ->
    signer:Jwt.signer ->
    ?scopes:string list ->
    ?subject:string ->
    File.service_account ->
    provider
  (** A JWT signed with the key (claims [iss], [scope], [aud] =
      {!Gcloud_auth.oauth_token_url}, [iat], [exp] one hour later), exchanged at the
      file's [token_uri] ([urn:ietf:params:oauth:grant-type:jwt-bearer]).
      [scopes] defaults to {!Gcloud_auth.cloud_platform_scope}. [subject]:
      domain-wide delegation, the Google Workspace user the token acts as
      (the JWT's [sub] claim, as google-auth's [with_subject]); the
      service account's client id must be allowed these scopes in the
      domain's Admin console. With [subject], [scopes] is required
      (delegating [cloud-platform] is almost never what is allowed, and
      Google's answer, [unauthorized_client], does not say why); without
      it, or with an empty [subject]: [Invalid_argument]. *)

  val self_signed_jwt :
    now:(unit -> float) ->
    signer:Jwt.signer ->
    ?lifetime:float ->
    [ `Audience of string | `Scopes of string list ] ->
    File.service_account ->
    provider
  (** A JWT signed with the key, used directly as the access token (claims
      [iss] = [sub] = [client_email], [aud] (e.g.
      [https://storage.googleapis.com/]) or [scope], [iat], [exp]): no token
      endpoint. [lifetime] defaults to (and should not exceed) 3600 s. *)

  (** The metadata server of Compute Engine, GKE, Cloud Run, Cloud
      Functions. *)
  module Metadata : sig
    val host : ?getenv:(string -> string option) -> unit -> string
    (** [GCE_METADATA_HOST], else [GCE_METADATA_ROOT], else
        [metadata.google.internal]. *)

    val detect :
      http ->
      ?getenv:(string -> string option) ->
      ?read_file:(string -> (string, string) result) ->
      unit ->
      bool io
    (** Whether we run on Google Cloud, with the Python library's answer
        but faster off Google Cloud: [false] if [NO_GCE_CHECK=true]; [true]
        if, on Linux, the DMI product name starts with [Google] (no
        request); else whether [GET http://GCE_METADATA_IP] (default
        [169.254.169.254]) is answered with 200 and
        [Metadata-Flavor: Google], within [GCE_METADATA_TIMEOUT] seconds, in
        [GCE_METADATA_DETECT_RETRIES] attempts. These default to 3 and 3
        (the Python library's) where Cloud Run, Cloud Functions or App
        Engine variables are set ([K_SERVICE], [CLOUD_RUN_JOB],
        [FUNCTION_TARGET], [GAE_SERVICE]), else to 1 s and 1 attempt. *)

    val get :
      http ->
      ?getenv:(string -> string option) ->
      ?query:(string * string) list ->
      string ->
      (string, error) result io
    (** [get http path]: [computeMetadata/v1/PATH] (with
        [Metadata-Flavor: Google], which the answer must carry too). *)

    val token :
      http ->
      ?getenv:(string -> string option) ->
      ?scopes:string list ->
      ?account:string ->
      unit ->
      provider
    (** [instance/service-accounts/ACCOUNT/token] ([account] defaults to
        [default]). [scopes] are sent only if given: the instance's are
        used otherwise. *)

    val id_token :
      http ->
      ?getenv:(string -> string option) ->
      ?account:string ->
      ?full:bool ->
      ?licenses:bool ->
      audience:string ->
      unit ->
      provider
    (** An ID token for [audience] ([.../identity?audience=]); [full] adds
        [format=full], [licenses] (with [full]) [licenses=TRUE]. Its expiry
        is its [exp] claim. *)

    val project_id :
      http ->
      ?getenv:(string -> string option) ->
      unit ->
      (string, error) result io
    (** [project/project-id]. *)

    val email :
      http ->
      ?getenv:(string -> string option) ->
      ?account:string ->
      unit ->
      (string, error) result io
    (** [instance/service-accounts/ACCOUNT/email]. *)

    val universe_domain :
      http ->
      ?getenv:(string -> string option) ->
      unit ->
      (string, error) result io
    (** [universe/universe-domain]; {!Gcloud_auth.default_universe_domain} if absent
        (404) or empty. *)
  end

  val impersonated :
    http ->
    source:credentials ->
    ?delegates:string list ->
    ?lifetime:int ->
    ?scopes:string list ->
    ?universe_domain:string ->
    ?subject:string ->
    string ->
    provider
  (** [impersonated http ~source email]: an access token of service account
      [email] from IAM Credentials' [generateAccessToken], called with
      [source]'s token. [delegates]: the chain of service accounts
      ([projects/-/serviceAccounts/EMAIL]); [lifetime] in seconds (default
      3600; at most 3600 unless an organisation policy allows 12 h);
      [scopes] defaults to {!Gcloud_auth.cloud_platform_scope}. If IAM
      Credentials refuses [source]'s token (401), it is renewed and the
      call made once more.

      [subject]: domain-wide delegation without a key, as google-auth's
      impersonated credentials with a subject do and as Google's "Best
      practices for managing service account keys" describe: the grant's
      claims ([iss] = [email], [scope], [sub] = [subject], [aud] =
      {!Gcloud_auth.oauth_token_url}, [exp] one hour after [iat]: the token
      endpoint's limit, whatever [lifetime]) signed by IAM Credentials'
      [signJwt] (the caller needs [iam.serviceAccounts.signJwt] on the
      account: [roles/iam.serviceAccountTokenCreator]; for the attached
      service account of a VM or Cloud Run, on itself), then exchanged at
      {!Gcloud_auth.oauth_token_url} ([jwt-bearer]). Only in
      [googleapis.com] ({!Gcloud_auth.Unsupported} elsewhere, as by
      google-auth and Go's impersonate). With [subject], [scopes] is
      required, as for {!service_account} ([Invalid_argument] without it,
      or with an empty [subject]). *)

  val impersonated_id_token :
    http ->
    source:credentials ->
    ?delegates:string list ->
    ?include_email:bool ->
    ?universe_domain:string ->
    audience:string ->
    string ->
    provider
  (** An ID token of service account [email] for [audience], from
      [generateIdToken] (e.g. for Cloud Run or IAP). *)

  val sts_exchange :
    http ->
    ?url:string ->
    ?client:string * string ->
    ?options:string ->
    audience:string ->
    subject_token_type:string ->
    scopes:string list ->
    string ->
    (token, error) result io
  (** RFC 8693 token exchange at STS ([url] default
      [https://sts.googleapis.com/v1/token]) of a subject token. [client]:
      an OAuth client id and secret, sent with HTTP basic authentication;
      [options]: the JSON of STS's [options] (sent percent-encoded, then
      form-encoded, as the Python and Go libraries do). [expires_in] is
      required in the answer. *)

  val external_account :
    http ->
    ?trust_urls:bool ->
    ?universe_domain:string ->
    ?read_file:(string -> (string, string) result) ->
    ?scopes:string list ->
    File.external_account ->
    provider
  (** Workload identity federation: the subject token (file or URL source),
      exchanged at STS, then, with [service_account_impersonation_url],
      exchanged for the service account's token. Executable and AWS sources
      fail with {!Gcloud_auth.Unsupported}. The file's universe is checked
      first ({!Gcloud_auth.check_universe}: [universe_domain], default
      {!Gcloud_auth.default_universe_domain}), then its URLs
      ({!Gcloud_auth.check_urls}) unless [trust_urls] (default [false]):
      see {{!Gcloud_auth.untrusted}untrusted files} for what is left to
      the caller. *)

  (** {2 The default chain} *)

  val of_file :
    http ->
    ?trust_urls:bool ->
    ?universe_domain:string ->
    ?getenv:(string -> string option) ->
    ?read_file:(string -> (string, string) result) ->
    ?signer_of_pem:(string -> (Jwt.signer, string) result) ->
    ?scopes:string list ->
    ?quota_project:string ->
    ?describe:string ->
    ?subject:string ->
    File.t ->
    (credentials, error) result
  (** Credentials from a credential file's contents. Service-account keys
      need [signer_of_pem] ([Gcloud_auth_service_account.signer]); in
      another universe than {!Gcloud_auth.default_universe_domain}, they use a
      self-signed JWT with scopes. The quota project is [quota_project],
      else [GOOGLE_CLOUD_QUOTA_PROJECT], else the file's. The project id is
      [GOOGLE_CLOUD_PROJECT] (or [GCLOUD_PROJECT]), else the key's
      [project_id]. A file of another universe than [universe_domain]
      (default: [GOOGLE_CLOUD_UNIVERSE_DOMAIN], else
      {!Gcloud_auth.default_universe_domain}) is refused
      ({!Gcloud_auth.check_universe}), and federation files unless their
      URLs pass {!Gcloud_auth.check_urls} or [trust_urls] (default
      [false]): see {{!Gcloud_auth.untrusted}untrusted files}. [subject]
      (domain-wide delegation): for a [service_account] key, the JWT's
      [sub] ({!service_account}; {!Gcloud_auth.Unsupported} outside
      [googleapis.com], where keys use self-signed JWTs, as google-auth
      refuses it); for an [impersonated_service_account] file,
      {!impersonated}'s [subject]; {!Gcloud_auth.Unsupported} for the other
      types. With [subject], [scopes] must be given and not empty, and
      [subject] not empty ({!Gcloud_auth.Invalid_credentials} otherwise,
      before any request).

      [scopes] (default {!Gcloud_auth.cloud_platform_scope}) and an
      [impersonated_service_account] file's own [scopes]: the caller's
      when given (not empty), else the file's, as google-auth's
      [load_credentials_from_file] (2.62.0: [scopes or info.get("scopes")]);
      {!default} prefers the file's. *)

  val default :
    http ->
    ?trust_urls:bool ->
    ?universe_domain:string ->
    ?getenv:(string -> string option) ->
    ?read_file:(string -> (string, string) result) ->
    ?file_exists:(string -> bool) ->
    ?windows:bool ->
    ?signer_of_pem:(string -> (Jwt.signer, string) result) ->
    ?scopes:string list ->
    ?quota_project:string ->
    ?subject:string ->
    unit ->
    (credentials, error) result io
  (** Application default credentials: the file of
      [GOOGLE_APPLICATION_CREDENTIALS], else gcloud's well-known file, else
      the metadata server if {!Metadata.detect}ed; {!Gcloud_auth.No_credentials}
      otherwise. [scopes] (default {!Gcloud_auth.cloud_platform_scope}) apply to
      service accounts, impersonation and federation; user credentials keep
      their login's, the metadata server its instance's. For the well-known
      file (also when [GOOGLE_APPLICATION_CREDENTIALS] names it), the
      project id falls back to gcloud's configuration
      ({!Gcloud_auth.gcloud_project}); for the metadata server, to
      [project/project-id].
      [read_file] defaults to reading with the standard library,
      [file_exists] to [Sys.file_exists]. [trust_urls] and
      [universe_domain] and [subject] as in {!of_file} (the metadata
      server's credentials take no [subject]: {!Gcloud_auth.Unsupported};
      impersonate the attached service account instead, {!impersonated}).
      An [impersonated_service_account] file's own [scopes], when it has
      some, come before [scopes], as in google-auth's [default()] (2.62.0:
      [with_scopes_if_required] scopes only credentials that have none);
      with [subject], [scopes] (required) are used. *)
end

module Make (Io : IO) : S with type 'a io = 'a Io.t
