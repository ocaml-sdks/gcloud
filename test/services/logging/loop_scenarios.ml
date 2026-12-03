(* Gcloud_logging_logs.reporter over a writer, Logs at Debug: the writer's
   own requests must not feed it (review 2, finding 1). Four ways they
   could: the transport's debug messages (Eio's IO logged every line); a
   client's log function forwarding its events to Logs; an on_error
   logging each failed write; an on_error logging the entries dropped
   after close (synchronously, through add). Each scenario logs one
   message: one request is expected, with no token in its entries.

   Bounded whatever the writer does (a loop must fail fast and cheaply):
   a fake of its own per scenario, which the test watches for at most
   1.5 s and stops watching after 5 requests; entries cut to 100 bytes
   before the writer sees them (a request's text logged inside the next
   request grows at each round otherwise); a writer of 4 KiB that drops;
   on_error logging at most 10 times. The program exits with 1 if a
   scenario went past what is expected. *)

module L = Gcloud_logging
module LL = Gcloud_logging_logs

let token = "ya29.LOOP-CHECK-TOKEN"
let max_requests = 5
let deadline = 1.5

let config =
  {
    L.Batch.default with
    delay = 0.05;
    max_bytes = 4096;
    max_buffered_bytes = 4096;
  }

let cut (e : L.Entry.t) =
  match e.payload with
  | Text s when String.length s > 100 ->
      { e with payload = Text (String.sub s 0 100) }
  | _ -> e

module type RUNNER = sig
  type 'a io
  type client
  type switch

  val name : string

  val all_sources : bool
  (** The reporter keeps every source (no transport filter), so that only
      the writer's own mark stands between its requests and itself. *)

  val client :
    ?log:(Gcloud_runtime.Log.event -> unit) -> base_url:string -> unit -> client

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val sleep : float -> unit io

  module Lg :
    L.S
      with type 'a io = 'a io
       and type client = client
       and type switch = switch

  val with_switch : (switch -> 'a io) -> 'a io
end

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind
  let failed = ref false

  let contains s sub =
    let n = String.length sub in
    let rec go i =
      i + n <= String.length s && (String.sub s i n = sub || go (i + 1))
    in
    go 0

  let scenario ~what ?(log = false) ?(fail = false) ?(after_close = false) () =
    let server = Fake_api.start () in
    Fake_api.set_handler server (fun _ ->
        if fail then
          Fake_api.json ~status:403
            {|{"error":{"code":403,"message":"denied","status":"PERMISSION_DENIED"}}|}
        else Fake_api.json "{}");
    let count () = List.length (Fake_api.requests server) in
    let log =
      if log then
        Some (fun ev -> Logs.debug (fun m -> m "%a" Gcloud_runtime.Log.pp ev))
      else None
    in
    let c = R.client ?log ~base_url:(Fake_api.base_url server) () in
    let errors = ref 0 in
    let on_error f =
      incr errors;
      if !errors <= 10 then Logs.warn (fun m -> m "logging: %a" L.pp_failure f)
    in
    let* () =
      R.with_switch (fun sw ->
          let w =
            R.Lg.writer ~config ~overflow:Drop ~on_error (R.Lg.v ~project:"p" c)
              sw
          in
          let filter = if R.all_sources then Some (fun _ _ -> true) else None in
          Logs.set_reporter (LL.reporter ?filter (fun e -> R.Lg.add w (cut e)));
          Logs.set_level (Some Logs.Debug);
          Logs.info (fun m -> m "started");
          let rec watch t =
            if count () > max_requests || t >= deadline then R.return ()
            else
              let* () = R.sleep 0.05 in
              watch (t +. 0.05)
          in
          let* () = watch 0. in
          let* () =
            if after_close && count () <= max_requests then (
              let* () = R.Lg.close w in
              Logs.warn (fun m -> m "after close");
              R.return ())
            else R.return ()
          in
          Logs.set_level None;
          Logs.set_reporter Logs.nop_reporter;
          R.Lg.close w)
    in
    let reqs = Fake_api.requests server in
    Fake_api.stop server;
    let n = List.length reqs in
    let tokens =
      List.length
        (List.filter (fun (r : Fake_api.request) -> contains r.body token) reqs)
    in
    let expected_errors = if fail || after_close then 1 else 0 in
    let ok = n = 1 && tokens = 0 && !errors = expected_errors in
    if not ok then failed := true;
    Printf.printf
      "%s, %s: %s requests (%d with the token in their entries), on_error \
       called %d times%s\n\
       %!"
      R.name what
      (if n > max_requests then Printf.sprintf "more than %d" max_requests
       else string_of_int n)
      tokens !errors
      (if ok then "" else " (FAILED)");
    R.return ()

  let main () =
    let* () = scenario ~what:"Logs at Debug" () in
    let* () =
      scenario ~what:"a client's log function forwarded to Logs" ~log:true ()
    in
    let* () = scenario ~what:"on_error logging failed writes" ~fail:true () in
    let* () =
      scenario ~what:"on_error logging after close" ~after_close:true ()
    in
    if !failed then exit 1;
    R.return ()
end
