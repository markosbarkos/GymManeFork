from here import HERE,TMP
import ctypes, numpy as np
L=ctypes.CDLL(HERE+'/c/ras.so'); fp=np.ctypeslib.ndpointer(np.float32,flags='C'); ip=np.ctypeslib.ndpointer(np.int32,flags='C'); I=ctypes.c_int
L.raster.argtypes=[I,fp,I,ip,I,I,fp,ip]; L.shade.argtypes=[I,fp,I,ip,fp,I,I,I,ip,fp]
def raster(P,T,w,h):
    P=np.ascontiguousarray(P,np.float32); T=np.ascontiguousarray(T,np.int32); z=np.empty((h,w),np.float32); i=np.empty((h,w),np.int32)
    L.raster(len(P),P,len(T),T,w,h,z,i); return z,i
def shade(P,T,A,ib):
    P=np.ascontiguousarray(P,np.float32); T=np.ascontiguousarray(T,np.int32); A=np.ascontiguousarray(A.reshape(len(P),-1),np.float32); h,w=ib.shape
    out=np.zeros((h,w,A.shape[1]),np.float32); L.shade(len(P),P,len(T),T,A,A.shape[1],w,h,np.ascontiguousarray(ib,np.int32),out); return out
def tris(F): 
    o=[]
    for f in F:
        for k in range(1,len(f)-1): o.append((f[0],f[k],f[k+1]))
    return np.array(o,np.int32)
def normals(V,T):
    n=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); N=np.zeros_like(V)
    for k in range(3): np.add.at(N,T[:,k],n)
    return N/np.maximum(1e-12,np.linalg.norm(N,axis=1,keepdims=True)), n
def view(yaw,pitch=0):
    y,p=np.radians(yaw),np.radians(pitch); Ry=np.array([[np.cos(y),0,np.sin(y)],[0,1,0],[-np.sin(y),0,np.cos(y)]]); Rx=np.array([[1,0,0],[0,np.cos(p),-np.sin(p)],[0,np.sin(p),np.cos(p)]]); return Rx@Ry
