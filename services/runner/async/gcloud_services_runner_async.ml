include Gcloud_async.Runner

let on_failure f cleanup =
  catch f (fun e ->
      bind (catch (fun () -> cleanup e) (fun _ -> return ())) (fun () -> fail e))

let default_project = Gcloud_async.Client.project
