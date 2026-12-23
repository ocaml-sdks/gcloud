#!/bin/sh
# dev/navette-pin.sh [REV]: pin navette-kit, which openapi-runtime depends
# on, to REV of github.com/ocaml-sdks/navette (a commit, branch or tag;
# default: the commit in vendor/NAVETTE_VERSION). navette-kit is not on
# opam: it is pinned as version 0.1, the version openapi-runtime asks for
# (a pin of the repository without a version would not satisfy it).
# Records the commit in vendor/NAVETTE_VERSION, the one place it is
# written, then writes the opam files' pin-depends with
# dev/openapi-gen-pin.sh (openapi-gen staying at its commit).
set -eu
cd "$(dirname "$0")/.."
REPO=ocaml-sdks/navette
REV=${1:-$(cat vendor/NAVETTE_VERSION)}
info=$(curl -sfL "https://api.github.com/repos/$REPO/commits/$REV") || { echo "cannot find $REPO@$REV on GitHub" >&2; exit 1; }
SHA=$(printf '%s' "$info" | sed -n 's/^  "sha": "\([0-9a-f]*\)".*/\1/p' | head -1)
[ -n "$SHA" ] || { echo "cannot parse the commit of $REPO@$REV" >&2; exit 1; }
echo "navette: $(cat vendor/NAVETTE_VERSION) -> $SHA"
echo "$SHA" > vendor/NAVETTE_VERSION
exec sh dev/openapi-gen-pin.sh "$(cat vendor/OPENAPI_GEN_VERSION)"
