#!/bin/sh
# dev/openapi-gen-pin.sh [REV]: pin openapi-gen (github.com/ocaml-sdks/openapi-gen,
# not released) to REV (a commit, branch or tag; default: the commit in
# vendor/OPENAPI_GEN_VERSION). Records the commit in vendor/OPENAPI_GEN_VERSION,
# the one place it is written; writes the pin-depends of the opam files that
# depend on openapi-* packages, on protojson-jsont or on h2 and hpack
# (<package>.opam.template; protojson-jsont at the commit of
# vendor/PROTOJSON_JSONT_VERSION, which dev/protojson-jsont-pin.sh moves; h2
# and hpack, the gRPC packages', from the fork ocaml-sdks/ocaml-h2 at the
# commit of vendor/OCAML_H2_VERSION, which dev/ocaml-h2-pin.sh moves),
# regenerates and lints the opam files. CI pins the same commits (from the
# files). Then build and test with checkouts at those commits in
# vendor/openapi-gen, vendor/protojson-jsont and vendor/ocaml-h2
# (git-ignored) or with the pinned packages installed.
set -eu
cd "$(dirname "$0")/.."
REPO=ocaml-sdks/openapi-gen
REV=${1:-$(cat vendor/OPENAPI_GEN_VERSION)}
PJ_REPO=ocaml-sdks/protojson-jsont
PJ_SHA=$(cat vendor/PROTOJSON_JSONT_VERSION)
H2_REPO=ocaml-sdks/ocaml-h2
H2_SHA=$(cat vendor/OCAML_H2_VERSION)
info=$(curl -sfL "https://api.github.com/repos/$REPO/commits/$REV") || { echo "cannot find $REPO@$REV on GitHub" >&2; exit 1; }
SHA=$(printf '%s' "$info" | sed -n 's/^  "sha": "\([0-9a-f]*\)".*/\1/p' | head -1)
[ -n "$SHA" ] || { echo "cannot parse the commit of $REPO@$REV" >&2; exit 1; }
echo "openapi-gen: $(cat vendor/OPENAPI_GEN_VERSION) -> $SHA"
echo "$SHA" > vendor/OPENAPI_GEN_VERSION
pkgs=$(sed -n 's/^ (name \(.*\))$/\1/p' dune-project)
rm -f ./*.opam.template
dune build $(for p in $pkgs; do printf './%s.opam ' "$p"; done)
for p in $pkgs; do
  # The openapi-* packages, protojson-jsont, h2 and hpack it depends on
  # (opam lint wants no others; the packages of this repository pinned
  # together pin them all).
  deps=$(sed -n -e 's/^  "\(openapi-[a-z0-9-]*\)".*/\1/p' -e 's/^  "\(protojson-jsont\)".*/\1/p' \
    -e 's/^  "\(h2\)".*/\1/p' -e 's/^  "\(hpack\)".*/\1/p' "$p.opam")
  [ -n "$deps" ] || continue
  {
    echo "pin-depends: ["
    for o in $deps; do
      case $o in
        protojson-jsont) echo "  [\"$o.dev\" \"git+https://github.com/$PJ_REPO.git#$PJ_SHA\"]" ;;
        h2|hpack) echo "  [\"$o.dev\" \"git+https://github.com/$H2_REPO.git#$H2_SHA\"]" ;;
        *) echo "  [\"$o.dev\" \"git+https://github.com/$REPO.git#$SHA\"]" ;;
      esac
    done
    echo "]"
  } > "$p.opam.template"
done
dune build $(for p in $pkgs; do printf './%s.opam ' "$p"; done)
if command -v opam > /dev/null; then opam lint ./*.opam; fi
for v in "openapi-gen $SHA" "protojson-jsont $PJ_SHA" "ocaml-h2 $H2_SHA"; do
  set -- $v
  if [ -e "vendor/$1/.git" ] || [ -L "vendor/$1" ]; then
    have=$(git -C "vendor/$1" rev-parse HEAD 2>/dev/null || echo "?")
    [ "$have" = "$2" ] || echo "vendor/$1 is at $have, not $2: git -C vendor/$1 checkout --detach $2" >&2
  fi
done
