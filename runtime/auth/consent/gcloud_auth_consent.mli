(** A user's consent, natively: the [authorized_user] file that it gives,
    and the browser.

    The flow is [openapi-oauth2]'s, with Google's endpoints from
    [Gcloud_oauth] ([gcloud.oauth]): [Openapi_oauth2_loopback.authorize]
    receives the redirect on [127.0.0.1], a runner's [Oauth.exchange]
    exchanges the code, and [Gcloud_oauth.grant] makes the result user
    credentials. This library saves them in the format of
    [gcloud auth application-default login], which Google's libraries and
    tools read too, and opens Google's authorization page. *)

(** {1 The credentials} *)

val save : string -> Gcloud_auth.File.authorized_user -> (unit, string) result
(** Write an [authorized_user] file
    ({!Gcloud_auth.File.authorized_user_to_string}) readable and writable
    by its owner only (mode 0600), with
    [Openapi_oauth2_loopback.save_string]: a new file created exclusively
    in the same directory (not following links), then renamed over
    [path], so that an existing file of another mode is replaced, never
    rewritten in place. Errors name the path, not the contents. *)

val load : string -> (Gcloud_auth.File.authorized_user, string) result
(** Read an [authorized_user] file (e.g. one {!save}d), with
    [Openapi_oauth2_loopback.load_string]: a regular file of 64 KiB at
    most (a directory, a FIFO, a device are refused, without waiting for
    a FIFO's writer). Other types are errors; every failure is an [Error]
    naming the path, never an exception. [Gcloud_auth.File.of_string] and
    the runners' [Auth.of_file] take any type. *)

(** {1 Browsers} *)

val open_browser : string -> (unit, string) result
(** [Openapi_oauth2_loopback.open_browser] for Google's authorization
    page only ([~allowed:[Gcloud_oauth.authorization_endpoint]]): a URL
    that is not {!Gcloud_oauth.authorization_endpoint} once its query and
    fragment are removed is refused, without running a command. Call it
    from [authorize]'s [~show]. *)
