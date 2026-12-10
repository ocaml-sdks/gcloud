type config = {
  initial : float;
  multiplier : float;
  jitter : float;
  max : float;
}

let default_config =
  { initial = 1.; multiplier = 1.6; jitter = 0.2; max = 120. }

type t = { config : config; mutable current : float; mutable failures : int }

let create config =
  if
    not
      (config.initial > 0. && config.multiplier >= 1.
      && config.max >= config.initial)
  then invalid_arg "Gcloud_grpc.Backoff.create: bad configuration";
  { config; current = config.initial; failures = 0 }

let failed t ~random =
  let c = t.config in
  let d = t.current *. (1. +. (c.jitter *. ((2. *. random) -. 1.))) in
  t.current <- Float.min c.max (t.current *. c.multiplier);
  t.failures <- t.failures + 1;
  Float.max 0. d

let succeeded t =
  t.current <- t.config.initial;
  t.failures <- 0

let failures t = t.failures
