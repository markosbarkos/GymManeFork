"""draws only clean lines: no fill, no shading. every line has one fixed width, ends run out to a point like a pen"""
from inkpy import *; import cv2
BOLD=2.0
def widen(polys,feather=1.0):
    """polys: (n,3) x,y,width in pixels -> triangles with soft edges"""
    pos=[];al=[];idx=[];b=0
    for p in polys:
        if len(p)<2: continue
        d=np.diff(p[:,:2],axis=0); l=np.linalg.norm(d,axis=1); keep=np.r_[True,l>1e-3]; closed=abs(p[0,0]-p[-1,0])+abs(p[0,1]-p[-1,1])<2e-3
        p=p[keep]
        if len(p)<2: continue
        d=np.diff(p[:,:2],axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); n=np.c_[-d[:,1],d[:,0]]
        n0=np.r_[n[-1:] if closed else n[:1],n]; n1=np.r_[n,n[:1] if closed else n[-1:]]; m=n0+n1; m/=np.maximum(np.linalg.norm(m,axis=1,keepdims=True),1e-6); m=m/np.maximum((m*n0).sum(1),.6)[:,None]
        h=p[:,2]/2; f=feather/2; o=h+f; i=np.maximum(h-f,0); a=np.minimum(1,p[:,2]/feather); a=np.minimum(a,1)
        for off,al_ in ((-o,0),(-i,1),(i,1),(o,0)): pos.append(p[:,:2]+m*off[:,None]); al.append(a*al_)
        k=len(p); r=np.arange(k-1)
        for j in range(3): q=b+j*k+r; idx.append(np.stack([q,q+1,q+k,q+1,q+k+1,q+k],1))
        b+=4*k
    if not pos: return np.zeros((0,2)),np.zeros(0),np.zeros((0,3),int)
    return np.concatenate(pos),np.concatenate(al),np.concatenate(idx)
def trace(M,cam,feats,gear,W,q=1.,minlen=8,g=(.005,.018),fine=True,wires=()):
    """all visible lines as (x,y,width)"""
    V,T=M['V'],M['T']; E,ne=M['E']; N=M['N']; w_,h_=cam.w,cam.h
    Pv=fa(cam.view(V)); Nv=fa(N@cam.R.T); S=fa(cam.screen(Pv)); Ti=ia(T); zb=np.empty((int(h_*q),int(w_*q)),np.float32); L.zbuf(len(V),P(S),len(T),P(Ti),zb.shape[1],zb.shape[0],Fl(q),P(zb))
    bon=np.zeros(len(V),np.float32); b_=M.get('bon'); bon[:len(b_)]=b_; out=np.empty((200000,4),np.float32); st=np.empty(50000,np.int32); ns=L.contours(len(V),P(Pv),P(Nv),P(S),len(T),P(Ti),P(E),ne,Fl(cam.D),P(zb),zb.shape[1],zb.shape[0],Fl(q),Fl(g[0]),Fl(g[1]),P(bon),P(out),P(st),200000); R=[]
    def ss(a,b,x): x=np.clip((x-a)/(b-a),0,1); return x*x*(3-2*x)
    for i in range(ns):
        p=out[st[i]:st[i+1]].astype(float)
        if len(p)<3 or p[:,3].max()<.05: continue
        w=(1+(BOLD-1)*ss(.012,.050,p[:,2]))*p[:,3]**.75; q_=np.c_[p[:,:2],w*W]
        for s in split(silk(q_)): 
            if np.linalg.norm(np.diff(s[:,:2],axis=0),axis=1).sum()>=minlen: R.append(s)
    for f in feats:
        if f.get('fine') and not fine: continue
        tri,uv=f['t'],f['u']; w=np.c_[1-uv.sum(1),uv]; X=(V[tri]*w[...,None]).sum(1); Nn=(N[tri]*w[...,None]).sum(1); Nn/=np.linalg.norm(Nn,axis=1,keepdims=True); X=X+Nn*.002; pv=cam.view(X); s=fa(cam.screen(pv)); vd=np.array([0,0,cam.D])-pv; vd/=np.linalg.norm(vd,axis=1,keepdims=True); F=fa(((Nn@cam.R.T)*vd).sum(1)); a=np.empty(len(X),np.float32)
        L.feat(len(X),P(s),P(F),P(zb),zb.shape[1],zb.shape[0],Fl(q),Fl(.008),Fl(-.02 if f.get('crease') else .12),Fl(.12 if f.get('crease') else .40),P(a))
        if a.max()<.05: continue
        for z in split(silk(np.c_[s[:,:2],a**.75*f['w']*W].astype(float))): R.append(z)
    for P_,n1,n2,k in gear:
        v_=cam.view(P_); vd=np.array([0,0,cam.D])-v_; vd/=np.linalg.norm(vd,axis=1,keepdims=True); f1=((n1@cam.R.T)*vd).sum(1); f2=((n2@cam.R.T)*vd).sum(1); m=n1+n2; m=m/np.maximum(1e-6,np.linalg.norm(m,axis=1,keepdims=True)); s=fa(cam.screen(cam.view(P_+m*.0015))); F=fa(np.maximum(f1,f2)); a=np.empty(len(P_),np.float32); L.feat(len(P_),P(s),P(F),P(zb),zb.shape[1],zb.shape[0],Fl(q),Fl(.006),Fl(0.),Fl(.08),P(a))
        if a.max()<.05: continue
        w=(BOLD-(BOLD-1)*ss(-.02,.12,np.minimum(f1,f2)))*np.where(k<.9,.95,1.)
        for z in split(silk(np.c_[s[:,:2],a**.75*w*W].astype(float),smooth=False)): R.append(z)
    for r_,X in wires:
        s=fa(cam.screen(cam.view(X)+np.array([0,0,r_]))); a=np.empty(len(X),np.float32); L.feat(len(X),P(s),P(fa(np.ones(len(X)))),P(zb),zb.shape[1],zb.shape[0],Fl(q),Fl(.012),Fl(0.),Fl(.5),P(a))
        if a.max()<.05: continue
        for z in split(silk(np.c_[s[:,:2],a**.75*BOLD*.9*W].astype(float),smooth=False)): R.append(z)
    return R
def split(p,tiny=.12):
    """cuts a line where it is hidden"""
    v=p[:,2]>tiny; out=[]; i=0; n=len(p)
    while i<n:
        if not v[i]: i+=1; continue
        j=i
        while j+1<n and v[j+1]: j+=1
        a,b=max(0,i-1),min(n,j+2)
        if b-a>1: out.append(p[a:b])
        i=j+1
    return out
def silk(p,near=1.0,far=5.0,smooth=True):
    n=len(p)
    if n<3: return p
    closed=abs(p[0,0]-p[-1,0])+abs(p[0,1]-p[-1,1])<1e-3; k=[0]
    for i in range(1,n-1):
        if np.hypot(*(p[i,:2]-p[k[-1],:2]))>=near: k.append(i)
    if len(k)>1 and np.hypot(*(p[n-1,:2]-p[k[-1],:2]))<near: k.pop()
    k.append(n-1); p=p[k]; n=len(p)
    if n<3: return p
    if smooth:
        q=p.copy(); q[1:-1]=.25*p[:-2]+.5*p[1:-1]+.25*p[2:]
        if closed: q[0]=q[-1]=.25*p[-2]+.5*p[0]+.25*p[1]
        p=q
    out=[p[0]]
    for i in range(n-1):
        a=p[i-1] if i>0 else (p[-2] if closed else 2*p[0]-p[1]); b,c=p[i],p[i+1]; d=p[i+2] if i+2<n else (p[1] if closed else 2*p[-1]-p[-2]); l=np.hypot(*(c[:2]-b[:2])); m=min(8,int(np.ceil(l/far))) if smooth else 1; l0=max(1e-6,np.hypot(*(b[:2]-a[:2]))); l2=max(1e-6,np.hypot(*(d[:2]-c[:2]))); l=max(l,1e-6); t1=((b-a)/l0*l+(c-b)/l*l0)/(l0+l)*l; t2=((c-b)/l*l2+(d-c)/l2*l)/(l+l2)*l
        for j in range(1,m):
            u=j/m; u2=u*u; u3=u2*u; r=(2*u3-3*u2+1)*b+(u3-2*u2+u)*t1+(-2*u3+3*u2)*c+(u3-u2)*t2; r[2]=b[2]+(c[2]-b[2])*u; out.append(r)
        out.append(c)
    return np.array(out)
def paint(polys,w,h,ink=(255,255,255),bg=0xFF1C1C1C,surf=None):
    sf=surf or skia.Surface(w,h); c=sf.getCanvas()
    if surf is None: c.clear(bg)
    x,a,id=widen(polys)
    if len(x):
        ci=((np.clip(a,0,1)*255).astype(np.uint32)<<24|(ink[0]<<16|ink[1]<<8|ink[2])); pt=[skia.Point(*p) for p in x.tolist()]
        c.drawVertices(skia.Vertices(skia.Vertices.VertexMode.kTriangles_VertexMode,pt,pt,ci.tolist(),id.reshape(-1).tolist()),skia.Paint(AntiAlias=True),skia.BlendMode.kDst)
    return sf
