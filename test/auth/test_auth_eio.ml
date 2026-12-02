(* Auth_scenarios with Gcloud_eio. *)

let conn = ref None

module S = Auth_scenarios.Make (struct
  module Io = Gcloud_eio.Io
  module Auth = Gcloud_eio.Auth

  let http ~now = Gcloud_eio.http ~timeout:10. ~now (Option.get !conn)

  let call c ~base =
    let client =
      Gcloud_eio.Client.of_credentials ~retry:Openapi_runtime.Retry.none c
        (Option.get !conn)
    in
    try
      Ok
        (Gcloud_eio.run client
           (Gcloud_runtime.make ~meth:`GET ~base_url:base ~path:"/api"
              ~response:Gcloud_runtime.Text ()))
    with Gcloud_runtime.Error e -> Error e

  let post c ~base body =
    let client =
      Gcloud_eio.Client.of_credentials ~retry:Openapi_runtime.Retry.none c
        (Option.get !conn)
    in
    try
      Ok
        (Gcloud_eio.run client
           (Gcloud_runtime.make ~meth:`POST ~base_url:base ~path:"/api"
              ~body:
                (Raw_body { content_type = "application/json"; data = body })
              ~response:Gcloud_runtime.Text ()))
    with Gcloud_runtime.Error e -> Error e

  let all l = Eio.Fiber.List.map (fun f -> f ()) l
end)

(* A refresh cancelled midway: the caller waiting behind it refreshes in
   turn, and the cache keeps working. *)
let cancellation () =
  print_endline "== Eio: a refresh cancelled midway";
  let calls = ref 0 in
  let started, set_started = Eio.Promise.create () in
  let never, _ = Eio.Promise.create () in
  let c =
    Gcloud_eio.Auth.credentials
      ~now:(fun () -> 0.)
      ~describe:"test"
      (fun () ->
        incr calls;
        if !calls = 1 then (
          Eio.Promise.resolve set_started ();
          Eio.Promise.await never)
        else
          Ok { Gcloud_auth.token = Printf.sprintf "t%d" !calls; expiry = None })
  in
  let show = function
    | Ok (t : Gcloud_auth.token) -> t.token
    | Error _ -> "error"
  in
  Eio.Switch.run (fun sw ->
      let second = ref "?" in
      let first =
        Eio.Fiber.first
          (fun () -> show (Gcloud_eio.Auth.token c))
          (fun () ->
            Eio.Promise.await started;
            Eio.Fiber.fork ~sw (fun () ->
                second := show (Gcloud_eio.Auth.token c));
            Eio.Fiber.yield ();
            "cancelled")
      in
      Eio.Fiber.yield ();
      Printf.printf "first: %s; second: %s; then: %s; refreshes: %d\n" first
        !second
        (show (Gcloud_eio.Auth.token c))
        !calls)

let () =
  let server = Fake_server.start () in
  Eio_main.run (fun env ->
      conn :=
        Some
          (Gcloud_eio.conn ~net:(Eio.Stdenv.net env)
             ~clock:(Eio.Stdenv.clock env) ());
      S.main server;
      cancellation ());
  Fake_server.stop server
