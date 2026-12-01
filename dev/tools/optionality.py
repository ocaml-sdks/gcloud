# dev/tools/optionality.py [SPEC_DIR]: the signals of requiredness of a few
# schemas' members (dev/notes/optionality.md), from gen/spec by default.
import json, re, sys
D=(sys.argv[1] if len(sys.argv)>1 else 'gen/spec')+'/'
cases=[('storage.v1',['Bucket','Object']),('pubsub.v1',['Topic','Subscription']),('compute.v1',['Instance'])]
for api, names in cases:
    d=json.load(open(D+api+'.json'))
    for n in names:
        props=d['schemas'][n]['properties']
        req=[k for k,p in props.items() if (p.get('description') or '').lstrip().startswith('Required')]
        out=[k for k,p in props.items() if (p.get('description') or '').lstrip().startswith(('Output only','[Output Only]')) or p.get('readOnly')]
        outd=[k for k,p in props.items() if (p.get('description') or '').lstrip().startswith(('Output only','[Output Only]'))]
        ro=[k for k,p in props.items() if p.get('readOnly')]
        ann=[k for k,p in props.items() if 'required' in p.get('annotations',{})]
        coll=[k for k,p in props.items() if p.get('type')=='array' or 'additionalProperties' in p]
        c=set(req)|set(out)
        print(f"{api} {n}: members={len(props)} Required.={len(req)} OutputOnly(desc)={len(outd)} readOnly={len(ro)} out|ro={len(out)} annotations.required={len(ann)} lists/maps={len(coll)} (c)plain={len(c)} (c)+lists/maps={len(c|set(coll))}")
        print("   required:",req)
        print("   ann:",ann)
        print("   out-not-ro:",sorted(set(outd)-set(ro)), "ro-not-out:", sorted(set(ro)-set(outd)))
