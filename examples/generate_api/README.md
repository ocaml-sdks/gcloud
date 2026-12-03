# Generating a binding in your project

Service Usage (`serviceusage:v1`) is not one of the `gcloud-api-*`
packages: `serviceusage/` generates its binding with `gcloud-gen` (see
[doc/generating.md](../../doc/generating.md)). With `gcloud-gen`,
`gcloud-lwt` and `openapi-lwt-curl` installed:

```sh
cd serviceusage && gcloud-gen-fetch serviceusage v1 && cd ..
dune build @serviceusage/regen --auto-promote   # only if dune.inc is stale
dune exec ./main.exe
```
