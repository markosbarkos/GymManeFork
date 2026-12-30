"""slides.py [slugs] : hands that slide along what they hold: the grip seen from the gear, over the whole movement"""
import sys; from here import HERE,TMP
from holds import *
def two(n):
    d=load(n); loop=d['mode']=='loop'; us=np.arange(48)/48 if loop else (np.linspace(0,1,25) if d['mode']!='hold' else [0.]); r={}
    M=[dense(m) for m in d['mesh']]
    if not M: return n,{}
    T=[cKDTree(x) for x in M]; o={'L':[],'R':[]}; q={'L':[],'R':[]}
    for u in us:
        RR,XX,G_,W_=key(d,float(u))
        for sd in 'LR':
            h=ST.IX['hd'+sd]; g=XX[h]+RR[h]@(ST.rig.gpt(sd,CV(d,sd))-ST.rig.J[h]); o[sd].append([t.query(R.T@(g-c))[0] for t,(R,c) in zip(T,G_)]); q[sd].append([R.T@(g-c) for R,c in G_])
    for sd in 'LR':
        a=np.array(o[sd]); b=np.array(q[sd]); near=[i for i in range(a.shape[1]) if np.median(a[:,i])<.045]
        if not near: continue
        k=min(near,key=lambda i:np.ptp(b[:,i],axis=0).max()); w=np.ptp(b[:,k],axis=0); r[sd]=(float(w.max()),k,w.round(3).tolist())
    return n,r
if __name__=='__main__':
    L=sys.argv[1:] or open(HERE+'/data/use.txt').read().split()
    from multiprocessing import Pool
    with Pool(2) as p: R=p.map(two,L,chunksize=4)
    out=[(v[0],n,sd,v[1],v[2]) for n,r in R for sd,v in r.items() if v[0]>.012]; out.sort(reverse=True)
    for d,n,sd,k,w in out: print(f'{n:44s} {sd}  {d*100:5.1f} cm along piece {k} {w}')
