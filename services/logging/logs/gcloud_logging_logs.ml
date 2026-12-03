module L = Gcloud_logging

let severity : Logs.level -> L.Severity.t = function
  | App -> Default
  | Error -> Error
  | Warning -> Warning
  | Info -> Info
  | Debug -> Debug

let trace = Logs.Tag.def "trace" Format.pp_print_string
let span_id = Logs.Tag.def "span_id" Format.pp_print_string

let labels =
  Logs.Tag.def "labels"
    (Format.pp_print_list (fun ppf (k, v) -> Format.fprintf ppf "%s=%s" k v))

let with_trace ?span_id:s t =
  let set = Logs.Tag.add trace t Logs.Tag.empty in
  match s with Some s -> Logs.Tag.add span_id s set | None -> set

let entry ?(src_label = "logs_src") ?timestamp src level ?header
    ?(tags = Logs.Tag.empty) msg =
  let name = Logs.Src.name src in
  let src_labels = if src == Logs.default then [] else [ (src_label, name) ] in
  let tag_labels =
    Logs.Tag.fold
      (fun (Logs.Tag.V (d, v)) acc ->
        let n = Logs.Tag.name d in
        if n = Logs.Tag.name trace || n = Logs.Tag.name span_id then acc
        else if n = Logs.Tag.name labels then acc
        else (n, Format.asprintf "%a" (Logs.Tag.printer d) v) :: acc)
      tags []
  in
  let explicit = Option.value (Logs.Tag.find labels tags) ~default:[] in
  let text = match header with Some h -> h ^ " " ^ msg | None -> msg in
  L.Entry.make ~severity:(severity level)
    ~labels:(src_labels @ List.rev tag_labels @ explicit)
    ?timestamp ?trace:(Logs.Tag.find trace tags)
    ?span_id:(Logs.Tag.find span_id tags)
    (Text text)

let reporter ?src_label ?(now = fun () -> None) emit =
  let report src level ~over k msgf =
    msgf (fun ?header ?tags fmt ->
        Format.kasprintf
          (fun msg ->
            (try
               emit
                 (entry ?src_label ?timestamp:(now ()) src level ?header ?tags
                    msg)
             with _ -> ());
            over ();
            k ())
          fmt)
  in
  { Logs.report }

let stdout_reporter ?src_label ?project ?out () =
  reporter ?src_label (L.Structured.print ?project ?out)
