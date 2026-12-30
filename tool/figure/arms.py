"""what an arm can do, and how a hand lies on the own body: palm on the skin, turned so that wrist, forearm and shoulder are at ease"""
from here import HERE,TMP
import os,pickle
from stage import *
from solve_base import minrot,orth
from comfort import skinat
D_=np.degrees; at2=np.arctan2; DN=np.array([0,-1.,0]); FW=np.array([0,0,1.])
def joints(Rc,sd,sx,u,w,Ru,Rhd):
    """elbow, forearm turn, wrist bend, wrist side, arm turn (counted from the front, or from the inside when the arm is over the head), arm up"""
    q=rig.arm[sd]; h=rig.fingers.h[sd]; pit=Ru@q['Fu'][:,1]; n=Ru@q['Fu'][:,2]; uc=Rc.T@u; pc=Rc.T@pit; th=D_(np.arccos(np.clip(-uc[1],-1,1))); m,f,la=Rhd@h['m'],Rhd@h['f'],Rhd@h['lat']; pf=nrm(np.cross(n,w)); lw=la-w*(la@w); el=D_(np.arccos(np.clip(u@w,-1,1)))
    if th>125: a=orth(np.array([-sx*1.,0,0]),uc); b=orth(np.array([0,0,-1.]),uc); ro=D_(at2(pc@b,pc@a)); over=1
    else: ref=orth(minrot(DN,uc)@FW,uc); ro=-D_(at2(np.cross(ref,pc)@uc,ref@pc))*sx; over=0
    return el,D_(at2(lw@(n*sx),lw@-pf)),D_(at2(w@m,w@f)),-D_(np.arcsin(np.clip(w@la,-1,1))),ro,th,over
#        easy range   scale | limit
EASY=dict(el=(4,132,14),fo=(-72,82,14),wr=(-40,62,14),ws=(-14,24,7),ro=(-72,92,16),ov=(-45,95,16)); HARD=dict(el=(-1,148),fo=(-90,94),wr=(-78,93),ws=(-24,36),ro=(-98,116),ov=(-72,118))
def out(x,r): return max(0.,r[0]-x,x-r[1])
def cost(j,flat=False):
    el,fo,wr,ws,ro,th,over=j; o=0.; ws_=ws if abs(wr)<75 else ws*max(0.,1-(abs(wr)-75)/12)
    for k,x in(('el',el),('fo',fo),('wr',wr if not flat else min(wr,92)),('ws',ws_),('ov' if over else 'ro',ro)): o+=(out(x,EASY[k])/EASY[k][2])**2+(out(x,HARD[k])/3.5)**2
    return o
def beside(Rc,X5,E,W,sx):
    """elbow and forearm stay out of the trunk"""
    o=0.
    for p,r in((E,.045),((E+W)/2,.035)):
        c=Rc.T@(p-X5); y=c[1]
        if -.50<y<.10: a,b=(.165,.115); d=np.sqrt((c[0]/(a+r))**2+((c[2]-.01)/(b+r))**2); o+=max(0.,1-d)**2*60
    return o
PALM=((0.,7.5,2.10),(0.,-6.4,-4.6))
def frame_(n,al):
    """across and along the hand (left side) for a palm on skin with this outward direction; al: 0 fingers forward, 90 fingers up, -90 down, 180 back (seen from the side of the body)"""
    m=-n; t1=orth(np.array([0,0,1.]) if abs(n[2])<.8 else np.array([1.,0,0]),n); t2=orth(np.array([0,1.,0]) if abs(n[1])<.8 else np.array([0,0,1.]),n); t2=nrm(t2-t1*(t2@t1)); f=cos(rad(al))*t1+sin(rad(al))*t2; la=np.cross(f,m); return la,f
def poses(slug,us=(0,.5,1.)):
    e=BOOK[slug]; rig.cur=slug; r=[]
    for u in us:
        p=settle(e.f(float(u))); RR,XX=rig.pose({k:v for k,v in p.items() if k[:3]!='arm'}); r.append((p,RR,XX))
    return r
def lay(P,sd,bone,p,spins,sws=range(-60,61,12),e=(1,-.3,-.5),sink=.004,cl=(0,0),want=None,eb=None,at=None):
    """p: a point near the skin (left side, resting body). Returns (cost, o, la, fd, spin, swing) in the frame of the bone, left-side numbers, and the joint angles"""
    sx=1 if sd=='L' else -1; mir=np.array([sx,1,1]); q,n=skinat(np.asarray(p,float)); b=bone if bone[-1] not in 'LR' or bone in('head','pelvis') else bone[:-1]+'L'; o=q-n*sink-rig.J[IX[b]]; best=None
    for al in spins:
        la,f=frame_(n,al)
        for sw in sws:
            c=0.; J=[]
            for p_,RR,XX in P:
                bb=b if b[-1] not in 'LR' or b in('head','pelvis') else b[:-1]+sd; R,X=RR[IX[bb]],XX[IX[bb]]; Rc,X5=RR[IX['sp5']],XX[IX['sp5']]; hb=at or PALM; hw=rig.hold(sd,dict(hb=hb)); la_=nrm(R@(la*mir)); fw=nrm(R@(f*mir)); H1=np.stack([fw,np.cross(la_,fw)*sx,la_],1); H0=np.stack([hw['f'],hw['m'],np.cross(hw['f'],hw['m'])*sx],1)
                a=dict(g=X+R@(o*mir),Rh=H1@H0.T,hb=hb,e=(R if eb else np.eye(3))@(np.array(e,float)*mir),sw=float(sw),cl=cl,curl=.25); _a,S,E,W,Rcl,u,w,Ru,Rw,Rhd,re=rig.limb(sd,sx,a,Rc,XX[IX['cl'+sd]]); j=joints(Rc,sd,sx,u,w,Ru,Rhd); J.append(j); c+=cost(j)+beside(Rc,X5,E,W,sx)+max(0,re-.97)*200
            c=c/len(P)+(0 if want is None else ((al-want)/45)**2*.5)+(sw/60)**2*.2
            if best is None or c<best[0]: best=(c,o,la,f,al,sw,J,n)
    return best
_LF=HERE+'/data/lay.pkl'; _LK={}
def laid(slug,sd,bone,p,spins,**k):
    """lay(), remembered in lay.pkl"""
    e=BOOK[slug]; rig.cur=slug; q=settle(e.f(.5)); RR,XX=rig.pose({a:v for a,v in q.items() if a[:3]!='arm'}); key=(slug,sd,bone,tuple(np.round(p,4)),tuple(spins),repr(sorted(k.items())),tuple(np.round(XX[[IX['sp5'],IX['pelvis'],IX['head'],IX['tkL'],IX['caR']]],3).ravel().tolist()))
    if not _LK and os.path.exists(_LF): _LK.update(pickle.load(open(_LF,'rb')))
    if key not in _LK:
        r=lay(poses(slug),sd,bone,p,spins,**k); _LK[key]=(float(r[0]),r[1].tolist(),r[2].tolist(),r[3].tolist(),float(r[4]),float(r[5]),[tuple(float(x) for x in j[:6]) for j in r[6]]); old=pickle.load(open(_LF,'rb')) if os.path.exists(_LF) else {}; old[key]=_LK[key]; pickle.dump(old,open(_LF+str(os.getpid()),'wb')); os.replace(_LF+str(os.getpid()),_LF)
    return _LK[key]
