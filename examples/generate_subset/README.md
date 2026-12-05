# Generating the methods you call

This project generates the part of Compute Engine (`compute:v1`) it
calls, the four methods of [compute.methods](compute.methods), from the
pruned Discovery document [compute.v1.json](compute.v1.json) (160 kB
instead of 6.4 MB), as the library `compute`, one module (see
[doc/generating.md](../../doc/generating.md)). With `gcloud-gen`,
`gcloud-lwt` and `openapi-lwt-curl` installed:

```sh
dune exec ./main.exe europe-west1-b   # the instances of a zone
```

After changing `compute.methods` (`gcloud-gen --list-methods --fetch
compute v1` lists the ids), fetch the pruned document again:

```sh
gcloud-gen --fetch compute v1 --methods compute.methods
```

`compute.v1.json` is Google's Discovery document (Apache License 2.0,
from `googleapis/discovery-artifact-manager`), pruned.
