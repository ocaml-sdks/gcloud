type config = { interval : float; timeout : float; without_calls : bool }

let default_config = { interval = 30.; timeout = 20.; without_calls = false }

type t = {
  config : config;
  mutable next_ping : float;
  mutable sent : float option; (* the PING waiting for its acknowledgement *)
}

let create config ~now =
  if not (config.interval > 0. && config.timeout > 0.) then
    invalid_arg
      "Gcloud_grpc.Keepalive.create: interval and timeout must be positive";
  { config; next_ping = now +. config.interval; sent = None }

let activity t ~now =
  if t.sent = None then t.next_ping <- now +. t.config.interval

let next_deadline t =
  match t.sent with Some s -> s +. t.config.timeout | None -> t.next_ping

let tick t ~now ~calls =
  match t.sent with
  | Some s -> if now >= s +. t.config.timeout then `Dead else `Nothing
  | None ->
      if now < t.next_ping then `Nothing
      else if calls > 0 || t.config.without_calls then (
        t.sent <- Some now;
        `Ping)
      else (
        t.next_ping <- now +. t.config.interval;
        `Nothing)

let acked t ~now =
  t.sent <- None;
  t.next_ping <- now +. t.config.interval

let outstanding t = t.sent <> None
