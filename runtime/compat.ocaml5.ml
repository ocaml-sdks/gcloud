type lock = Mutex.t

let lock = Mutex.create

let locked m f =
  Mutex.lock m;
  Fun.protect ~finally:(fun () -> Mutex.unlock m) f
