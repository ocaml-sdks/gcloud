(* The scenarios with Gcloud_bigquery_async, and its pipe of rows when a
   page fails. *)

open Async_kernel

let retry =
  { Openapi_runtime.Retry.default with initial_delay = 0.01; max_delay = 0.01 }

let client ~base_url =
  Gcloud_async.Client.make ~base_url ~timeout:10. ~retry
    Gcloud_runtime.Anonymous

module S = Bigquery_scenarios.Scenarios.Make (struct
  type 'a io = 'a Deferred.t
  type client = Gcloud_async.Client.t

  let name = "Async"
  let client = client
  let return = Deferred.return
  let bind x f = Deferred.bind x ~f
  let catch = Gcloud_async.Io.catch

  module Bq = Gcloud_bigquery_async

  let rows bq page =
    Deferred.map
      (Pipe.to_list (Gcloud_bigquery_async.rows bq page))
      ~f:(fun l -> List.map (function Ok r -> r | Error e -> raise e) l)
end)

(* A page failing: the reader gets the rows before it, then the error. *)
let failing_page server =
  print_endline "== Async: the pipe of rows, a page failing";
  Fake_api.set_handler server (fun r ->
      if String.length r.target > 0 && r.meth = "POST" then
        Fake_api.json
          {|{"jobReference":{"projectId":"p","jobId":"j1"},"jobComplete":true,"schema":{"fields":[{"name":"n","type":"INTEGER"}]},"rows":[{"f":[{"v":"1"}]}],"pageToken":"A"}|}
      else
        Fake_api.json ~status:403
          {|{"error":{"code":403,"message":"no","status":"PERMISSION_DENIED"}}|});
  let bq =
    Gcloud_bigquery_async.v ~project:"p"
      (client ~base_url:(Fake_api.base_url server))
  in
  Deferred.bind (Gcloud_bigquery_async.query bq "SELECT 1") ~f:(fun r ->
      Deferred.map
        (Pipe.to_list (Gcloud_bigquery_async.rows bq r.page))
        ~f:
          (List.iter (function
            | Ok row ->
                Printf.printf "  Ok %s\n"
                  (Format.asprintf "%a" Gcloud_bigquery.Row.pp row)
            | Error e -> Printf.printf "  Error %s\n" (Printexc.to_string e))))

let () =
  let server = Fake_api.start () in
  Async_unix.Thread_safe.block_on_async_exn (fun () ->
      Deferred.bind (S.main server) ~f:(fun () -> failing_page server));
  Fake_api.stop server
