"""a hand on the own body: it lies on the skin as the skin is at that moment, turned so that wrist, forearm and shoulder are at ease and no finger goes in"""
from here import HERE,TMP
import os,pickle
from stage import *
from solve_base import orth
import arms as AR, touch as TC, hands as HD
PALM=AR.PALM
_NV=[None]
def restn():
    if _NV[0] is None: _NV[0]=vnormals(V,T)
    return _NV[0]
_SP={}
def spot(p,of=None,near=.026):
    """the piece of skin next to p on the resting body: which points, how much each counts. of: 'L' or 'R' = the skin of that arm, None = the body without arms"""
    k=(tuple(np.round(p,4)),of,near); r=_SP.get(k)
    if r is None:
        sel=np.where((armw<.35) if of is None else (armw>.6)&((V[:,0]>0) if of=='L' else (V[:,0]<0)))[0]; P,N1=V[sel],restn()[sel]; i=int(np.linalg.norm(P-np.asarray(p,float),axis=1).argmin()); d=np.linalg.norm(P-P[i],axis=1); q=(d<near*1.7)&((N1@N1[i])>.1); w=np.exp(-(d[q]/near)**2); r=_SP[k]=(sel[q],w/w.sum(),P[i],nrm((N1[q]*w[:,None]).sum(0)),sel[i])
    return r
def posed(s,RR,XX):
    """the middle of that piece and the way out of it, now"""
    ix,w,_,_,i0=s; W=WW[ix]; M=np.einsum('vb,bij->vij',W,RR); t=XX-np.einsum('bij,bj->bi',RR,rig.rest); P=np.einsum('vij,vj->vi',M,V[ix])+W@t; n=nrm((np.einsum('vij,vj->vi',M,restn()[ix])*w[:,None]).sum(0)); W0=WW[i0]; p0=np.einsum('b,bij,j->i',W0,RR,V[i0])+W0@t; h=((P-p0)@n*w).sum(); return p0+n*h,n
def armof(sd,RR,XX,r,e,eb,cl):
    sx=1 if sd=='L' else -1; p,n=posed(spot(r['p'],r['of']),RR,XX); f=orth(RR[IX[r['bone']]]@np.array(r['f']),n); m=-n; la=np.cross(f,m)*sx; hw=rig.hold(sd,dict(hb=r['hb'])); H1=np.stack([f,np.cross(la,f)*sx,la],1); H0=np.stack([hw['f'],hw['m'],np.cross(hw['f'],hw['m'])*sx],1); E_=np.array(e,float)*[sx,1,1]
    return dict(g=tuple(p+n*r['lift']),Rh=H1@H0.T,hb=r['hb'],e=tuple(RR[IX['sp5']]@E_ if eb==1 else RR[IX[r['bone']]]@E_ if eb==2 else E_),sw=r['sw'],cl=cl,curl=.25)
_ARM={sd:np.array([x[-1]==sd and (x[:2] in('fa','fb','hd','em','wm') or x[0]=='f' and x[1:3].isdigit()) for x in rig.n]) for sd in 'LR'}; _TB={sd:T[(WW[:,_ARM[sd]].sum(1)<.35)[T].all(1)] for sd in 'LR'}
def surface(sd,P_,W,Rhd,win=((-13,11),(-1,24),(-7,14))):
    """points of the body near a hand, in the frame of the hand (cm)"""
    F_=Rhd@rig.fingers.h[sd]['F']; o,n=TC.spread((P_-W)@F_*100,_TB[sd],box=win,step=.7); return TC.with_n(o,n*np.sign(np.linalg.det(F_)))
PX=np.array([(x,y) for y in np.arange(1.5,9.6,1.0) for x in(-3.2,-1.6,0.,1.6,3.2)])
def deep(Q,at,tl):
    """how far the palm goes in (cm), over its points"""
    if not len(Q): return 0.
    n=nrm(np.array([-np.tan(rad(tl[2])),-np.tan(rad(tl[1])),1.])); z=at[2]-((PX[:,0]-at[0])*n[0]+(PX[:,1]-at[1])*n[1])/n[2]; P=np.c_[PX,z]; from scipy.spatial import cKDTree
    d,i=cKDTree(Q[:,:3]).query(P); s=((P-Q[i,:3])*Q[i,3:]).sum(1); s=np.where(s<-.12*d,-d,d*0.); return float(-np.sort(s)[:6].mean())
_LF=HERE+'/data/bodyhand.pkl'; _LK={}
def place(sl,sd,bone,p,f0,spins,e,eb=1,of=None,hb=PALM,cl=(0,0),sws=range(-72,73,12),side=(1.,0.,0.,-1.),start=(-4,2,2),most=(80.,90.,56.),way=.35,wide=45.,pen=26.,lift0=-.001,us=None):
    """the easiest way to put the palm there. p: a point next to the skin, f0: the way the fingers point there (both on the resting body)"""
    E_=BOOK[sl]; us=us or ((0,.25,.5,.75) if E_.mode=='loop' else (0,.5,1.) if E_.mode=='rep' else (0,)); M=[]; rig.cur=sl; was=rig.lite; rig.lite=True
    try:
        for u in us: q=settle(E_.f(float(u))); q0={k:v for k,v in q.items() if k!='arm'+sd and (of is not None or k[:3]!='arm')}; M.append(rig.pose(settle(q0)))
    finally: rig.lite=was
    key=(sl,sd,bone,tuple(np.round(p,4)),tuple(np.round(f0,3)),tuple(spins),tuple(e),eb,of,repr(hb),cl,repr((list(sws),side,start,most,way,wide,pen,lift0)),tuple(np.round(np.concatenate([XX[[IX[x] for x in('sp5','pelvis','head','tkL','tkR','caL','caR','ftL','ftR')]+([IX['hd'+of],IX['fa'+of]] if of else [])] for _,XX in M]),3).ravel().tolist()))
    if not _LK and os.path.exists(_LF): _LK.update(pickle.load(open(_LF,'rb')))
    if key in _LK: return _LK[key]
    sx=1 if sd=='L' else -1; s0=spot(p,of); Sk=[rig.skin(V,N,WW,RR,XX)[0] for RR,XX in M]; ff=orth(np.asarray(f0,float),s0[3]); f1=np.cross(s0[3],ff); best=None
    for al in spins:
        f=ff*cos(rad(al))+f1*sin(rad(al)); r=dict(bone=bone,p=tuple(float(x) for x in p),of=of,f=f.tolist(),hb=hb,sw=0.,lift=lift0); pn=0.
        for it in range(2):      # first how far the palm has to come off, then what the fingers still go in
            pn=0.; up_=0.
            for (RR,XX),P_ in zip(M,Sk):
                a=armof(sd,RR,XX,r,e,eb,cl); hw=rig.hold(sd,a); W=np.asarray(a['g'])-a['Rh']@(hw['g']-rig.J[IX['hd'+sd]]); Q=surface(sd,P_,W,a['Rh']); up_=max(up_,deep(Q,*hb)-.35); st=start if np.ndim(start[0]) else (start,)*4; fi=TC.fingers(rig.fingers,Q,side,st,most); C=HD.capsules(rig.fingers,list(fi)+[40,35,10,12,14],skip=(1,)); near=Q[np.linalg.norm(Q[:,:3]-[0,12,2],axis=1)<16] if len(Q) else Q; near=np.ascontiguousarray(near); pn+=sum(max(0.,h*.55-TC.dist(near,a_,b_)) for a_,b_,h in C)/len(M) if len(near) else 0.
            if it==0: 
                if up_<=0: break
                r['lift']=lift0+min(.03,up_/100)
        for sw in sws:
            r['sw']=float(sw); c=0.; J=[]
            for RR,XX in M:
                a=armof(sd,RR,XX,r,e,eb,cl); Rc,X5=RR[IX['sp5']],XX[IX['sp5']]; _a,S,E,W,Rcl,u,w,Ru,Rw,Rhd,re=rig.limb(sd,sx,a,Rc,XX[IX['cl'+sd]]); j=AR.joints(Rc,sd,sx,u,w,Ru,Rhd); J.append(j); c+=AR.cost(j)+AR.beside(Rc,X5,E,W,sx)+max(0,re-.98)*400
            c=c/len(M)+(al/wide)**2*way+(sw/60)**2*.2+pn*pen/20
            if best is None or c<best[0]: best=(float(c),dict(r,sw=float(sw)),float(al),float(pn),[tuple(float(x) for x in j[:6]) for j in J])
    _LK[key]=best; old=pickle.load(open(_LF,'rb')) if os.path.exists(_LF) else {}; old[key]=best; pickle.dump(old,open(_LF+str(os.getpid()),'wb')); os.replace(_LF+str(os.getpid()),_LF); return best
