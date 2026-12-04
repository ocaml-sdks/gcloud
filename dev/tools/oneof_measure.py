"""Measure the proto oneof groups recorded in gen/annotations (presence
section) against the Discovery documents and the protos (study/out/protos.json,
googleapis fc38bc19, the annotations' commit).

Usage: python3 -I dev/tools/oneof_measure.py GCLOUD DISC_DOCS PROTOS_JSON OUT_JSON
Prints tables; writes every group's record to OUT_JSON."""
import collections
import glob
import json
import os
import re
import sys

gcloud, disc_docs, protos_json, out_json = sys.argv[1:5]

KEYWORDS = set('''and as assert asr begin class constraint do done downto else end exception
external false for fun function functor if in include inherit initializer land lazy let lor
lsl lsr lxor match method mod module mutable new nonrec object of open or private rec sig
struct then to true try type val virtual when while with effect'''.split())
EXCLUDED = {'storage', 'compute', 'bigquery', 'sqladmin', 'container'}
MERGE_PATCH = {'storage', 'bigquery', 'compute', 'sqladmin', 'admin', 'calendar', 'dfareporting',
               'drive', 'groupssettings', 'licensing', 'reseller', 'siteVerification', 'tasks',
               'walletobjects'}
# Names the record's module already uses: types, then values.
MODULE_TYPES = {'t', 'patch'}


def snake(s):
    s = re.sub(r'([a-z0-9])([A-Z])', r'\1_\2', s)
    s = re.sub(r'([A-Z]+)([A-Z][a-z])', r'\1_\2', s)
    s = re.sub(r'[^A-Za-z0-9_]', '_', s)
    return s.lower()


def value_name(s):
    n = snake(s)
    if n in KEYWORDS:
        n += '_'
    if n and n[0].isdigit():
        n = '_' + n
    return n


packaged = []
for line in open(os.path.join(gcloud, 'gen/apis')):
    line = line.strip()
    if line and not line.startswith('#'):
        packaged.append(tuple(line.split()[:2]))

# Protos: full message name -> fields (non-preview first).
P = json.load(open(protos_json))
MSGS = {}
for fn in sorted(P['files'], key=lambda f: f.startswith('preview/')):
    for full, M in P['files'][fn]['messages'].items():
        MSGS.setdefault(full, M)


def ocaml_type(p, schemas):
    """A key standing for the generated OCaml type of a Discovery member."""
    if '$ref' in p:
        return 'ref:' + p['$ref']
    t = p.get('type')
    f = p.get('format')
    if t == 'array':
        return 'list(' + ocaml_type(p.get('items', {}), schemas) + ')'
    if t == 'object' and 'additionalProperties' in p:
        return 'map(' + ocaml_type(p['additionalProperties'], schemas) + ')'
    if t == 'object':
        return 'inline-object'
    if t == 'string' and 'enum' in p and len(p['enum']) >= 2:
        return 'enum:' + '|'.join(p['enum'])
    if t == 'string' and f in ('google-datetime', 'date-time'):
        return 'Ptime.t'
    if t == 'string' and f == 'google-duration':
        return 'Ptime.Span.t'
    if t == 'string' and f in ('int64', 'uint64'):
        return 'int64'
    if t == 'string' and f == 'byte':
        return 'bytes'
    if t == 'string' and f == 'google-fieldmask':
        return 'string list'
    if t == 'integer':
        return 'int64' if f in ('int64', 'uint64') else ('uint32' if f == 'uint32' else 'int')
    if t == 'number':
        return 'float'
    if t == 'boolean':
        return 'bool'
    if t == 'string':
        return 'string'
    if t == 'any':
        return 'json'
    return 'other:' + str(t)


def output_only(p):
    return bool(p.get('readOnly')) or (p.get('description') or '').lstrip().startswith('Output only')


def reach(schemas, roots):
    """Schemas reachable from roots through $ref."""
    seen = set()
    todo = list(roots)
    while todo:
        s = todo.pop()
        if s in seen or s not in schemas:
            continue
        seen.add(s)

        def walk(p):
            if isinstance(p, dict):
                if '$ref' in p:
                    todo.append(p['$ref'])
                for v in p.values():
                    walk(v)
            elif isinstance(p, list):
                for v in p:
                    walk(v)
        walk(schemas[s].get('properties', {}))
    return seen


def methods(doc):
    def go(r):
        for m in (r.get('methods') or {}).values():
            yield m
        for rr in (r.get('resources') or {}).values():
            yield from go(rr)
    yield from go(doc)


def load_doc(name, version):
    if (name, version) in packaged:
        p = os.path.join(gcloud, 'gen/spec/%s.%s.json' % (name, version))
    else:
        p = os.path.join(disc_docs, '%s_%s.json' % (name, version))
    if not os.path.exists(p):
        return None
    return json.load(open(p))


groups = []
docs_with_groups = 0
ann_docs = 0
member_annotations = 0
for path in sorted(glob.glob(os.path.join(gcloud, 'gen/annotations/*.json'))):
    base = os.path.basename(path)[:-5]
    name, version = base.rsplit('.', 1)
    A = json.load(open(path))
    pres = A.get('presence')
    if not pres:
        continue
    ann_docs += 1
    if name in EXCLUDED:
        continue
    doc = load_doc(name, version)
    if doc is None:
        print('no document for', base)
        continue
    schemas = doc.get('schemas', {})
    # Request bodies: of field-mask methods; of merge-patch methods.
    mask_roots, sent_roots, mp_roots = set(), set(), set()
    for m in methods(doc):
        req = (m.get('request') or {}).get('$ref')
        if not req:
            continue
        sent_roots.add(req)
        params = m.get('parameters') or {}
        if any(p.get('format') == 'google-fieldmask' for p in params.values()):
            mask_roots.add(req)
        elif m.get('httpMethod') == 'PATCH' and name in MERGE_PATCH:
            mp_roots.add(req)
    mask_reach = reach(schemas, mask_roots)
    sent_reach = reach(schemas, sent_roots)
    mp_reach = reach(schemas, mp_roots)
    responses = {(m.get('response') or {}).get('$ref') for m in methods(doc)} - {None}
    resp_reach = reach(schemas, responses)
    any_group = False
    for sname, S in pres['schemas'].items():
        members = S.get('members', {})
        member_annotations += sum(1 for e in members.values() if e['class'] == 'oneof')
        by = collections.defaultdict(list)
        for m, e in members.items():
            if e['class'] == 'oneof':
                by[e['oneof']].append(m)
        if not by:
            continue
        any_group = True
        props = (schemas.get(sname) or {}).get('properties', {})
        msg = MSGS.get(S.get('message'))
        member_names = {value_name(m): m for m in props}
        for g, ms in sorted(by.items()):
            proto_alts = ([f['json'] for f in msg['fields'] if f['oneof'] == g] if msg else None)
            rec = {
                'api': base, 'packaged': (name, version) in packaged, 'schema': sname, 'group': g,
                'members': ms, 'size': len(ms),
                'proto_alts': proto_alts,
                'proto_missing_in_discovery': [a for a in (proto_alts or []) if a not in props],
                'discovery_not_annotated': [a for a in (proto_alts or []) if a in props and a not in ms],
                'output_only': [m for m in ms if output_only(props.get(m, {}))],
                'types': {m: ocaml_type(props.get(m, {}), schemas) for m in ms},
                'wkt': {m: members[m].get('wkt') for m in ms if members[m].get('wkt')},
                'wrapper': {m: members[m].get('wrapper') for m in ms if members[m].get('wrapper')},
                'enum': [m for m in ms if 'enum' in props.get(m, {})],
                'int64': [m for m in ms if props.get(m, {}).get('format') in ('int64', 'uint64')],
                'array_or_map': [m for m in ms if props.get(m, {}).get('type') in ('array',) or
                                 'additionalProperties' in props.get(m, {})],
                'not_in_discovery': [m for m in ms if m not in props],
                'unmatched_in_schema': S.get('unmatched', []),
                'mask_body': sname in mask_reach, 'mask_root': sname in mask_roots,
                'sent': sname in sent_reach, 'merge_patch': sname in mp_reach,
                'response': sname in resp_reach,
            }
            vg = value_name(g)
            rec['clash_member'] = member_names.get(vg)
            rec['clash_member_in_group'] = member_names.get(vg) in ms if member_names.get(vg) else False
            rec['keyword'] = snake(g) in KEYWORDS
            rec['clash_module_type'] = vg in MODULE_TYPES
            cons = [snake(m) for m in ms]
            rec['constructor_clash'] = len(set(cons)) != len(cons)
            groups.append(rec)
    if any_group:
        docs_with_groups += 1

json.dump(groups, open(out_json, 'w'), indent=1)


def table(sel, label):
    G = [g for g in groups if sel(g)]
    n = len(G)
    mem = sum(g['size'] for g in G)
    sizes = collections.Counter(g['size'] for g in G)
    print('\n## %s: %d groups, %d members, %d APIs, %d schemas' % (
        label, n, mem, len({g['api'] for g in G}), len({(g['api'], g['schema']) for g in G})))
    print('sizes:', dict(sorted(sizes.items())))
    psizes = collections.Counter(len(g['proto_alts']) if g['proto_alts'] is not None else None for g in G)
    print('proto sizes:', dict(sorted(psizes.items(), key=lambda kv: (kv[0] is None, kv[0] or 0))))
    c = collections.Counter()
    for g in G:
        oo = len(g['output_only'])
        c['oo members'] += oo
        c['groups all oo'] += oo == g['size']
        c['groups some oo'] += 0 < oo < g['size']
        tys = list(g['types'].values())
        c['groups same type'] += len(set(tys)) < len(tys)
        c['groups all same type'] += len(set(tys)) == 1 and len(tys) > 1
        c['members wkt'] += len(g['wkt'])
        c['groups with wkt'] += bool(g['wkt'])
        c['members wrapper'] += len(g['wrapper'])
        c['groups with wrapper'] += bool(g['wrapper'])
        c['members enum'] += len(g['enum'])
        c['groups with enum'] += bool(g['enum'])
        c['members int64'] += len(g['int64'])
        c['groups with int64'] += bool(g['int64'])
        c['members array/map'] += len(g['array_or_map'])
        c['members not in discovery'] += len(g['not_in_discovery'])
        c['members scalar (string/int/bool/float/bytes)'] += sum(
            1 for t in tys if t in ('string', 'int', 'int64', 'bool', 'float', 'bytes', 'uint32'))
        c['members message ($ref)'] += sum(1 for t in tys if t.startswith('ref:'))
        c['members json (any)'] += sum(1 for t in tys if t == 'json')
        c['size 1 groups'] += g['size'] == 1
        c['proto message not found'] += g['proto_alts'] is None
        complete = g['proto_alts'] is not None and not g['proto_missing_in_discovery'] and not g['discovery_not_annotated']
        c['complete (all proto alts annotated)'] += complete
        c['complete and size>=2'] += complete and g['size'] >= 2
        c['proto alt missing in discovery'] += bool(g['proto_missing_in_discovery'])
        c['proto alts missing (members)'] += len(g['proto_missing_in_discovery'])
        c['discovery member in proto group not annotated'] += bool(g['discovery_not_annotated'])
        c['proto single-field oneof'] += g['proto_alts'] is not None and len(g['proto_alts']) == 1
        c['in field-mask body (reach)'] += g['mask_body']
        c['in field-mask body (root)'] += g['mask_root']
        c['in merge-patch body (reach)'] += g['merge_patch']
        c['in a sent schema (reach)'] += g['sent']
        c['response only'] += g['response'] and not g['sent']
        c['neither sent nor response (reach)'] += not g['response'] and not g['sent']
        c['group name = other member'] += bool(g['clash_member']) and not g['clash_member_in_group']
        c['group name = own alternative'] += bool(g['clash_member_in_group'])
        c['group name keyword'] += g['keyword']
        c['group name t/patch'] += g['clash_module_type']
        c['constructor clash'] += g['constructor_clash']
    for k, v in c.items():
        print('  %-48s %d' % (k, v))
    return G


print('annotation files with presence:', ann_docs, '; documents with groups:', docs_with_groups,
      '; oneof member annotations:', member_annotations)
table(lambda g: True, 'All annotated documents')
table(lambda g: g['packaged'], 'Packaged (gen/apis)')
for api in sorted({g['api'] for g in groups if g['packaged']}):
    G = [g for g in groups if g['api'] == api]
    print('  %-24s groups %3d members %3d sizes %s' % (
        api, len(G), sum(g['size'] for g in G), dict(collections.Counter(g['size'] for g in G))))
