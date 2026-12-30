"""the skin of the resting body without the arms"""
from stage import *
_NA=[None]
def flesh():
    """the body without arms, at rest: points, normals, the bone that carries each"""
    if _NA[0] is None:
        n=vnormals(V,T); k=armw<.35; _NA[0]=(V[k],n[k],WW[k])
    return _NA[0]
def skinat(p,near=.03,rest=True):
    """the point of the resting body next to p, and the direction out of it (averaged over a palm)"""
    P,N_,_=flesh(); d=np.linalg.norm(P-p,axis=1); i=d.argmin(); r=np.linalg.norm(P-P[i],axis=1); w=np.exp(-(r/near)**2)*(r<near*2.2)*((N_@N_[i])>0); n=nrm((N_*w[:,None]).sum(0)); return P[i],n
