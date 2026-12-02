"""gen/annotations/<api>.<version>.json: the result type of each method
starting a long-running operation (google.longrunning.Operation), from the
protos' operation_info (PLAN 6.5 b, dev/notes/proto-annotations.md).

Inputs: the study's protos.json and match.json (scanner and path matching
of googleapis, dev/notes/proto-annotations.md), the pinned Discovery
documents (gen/spec) and the list of generated API versions (gen/apis).
A method is matched to an RPC by verb and path (match.json), else by name
(<Verb><Singular collection> in a service of the same host, same version
first, as the study's byname.py), else by the table below. Its
response_type is then resolved to a schema of the document (bare name, or
prefixed with its package in camel case). Methods with nothing found are
listed with "response": null and why.

An RPC of another version than the document's (its package's version:
google.storage.control.v2 for storage:v1, another API; google.iam.v1beta
for iam:v1) has its own types, which the document's schemas of the same
name need not match: its response is kept only if google.protobuf.Empty
or checked live (CHECKED_LIVE), else null with why (review-gen 10).

Stability guard: a method whose response changes from the one in OUT_DIR
(a type for another, or typed to untyped) changes the generated OCaml
type: it is reported and its old entry kept, unless accepted with --accept
(all, or method ids, comma-separated); exit status 3 then. Every input is
read before any file is written; a missing document is an error (exit 4,
nothing written).

Usage: python3 -I lro_annotations.py [--accept all|ID,...] STUDY_OUT
           SPEC_DIR APIS_FILE OUT_DIR"""
import json, os, sys, collections

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import annotations_file  # noqa: E402

args = sys.argv[1:]
accept = set()
if args and args[0] == '--accept':
    accept = set(args[1].split(','))
    args = args[2:]
if len(args) != 4:
    sys.exit(__doc__)
out_dir_study, spec_dir, apis_file, out_dir = args
P = json.load(open(os.path.join(out_dir_study, 'protos.json')))['files']
M = json.load(open(os.path.join(out_dir_study, 'match.json')))
by_id = {(m['api'], m['id']): m for m in M['methods']}
hosts = {a['api']: a['host'] for a in M['apis']}

# Discovery bindings the name rule misses, checked by hand against the
# RPC's HTTP binding (the same resource and custom verb).
MANUAL = {
    'storage.folders.deleteRecursive': 'google.storage.control.v2.StorageControl/DeleteFolderRecursive',
}

# Results of RPCs of another API checked live against the document's
# schema (dev/notes/phase3.md): none so far. Storage's folders.rename
# answers a google.storage.control.v2.Folder, whose name is the full
# resource name, not the JSON API's Folder: left untyped.
CHECKED_LIVE = {}
NOT_AS_DOCUMENT = {
    'storage.folders.rename': 'live (2026-12-01): a google.storage.control.v2.Folder (name: the full resource name), not the JSON API\'s Folder',
}

rpcs_by_host = collections.defaultdict(dict)
rpc_by_full = {}
for f, d in P.items():
    if f.startswith('preview/'):
        continue
    for s in d['services']:
        for r in s['rpcs']:
            rpcs_by_host[s['default_host']].setdefault(r['name'], []).append((s['name'], r))
            rpc_by_full[s['name'] + '/' + r['name']] = (s['name'], r)


def sing(w):
    if w.endswith('ies'):
        return w[:-3] + 'y'
    if w.endswith('sses') or w.endswith('xes'):
        return w[:-2]
    if w.endswith('s'):
        return w[:-1]
    return w


def cap(w):
    return w[:1].upper() + w[1:]


def camel(p):
    return ''.join(cap(s) for s in p.split('.'))


VERB = {'patch': 'Update', 'insert': 'Create'}


def by_name(api, host, mid):
    parts = mid.split('.')
    verb, coll = parts[-1], parts[-2]
    v = VERB.get(verb, cap(verb))
    rp = rpcs_by_host.get(host, {})
    for n in (v + cap(sing(coll)), v + cap(coll), v):
        if n in rp:
            dv = '.' + api.split(':')[1] + '.'
            cands = sorted(rp[n], key=lambda x: dv not in (x[0] + '.'))
            svc, rpc = cands[0]
            same = dv in (svc + '.')
            return svc + '/' + n, rpc, 'name' if same else 'name, other version'
    return None


def version_of(pkg):
    """google.storage.control.v2 -> v2."""
    vs = [p for p in pkg.split('.') if p[:1] == 'v' and p[1:2].isdigit()]
    return vs[-1] if vs else None


def methods(r):
    for m in r.get('methods', {}).values():
        yield m
    for s in r.get('resources', {}).values():
        yield from methods(s)


def resolve(t, pkg, schemas):
    if t in ('google.protobuf.Empty', 'Empty'):
        return 'google.protobuf.Empty'
    if '.' in t and t.split('.')[0] == 'google':
        pkg, name = t.rsplit('.', 1)
    else:
        name = t.replace('.', '')
    for c in (name, camel(pkg) + name):
        if c in schemas:
            return c
    return None


total = collections.Counter()
wanted = []
for line in open(apis_file):
    line = line.strip()
    if line and not line.startswith('#'):
        wanted.append(tuple(line.split()[:2]))
missing = [n + '.' + v for n, v in wanted
           if not os.path.exists(os.path.join(spec_dir, n + '.' + v + '.json'))]
if missing:
    print('FAILED: no document for %s; nothing written' % ' '.join(missing))
    sys.exit(4)
outputs, kept = [], []
for name, version in wanted:
    api = name + ':' + version
    doc = json.load(open(os.path.join(spec_dir, name + '.' + version + '.json')))
    schemas = doc.get('schemas', {})

    def standard(ref):
        ps = schemas.get(ref, {}).get('properties', {})
        return all(k in ps for k in ('name', 'done', 'error', 'response'))

    host = hosts.get(api) or doc['rootUrl'].split('//')[1].rstrip('/')
    ops = {}
    for m in methods(doc):
        if not standard(m.get('response', {}).get('$ref', '')):
            continue
        parts = m['id'].split('.')
        if len(parts) >= 2 and parts[-2] == 'operations':
            continue  # the operations mixin: polling methods
        entry = {}
        found = None
        r = by_id.get((api, m['id']))
        if r and r.get('op_info'):
            found = (r['rpcs'][0], r['op_info'], r['pkg'], 'path')
        elif m['id'] in MANUAL:
            svc, rpc = rpc_by_full[MANUAL[m['id']]]
            found = (MANUAL[m['id']], rpc['op_info'], svc.rsplit('.', 1)[0], 'table')
        else:
            b = by_name(api, host, m['id'])
            if b and b[1]['op_info']:
                found = (b[0], b[1]['op_info'], b[0].split('/')[0].rsplit('.', 1)[0], b[2])
        if found:
            rpc, info, pkg, how = found
            resp = resolve(info['response_type'], pkg, schemas)
            meta = resolve(info['metadata_type'], pkg, schemas) if info.get('metadata_type') else None
            entry = {'response': resp, 'metadata': meta, 'rpc': rpc, 'match': how}
            if resp is None:
                entry['why'] = 'response_type %s is not a schema of the document' % info['response_type']
            elif (version_of(pkg) != version and resp != 'google.protobuf.Empty'
                  and m['id'] not in CHECKED_LIVE):
                entry['response'] = None
                entry['why'] = NOT_AS_DOCUMENT.get(
                    m['id'], 'an RPC of %s, its type not checked live against the document\'s'
                    % pkg)
            total['resolved' if entry['response'] else 'unresolved type'] += 1
        else:
            entry = {'response': None, 'why': 'no RPC with operation_info found'}
            total['not found'] += 1
        ops[m['id']] = entry
    if not ops:
        continue
    path = os.path.join(out_dir, name + '.' + version + '.json')
    # The other sections (presence) are kept.
    out = annotations_file.load(path)
    for mid, old in out.get('operations', {}).items():
        new = ops.get(mid)
        if new is None or old.get('response') == new.get('response'):
            continue
        what = '%s: %s -> %s' % (mid, json.dumps(old.get('response')), json.dumps(new.get('response')))
        if {'all', mid} & accept:
            print('  changed ' + what)
        else:
            print('  KEPT (result type changed; --accept to apply) ' + what)
            kept.append(mid)
            ops[mid] = old
    out['_comment'] = 'gen/annotations: result types of the long-running operations of %s, from the operation_info of googleapis at fc38bc19 (2026-11-26), by dev/tools/lro_annotations.py. response: a schema of the Discovery document, or google.protobuf.Empty; null: untyped (why). match: how the RPC was found (path, name, name in another version, table).' % api
    out['operations'] = dict(sorted(ops.items()))
    outputs.append((path, out))
    print(api, collections.Counter((e['response'] is not None) for e in ops.values()))
for path, out in outputs:
    annotations_file.save(path, out)
print(dict(total))
if kept:
    sys.exit(3)
