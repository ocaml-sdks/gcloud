#!/bin/sh
# dev/doccheck/doccheck.sh DISCOVERY.json...: odoc's warnings on the
# converted descriptions of these documents, one per line.
set -eu
cd "$(dirname "$0")/../.."
dune build ./dev/doccheck/doccheck.exe
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT INT TERM
for f in "$@"; do case $f in /*) ;; *) f="$OLDPWD/$f";; esac; set -- "$@" "$f"; shift; done
"./${DUNE_BUILD_DIR:-_build}/default/dev/doccheck/doccheck.exe" "$tmp/docs.mli" "$@"
ocamlfind ocamlc -bin-annot -c "$tmp/docs.mli" -o "$tmp/docs.cmi"
odoc compile "$tmp/docs.cmti" -o "$tmp/docs.odoc" 2>&1 | grep -i -A1 warning || true
