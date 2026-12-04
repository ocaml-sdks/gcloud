(** What the service layers with transactions need from a runner, and the
    transaction retry loop they share ([Gcloud_firestore],
    [Gcloud_datastore]). The runners are [Gcloud_services_runner_lwt],
    [Gcloud_services_runner_eio] and [Gcloud_services_runner_async]. *)

(** A runner ([Gcloud_lwt.Runner] and the like), the client's default
    project, and a way to clean up after a failure whatever it is,
    cancellation included. *)
module type RUNNER = sig
  include Gcloud_runtime.RUNNER

  val default_project : client -> string option io

  val on_failure : (unit -> 'a io) -> (exn -> unit io) -> 'a io
  (** [on_failure f cleanup]: [f ()]; if it fails (or, with Eio, is
      cancelled; with Lwt, its promise is cancelled), [cleanup e] runs
      (protected from the cancellation, its own failure ignored) before the
      failure goes on. *)
end

val default_backoff : Gcloud_runtime.Operation.backoff
(** 1 s, times 2 each attempt, at most 30 s (the default [gax.Backoff] of
    Go's Firestore client: [gax-go/v2/call_option.go]). *)

val delay : Gcloud_runtime.Operation.backoff -> int -> float
(** [delay backoff n]: the wait after the [n]th attempt (from 1), random
    between 0 and [min max_delay (initial * multiplier ^ (n - 1))] ("full
    jitter", as gax-go). *)

(** Transactions run again after a conflict. *)
module Transaction (R : RUNNER) : sig
  val attempt :
    begin_:(unit -> 'id R.io) ->
    began:('id -> unit) ->
    rollback:('id -> unit R.io) ->
    ('id -> 'a R.io) ->
    'a R.io
  (** [attempt ~begin_ ~began ~rollback body]: begins a transaction, tells
      [began] its id, runs [body id] (its function, then its commit); after
      any failure of [body], cancellation included, [rollback id] (its
      failure ignored) then the failure. *)

  val run :
    name:string ->
    max_attempts:int ->
    backoff:Gcloud_runtime.Operation.backoff ->
    retry:(exn -> bool) ->
    R.client ->
    (previous:'id option -> began:('id -> unit) -> 'a R.io) ->
    'a R.io
  (** [run ~name ~max_attempts ~backoff ~retry client f]: [f ~previous
      ~began], again after a failure [retry] accepts, at most
      [max_attempts] times in all, after {!delay}; [previous] is the id of
      the last transaction begun (which [f] tells [began]), for the next to
      name it. After the last attempt, its failure. Fails with
      [Invalid_argument] ([name] in its message) if [max_attempts < 1]. *)
end
