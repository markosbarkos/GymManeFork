"""holds.py [slugs] : hands that let go of what they hold: the distance from the grip to the nearest gear, over the whole movement"""
import sys; from here import HERE,TMP
from draw import *
from solve import *
import clip as CL
from scipy.spatial import cKDTree
HN=CL.rig.hand if hasattr(CL.rig,'hand') else None
import stage as ST
def CV(d,sd): c=d.get('curl'); return 0. if c is None else float(np.asarray(c)[:,'LR'.index(sd),0].max())
def dense(m):
    V=np.asarray(m.V,float); F=np.asarray(m.T if hasattr(m,'T') else m.F); P=[V]
    a,b,c=V[F[:,0]],V[F[:,1]],V[F[:,2]]; e=np.maximum(np.linalg.norm(b-a,axis=1),np.maximum(np.linalg.norm(c-b,axis=1),np.linalg.norm(a-c,axis=1)))
    for i in np.where(e>.02)[0]:
        n=int(min(60,np.ceil(e[i]/.012))); L=[(x/n,y/n) for x in range(n+1) for y in range(n+1-x)] if n<=14 else None
        if L is None:   # long thin triangles: along the longest edge only
            E=[(a[i],b[i]),(b[i],c[i]),(c[i],a[i])]; P+= [p+(q-p)*np.linspace(0,1,n+1)[:,None] for p,q in E]
        else: w=np.array(L); P.append(a[i]+(b[i]-a[i])*w[:,:1]+(c[i]-a[i])*w[:,1:])
    return np.concatenate(P)
def one(n):
    d=load(n); loop=d['mode']=='loop'; us=np.arange(48)/48 if loop else (np.linspace(0,1,25) if d['mode']!='hold' else [0.]); r={}
    M=[dense(m) for m in d['mesh']]
    if not M: return n,{}
    T=[cKDTree(x) for x in M]; o={'L':[],'R':[]}
    for u in us:
        RR,XX,G_,W_=key(d,float(u))
        for sd in 'LR':
            h=ST.IX['hd'+sd]; g=XX[h]+RR[h]@(ST.rig.gpt(sd,CV(d,sd))-ST.rig.J[h]); o[sd].append([t.query(R.T@(g-c))[0] for t,(R,c) in zip(T,G_)])
    for sd in 'LR':
        a=np.array(o[sd]); i=a.min(0).argmin(); m=a.min(1); r[sd]=(float(m.min()),float(m.max()),float(us[int(m.argmax())]),float(np.median(m)))
    return n,r
if __name__=='__main__':
    L=sys.argv[1:] or open(HERE+'/data/use.txt').read().split()
    from multiprocessing import Pool
    with Pool(2) as p: R=p.map(one,L,chunksize=4)
    out=[]
    for n,r in R:
        for sd,(lo,hi,u,md) in r.items():
            if md<.045 and hi-lo>.012: out.append((hi-lo,n,sd,lo,hi,u,md))
    out.sort(reverse=True)
    for d,n,sd,lo,hi,u,md in out: print(f'{n:44s} {sd}  {lo*100:5.1f} .. {hi*100:5.1f} cm, farthest at {u:.2f}, usually {md*100:.1f}')
