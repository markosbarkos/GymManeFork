"""inside.py : how deep points really are inside a closed (or nearly closed) surface, with the way out"""
import ctypes as C,numpy as np,os
_L=C.CDLL(os.path.join(os.path.dirname(os.path.abspath(__file__)),'c','inside.so')); _d=np.ctypeslib.ndpointer(np.float64,flags='C'); _i=np.ctypeslib.ndpointer(np.int32,flags='C'); _L.sink.argtypes=[_d,C.c_int,_d,C.c_int,_i,C.c_int,C.c_void_p,_d,_d,_i]; _L.sink.restype=None
_L.gap.argtypes=[_d,C.c_int,_d,_i,C.c_int,C.c_double,_d,_i]; _L.gap.restype=None
def gap(P,V,T,lim=.10):
    """how far points are from the surface (no more than lim)"""
    P=np.ascontiguousarray(P,np.float64).reshape(-1,3); V=np.ascontiguousarray(V,np.float64); T=np.ascontiguousarray(T,np.int32); d=np.full(len(P),lim); k=np.full(len(P),-1,np.int32)
    if len(P) and len(T): _L.gap(P,len(P),V,T,len(T),lim,d,k)
    return d
def sink(P,V,T,tri=False):
    """P points, surface V,T -> depth of each point (0 when outside) and the vector that brings it out"""
    P=np.ascontiguousarray(P,np.float64).reshape(-1,3); V=np.ascontiguousarray(V,np.float64); T=np.ascontiguousarray(T,np.int32); d=np.zeros(len(P)); v=np.zeros((len(P),3)); k=np.full(len(P),-1,np.int32); out=(lambda:(d,v,k)) if tri else (lambda:(d,v))
    if not len(P) or not len(T): return out()
    A=V[T.ravel()]; lo,hi=A.min(0),A.max(0); s=np.ascontiguousarray(~((P>lo)&(P<hi)).all(1),np.uint8)
    if s.all(): return out()
    _L.sink(P,len(P),V,len(V),T,len(T),s.ctypes.data,d,v,k); return out()
if __name__=='__main__':
    import trimesh,time; m=trimesh.creation.icosphere(3,1.); P=np.random.RandomState(0).normal(0,.6,(4000,3)); t=time.time(); d,v=sink(P,np.asarray(m.vertices),np.asarray(m.faces)); r=np.linalg.norm(P,axis=1); print('time',round(time.time()-t,3),'wrong side',int(((d>0)!=(r<.997)).sum()),'depth error',np.abs(d[d>0]-(1-r[d>0])).max())
