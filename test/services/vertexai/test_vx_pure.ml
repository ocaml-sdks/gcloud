(* Gcloud_vertexai's streams over a scripted runner, without network (and
   on OCaml 4.14): the bytes of a recorded stream cut at every position
   and in three pieces at many, decoding the same chunks; retries before
   the first chunk and none after; the transfer released however the
   consumer ends; an event growing without end refused; the policy's
   max_elapsed, on a clock that the sleeps advance. Bounded: the scripts
   are finite lists. *)

module G = Gcloud_runtime
module Vx = Gcloud_vertexai

type piece = Bytes of string | Fail of exn

(* Each request's answer: an error before the body, or the body's pieces;
   what happened. *)
let script : (piece list, exn) result list ref = ref []
let attempts = ref 0
let released = ref 0
let slept = ref []

(* The scripted clock, which only the sleeps advance; each attempt's
   timeout; the client's policy. *)
let clock = ref 0.
let timeouts = ref []

let policy =
  ref
    (Openapi_runner.Retry.make ~max_retries:2 ~initial_delay:0.5 ~max_delay:0.5
       ())

(* The headers of the response an [Error] stands for, if any. *)
let headers_of : (exn * (string * string) list) list ref = ref []

(* The client: the settings of Client.with_ that the layer gives. *)
type client = {
  timeout : float option;
  on_response : (status:int -> headers:(string * string) list -> unit) option;
}

let client = { timeout = None; on_response = None }

module Scripted = struct
  type 'a io = 'a
  type nonrec client = client

  module Client = struct
    let with_ ?timeout ?retry:_ ?headers:_ ?follow_redirects:_ ?base_url:_
        ?credentials:_ ?on_response ?on_retry:_ ?verdict:_ c =
      {
        timeout = (match timeout with Some _ -> timeout | None -> c.timeout);
        on_response =
          (match (c.on_response, on_response) with
          | Some f, Some g ->
              Some
                (fun ~status ~headers ->
                  f ~status ~headers;
                  g ~status ~headers)
          | f, None -> f
          | None, g -> g);
      }
  end

  let return x = x
  let bind x f = f x
  let fail = raise
  let catch f h = try f () with e -> h e
  let run _ _ = failwith "run: not scripted"

  let sleep _ d =
    slept := d :: !slept;
    clock := !clock +. d

  let now _ = !clock
  let protect f ~finally = Fun.protect ~finally f

  let with_response_body { timeout; on_response } _op f =
    incr attempts;
    timeouts := timeout :: !timeouts;
    match !script with
    | [] -> failwith "with_response_body: not scripted"
    | answer :: rest -> (
        script := rest;
        match answer with
        | Error e ->
            (match (List.assq_opt e !headers_of, on_response, e) with
            | Some headers, Some on_response, G.Error (G.Api { code; _ }) ->
                on_response ~status:code ~headers
            | _ -> ());
            raise e
        | Ok pieces ->
            let q = ref pieces in
            let read () =
              match !q with
              | [] -> None
              | Bytes s :: r ->
                  q := r;
                  Some s
              | Fail e :: _ -> raise e
            in
            Fun.protect
              ~finally:(fun () -> incr released)
              (fun () -> f 200 [ ("content-type", "text/event-stream") ] read))

  let default_project _ = Some "p"
  let retry_policy _ = !policy
end

module S = Vx.Make (Scripted)

let model = Vx.model "m"
let prompt = Vx.prompt "x"

let reset answers =
  script := answers;
  attempts := 0;
  released := 0;
  slept := [];
  clock := 0.;
  timeouts := []

let chunks () =
  S.fold_stream client model prompt (fun acc r -> Vx.Response.text r :: acc) []
  |> List.rev

let event_of s = "data: " ^ s

let chunk t =
  Printf.sprintf
    {|{"candidates": [{"content": {"role": "model","parts": [{"text": "%s"}]}}]}|}
    t

let last =
  {|{"candidates": [{"content": {"role": "model","parts": [{"text": "!","thoughtSignature": "AY+/Aw=="}]},"finishReason": "STOP"}],"usageMetadata": {"promptTokenCount": 3,"candidatesTokenCount": 5,"totalTokenCount": 8,"trafficType": "ON_DEMAND"}}|}

(* Three events: CRLF CRLF as Google ends them, LF LF, and the last
   without a blank line at the end. *)
let body =
  event_of (chunk "Hello")
  ^ "\r\n\r\n"
  ^ event_of (chunk ", world")
  ^ "\n\n" ^ event_of last

let expected = [ "Hello"; ", world"; "!" ]

let error_name = function
  | G.Error e -> Format.asprintf "%a" G.pp_error e
  | e -> Printexc.to_string e

let () =
  print_endline "== every cut";
  reset [ Ok [ Bytes body ] ];
  Printf.printf "whole: %s\n" (String.concat "|" (chunks ()));
  let n = String.length body in
  let bad = ref 0 and cases = ref 0 in
  for i = 0 to n do
    reset
      [ Ok [ Bytes (String.sub body 0 i); Bytes (String.sub body i (n - i)) ] ];
    incr cases;
    if chunks () <> expected then incr bad
  done;
  (* Three pieces: every first cut, the second at a stride. *)
  for i = 0 to n do
    let j = ref i in
    while !j <= n do
      reset
        [
          Ok
            [
              Bytes (String.sub body 0 i);
              Bytes (String.sub body i (!j - i));
              Bytes (String.sub body !j (n - !j));
            ];
        ];
      incr cases;
      if chunks () <> expected then incr bad;
      j := !j + 17
    done
  done;
  (* One byte at a time. *)
  reset [ Ok (List.init n (fun i -> Bytes (String.make 1 body.[i]))) ];
  incr cases;
  if chunks () <> expected then incr bad;
  Printf.printf "%d ways of cutting it, %d giving other chunks\n" !cases !bad

let () =
  print_endline "== the last chunk";
  reset [ Ok [ Bytes body ] ];
  let l = S.fold_stream client model prompt (fun acc r -> r :: acc) [] in
  match l with
  | r :: _ ->
      Printf.printf "finish %s, usage %s\n"
        (match Vx.Response.finish_reason r with
        | Some f -> Vx.Api.Candidate_finish_reason.to_string f
        | None -> "-")
        (match Vx.Response.usage r with
        | Some u -> string_of_int u.total_token_count
        | None -> "-")
  | [] -> print_endline "none"

let transport = G.Error (G.Other (Openapi_runner.Transport "reset by peer"))

let not_sent =
  G.Error (G.Other (Openapi_runner.Not_sent "cannot connect: refused"))

let api code status =
  G.Error
    (G.Api
       { code; message = "m"; status = Some status; details = []; errors = [] })

let show what f =
  let r = match f () with v -> Ok v | exception e -> Error e in
  (* The backoff has jitter: its delays are within the policy's 0.5 s. *)
  Printf.printf "%s: %s; attempts %d, released %d, slept %d times%s\n" what
    (match r with Ok l -> String.concat "|" l | Error e -> error_name e)
    !attempts !released (List.length !slept)
    (if List.for_all (fun d -> d >= 0. && d <= 0.5) !slept then ""
     else " (a delay out of bounds)")

let () =
  print_endline "== retries and release";
  (* Sent again only when the server did not do the work (429, 503, 408,
     a request not sent); never after a transport error, a timeout, or
     another 5xx. *)
  reset
    [
      Error (api 429 "RESOURCE_EXHAUSTED");
      Error (api 503 "UNAVAILABLE");
      Ok [ Bytes body ];
    ];
  show "429, 503, then the stream" chunks;
  reset [ Error (api 408 "DEADLINE_EXCEEDED"); Ok [ Bytes body ] ];
  show "a 408, then the stream" chunks;
  reset [ Error (api 403 "PERMISSION_DENIED"); Ok [ Bytes body ] ];
  show "a 403" chunks;
  reset
    [
      Error (api 503 "UNAVAILABLE");
      Error (api 503 "UNAVAILABLE");
      Error (api 503 "UNAVAILABLE");
      Ok [ Bytes body ];
    ];
  show "three 503s (2 retries)" chunks;
  reset [ Error transport; Ok [ Bytes body ] ];
  show "a transport error" chunks;
  (* Not sent (the connection refused): the server never saw it. *)
  reset [ Error not_sent; Ok [ Bytes body ] ];
  show "not sent, then the stream" chunks;
  reset [ Error not_sent; Ok [ Bytes (chunk "x") ] ];
  show "not sent, then generate's answer" (fun () ->
      [ Vx.Response.text (S.generate client model prompt) ]);
  let timed_out = G.Error (G.Other (Openapi_runner.Retry.timed_out 0.5)) in
  reset [ Error timed_out; Ok [ Bytes body ] ];
  show "a timeout" chunks;
  reset [ Error (api 500 "INTERNAL"); Ok [ Bytes body ] ];
  show "a 500" chunks;
  reset [ Error (api 504 "DEADLINE_EXCEEDED"); Ok [ Bytes body ] ];
  show "a 504" chunks;
  (* The body breaks before its first event: not retried either. *)
  reset [ Ok [ Bytes "data: {\"cand"; Fail transport ]; Ok [ Bytes body ] ];
  show "broken before the first chunk" chunks;
  (* After the first event: not retried. *)
  reset
    [
      Ok [ Bytes (event_of (chunk "a") ^ "\n\n"); Fail transport ];
      Ok [ Bytes body ];
    ];
  let got = ref [] in
  show "broken after a chunk" (fun () ->
      S.fold_stream client model prompt
        (fun () r -> got := Vx.Response.text r :: !got)
        ();
      []);
  Printf.printf "  delivered before: %s\n" (String.concat "|" (List.rev !got));
  (* An exception of the consumer: not retried, released. *)
  reset [ Ok [ Bytes body ]; Ok [ Bytes body ] ];
  show "the consumer raising" (fun () ->
      S.with_stream client model prompt (fun next ->
          ignore (next ());
          raise Exit));
  reset [ Ok [ Bytes body ] ];
  show "the consumer stopping" (fun () ->
      S.with_stream client model prompt (fun next ->
          match next () with Some r -> [ Vx.Response.text r ] | None -> []))

let () =
  print_endline "== an event without end";
  (* 70 MiB without a newline, in pieces of 1 MiB: refused past 64 MiB. *)
  let mib = String.make (1024 * 1024) 'x' in
  reset [ Ok (Bytes "data: " :: List.init 70 (fun _ -> Bytes mib)) ];
  show "refused" chunks

(* Error events, a body cut in its first event, the size limit across reads,
   empty events. *)

let () =
  print_endline "== error events, cut and empty events";
  (* After an error event, every next () fails with it. *)
  let error_event =
    {|data: {"error": {"code": 503, "message": "overloaded", "status": "UNAVAILABLE"}}|}
  in
  reset
    [
      Ok
        [
          Bytes
            (event_of (chunk "a")
            ^ "\n\n" ^ error_event ^ "\n\n"
            ^ event_of (chunk "after")
            ^ "\n\n");
        ];
    ];
  let r =
    S.with_stream client model prompt (fun next ->
        List.init 4 (fun _ ->
            match next () with
            | Some r -> Vx.Response.text r
            | None -> "end"
            | exception e -> error_name e))
  in
  Printf.printf "reading on after an error event: %s\n" (String.concat " / " r);
  (* The body ending in the middle of its first event. *)
  reset [ Ok [ Bytes "data: {\"cand" ]; Ok [ Bytes body ] ];
  show "the body ending in its first event" chunks;
  (* A read completing an event and starting another counts that other's bytes:
     17 MiB after the first event's end, in reads of 1 MiB, refused. *)
  let mib = String.make (1024 * 1024) 'x' in
  let first = event_of (chunk "a") ^ "\n\ndata: " in
  reset
    [
      Ok
        (Bytes
           (first ^ String.sub mib 0 (String.length mib - String.length first))
        :: List.init 16 (fun _ -> Bytes mib));
    ];
  show "an event, then 17 MiB without end in the same reads" chunks;
  (* Events whose data is empty ("data:" and a blank line, a keep-alive), a
     space, or a line feed (two empty data lines), between two chunks:
     skipped. *)
  reset
    [
      Ok
        [
          Bytes
            (event_of (chunk "a")
            ^ "\n\ndata:\n\ndata:  \n\ndata:\ndata:\n\n"
            ^ event_of (chunk "b")
            ^ "\n\n");
        ];
    ];
  show "empty and blank events between two chunks" chunks

let () =
  (* The server's delay, from the failed response's headers (as run takes it),
     else its RetryInfo, else backoff. *)
  let e = api 503 "UNAVAILABLE" in
  headers_of := [ (e, [ ("Retry-After", "0.25") ]) ];
  reset [ Error e; Ok [ Bytes body ] ];
  show "a 503 with Retry-After: 0.25" chunks;
  Printf.printf "  slept %s\n"
    (String.concat ", " (List.map (Printf.sprintf "%g") !slept));
  let retry_info =
    G.Error
      (G.Api
         {
           code = 429;
           message = "m";
           status = Some "RESOURCE_EXHAUSTED";
           details =
             [
               Jsont.Json.object'
                 [
                   Jsont.Json.mem (Jsont.Json.name "@type")
                     (Jsont.Json.string
                        "type.googleapis.com/google.rpc.RetryInfo");
                   Jsont.Json.mem
                     (Jsont.Json.name "retryDelay")
                     (Jsont.Json.string "0.125s");
                 ];
             ];
           errors = [];
         })
  in
  reset [ Error retry_info; Ok [ Bytes body ] ];
  show "a 429 with RetryInfo 0.125s" chunks;
  Printf.printf "  slept %s\n"
    (String.concat ", " (List.map (Printf.sprintf "%g") !slept));
  (* An error event before the first chunk: retried by the same rule. *)
  let event code status =
    Printf.sprintf
      {|data: {"error": {"code": %d, "message": "m", "status": "%s"}}|} code
      status
    ^ "\n\n"
  in
  reset [ Ok [ Bytes (event 503 "UNAVAILABLE") ]; Ok [ Bytes body ] ];
  show "a 503 event first" chunks;
  reset [ Ok [ Bytes (event 500 "INTERNAL") ]; Ok [ Bytes body ] ];
  show "a 500 event first" chunks;
  (* The shared classification (Gcloud_runtime.failure_verdict), which
     Gcloud_media's downloads use too. *)
  let verdict ?headers e =
    match G.failure_verdict ~now:0. ?headers e with
    | Fail -> "fail"
    | Retry { delay; safe } ->
        Printf.sprintf "retry (safe %b, delay %s)" safe
          (match delay with Some d -> Printf.sprintf "%g" d | None -> "-")
    | Rate_limit { delay; _ } ->
        Printf.sprintf "rate limit (delay %s)"
          (match delay with Some d -> Printf.sprintf "%g" d | None -> "-")
  in
  let rate_403 =
    G.Error
      (G.Api
         {
           code = 403;
           message = "m";
           status = None;
           details = [];
           errors =
             [
               {
                 domain = None;
                 reason = Some "rateLimitExceeded";
                 message = None;
                 location = None;
                 location_type = None;
               };
             ];
         })
  in
  List.iter
    (fun (what, v) -> Printf.printf "  %s: %s\n" what v)
    [
      ("503, Retry-After 2", verdict ~headers:[ ("Retry-After", "2") ] e);
      ("503", verdict e);
      ("429, RetryInfo", verdict retry_info);
      ("403", verdict (api 403 "PERMISSION_DENIED"));
      ("403, rateLimitExceeded", verdict rate_403);
      ("400", verdict (api 400 "INVALID_ARGUMENT"));
      ("transport", verdict transport);
      ("not sent", verdict not_sent);
      ( "a 2xx not decoded",
        verdict
          (G.Error
             (G.Other
                (Openapi_runner.Unexpected
                   { status = 200; reason = "r"; body = "" }))) );
      ("Invalid_argument", verdict (Invalid_argument "x"));
    ]

let () =
  print_endline "== the policy's max_elapsed";
  (* A retry is made only if its delay ends within max_elapsed of the first
     attempt, whose timeout (600 s) each attempt's is cut to what is left
     of it: the server's delays of 0.4 s within 1 s allow two retries of
     the five the policy has, at 0.4 s and 0.8 s. *)
  policy :=
    Openapi_runner.Retry.make ~max_retries:5 ~initial_delay:0.5 ~max_delay:0.5
      ~max_elapsed:1. ();
  let e = api 503 "UNAVAILABLE" in
  headers_of := [ (e, [ ("Retry-After", "0.4") ]) ];
  let timeouts () =
    String.concat ", "
      (List.rev_map
         (function Some t -> Printf.sprintf "%g" t | None -> "-")
         !timeouts)
  in
  reset [ Error e; Error e; Ok [ Bytes body ] ];
  show "two 503s, then the stream" chunks;
  Printf.printf "  timeouts %s\n" (timeouts ());
  reset [ Error e; Error e; Error e; Ok [ Bytes body ] ];
  show "three 503s" chunks;
  Printf.printf "  timeouts %s\n" (timeouts ());
  reset [ Error e; Error e; Error e; Ok [ Bytes (chunk "x") ] ];
  show "three 503s, generate" (fun () ->
      [ Vx.Response.text (S.generate client model prompt) ]);
  reset [ Error e; Error e; Ok [ Bytes (chunk "x") ] ];
  show "two 503s, then generate's answer" (fun () ->
      [ Vx.Response.text (S.generate client model prompt) ]);
  Printf.printf "  timeouts %s\n" (timeouts ())
