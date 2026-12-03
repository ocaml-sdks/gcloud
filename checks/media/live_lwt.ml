(* The live media checks (scenarios.ml) with Gcloud_lwt (curl backend). *)

let events = ref []

(* The hosts requests went to (printed at the end: the regional endpoint
   with GCLOUD_CHECK_LOCATION). *)
let hosts = ref []

let host = function
  | Openapi_runtime.Log.Request { url; _ } -> (
      match Gcloud_runtime.parse_url url with
      | Some u when not (List.mem u.host !hosts) -> hosts := u.host :: !hosts
      | _ -> ())
  | _ -> ()

let () =
  at_exit (fun () ->
      Printf.printf "hosts: %s\n" (String.concat " " (List.sort compare !hosts)))

let () =
  let client =
    Lwt_main.run
      (Gcloud_lwt.Client.default
         ?location:
           (match Sys.getenv_opt "GCLOUD_CHECK_LOCATION" with
           | Some "" -> None
           | l -> l)
         ~log:(fun e ->
           events := e :: !events;
           host e)
         ())
  in
  let module S = Media_scenarios_live.Make (struct
    type 'a io = 'a Lwt.t
    type nonrec client = Gcloud_lwt.Client.t

    let name = "lwt"
    let client = client
    let return = Lwt.return
    let bind = Lwt.bind
    let catch = Lwt.catch
    let fail = Lwt.fail
    let run ?idempotent op = Gcloud_lwt.run ?idempotent client op
    let all op = Gcloud_lwt.all client op

    module Media = Gcloud_lwt.Media

    let stream l = Gcloud_lwt.Media.of_stream (Lwt_stream.of_list l)

    let download_stream d =
      Lwt.bind (Gcloud_lwt.Media.download client d) (fun (m, body) ->
          Lwt.map (fun l -> (m, String.concat "" l)) (Lwt_stream.to_list body))

    let events () =
      let l = !events in
      events := [];
      l
  end) in
  exit (Lwt_main.run (S.main ()))
