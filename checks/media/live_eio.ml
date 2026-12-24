(* The live media checks (scenarios.ml) with Gcloud_eio. *)

let events = ref []

(* The hosts requests went to (printed at the end: the regional endpoint
   with GCLOUD_CHECK_LOCATION). *)
let hosts = ref []

let host = function
  | Openapi_runner.Log.Request { url; _ } -> (
      match Gcloud_runtime.parse_url url with
      | Some u when not (List.mem u.host !hosts) -> hosts := u.host :: !hosts
      | _ -> ())
  | _ -> ()

let () =
  at_exit (fun () ->
      Printf.printf "hosts: %s\n" (String.concat " " (List.sort compare !hosts)))

let () =
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let conn =
    Gcloud_eio.make ~sw ~net:(Eio.Stdenv.net env) ~clock:(Eio.Stdenv.clock env)
      ()
  in
  let client =
    Gcloud_eio.Client.default
      ?location:
        (match Sys.getenv_opt "GCLOUD_CHECK_LOCATION" with
        | Some "" -> None
        | l -> l)
      ~log:(fun e ->
        events := e :: !events;
        host e)
      conn
  in
  let module S = Media_scenarios_live.Make (struct
    type 'a io = 'a
    type nonrec client = Gcloud_eio.Client.t

    let name = "eio"
    let client = client
    let return x = x
    let bind x f = f x
    let catch = Gcloud_eio.Io.catch
    let fail = raise
    let run op = Gcloud_eio.run client op
    let all op = Gcloud_eio.all client op

    module Media = Gcloud_eio.Media

    let stream l =
      let q = ref l in
      Gcloud_eio.Media.Stream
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

    let download_stream d =
      Gcloud_eio.Media.download client d (fun m src ->
          let b = Buffer.create 65536 in
          Eio.Flow.copy src (Eio.Flow.buffer_sink b);
          (m, Buffer.contents b))

    let events () =
      let l = !events in
      events := [];
      l
  end) in
  exit (S.main ())
