"""air.py [slugs] : closed hands that hold nothing: neither gear within reach nor another hand, although there is gear nearby"""
import sys; from here import HERE,TMP
from holds import *
def curl(d,u,sd):
    e=None; return None
def two(n):
    d=load(n); loop=d['mode']=='loop'; us=np.arange(12)/12 if loop else (np.linspace(0,1,9) if d['mode']!='hold' else [0.]); M=[dense(m) for m in d['mesh']]
    if not M: return n,{}
    T=[cKDTree(x) for x in M]; r={}; IX=ST.IX; J=ST.rig.J
    tips={sd:[i for i,x in enumerate(ST.rig.n) if x[0]=='f' and x[1:3].isdigit() and x.endswith(sd)] for sd in 'LR'}
    for sd in 'LR':
        o=[]; hh=[]; cu=[]
        for u in us:
            RR,XX,G_,W_=key(d,float(u)); h=IX['hd'+sd]; g=XX[h]+RR[h]@(ST.rig.gpt(sd,CV(d,sd))-J[h]); o.append([t.query(R.T@(g-c))[0] for t,(R,c) in zip(T,G_)])
            h2=IX['hd'+('R' if sd=='L' else 'L')]; g2=XX[h2]+RR[h2]@(ST.rig.gpt('R' if sd=='L' else 'L',CV(d,'R' if sd=='L' else 'L'))-J[h2]); hh.append(np.linalg.norm(g-g2))
            if tips[sd]: P=XX[tips[sd]]; Q=(J[tips[sd]]-J[h])@RR[h].T+XX[h]; cu.append(np.linalg.norm(P-Q,axis=1).max())
        a=np.array(o); m=a.min(1); r[sd]=(float(m.min()),float(np.median(m)),float(np.min(hh)),float(np.median(cu)) if cu else -1,int(a.min(0).argmin()))
    return n,r
if __name__=='__main__':
    L=sys.argv[1:] or open(HERE+'/data/use.txt').read().split()
    from multiprocessing import Pool
    with Pool(2) as p: R=p.map(two,L,chunksize=4)
    out=[(lo,n,sd,md,hh,cu,i) for n,r in R for sd,(lo,md,hh,cu,i) in r.items() if .034<lo<.20 and hh>.07]
    for lo,n,sd,md,hh,cu,i in sorted(out): print(f'{n:44s} {sd} nearest {lo*100:5.1f} usual {md*100:5.1f} cm piece {i} other hand {hh*100:5.1f} fingers bent {cu*100:.1f}')
