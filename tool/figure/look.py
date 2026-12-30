import sys; from here import HERE,TMP
from inkpy import *; import cv2
def tone(Nv,base,z=None):
    l=np.array([-.42,.68,.6]); l/=np.linalg.norm(l); f=np.clip(Nv@l,0,1); r=np.clip(Nv[:,2],0,1)
    return base*(.42+.62*f+.16*r)[:,None]
def draw(M,cam,feats=None,width=2.3,bg=0xFF1C1C1C,ink=(255,255,255),base=None,fa_=(.10,.42),grid=False,q=.5,inner=.75,g=(.004,.02),surf=None,minlen=10,gear=None):
    V,T=M['V'],M['T']; E,ne=M['E'] if 'E' in M else edges(T); N=M.get('N'); N=vnormals(V,T) if N is None else N
    W,H=cam.w,cam.h; Pv=fa(cam.view(V)); Nv=fa(N@cam.R.T); S=fa(cam.screen(Pv)); Ti=ia(T)
    zb=np.empty((int(H*q),int(W*q)),np.float32); L.zbuf(len(V),P(S),len(T),P(Ti),zb.shape[1],zb.shape[0],Fl(q),P(zb))
    out=np.empty((200000,4),np.float32); st=np.empty(50000,np.int32)
    ns=L.contours(len(V),P(Pv),P(Nv),P(S),len(T),P(Ti),P(E),ne,Fl(cam.D),P(zb),zb.shape[1],zb.shape[0],Fl(q),Fl(g[0]),Fl(g[1]),P(out),P(st),200000)
    sf=surf or skia.Surface(W,H); c=sf.getCanvas()
    if surf is None: c.clear(bg)
    e1=S[T[:,1],:2]-S[T[:,0],:2]; e2=S[T[:,2],:2]-S[T[:,0],:2]; fr=e1[:,0]*e2[:,1]-e1[:,1]*e2[:,0]; vis=np.where(fr<0)[0]
    # drop what is fully hidden behind something nearer
    c3=S[T[vis]].astype(float); pts=np.concatenate([c3.mean(1)[:,None],c3],1); ix=np.clip((pts[...,0]*q).astype(int),0,zb.shape[1]-1); iy=np.clip((pts[...,1]*q).astype(int),0,zb.shape[0]-1); hid=(zb[iy,ix]>pts[...,2]+.006).all(1); vis=vis[~hid]
    o=vis[np.argsort(S[T[vis],2].mean(1))]
    b=M.get('col'); b=np.full((len(V),3),88.) if b is None else b
    col=np.clip(tone(Nv,b),0,255).astype(np.uint32); ci=0xFF000000|(col[:,0]<<16)|(col[:,1]<<8)|col[:,2]
    pt=[skia.Point(*p) for p in S[:,:2].tolist()]
    c.drawVertices(skia.Vertices(skia.Vertices.VertexMode.kTriangles_VertexMode,pt,pt,ci.tolist(),T[o].reshape(-1).tolist()),skia.Paint(AntiAlias=True),skia.BlendMode.kDst)
    polys=[]
    for i in range(ns):
        p=out[st[i]:st[i+1]][:,[0,1,3]].astype(float)
        if len(p)<3 or np.linalg.norm(np.diff(p[:,:2],axis=0),axis=1).sum()<minlen: continue
        polys.append(silk(p))
    if feats:
        for f in feats:
            tri,uv=f['t'],f['u']; w=np.c_[1-uv.sum(1),uv]; X=(V[tri]*w[...,None]).sum(1); Nn=(N[tri]*w[...,None]).sum(1); Nn/=np.linalg.norm(Nn,axis=1,keepdims=True)
            X=X+Nn*.002; pv=cam.view(X); s=fa(cam.screen(pv)); vd=np.array([0,0,cam.D])-pv; vd/=np.linalg.norm(vd,axis=1,keepdims=True); F=fa(((Nn@cam.R.T)*vd).sum(1)); a=np.empty(len(X),np.float32)
            L.feat(len(X),P(s),P(F),P(zb),zb.shape[1],zb.shape[0],Fl(q),Fl(.010),Fl(fa_[0]),Fl(fa_[1]),P(a)); a*=f.get('a',inner)
            polys.append(np.c_[s[:,:2],a].astype(float))
    if gear:
        for P_,n1,n2,k in gear:
            v_=cam.view(P_); vd=np.array([0,0,cam.D])-v_; vd/=np.linalg.norm(vd,axis=1,keepdims=True); f1=((n1@cam.R.T)*vd).sum(1); f2=((n2@cam.R.T)*vd).sum(1); m=n1+n2; m=m/np.maximum(1e-6,np.linalg.norm(m,axis=1,keepdims=True)); v2=cam.view(P_+m*.0015); s=fa(cam.screen(v2)); F=fa(np.maximum(f1,f2)); a=np.empty(len(P_),np.float32)
            L.feat(len(P_),P(s),P(F),P(zb),zb.shape[1],zb.shape[0],Fl(q),Fl(.006),Fl(0.0),Fl(.10),P(a)); a*=k*np.where((f1>0)&(f2>0),np.maximum(.62,1-np.minimum(f1,f2)*3),1.)
            polys.append(np.c_[s[:,:2],a].astype(float))
    x,a,id=strips(polys,width)
    if len(x):
        ci=((np.clip(a,0,1)*255).astype(np.uint32)<<24|(ink[0]<<16|ink[1]<<8|ink[2])); pt=[skia.Point(*p) for p in x.tolist()]
        c.drawVertices(skia.Vertices(skia.Vertices.VertexMode.kTriangles_VertexMode,pt,pt,ci.tolist(),id.reshape(-1).tolist()),skia.Paint(AntiAlias=True),skia.BlendMode.kDst)
    if grid:
        f=skia.Font(skia.Typeface('DejaVu Sans'),13); k=cam.s*cam.D/cam.D
        gx=np.arange(-1,1.01,.05); gy=np.arange(0,2.0,.05)
        for v in gx:
            x=W/2+(v-0)*cam.s; m=abs(v/.1-round(v/.1))<1e-6
            c.drawLine(x,0,x,H,skia.Paint(Color=0x50FFCC66 if m else 0x22FFCC66))
            if m: c.drawString(f'{v*100:.0f}',x+2,12,f,skia.Paint(Color=0xFFFFCC66))
        for v in gy:
            y=H/2-(v-cam.c[1])*cam.s; m=abs(v/.1-round(v/.1))<1e-6
            c.drawLine(0,y,W,y,skia.Paint(Color=0x5066CCFF if m else 0x2266CCFF))
            if m: c.drawString(f'{v*100:.0f}',2,y-2,f,skia.Paint(Color=0xFF66CCFF))
    return sf
def save(sf,p): sf.makeImageSnapshot().save(p)
def arr(sf): return sf.makeImageSnapshot().toarray()[...,:3][...,::-1].copy()
