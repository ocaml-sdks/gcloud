#!/bin/sh
# Regenerate the gcloud-proto-* packages from googleapis' .proto files:
#
#   gen/gen-proto.sh [--update] GOOGLEAPIS PROTOBUF_INCLUDE
#
# - proto/pubsub/ (gcloud-proto-pubsub): google/pubsub/v1/pubsub.proto and
#   schema.proto;
# - proto/bigquery_storage/ (gcloud-proto-bigquery-storage): the files of
#   google/cloud/bigquery/storage/v1, and google/rpc/status.proto, which
#   they import, as a module of the package (Status).
#
# GOOGLEAPIS: a git checkout of github.com/googleapis/googleapis at the
# commit in gen/proto/VERSION (--update: at any commit, recorded there).
# PROTOBUF_INCLUDE: the include/ directory of a protoc release (the
# well-known types' .proto files). protoc, ocaml-protoc-plugin's
# protoc-gen-ocaml and ocamlformat are taken from PATH, the plugin's
# version from ocamlfind (ocaml-protoc-plugin's library).
#
# For each package, the .proto files are copied without their comments
# (the plugin copies each into the generated code, three times); the
# copies must give protoc the same descriptors as the originals.
# Generated, then formatted:
# - one module per .proto file (pubsub.ml, schema.ml; storage.ml,
#   stream.ml...): the messages, by protoc-gen-ocaml, without the module
#   aliases of the imports that only define options (google/api), the
#   runtime and the well-known types named directly and the package's
#   module given its canonical path (for odoc);
# - v1.ml: the files' package (google.pubsub.v1,
#   google.cloud.bigquery.storage.v1) as one module;
# - rpc.ml, rpc.mli: a typed gRPC method descriptor per method, whose
#   kind comes from the descriptors protoc reads (streaming flags), and a
#   check that each service has the methods the plugin generated.
# The output is committed: building the packages needs none of these
# tools.
set -eu
LC_ALL=C
export LC_ALL
usage() {
  echo "usage: gen/gen-proto.sh [--update] GOOGLEAPIS PROTOBUF_INCLUDE" >&2
  exit 2
}
update=
if [ "${1:-}" = --update ]; then
  update=1
  shift
fi
[ $# -eq 2 ] || usage
G=$(cd "$1" && pwd)
I=$(cd "$2" && pwd)
cd "$(dirname "$0")/.."
ROOT=$(pwd)
GEN=gen/proto
APIS="pubsub bigquery_storage"

# An API's package: OUT, its directory; PKG, the proto package; PROTOS,
# its files (the order of the services in rpc.ml); EXTRA, the files of
# other packages they import that are generated with them (not
# options-only, nor well-known types); MODPATH, the plugin's path of the
# package's module in each file; LIB, the OCaml library; INCLUDES, the
# files' modules in v1.ml, each after those it uses; SOURCES and V1DOC,
# what the headers and v1.ml's documentation say of the files.
api() {
  EXTRA=
  case $1 in
  pubsub)
    OUT=proto/pubsub
    PKG=google.pubsub.v1
    PROTOS="google/pubsub/v1/pubsub.proto google/pubsub/v1/schema.proto"
    MODPATH=Google.Pubsub.V1
    LIB=Gcloud_proto_pubsub
    INCLUDES="schema pubsub"
    SOURCES="google/pubsub/v1/pubsub.proto and
   schema.proto"
    V1DOC="[pubsub.proto] and [schema.proto]"
    ;;
  bigquery_storage)
    OUT=proto/bigquery_storage
    PKG=google.cloud.bigquery.storage.v1
    d=google/cloud/bigquery/storage/v1
    PROTOS="$d/storage.proto $d/stream.proto $d/arrow.proto $d/avro.proto $d/table.proto $d/protobuf.proto $d/annotations.proto"
    EXTRA=google/rpc/status.proto
    MODPATH=Google.Cloud.Bigquery.Storage.V1
    LIB=Gcloud_proto_bigquery_storage
    INCLUDES="arrow avro table protobuf annotations stream storage"
    SOURCES="google/cloud/bigquery/storage/v1/*.proto
   (and google/rpc/status.proto)"
    V1DOC="[storage.proto], [stream.proto], [arrow.proto], [avro.proto],
    [table.proto], [protobuf.proto] and [annotations.proto]"
    ;;
  *)
    echo "gen-proto.sh: no API $1" >&2
    exit 1
    ;;
  esac
}

for tool in protoc protoc-gen-ocaml ocamlformat ocamlfind; do
  command -v "$tool" >/dev/null || { echo "gen-proto.sh: $tool not found on PATH" >&2; exit 1; }
done
[ -f "$I/google/protobuf/descriptor.proto" ] || {
  echo "gen-proto.sh: $I has no google/protobuf/descriptor.proto" >&2
  exit 1
}
commit=$(git -C "$G" rev-parse HEAD)
if [ -n "$update" ]; then
  echo "$commit" > $GEN/VERSION
elif [ "$commit" != "$(cat $GEN/VERSION)" ]; then
  echo "gen-proto.sh: $G is at $commit, gen/proto/VERSION is $(cat $GEN/VERSION):" >&2
  echo "check that commit out, or pass --update to move to $commit" >&2
  exit 1
fi
protoc_version=$(protoc --version | sed 's/^libprotoc //')
plugin_version=$(ocamlfind query -format %v ocaml-protoc-plugin)

T=_proto.new
trap 'rm -rf "$ROOT/$T"' EXIT INT TERM

generate() {
  api "$1"
  FILES="$PROTOS $EXTRA"
  # shellcheck disable=SC2086
  git -C "$G" diff --quiet HEAD -- $FILES google/api || {
    echo "gen-proto.sh: $G has local changes" >&2
    exit 1
  }
  rm -rf $T
  mkdir -p $T/src $T/out
  for f in $FILES; do
    mkdir -p "$T/src/$(dirname "$f")"
    awk -f $GEN/strip-comments.awk "$G/$f" > "$T/src/$f"
  done
  # shellcheck disable=SC2086
  (cd "$G" && protoc -I . -I "$I" --descriptor_set_out="$ROOT/$T/orig.pb" $FILES)
  # shellcheck disable=SC2086
  (cd $T/src && protoc -I . -I "$G" -I "$I" --descriptor_set_out=../stripped.pb $FILES)
  cmp -s $T/orig.pb $T/stripped.pb || {
    echo "gen-proto.sh: the .proto files without comments give other descriptors" >&2
    exit 1
  }
  # shellcheck disable=SC2086
  (cd $T/src && protoc -I . -I "$G" -I "$I" --include_imports --descriptor_set_out=../all.pb $FILES)
  protoc -I "$I" --decode=google.protobuf.FileDescriptorSet google/protobuf/descriptor.proto \
    < $T/all.pb > $T/descriptors.txt
  # shellcheck disable=SC2086
  (cd $T/src && protoc -I . -I "$G" -I "$I" --ocaml_out=../out --ocaml_opt=open=Google_types $FILES)

  drop=$(rpc drop | paste -sd '|' -)
  wkt=$(rpc wkt | paste -sd '|' -)
  # The line declaring the package's module (V1), indented by its depth.
  last=${MODPATH##*.}
  depth=$(echo "$MODPATH" | tr -cd . | wc -c)
  decl="$(printf '%*s' $((depth * 2)) '')module rec $last : sig"
  for f in $FILES; do
    m=$(basename "$f" .proto)
    case " $PROTOS " in
    *" $f "*) canonical="$LIB.$last" ;;
    *) canonical= ;;
    esac
    {
      cat <<EOF
(* Generated by gen/gen-proto.sh from $f
   of googleapis (Apache License 2.0) at
   $commit, without its comments, with
   protoc $protoc_version and ocaml-protoc-plugin $plugin_version (open=Google_types).
   Do not edit. *)

[@@@ocaml.warning "-a"]

EOF
      # Without the plugin's banner, nor the aliases of the modules of the
      # imports that only define options (not generated). For odoc, whose
      # pages show the types with the paths written here: the runtime and
      # the well-known types by their own names
      # (Ocaml_protoc_plugin.Writer.t, Google_types.Timestamp...), not by
      # the plugin's aliases (Runtime', Imported'modules: hidden), and the
      # package's module with its canonical path (Gcloud_proto_pubsub.V1).
      awk -v drop="$drop" -v wkt="$wkt" -v decl="$decl" -v canonical="$canonical" '
        BEGIN { nw = split(wkt, w, "|") }
        !body { if ($0 == "*)") body = 1; next }
        drop != "" && $0 ~ ("^  module (" drop ") = (" drop ")$") { next }
        canonical != "" && !v1 && $0 == decl {
          ind = decl; sub(/[^ ].*/, "", ind)
          print ""; print ind "(** @canonical " canonical " *)"; v1 = 1 }
        {
          gsub(/Runtime\047\./, "Ocaml_protoc_plugin.")
          for (i = 1; i <= nw; i++)
            gsub("Imported\047modules\\." w[i] "\\.", "Google_types." w[i] ".")
          print
        }
        END { if (canonical != "" && !v1) exit 1 }' "$T/out/$m.ml" || {
        echo "gen-proto.sh: $m.ml: not the layout expected of the plugin" >&2
        exit 1
      }
    } > "$T/$m.ml"
    if [ -n "$drop" ] && grep -E "(^|[^A-Za-z0-9_'])($drop)\\." "$T/$m.ml" >/dev/null; then
      echo "gen-proto.sh: $m.ml uses a module of $drop" >&2
      exit 1
    fi
  done
  # The plugin's methods are those of the descriptors.
  for f in $PROTOS; do
    grep -ho 'let name = "/[^"]*"' "$T/$(basename "$f" .proto).ml" || true
  done | sed 's/.*"\(.*\)"/\1/' | sort > $T/plugin-paths
  rpc paths | sort > $T/paths
  cmp -s $T/plugin-paths $T/paths || {
    echo "gen-proto.sh: the plugin's methods are not the descriptors':" >&2
    diff $T/plugin-paths $T/paths >&2 || true
    exit 1
  }
  {
    header
    cat <<EOF
(** The messages, enums and services of [$PKG], from
    $V1DOC. *)

EOF
    path=$(echo "$MODPATH" | sed 's/\./ /g' | awk '{ for (i = 1; i <= NF; i++) printf "%s%s", (i > 1 ? "." : ""), $i }')
    for m in $INCLUDES; do
      echo "include $(echo "$m" | awk '{ print toupper(substr($0, 1, 1)) substr($0, 2) }').$path"
    done
  } > $T/v1.ml
  {
    header
    cat <<EOF
(** A typed descriptor of each method of [$PKG]'s services,
    for gcloud-grpc's runners: its path, its kind (whether each side
    streams) and the codecs of its messages. *)
EOF
    rpc mli
  } > $T/rpc.mli
  {
    header
    rpc ml
  } > $T/rpc.ml
  ocamlformat --enable-outside-detected-project -i $T/*.ml $T/rpc.mli
  for f in $FILES; do
    m=$(basename "$f" .proto)
    mv "$T/$m.ml" "$OUT/$m.ml"
  done
  for f in v1.ml rpc.ml rpc.mli; do
    mv "$T/$f" "$OUT/$f"
  done
}

rpc() {
  awk -v files="$FILES" -v pkg="$PKG" -v what="$1" -f $GEN/rpc.awk $T/descriptors.txt
}

header() {
  cat <<EOF
(* Generated by gen/gen-proto.sh from $SOURCES of googleapis at $commit,
   with protoc $protoc_version and ocaml-protoc-plugin $plugin_version. Do not edit. *)

EOF
}

for a in $APIS; do
  generate "$a"
done
