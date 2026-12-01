(* Profile.google: what the generator needs to know about an API described
   by a Discovery document, once rewritten by Discovery: groups are
   resources, names are the methods' (getIamPolicy: get_iam_policy),
   operations carry their API's root URL, reserved-expansion path
   parameters keep their slashes, and some string formats have types of
   their own. *)

module Profile = Cloudflare_gen.Profile

let str = Profile.str
let code = Cloudflare_gen.Markdown_odoc.code_span
let rt = "Gcloud_runtime"

(* The types of string formats (PLAN 6.7). [google-datetime],
   [google-duration], [google-fieldmask], [date-time] and [date] stay
   strings for now: giving them a type is a case here. *)
let formats ~typ ~format : Profile.scalar option =
  match (typ, format) with
  | "string", "int64" ->
      Some
        {
          ocaml = "int64";
          codec = rt ^ ".int64_string";
          to_text = "Stdlib.Int64.to_string";
          zero = Some "0L";
        }
  | "string", "uint64" ->
      Some
        {
          ocaml = "int64";
          codec = rt ^ ".uint64_string";
          to_text = rt ^ ".uint64_to_string";
          zero = Some "0L";
        }
  | "string", "byte" ->
      Some
        {
          ocaml = "string";
          codec = rt ^ ".base64";
          to_text = rt ^ ".base64_encode";
          zero = Some "\"\"";
        }
  | _ -> None

let google =
  {
    Profile.default with
    runtime = rt;
    runtime_library = "gcloud.runtime";
    generator = "gcloud-gen";
    api = "a Google API";
    spec = "its Discovery document";
    group = (fun ~path:_ -> str "x-google-resource");
    method_name = (fun ~group:_ ~path:_ ~methods:_ -> str "x-google-method");
    (* Pages (pageToken, nextPageToken) are left to Phase 3: list methods
       return their response as it is. Where their items are is in
       x-google-pages. *)
    pages = [];
    link_pages = [];
    docs =
      (fun o ->
        (match str "operationId" o with
          | Some id -> [ "{b Method:} " ^ code id ^ "." ]
          | None -> [])
        @ (match Profile.strings "x-google-scopes" o with
          | [] -> []
          | l ->
              [
                "{b OAuth scopes} (any of){b :} "
                ^ String.concat ", " (List.map code l)
                ^ ".";
              ])
        @
        match Profile.member "x-google-pages" o with
        | Some p -> (
            match (str "items" p, str "token" p) with
            | Some items, Some token ->
                [
                  Printf.sprintf
                    "{b Pages:} the items are in %s; the next page is the \
                     [nextPageToken] as [pageToken] (%s)."
                    (code items)
                    (if token = "query" then "a query parameter"
                     else "a member of the request body");
                ]
            | _ -> [])
        | None -> []);
    base_url =
      (fun ~spec _ ->
        match Profile.member "servers" spec with
        | Some (`List (s :: _)) -> str "url" s
        | _ -> None);
    reserved_paths = true;
    formats;
  }

(* For one API: its name in the headers of generated files. *)
let for_api (d : Discovery.t) =
  {
    google with
    api = Printf.sprintf "%s (%s:%s)" d.title d.name d.version;
    spec = Printf.sprintf "its Discovery document (revision %s)" d.revision;
  }
