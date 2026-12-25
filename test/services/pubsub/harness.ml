(* A Gcloud_pubsub.RUNNER whose requests go to Fake_pubsub in the
   process, after a simulated latency, on a virtual clock (the test
   driver's): deterministic and fast. The client is [()], its project
   [p]. Also counts the publish requests in flight (all, and per ordering
   key). *)

module G = Gcloud_runtime

let model = ref (Fake_pubsub.create ())
let latency = ref 0.05

type counters = {
  mutable publishing : int;
  mutable max_publishing : int;
  by_key : (string, int) Hashtbl.t;
  mutable max_per_key : int;
}

let counters =
  {
    publishing = 0;
    max_publishing = 0;
    by_key = Hashtbl.create 7;
    max_per_key = 0;
  }

let reset () =
  model := Fake_pubsub.create ();
  latency := 0.05;
  counters.publishing <- 0;
  counters.max_publishing <- 0;
  Hashtbl.reset counters.by_key;
  counters.max_per_key <- 0

module type BASE = sig
  type 'a io

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io

  val protect : (unit -> 'a io) -> finally:(unit -> unit) -> 'a io
  (** [finally] also on a cancellation (Eio's [catch] re-raises it
      without calling its handler). *)

  val sleep : float -> unit io
  val now : unit -> float

  type 'a promise
  type 'a resolver

  val promise : unit -> 'a promise * 'a resolver
  val resolve : 'a resolver -> ('a, exn) result -> unit
  val await : 'a promise -> 'a io

  type scope
  type 'a scoped

  val scoped : (scope -> 'a) -> 'a scoped
  val spawn : scope -> (unit -> unit io) -> unit
  val spawn_daemon : scope -> (unit -> unit io) -> unit
end

let meth = function
  | `GET -> "GET"
  | `POST -> "POST"
  | `PUT -> "PUT"
  | `PATCH -> "PATCH"
  | `DELETE -> "DELETE"

let body (op : _ G.op) =
  match op.body with
  | None -> ""
  | Some (Json_body (c, v)) -> Fake_pubsub.encode c v
  | Some _ -> failwith "harness: not a JSON body"

let decode : type a. a G.response -> string -> a =
 fun r s ->
  match r with
  | Json c -> Fake_pubsub.decode c s
  | Empty -> ()
  | Text -> s
  | Raw | Link_page _ | Exists -> failwith "harness: response"

let publish_key (op : _ G.op) =
  if String.ends_with ~suffix:":publish" op.path then
    match op.body with
    | Some (Json_body (c, v)) -> (
        let r =
          Fake_pubsub.decode Gcloud_pubsub_v1.Publish_request.jsont
            (Fake_pubsub.encode c v)
        in
        match r.messages with m :: _ -> Some m.ordering_key | [] -> Some "")
    | _ -> None
  else None

module Runner (B : BASE) = struct
  include B

  type client = unit

  let ( let* ) = B.bind

  (* One client, whatever the settings: the fake answers at once. *)
  module Client = struct
    let with_ ?timeout:_ ?retry:_ ?headers:_ ?follow_redirects:_ ?base_url:_
        ?credentials:_ ?on_response:_ ?on_retry:_ ?verdict:_ () =
      ()
  end

  let run () (op : 'a G.op) : 'a io =
    let key = publish_key op in
    let track d =
      match key with
      | None -> ()
      | Some k ->
          let c = counters in
          c.publishing <- c.publishing + d;
          c.max_publishing <- max c.max_publishing c.publishing;
          if k <> "" then begin
            let n = d + Option.value ~default:0 (Hashtbl.find_opt c.by_key k) in
            Hashtbl.replace c.by_key k n;
            c.max_per_key <- max c.max_per_key n
          end
    in
    track 1;
    let* () =
      B.sleep
        (match key with
        | Some _ when !model.delay_publish > 0. -> !model.delay_publish
        | _ -> !latency)
    in
    track (-1);
    let status, resp =
      Fake_pubsub.handle !model ~now:(B.now ()) ~meth:(meth op.meth)
        ~path:op.path ~query:op.query ~body:(body op)
    in
    if status >= 400 then
      B.fail
        (G.Error
           (Api
              (match Jsont_bytesrw.decode_string G.api_error_jsont resp with
              | Ok e -> e
              | Error m -> failwith m)))
    else
      match decode op.response resp with
      | v -> B.return v
      | exception e -> B.fail e

  let sleep () d = B.sleep d
  let now () = B.now ()
  let default_project () = B.return (Some "p")
  let protect = B.protect
  let with_response_body () _ _ = B.fail (Failure "with_response_body")
end
