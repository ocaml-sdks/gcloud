# dev/tools/names_diff.py DIR: schema module names across two spec
# snapshots. DIR holds old/ and new/ (Discovery documents <api>.<version>.json)
# and gen_old/, gen_new/ (the <api>.<version>.names files of
# gcloud-gen --names). Prints the schemas whose module changed, and whether
# their spec did, the inline types removed or added, and the unions (proto
# oneof groups, lines "+oneof") formed, dissolved or changed.
import json, sys, os, glob
S=sys.argv[1].rstrip('/')+'/'
tot_changed=0
for f in sorted(glob.glob(S+'gen_new/*.names')):
    b=os.path.basename(f)[:-6]
    def load(p):
        d={}; lifted=set(); unions={}
        for l in open(p):
            f=l.rstrip('\n').split('\t')
            if f[0]=='+oneof': unions[f[1]]=f[2].split()
            elif f[0]=='-': lifted.add(f[1])
            else: d[f[0]]=f[1]
        return d,lifted,unions
    old,ol,ou=load(S+'gen_old/'+b+'.names'); new,nl,nu=load(S+'gen_new/'+b+'.names')
    oj=json.load(open(S+'old/'+b+'.json'))['schemas']; nj=json.load(open(S+'new/'+b+'.json'))['schemas']
    common=[k for k in old if k in new]
    ren=[(k,old[k],new[k]) for k in common if old[k]!=new[k]]
    added=[k for k in new if k not in old]; removed=[k for k in old if k not in new]
    lr=sorted(ol-nl); la=sorted(nl-ol)
    print(f"{b}: schemas {len(old)}->{len(new)} (+{len(added)} -{len(removed)}), renamed {len(ren)}, inline types -{len(lr)} +{len(la)}")
    for r in ren: print("   RENAMED", r, "spec changed" if oj.get(r[0])!=nj.get(r[0]) else "spec same")
    if lr or la: print("   inline removed:", lr[:10], "added:", la[:10])
    for u in sorted(set(ou)|set(nu)):
        a,c=ou.get(u),nu.get(u)
        if a==c: continue
        what=("formed" if a is None else "dissolved" if c is None else
              "alternatives added" if set(a)<set(c) else "changed")
        print("   UNION", u, what+":", a, "->", c)
    tot_changed+=len(ren)
print("total renamed", tot_changed)
