(* Gcloud_pubsub.Batching alone: no runner, no time. *)

module B = Gcloud_pubsub.Batching

let pr fmt = Printf.printf (fmt ^^ "\n%!")

let added = function
  | B.Added { timer = Some id } -> Printf.sprintf "added (timer %d)" id
  | Added { timer = None } -> "added"
  | Refused e -> "refused: " ^ Printexc.to_string e

let show (b : string B.batch) =
  Printf.sprintf "[%s] %s (%d bytes)" b.key (String.concat "," b.items) b.bytes

let rec drain t acc =
  match B.next t with Some b -> drain t (b :: acc) | None -> List.rev acc

let () =
  let s =
    {
      B.default with
      max_messages = 3;
      max_bytes = 100;
      max_requests = 2;
      max_pending_bytes = 400;
    }
  in
  let t = B.create s in
  pr "== thresholds";
  List.iter
    (fun (k, size, x) -> pr "%s %d: %s" x size (added (B.add t ~key:k ~size x)))
    [
      ("", 10, "a");
      ("", 10, "b");
      ("", 10, "c");
      ("", 60, "d");
      ("", 60, "e");
      ("", 150, "f");
    ];
  let l = drain t [] in
  pr "sendable (2 requests at most): %s" (String.concat " " (List.map show l));
  B.expire t ~key:"" 1;
  pr "expire a cut batch: nothing more open, in flight %d" (B.in_flight t);
  List.iter (fun b -> ignore (B.finished t b ~ok:true)) l;
  pr "next after both: %s"
    (match B.next t with Some b -> show b | None -> "-");
  pr "== ordering keys";
  let t = B.create s in
  List.iter
    (fun (k, x) -> ignore (B.add t ~key:k ~size:10 x))
    [ ("k", "1"); ("k", "2"); ("k", "3"); ("k", "4"); ("j", "x") ];
  B.flush t;
  let first = drain t [] in
  pr "sendable: %s" (String.concat " " (List.map show first));
  let k1 = List.hd first in
  let dropped = B.finished t k1 ~ok:false in
  pr "k fails: dropped %s; paused %b; pending bytes %d"
    (String.concat "," dropped)
    (B.paused t "k") (B.pending_bytes t);
  pr "k again: %s" (added (B.add t ~key:"k" ~size:10 "5"));
  B.resume t "k";
  pr "resumed: %s" (added (B.add t ~key:"k" ~size:10 "6"));
  pr "== overflow";
  let t = B.create s in
  List.iter
    (fun x -> pr "%s: %s" x (added (B.add t ~key:"" ~size:150 x)))
    [ "p"; "q"; "r" ];
  B.flush t;
  List.iter (fun b -> ignore (B.finished t b ~ok:true)) (drain t []);
  pr "idle after all sent: %b" (B.idle t)

(* Review 2, nit: max_bytes beyond the API's 10 MB request limit is capped
   (sizes only: no data is held). *)
let () =
  pr "== max_bytes capped at 10 MB";
  let t =
    B.create { B.default with max_bytes = 50_000_000; max_messages = 1000 }
  in
  List.iter
    (fun x -> ignore (B.add t ~key:"" ~size:4_000_000 x))
    [ "a"; "b"; "c" ];
  B.flush t;
  pr "3 messages of 4 MB, max_bytes 50 MB: %s"
    (String.concat " " (List.map show (drain t [])))
