#!/bin/sh
# dev/openapi-gen-pin.sh [REV]: pin openapi-gen (github.com/ocaml-sdks/openapi-gen,
# not released) to REV (a commit, branch or tag; default: the commit in
# vendor/OPENAPI_GEN_VERSION). Records the commit in vendor/OPENAPI_GEN_VERSION,
# the one place it is written; writes the pin-depends of the opam files that
# depend on openapi-* packages (<package>.opam.template), regenerates and
# lints the opam files. CI pins the same commit (from the file). Then build
# and test with a checkout of openapi-gen at that commit in vendor/openapi-gen
# (git-ignored) or with the pinned packages installed.
set -eu
cd "$(dirname "$0")/.."
REPO=ocaml-sdks/openapi-gen
REV=${1:-$(cat vendor/OPENAPI_GEN_VERSION)}
info=$(curl -sfL "https://api.github.com/repos/$REPO/commits/$REV") || { echo "cannot find $REPO@$REV on GitHub" >&2; exit 1; }
SHA=$(printf '%s' "$info" | sed -n 's/^  "sha": "\([0-9a-f]*\)".*/\1/p' | head -1)
[ -n "$SHA" ] || { echo "cannot parse the commit of $REPO@$REV" >&2; exit 1; }
echo "openapi-gen: $(cat vendor/OPENAPI_GEN_VERSION) -> $SHA"
echo "$SHA" > vendor/OPENAPI_GEN_VERSION
pkgs=$(sed -n 's/^ (name \(.*\))$/\1/p' dune-project)
rm -f ./*.opam.template
dune build $(for p in $pkgs; do printf './%s.opam ' "$p"; done)
for p in $pkgs; do
  # The openapi-* packages it depends on (opam lint wants no others; the
  # packages of this repository pinned together pin them all).
  deps=$(sed -n 's/^  "\(openapi-[a-z0-9-]*\)".*/\1/p' "$p.opam")
  [ -n "$deps" ] || continue
  {
    echo "pin-depends: ["
    for o in $deps; do echo "  [\"$o.dev\" \"git+https://github.com/$REPO.git#$SHA\"]"; done
    echo "]"
  } > "$p.opam.template"
done
dune build $(for p in $pkgs; do printf './%s.opam ' "$p"; done)
if command -v opam > /dev/null; then opam lint ./*.opam; fi
if [ -e vendor/openapi-gen/.git ] || [ -L vendor/openapi-gen ]; then
  have=$(git -C vendor/openapi-gen rev-parse HEAD 2>/dev/null || echo "?")
  [ "$have" = "$SHA" ] || echo "vendor/openapi-gen is at $have, not $SHA: git -C vendor/openapi-gen checkout --detach $SHA" >&2
fi
