#!/bin/sh
# dev/openapi-gen-pin.sh [REV]: pin openapi-gen (github.com/ocaml-sdks/openapi-gen,
# not released) to REV (a commit, branch or tag; default: the commit in
# vendor/OPENAPI_GEN_VERSION). Records the commit in vendor/OPENAPI_GEN_VERSION,
# the one place it is written; writes the pin-depends of the opam files that
# depend on openapi-* packages, on navette's, on protojson-jsont, on h2
# and hpack or on avro-simple (<package>.opam.template; navette's packages
# (navette-kit, which openapi-runtime depends on, and navette-wire, httpc,
# httpd, navette-lwt, navette-eio and navette-async, with which the
# runners send their requests) from ocaml-sdks/navette as version 0.1 at
# the commit of vendor/NAVETTE_VERSION, which dev/navette-pin.sh moves;
# protojson-jsont at the commit of vendor/PROTOJSON_JSONT_VERSION, which
# dev/protojson-jsont-pin.sh moves; h2 and hpack, the gRPC packages', from
# the fork ocaml-sdks/ocaml-h2 at the commit of vendor/OCAML_H2_VERSION,
# which dev/ocaml-h2-pin.sh moves; avro-simple from the fork
# ocaml-sdks/avro-simple at the commit of vendor/AVRO_SIMPLE_VERSION, which
# dev/avro-simple-pin.sh moves),
# regenerates and lints the opam files. CI pins the same commits (from the
# files). Then build and test with checkouts at those commits in
# vendor/openapi-gen, vendor/navette, vendor/protojson-jsont,
# vendor/ocaml-h2 and vendor/avro-simple (git-ignored) or with the pinned
# packages installed.
set -eu
cd "$(dirname "$0")/.."
REPO=ocaml-sdks/openapi-gen
REV=${1:-$(cat vendor/OPENAPI_GEN_VERSION)}
NAV_REPO=ocaml-sdks/navette
NAV_SHA=$(cat vendor/NAVETTE_VERSION)
PJ_REPO=ocaml-sdks/protojson-jsont
PJ_SHA=$(cat vendor/PROTOJSON_JSONT_VERSION)
H2_REPO=ocaml-sdks/ocaml-h2
H2_SHA=$(cat vendor/OCAML_H2_VERSION)
AVRO_REPO=ocaml-sdks/avro-simple
AVRO_SHA=$(cat vendor/AVRO_SIMPLE_VERSION)
info=$(curl -sfL "https://api.github.com/repos/$REPO/commits/$REV") || { echo "cannot find $REPO@$REV on GitHub" >&2; exit 1; }
SHA=$(printf '%s' "$info" | sed -n 's/^  "sha": "\([0-9a-f]*\)".*/\1/p' | head -1)
[ -n "$SHA" ] || { echo "cannot parse the commit of $REPO@$REV" >&2; exit 1; }
echo "openapi-gen: $(cat vendor/OPENAPI_GEN_VERSION) -> $SHA"
echo "$SHA" > vendor/OPENAPI_GEN_VERSION
pkgs=$(sed -n 's/^ (name \(.*\))$/\1/p' dune-project)
rm -f ./*.opam.template
dune build $(for p in $pkgs; do printf './%s.opam ' "$p"; done)
for p in $pkgs; do
  # The openapi-* packages, navette's, protojson-jsont, h2, hpack and
  # avro-simple it depends on directly (opam lint wants no others; the
  # packages of this repository pinned together pin them all).
  deps=$(sed -n -e 's/^  "\(openapi-[a-z0-9-]*\)".*/\1/p' \
    -e 's/^  "\(navette-[a-z]*\)".*/\1/p' -e 's/^  "\(http[cd]\)".*/\1/p' \
    -e 's/^  "\(protojson-jsont\)".*/\1/p' \
    -e 's/^  "\(h2\)".*/\1/p' -e 's/^  "\(hpack\)".*/\1/p' \
    -e 's/^  "\(avro-simple\)".*/\1/p' "$p.opam")
  [ -n "$deps" ] || continue
  {
    echo "pin-depends: ["
    for o in $deps; do
      case $o in
        navette-*|httpc|httpd) echo "  [\"$o.0.1\" \"git+https://github.com/$NAV_REPO.git#$NAV_SHA\"]" ;;
        protojson-jsont) echo "  [\"$o.dev\" \"git+https://github.com/$PJ_REPO.git#$PJ_SHA\"]" ;;
        h2|hpack) echo "  [\"$o.dev\" \"git+https://github.com/$H2_REPO.git#$H2_SHA\"]" ;;
        avro-simple) echo "  [\"$o.dev\" \"git+https://github.com/$AVRO_REPO.git#$AVRO_SHA\"]" ;;
        *) echo "  [\"$o.dev\" \"git+https://github.com/$REPO.git#$SHA\"]" ;;
      esac
    done
    echo "]"
  } > "$p.opam.template"
done
dune build $(for p in $pkgs; do printf './%s.opam ' "$p"; done)
if command -v opam > /dev/null; then opam lint ./*.opam; fi
for v in "openapi-gen $SHA" "navette $NAV_SHA" "protojson-jsont $PJ_SHA" "ocaml-h2 $H2_SHA" "avro-simple $AVRO_SHA"; do
  set -- $v
  if [ -e "vendor/$1/.git" ] || [ -L "vendor/$1" ]; then
    have=$(git -C "vendor/$1" rev-parse HEAD 2>/dev/null || echo "?")
    [ "$have" = "$2" ] || echo "vendor/$1 is at $have, not $2: git -C vendor/$1 checkout --detach $2" >&2
  fi
done
