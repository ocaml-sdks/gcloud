(* The BigQuery Storage reader with each runner over localhost TLS (a test
   CA), against the Read API in memory (Fake_bigquery_storage) served by
   the fake gRPC server in a thread (Fake_tcp): a session, its rows across
   blocks and two streams, a stream resumed after UNAVAILABLE, a fold left
   by an exception (its calls cancelled). Waits are bounded in real time. *)

open Gcloud_grpc
module Fake = Gcloud_grpc_fake
module F = Fake_bigquery_storage
module Q = Gcloud_bigquery_storage
module B = Gcloud_bigquery

module type RUNNER = sig
  include Client.S

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val fail : exn -> 'a io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val name : string

  val channel :
    ?config:Client.config ->
    transport:Client.transport ->
    port:int ->
    string ->
    Channel.t

  val run : (unit -> 'a io) -> 'a
  val sleep : float -> unit io

  module Bqs : Q.S with type 'a io = 'a io and type channel = Channel.t
end

let checks = ref 0

let check name b =
  incr checks;
  if not b then failwith ("check failed: " ^ name)

let ca = lazy (Fake.Test_ca.create ())

let avro_schema =
  {|{"type":"record","name":"__root__","fields":[{"name":"id","type":"long"}]}|}

let rows k n =
  Array.init n (fun i ->
      Avro_enc.to_string (fun b -> Avro_enc.int b ((k * 1000) + i)))

let config =
  {
    Client.default_config with
    keepalive = None;
    backoff = { Backoff.default_config with initial = 0.05; jitter = 0. };
  }

let settings =
  { Q.default with backoff = { Q.default.backoff with jitter = 0. } }

(* The Read API in memory on a localhost port, with two streams. [stall]:
   each stream's first call sends 3 blocks, then waits (it stays open). *)
let start ?(stall = false) ?(streams = [ 95; 57 ]) () =
  let srv = ref None in
  let clock =
    { F.now = Unix.gettimeofday; after = (fun _ _ -> failwith "no timer") }
  in
  let st =
    F.create ~block_rows:10 clock ~avro_schema ~streams:(List.mapi rows streams)
  in
  let s =
    Fake_tcp.start
      ~tls:(Fake.Test_ca.server ~alpn:[ "h2" ] (Lazy.force ca))
      ~lifetime:60.
      (fun fs ->
        (* Called by the server's thread, its lock held. *)
        match !srv with
        | Some s -> F.handle st (List.hd s.Fake_tcp.servers) fs
        | None -> ())
  in
  srv := Some s;
  if stall then
    st.faults <- List.map (fun n -> (n, 3, F.Stall)) (F.stream_names st);
  (s, st)

let locked srv f = Fake_tcp.with_servers srv (fun _ -> f ())

let id_of (r : B.Row.t) =
  match B.Row.get r "id" with
  | Some (B.Value.Int64 i) -> Int64.to_int i
  | _ -> failwith "id"

(* Whether a call was reset CANCEL by the client (the server's lock held). *)
let reset_cancel (r : F.read) =
  List.mem (Fake.Stream.id r.fs, 8) (Fake.resets r.server)

module Make (R : RUNNER) = struct
  let ( let* ) = R.bind

  let channel srv =
    R.channel ~config
      ~transport:
        (Client.Tls
           (Tls_config.of_authenticator
              (Fake.Test_ca.authenticator (Lazy.force ca))))
      ~port:(Fake_tcp.port srv) "localhost"

  (* Polls [pred] every 20 ms, for at most [within] seconds. *)
  let poll ?(within = 10.) pred =
    let until = Unix.gettimeofday () +. within in
    let rec go () =
      if pred () then R.return true
      else if Unix.gettimeofday () > until then R.return false
      else
        let* () = R.sleep 0.02 in
        go ()
    in
    go ()

  let session ch = R.Bqs.create_session ch ~project:"p" ~dataset:"d" "t"

  let rows () =
    let srv, st = start () in
    let ch = channel srv in
    R.run (fun () ->
        let* s = session ch in
        check (R.name ^ ": two streams") (List.length s.streams = 2);
        locked srv (fun () ->
            st.faults <-
              [ (List.hd s.streams, 2, F.Status (Code.Unavailable, "u", [])) ]);
        let* rows =
          R.Bqs.fold_rows ~settings ch s
            (fun acc r -> R.return (id_of r :: acc))
            []
        in
        let rows = List.rev rows in
        let of_stream k =
          List.filter_map
            (fun id -> if id / 1000 = k then Some (id mod 1000) else None)
            rows
        in
        check (R.name ^ ": stream 0") (of_stream 0 = List.init 95 Fun.id);
        check (R.name ^ ": stream 1") (of_stream 1 = List.init 57 Fun.id);
        locked srv (fun () ->
            check
              (R.name ^ ": resumed at 20")
              (List.exists (fun (r : F.read) -> r.offset = 20) (F.reads st)));
        R.Channel.shutdown ~grace:1. ch);
    Fake_tcp.stop srv

  let leave () =
    let srv, st = start ~stall:true () in
    let ch = channel srv in
    R.run (fun () ->
        let* s = session ch in
        let* left =
          R.catch
            (fun () ->
              let* () =
                R.Bqs.fold_blocks ~settings ch s (fun () _ -> R.fail Exit) ()
              in
              R.return false)
            (function Exit -> R.return true | e -> R.fail e)
        in
        check (R.name ^ ": left") left;
        let* ok =
          poll (fun () ->
              locked srv (fun () ->
                  let reads = F.reads st in
                  reads <> [] && List.for_all reset_cancel reads))
        in
        check (R.name ^ ": calls cancelled") ok;
        R.Channel.shutdown ~grace:1. ch);
    Fake_tcp.stop srv

  let all () =
    rows ();
    leave ()
end
