(* What Vertex AI answers, as recorded live (dev/notes/vertex.md, section
   "Live, 2026-12-05"), for the scenarios to script Fake_api with: the
   responses of generateContent and the events of streamGenerateContent
   with alt=sse (one "data: {...}\r\n\r\n" per chunk, the JSON on one line
   with a space after each colon, usageMetadata with only its traffic type
   until the last chunk, which has the finish reason, the counts and an
   empty text part carrying the thought signature). Texts and identifiers
   are made up; the signature has the characters of base64 that JSON and
   URLs treat specially (+, /, =). *)

let json_string s =
  let b = Buffer.create (String.length s + 2) in
  Buffer.add_char b '"';
  String.iter
    (function
      | '"' -> Buffer.add_string b "\\\""
      | '\\' -> Buffer.add_string b "\\\\"
      | '\n' -> Buffer.add_string b "\\n"
      | c -> Buffer.add_char b c)
    s;
  Buffer.add_char b '"';
  Buffer.contents b

let signature = "AuIM/rgic3s2r9y/LaWopukIOx+T4/+JH4C/7B+qEg=="

(* A response, or a stream's chunk, as Google writes it. *)
let response ?finish ?(usage = false) ?(parts = []) () =
  Printf.sprintf
    {|{"candidates": [{"content": {"role": "model","parts": [%s]}%s}],"usageMetadata": {%s"trafficType": "ON_DEMAND"},"modelVersion": "gemini-3.1-flash-lite","createTime": "2026-12-04T23:28:37.492267Z","responseId": "resp-1"}|}
    (String.concat "," parts)
    (match finish with
    | Some f -> Printf.sprintf {|,"finishReason": "%s"|} f
    | None -> "")
    (if usage then
       {|"promptTokenCount": 26,"candidatesTokenCount": 240,"totalTokenCount": 266,|}
     else "")

let text_part s = Printf.sprintf {|{"text": %s}|} (json_string s)

let signed_part s =
  Printf.sprintf {|{"text": %s,"thoughtSignature": "%s"}|} (json_string s)
    signature

let chunk s = response ~parts:[ text_part s ] ()

(* The last chunk: the end of the text, then an empty part with the
   signature. *)
let last ?(finish = "STOP") s =
  response ~finish ~usage:true ~parts:[ text_part s; signed_part "" ] ()

let event j = "data: " ^ j ^ "\r\n\r\n"

let sse =
  [
    ("Content-Type", "text/event-stream"); ("X-Content-Type-Options", "nosniff");
  ]

(* A function call, as gemini-3.1-flash-lite answered one live. *)
let call_part ?id name args =
  Printf.sprintf
    {|{"functionCall": {"name": "%s","args": %s%s},"thoughtSignature": "%s"}|}
    name args
    (match id with Some i -> Printf.sprintf {|,"id": "%s"|} i | None -> "")
    signature

(* A part of a kind the generated decoder does not know. *)
let unknown_part = {|{"newKindOfPart": {"score": 0.5,"label": "x"}}|}

let error ?(code = 500) ?(status = "INTERNAL") message =
  Printf.sprintf {|{"error": {"code": %d,"message": "%s","status": "%s"}}|} code
    message status

let billing_403 =
  error ~code:403 ~status:"PERMISSION_DENIED"
    "Access requires an eligible paid billing account in a supported region, \
     subject to our terms and policies"
