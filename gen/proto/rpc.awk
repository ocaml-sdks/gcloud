# Reads a FileDescriptorSet in protoc's text format (protoc --decode) and
# writes, for the services of the files in [files] (space-separated, in
# that order), according to [what]:
#   paths: the gRPC path of each method, one per line;
#   drop: the modules of the imports that are neither generated nor
#     well-known types (options only, such as google/api/*.proto), one
#     per line; wkt: those of the well-known types imported;
#   ml, mli: the module Rpc, one descriptor per method, of the kind the
#     descriptor gives (client_streaming, server_streaming).
# A message of a generated file is V1.<Name>.t (it must be in the package
# pkg), one of a well-known type's file
# Google_types.<File>.Google.Protobuf.<Name>.t; any other type is an error.
function unq(s) {
  sub(/^"/, "", s)
  sub(/"$/, "", s)
  return s
}
function cap(s) { return toupper(substr(s, 1, 1)) substr(s, 2) }
function uncap(s) { return tolower(substr(s, 1, 1)) substr(s, 2) }
function base(f) {
  sub(/.*\//, "", f)
  sub(/\.proto$/, "", f)
  return f
}
# CreateTopic: create_topic.
function snake(s,    r, i, c, p, nx) {
  r = ""
  for (i = 1; i <= length(s); i++) {
    c = substr(s, i, 1)
    p = substr(s, i - 1, 1)
    nx = substr(s, i + 1, 1)
    if (i > 1 && c ~ /[A-Z]/ && (p ~ /[a-z0-9]/ || (p ~ /[A-Z]/ && nx ~ /[a-z]/)))
      r = r "_"
    r = r tolower(c)
  }
  return r
}
function fail(msg) {
  print "rpc.awk: " msg > "/dev/stderr"
  failed = 1
  exit 1
}
function ocaml_type(fq,    f) {
  if (!(fq in msgfile)) fail("no top-level message " fq)
  f = msgfile[fq]
  if (f in gen) {
    if (msgpkg[fq] != pkg) fail(fq ": not in " pkg)
    return "V1." msgname[fq] ".t"
  }
  if (f ~ /^google\/protobuf\//)
    return "Google_types." cap(base(f)) ".Google.Protobuf." msgname[fq] ".t"
  fail(fq ": from " f ", neither generated nor a well-known type")
}
function kind(i) {
  if (cs[i] && ss[i]) return "Bidi_streaming"
  if (cs[i]) return "Client_streaming"
  if (ss[i]) return "Server_streaming"
  return "Unary"
}
function kind_doc(i) {
  if (cs[i] && ss[i]) return "a stream each way"
  if (cs[i]) return "a stream of requests, one response"
  if (ss[i]) return "one request, a stream of responses"
  return "unary"
}
BEGIN {
  nf = split(files, order, " ")
  for (k = 1; k <= nf; k++) gen[order[k]] = 1
}
/^file \{/ { file = ""; pkg = ""; next }
/^  name: / { file = unq($2); next }
/^  package: / { pkg = unq($2); next }
/^  dependency: / {
  if (file in gen) deps[file, ++ndeps[file]] = unq($2)
  next
}
/^  message_type \{/ { inmsg = 1; next }
/^    name: / && inmsg {
  fq = "." pkg "." unq($2)
  msgfile[fq] = file
  msgpkg[fq] = pkg
  msgname[fq] = unq($2)
  inmsg = 0
  next
}
/^  service \{/ { insvc = 1; next }
/^    name: / && insvc {
  svc = unq($2)
  ns++
  svcname[ns] = svc
  svcpkg[ns] = pkg
  svcfile[ns] = file
  next
}
/^    method \{/ && insvc { nm++; msvc[nm] = ns; inmeth = 1; next }
inmeth && /^      name: / { mname[nm] = unq($2); next }
inmeth && /^      input_type: / { min[nm] = unq($2); next }
inmeth && /^      output_type: / { mout[nm] = unq($2); next }
inmeth && /^      client_streaming: true$/ { cs[nm] = 1; next }
inmeth && /^      server_streaming: true$/ { ss[nm] = 1; next }
/^    \}/ { inmeth = 0; next }
/^  \}/ { inmsg = 0; insvc = 0; next }
END {
  if (failed) exit 1
  if (what == "drop" || what == "wkt") {
    for (k = 1; k <= nf; k++)
      for (j = 1; j <= ndeps[order[k]]; j++) {
        d = deps[order[k], j]
        if (d in gen || d in seen) continue
        if ((what == "wkt") == (d ~ /^google\/protobuf\//)) {
          seen[d] = 1
          print cap(base(d))
        }
      }
    exit 0
  }
  for (k = 1; k <= nf; k++)
    for (s = 1; s <= ns; s++) {
      if (svcfile[s] != order[k]) continue
      full = svcpkg[s] "." svcname[s]
      m = cap(snake(svcname[s]))
      if (what == "paths") {
        for (i = 1; i <= nm; i++)
          if (msvc[i] == s) print "/" full "/" mname[i]
        continue
      }
      if (what == "mli") {
        print ""
        print "(** [" full "]. *)"
        print "module " m " : sig"
        for (i = 1; i <= nm; i++) {
          if (msvc[i] != s) continue
          print "  val " snake(mname[i]) " :"
          print "    ( " ocaml_type(min[i]) ","
          print "      " ocaml_type(mout[i]) ","
          print "      Gcloud_grpc.Method." tolower(kind(i)) " )"
          print "    Gcloud_grpc.Method.t"
          print "  (** [" mname[i] "]: " kind_doc(i) ". *)"
          print ""
        }
        print "end"
        continue
      }
      # ml
      p = "V1." svcname[s]
      print "module " m " = struct"
      for (i = 1; i <= nm; i++)
        if (msvc[i] == s)
          print "  let " snake(mname[i]) " = Of_rpc.make (module " p "." mname[i] ") " kind(i)
      print "end"
      print ""
      print "(* The plugin's service has exactly these methods: this does not"
      print "   build if it has one more, or one less. *)"
      print "module _ : module type of " p " = struct"
      print "  let package_service_name = " p ".package_service_name"
      for (i = 1; i <= nm; i++)
        if (msvc[i] == s) {
          print "  module " mname[i] " = " p "." mname[i]
          print "  let " uncap(mname[i]) " = " p "." uncap(mname[i])
        }
      print "end"
      print ""
    }
}
