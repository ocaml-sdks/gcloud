(* The instances (Gcloud_pubsub_lwt, _eio, _async) over HTTP, against
   Fake_pubsub behind Fake_api, in real time: the requests as sent (paths,
   bodies), the publisher and the subscriber loop end to end, an
   exactly-once ack refused, errors. The output is the same for every
   runner. *)

module G = Gcloud_runtime
module Ps = Gcloud_pubsub

module type T = sig
  include Ps.S

  val client : base_url:string -> client
  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val catch : (unit -> 'a io) -> (exn -> 'a io) -> 'a io
  val sleep : float -> unit io
  val use : 'a scoped -> 'a

  val topic_names : project:string -> page_size:int -> client -> string list io
  (** Through the instance's stream. *)
end

(* Fake_pubsub over HTTP; the model lives in the server's domain. *)
let handler model (r : Fake_api.request) =
  let path, query =
    match String.index_opt r.target '?' with
    | None -> (r.target, [])
    | Some i ->
        ( String.sub r.target 0 i,
          List.filter_map
            (fun kv ->
              match String.index_opt kv '=' with
              | Some j ->
                  Some
                    ( String.sub kv 0 j,
                      String.sub kv (j + 1) (String.length kv - j - 1) )
              | None -> None)
            (String.split_on_char '&'
               (String.sub r.target (i + 1) (String.length r.target - i - 1)))
        )
  in
  let status, body =
    Ps_scenarios.Fake_pubsub.handle model ~now:(Unix.gettimeofday ())
      ~meth:r.meth ~path ~query ~body:r.body
  in
  Fake_api.json ~status body

module Make (P : T) = struct
  let ( let* ) = P.bind
  let pr fmt = Printf.printf (fmt ^^ "\n%!")
  let project = "p"

  let attempt f =
    P.catch
      (fun () -> P.bind (f ()) (fun v -> P.return (Ok v)))
      (fun e -> P.return (Error e))

  let describe = function
    | Ok _ -> "ok"
    | Error e when Ps.is_not_found e -> "NOT_FOUND"
    | Error e when Ps.is_already_exists e -> "ALREADY_EXISTS"
    | Error e -> Printexc.to_string e

  let rec until ?(limit = 100) pred =
    if pred () || limit = 0 then P.return ()
    else
      let* () = P.sleep 0.05 in
      until ~limit:(limit - 1) pred

  let main server =
    Fake_api.set_handler server (handler (Ps_scenarios.Fake_pubsub.create ()));
    let c = P.client ~base_url:(Fake_api.base_url server) in
    let* r = attempt (fun () -> P.create_topic c "t") in
    pr "== no project: %s" (describe r);
    let* _ = P.create_topic ~project ~labels:[ ("a", "b") ] c "t" in
    let* _ = P.create_topic ~project c "u" in
    let* _ = P.create_subscription ~project ~ack_deadline:10 c ~topic:"t" "s" in
    let* _ =
      P.create_subscription ~project ~exactly_once:true c ~topic:"t" "eo"
    in
    let* l = P.topic_names ~project ~page_size:1 c in
    pr "topics, by the stream, pages of 1: %s" (String.concat " " l);
    Fake_api.clear server;
    let* ids =
      P.publish ~project c "t"
        [ Ps.outgoing ~attributes:[ ("k", "v") ] ~ordering_key:"o" "\x00\xff" ]
    in
    (match Fake_api.requests server with
    | [ r ] ->
        pr "publish: %s %s %s -> %s" r.meth r.target r.body
          (String.concat "," ids)
    | _ -> pr "publish: not one request");
    pr "== publisher";
    let p = P.use (P.Publisher.create ~project c "t") in
    let ps =
      List.init 20 (fun i ->
          P.Publisher.publish p
            (Ps.outgoing
               ~ordering_key:
                 (match i mod 3 with 0 -> "" | 1 -> "a" | _ -> "b")
               (Printf.sprintf "m%02d" i)))
    in
    let* () = P.Publisher.close p in
    let rec ids acc = function
      | [] -> P.return (List.rev acc)
      | p :: l ->
          let* id = P.await p in
          ids (id :: acc) l
    in
    let* l = ids [] ps in
    pr "20 published, distinct ids: %d" (List.length (List.sort_uniq compare l));
    pr "== subscriber";
    let seen = Hashtbl.create 32 in
    let s =
      P.use
        (P.Subscriber.start ~project c "s" (fun m ->
             Hashtbl.replace seen m.data ();
             P.return ()))
    in
    let* () = until (fun () -> Hashtbl.length seen >= 21) in
    let* () = P.Subscriber.stop s in
    let st = P.Subscriber.stats s in
    pr "received %d distinct (%d deliveries), acked %d" (Hashtbl.length seen)
      st.received st.acked;
    let* left = P.pull ~project ~return_immediately:true c "s" in
    pr "left: %d" (List.length left);
    pr "== exactly-once";
    let* ms = P.pull ~project ~max_messages:1 c "eo" in
    let ack_ids = List.map (fun (m : Ps.message) -> m.ack_id) ms in
    let* f = P.ack ~project c "eo" ack_ids in
    let* f' = P.ack ~project c "eo" ack_ids in
    let* f'' = P.modify_ack_deadline ~project c "eo" ~seconds:30 ack_ids in
    let show l =
      String.concat ","
        (List.map
           (fun (_, f) ->
             match f with
             | Ps.Invalid_ack_id -> "invalid"
             | Transient s -> s
             | Other_failure s -> s)
           l)
    in
    pr "ack: [%s], again: [%s], modack: [%s]" (show f) (show f') (show f'');
    pr "== errors";
    let* r = attempt (fun () -> P.get_topic ~project c "nope") in
    let* r' = attempt (fun () -> P.publish_one ~project c "nope" "x") in
    pr "get: %s, publish: %s" (describe r) (describe r');
    let s =
      P.use (P.Subscriber.start ~project c "nope" (fun _ -> P.return ()))
    in
    let* r = attempt (fun () -> P.Subscriber.wait s) in
    pr "subscriber on a missing subscription: %s" (describe r);
    let* () = P.delete_subscription ~project c "s" in
    let* () = P.delete_subscription ~project c "eo" in
    let* () = P.delete_topic ~project c "t" in
    let* () = P.delete_topic ~project c "u" in
    let* b = P.topic_exists ~project c "t" in
    pr "deleted: %b" (not b);
    P.return ()
end
