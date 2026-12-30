"""planes.py [slugs] : every flat face of the gear (and the floor) that a part of the body lies, sits or stands on: how far that part is off it (+) or in it (-), in mm, over the whole movement"""
import sys; from here import HERE,TMP
from collide import *
PARTS=['head','chest','belly','hipL','hipR','hips','thighL','thighR','shinL','shinR','footL','footR','upperL','upperR','foreL','foreR','handL','handR']
def faces_of(m,amin=.012):
    """flat faces of one piece: (point, way out, two directions, size) in its own frame"""
    V_=np.asarray(m.V,float); T_=np.asarray(m.T); a=V_[T_]; n=np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]); L=np.linalg.norm(n,axis=1); k=L>1e-10; T_,a,n,L=T_[k],a[k],n[k]/L[k][:,None],L[k]/2; d=(a[:,0]*n).sum(1); key=np.round(np.c_[n*40,d*400]).astype(int); o=[]
    for u in np.unique(key,axis=0):
        q=(np.abs(key-u)<=1).all(1)
        if L[q].sum()<amin: continue
        N1=nrm((n[q]*L[q][:,None]).sum(0)); P=a[q].reshape(-1,3); c=P.mean(0)
        # pieces of one plane that do not touch are looked at one by one
        import scipy.sparse as sp, scipy.sparse.csgraph as cg
        idx=np.unique(np.round(P,4),axis=0,return_inverse=True)[1].reshape(-1,3); K=idx.max()+1; G_=sp.coo_matrix((np.ones(len(idx)*2),(np.r_[idx[:,0],idx[:,1]],np.r_[idx[:,1],idx[:,2]])),shape=(K,K)); lab=cg.connected_components(G_,directed=False)[1][idx[:,0]]
        for g in np.unique(lab):
            Q=a[q][lab==g].reshape(-1,3); A_=L[q][lab==g].sum()
            if A_<amin: continue
            c=Q.mean(0); w=np.linalg.svd(Q-c,full_matrices=False)[2]; x=nrm(w[0]-N1*(w[0]@N1)); y=np.cross(N1,x); X=np.c_[(Q-c)@x,(Q-c)@y]; lo,hi=X.min(0),X.max(0)
            if A_<.55*np.prod(hi-lo): 
                b=None
                for t in np.arange(0,np.pi/2,np.pi/36): x2=x*np.cos(t)+y*np.sin(t); y2=np.cross(N1,x2); Y=np.c_[(Q-c)@x2,(Q-c)@y2]; s=np.prod(Y.max(0)-Y.min(0)); b=(s,x2,y2,Y.min(0),Y.max(0)) if b is None or s<b[0] else b
                x,y,lo,hi=b[1:]
            if not any(np.allclose(N1,z[1],atol=.03) and abs((c-z[0])@N1)<.003 and np.linalg.norm(c-z[0])<.02 for z in o): o.append((c,N1,x,y,lo,hi))
    return o
_FO={}
def fo(m):
    if id(m) not in _FO: _FO[id(m)]=(m,faces_of(m))
    return _FO[id(m)][1]
def heights(P_,pl,R=np.eye(3),t=np.zeros(3),edge=.004,deep=.075,Nn=None):
    """for every part of the body: the height of its lowest point over this face, inside the outline of the face"""
    c,n,x,y,lo,hi=pl; Q=(P_-t)@R-c; h=Q@n; a,b=Q@x,Q@y; m=(a>lo[0]+edge)&(a<hi[0]-edge)&(b>lo[1]+edge)&(b<hi[1]-edge)&(h>-deep)&(h<.06); o={}
    for p in PARTS:
        k=m&(VP==p)
        if k.any():
            j=np.where(k)[0][int(h[k].argmin())]
            if h[VP==p].mean()<.004 or Nn is not None and (Nn[j]@R)@n>-.45: continue      # behind the face, or the skin there looks another way
            o[p]=(float(h[j]),int((h[k]<.012).sum()))
    return o
FLOOR=(np.zeros(3),np.array([0,1.,0]),np.array([1.,0,0]),np.array([0,0,1.]),np.array([-3.,-3]),np.array([3.,3]))
def two(n):
    d=load(n); loop=d['mode']=='loop'; us=np.arange(12)/12 if loop else (np.linspace(0,1,7) if d['mode']!='hold' else [0.]); r={}
    for u in us:
        RR,XX,G_,_=key(d,float(u)); P_,_=rig.skin(V,N,WW,RR,XX); Nn=vnormals(P_,T)
        for gi,(m,(R,t)) in enumerate([(None,(np.eye(3),np.zeros(3)))]+list(zip(d['mesh'],G_))):
            for fi,pl in enumerate([FLOOR] if m is None else fo(m)):
                for p,(h,k) in heights(P_,pl,R,t,Nn=Nn).items(): r.setdefault((gi-1,fi,p),[]).append((h*1000,k,float(u)))
        for (gi,fi,p),v in r.items(): pass
    return n,[(k,min(v)[0],min(v)[2],max(v)[0],len(v),len(us),max(x[1] for x in v)) for k,v in r.items()]
if __name__=='__main__':
    import time; t0=time.time(); L=[a for a in sys.argv[1:] if a[0]!='-'] or open(HERE+'/data/use.txt').read().split()
    with Pool(2) as p: R=dict(p.imap_unordered(two,L,chunksize=4))
    pickle.dump(R,open(TMP+'/planes.pkl','wb')); print(len(L),'movements in',round(time.time()-t0),'s')
    if '-v' in sys.argv:
        for n,r in R.items():
            for k,lo,u,hi,c,m,q in sorted(r,key=lambda x:x[1]): print(f'{n:40s} gear {k[0]:2d} face {k[1]:2d} {k[2]:7s} lowest {lo:6.1f} at {u:.2f}, highest {hi:6.1f}, {c}/{m} moments, {q} points')
    else:
        o=[(lo,n,k,u,hi,c,m,q) for n,r in R.items() for k,lo,u,hi,c,m,q in r if lo<-float(next((a[2:] for a in sys.argv if a[:2]=='-l'),'16')) and k[2][:4]!='hand']; o.sort(); D={}
        for lo,n,k,u,hi,c,m,q in o: D.setdefault(n,[]).append(f'{k[2]} {lo:.0f}'+(f'..{hi:.0f}' if hi-lo>3 else '')+f' (gear {k[0]}.{k[1]}, {u:.2f})')
        print(len(D),'movements with a part deeper than allowed'); [print(f'{n:42s}','; '.join(v[:7])) for n,v in D.items()]
