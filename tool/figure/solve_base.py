import numpy as np
from math import radians as rad, degrees as deg, cos, sin, pi, acos, asin, atan2, sqrt
# numpy's own cross and norm are made for big tables and slow on single vectors; same sums, thirty times faster
_cross=np.cross if not hasattr(np.cross,'plain') else np.cross.plain; _norm=np.linalg.norm if not hasattr(np.linalg.norm,'plain') else np.linalg.norm.plain; _A=np.ndarray
def cross(a,b,*k,**kw):
    if not k and not kw and (a.ndim if type(a) is _A else 1 if type(a) in(tuple,list) and len(a)==3 and not isinstance(a[0],_A) else 0)==1 and (b.ndim if type(b) is _A else 1 if type(b) in(tuple,list) and len(b)==3 and not isinstance(b[0],_A) else 0)==1:
        x,y,z=a.tolist() if type(a) is _A else a; u,v,w=b.tolist() if type(b) is _A else b; return np.array((y*w-z*v,z*u-x*w,x*v-y*u))
    return _cross(a,b,*k,**kw)
def norm(x,*k,**kw):
    if not k and not kw and type(x) is _A and x.ndim==1 and x.dtype==np.float64: return np.float64(sqrt(x@x))
    return _norm(x,*k,**kw)
cross.plain=_cross; norm.plain=_norm; np.cross=cross; np.linalg.norm=norm
def cols(a,b,c): return np.array((a,b,c)).T
def nrm(v):
    v=np.asarray(v,float)
    if v.ndim==1: return v/max(1e-12,sqrt(v@v))
    return v/max(1e-12,_norm(v))
def orth(v,d): v=np.asarray(v,float); return nrm(v-d*(v@d))
def rot(ax,a):
    c,s=cos(a),sin(a); x,y,z=nrm(ax).tolist(); C=1-c
    return np.array([[c+x*x*C,x*y*C-z*s,x*z*C+y*s],[y*x*C+z*s,c+y*y*C,y*z*C-x*s],[z*x*C-y*s,z*y*C+x*s,c+z*z*C]])
def rx(a): return rot((1,0,0),rad(a))
def ry(a): return rot((0,1,0),rad(a))
def rz(a): return rot((0,0,1),rad(a))
def q_of(R):
    t=np.trace(R)
    if t>0: s=sqrt(t+1)*2; q=[.25*s,(R[2,1]-R[1,2])/s,(R[0,2]-R[2,0])/s,(R[1,0]-R[0,1])/s]
    else:
        i=int(np.argmax(np.diag(R))); j,k=(i+1)%3,(i+2)%3; s=sqrt(max(1e-12,1+R[i,i]-R[j,j]-R[k,k]))*2; q=[0]*4; q[0]=(R[k,j]-R[j,k])/s; q[1+i]=.25*s; q[1+j]=(R[j,i]+R[i,j])/s; q[1+k]=(R[k,i]+R[i,k])/s
    q=np.array(q); return q/np.linalg.norm(q)
def R_of(q):
    w,x,y,z=q; return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def powR(R,f):
    q=q_of(R); 
    if q[0]<0: q=-q
    a=2*acos(min(1,q[0])); v=q[1:]; n=np.linalg.norm(v)
    return np.eye(3) if n<1e-9 else rot(v/n,a*f)
def minrot(a,b):
    a,b=nrm(a),nrm(b); c=a@b; v=np.cross(a,b)
    if c<-.99999: return rot(orth((.3,.5,.8),a),pi)
    n=np.linalg.norm(v); return np.eye(3) if n<1e-9 else rot(v/n,atan2(n,c))
def twist(R,ax):
    """angle of the twist part of R about unit axis ax"""
    q=q_of(R); a=2*atan2(q[1:]@ax,q[0]); return (a+pi)%(2*pi)-pi
def frame(a,b): a=nrm(a); b=orth(b,a); return cols(a,b,np.cross(a,b))
