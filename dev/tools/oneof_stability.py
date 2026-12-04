"""Oneof changes between two snapshots of googleapis (presence study's
extracts: gcloud-scratch/presence/out/{old3,old,cur}.json.gz, 13 APIs).

Usage: python3 -I dev/tools/oneof_stability.py OLD.json.gz CUR.json.gz"""
import collections
import gzip
import json
import sys

O = json.load(gzip.open(sys.argv[1]))
N = json.load(gzip.open(sys.argv[2]))


def index(A):
    msgs = {}
    for F in A['files'].values():
        if F['package'] in A['packages']:
            for full, M in F['messages'].items():
                if not M['map_entry']:
                    msgs[full] = M
    return msgs


def groups(M):
    """real oneof name -> {field number: json name}; and field number -> group"""
    g = collections.defaultdict(dict)
    of = {}
    for f in M['fields']:
        if f['oneof'] is not None and not f['proto3_optional']:
            name = M['oneofs'][f['oneof']]
            g[name][f['number']] = f['json']
            of[f['number']] = name
    return g, of


T = collections.Counter()
EX = collections.defaultdict(list)
for api in sorted(N):
    if not O.get(api) or not N.get(api):
        continue
    om, nm = index(O[api]), index(N[api])
    for full in sorted(set(om) & set(nm)):
        og, oof = groups(om[full])
        ng, nof = groups(nm[full])
        onums = {f['number'] for f in om[full]['fields']}
        T['common messages'] += 1
        T['groups (old)'] += len(og)
        for name, fs in ng.items():
            if name in og:
                for num, j in fs.items():
                    if num not in og[name]:
                        if num not in onums:
                            T['alternative added (new field) to existing group'] += 1
                            EX['added'].append('%s %s.%s +%s (old size %d)' % (api, full, name, j, len(og[name])))
                            T['added to size-%d group' % len(og[name])] += 1
                        else:
                            T['existing field moved into existing group'] += 1
                            EX['moved in'].append('%s %s.%s +%s' % (api, full, name, j))
                for num, j in og[name].items():
                    if num not in fs:
                        T['alternative removed from group'] += 1
                        EX['removed'].append('%s %s.%s -%s' % (api, full, name, j))
            else:
                same = [o for o, ofs in og.items() if set(ofs) == set(fs)]
                if same:
                    T['group renamed'] += 1
                    EX['renamed'].append('%s %s %s->%s' % (api, full, same[0], name))
                    continue
                old_fields = [num for num in fs if num in onums]
                if old_fields:
                    T['new group over existing fields'] += 1
                    EX['new over existing'].append('%s %s.%s %s' % (api, full, name, [fs[n] for n in old_fields]))
                else:
                    T['new group of new fields in existing message'] += 1
                    EX['new group'].append('%s %s.%s %s' % (api, full, name, sorted(fs.values())))
        for name in og:
            if name not in ng and not any(set(og[name]) == set(fs) for fs in ng.values()):
                T['group removed'] += 1
                EX['group removed'].append('%s %s.%s' % (api, full, name))
    T['messages added'] += len(set(nm) - set(om))
    T['groups in added messages'] += sum(len(groups(nm[m])[0]) for m in set(nm) - set(om))
for k, v in T.items():
    print('%-50s %d' % (k, v))
for k, l in EX.items():
    print('--', k)
    for x in l:
        print('   ', x)
