"""shapes of a hand around things, worked out on the real hand of the figure and kept in grasps.pkl.
Everything in the frame of the hand, centimetres: x toward the little finger, y toward the fingertips, z out of the palm; the wrist is 0."""
import numpy as np, pickle, os, sys
from math import radians as rad, degrees as deg, cos, sin, pi, atan2, asin
import hands as HD
from solve_base import rot, nrm, orth
_M={}
def model():
    """skin of the left hand and what moves it, loaded only when something new has to be worked out"""
    if not _M:
        import io,contextlib
        with contextlib.redirect_stdout(io.StringIO()):
            import build as B; from solve import make_rig
        g=make_rig(B.V); H=g.fingers; ix=g.i; n=B.names; k=[i for i,x in enumerate(n) if x[-1]=='L' and (x[:2] in('hd','fb','wm') or x[0]=='f' and x[1:3].isdigit())]; m=B.WW[:,k].sum(1)>.3; tr=m[B.T].all(1); u,inv=np.unique(B.T[tr],return_inverse=True)
        _M.update(rig=g,H=H,ix=ix,names=n,V=B.V[u],W=B.WW[u],T=inv.reshape(-1,3).astype(np.int32),J=np.array(g.J),rest=np.array(g.rest)); W=_M['W']; f=lambda ks:W[:,[ix[a] for a in ks]].sum(1)
        _M['fing']=f([f'f{k}{j}L' for k in range(2,6) for j in(2,3)])+f([f'f1{j}L' for j in(2,3)]); _M['palm']=f(['hdL','wmL'])
    return _M
def skin(hp):
    """points of the hand (cm) in this shape"""
    M=model(); H,ix=M['H'],M['ix']; h=H.h['L']; n=len(M['names']); R=np.stack([np.eye(3)]*n); X=np.array(M['rest'])
    for k,q in H.turns('L',np.asarray(hp,float)).items():
        prev='hdL'
        for j in(1,2,3): b=ix[f'f{k}{j}L']; p=ix[prev]; X[b]=X[p]+R[p]@(M['J'][b]-M['J'][p]); R[b]=q[j-1]; prev=f'f{k}{j}L'
    P=np.einsum('vb,bij,vj->vi',M['W'],R,M['V'])+M['W']@(X-np.einsum('bij,bj->bi',R,M['rest'])); return (P-h['W'])@h['F']*100
HALF={2:(1.13,1.02,.90),3:(1.12,.95,.85),4:(1.05,.92,.85),5:(.85,.77,.70)}     # half the width of the bones of a finger
def side(b): return np.array([cos(rad(b)),-sin(rad(b)),0.])
def gaps(H,f16):
    """room between neighbouring fingers (cm), over the middle and the end bone"""
    P=H.points('L',np.r_[f16,35,45,30,25,30.]); C={k:HD.cm(H,P[k]) for k in range(2,6)}; o=[]
    for k in(2,3,4):
        g=[]
        for j in(1,2):
            for s in(.35,.85):
                q=C[k][j]+(C[k][j+1]-C[k][j])*s; d=min(HD.seg(C[k+1][i],C[k+1][i+1],q) for i in(0,1,2)); g.append(d-HALF[k][j]-HALF[k+1][j])
        o.append(float(np.mean(g)))
    return o
def onpalm(hp,y,r,ax,soft=.25):
    """how far from the bones the middle of a bar lies when it rests on the palm"""
    M=model(); P=skin(hp); k=(M['fing']<.3)&(P[:,1]>1)&(P[:,2]>.3); Q=P[k]; lo,hi=1.,8.
    for _ in range(24):
        z=(lo+hi)/2; w=Q-np.array([0,y,z]); w=w-np.outer(w@ax,ax); d=np.linalg.norm(w,axis=1).min()
        if d<r-soft: lo=z
        else: hi=z
    return hi
def close(H,c,r,ax,sd=(5.,0.,1.,-3.),most=(88.,104.,54.),shut=True):
    """the four fingers around a bar, next to each other"""
    sd=np.array(sd,float); f=HD.around(H,c,r,ax,tuple(sd),most=most)
    if shut:
        for _ in range(5):
            g=gaps(H,f); a=np.degrees(np.arctan(np.array(g)/7.5)); sd+=np.array([a[0]*.9,0.,0.,0.]); sd[2]-=a[1]*.9; sd[3]-=(a[1]+a[2])*.9; sd=np.clip(sd,(-6.,-3.,-7.,-9.),(9.,3.,6.,6.)); f=HD.around(H,c,r,ax,tuple(sd),most=most)
    return f
def bar(y,r,beta=8.,thumb='lock',most=(88.,104.,54.),dz=0.,z=None):
    """a hand closed around a round bar that crosses the palm y cm from the wrist, turned by beta. thumb: lock (over the fingers), over (next to the index finger, thumbless), hook (under the fingers), along (on the handle)"""
    H=model()['H']; ax=side(beta); f=[5,45,80,45,0,45,80,45,1,45,80,45,-3,45,80,45]; t=[25,50,40,30,30]
    zz=z
    for _ in range(3): z=onpalm(np.array(list(f)+list(t),float),y,r,ax)+dz if zz is None else zz; c=np.array([0,y,z]); f=close(H,c,r,ax,most=most)
    at=lambda x,ph,R:c+ax*x+R*np.array([0,-sin(rad(ph)),cos(rad(ph))]); full=lambda x:np.array(list(f)+list(x))
    if thumb=='lock': t,e=HD.thumb_to(H,f,at(-1.5+.15*r,26,r+2.45),at(-4.3,34,r+2.45),(c,ax,r))
    elif thumb=='hook': t,e=HD.thumb_to(H,[0,20,20,10]*4,at(-1.2,40,r+.95),at(-4.0,46,r+1.0),(c,ax,r))
    elif thumb=='over': P=HD.cm(H,H.points('L',full(t))[2]); q=P[1]*.45+P[2]*.55; t,e=HD.thumb_to(H,f,q+np.array([-2.0,-.6,.2]),None,(c,ax,r),start=(18,22,25,12,10),keep=.03)
    elif thumb=='along': t,e=HD.thumb_to(H,f,at(-6.4,-20,r+.85),None,(c,ax,r),start=(35,30,20,10,10),keep=.03)
    return dict(at=(0.,y,float(z)),tilt=(beta,0.,0.),hp=tuple(float(v) for v in full(t)),miss=float(e),gap=gaps(H,f))
FLOOR=(3.173-.16,-.112,-.080)       # the surface a flat hand lies on: z = a + b y + c x
def flat(sp=1.,az=52.,dy=0.):
    """a hand flat on a surface, fingers straight, more or less spread. The point is 3.4 cm above the surface, over the knuckles"""
    H=model()['H']; a,b,c=FLOOR; hp=[]; n=nrm(np.array([-c,-b,1.]))      # out of the palm, into the surface
    h=lambda p,out=0:(a+b*p[1]+c*p[0]-p[2])*n[2]
    for i,(k,s0,s1) in enumerate(((2,1.5,-9.),(3,0.,-1.),(4,-.5,8.),(5,-1.,17.))):
        al=s0+(s1-s0)*sp; best=None
        for b1 in np.arange(-24,20,.5):
            P=HD.cm(H,H.points('L',np.r_[[0]*4*i,al,b1,0,0,[0]*(12-4*i),40,10,0,0,0])[k]); e=(h(P[2])-.88)**2+(h(P[3])-.62)**2*2+max(0,.80-h(P[1]))**2
            if best is None or e<best[0]: best=(e,b1)
        hp+=[al,best[1],0.,0.]
    from scipy.optimize import minimize
    def E(x):
        y=np.clip(x,HD.LOW[16:],HD.HIGH[16:]); P=HD.cm(H,H.points('L',np.r_[hp,y])[1]); q=P[2]+(P[3]-P[2])*.6; return 3*(h(q)-.80)**2+2*(h(P[2])-.95)**2+((y[0]-az)/14)**2+((y[2]+4)/25)**2+((y[3]-6)/14)**2+((y[4]-2)/12)**2+((x-y)**2).sum()
    o=min((minimize(E,s,method='Nelder-Mead',options=dict(maxiter=3000,xatol=.02,fatol=1e-5)) for s in((az,10,0,5,0),(az,25,-10,5,0))),key=lambda o:o.fun); t=np.clip(o.x,HD.LOW[16:],HD.HIGH[16:])
    y0=10.4+dy; z0=a+b*y0-3.4/n[2]; return dict(at=(0.,y0,float(z0)),tilt=(0.,deg(atan2(b,1)),deg(atan2(c,1))),hp=tuple(float(v) for v in np.r_[hp,t]),miss=float(o.fun),gap=gaps(H,np.array(hp)))
FILE=os.path.join(os.path.dirname(os.path.abspath(__file__)),'data','grasps.pkl'); _K={}
def get(kind,*a,**k):
    """the shape for these numbers, from the file if it was worked out before"""
    key=(kind,tuple(round(float(x),3) if isinstance(x,(int,float,np.floating)) else x for x in a),tuple(sorted((n,tuple(v) if isinstance(v,(list,tuple)) else round(float(v),3) if isinstance(v,(int,float,np.floating)) else v) for n,v in k.items())))
    if not _K and os.path.exists(FILE): _K.update(pickle.load(open(FILE,'rb')))
    if key not in _K:
        r=dict(bar=bar,flat=flat)[kind](*a,**k); _K[key]=r; old=pickle.load(open(FILE,'rb')) if os.path.exists(FILE) else {}; old[key]=r; _K.update(old); tmp=FILE+str(os.getpid()); pickle.dump(old,open(tmp,'wb')); os.replace(tmp,FILE)
    return _K[key]
