"""gripcheck.py [slugs] : for every hand closed around a handle: does the handle really run through the fist (angle, distance) and is it as thick as the fist expects"""
import sys; from here import HERE,TMP
from draw import *
with contextlib.redirect_stdout(io.StringIO()): import moves_end
import handbook as HB
J=rig.J
def fitrod(P,Tr,g,la):
    """axis, point and radius of the handle around g"""
    A=P[Tr]; c=A.mean(1); L_=np.linalg.norm(A-A[:,[1,2,0]],axis=2).max(1); d=np.linalg.norm(c-g,axis=1); k=d<np.maximum(.07,L_*.6+.02)
    if k.sum()<4: return None
    A=A[k]; n=np.cross(A[:,1]-A[:,0],A[:,2]-A[:,0]); ar=np.linalg.norm(n,axis=1); ok=ar>1e-9; A,n,ar=A[ok],n[ok]/ar[ok][:,None],ar[ok]
    # only the part inside the hand: closest point of every triangle to the grip line within 4.5 cm
    w=np.random.RandomState(0).dirichlet((1,1,1),160); S=np.einsum('kj,njd->nkd',w,A).reshape(-1,3); N_=np.repeat(n,160,0); r=S-g; x=r@la; y=np.linalg.norm(r-np.outer(x,la),axis=1); m=(np.abs(x)<.045)&(y<.045)&(np.abs(N_@la)<.93)
    if m.sum()<8: return None
    S,N_=S[m],N_[m]; C=(N_[:,:,None]*N_[:,None,:]).mean(0); v,U=np.linalg.eigh(C); ax=U[:,0]*np.sign(U[:,0]@la+1e-9); 
    if v[0]>.12: return ('odd',v[0])
    B=np.stack([U[:,1],U[:,2]],1); q=(S-g)@B; nn=N_@B; M=np.c_[nn,np.ones(len(nn))]*1.; s=np.linalg.lstsq(M,(q*nn).sum(1),rcond=None)[0]      # centre and radius: (q-c).n = r
    return ax,B@s[:2],float(s[2]),float(v[0])
def one(n):
    d=load(n); loop=d['mode']=='loop'; us=(0,.25,.5,.75) if loop else (0,.5,1) if d['mode']!='hold' else (0,); o=[]
    for h,sd in enumerate('LR'):
        x=HB.H.get(n,{}).get(sd); 
        for u in us:
            RR,XX,G_,W_=key(d,float(u)); i=int(round(u*(len(d['curl'])-1))); c=float(d['curl'][min(len(d['curl'])-1,i),h,0]); 
            if c<.79 or x is not None and x['kind']!='bar': continue
            sp=x or HB.BAR; a=dict(curl=c); hw=rig.hold(sd,dict(a,hb=HB.place(n,sd,a))); R=RR[IX['hd'+sd]]; g=XX[IX['hd'+sd]]+R@(hw['g']-J[IX['hd'+sd]]); la=R@hw['lat']; best=None
            for m,(Rg,t) in zip(d['mesh'],G_):
                P=m.V@Rg.T+t; 
                if np.linalg.norm(np.maximum(0,np.maximum(P.min(0)-g,g-P.max(0))))>.06: continue
                f=fitrod(P,m.T,g,la)
                if f is None or isinstance(f[0],str): continue
                q=(float(np.degrees(np.arccos(min(1,abs(f[0]@la))))),float(np.linalg.norm(f[1])*100),f[2]*100)
                best=q if best is None or q[1]+q[0]/12<best[1]+best[0]/12 else best
            wd=99.
            for r_,p in W_:
                a_,b_=p[:-1],p[1:]; v=b_-a_; t=np.clip(((g-a_)*v).sum(1)/np.maximum(1e-12,(v*v).sum(1)),0,1); e=np.linalg.norm(a_+v*t[:,None]-g,axis=1)*100; i_=int(e.argmin())
                if e[i_]<wd: wd=float(e[i_]); q=(float(np.degrees(np.arccos(min(1,abs(nrm(v[i_])@la))))),wd,r_*100); best=q if best is None or best[0]>20 and wd<best[1] and wd<4 or wd<1.2 and best[1]>2 else best
            o.append((n,sd,float(u),best if best is not None and best[1]<12 else None,sp['r'],wd))
    return o
if __name__=='__main__':
    L=sys.argv[1:] or [l.strip() for l in open('use.txt')]
    with Pool(2) as p: R=[x for r in p.imap_unordered(one,L,chunksize=6) for x in r]
    bad=[]; none={}
    for n,sd,u,b,r,wd in R:
        if b is None: 
            if wd>3: none.setdefault(n,[]).append((sd,u,round(wd,1)))
            continue
        s=max(0,b[0]-8)/6+max(0,b[1]-.5)/.5+abs(b[2]-r)/.4
        if s>1: bad.append((s,n,sd,u,round(b[0]),round(b[1],1),round(b[2],2),r))
    bad.sort(reverse=True); seen=set(); print(len(R),'fists,',len({b[1] for b in bad}),'movements to look at')
    for s,n,sd,u,a,o,rr,r in bad:
        if n in seen: continue
        seen.add(n); print(f'{n:42s}{sd} u {u:4.2f}  angle {a:3d}  off {o:4.1f} cm  thick {rr:5.2f} (fist {r})')
    print('nothing in the fist:',{k:v[:2] for k,v in none.items()})
