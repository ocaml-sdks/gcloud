(* Storage's objects.insert and objects.get with media, written by hand as
   the generator is to emit them (dev/notes/media.md, "Emission"): the
   metadata request of the method, made by the generated function, and
   the Discovery declarations of its media variant. *)

module S = Gcloud_storage_v1

let insert_media ~bucket ?content_encoding ?if_generation_match
    ?if_generation_not_match ?if_metageneration_match
    ?if_metageneration_not_match ?kms_key_name ?name ?predefined_acl ?projection
    ?user_project ?body () =
  let op =
    S.Objects.insert ~bucket ?content_encoding ?if_generation_match
      ?if_generation_not_match ?if_metageneration_match
      ?if_metageneration_not_match ?kms_key_name ?name ?predefined_acl
      ?projection ?user_project
      ~body:(Option.value body ~default:(S.Object.make ()))
      ()
  in
  (* The generator makes the body optional instead. *)
  let op = if body = None then { op with body = None } else op in
  let bucket = Gcloud_runtime.path_segment bucket in
  Gcloud_media.upload
    ~simple_path:("/upload/storage/v1/b/" ^ bucket ^ "/o")
    ~resumable_path:("/resumable/upload/storage/v1/b/" ^ bucket ^ "/o")
    ~accept:[ "*/*" ] ~crc32c_header:true op

let get_media ~bucket ~object_ ?generation ?if_generation_match
    ?if_generation_not_match ?if_metageneration_match
    ?if_metageneration_not_match ?user_project () =
  Gcloud_media.download ~pin:Gcloud_media.storage_generation
    (S.Objects.get ~bucket ~object_ ?generation ?if_generation_match
       ?if_generation_not_match ?if_metageneration_match
       ?if_metageneration_not_match ?user_project ())
