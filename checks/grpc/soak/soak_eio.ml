(* The soak check (scenario.ml) with Eio. Each part runs in a switch of
   its own (with_scope): the cleanup's survives the run's failure. *)

let () =
  Eio_main.run @@ fun env ->
  (* The token client's switch, for the whole run. *)
  Eio.Switch.run @@ fun main_sw ->
  let net = Eio.Stdenv.net env and clock = Eio.Stdenv.clock env in
  let current = ref None in
  let sw () =
    match !current with Some sw -> sw | None -> invalid_arg "no switch"
  in
  let module S = Soak_scenario.Scenario.Make (struct
    include Gcloud_grpc_eio

    let return x = x
    let bind x f = f x
    let fail = raise
    let catch f h = try f () with e -> h e
    let name = "eio"

    type auth = Gcloud_eio.Auth.credentials

    let auth () =
      match
        Gcloud_eio.Auth.default
          (Gcloud_eio.http (Gcloud_eio.make ~sw:main_sw ~net ~clock ()))
          ()
      with
      | Ok c -> c
      | Error e -> raise (Gcloud_runtime.Error (Gcloud_runtime.Auth e))

    let credentials_of c = Gcloud_grpc_eio.credentials_of c

    let token_expiry c =
      match Gcloud_eio.Auth.token c with
      | Ok (t : Gcloud_auth.token) -> t.expiry
      | Error _ -> None

    let channel ~on_event ~credentials host =
      Gcloud_grpc_eio.Channel.create ~on_event ~credentials
        (Gcloud_grpc_eio.scope ~sw:(sw ()) ~net ~clock)
        host

    let sleep d = Eio.Time.sleep clock d
    let all l = Eio.Fiber.all l

    let with_scope f =
      let outer = !current in
      Fun.protect
        ~finally:(fun () -> current := outer)
        (fun () ->
          Eio.Switch.run (fun sw ->
              current := Some sw;
              f ()))

    module Sub = Gcloud_pubsub_grpc_eio

    let sub f = f ~sw:(sw ())

    module Bqs = Gcloud_bigquery_storage_eio

    let bqs f = f ~sw:(sw ())
  end) in
  let code = S.main () in
  if code <> 0 then exit code
