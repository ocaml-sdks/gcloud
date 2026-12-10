#!/bin/sh
# dev/ocaml-h2-pin.sh [REV]: pin h2 and hpack, for the gRPC packages, to
# REV of the fork github.com/ocaml-sdks/ocaml-h2 (a commit, branch or tag;
# default: the commit in vendor/OCAML_H2_VERSION). The fork adds what gRPC
# needs to h2's client (stream cancellation, GOAWAY handling). Records the
# commit in vendor/OCAML_H2_VERSION, the one place it is written, then
# writes the opam files' pin-depends with dev/openapi-gen-pin.sh
# (openapi-gen staying at its commit).
set -eu
cd "$(dirname "$0")/.."
REPO=ocaml-sdks/ocaml-h2
REV=${1:-$(cat vendor/OCAML_H2_VERSION)}
info=$(curl -sfL "https://api.github.com/repos/$REPO/commits/$REV") || { echo "cannot find $REPO@$REV on GitHub" >&2; exit 1; }
SHA=$(printf '%s' "$info" | sed -n 's/^  "sha": "\([0-9a-f]*\)".*/\1/p' | head -1)
[ -n "$SHA" ] || { echo "cannot parse the commit of $REPO@$REV" >&2; exit 1; }
echo "ocaml-h2: $(cat vendor/OCAML_H2_VERSION) -> $SHA"
echo "$SHA" > vendor/OCAML_H2_VERSION
exec sh dev/openapi-gen-pin.sh "$(cat vendor/OPENAPI_GEN_VERSION)"
