(* gcloud-grpc's pieces without I/O: framing, statuses and their details,
   metadata, timeouts, Google's headers, keepalive and backoff. *)

open Gcloud_grpc

let checks = ref 0

let check name b =
  incr checks;
  if not b then failwith ("check failed: " ^ name)

(* {1 Framing} *)

let test_frames () =
  let msgs = [ ""; "a"; String.make 300 'x'; "hello" ] in
  let wire = String.concat "" (List.map Frame.encode msgs) in
  let n = String.length wire in
  (* Every split in two, and every split in three. *)
  for i = 0 to n do
    for j = i to n do
      let d = Frame.decoder ~max_size:1000 in
      let got =
        List.concat_map
          (fun (a, b) ->
            match Frame.feed_string d (String.sub wire a (b - a)) with
            | Ok l -> l
            | Error e -> failwith (Frame.error_to_string e))
          [ (0, i); (i, j); (j, n) ]
      in
      check "split" (got = msgs);
      check "pending" (Frame.pending d = 0)
    done
  done;
  (* One byte at a time, through bigstrings at an offset. *)
  let d = Frame.decoder ~max_size:1000 in
  let bs = Bigstringaf.of_string ("..." ^ wire) ~off:0 ~len:(n + 3) in
  let got = ref [] in
  for i = 0 to n - 1 do
    match Frame.feed d bs ~off:(i + 3) ~len:1 with
    | Ok l -> got := !got @ l
    | Error _ -> assert false
  done;
  check "bytewise" (!got = msgs);
  (* A truncated message is pending. *)
  let d = Frame.decoder ~max_size:1000 in
  ignore (Frame.feed_string d (String.sub wire 0 (n - 2)));
  check "truncated" (Frame.pending d > 0);
  (* Sizes: the maximum is accepted, one more refused at the prefix. *)
  let d = Frame.decoder ~max_size:10 in
  check "max"
    (Frame.feed_string d (Frame.encode (String.make 10 'a'))
    = Ok [ String.make 10 'a' ]);
  let d = Frame.decoder ~max_size:10 in
  check "too large"
    (Frame.feed_string d (String.sub (Frame.encode (String.make 11 'a')) 0 5)
    = Error (Too_large { size = 11; max = 10 }));
  check "still failing" (Result.is_error (Frame.feed_string d "x"));
  let d = Frame.decoder ~max_size:10 in
  check "compressed"
    (Frame.feed_string d "\001\000\000\000\001x" = Error Compressed);
  (* A 4 GiB announcement is refused without allocating. *)
  let d = Frame.decoder ~max_size:(4 * 1024 * 1024) in
  check "huge" (Result.is_error (Frame.feed_string d "\000\255\255\255\255"))

(* {1 Statuses} *)

(* A length-delimited protobuf field, shorter than 128 bytes. *)
let field k s =
  assert (String.length s < 128);
  String.make 1 (Char.chr ((k lsl 3) lor 2))
  ^ String.make 1 (Char.chr (String.length s))
  ^ s

let test_status () =
  let module D = Gcloud_runtime.Details in
  let details =
    [
      D.Error_info
        {
          reason = "TOPIC_GONE";
          domain = "pubsub.googleapis.com";
          metadata = [ ("k", "v") ];
        };
      D.Retry_info 1.5;
      D.Bad_request
        [
          {
            field = "topic.name";
            description = "bad";
            reason = "";
            localized_message = None;
          };
        ];
      D.Resource_info
        {
          resource_type = "topic";
          resource_name = "t";
          owner = "";
          description = "missing";
        };
      D.Localized_message { locale = "fr-FR"; message = "absent" };
      D.Help [ { description = "doc"; url = "https://example.com/" } ];
    ]
  in
  let bin = Status.encode ~code:Code.Not_found ~message:"no topic" details in
  let headers =
    [
      ("grpc-status", "5");
      ("grpc-message", Percent.encode_message "no topic: é 100%");
      ("grpc-status-details-bin", Base64.encode_string ~pad:false bin);
    ]
  in
  let s = Option.get (Status.of_headers headers) in
  check "code" (s.code = Code.Not_found);
  check "message" (s.message = "no topic: é 100%");
  check "origin" (s.origin = Status.Server);
  check "details" (s.details = details);
  (match Status.to_error s with
  | Gcloud_runtime.Api e ->
      check "api code" (e.code = 404);
      check "api status" (e.status = Some "NOT_FOUND");
      check "api details" (D.of_error e = details);
      check "error info" ((Option.get (D.error_info e)).reason = "TOPIC_GONE");
      check "retry" (D.retry_delay e = Some 1.5)
  | _ -> check "api" false);
  check "code_of_error"
    (Status.code_of_error (Status.to_error s) = Some Code.Not_found);
  (* A client's status is a transport error. *)
  let c = Status.make ~message:"deadline exceeded" Code.Deadline_exceeded in
  (match Status.to_error c with
  | Gcloud_runtime.Other (Openapi_runner.Transport m) ->
      check "transport" (m = "gRPC DEADLINE_EXCEEDED: deadline exceeded")
  | _ -> check "transport" false);
  check "code_of_error client"
    (Status.code_of_error (Status.to_error c) = Some Code.Deadline_exceeded);
  (* Unknown detail types are kept. *)
  (match
     Status.decode_details
       (field 3 (field 1 "type.googleapis.com/x.Y" ^ field 2 "\001\002"))
   with
  | Ok [ j ] ->
      check "other" (match D.decode j with D.Other _ -> true | _ -> false)
  | _ -> check "other" false);
  (* Statuses implied by responses. *)
  let r = Status.of_response ~http_status:503 ~end_stream:true [] in
  check "http 503" ((Option.get r).code = Code.Unavailable);
  check "http 503 origin" ((Option.get r).origin = Status.Response);
  let r =
    Status.of_response ~http_status:200 ~end_stream:false
      [ ("content-type", "text/html") ]
  in
  check "content type" ((Option.get r).code = Code.Unknown);
  check "going on"
    (Status.of_response ~http_status:200 ~end_stream:false
       [ ("content-type", "application/grpc+proto") ]
    = None);
  check "bad grpc-status"
    ((Option.get (Status.of_headers [ ("grpc-status", "x") ])).code
   = Code.Unknown);
  check "code out of range" (Code.of_int 99 = Code.Unknown);
  for i = 0 to 16 do
    check "code round trip" (Code.to_int (Code.of_int i) = i);
    check "code names"
      (Code.of_string (Code.to_string (Code.of_int i)) = Some (Code.of_int i))
  done;
  check "malformed escape" (Percent.decode "a%zzb%4" = "a%zzb%4");
  check "escape"
    (Percent.decode (Percent.encode_message "a%b\n\xff") = "a%b\n\xff")

(* {1 Metadata, timeouts, Google's headers} *)

let raises f =
  match f () with _ -> false | exception Invalid_argument _ -> true

let test_metadata () =
  let m =
    Metadata.of_list [ ("X-Trace", "abc"); ("blob-bin", "\000\001\255") ]
  in
  check "lowercase" (Metadata.find "x-trace" m = Some "abc");
  let h = Metadata.to_headers m in
  check "bin on the wire" (List.assoc "blob-bin" h = "AAH/");
  let back =
    Metadata.of_headers ((":status", "200") :: ("grpc-status", "0") :: h)
  in
  check "bin back" (Metadata.find "blob-bin" back = Some "\000\001\255");
  check "no pseudo" (Metadata.find ":status" back = None);
  check "no grpc-" (Metadata.find "grpc-status" back = None);
  List.iter
    (fun n ->
      check ("reserved " ^ n)
        (raises (fun () -> Metadata.add n "v" Metadata.empty)))
    [
      "grpc-timeout";
      ":path";
      "content-type";
      "te";
      "authorization";
      "x-goog-user-project";
      "host";
    ];
  check "bad name" (raises (fun () -> Metadata.add "a b" "v" Metadata.empty));
  check "bad value" (raises (fun () -> Metadata.add "a" "x\ny" Metadata.empty));
  check "find_all"
    (Metadata.find_all "a"
       (Metadata.of_list [ ("a", "1"); ("b", "2"); ("a", "3") ])
    = [ "1"; "3" ])

let test_timeout () =
  check "1s"
    (Timeout.to_header 1. = "1000000u"
    || Timeout.to_header 1. = "1000m"
    || Timeout.to_header 1. = "1S");
  check "round trip"
    (List.for_all
       (fun t ->
         let back = Option.get (Timeout.of_header (Timeout.to_header t)) in
         back >= t && back <= (t *. 1.0001) +. 1e-9)
       [ 0.000001; 0.5; 1.; 59.9; 3600.; 86400. *. 30. ]);
  check "digits" (String.length (Timeout.to_header 12345678.9) <= 9);
  check "zero" (Timeout.to_header 0. = "1n");
  check "of_header" (Timeout.of_header "5S" = Some 5.);
  check "of_header bad"
    (Timeout.of_header "123456789S" = None && Timeout.of_header "5x" = None)

let test_google () =
  let k, v =
    Google.request_params
      [ ("subscription", "projects/p/subscriptions/s a&b=c") ]
  in
  check "params name" (k = "x-goog-request-params");
  check "params value"
    (v = "subscription=projects%2Fp%2Fsubscriptions%2Fs%20a%26b%3Dc");
  let _, v = Google.request_params [ ("a.b", "x"); ("c", "-_.~") ] in
  check "params two" (v = "a.b=x&c=-_.~");
  check "params bad name"
    (raises (fun () -> Google.request_params [ ("a=b", "x") ]));
  let k, v = Google.api_client ~extra:[ "extra/1" ] () in
  check "api client" (k = "x-goog-api-client");
  check "api client value"
    (String.length v > 0
    && List.exists
         (fun p -> String.starts_with ~prefix:"gl-ocaml/" p)
         (String.split_on_char ' ' v)
    && List.exists
         (fun p -> String.starts_with ~prefix:"grpc/" p)
         (String.split_on_char ' ' v)
    && List.mem "extra/1" (String.split_on_char ' ' v))

(* {1 Keepalive and backoff} *)

let test_keepalive () =
  let k =
    Keepalive.create
      { interval = 10.; timeout = 5.; without_calls = false }
      ~now:0.
  in
  check "nothing yet" (Keepalive.tick k ~now:5. ~calls:1 = `Nothing);
  Keepalive.activity k ~now:5.;
  check "deadline moves" (Keepalive.next_deadline k = 15.);
  check "idle: no ping" (Keepalive.tick k ~now:15. ~calls:0 = `Nothing);
  check "next" (Keepalive.next_deadline k = 25.);
  check "ping" (Keepalive.tick k ~now:25. ~calls:1 = `Ping);
  check "outstanding" (Keepalive.outstanding k);
  check "waiting" (Keepalive.tick k ~now:29. ~calls:1 = `Nothing);
  Keepalive.acked k ~now:29.;
  check "acked" (Keepalive.next_deadline k = 39.);
  check "ping again" (Keepalive.tick k ~now:39. ~calls:1 = `Ping);
  check "dead" (Keepalive.tick k ~now:44. ~calls:1 = `Dead);
  let k =
    Keepalive.create
      { interval = 10.; timeout = 5.; without_calls = true }
      ~now:0.
  in
  check "without calls" (Keepalive.tick k ~now:10. ~calls:0 = `Ping)

let test_backoff () =
  let b =
    Backoff.create { initial = 1.; multiplier = 2.; jitter = 0.; max = 5. }
  in
  let ds = List.init 5 (fun _ -> Backoff.failed b ~random:0.5) in
  check "sequence" (ds = [ 1.; 2.; 4.; 5.; 5. ]);
  check "failures" (Backoff.failures b = 5);
  Backoff.succeeded b;
  check "reset" (Backoff.failed b ~random:0.5 = 1.);
  let b = Backoff.create Backoff.default_config in
  let lo = Backoff.failed b ~random:0. in
  check "jitter low" (Float.abs (lo -. 0.8) < 1e-9);
  let b = Backoff.create Backoff.default_config in
  let hi = Backoff.failed b ~random:0.999999 in
  check "jitter high" (hi < 1.2 && hi > 1.19)

let test_method () =
  let m =
    Method.make ~service:"google.pubsub.v1.Publisher" ~name:"Publish"
      ~kind:Method.Unary ~encode:Fun.id ~decode:Result.ok
  in
  check "path" (Method.path m = "/google.pubsub.v1.Publisher/Publish");
  check "bad name"
    (raises (fun () ->
         Method.make ~service:"a/b" ~name:"c" ~kind:Method.Unary ~encode:Fun.id
           ~decode:Result.ok))

let () =
  test_frames ();
  test_status ();
  test_metadata ();
  test_timeout ();
  test_google ();
  test_keepalive ();
  test_backoff ();
  test_method ();
  Printf.printf "gRPC core: %d checks passed\n" !checks
