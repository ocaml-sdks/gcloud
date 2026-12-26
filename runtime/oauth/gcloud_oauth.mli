(** Google's OAuth 2.0 for a user's consent: Google's endpoints and checks
    for [openapi-oauth2], which does the flows with any runner.

    A command-line or desktop program obtains a user's consent with its
    own OAuth client, a Desktop app client of the Cloud console, whose
    [client_secret_*.json] file {!client_of_string} reads. Google documents
    the flow for desktop applications
    (developers.google.com/identity/protocols/oauth2/native-app): the
    authorization code flow with PKCE (S256) and a
    loopback redirect to [http://127.0.0.1:PORT/], on a port that the
    system chooses (RFC 8252, 7.3 and 8.3); Google does not support custom
    schemes or the out-of-band copy and paste for desktop clients.

    [Openapi_oauth2_loopback.authorize] (package [openapi-oauth2-loopback],
    native) listens on [127.0.0.1] and waits for the redirect; a runner's
    [Oauth.exchange] ([Gcloud_lwt.Oauth], [Gcloud_eio.Oauth],
    [Gcloud_async.Oauth]) exchanges the code; {!grant} makes the result
    user credentials, which [Auth.of_grant] uses and
    [Gcloud_auth_consent.save] saves:

    {[
      let login ~client_json ~login_hint ~scope =
        match Gcloud_oauth.client_of_string client_json with
        | Error e -> Lwt.return (Error e)
        | Ok app -> (
            let* r =
              Lwt_preemptive.detach
                (fun () ->
                  Openapi_oauth2_loopback.authorize ~show:print_endline
                    ~scope
                    ~params:(Gcloud_oauth.params ~login_hint ())
                    (Gcloud_oauth.oauth_client app))
                ()
            in
            match r with
            | Error e -> Lwt.return (Error (Gcloud_oauth.error e))
            | Ok (session, code) ->
                let http = Gcloud_lwt.http () in
                let* token = Gcloud_lwt.Oauth.exchange http session code in
                Lwt.return
                  (match token with
                  | Error e -> Error (Gcloud_oauth.error e)
                  | Ok token -> Gcloud_oauth.grant app token))
    ]}

    This library has no C code and does no I/O: programs compiled to
    JavaScript use it as it is. *)

(** {1 Endpoints} *)

val authorization_endpoint : string
(** [https://accounts.google.com/o/oauth2/v2/auth]. *)

val token_endpoint : string
(** [https://oauth2.googleapis.com/token]: {!Gcloud_auth.oauth_token_url},
    where the refresh of the credentials goes too. *)

val device_authorization_endpoint : string
(** [https://oauth2.googleapis.com/device/code]. Google's device flow takes
    clients of type "TVs and Limited Input devices", whose files
    {!client_of_string} does not read. *)

val revocation_endpoint : string
(** [https://oauth2.googleapis.com/revoke], where [Oauth.revoke]
    ([Openapi_oauth2.S.revoke]: [Gcloud_lwt.Oauth.revoke]...) revokes a
    token: its refresh token, which ends the grant and the access tokens
    that it gave, or else its access token. Google refuses a token that it
    no longer knows with [invalid_token]: either way, the token no longer
    works. *)

(** {1 Clients} *)

type client
(** A Desktop app client: its [openapi-oauth2] client ({!oauth_client}),
    its project, and the clock of its flows. No function of this library
    prints the secret (an installed application's is not confidential,
    but it identifies the application). *)

val client_of_string :
  ?trust_urls:bool ->
  ?universe_domain:string ->
  ?getenv:(string -> string option) ->
  ?now:(unit -> float) ->
  string ->
  (client, Gcloud_auth.error) result
(** A Desktop app client's file ([{"installed": {...}}]), an untrusted
    input like a credential file
    ({{!Gcloud_auth.untrusted}untrusted files}). Its [auth_uri] and
    [token_uri] are never used: the flow goes to {!authorization_endpoint}
    and {!token_endpoint}. A file naming other URLs than Google's
    ([https://accounts.google.com/o/oauth2/auth] or [.../v2/auth];
    [https://oauth2.googleapis.com/token],
    [https://accounts.google.com/o/oauth2/token],
    [https://www.googleapis.com/oauth2/v4/token]) is refused
    ([Invalid_credentials], the URL redacted) unless [trust_urls] (default
    [false]: then they are accepted, and still not used). A
    [universe_domain] other than the caller's ([universe_domain], else
    [GOOGLE_CLOUD_UNIVERSE_DOMAIN], else [googleapis.com]) is refused as
    {!Gcloud_auth.check_universe} refuses credential files; any other than
    [googleapis.com] is [Unsupported] (user credentials, as
    [Auth.authorized_user]). A web application client (["web"]) is
    [Unsupported].

    [now] is the clock of the client's flows, in seconds since the epoch,
    by default the system's: [openapi-oauth2]'s requests compute the
    expiry of tokens from it ([Openapi_oauth2.client ?now]), and {!grant}
    checks the ID token's expiry against it. A test gives a clock that
    it moves itself. *)

val oauth_client : client -> Openapi_oauth2.client
(** The client for [openapi-oauth2]'s flows, with Google's endpoints
    ({!authorization_endpoint}, {!token_endpoint},
    {!device_authorization_endpoint}, {!revocation_endpoint}), the client
    secret
    ([Openapi_oauth2.client_secret]) and the clock of
    {!client_of_string}. *)

val client_id : client -> string

val project_id : client -> string option
(** The project of the OAuth client, if its file names one: not a quota
    project. *)

(** {1 The authorization URL} *)

val params :
  ?login_hint:string -> ?prompt:string list -> unit -> (string * string) list
(** The parameters of Google's authorization URL that [openapi-oauth2]
    does not set, for [Openapi_oauth2.start]'s and
    [Openapi_oauth2_loopback.authorize]'s [~params]: [access_type=offline]
    always (Google's pages disagree on whether installed applications get
    a refresh token without it; google-auth-oauthlib always sends it),
    then [login_hint], the account to propose (an e-mail address or a
    [sub]; the user may still choose another: {!check_login_hint}), and
    [prompt], such as [["consent"]] or [["select_account"]]. Other
    parameters, such as [include_granted_scopes], can follow; one of
    these given again makes [start] raise [Invalid_argument], as does a
    scope that is empty or has a space. Without [~scope],
    the URL has no scope, and Google refuses the authorization. *)

(** {1 The grant} *)

val grant :
  client ->
  Openapi_oauth2.token ->
  (Gcloud_auth.Consent.grant, Gcloud_auth.error) result
(** [grant client token] is the user credentials of the token that the
    code exchange gave ([Oauth.exchange]): the client and the refresh
    token ({!Gcloud_auth.Consent.grant}'s [user]), the first access
    token, the scopes granted (the token response's [scope], else the
    redirect's), and who consented, from the token's ID token
    ({!Gcloud_auth.Consent.type-identity}: its claims read and checked by
    [Openapi_oauth2.Id_token]: Google's issuer, the client id in the
    audience, and as [azp] when the token has one (as it must when the
    audience has several), a numeric
    expiry checked against the client's clock, {!client_of_string}'s
    [now]; none when any check fails or [sub] is empty). A token
    without a refresh token is an error ([Unreachable], naming what is
    missing): [params ~prompt:["consent"]] asks the user again, which gives
    one. *)

val check_login_hint :
  login_hint:string ->
  Gcloud_auth.Consent.grant ->
  (unit, Gcloud_auth.error) result
(** Whether the account that consented is [login_hint] (the one given to
    {!params}): the ID token's [sub] if the hint has no [@], else its
    [email] (verified, compared without case: an alias or another address
    of the same account is refused). Ask for the scopes [openid] and
    [email] to make it possible. [Invalid_credentials] when it is not, and
    when it cannot be told (no identity, no e-mail, an e-mail not
    verified): it fails closed.

    Why: the authorization URL is visible to other users of the machine
    while the browser runs (its command line); one of them can open it,
    consent with an account of their own, and the redirect reaches this
    program's listener with the right [state]: the refresh token obtained
    would be theirs (PKCE does not prevent it). With a [login_hint], this
    check refuses such a grant. *)

(** {1 Errors} *)

val error : Openapi_oauth2.error -> Gcloud_auth.error
(** An error of the flow as gcloud's:

    - the server's refusal ([Refused]) is [Refused], with the endpoint and
      the HTTP status; a redirect's ([error=access_denied]) is [Refused]
      with {!authorization_endpoint} and status 302;
    - a failed request ([Failed]) is [Refused] with its status, or
      [Unreachable] without one or with a success that does not decode,
      at its endpoint: the response's body is not in the message;
    - an answer that the flow does not accept ([Invalid]: a redirect
      with the session's [state] but without a [code], a token response
      without a token) is [Invalid_credentials];
    - a flow stopped before the answer ([Stopped]: the listener's deadline,
      or the listener closed) is [No_credentials]. *)

(** {1 Token requests through gcloud's client}

    The runner of [Openapi_oauth2.Make] whose client is a runner's
    {!Gcloud_auth.S.type-http} ([Gcloud_lwt.http ()]...): its requests go
    through that client, without credentials, with its log, timeouts and
    retries. A request whose operation is not idempotent (the code
    exchange, the device flow's requests, [refresh] without [~retry:true]:
    a code works once) is sent again only when it was not sent
    ({!Openapi_runner.constructor-Not_sent}), never after a response or a
    transport error; an idempotent one is retried as {!Gcloud_auth.S.type-http}'s
    [send] does. When no response comes, the operation fails with the
    client's error: a client that cannot send
    ({!Openapi_runner.constructor-Unsendable}, such as a closed one) ends
    the device flow's polling at once. The runners' [Oauth]
    ([Gcloud_lwt.Oauth], [Gcloud_eio.Oauth], [Gcloud_async.Oauth]) are
    [Openapi_oauth2.Make] applied to this functor's result.

    Its [with_] gives the client with another timeout per attempt, other
    headers (replacing those of the same names), or the attempts of a
    retry policy ([max_retries + 1]). It raises [Invalid_argument] with [base_url] or
    [follow_redirects]: a token request goes to its operation's URL, and
    follows redirects as the client does. *)
module Token_runner
    (Io : Gcloud_auth.IO)
    (Auth : Gcloud_auth.S with type 'a io = 'a Io.t) :
  Openapi_runner.RUNNER with type 'a Io.t = 'a Io.t and type client = Auth.http
