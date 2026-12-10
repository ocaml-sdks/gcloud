# A .proto file without its comments: // to the end of the line and
# /* ... */, outside string literals ("..." and '...', with backslash
# escapes), which are copied unchanged. Lines left empty are dropped.
# gen/gen-proto.sh checks that protoc reads the result as it reads the
# original (the same descriptors).
{
  line = $0
  out = ""
  n = length(line)
  i = 1
  while (i <= n) {
    c = substr(line, i, 1)
    if (incomment) {
      if (c == "*" && substr(line, i + 1, 1) == "/") {
        incomment = 0
        i += 2
        out = out " "
      } else i++
      continue
    }
    if (c == "\"" || c == "'") {
      q = c
      out = out c
      i++
      while (i <= n) {
        d = substr(line, i, 1)
        out = out d
        i++
        if (d == "\\" && i <= n) {
          out = out substr(line, i, 1)
          i++
        } else if (d == q) break
      }
      continue
    }
    if (c == "/" && substr(line, i + 1, 1) == "/") break
    if (c == "/" && substr(line, i + 1, 1) == "*") {
      incomment = 1
      i += 2
      continue
    }
    out = out c
    i++
  }
  sub(/[ \t]+$/, "", out)
  if (out != "") print out
}
