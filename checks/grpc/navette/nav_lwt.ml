(* The services over Gcloud_grpc_navette_lwt, as gcloud-services-grpc-lwt
   and gcloud-bigquery-storage-lwt make them over Gcloud_grpc_lwt. *)

module Sub =
  Gcloud_pubsub_grpc.Make
    (struct
      include Gcloud_grpc_lwt.Runner

      type 'a scoped = 'a

      let scoped f = f ()
    end)
    (Gcloud_grpc_navette_lwt)

module Bqs =
  Gcloud_bigquery_storage.Make
    (struct
      include Gcloud_grpc_lwt.Runner

      type 'a scoped = 'a

      let scoped f = f ()
      let with_scope f = f ()
      let on_release () _ = ()
    end)
    (Gcloud_grpc_navette_lwt)
