(* Gcloud_vertexai's streams over a scripted runner, without network (and
   on OCaml 4.14): the bytes of a recorded stream cut at every position
   and in three pieces at many, decoding the same chunks; retries before
   the first chunk and none after; the transfer released however the
   consumer ends; an event growing without end refused. Bounded: the
   scripts are finite lists. *)

module G = Gcloud_runtime
module Vx = Gcloud_vertexai

type piece = Bytes of string | Fail of exn

(* Each request's answer: an error before the body, or the body's pieces;
   what happened. *)
let script : (piece list, exn) result list ref = ref []
let attempts = ref 0
let released = ref 0
let slept = ref []

module Scripted = struct
  type 'a io = 'a
  type client = unit

  let return x = x
  let bind x f = f x
  let fail = raise
  let catch f h = try f () with e -> h e
  let run ?timeout:_ ?retry:_ ?idempotent:_ () _ = failwith "run: not scripted"
  let sleep () d = slept := d :: !slept
  let now () = 0.

  let with_response_body ?timeout:_ () _op f =
    incr attempts;
    match !script with
    | [] -> failwith "with_response_body: not scripted"
    | answer :: rest -> (
        script := rest;
        match answer with
        | Error e -> raise e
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

  let default_project () = Some "p"

  let retry_policy () =
    Openapi_runner.Retry.make ~max_retries:2 ~initial_delay:0.5 ~max_delay:0.5
      ()
end

module S = Vx.Make (Scripted)

let model = Vx.model "m"
let prompt = Vx.prompt "x"

let reset answers =
  script := answers;
  attempts := 0;
  released := 0;
  slept := []

let chunks () =
  S.fold_stream () model prompt (fun acc r -> Vx.Response.text r :: acc) []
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
  let l = S.fold_stream () model prompt (fun acc r -> r :: acc) [] in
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
  reset [ Error transport; Error (api 503 "UNAVAILABLE"); Ok [ Bytes body ] ];
  show "transport, 503, then the stream" chunks;
  reset [ Error (api 403 "PERMISSION_DENIED"); Ok [ Bytes body ] ];
  show "a 403" chunks;
  reset [ Error transport; Error transport; Error transport; Ok [ Bytes body ] ];
  show "three transport errors (2 retries)" chunks;
  (* The body breaks before its first event: nothing delivered, retried. *)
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
      S.fold_stream () model prompt
        (fun () r -> got := Vx.Response.text r :: !got)
        ();
      []);
  Printf.printf "  delivered before: %s\n" (String.concat "|" (List.rev !got));
  (* An exception of the consumer: not retried, released. *)
  reset [ Ok [ Bytes body ]; Ok [ Bytes body ] ];
  show "the consumer raising" (fun () ->
      S.with_stream () model prompt (fun next ->
          ignore (next ());
          raise Exit));
  reset [ Ok [ Bytes body ] ];
  show "the consumer stopping" (fun () ->
      S.with_stream () model prompt (fun next ->
          match next () with Some r -> [ Vx.Response.text r ] | None -> []))

let () =
  print_endline "== an event without end";
  (* 70 MiB without a newline, in pieces of 1 MiB: refused past 64 MiB. *)
  let mib = String.make (1024 * 1024) 'x' in
  reset [ Ok (Bytes "data: " :: List.init 70 (fun _ -> Bytes mib)) ];
  show "refused" chunks
