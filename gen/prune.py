#!/usr/bin/env python3
# INTERIM, until gcloud-gen generates subsets itself (gcloud-gen --methods,
# pruned documents written by gcloud-gen-fetch): then gen/update-spec.sh
# calls that instead (dev/notes/services-vertexai.md, "Switching to
# gcloud-gen --methods").
#
# gen/prune.py DISCOVERY.json METHODS > PRUNED.json: the Discovery document
# with only the methods whose ids METHODS lists (one per line; # starts a
# comment), the resources holding them, and the schemas they reach
# (request, response, and through $ref, properties, items and
# additionalProperties). Everything else at the top level is kept as it
# is (endpoints, parameters, auth, revision). Fails if a listed method is
# not in the document.
import json
import sys


def main(doc_file, methods_file):
    with open(doc_file, encoding="utf-8") as f:
        doc = json.load(f)
    with open(methods_file, encoding="utf-8") as f:
        wanted = {
            line.split("#", 1)[0].strip() for line in f
        } - {""}
    found = set()

    def prune(resources):
        kept = {}
        for name, r in resources.items():
            r = dict(r)
            methods = {
                m: v for m, v in r.get("methods", {}).items() if v.get("id") in wanted
            }
            found.update(v["id"] for v in methods.values())
            sub = prune(r.get("resources", {}))
            if not methods and not sub:
                continue
            if "methods" in r:
                if methods:
                    r["methods"] = methods
                else:
                    del r["methods"]
            if "resources" in r:
                if sub:
                    r["resources"] = sub
                else:
                    del r["resources"]
            kept[name] = r
        return kept

    resources = prune(doc.get("resources", {}))
    missing = sorted(wanted - found)
    if missing:
        sys.exit("prune.py: not in %s: %s" % (doc_file, ", ".join(missing)))

    schemas = doc.get("schemas", {})
    reached = set()

    def reach(v):
        if isinstance(v, dict):
            ref = v.get("$ref")
            if isinstance(ref, str) and ref not in reached:
                reached.add(ref)
                reach(schemas.get(ref))
            for k in ("properties", "additionalProperties", "items"):
                if k in v:
                    w = v[k]
                    if k == "properties":
                        for p in w.values():
                            reach(p)
                    else:
                        reach(w)

    def methods_of(resources):
        for r in resources.values():
            yield from r.get("methods", {}).values()
            yield from methods_of(r.get("resources", {}))

    for m in methods_of(resources):
        reach(m.get("request"))
        reach(m.get("response"))
    out = {}
    for k, v in doc.items():
        if k == "resources":
            out[k] = resources
        elif k == "schemas":
            out[k] = {n: s for n, s in schemas.items() if n in reached}
        else:
            out[k] = v
    sys.stdout.write(json.dumps(out, indent=2, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: gen/prune.py DISCOVERY.json METHODS > PRUNED.json")
    main(sys.argv[1], sys.argv[2])
