"""see.py out cell cols item ... : pictures by the Dart engine, 340 points wide as on the phone. item = slug@u,u[:joint[+joint]:half]  (joint: hdL, hdR, head, ftL ...; half: how many points around it)"""
import sys,os; from here import HERE,TMP
from draw import *; import dview,skia
S=340
def crop(fr,x,y,half,P,ink=(255,255,255),bg=0xFF1C1C1C):
    xy,a,ix=fr; k=P/(2*half); t=ix.reshape(-1,3); c=xy[t]; near=((c[...,0].max(1)>x-half)&(c[...,0].min(1)<x+half)&(c[...,1].max(1)>y-half)&(c[...,1].min(1)<y+half)); t=t[near]; u,inv=np.unique(t,return_inverse=True); sf=skia.Surface(P,P); cv=sf.getCanvas(); cv.clear(bg); cv.scale(k,k); cv.translate(half-x,half-y)
    if len(u): pt=[skia.Point(*p) for p in xy[u].tolist()]; cv.drawVertices(skia.Vertices(skia.Vertices.VertexMode.kTriangles_VertexMode,pt,pt,(a[u].astype(np.uint32)<<24|(ink[0]<<16|ink[1]<<8|ink[2])).tolist(),inv.ravel().tolist()),skia.Paint(AntiAlias=True),skia.BlendMode.kDst)
    return sf.makeImageSnapshot().toarray(colorType=skia.kBGRA_8888_ColorType)[...,:3]
def spot(n,u,j,off=.0):
    """where a joint is on the 340 point picture"""
    d=load(n); k,m=scale(d,S); c=view(d); RR,XX,_,_=key(d,u); p=XX[IX[j]]
    if j[:2]=='hd': p=p+RR[IX[j]]@rig.fingers.h[j[2]]['f']*.07
    if j=='head': p=p+RR[IX[j]]@np.array([0,.06,.03])
    p=c.screen(c.view(p[None]))[0,:2]; return S/2+(p-np.asarray(m))*k
def make(items,P=400,cols=4,assets=None):
    L=[]; tmp=TMP+f'/see{os.getpid()}.bin'
    for it in items:
        q=it.split('@'); b=q[1].split(':'); 
        for u in b[0].split(','): L.append((q[0],float(u),b[1] if len(b)>1 else None,float(b[2]) if len(b)>2 else 26.))
    F=[]
    for i in range(0,len(L),24): F+=dview.frames(S,[f'{n}@{u}' for n,u,_,_ in L[i:i+24]],assets or dview.A,tmp)
    os.remove(tmp); R=[]
    for (n,u,j,h),f in zip(L,F):
        if j is None: q=crop(f,S/2,S/2,S/2,P)
        else: p=np.mean([spot(n,u,x) for x in j.split('+')],0); q=crop(f,p[0],p[1],h,P)
        q=np.ascontiguousarray(q); cv2.putText(q,f'{n[:int(P/7)]} {u:g}'+(f' {j}' if j else ''),(4,13),0,.38,(102,194,255),1,cv2.LINE_AA); q[-1:]=70; q[:,-1:]=70; R.append(q)
    while len(R)%cols: R.append(np.zeros_like(R[0]))
    return np.vstack([np.hstack(R[i:i+cols]) for i in range(0,len(R),cols)])
if __name__=='__main__': cv2.imwrite(sys.argv[1],make(sys.argv[4:],int(sys.argv[2]),int(sys.argv[3])))
