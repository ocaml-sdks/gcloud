"""Extra checks over groups.json (oneof_measure.py): recursion, name clashes with
predefined types and constructors, synthetic oneof names.
Usage: python3 -I dev/tools/oneof_measure2.py GCLOUD DISC_DOCS groups.json"""
import collections, json, os, re, sys
gcloud, disc, gj = sys.argv[1:4]
G = json.load(open(gj))
PREDEF = {'string', 'int', 'int32', 'int64', 'nativeint', 'float', 'bool', 'char', 'bytes', 'unit',
          'list', 'option', 'array', 'result', 'exn', 'ref', 'lazy_t', 'format', 'format4', 'format6',
          'seq', 'in_channel', 'out_channel', 't', 'patch'}
STD_CONS = {'Ok', 'Error', 'Some', 'None', 'Other'}
def snake(s):
    s = re.sub(r'([a-z0-9])([A-Z])', r'\1_\2', s)
    s = re.sub(r'([A-Z]+)([A-Z][a-z])', r'\1_\2', s)
    return re.sub(r'[^A-Za-z0-9_]', '_', s).lower()
def cons(m):
    n = snake(m)
    return n[:1].upper() + n[1:]
docs = {}
def doc(api):
    if api not in docs:
        name, version = api.rsplit('.', 1)
        p = os.path.join(gcloud, 'gen/spec/%s.json' % api)
        if not os.path.exists(p):
            p = os.path.join(disc, '%s_%s.json' % (name, version))
        docs[api] = json.load(open(p))['schemas']
    return docs[api]
def refs(p):
    out = set()
    def walk(x):
        if isinstance(x, dict):
            if '$ref' in x: out.add(x['$ref'])
            for v in x.values(): walk(v)
        elif isinstance(x, list):
            for v in x: walk(v)
    walk(p)
    return out
def reaches(schemas, start_refs, target):
    seen, todo = set(), list(start_refs)
    while todo:
        s = todo.pop()
        if s == target: return True
        if s in seen or s not in schemas: continue
        seen.add(s)
        todo.extend(refs(schemas[s].get('properties', {})))
    return False
for label, sel in (('all', lambda g: True), ('packaged', lambda g: g['packaged'])):
    c = collections.Counter(); ex = collections.defaultdict(set)
    for g in G:
        if not sel(g): continue
        big = g['size'] >= 2
        sc = doc(g['api'])
        props = sc[g['schema']].get('properties', {})
        rec = any(reaches(sc, refs(props[m]), g['schema']) for m in g['members'])
        direct = any(g['schema'] in refs(props[m]) for m in g['members'])
        c['recursive (alt reaches schema)' + (' size>=2' if big else ' size1')] += rec
        c['directly self-referencing alt'] += direct
        if rec and big: ex['rec'].add(g['api'] + ' ' + g['schema'] + '.' + g['group'])
        tn = snake(g['group'])
        if tn in PREDEF:
            c['group = predefined/module type name' + (' size>=2' if big else '')] += 1
            ex['predef'].add(tn)
        cs = [cons(m) for m in g['members']]
        if set(cs) & STD_CONS:
            c['constructor = Ok/Error/Some/None/Other' + (' size>=2' if big else '')] += 1
            ex['cons'].update(set(cs) & STD_CONS)
        c['group name starts with _'] += g['group'].startswith('_')
        c['groups size>=2'] += big
        c['members in groups size>=2'] += g['size'] if big else 0
        c['schemas with a group size>=2'] += 0
    print('==', label)
    for k, v in sorted(c.items()): print('  %-50s %d' % (k, v))
    for k, v in ex.items(): print('  ', k, sorted(v)[:40])
    S = {(g['api'], g['schema']) for g in G if sel(g) and g['size'] >= 2}
    print('  schemas with a group of size>=2:', len(S))
