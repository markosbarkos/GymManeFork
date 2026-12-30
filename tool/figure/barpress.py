"""barpress.py [slugs] : how deep a bar that rests against the body sinks into it (thighs, hips, chest, back; hands and shoulders left out)"""
import sys; from here import HERE,TMP
from draw import *; from scipy.spatial import cKDTree
import trimesh
nm=rig.n; top=WW.argmax(1); bn=np.array([nm[i] for i in top]); hand=np.array([x[:2] in('hd','fb') or (x[0]=='f' and x[1:3].isdigit()) for x in bn]); keep=np.where(~hand)[0]
def rods(d):
    o=[]
    for gi,m in enumerate(d['mesh']):
        lo,hi=m.V.min(0),m.V.max(0)
        if hi[0]>.45 and lo[0]<-.45:
            P=m.V[np.abs(m.V[:,0])<.5]
            if len(P)<8: continue
            c=P[:,1:].mean(0); r=np.hypot(*(P[:,1:]-c).T); 
            if r.max()<.02: o.append((gi,c,float(r.max())))
    return o
def one(n):
    d=load(n); o=rods(d)
    if not o: return n,None
    loop=d['mode']=='loop'; us=np.arange(16)/16 if loop else (np.linspace(0,1,13) if d['mode']!='hold' else [0.]); best=[]
    for u in us:
        RR,XX,G_,W_=key(d,float(u)); P_,_=rig.skin(V,N,WW,RR,XX); Nn=vnormals(P_,T); t=cKDTree(P_[keep])
        for gi,c,r in o:
            R,q=G_[gi]; xs=np.linspace(-.5,.5,101); X=np.stack([xs,np.full(101,c[0]),np.full(101,c[1])],1)@R.T+q; dd,i=t.query(X,k=6); j=keep[i]; s=((P_[j]-X[:,None])*Nn[j]).sum(-1); lat=np.sqrt(np.maximum(0,dd**2-s**2)); s=np.where(lat<.03,s,-1).max(1); k=int(s.argmax()); best.append((float(s[k]+r),round(float(u),2),round(float(xs[k]),2),str(bn[j[k][0]]),np.round(Nn[j[k][0]],2).tolist()))
    best.sort(reverse=True); return n,best[:3]
if __name__=='__main__':
    L=sys.argv[1:] or [l.strip() for l in open('use.txt')]
    with Pool(2) as p: R=p.map(one,L,chunksize=4)
    R=[(b[0][0],n,b) for n,b in R if b]; R.sort(key=lambda x:-x[0])
    for a,n,b in R:
        if a>.004: print(f'{a*100:5.1f} cm {n:44s}',b[0][1:],'|',b[1][:2])
