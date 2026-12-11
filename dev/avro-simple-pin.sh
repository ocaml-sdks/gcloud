#!/bin/sh
# dev/avro-simple-pin.sh [REV]: pin avro-simple, for gcloud-bigquery-storage
# (BigQuery Storage's Avro rows), to REV of the fork
# github.com/ocaml-sdks/avro-simple (a commit, branch or tag; default: the
# commit in vendor/AVRO_SIMPLE_VERSION). The fork builds avro-simple on
# OCaml 4.14. Records the commit in vendor/AVRO_SIMPLE_VERSION, the one
# place it is written, then writes the opam files' pin-depends with
# dev/openapi-gen-pin.sh (openapi-gen staying at its commit).
set -eu
cd "$(dirname "$0")/.."
REPO=ocaml-sdks/avro-simple
REV=${1:-$(cat vendor/AVRO_SIMPLE_VERSION)}
info=$(curl -sfL "https://api.github.com/repos/$REPO/commits/$REV") || { echo "cannot find $REPO@$REV on GitHub" >&2; exit 1; }
SHA=$(printf '%s' "$info" | sed -n 's/^  "sha": "\([0-9a-f]*\)".*/\1/p' | head -1)
[ -n "$SHA" ] || { echo "cannot parse the commit of $REPO@$REV" >&2; exit 1; }
echo "avro-simple: $(cat vendor/AVRO_SIMPLE_VERSION) -> $SHA"
echo "$SHA" > vendor/AVRO_SIMPLE_VERSION
exec sh dev/openapi-gen-pin.sh "$(cat vendor/OPENAPI_GEN_VERSION)"
