let units =
  [
    (1e9, 'n');
    (1e6, 'u');
    (1e3, 'm');
    (1., 'S');
    (1. /. 60., 'M');
    (1. /. 3600., 'H');
  ]

let to_header seconds =
  let rec pick = function
    | [] -> "99999999H"
    | (scale, unit) :: rest ->
        let v = Float.ceil (Float.max seconds 0. *. scale) in
        if v < 1e8 then Printf.sprintf "%.0f%c" (Float.max v 1.) unit
        else pick rest
  in
  pick units

let of_header s =
  let n = String.length s in
  if n < 2 || n > 9 then None
  else
    let digits = String.sub s 0 (n - 1) in
    if not (String.for_all (function '0' .. '9' -> true | _ -> false) digits)
    then None
    else
      match List.find_opt (fun (_, u) -> u = s.[n - 1]) units with
      | None -> None
      | Some (scale, _) -> Some (float_of_string digits /. scale)
