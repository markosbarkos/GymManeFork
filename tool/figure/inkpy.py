from here import HERE,TMP
import ctypes, numpy as np, skia
L=ctypes.CDLL(HERE+'/c/ink.so'); I=ctypes.c_int; Fl=ctypes.c_float
def fa(x): return np.ascontiguousarray(x,np.float32)
def ia(x): return np.ascontiguousarray(x,np.int32)
def P(x): return x.ctypes.data_as(ctypes.c_void_p)
def edges(T):
    e=np.sort(np.stack([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]],1).reshape(-1,2),1); u,inv=np.unique(e,axis=0,return_inverse=True); return inv.reshape(-1,3).astype(np.int32),len(u)
def vnormals(V,T):
    n=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); N=np.zeros_like(V)
    for k in range(3):
        for c in range(3): N[:,c]+=np.bincount(T[:,k],n[:,c],len(V))
    return N/np.maximum(1e-12,np.linalg.norm(N,axis=1,keepdims=True))
class Cam:
    def __init__(s,yaw=0,pitch=8,dist=7.0,center=(0,0.9,0),scale=400,w=700,h=900,roll=0):
        y,p=np.radians(yaw),np.radians(pitch); Ry=np.array([[np.cos(y),0,np.sin(y)],[0,1,0],[-np.sin(y),0,np.cos(y)]]); Rx=np.array([[1,0,0],[0,np.cos(p),-np.sin(p)],[0,np.sin(p),np.cos(p)]])
        s.R=Rx@Ry; s.c=np.array(center,float); s.D=dist; s.s=scale; s.w=w; s.h=h
    def view(s,V): return (V-s.c)@s.R.T
    def screen(s,P):
        k=s.D/(s.D-P[:,2])*s.s; o=getattr(s,'o',(0,0)); return np.c_[s.w/2+P[:,0]*k+o[0], s.h/2-P[:,1]*k+o[1], P[:,2]]
def strips(polys,width,feather=1.0):
    """polys: list of (n,3) x,y,alpha -> vertices positions, alphas, indices"""
    pos=[];al=[];idx=[];b=0
    for p in polys:
        if len(p)<2: continue
        xy=p[:,:2]; d=np.diff(xy,axis=0); l=np.linalg.norm(d,axis=1); keep=np.r_[True,l>1e-4]; p=p[keep]; xy=p[:,:2]
        if len(p)<2: continue
        d=np.diff(xy,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); n=np.c_[-d[:,1],d[:,0]]
        closed=np.allclose(xy[0],xy[-1],atol=1e-3)
        n0=np.r_[n[-1:] if closed else n[:1],n]; n1=np.r_[n,n[:1] if closed else n[-1:]]; m=n0+n1; ml=np.linalg.norm(m,axis=1,keepdims=True); m=m/np.maximum(ml,1e-6); cosh=np.maximum((m*n0).sum(1),.5); m=m/cosh[:,None]
        # round-ish caps: extend ends
        h=width/2; o=[-(h+feather/2),-(h-feather/2),(h-feather/2),(h+feather/2)]; A=[0,1,1,0]
        for off,a in zip(o,A): pos.append(xy+m*off); al.append(p[:,2]*a)
        k=len(p)
        for j in range(3):
            r=np.arange(k-1); q=b+j*k+r; idx.append(np.stack([q,q+1,q+k,q+1,q+k+1,q+k],1))
        b+=4*k
    if not pos: return np.zeros((0,2)),np.zeros(0),np.zeros((0,3),int)
    return np.concatenate(pos),np.concatenate(al),np.concatenate(idx)
def resample(xy,step):
    d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(xy[:,:2],axis=0),axis=1))]
    if d[-1]<1e-6: return xy[:1]
    n=max(2,int(np.ceil(d[-1]/step))+1); t=np.linspace(0,d[-1],n); return np.stack([np.interp(t,d,xy[:,k]) for k in range(xy.shape[1])],1)

def silk(p,near=1.0,far=5.0):
    """evens out a drawn line: merges tiny steps, one light smoothing, then a curve through the points. p: x,y,alpha"""
    n=len(p)
    if n<3: return p
    closed=abs(p[0,0]-p[-1,0])+abs(p[0,1]-p[-1,1])<1e-3
    k=[0]
    for i in range(1,n-1):
        if np.hypot(*(p[i,:2]-p[k[-1],:2]))>=near: k.append(i)
    if len(k)>1 and np.hypot(*(p[n-1,:2]-p[k[-1],:2]))<near: k.pop()
    k.append(n-1); p=p[k]; n=len(p)
    if n<3: return p
    q=p.copy()
    q[1:-1]=.25*p[:-2]+.5*p[1:-1]+.25*p[2:]
    if closed: q[0]=q[-1]=.25*p[-2]+.5*p[0]+.25*p[1]
    p=q; out=[p[0]]
    for i in range(n-1):
        a=p[i-1] if i>0 else (p[-2] if closed else 2*p[0]-p[1]); b,c=p[i],p[i+1]; d=p[i+2] if i+2<n else (p[1] if closed else 2*p[-1]-p[-2])
        l=np.hypot(*(c[:2]-b[:2])); m=min(8,int(np.ceil(l/far)))
        l0=max(1e-6,np.hypot(*(b[:2]-a[:2]))); l2=max(1e-6,np.hypot(*(d[:2]-c[:2]))); l=max(l,1e-6)
        # tangents for uneven spacing
        t1=((b-a)/l0*l+(c-b)/l*l0)/(l0+l)*l; t2=((c-b)/l*l2+(d-c)/l2*l)/(l+l2)*l
        for j in range(1,m):
            u=j/m; u2=u*u; u3=u2*u; r=(2*u3-3*u2+1)*b+(u3-2*u2+u)*t1+(-2*u3+3*u2)*c+(u3-u2)*t2; r[2]=b[2]+(c[2]-b[2])*u; out.append(r)
        out.append(c)
    return np.array(out)
