"""clip.py [slugs] : how deep the gear goes into the body (not the hands), every movement at many moments"""
import sys; from here import HERE,TMP
from draw import *; from scipy.spatial import cKDTree
names_=rig.n; top=WW.argmax(1); bn=np.array([names_[i] for i in top]); hand=np.array([x[:2]=='hd' or (x[0]=='f' and x[1:3].isdigit()) for x in bn]); keep=np.where(~hand)[0]
def one(n):
    d=load(n); loop=d['mode']=='loop'; us=np.arange(32)/32 if loop else (np.linspace(0,1,21) if d['mode']!='hold' else [0.]); best=[]
    for u in us:
        RR,XX,G_,W_=key(d,float(u)); P_,_=rig.skin(V,N,WW,RR,XX); Nn=vnormals(P_,T); t=cKDTree(P_[keep])
        for gi,(m,(R,o)) in enumerate(zip(d['mesh'],G_)):
            g=m.V@R.T+o; q,i=t.query(g,distance_upper_bound=.13); ok=np.isfinite(q)
            if not ok.any(): continue
            j=keep[i[ok]]; dep=((P_[j]-g[ok])*Nn[j]).sum(1); lat=np.sqrt(np.maximum(0,q[ok]**2-dep**2)); dep=np.where(lat<.05,dep,0); k=int(np.argmax(dep))
            if dep[k]>.02: best.append((float(dep[k]),int((dep>.02).sum()),gi,round(float(u),3),str(bn[j[k]]),bool(np.ptp(np.array([x[1] for x in [G_[gi]]]),axis=0).max()>0)))
    best.sort(reverse=True)
    mv=[bool(np.ptp(t_,axis=0).max()>.01 or np.abs(R-R[:1]).max()>.01) for _,R,t_ in d['gear']]
    return n,[b[:5]+(mv[b[2]],) for b in best[:200]]
if __name__=='__main__':
    L=sys.argv[1:] or open(HERE+'/data/use.txt').read().split()
    with Pool(2) as p: R=p.map(one,L,chunksize=4)
    pickle.dump(R,open(TMP+'/clip.pkl','wb')); o=[]
    for n,b in R:
        for mv in(True,False):
            c=[x for x in b if x[5]==mv]
            if c: o.append((c[0][0],n,'moving' if mv else 'fixed',c[0][1],c[0][3],c[0][4],len({x[3] for x in c}),round(min(x[3] for x in c),2),round(max(x[3] for x in c),2)))
    o.sort(reverse=True)
    for x in o: print(f'{x[0]*100:5.1f} cm {x[1]:44s} {x[2]:6s} {x[3]:4d} points at {x[4]:.2f} in {x[5]:6s} {x[6]} moments {x[7]}-{x[8]}')
