#!/bin/sh
# dev/tools/oneof_live_raw.sh: what Google returns for oneof groups, as raw
# JSON member names (no values of secrets, no token printed), with curl and
# the application default credentials. Creates and deletes
# gcloud-ocaml-check-* resources in $GCLOUD_CHECK_PROJECT (dev/notes/oneof.md).
set -u
P=${GCLOUD_CHECK_PROJECT:?set GCLOUD_CHECK_PROJECT}
S=$(date +%s)-$$
T=$(gcloud auth application-default print-access-token 2>/dev/null)
D=$(mktemp -d)
req() { # req METHOD URL [BODY]: prints the status; the body in $D/r.json
  if [ $# -ge 3 ]; then
    curl -sS -m 30 -o "$D/r.json" -w '%{http_code}' -X "$1" -H "Authorization: Bearer $T" \
      -H "x-goog-user-project: $P" -H 'Content-Type: application/json' --data-binary "$3" "$2"
  else
    curl -sS -m 30 -o "$D/r.json" -w '%{http_code}' -X "$1" -H "Authorization: Bearer $T" \
      -H "x-goog-user-project: $P" "$2"
  fi
}
keys() { python3 -I -c '
import json,sys
try: j=json.load(open(sys.argv[1]))
except Exception: print("  (not JSON)"); sys.exit()
def show(j,path):
    for p in path.split("/") if path else []:
        j=j.get(p,{}) if isinstance(j,dict) else {}
    print("  %s: %s" % (path or "top", sorted(j) if isinstance(j,dict) else type(j).__name__))
for p in sys.argv[2:] or [""]: show(j,p)
if isinstance(j,dict) and "error" in j:
    e=j["error"]; print("  error %s %s: %s" % (e.get("code"), e.get("status"), e.get("message","")[:200]))
' "$D/r.json" "$@"; }

SM=https://secretmanager.googleapis.com/v1/projects/$P/secrets
echo "== Secret Manager: ttl sent"
id=gcloud-ocaml-check-oneof-$S
echo "create: $(req POST "$SM?secretId=$id" '{"replication":{"automatic":{}},"ttl":"3600s"}')"; keys "" replication
echo "get: $(req GET "$SM/$id")"; keys "" replication
python3 -I -c 'import json,sys; j=json.load(open(sys.argv[1])); print("  expireTime present:", "expireTime" in j, "ttl present:", "ttl" in j)' "$D/r.json"
echo "delete: $(req DELETE "$SM/$id")"
echo "== Secret Manager: ttl and expireTime both sent"
id2=gcloud-ocaml-check-oneof2-$S
st=$(req POST "$SM?secretId=$id2" '{"replication":{"automatic":{}},"ttl":"3600s","expireTime":"2100-01-01T00:00:00Z"}')
echo "create: $st"; keys
[ "$st" = 200 ] && echo "delete: $(req DELETE "$SM/$id2")"

LG=https://logging.googleapis.com/v2
log=gcloud-ocaml-check-oneof-$S
echo "== Logging: textPayload written, read back"
echo "write: $(req POST "$LG/entries:write" "{\"logName\":\"projects/$P/logs/$log\",\"resource\":{\"type\":\"global\"},\"entries\":[{\"textPayload\":\"gcloud-ocaml check\"}]}")"; keys
echo "== Logging: textPayload and jsonPayload both sent"
echo "write: $(req POST "$LG/entries:write" "{\"logName\":\"projects/$P/logs/$log\",\"resource\":{\"type\":\"global\"},\"entries\":[{\"textPayload\":\"t\",\"jsonPayload\":{\"a\":1}}]}")"; keys
n=0
while [ $n -lt 6 ]; do
  sleep 5; n=$((n + 1))
  st=$(req POST "$LG/entries:list" "{\"resourceNames\":[\"projects/$P\"],\"filter\":\"logName=\\\"projects/$P/logs/$log\\\"\",\"pageSize\":10}")
  python3 -I -c 'import json,sys; sys.exit(0 if json.load(open(sys.argv[1])).get("entries") else 1)' "$D/r.json" && break
done
echo "list: $st"
python3 -I -c '
import json,sys
for e in json.load(open(sys.argv[1])).get("entries",[]):
    print("  entry members:", sorted(k for k in e if k.endswith("Payload")))' "$D/r.json"
echo "delete log: $(req DELETE "$LG/projects/$P/logs/$log")"

PS=https://pubsub.googleapis.com/v1/projects/$P
t=gcloud-ocaml-check-oneof-$S
echo "== Pub/Sub: seek with snapshot and time both"
echo "topic: $(req PUT "$PS/topics/$t" '{}')"
echo "subscription: $(req PUT "$PS/subscriptions/$t" "{\"topic\":\"projects/$P/topics/$t\"}")"
echo "seek (time): $(req POST "$PS/subscriptions/$t:seek" '{"time":"2020-01-01T00:00:00Z"}')"; keys
echo "seek (both): $(req POST "$PS/subscriptions/$t:seek" "{\"time\":\"2020-01-01T00:00:00Z\",\"snapshot\":\"projects/$P/snapshots/$t\"}")"; keys
echo "push config, noWrapper: $(req POST "$PS/subscriptions/$t:modifyPushConfig" '{"pushConfig":{"pushEndpoint":"https://example.com/gcloud-ocaml-check","noWrapper":{"writeMetadata":true}}}')"; keys
echo "get: $(req GET "$PS/subscriptions/$t")"; keys pushConfig
echo "push config, both wrappers: $(req POST "$PS/subscriptions/$t:modifyPushConfig" '{"pushConfig":{"pushEndpoint":"https://example.com/gcloud-ocaml-check","noWrapper":{},"pubsubWrapper":{}}}')"; keys
echo "get: $(req GET "$PS/subscriptions/$t")"; keys pushConfig
echo "delete subscription: $(req DELETE "$PS/subscriptions/$t")"
echo "delete topic: $(req DELETE "$PS/topics/$t")"

echo "== Firestore, Datastore: enabled? (harmless reads)"
echo "firestore get: $(req GET "https://firestore.googleapis.com/v1/projects/$P/databases/(default)/documents/gcloud-ocaml-check/x")"; keys
echo "datastore lookup: $(req POST "https://datastore.googleapis.com/v1/projects/$P:lookup" '{"keys":[{"path":[{"kind":"gcloud-ocaml-check","name":"x"}]}]}')"; keys
rm -rf "$D"
echo end
