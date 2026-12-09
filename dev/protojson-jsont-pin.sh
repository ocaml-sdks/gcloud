#!/bin/sh
# dev/protojson-jsont-pin.sh [REV]: pin protojson-jsont
# (github.com/ocaml-sdks/protojson-jsont, not released) to REV (a commit,
# branch or tag; default: the commit in vendor/PROTOJSON_JSONT_VERSION).
# Records the commit in vendor/PROTOJSON_JSONT_VERSION, the one place it is
# written, then writes the opam files' pin-depends with
# dev/openapi-gen-pin.sh (openapi-gen staying at its commit).
set -eu
cd "$(dirname "$0")/.."
REPO=ocaml-sdks/protojson-jsont
REV=${1:-$(cat vendor/PROTOJSON_JSONT_VERSION)}
info=$(curl -sfL "https://api.github.com/repos/$REPO/commits/$REV") || { echo "cannot find $REPO@$REV on GitHub" >&2; exit 1; }
SHA=$(printf '%s' "$info" | sed -n 's/^  "sha": "\([0-9a-f]*\)".*/\1/p' | head -1)
[ -n "$SHA" ] || { echo "cannot parse the commit of $REPO@$REV" >&2; exit 1; }
echo "protojson-jsont: $(cat vendor/PROTOJSON_JSONT_VERSION) -> $SHA"
echo "$SHA" > vendor/PROTOJSON_JSONT_VERSION
exec sh dev/openapi-gen-pin.sh "$(cat vendor/OPENAPI_GEN_VERSION)"
