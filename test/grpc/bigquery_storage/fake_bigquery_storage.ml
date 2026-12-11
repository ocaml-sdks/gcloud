(* The BigQuery Storage Read API in memory, served by the fake gRPC server
   (gcloud-grpc.fake): CreateReadSession on one table of Avro rows split
   into streams, ReadRows from an offset in blocks of a set number of rows
   (all the blocks of a call sent at once: the client's flow control holds
   them back), SplitReadStream. Faults are scripted per stream: after so
   many blocks of a call, a status, a GOAWAY, the connection closed, a
   RST_STREAM, or nothing more; calls that end at once; unary calls that
   fail. Everything it saw is recorded for the tests. No I/O. *)

module Fake = Gcloud_grpc_fake
module V1 = Gcloud_proto_bigquery_storage.V1
module Code = Gcloud_grpc.Code

type clock = { now : unit -> float; after : float -> (unit -> unit) -> unit }

type fault =
  | Status of Code.t * string * Gcloud_runtime.Details.t list
  | Goaway  (** GOAWAY NO_ERROR, then the call ends UNAVAILABLE. *)
  | Close  (** The connection closed, without GOAWAY. *)
  | Reset of int  (** RST_STREAM with this code. *)
  | Stall  (** Nothing more. *)

type read = {
  fs : Fake.Stream.t;
  server : Fake.t;
  time : float;
  stream : string;
  offset : int;
  params : string option;  (** x-goog-request-params. *)
  mutable blocks : int;  (** Blocks sent. *)
}

type t = {
  clock : clock;
  avro_schema : string;
  mutable streams : (string * string array) list;
      (** Each stream's rows, encoded. *)
  mutable block_rows : int;
  mutable throttle : int;
  mutable faults : (string * int * fault) list;
      (** On the next call of the stream, after so many blocks. *)
  mutable unary_failures : (Code.t * string) list;
  mutable sessions :
    (float * V1.CreateReadSessionRequest.t * string option) list;
      (** With x-goog-request-params, newest first. *)
  mutable reads : read list;  (** Newest first. *)
  mutable splits : (float * V1.SplitReadStreamRequest.t * string option) list;
}

let table = "projects/p/datasets/d/tables/t"
let session_name = "projects/p/locations/us/sessions/s1"

let create ?(block_rows = 10) clock ~avro_schema ~streams =
  {
    clock;
    avro_schema;
    streams =
      List.mapi
        (fun i rows -> (Printf.sprintf "%s/streams/st%d" session_name i, rows))
        streams;
    block_rows;
    throttle = 0;
    faults = [];
    unary_failures = [];
    sessions = [];
    reads = [];
    splits = [];
  }

let decode f s = f (Ocaml_protoc_plugin.Reader.create s)
let encode w = Ocaml_protoc_plugin.Writer.contents w
let params fs = Fake.Stream.header fs "x-goog-request-params"

(* A unary call: its request once the client half-closed. *)
let unary t fs f =
  Fake.Stream.on_end fs (fun () ->
      match t.unary_failures with
      | (code, message) :: rest ->
          t.unary_failures <- rest;
          Fake.Stream.finish ~message fs code
      | [] -> (
          match Fake.Stream.messages fs with
          | [ m ] -> f m
          | _ -> Fake.Stream.finish fs Code.Invalid_argument))

let create_read_session t fs =
  unary t fs (fun m ->
      let r = decode V1.CreateReadSessionRequest.from_proto_exn m in
      t.sessions <- (t.clock.now (), r, params fs) :: t.sessions;
      let requested =
        match r.read_session with Some s -> s.table | None -> ""
      in
      if requested <> table then
        Fake.Stream.finish fs Code.Not_found
          ~message:("Not found: Table " ^ requested)
      else
        let n =
          if r.max_stream_count > 0 then
            min r.max_stream_count (List.length t.streams)
          else List.length t.streams
        in
        let streams = List.filteri (fun i _ -> i < n) t.streams in
        let s =
          V1.ReadSession.make ~name:session_name ~table ~data_format:AVRO
            ~schema:(`Avro_schema t.avro_schema)
            ~expire_time:{ seconds = 1_700_000_000 + 21_600; nanos = 0 }
            ~streams:(List.map fst streams)
            ~estimated_row_count:
              (List.fold_left (fun n (_, r) -> n + Array.length r) 0 streams)
            ()
        in
        Fake.Stream.send fs (encode (V1.ReadSession.to_proto s));
        Fake.Stream.finish fs Code.Ok)

let response t rows ~offset ~total ~n =
  let b = Buffer.create 256 in
  for i = offset to offset + n - 1 do
    Buffer.add_string b rows.(i)
  done;
  let progress =
    V1.StreamStats.Progress.make
      ~at_response_start:(float offset /. float (max 1 total))
      ~at_response_end:(float (offset + n) /. float (max 1 total))
      ()
  in
  V1.ReadRowsResponse.make
    ~rows:
      (`Avro_rows
         (V1.AvroRows.make ~serialized_binary_rows:(Buffer.to_bytes b) ()))
    ~row_count:n ~stats:(Some progress)
    ?throttle_state:(if t.throttle > 0 then Some t.throttle else None)
    ()

let take_fault t stream =
  match List.partition (fun (s, _, _) -> s = stream) t.faults with
  | (_, k, f) :: mine, others ->
      t.faults <- mine @ others;
      Some (k, f)
  | [], _ -> None

let apply t r fault =
  match fault with
  | Status (code, message, details) ->
      Fake.Stream.finish ~message ~details r.fs code
  | Goaway ->
      Fake.goaway r.server ~last_stream:(Fake.Stream.id r.fs) ~code:0;
      Fake.Stream.finish r.fs Code.Unavailable
        ~message:"The service is currently unavailable."
  | Close -> Fake.close r.server
  | Reset code -> Fake.Stream.reset r.fs code
  | Stall -> ignore t

let read_rows t server fs =
  Fake.Stream.on_end fs (fun () ->
      match Fake.Stream.messages fs with
      | [ m ] -> (
          let req = decode V1.ReadRowsRequest.from_proto_exn m in
          let r =
            {
              fs;
              server;
              time = t.clock.now ();
              stream = req.read_stream;
              offset = req.offset;
              params = params fs;
              blocks = 0;
            }
          in
          t.reads <- r :: t.reads;
          match List.assoc_opt req.read_stream t.streams with
          | None ->
              Fake.Stream.finish fs Code.Not_found
                ~message:("Not found: stream " ^ req.read_stream)
          | Some rows ->
              let total = Array.length rows in
              if req.offset < 0 || req.offset > total then
                Fake.Stream.finish fs Code.Out_of_range
                  ~message:"offset out of range"
              else
                let fault = take_fault t req.read_stream in
                let rec go offset =
                  match fault with
                  | Some (k, f) when r.blocks = k -> apply t r f
                  | _ ->
                      if offset >= total then Fake.Stream.finish fs Code.Ok
                      else
                        let n = min t.block_rows (total - offset) in
                        Fake.Stream.send fs
                          (encode
                             (V1.ReadRowsResponse.to_proto
                                (response t rows ~offset ~total ~n)));
                        r.blocks <- r.blocks + 1;
                        go (offset + n)
                in
                go req.offset)
      | _ -> Fake.Stream.finish fs Code.Invalid_argument)

let split_read_stream t fs =
  unary t fs (fun m ->
      let r = decode V1.SplitReadStreamRequest.from_proto_exn m in
      t.splits <- (t.clock.now (), r, params fs) :: t.splits;
      match List.assoc_opt r.name t.streams with
      | Some rows when Array.length rows >= 2 ->
          let k =
            max 1
              (min
                 (Array.length rows - 1)
                 (int_of_float (r.fraction *. float (Array.length rows))))
          in
          let k = if r.fraction <= 0. then Array.length rows / 2 else k in
          let p = r.name ^ "-p" and q = r.name ^ "-r" in
          t.streams <-
            t.streams
            @ [
                (p, Array.sub rows 0 k);
                (q, Array.sub rows k (Array.length rows - k));
              ];
          Fake.Stream.send fs
            (encode
               (V1.SplitReadStreamResponse.to_proto
                  (V1.SplitReadStreamResponse.make ~primary_stream:p
                     ~remainder_stream:q ())));
          Fake.Stream.finish fs Code.Ok
      | _ ->
          Fake.Stream.send fs
            (encode
               (V1.SplitReadStreamResponse.to_proto
                  (V1.SplitReadStreamResponse.make ())));
          Fake.Stream.finish fs Code.Ok)

let handle t server fs =
  match Fake.Stream.path fs with
  | "/google.cloud.bigquery.storage.v1.BigQueryRead/CreateReadSession" ->
      create_read_session t fs
  | "/google.cloud.bigquery.storage.v1.BigQueryRead/ReadRows" ->
      read_rows t server fs
  | "/google.cloud.bigquery.storage.v1.BigQueryRead/SplitReadStream" ->
      split_read_stream t fs
  | _ -> Fake.Stream.finish fs Code.Unimplemented

let reads t = List.rev t.reads
let sessions t = List.rev t.sessions
let stream_names t = List.map fst t.streams
