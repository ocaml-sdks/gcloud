(* What reaches Logs at Debug while a client speaks TLS: every message,
   its source and its text, at most 5000 (a few hundred are expected), from
   any thread; and searches of them for a string, as written and as the
   bytes of tls.tracing's hex dumps. *)

let mutex = Mutex.create ()
let messages = ref []
let count = ref 0

let reporter =
  {
    Logs.report =
      (fun src _level ~over k msgf ->
        msgf (fun ?header:_ ?tags:_ fmt ->
            Format.kasprintf
              (fun s ->
                Mutex.lock mutex;
                if !count < 5000 then (
                  incr count;
                  messages := (Logs.Src.name src, s) :: !messages);
                Mutex.unlock mutex;
                over ();
                k ())
              fmt));
  }

let start () =
  Mutex.lock mutex;
  messages := [];
  count := 0;
  Mutex.unlock mutex;
  Logs.set_reporter reporter;
  Logs.set_level (Some Logs.Debug)

let stop () =
  Logs.set_level None;
  Logs.set_reporter Logs.nop_reporter;
  Mutex.lock mutex;
  let all = List.rev !messages in
  Mutex.unlock mutex;
  all

let contains s sub =
  let n = String.length sub in
  let rec go i =
    i + n <= String.length s && (String.sub s i n = sub || go (i + 1))
  in
  n > 0 && go 0

let hex s =
  String.concat ""
    (List.map
       (fun c -> Printf.sprintf "%02x" (Char.code c))
       (List.of_seq (String.to_seq s)))

(* The bytes of a hex dump's lines ("000010  4854 5450 ...  HTTP..."), as
   hexadecimal digits, the lines joined: a string split across lines is
   found whole. *)
let dumped s =
  let b = Buffer.create 256 in
  List.iter
    (fun line ->
      let n = String.length line in
      let is_hex c = (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') in
      if n > 8 && String.for_all is_hex (String.sub line 0 6) && line.[6] = ' '
      then
        String.iter
          (fun c -> if is_hex c then Buffer.add_char b c)
          (String.sub line 8 (min 40 (n - 8))))
    (String.split_on_char '\n' s);
  Buffer.contents b

let found s sub = contains s sub || contains (dumped s) (hex sub)

(* The tags of tls.tracing's dumps of secrets. *)
let secret_tags = [ "master-secret"; "hs secret"; "hs ctx with sec"; "crypto " ]

let is_secret_dump s =
  List.exists (fun t -> String.starts_with ~prefix:t s) secret_tags

let tracing all = List.filter (fun (src, _) -> src = "tls.tracing") all

let report name all secrets =
  let count what = function
    | [] -> Printf.printf "  %s: in no message\n" what
    | _ -> Printf.printf "  %s: in some messages\n" what
  in
  Printf.printf "%s:\n" name;
  Printf.printf "  tls.tracing: %s\n"
    (if tracing all = [] then "no message" else "some messages");
  List.iter
    (fun (what, sub) ->
      count what (List.filter (fun (_, s) -> found s sub) all))
    secrets;
  count "TLS secrets (master-secret, ...)"
    (List.filter (fun (_, s) -> is_secret_dump s) all)
