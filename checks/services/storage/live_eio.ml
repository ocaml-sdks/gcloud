(* The live storage checks (storage_live.ml) with Gcloud_storage_eio. *)

let events = ref []

let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let conn =
    Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
      ()
  in
  let module S = Storage_live.Make (struct
    type 'a io = 'a
    type client = Gcloud_eio.Client.t

    let name = "eio"

    let client () =
      Gcloud_eio.Client.default ~log:(fun e -> events := e :: !events) conn

    let return x = x
    let bind x f = f x
    let catch = Gcloud_eio.Io.catch

    module St = Gcloud_storage_eio

    let run c op = Gcloud_eio.run c op
    let all c op = Gcloud_eio.all c op

    let stream l =
      let q = ref l in
      Gcloud_storage_eio.Stream
        {
          read =
            (fun () ->
              match !q with
              | [] -> None
              | x :: r ->
                  q := r;
                  Some x);
          length = None;
        }

    let get_stream c ~bucket ~name =
      Gcloud_storage_eio.get_flow c ~bucket ~name (fun _ src ->
          let b = Buffer.create 65536 in
          Eio.Flow.copy src (Eio.Flow.buffer_sink b);
          Buffer.contents b)

    let names s =
      List.of_seq
        (Seq.map Storage_live.entry_name (Gcloud_storage_eio.to_seq s))

    let events () =
      let l = !events in
      events := [];
      l
  end) in
  exit (S.main ())
