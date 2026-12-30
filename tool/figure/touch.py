"""closes a hand on whatever is really there: weights, the own body, a bench. Works on points of the surfaces near the hand, in the frame of the hand (cm)"""
from here import HERE,TMP
import numpy as np
from math import radians as rad, cos, sin, sqrt
import hands as HD
from scipy.optimize import minimize
import ctypes as _ct
_L=_ct.CDLL(HERE+'/c/cdist.so'); _L.segd.restype=_ct.c_double; _L.segd.argtypes=[_ct.c_void_p,_ct.c_long,_ct.c_void_p,_ct.c_void_p]; _L.pntd.restype=_ct.c_double; _L.pntd.argtypes=[_ct.c_void_p,_ct.c_long,_ct.c_void_p]; _L.sgnd.restype=_ct.c_double; _L.sgnd.argtypes=[_ct.c_void_p,_ct.c_long,_ct.c_void_p,_ct.c_void_p]
RNG=np.random.RandomState(3); BARY=RNG.dirichlet((1.,1.,1.),4)
def spread(P,T,box=((-13,11),(-1,26),(-6,18)),step=.55):
    """points about half a centimetre apart on the triangles that come near the hand"""
    A=P[T]; lo,hi=A.min(1),A.max(1); b=np.array(box,float); k=((hi>b[:,0])&(lo<b[:,1])).all(1); A=A[k]
    if not len(A): return np.zeros((0,3)),np.zeros((0,3))
    n=np.cross(A[:,1]-A[:,0],A[:,2]-A[:,0]); L=np.linalg.norm(n,axis=1); k=L>1e-9; A,n,L=A[k],n[k]/L[k,None],L[k]; m=np.sqrt(((A-np.roll(A,1,1))**2).sum(2)).max(1); r=np.clip(np.ceil(m/step).astype(int),1,40); O=[];N_=[]
    for q in np.unique(r):
        i,j=np.meshgrid(np.arange(q+1),np.arange(q+1),indexing='ij'); g=(i+j)<=q; u,v=i[g]/q,j[g]/q; B=np.stack([1-u-v,u,v],1); a=A[r==q]; O.append(np.einsum('kj,njd->nkd',B,a).reshape(-1,3)); N_.append(np.repeat(n[r==q],len(B),0))
    O,N_=np.vstack(O),np.vstack(N_); k=((O>b[:,0])&(O<b[:,1])).all(1); return O[k],N_[k]
def dist(Q,a,b,lo=0.):
    """from the points (x y z and the way out of the surface) to the piece a-b, its first part `lo` left out; negative when it is inside"""
    if not len(Q): return 99.
    a=np.ascontiguousarray(a+(b-a)*lo,dtype=float); b=np.ascontiguousarray(b,dtype=float); return _L.sgnd(Q.ctypes.data,len(Q),a.ctypes.data,b.ctypes.data)
def with_n(P,N_=None):
    """points and normals in one table; no normals: a thin thing without an inside"""
    return np.ascontiguousarray(np.c_[P,np.zeros_like(P) if N_ is None else N_],dtype=float)
def dot_(Q,q): q=np.ascontiguousarray(q,dtype=float); P=np.ascontiguousarray(Q[:,:3]); return sqrt(_L.pntd(P.ctypes.data,len(P),q.ctypes.data))
def fingers(H,Q,side=(4.,0.,0.,-3.),start=((0,0,0),)*4,most=(88.,104.,62.),soft=.10,first=None):
    """bends of the four fingers until they touch the points"""
    out=[]; lat,f,m=np.eye(3)
    for i,k in enumerate(range(2,6)):
        L=[x*100 for x in H.h['L']['L'][k]]; p=HD.cm(H,H.h['L']['P'][k][0]); al=side[i]; d0=f*cos(rad(al))+lat*sin(rad(al)); t=0.; b=[]; mo=most[i] if np.ndim(most[0]) else most; near=np.ascontiguousarray(Q[np.linalg.norm(Q[:,:3]-p,axis=1)<sum(L)+2.5],dtype=float) if len(Q) else Q
        for j in range(3):
            h=HD.FLESH[k][j]-soft; end=lambda x:p+(d0*cos(rad(t+x))+m*sin(rad(t+x)))*L[j]; hit=lambda x:dist(near,p,end(x),.15 if j==0 else 0.)<h; x=float(start[i][j])
            if hit(x):
                while x>(-24 if j==0 else -6) and hit(x): x-=2
            else:
                while x<mo[j] and not hit(x+2.): x+=2.
                if x<mo[j]:
                    for s in(1.,.5):
                        if not hit(x+s): x+=s
            x=min(x,mo[j]); b.append(x); t+=x; p=p+(d0*cos(rad(t))+m*sin(rad(t)))*L[j]
        out+=[float(al),*b]
    return out
def thumb(H,Q,fing,rest=(40,35,10,12,14),pad=1.,reach=None,free=False):
    """the thumb lies with its pad on the points, without going into them or into the fingers; reach: where the pad should be (cm)"""
    caps=HD.capsules(H,list(fing)+list(rest),skip=(1,)); lo,hi=HD.LOW[16:],HD.HIGH[16:]; x0=np.array(rest,float); w0=HD.cm(H,H.h['L']['P'][1][0]); near=np.ascontiguousarray(Q[np.linalg.norm(Q[:,:3]-w0,axis=1)<17],dtype=float) if len(Q) else Q
    def E(x):
        y=np.clip(x,lo,hi); P=HD.cm(H,H.points('L',np.r_[fing,y])[1]); q=P[2]+(P[3]-P[2])*.6; e=.4*((x-y)**2).sum()+.012*((y-x0)**2/np.array([60,60,40,50,60.])).sum()
        if len(near):
            d=[dist(near,P[j],P[j+1],.2 if j==0 else 0.) for j in range(3)]; e+=sum(6*max(0,HD.FLESH[1][j]*.92-d[j])**2 for j in range(3))
            if not free: g=dot_(near,q); e+=pad*min(4.,max(0,g-.84))**2
        if reach is not None: e+=.35*((q-np.asarray(reach,float))**2).sum()
        for a,b,h in caps:
            for j in(1,2): e+=4*max(0,h+HD.FLESH[1][j]*.84-HD.between(P[j],P[j+1],a,b))**2
        return e
    best=None
    for s in (x0,x0+np.array([-20,15,20,10,10.]),x0+np.array([15,-15,-15,5,5.])):
        o=minimize(E,s,method='Nelder-Mead',options=dict(maxiter=1100,xatol=.1,fatol=1e-3)); best=o if best is None or o.fun<best.fun else best
    return np.clip(best.x,lo,hi),float(best.fun)
