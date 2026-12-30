"""finds how a hand lies on the own body: the palm on the skin, turned so that wrist, forearm and shoulder are at ease"""
import sys,os; sys.argv_=list(sys.argv); from here import HERE,TMP
from swing import *
from comfort import skinat
PALM=((0.,7.5,2.10),(0.,-6.4,-4.6))
def frame_(n,al):
    """across and along the hand (left side) for a palm on skin with this outward direction; al: 0 fingers forward, 90 fingers up, -90 down, 180 back (seen from the side of the body)"""
    m=-n; t1=orth(np.array([0,0,1.]) if abs(n[2])<.8 else np.array([1.,0,0]),n); t2=orth(np.array([0,1.,0]) if abs(n[1])<.8 else np.array([0,0,1.]),n); t2=nrm(t2-t1*(t2@t1)); f=cos(rad(al))*t1+sin(rad(al))*t2; la=np.cross(f,m); return la,f
def poses(slug,us=(0,.5,1.)):
    e=BOOK[slug]; rig.cur=slug; r=[]
    for u in us:
        p=settle(e.f(float(u))); RR,XX=rig.pose({k:v for k,v in p.items() if k[:3]!='arm'}); r.append((p,RR,XX))
    return r
def lay(P,sd,bone,p,spins,sws=range(-60,61,12),e=(1,-.3,-.5),sink=.004,cl=(0,0),want=None,eb=None):
    """p: a point near the skin (left side, resting body). Returns (cost, o, la, fd, spin, swing) in the frame of the bone, left-side numbers, and the joint angles"""
    sx=1 if sd=='L' else -1; mir=np.array([sx,1,1]); q,n=skinat(np.asarray(p,float)); b=bone if bone[-1] not in 'LR' or bone in('head','pelvis') else bone[:-1]+'L'; o=q-n*sink-rig.J[IX[b]]; best=None
    for al in spins:
        la,f=frame_(n,al)
        for sw in sws:
            c=0.; J=[]
            for p_,RR,XX in P:
                bb=b if b[-1] not in 'LR' or b in('head','pelvis') else b[:-1]+sd; R,X=RR[IX[bb]],XX[IX[bb]]; Rc,X5=RR[IX['sp5']],XX[IX['sp5']]; hb=PALM; hw=rig.hold(sd,dict(hb=hb)); la_=nrm(R@(la*mir)); fw=nrm(R@(f*mir)); H1=np.stack([fw,np.cross(la_,fw)*sx,la_],1); H0=np.stack([hw['f'],hw['m'],np.cross(hw['f'],hw['m'])*sx],1)
                a=dict(g=X+R@(o*mir),Rh=H1@H0.T,hb=hb,e=(R if eb else np.eye(3))@(np.array(e,float)*mir),sw=float(sw),cl=cl,curl=.25); _a,S,E,W,Rcl,u,w,Ru,Rw,Rhd,re=rig.limb(sd,sx,a,Rc,XX[IX['cl'+sd]]); j=joints(Rc,sd,sx,u,w,Ru,Rhd); J.append(j); c+=cost(j)+beside(Rc,X5,E,W,sx)+max(0,re-.97)*200
            c=c/len(P)+(0 if want is None else ((al-want)/45)**2*.5)+(sw/60)**2*.2
            if best is None or c<best[0]: best=(c,o,la,f,al,sw,J,n)
    return best
if __name__=='__main__':
    for s in sys.argv_[1:]:
        s,sd,bone,pt,sp=s.split('@'); r=lay(poses(s),sd,bone,[float(x) for x in pt.split(',')],[float(x) for x in sp.split(',')]); print(s,sd,'cost %.2f'%r[0],'spin',r[4],'swing',r[5],'o',r[1].round(3).tolist(),'la',r[2].round(2).tolist(),'f',r[3].round(2).tolist(),'normal',r[7].round(2).tolist()); [print('   elbow %.0f forearm %.0f wrist %.0f side %.0f turn %.0f up %.0f'%j[:6]) for j in r[6]]
