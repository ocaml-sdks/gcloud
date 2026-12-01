open Async_kernel

module Io = struct
  include Cloudflare_async.Io

  (* Deferreds cannot be cancelled. *)
  let protect x = x

  (* Callers share the refresh in flight. *)
  type mutex = unit

  let mutex () = ()
  let with_lock () f = f ()
end

module Auth = Gcloud_auth.Make (Io)

let result f =
  Deferred.map (Monitor.try_with ~extract_exn:true f) ~f:(function
    | Ok v -> Ok v
    | Error (Cloudflare_runtime.Error e) -> Error e
    | Error e -> raise e)

let http ?timeout ?log ?user_agent ?(now = Unix.gettimeofday) () =
  Auth.make_http ~now ~run:(fun ~timeout:t ~retry op ->
      let timeout = match t with Some _ -> t | None -> timeout in
      result (fun () ->
          Cloudflare_async.run ?timeout ~retry ?log
            ~auth:
              (Gcloud_runtime.runner_auth ?user_agent Gcloud_runtime.Anonymous)
            op))

module Client = struct
  type credentials =
    | Static of Gcloud_runtime.auth
    | Provider of Auth.credentials

  type t = { runner : Cloudflare_async.Client.t; credentials : credentials }

  let make ?base_url ?timeout ?(retry = Gcloud_runtime.retry) ?log ?user_agent
      auth =
    {
      runner =
        Cloudflare_async.Client.make ?base_url ?timeout ~retry ?log
          (Gcloud_runtime.runner_auth ?user_agent auth);
      credentials = Static auth;
    }

  let of_credentials ?base_url ?timeout ?(retry = Gcloud_runtime.retry) ?log
      ?user_agent c =
    {
      runner =
        Cloudflare_async.Client.make ?base_url ?timeout ~retry ?log
          (Gcloud_runtime.runner_auth ?user_agent Gcloud_runtime.Anonymous);
      credentials = Provider c;
    }
end

let run ?timeout (client : Client.t) op =
  let send op =
    result (fun () -> Cloudflare_async.Client.run ?timeout client.runner op)
  in
  let finish = function
    | Ok v -> v
    | Error e -> raise (Gcloud_runtime.Error e)
  in
  match client.credentials with
  | Static auth ->
      Deferred.map
        (send (Gcloud_runtime.authorize auth op))
        ~f:(fun r -> finish (Result.map_error Gcloud_runtime.of_runner_error r))
  | Provider c ->
      Deferred.map
        (Auth.authorize c (fun headers ->
             send (Gcloud_runtime.with_headers headers op)))
        ~f:finish
