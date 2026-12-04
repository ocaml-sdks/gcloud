"""Add the "oneofs" lists to the presence sections of gen/annotations
without protoc: from a proto index of the same googleapis commit (the
study's protos.json, googleapis fc38bc19, made by a proto scanner: the
oneofs of each message and their fields), as presence_annotations.py
writes them when it runs (dev/notes/oneof.md). For each schema with a
member annotated "oneof", each of its groups gets the JSON names of all
the alternatives of the message's oneof of that name.

Usage: python3 -I dev/tools/oneof_lists.py PROTOS_JSON ANNOTATIONS_DIR

Checks, and refuses to write a file on a failure: the file's googleapis
commit is the index's (given as INDEX_COMMIT below), each schema's message
is in the index, each annotated oneof member is an alternative of its
group there. Prints the groups listed, and those whose alternatives the
document lacks (partial: they stay options)."""
import glob
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import annotations_file  # noqa: E402

INDEX_COMMIT = 'fc38bc195c0db21fbf363f2b6d824b191e7496d1'

if len(sys.argv) != 3:
    sys.exit(__doc__)
protos_json, ann_dir = sys.argv[1:]
P = json.load(open(protos_json))
# Full message name -> {group: [JSON names]}: the non-preview files first.
MSGS = {}
for fn in sorted(P['files'], key=lambda f: f.startswith('preview/')):
    for full, M in P['files'][fn]['messages'].items():
        if full in MSGS:
            continue
        json_of = {f['name']: f['json'] for f in M['fields']}
        MSGS[full] = {o['name']: [json_of[f] for f in o['fields']] for o in M['oneofs']}

total = {'files': 0, 'groups': 0, 'partial': 0, 'failures': 0}
for path in sorted(glob.glob(os.path.join(ann_dir, '*.json'))):
    data = annotations_file.load(path)
    pres = data.get('presence')
    if not pres:
        continue
    name = os.path.basename(path)[:-5]
    failures, partial, groups = [], [], 0
    if pres.get('googleapis') != INDEX_COMMIT:
        failures.append('googleapis %s, not the index\'s' % pres.get('googleapis'))
    for sname, s in pres['schemas'].items():
        members = s.get('members', {})
        wanted = {e['oneof'] for e in members.values() if e.get('class') == 'oneof'}
        if not wanted:
            s.pop('oneofs', None)
            continue
        oneofs = MSGS.get(s.get('message'))
        if oneofs is None:
            failures.append('%s: message %s not in the index' % (sname, s.get('message')))
            continue
        lists = {}
        for g in sorted(wanted, key=lambda g: list(oneofs).index(g) if g in oneofs else -1):
            if g not in oneofs:
                failures.append('%s: no oneof %s in %s' % (sname, g, s['message']))
                continue
            for m, e in members.items():
                if e.get('class') == 'oneof' and e['oneof'] == g and m not in oneofs[g]:
                    failures.append('%s.%s: not an alternative of %s' % (sname, m, g))
            lists[g] = oneofs[g]
            groups += 1
            have = [m for m, e in members.items() if e.get('class') == 'oneof' and e['oneof'] == g]
            missing = [a for a in oneofs[g] if a not in have]
            if missing:
                partial.append('%s.%s: %s annotated, %s not' % (sname, g, have, missing))
        if lists:
            # After members and unmatched, as presence_annotations.py writes it.
            s.pop('oneofs', None)
            s['oneofs'] = lists
    for f in failures:
        print('%s: FAILED %s' % (name, f))
    for p in partial:
        print('%s: partial %s' % (name, p))
    total['groups'] += groups
    total['partial'] += len(partial)
    total['failures'] += len(failures)
    if not failures:
        pres['_comment'] = pres['_comment'].rstrip()
        if 'oneofs:' not in pres['_comment']:
            pres['_comment'] += (' oneofs: the JSON names of all the alternatives of a group (a union'
                                 ' if all are members of the group).')
        annotations_file.save(path, data)
        total['files'] += 1
print('total: %s' % total)
sys.exit(1 if total['failures'] else 0)
