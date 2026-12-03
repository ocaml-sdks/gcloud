type lock = unit

let lock () = ()
let locked () f = f ()
