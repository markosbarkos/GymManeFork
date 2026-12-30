"""unreached.py [slugs] : hands and feet that do not get to where they should be (arm or leg too short), in centimetres"""
import sys,io,contextlib; ARGS__=sys.argv[1:]; from here import HERE,TMP
with contextlib.redirect_stdout(io.StringIO()): from moves_end import *
from multiprocessing import Pool
def one(n):
    e=BOOK[n]; o={}
    for u in (np.arange(12)/12 if e.mode=='loop' else np.linspace(0,1,9) if e.mode=='rep' else [0.]):
        c=e.solve(float(u))
        for sd in 'LR':
            a=c.p.get('arm'+sd,{})
            if 'g' in a: d=np.linalg.norm(c.grip(sd)-np.asarray(a['g'],float))*100; o.setdefault('arm'+sd,[]).append((round(float(d),1),round(float(u),2)))
            r=c.info['leg'+sd]
            if r>1.0005: o.setdefault('leg'+sd,[]).append((round((r-1)*(rig.leg[sd]['l1']+rig.leg[sd]['l2'])*100,1),round(float(u),2)))
    return n,{k:max(v) for k,v in o.items() if max(v)[0]>.25}
if __name__=='__main__':
    L=ARGS__ or [l.strip() for l in open(HERE+'/data/use.txt')]
    with Pool(2) as p: R=[r for r in p.imap_unordered(one,L,chunksize=8) if r[1]]
    R.sort(key=lambda r:-max(v[0] for v in r[1].values()))
    for n,o in R: print(f'{n:44s}',o)
    print(len(L),'checked,',len(R),'too short')
