"""walking, running, hopping and jumping built on measured joint curves (angles, timing, flight time), so nothing moves in a way a body can't"""
from moves_grip import *
from scipy.interpolate import CubicSpline as _CS
# ================================================================ a smooth closed curve through points of one round
def per(t,v):
    t=np.asarray(t,float); v=np.asarray(v,float); return _CS(np.r_[t,t[0]+1.],np.concatenate([v,v[:1]]),bc_type='periodic')
def _herm(x,a,da,b,db): return (2*x**3-3*x*x+1)*a+(x**3-2*x*x+x)*da+(3*x*x-2*x**3)*b+(x**3-x*x)*db
_HJ=lambda sd:rig.r('th'+sd)-rig.r('pelvis')
def hipat(p,sd): pt,rl,yw=p['rp']; return np.asarray(p['pel'],float)+Ry(yw)@Rx(pt)@Rz(-rl)@_HJ(sd)
class Gait:
    """one leg through one stride, 0 = the foot touches the floor. PT: heel up (+) or toes up (-) at moments of the stride. While the foot stands it is locked to the floor that slides back (start z0, V metres per stride). SW: (moment, thigh forward, knee bend) in the air; the joints leave the floor and come back to it at the speed they really have there. body(u) gives the hips"""
    def __init__(s,PT,SW,duty,V,z0,body,x=.075,yaw=5.,incl=0.):
        s.duty,s.x,s.yaw,s.incl,s.V,s.z0,s.body=duty,x,yaw,incl,V,z0,body; L=rig.leg['L']; s.l=(L['l1'],L['l2']); s.pt=per(*PT)
        def foot(pt): A=rig.foot('L',0.,0.,yaw,heel=max(0.,pt),toe=max(0.,-pt))[0]; return A[2],A[1]
        tab=np.arange(-40.,171.,1.); F=np.array([foot(a) for a in tab]); s.dz=lambda p:np.interp(p,tab,F[:,0]); s.ay=lambda p:np.interp(p,tab,F[:,1]); e=2e-3
        a0,a1,b0,b1=[np.array(s.bends(h)[:2]) for h in(duty,duty-e,0.,e)]; h_=[duty]+[q[0] for q in SW]+[1.]; v_=np.array([a0]+[q[1:3] for q in SW]+[b0]); s.sw=_CS(h_,v_,bc_type=((1,(a0-a1)/e),(1,(b1-b0)/e)))
    def hip(s,h): J=hipat(s.body(h%1.),'L'); return np.array([J[2],J[1]])                          # the left leg; the right one is its mirror half a stride later
    def bends(s,h):
        """thigh and knee angles while the foot stands; the third number is how long the leg is against its full length"""
        l1,l2=s.l; p=float(s.pt(h%1)); z=s.z0-s.V*h; a=np.array([z+s.dz(p),s.ay(p)+s.incl*z])-s.hip(h); d=np.hypot(*a); k=np.degrees(np.arccos(np.clip((d*d-l1*l1-l2*l2)/(2*l1*l2),-1,1))); return np.degrees(np.arctan2(a[0],-a[1]))+np.degrees(np.arcsin(np.clip(l2*np.sin(np.radians(k))/d,-1,1))),k,d/(l1+l2)
    def at(s,h):
        """where the flat foot would stand (forward, up) and how it is tipped"""
        h=h%1.; p=float(s.pt(h))
        if h<s.duty: z=s.z0-s.V*h; return z,s.incl*z,p
        l1,l2=s.l; t,k=np.radians(s.sw(h)); z,y=np.array([l1*np.sin(t)+l2*np.sin(t-k),-(l1*np.cos(t)+l2*np.cos(t-k))])+s.hip(h); zf=z-s.dz(p); return zf,y-s.ay(p),p
    def leg(s,u,sd):
        z,y,p=s.at(u+(.5 if sd=='R' else 0.)); return dict(x=s.x,z=z,y=y,yaw=s.yaw,heel=max(0.,p),toe=max(0.,-p),k=(sg(sd)*.04,.12,1.))
    def tell(s,n=21):
        for h in np.linspace(0,1,n):
            z,y,p=s.at(h); t,k,d=s.bends(h) if h<s.duty else (*s.sw(h),0); g=(rig.foot('L',0,0,s.yaw,heel=max(0.,p),toe=max(0.,-p))); print(f'{h:5.2f} thigh {t:6.1f} knee {k:6.1f} pitch {p:6.1f} z {z:6.3f} over floor {(y-s.incl*z)*100:5.1f} cm  leg {d:6.3f}')
def armswing(h,back,front,at,el,out=(9.,9.),ro=(0.,0.),late=0.,curl=.4):
    """an arm that swings from `back` to `front` degrees, all the way back at the moment `at`; el, out, ro: (behind, in front)"""
    w=(1-np.cos(2*np.pi*(h-at)))/2; q=(1-np.cos(2*np.pi*(h-at-late)))/2; return dict(fk=sw(back+(front-back)*w,out[0]+(out[1]-out[0])*w,ro[0]+(ro[1]-ro[0])*w),el=el[0]+(el[1]-el[0])*q,curl=curl)
def hips(y0,a,lo,lean=3.,yaw=5.,drop=3.,side=.016,off=0.):
    """the hips in a stride: lowest at lo, turned with the forward leg, over the standing foot, a little lower on the side of the free leg"""
    return lambda u:dict(pel=(side*np.sin(2*np.pi*(u-.02)),y0-a*np.cos(4*np.pi*(u-lo)),0.),rp=(lean,-drop*np.sin(2*np.pi*(u-.02)),-yaw*np.cos(2*np.pi*(u-off))))
def stride(PT,SW,duty,V,z0,hip,arm,x=.075,fy=5.,incl=0.,twist=12.,head=None,extra=None):
    """a whole body in a stride; the shoulders turn against the hips"""
    B=hips(**hip); g=Gait(PT,SW,duty,V,z0,B,x=x,yaw=fy,incl=incl); off=hip.get('off',0.); lean=hip.get('lean',3.); drop=hip.get('drop',3.); yaw=hip.get('yaw',5.)
    def f(u):
        p=B(u); c=np.cos(2*np.pi*(u-off)); s_=np.sin(2*np.pi*(u-.02)); p.update(sp=(1.,drop*s_,twist*c),hd=(-lean*.6 if head is None else head,0.,-(twist-yaw)*c*.8))
        for sd in 'LR': p['leg'+sd]=g.leg(u,sd); p['arm'+sd]=arm((u+(.5 if sd=='R' else 0.))%1.)
        return p if extra is None else extra(p,u)
    f.gait=g; return f
# measured walking, about 1.4 m/s
WPT=([0,.05,.10,.15,.20,.30,.40,.50,.56,.62,.68,.74,.80,.86,.92,.96],[-19,-7,0,0,0,0,1,8,21,39,55,56,36,10,-10,-17])
WSW=[(.70,-3,51),(.77,13,62),(.85,26.5,45),(.93,30,14)]
walkarm=lambda b=-27.,f=19.,el=(12.,38.),out=(8.,5.),curl=.3:(lambda h:armswing(h,b,f,.04,el,out,(0.,-14.),.03,curl))
renew('outdoor-walk',stride(WPT,WSW,.62,1.42,.36,dict(y0=.992,a=.021,lo=.04),walkarm()))
# measured easy running, about 3 m/s
RPT=([0,.05,.10,.16,.20,.26,.32,.37,.46,.56,.66,.76,.86,.93],[-6,-1,0,1,5,21,41,57,79,88,80,47,16,1])
RSW=[(.46,-19,42),(.56,-4,76),(.66,19,99),(.76,37,92),(.86,37,56)]
runarm=lambda b=-52.,f=8.,el=(96.,112.),out=(10.,4.),at=.88,ro=(0.,-26.),curl=.62:(lambda h:armswing(h,b,f,at,el,out,ro,.0,curl))
renew('outdoor-run',stride(RPT,RSW,.37,1.95,.19,dict(y0=.975,a=.034,lo=.18,lean=7.,yaw=6.,drop=3.5,side=.010,off=-.12),runarm(),x=.055,fy=3.,twist=16.))
# running on the spot with the knees up
HPT=([0,.05,.12,.20,.30,.36,.42,.50,.58,.66,.72,.80,.88,.95],[18,13,8,7,14,25,37,46,38,18,6,2,5,12])
HSW=[(.50,20,56),(.58,56,86),(.66,83,98),(.72,90,97),(.80,75,85),(.89,40,55)]
renew('high-knees',stride(HPT,HSW,.42,.0,.015,dict(y0=1.036,a=.034,lo=.20,lean=3.,yaw=5.,drop=2.,side=.012,off=.70),runarm(-46,26,(84,96),(12,6),.70,(0,-14)),x=.080,fy=4.,twist=15.))
# on the treadmill: the same steps, a bit quieter
renew('walking',stride(WPT,WSW,.62,1.34,.34,dict(y0=.994,a=.019,lo=.04,lean=2.),walkarm(-24.,15.,(12,34)),x=.075))
renew('running',stride(RPT,RSW,.37,1.90,.185,dict(y0=.975,a=.033,lo=.18,lean=5.,yaw=6.,drop=3.5,side=.010,off=-.12),runarm(-50,6),x=.055,fy=3.,twist=16.))
def onslope(f,a):
    """a walk that was made on the level, turned so that it goes up a slope of a degrees"""
    M=Rx(-a)
    def g(u):
        p=settle(f(u)); q=dict(p); x,y,z=p['rp']; q['Rp']=M@(ry(z)@rx(x)@rz(-y)); q['pel']=tuple(M@np.asarray(p['pel'],float))
        for k in 'LR':
            l=p['leg'+k]; sx=sg(k); A,R,Rt=rig.foot(k,sx*l['x'],l['z'],sx*l.get('yaw',0),l.get('heel',0),l.get('toe',0),l.get('y',0)); q['leg'+k]=dict(f=(tuple(M@A),M@R,M@Rt),k=tuple(M@np.asarray(l['k'],float)))
        return q
    return g
UPT=([0,.05,.10,.15,.20,.30,.40,.50,.56,.62,.68,.74,.80,.86,.92,.96],[-10,-3,0,0,0,0,2,11,24,41,56,58,42,16,-5,-10]); USW=[(.70,6,58),(.77,26,72),(.85,43,62),(.93,44,38)]
renew('treadmill-incline-walk',onslope(stride(UPT,USW,.62,1.20,.36,dict(y0=.965,a=.018,lo=.05,lean=16.),walkarm(-24.,20.,(16,46))),9.))
renew('outdoor-hike',onslope(stride(UPT,USW,.63,1.12,.35,dict(y0=.955,a=.018,lo=.05,lean=20.),walkarm(-20.,18.,(22,46)),x=.085),9.))
_KFA=BOOK['kettlebell-farmer-carry'].f
def _bells(p,u): q=settle(_KFA(u)); return {**p,'armL':q['armL'],'armR':q['armR']}
renew('kettlebell-farmer-carry',stride(WPT,[(.70,-2,47),(.77,12,58),(.85,22,45),(.93,23,14)],.64,1.02,.255,dict(y0=.996,a=.012,lo=.04,lean=1.,yaw=3.5,drop=2.5,side=.014),walkarm(),x=.085,twist=4.5,extra=_bells))
# marching: one leg stands long, the other lifts from the hip; on the spot
MPT=([0,.06,.14,.30,.44,.52,.58,.66,.74,.80,.86,.94],[16,6,0,0,0,10,30,34,16,6,2,10]); MSW=[(.62,20,58),(.70,62,90),(.78,88,96),(.86,64,80),(.94,24,36)]
renew('marching',stride(MPT,MSW,.56,.0,.010,dict(y0=1.0125,a=.006,lo=.04,lean=1.,yaw=3.,drop=2.,side=.022,off=.78),lambda h:armswing(h,-26,36,.78,(16,78),(9,6),(0,-10),.0,.5),x=.085,twist=9.))
# heels to the seat: the knee keeps pointing at the floor
BPT=([0,.05,.12,.20,.30,.36,.42,.50,.58,.64,.70,.76,.82,.89,.95],[16,12,7,6,13,24,38,72,108,128,136,124,98,54,26]); BSW=[(.50,-9,62),(.58,-5,100),(.64,-1,120),(.70,2,127),(.76,6,118),(.82,10,96),(.90,12,54)]
renew('butt-kicks',stride(BPT,BSW,.42,.06,.0,dict(y0=1.030,a=.028,lo=.20,lean=5.,yaw=4.,drop=2.5,side=.012,off=.75),runarm(-42,14,(88,102),(11,6),.75,(0,-14)),x=.075,fy=4.,twist=11.))
# ================================================================ hops: the body is thrown and caught, nothing hangs in the air
G_=9.81
def hopy(T,on,flights):
    """height of the hips through one round of T seconds. on: (moment, height) at the bottom of every landing; flights: (leaves the floor, lands, height there, height here). In the air it is a true throw, on the floor the legs give and push without a jerk"""
    kn=[]; 
    for a,b,ya,yb in flights: h=G_*(T*(b-a))**2/8; kn+=[(a,ya,(yb-ya+4*h)/(b-a)),(b,yb,(yb-ya-4*h)/(b-a))]
    kn+=[(u,y,0.) for u,y in on]; kn=sorted(kn); t=np.array([k[0] for k in kn]); y=np.array([k[1] for k in kn]); d=np.array([k[2] for k in kn]); C=CubicHermiteSpline(np.r_[t,1+t[0]],np.r_[y,y[0]],np.r_[d,d[0]])
    def f(u):
        u=(u-t[0])%1.+t[0]
        for a,b,ya,yb in flights:
            for q in(u,u-1,u+1):
                if a<=q<=b: x=(q-a)/(b-a); h=G_*(T*(b-a))**2/8; return ya+(yb-ya)*x+4*h*x*(1-x),4*h*x*(1-x),x
        return float(C(u)),0.,None
    return f
def cyc(*k):
    """a smooth closed curve through (moment, value or values), flat where it turns"""
    t=np.array([a for a,_ in k],float); v=np.array([np.atleast_1d(b) for _,b in k],float); C=PchipInterpolator(np.r_[t-1,t,t+1],np.vstack([v,v,v]),axis=0); return lambda u:(lambda r:r if len(r)>1 else float(r[0]))(C(u%1.))
# ---------------------------------------------------------------- side to side: two quick hops in a second, feet together
def sidehop(T=1.0,c=.12,foot=.215,mid=.160,x=.055):
    Y=hopy(T,[(0,.985),(.5,.985)],[(c,.5-c,1.056,1.056),(.5+c,1-c,1.056,1.056)]); fl=.5-2*c; xt=mid/(1+c/fl); v=2*xt/fl
    hp=cyc((0,11),(c,33),(.25,26),(.5-c,24),(.5,11),(.5+c,33),(.75,26),(1-c,24)); lean=cyc((0,17),(c,9),(.25,10),(.5-c,11),(.5,17),(.5+c,9),(.75,10),(1-c,11)); ar=cyc((0,-20),(.2,2),(.5,-20),(.7,2))
    def f(u):
        y,a,q=Y(u); h=(u+c)%1.; k=1 if h<.5 else -1; h=h%.5-c                     # h: time since the bottom of this landing
        if h<=c: px=k*(mid-v/(2*c)*h*h); fx=k*foot
        else: w=(h-c)/fl; px=k*(xt-2*xt*w); e=w*w*w*(10-15*w+6*w*w); fx=k*foot*(1-2*e)
        t=np.sin(np.pi*(q or 0.)); p=dict(pel=(px,y,-.035-.0025*lean(u)),rp=(lean(u),0,0),sp=(2,-3.5*px/mid,0),hd=(-lean(u)*.6,-1.5*px/mid,0)); 
        for sd,s_ in(('L',1),('R',-1)): p['leg'+sd]=dict(x=s_*fx+x,z=0.,y=a*1.35+.012*t,yaw=4,heel=float(hp(u)),k=(s_*.05,.25,1.)); p['arm'+sd]=dict(fk=sw(ar(u),13),el=86-6*np.cos(4*np.pi*u),curl=.6)
        return p
    return f
renew('side-hops',sidehop())
# ---------------------------------------------------------------- jumping jack: down, out, down, in; arms and legs open together
def jacks(T=1.15,arms=None,wide=.355,close=.058,o=.5):
    a,b=.125,.375; Y=hopy(T,[(0,.985),(.5,.935)],[(a,b,1.066,1.022),(1-b,1-a,1.022,1.066)]); wd=cyc((0,0.),(a,0.),(b,1.),(.5,1.),(1-b,1.),(1-a,0.)); hp=cyc((0,9),(a,34),(.25,30),(b,24),(.5,7),(1-b,30),(.75,30),(1-a,26))
    def f(u):
        y,air,q=Y(u); w=0. if q is None and (u%1<.25 or u%1>.75) else 1. if q is None else (lambda e:e if u%1<.5 else 1-e)(q**3*(10-15*q+6*q*q)); k=(1-np.cos(2*np.pi*u))/2; p=dict(pel=(0,y,-.012-.02*(1-abs(np.sin(2*np.pi*u)))),rp=(3+3*np.cos(4*np.pi*u),0,0),sp=(1,0,0),hd=(-2-2*np.cos(4*np.pi*u),0,0))
        p['leg']=dict(x=close+(wide-close)*w,z=0.,y=air*1.10,yaw=5+12*w,heel=float(hp(u)),k=(.10+.32*w,.12,1.)); p['arm']=arms(u,k); return p
    return f
JARM=lambda u,k:dict(fk=(7+161*k,5,18*k*k),el=9+9*np.sin(np.pi*k),curl=.08)
renew('jumping-jack',jacks(arms=JARM))
# seal jack: the same feet, arms open and close at shoulder height
SARM=lambda u,k:dict(fk=(87,107-109*k,0),el=5+7*np.sin(np.pi*k),lat=(0,-1,0),curl=.06)
renew('seal-jack',jacks(T=1.1,arms=SARM)); cam('seal-jack',-15,8)
# squat jack: small quick hops, the hips stay low
def lowjacks(T=1.2,wide=.345,close=.095,y0=.775,y1=.715,arm=None):
    a,b=.17,.33; Y=hopy(T,[(0,y0),(.5,y1)],[(a,b,y0+.050,y1+.050),(1-b,1-a,y1+.050,y0+.050)]); hp=cyc((0,7),(a,24),(.25,20),(b,16),(.5,5),(1-b,24),(.75,20),(1-a,18))
    def f(u):
        y,air,q=Y(u); u1=u%1.; w=0. if q is None and (u1<.25 or u1>.75) else 1. if q is None else (lambda e:e if u1<.5 else 1-e)(q**3*(10-15*q+6*q*q)); c=np.cos(4*np.pi*u); p=dict(pel=(0,y,-.150-.020*w),rp=(27+3*c,0,0),sp=(4,0,0),hd=(-20-2*c,0,0)); x=close+(wide-close)*w
        p['leg']=dict(x=x,z=0.,y=air*1.6,yaw=8+20*w,heel=float(hp(u)),k=(.12+.55*w,.25,1.)); p['arm']=arm; return p
    return f
from moves_legs2 import CR as _CRB
renew('squat-jack',lowjacks(arm=dict(_CRB['arm']))); _sqa=BOOK['squat-jack']
# rope: one light hop for every turn, elbows by the ribs, knees soft
def ropehop(u,T=.52):
    c=.20; Y=hopy(T,[(.75,1.010)],[(.05,.45,1.050,1.046)]); y,air,q=Y(u); hp=cyc((.05,30),(.25,30),(.45,24),(.75,11)); w=2*np.pi*u; b=max(0.,np.sin(2*np.pi*(u-.5))); p=dict(pel=(0,y,-.012*b),rp=(2+3*b,0,0),sp=(1,0,0),hd=(-1-2*b,0,0),leg=dict(x=.062,z=0,y=air*1.12,yaw=4,heel=float(hp(u)),k=(.06,.15,1.)))
    return up(p,arm=dict(g=(.375+.016*np.cos(w),.985+.018*np.sin(w)+.6*(y-1.03),.115+.018*np.cos(w)),lat=(1,0,-.15),e=(.25,-.6,-1),we=0,curl=.95),w=u)
# springs from the ankles: legs almost straight, short time on the floor
def pogo4(u,T=.5):
    Y=hopy(T,[(0,1.012)],[(.18,.82,1.072,1.066)]); y,air,q=Y(u); hp=cyc((0,9),(.18,38),(.50,32),(.82,30)); b=max(0.,np.cos(2*np.pi*u)); return dict(pel=(0,y,.006),rp=(2+2*b,0,0),sp=(1,0,0),hd=(-1-b,0,0),leg=dict(x=.085,z=0,y=air*1.05,yaw=5,heel=float(hp(u)),k=(.05,.12,1.)),arm=dict(fk=sw(-14+16*(1-b),10),el=78+8*b,curl=.5))
renew('pogo-hops',pogo4); renew('jump-rope',ropehop)
# ---------------------------------------------------------------- skater hop: a wide leap from one leg to the other, the free leg sweeps behind
def skaterhop(T=2.2,c=.160,foot=.50,mid=.415):
    fl=.5-2*c; Y=hopy(T,[(0,.835),(.5,.835)],[(c,.5-c,1.050,1.026),(.5+c,1-c,1.050,1.026)]); xt=mid/(1+c/fl); v=2*xt/fl
    PX=lambda u:(lambda h,k:k*(mid-v/(2*c)*h*h) if abs(h)<=c else k*(xt-2*xt*(h-c)/fl))(((u+c)%.5)-c,1 if (u+c)%1.<.5 else -1)
    hp=cyc((-c,24),(-.07,3),(-.03,0),(.05,0),(.10,11),(c,40),(.25,52),(.5,66),(.75,44),(.80,32))
    # the free leg against the hips: out to its own side, forward, up
    t=[c,.25,.5,.75,1-c]; RX=CubicHermiteSpline(t,[foot-xt,.185,-.275,.185,foot-xt],[v,-3.0,0,3.0,-v]); RZ=CubicHermiteSpline(t,[.02,-.190,-.590,-.190,.02],[-1.1,-2.6,0,2.6,1.1]); RY=CubicHermiteSpline(t,[0,.110,.045,.110,0],[1.2,.4,0,-.4,-1.2])
    def f(u):
        y,a,q=Y(u); k=np.cos(2*np.pi*u); b=(1+np.cos(4*np.pi*u))/2; px=PX(u); pz=-.02-.105*b; p=dict(pel=(px,y,pz),rp=(15+25*b,3.*k,7*k),sp=(3+3*b,-5*k,17*k),hd=(-8-14*b,2*k,-14*k))
        for sd,s_,h in(('L',1,u%1.),('R',-1,(u+.5)%1.)):
            z0=-.02; 
            if h<=c or h>=1-c: l=dict(x=foot,z=0.,y=0.)
            else: l=dict(x=float(RX(h))+s_*px,z=float(RZ(h)),y=max(0.,float(RY(h)))+a)
            w=(1-np.cos(2*np.pi*h))/2; p['leg'+sd]=dict(l,yaw=8-4*w,heel=max(0.,float(hp(h))),k=(s_*(.16-.10*w),.0,1.)); g=np.cos(2*np.pi*h); p['arm'+sd]=dict(fk=sw(4-54*g if g>0 else 4-58*g,16-(-8*g if g>0 else 32*-g)),el=62-16*g*g*np.sign(g)*-1-14*(1 if g<0 else 0)*g*g,curl=.4)
        return p
    return f
renew('skater-hop',skaterhop(),keys=72)
# ---------------------------------------------------------------- jump squat: down with the arms behind, up with a full stretch, softly back down
_JS=crouchd(.62,-.18,36,.17,14,-18,(-48,12)); 
def throwup(T,keys,on,fl):
    base=pflow(*keys); Y=hopy(T,on,[fl])
    def f(u):
        p=base(u%1.); y,a,q=Y(u); p['pel']=(p['pel'][0],y,p['pel'][2])
        for l in('leg','legL','legR'):
            if l in p: p[l]=dict(p[l],y=p[l].get('y',0.)+a)
        return svarms(p)
    return f
renew('jump-squat',throwup(2.1,[(0,_JS),(.10,_JS),(.225,crouchd(.82,-.10,24,.17,14,-12,(10,10),12,leg=dict(heel=4))),(.35,tall(.17,14,1.085,36,(118,15))),(.45,tall(.16,12,1.09,44,(172,25),6)),(.55,tall(.17,14,1.05,22,(92,16),14)),(.68,crouchd(.80,-.11,26,.17,14,-14,(18,12),16,leg=dict(heel=0))),(.86,_JS)],[(0,.62),(.10,.62),(.86,.62)],(.35,.55,1.088,1.045)))
# star jump: arms and legs open into a star at the top and close again before the feet land; tuck jump: knees up to the hips and higher
_T0=up(crouchd(.68,-.155,30,.12,10,-16,(20,8),30),arm=dict(fk=(16,60,0),el=36)); _T0['arm'].pop('sv',0)
def _st(y,heel,x,yaw,arm,**k): return up({a:b for a,b in stand(.12,yaw).items() if a!='arm'},pel=(0,y,.02),leg=dict(x=x,heel=heel,yaw=yaw,k=(.12+.6*(x-.12),.12,1.)),arm=arm,**k)
renew('star-jump',throwup(2.3,[(0,_T0),(.12,_T0),(.24,_st(.90,6,.12,9,dict(fk=(34,26,0),el=22,curl=.12),rp=(12,0,0),hd=(-6,0,0))),(.340,_st(1.085,34,.125,9,dict(fk=(72,12,5),el=12,curl=.1))),(.440,_st(1.06,30,.470,16,dict(fk=(138,3,17),el=4,curl=.05))),(.545,_st(1.05,24,.150,9,dict(fk=(74,12,5),el=12,curl=.1))),(.65,_st(.88,2,.13,9,dict(fk=(34,26,0),el=22,curl=.12),rp=(14,0,0),hd=(-7,0,0))),(.80,_T0)],[(0,.68),(.12,.68),(.80,.68)],(.340,.545,1.088,1.045)),keys=72)
_D0=crouchd(.72,-.145,34,.12,8,-18,(-46,12))
renew('tuck-jump',throwup(2.3,[(0,_D0),(.12,_D0),(.34,tall(.11,6,1.085,34,(108,14),20)),(.396,up(tall(.11,5,1.04,26,(88,16),30),rp=(8,0,0),sp=(10,0,0),hd=(-8,0,0),leg=dict(z=.25,y=.360,k=(.05,.7,1.)))),(.452,up(tall(.115,5,1.00,14,(70,24),44),rp=(10,0,0),sp=(20,0,0),hd=(-12,0,0),leg=dict(z=.330,y=.690,k=(.05,1.,.75)))),(.512,up(tall(.11,5,1.03,18,(74,16),30),rp=(8,0,0),sp=(10,0,0),hd=(-8,0,0),leg=dict(z=.23,y=.330,k=(.05,.7,1.)))),(.565,tall(.12,6,1.05,24,(74,14),20)),(.80,_D0)],[(0,.72),(.12,.72),(.80,.72)],(.34,.565,1.088,1.045)),keys=72)
# jumping lunge: push off with both legs, change them in the air, sink into the next lunge
def lungejump(T=2.3,c=.165,front=.415,back=-.585):
    Y=hopy(T,[(0,.588),(.5,.588)],[(c,.5-c,.915,.895),(.5+c,1-c,.915,.895)]); E5=lambda x:x*x*x*(10-15*x+6*x*x)
    hf=cyc((-c,22),(-.09,0),(.05,0),(c,30),(.25,34),(.5-c,52),(.5,60),(.5+c,66),(.75,36),(1-c-.02,20))      # heel of the foot that stands in front at 0
    def f(u):
        y,a,q=Y(u); p=dict(pel=(0,y,.0),rp=(6-3*np.sin(np.pi*(q or 0.)),0,0),sp=(1,0,0),hd=(-3,0,0)); L_={}
        for sd,h in(('L',u%1.),('R',(u+.5)%1.)):
            if h<=c or h>=1-c: z,w,yy=front,1.,0.
            elif .5-c<=h<=.5+c: z,w,yy=back,0.,0.
            else: x=(h-c)/(.5-2*c) if h<.5 else (h-.5-c)/(.5-2*c); e=E5(x); w=1-e if h<.5 else e; z=back+(front-back)*w; yy=a+(.045 if h<.5 else .095)*np.sin(np.pi*x)**2
            p['leg'+sd]=dict(x=.10,z=z,y=yy,yaw=4,heel=max(0.,float(hf(h))),k=(sg(sd)*.05,-.42+1.0*w,1.)); L_[sd]=h
        for sd in 'LR': h=L_[sd]; p['arm'+sd]=armswing(h,-46,26,.0,(84,98),(11,6),(0,-12),.0,.55)
        return p
    return f
renew('jumping-lunge',lungejump(),keys=72)
# ---------------------------------------------------------------- down to the floor: legs shoot back straight, hips sink, feet jump in under the hips
import moves_smooth as MS_
def _kick(z,y,heel,hy,hz,w,k=None):
    """feet in the air on the way back or in; w: 0 crouched .. 1 long"""
    return up(mix(MS_.CR_,MS_.PL_,w),pel=(0,hy,hz),leg=dict(z=z,y=y,heel=heel,**({} if k is None else dict(k=k))))
def _tallstand(y=1.02): return MS_.TA(y)
SPLOW=up(MS_.PL_,pel=(0,.222,-.022),rp=(77,0,0),sp=(-37,0,0),hd=(-6,0,0),leg=dict(x=.15,heel=69)); SPUP=up(MS_.PL_,pel=(0,.52,-.10),rp=(78,0,0),sp=(0,0,0),leg=dict(x=.15))
_K1=_kick(-.34,.095,36,.615,-.27,.32); _K2=_kick(-.97,.095,58,.600,-.19,.84,(.10,-.8,.25)); _K3=_kick(-.60,.110,48,.640,-.25,.55); _K4=_kick(-.95,.075,60,.625,-.17,.82); _K5=_kick(-.24,.060,30,.590,-.25,.22)
renew('sprawl',pflow((0,_tallstand()),(.05,_tallstand()),(.165,MS_.CR_),(.190,MS_.CR_),(.220,_K1),(.258,_K2),(.305,up(SPUP,pel=(0,.44,-.085),rp=(77,0,0),sp=(-7,0,0))),(.375,SPLOW),(.455,SPLOW),(.530,SPUP),(.568,_K4),(.603,_K3),(.638,_K5),(.668,MS_.CR_),(.690,MS_.CR_),(.90,_tallstand())),96)
bothglide('sprawl',.685,(.90,FA(5,8,10)),(1.05,FA(5,8,10)),1.175,late=1.5); soft('sprawl',.010)
palmsout('sprawl',.020); ML_=__import__('moves_lines'); ML_.planted('sprawl'); __import__('moves_text').lesship('sprawl'); ML_.planted('sprawl')
_JT=MS_.TA
def _family(sl,*a): palmsout(sl,.020); ML_.planted(sl); __import__('moves_text').lesship(sl); ML_.planted(sl)
_Bk=[(0,_JT()),(.03,_JT()),(.135,MS_.CR_),(.158,MS_.CR_),(.182,_K1),(.210,_K2),(.246,MS_.PL_),(.345,MS_.PLd),(.440,MS_.PL_),(.466,_K4),(.491,_K3),(.515,_K5),(.538,MS_.CR_),(.558,MS_.CR_)]
def _burpee(T,u1,u2):
    keys=_Bk+[(u1,_JT(1.085,34)),((u1+u2)/2,_JT(1.09,44)),(u2,_JT(1.05,24)),(.86,MS_.LAND),(.96,_JT())]; return throwup(T,keys,[(t,p['pel'][1]) for t,p in _Bk]+[(.86,.80),(.96,1.02)],(u1,u2,1.088,1.045))
renew('burpee',_burpee(4.6,.665,.757),keys=96)
bothglide('burpee',.55,(.665,FA(106,12)),(.711,FA(174,25,6)),(.757,FA(100,15)),(.86,FA(24,12,20)),(.97,FA(5,8,10)),(1.03,FA(5,8,10)),1.135,late=1.5); soft('burpee',.010); _family('burpee')
renew('half-burpee',pflow((0,_JT()),(.06,_JT()),(.22,MS_.CR_),(.255,MS_.CR_),(.290,_K1),(.330,_K2),(.380,MS_.PL_),(.50,MS_.PL_),(.540,_K4),(.578,_K3),(.612,_K5),(.645,MS_.CR_),(.68,MS_.CR_),(.86,_JT())),96)
bothglide('half-burpee',.675,(.86,FA(5,8,10)),(1.06,FA(5,8,10)),1.22,late=1.5); soft('half-burpee',.010); _family('half-burpee')
renew('squat-thrust',pflow((0,MS_.CR_),(.10,MS_.CR_),(.160,_K1),(.225,_K2),(.310,MS_.PL_),(.54,MS_.PL_),(.605,_K4),(.670,_K3),(.730,_K5),(.785,MS_.CR_)),96); soft('squat-thrust',.010); _family('squat-thrust')
# ================================================================ planks that turn or bring a knee out: seen from the front, a little from above, so that both sides show
def chestat(p,p0,o=(0,0,0)):
    """the hips go where they must so that the chest is where it was in p0 (moved by o)"""
    f=lambda q:rig.pose(settle(bare(q)))[1][IX['sp5']]; return {**p,'pel':tuple(np.asarray(p['pel'],float)+f(p0)-f(p)+np.asarray(o,float))}
_PLK=fin(BOOK['plank'].f(0.))
def hipdips(u,a=46.,down=31.):
    """the hips roll to one side until they nearly touch the floor, the shoulders stay"""
    k=np.sin(2*np.pi*u); w=k*k; p=dict(_PLK); r=p['rp'][0]; p['Rp']=Rx(r-down*w)@Ry(a*k); p['sp']=(p['sp'][0]+down*w,2*k,-(a-3)*k); p['hd']=(p['hd'][0],0,-5*k); return chestat(p,_PLK,(.022*k,0,0))
renew('plank-hip-dips',hipdips,keys=48)
# ================================================================ what lies on the floor lies on the floor: not in it, not over it
def _part(n):
    k=n[:2]; s=n[-1] if n[-1] in 'LR' else ''
    if n[0]=='f' and n[1:3].isdigit() or k=='hd': return 'hand'+s
    return {'fa':'forearm','fb':'forearm','em':'forearm','wm':'forearm','ua':'upperarm','th':'thigh','tk':'thigh','hm':'thigh','ca':'shin','cb':'shin','km':'knee','ft':'shoe','to':'shoe','sh':'shoulder','cl':'shoulder','sm':'shoulder','he':'head','nk':'neck'}.get(k,'trunk')+s if n!='pelvis' else 'hips'
_PN=np.array([_part(rig.n[i]) for i in WW.argmax(1)]); PIX={g:np.where(_PN==g)[0] for g in sorted(set(_PN))}
def pix(names): return np.concatenate([PIX[g] for w in names.split() for g in((w,) if w in PIX else (w+'L',w+'R'))])
def lowest(RR,XX,ix):
    W=WW[ix]; return float((np.einsum('vb,bj,vj->v',W,RR[:,1],V[ix])+W@(XX[:,1]-np.einsum('bj,bj->b',RR[:,1],rig.rest))).min())
LYING='trunk hips shoulder neck head thigh knee shin upperarm'
def _table(e,fn,n=None):
    """fn at even moments of the movement, joined by a smooth curve"""
    if e.mode=='hold': v=np.asarray(fn(0.),float); return lambda u:v
    loop=e.mode=='loop'; n=n or (48 if loop else 25); us=np.arange(n)/n if loop else np.linspace(0,1,n); v=np.array([fn(float(u)) for u in us],float)
    C=_CS(np.r_[us,1.],np.concatenate([v,v[:1]]),bc_type='periodic') if loop else _CS(us,v,bc_type='clamped'); return lambda u:C(u%1.) if loop else C(min(1.,max(0.,u)))
def rest(slugs,parts=LYING,deep=.005,free=False,carryarms=False):
    """moves the body straight up or down so that these parts just press on the floor; hands and feet that stand somewhere stay there. free: only up, never down"""
    ix=pix(parts)
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def mv(p,d):
            p=dict(p); p['pel']=tuple(np.asarray(p['pel'],float)+[0,d,0])
            if carryarms:
                for k in('armL','armR'):
                    a=p.get(k,{}); p[k]={**a,**{x:tuple(np.asarray(a[x],float)+[0,d,0]) for x in('g','w') if x in a}}
            return p
        def fn(u,f=f,sl=sl):
            rig.cur=sl; p=fin(f(u)); d=0.
            for _ in range(2): _,RR,XX=look(mv(p,d)); y=-deep-lowest(RR,XX,ix); d+=y
            return max(d,0.) if free else d
        def g(u,f=f,e=e,fn=fn,memo=memo):
            if 't' not in memo: memo['t']=_table(e,fn)
            return mv(fin(f(u)),float(memo['t'](u)))
        e.f=g
def kneel(slugs,who='LR',zk=None,yk=None,under=None):
    """knees on the floor where they are at the start, thighs long, shins flat with the top of the feet down"""
    l1,l2=rig.leg['L']['l1'],rig.leg['L']['l2']; kix={k:np.concatenate([PIX['knee'+k],PIX['shin'+k]]) for k in 'LR'}
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def g(u,f=f,sl=sl,memo=memo):
            rig.cur=sl; p=fin(f(u)); _,RR,XX=look(p); H=np.mean([XX[IX['th'+k]] for k in who],0); Y=.0575 if yk is None else yk
            if 'z' not in memo: _,_,X0=look(fin(f(0.))); memo['z']=zk if zk is not None else float(np.mean([X0[IX[('ca' if under is None else 'th')+k]][2] for k in who])) if under is None or under==0. else float(np.mean([look(fin(f(under)))[2][IX['th'+k]][2] for k in who]))
            K=np.array([H[0],Y,memo['z']]); d=(H-K)*[0,1,1]; v=K+d*(l1*np.cos(np.radians(1.5))/np.linalg.norm(d))-H; p['pel']=tuple(np.asarray(p['pel'],float)+v*[0,1,1])
            for k in who:
                hx=XX[IX['th'+k]][0]; kx=XX[IX['ca'+k]][0]; Kk=np.array([kx,Y,memo['z']]); ya=.0885; A=Kk+np.array([0,ya-Y,-np.sqrt(l2*l2-(ya-Y)**2)]); R=Rx(142.); h=np.array([hx,*(H+v)[1:]]); p['leg'+k]=dict(f=(tuple(A),R,R),k=tuple(Kk-(h+A)/2))
            return p
        e.f=g
_HB=np.array([rig.n[i] for i in WW.argmax(1)]); _AIX={sd:(np.concatenate([PIX['upperarm'+sd],PIX['forearm'+sd]]),np.where(_HB=='hd'+sd)[0]) for sd in 'LR'}      # the palm; the fingers find the floor by themselves
def _pts(RR,XX,ix): W=WW[ix]; return np.einsum('vb,bij,vj->vi',W,RR,V[ix])+W@(XX-np.einsum('bij,bj->bi',RR,rig.rest))
def _armlow(RR,XX,k,soft=.008):
    """how low the elbow is, and how low the hand with the end of the forearm is; the muscle in between may press flat by a few millimetres"""
    A=_pts(RR,XX,_AIX[k][0]); H=_pts(RR,XX,_AIX[k][1]); E,W=XX[IX['fa'+k]],XX[IX['hd'+k]]; d=W-E; t=(A-E)@d/(d@d); y=A[:,1]; lo=lambda m,g=0.:float(y[m].min())+g if m.any() else 9.
    return min(lo(t<.10),lo(t<.5,soft)),min(float(H[:,1].min()),lo(t>.88,.004),lo(t>=.5,soft))
def armfloor(slugs,who='LR',gap=.001,w=.004,n=2):
    """elbow, forearm and hand never go into the floor: each is lifted by just as much as it needs"""
    soft_=lambda x:(x+np.sqrt(x*x+w*w))/2; SW_=__import__('stage').SWING; kept={sl:SW_.pop(sl) for sl in slugs.split() if sl in SW_}; swat_=__import__('stage').swat
    def f(p,s,sl=None):
        if sl in kept:      # the way the elbow points, as it was found before, is part of the pose from here on
            p=dict(p); lp=BOOK[sl].mode=='loop'
            for sd,y in kept[sl].items(): a=p.get('arm'+sd,{}); p['arm'+sd]=dict(a,sw=a.get('sw',0.)+swat_(y,s,lp))
        for _ in range(n):
            _,RR,XX=look(p); q=dict(p)
            for sd in who:
                S,E,W=XX[IX['ua'+sd]],XX[IX['fa'+sd]],XX[IX['hd'+sd]]; yE,yW=_armlow(RR,XX,sd); nE,nW=soft_(gap-yE),soft_(gap-yW)
                if max(nE,nW)<2.5e-4: continue
                l=rig.arm[sd]; up_=(W-E)[1]/l['l2']; k_e=ease_(min(1.,max(0.,(-up_-.45)/.35)))      # a steep forearm: the wrist goes up and the elbow bends more; a lying one turns about the elbow
                E2=S+l['l1']*nrm(E+[0,nE,0]-S); W2=(E2+l['l2']*nrm(W+[0,nW,0]-E2))*(1-k_e)+(W+[0,nW,0])*k_e; a=p.get('arm'+sd,{}); q['arm'+sd]={k_:v for k_,v in a.items() if k_ in('curl','thumb','cl','auto')}|dict(w=tuple(W2),Rh=RR[IX['hd'+sd]],e=tuple(nrm((E2-(S+W2)/2)*(1-k_e)+(E-(S+W)/2)*k_e+1e-6)))
            p=q
        return p
    for sl in slugs.split(): post(sl,lambda p,s,sl=sl:f(p,s,sl))

kneel('donkey-kick banded-donkey-kick fire-hydrant banded-fire-hydrant',who='R')
kneel('thread-the-needle wrist-prep')
def _down(p,s): p=dict(p); p['pel']=tuple(np.asarray(p['pel'],float)-[0,.0145,0]); return {**p,**{k:dict(p[k],kn=p[k]['kn']+1.8) for k in('legL','legR') if 'kn' in p[k]}}
post('bird-dog',_down)
SUPINE='dead-bug banded-dead-bug bicycle-crunch crunch vertical-leg-crunch cross-body-crunch weighted-crunch curl-up flutter-kick scissor-kicks lying-leg-raise lying-knee-raise lying-knee-rolls windshield-wipers heel-slides heel-tap hollow-body-hold hollow-rock reverse-crunch sit-up v-up alternating-toe-touch knee-to-chest-stretch figure-four-stretch towel-hamstring-curl tabletop-toe-taps pelvic-tilt neutral-grip-floor-press'
rest(SUPINE)
rest('russian-twist kettlebell-russian-twist weighted-russian-twist hip-switch butterfly-stretch hamstring-stretch seated-forward-fold-stretch banded-row cable-internal-rotation boat-hold banded-lat-pulldown')
rest('glute-bridge banded-glute-bridge barbell-glute-bridge dumbbell-glute-bridge frog-pump banded-frog-pump glute-bridge-hold glute-bridge-march single-leg-glute-bridge long-lever-bridge lying-hamstring-walkout elevated-glute-bridge stability-ball-hamstring-curl ring-hamstring-curl')
_stq=__import__('stage'); _stq.SWING.pop('prone-hip-extension',None)
rest('swimmers reverse-snow-angel superman-hold superman prone-i-raise prone-t-raise prone-w-raise prone-y-raise prone-hip-extension')
rest('open-book-stretch',parts='trunk hips thigh knee shin shoulderL')
armfloor('curl-up glute-bridge banded-glute-bridge frog-pump banded-frog-pump glute-bridge-hold glute-bridge-march single-leg-glute-bridge long-lever-bridge lying-hamstring-walkout elevated-glute-bridge stability-ball-hamstring-curl ring-hamstring-curl lying-knee-raise pelvic-tilt prone-i-raise superman thread-the-needle heel-tap bird-dog')
def turnabout_(p,XX,P0,ax,a):
    """the whole body turns about the line through P0 along ax"""
    p=dict(p); R=p.get('Rp')
    if R is None: x,y,z=p.get('rp',(0,0,0)); R=ry(z)@rx(x)@rz(-y)
    M=rot(np.asarray(ax,float),a); p['Rp']=M@np.asarray(R); p['pel']=tuple(np.asarray(P0,float)+M@(np.asarray(p['pel'],float)-P0)); return p
def chestup(slugs,who='LR',piv='ft',ax=(1,0,0),gap=.0,w=.006,free=False):
    """a forearm that carries the body lies on the floor: the body turns about its feet (or knees) until the elbow is up there. free: only when the elbow would go into the floor"""
    soft_=lambda x:(x+np.sqrt(x*x+w*w))/2
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def fn(u,f=f,sl=sl):
            rig.cur=sl; p=fin(f(u)); a=0.
            for i_ in range(5):
                _,_,X0=look(p); P0=np.mean([X0[IX[piv+k]] for k in(who if ax[2] else 'LR')],0); q=turnabout_(p,X0,P0,ax,a); _,RR,XX=look(q); need=max(gap-float(_elb(RR,XX,k)) for k in who); need=(soft_(need) if i_==0 else need if a!=0. and need>0 else 0.) if free else need; S=np.mean([XX[IX['ua'+k]] for k in who],0); lever=(-(S[2]-P0[2]) if ax[0] else S[0]-P0[0]); a+=need/lever
            return a
        def g(u,f=f,e=e,fn=fn,memo=memo,sl=sl):
            if 't' not in memo: memo['t']=_table(e,fn)
            p=fin(f(u)); a=float(memo['t'](u)); _,_,X0=look(p); P0=np.mean([X0[IX[piv+k]] for k in(who if ax[2] else 'LR')],0); return turnabout_(p,X0,P0,ax,a)
        e.f=g
def _elb(RR,XX,k):
    """lowest point of the elbow half of the forearm"""
    return _armlow(RR,XX,k)[0]
def feetat(slugs,y=0.,who='LR',per=None):
    """legs given by angles: the thigh turns until the shoe is at this height"""
    def f(p,s):
        p=dict(p)
        for k in who:
            l=p['leg'+k]; a,b=-14.,14.
            def low_(d): q=dict(p); q['leg'+k]=dict(l,fk=(l['fk'][0]+d,*l['fk'][1:])); _,RR,XX=look(q); return lowest(RR,XX,PIX['shoe'+k])-(y if per is None else per(s,k))
            fa,fb=low_(a),low_(b)
            for _ in range(7):
                m=a-(a-b)*fa/(fa-fb) if abs(fa-fb)>1e-9 else (a+b)/2; m=min(max(m,min(a,b)),max(a,b)); fm=low_(m)
                if abs(fm)<2e-4: break
                if fa*fm<=0: b,fb=m,fm
                else: a,fa=m,fm
            p['leg'+k]=dict(l,fk=(l['fk'][0]+m,*l['fk'][1:]))
        return p
    post(slugs,f)
feetat('weighted-russian-twist kettlebell-russian-twist',.0); feetat('russian-twist',.085)
# ---------------------------------------------------------------- march on the bridge: made new on the bridge that lies right
_gbh=fin(BOOK['glute-bridge-hold'].f(0.)); renew('glute-bridge-march',lambda u:dict(_gbh)); _LFT=dict(fk=(88,3,0),kn=92,an=0); glide('glute-bridge-march','legL',0,(.25,_LFT),.5,soft=True); glide('glute-bridge-march','legR',.5,(.75,_LFT),1.,soft=True)
# ---------------------------------------------------------------- toe taps: the knee keeps its right angle, the thigh comes down from the hip until the toes touch
_TT=fin(BOOK['tabletop-toe-taps'].f(0.))
def _tapangle():
    a,b=30.,70.
    for _ in range(20):
        m=(a+b)/2; _,RR,XX=look({**_TT,'legL':dict(fk=(m,3,0),kn=105,an=-49)}); y=lowest(RR,XX,PIX['shoeL'])
        if y>-.001: b=m
        else: a=m
    return m
_TA_=_tapangle()
def toetap(u):
    k=np.sin(2*np.pi*u); p=dict(_TT)
    for sd,v in(('L',ease_(max(0,k))),('R',ease_(max(0,-k)))): p['leg'+sd]=dict(fk=(90-(90-_TA_)*v,3,0),kn=90+15*v,an=-8-41*v)
    return p
renew('tabletop-toe-taps',toetap)
# ---------------------------------------------------------------- forearm planks
chestup('plank-arm-reach'); armfloor('plank-hip-dips'); chestup('body-saw dolphin-push-up'); chestup('bodyweight-tricep-extension plank-to-push-up',free=True)
chestup('side-plank side-plank-hip-dip side-plank-leg-lift side-plank-rotation copenhagen-plank',who='L',ax=(0,0,1)); chestup('knee-side-plank',who='L',piv='ca',ax=(0,0,1))
# ---------------------------------------------------------------- cobra: from the forearms up to nearly long arms; hips, thighs and feet stay on the floor
def cobra2(s,z0=.785):
    e=ease_(s)*.5+s*.5; rp=89-10*e; sp=39+10.5*e; p=dict(pel=(0,.115,-.04),rp=(rp,0,0),sp=(-sp,0,0),hd=(-6-12*e,0,0),spw=(.26,.50,.72,.88,1.),leg=dict(fk=(rp-90,3,0),kn=1.5,an=-60)); return up(p,arm=palm(.200,z0,3,e=(.22,-1,-.60)))
renew('cobra-stretch',cobra2); rest('cobra-stretch','trunk hips thigh knee shin'); armfloor('cobra-stretch')
# ---------------------------------------------------------------- knee to elbow in a plank: the knee swings out to the side, not down through the floor
def _dirs(a,m,b,v): w=(1-v)**2*nrm(a)+2*v*(1-v)*nrm(m)+v*v*nrm(b); return nrm(w)
def kneeout(p,sd,v,l,thigh=(.80,-.34,.50),shin=(-.12,.10,-1.),toe=(.16,-.62,-.77),bend=9.,open_=14.):
    sx=sg(sd); p={**p,'leg'+sd:dict(l,k=(sx*.05,-1,.1))}
    if v<1e-6: return p
    C0=rig.pose(settle(bare(p)))[1][IX['sp5']]; p=openhip(p,sx,open_*v); q=p.get('sp',(0,0,0)); p={**p,'sp':(q[0],q[1]+sx*bend*v,q[2])}; p['pel']=tuple(np.asarray(p['pel'],float)+C0-rig.pose(settle(bare(p)))[1][IX['sp5']])
    _,RR,XX=look(p); g=rig.leg[sd]; H,K0,A0=XX[IX['th'+sd]],XX[IX['ca'+sd]],XX[IX['ft'+sd]]; m_=np.array([sx,1,1]); th=_dirs(K0-H,(sx*1.,.02,-.42),np.array(thigh)*m_,v); sh=_dirs(A0-K0,(-sx*.10,.42,-1.),np.array(shin)*m_,min(1.,v*1.3)*(2-min(1.,v*1.3))); K=H+g['l1']*th; A=K+g['l2']*sh
    s1=nrm(np.array(shin)*m_); t1=nrm(np.array(toe)*m_); u1=nrm(-s1-(-s1@t1)*t1); t0=g['toe']; F0=np.stack([t0,(0,1,0),np.cross(t0,(0,1,0))],1); F1=np.stack([t1,u1,np.cross(t1,u1)],1); Rn=F1@F0.T; Rf,Rt=RR[IX['ft'+sd]],RR[IX['to'+sd]]
    return {**p,'leg'+sd:dict(f=(tuple(A),powR(Rn@Rf.T,float(v))@Rf,powR(Rn@Rt.T,float(v))@Rt),k=tuple(K-(H+A)/2))}
def spider3(u):
    k=np.sin(2*np.pi*u); p=dict(_PLK); a,b=ease_(max(0,k)),ease_(max(0,-k)); l=dict(p['legL']); r=dict(p['legR']); c=dict(thigh=(.66,-.40,.68),bend=14.,open_=17.); return kneeout(p,'L',a,l,**c) if a>b else kneeout(p,'R',b,r,**c)
renew('spiderman-plank',spider3,keys=72)
# ---------------------------------------------------------------- side lunge: a wide step, hips back over the bent leg, toes a little out so the knee can follow them, the other leg long
def latlunge(s,x=.94):
    a=dict(pel=(0,1.010,.010),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.085,z=0,y=0.,yaw=8,heel=0.,k=(.10,.35,1)),legR=dict(x=.085,z=0,y=0.,yaw=6,heel=0.,k=(-.08,.35,1))); b=dict(pel=(x*.72,.592,-.205),rp=(31,-3,4),sp=(6,3,-2),hd=(-26,0,-2),legL=dict(x=x,z=.03,y=0.,yaw=24,heel=0.,k=(.62,.25,1)),legR=dict(x=.085,z=0,y=0.,yaw=6,heel=0.,k=(-.08,.35,1)))
    st=ease_(min(1.,s/.46)); d=ease_(min(1.,max(0.,(s-.16)/.84))); p=mix(a,b,d); l=dict(p['legL']); l['x']=.085+(x-.085)*st; l['z']=.03*st; l['yaw']=8+16*st; w=min(1.,s/.46); l['y']=.085*np.sin(np.pi*w)**1.3; l['heel']=14*np.sin(np.pi*min(1.,w*1.0))**2*(1-w); p['legL']=l; px=p['pel'][0]; p['pel']=(px+(x*.72)*(.10*np.sin(np.pi*min(1.,s/.7))),p['pel'][1],p['pel'][2]); return p
from moves_hold import fistinpalm
from moves_legs2 import CR as _CRA
renew('lateral-lunge',lambda s:up(latlunge(s),**_CRA)); fistinpalm('lateral-lunge')
cam('spiderman-plank',-14,34); cam('lateral-lunge',-16,9)
cam('plank-jack',-150,22); cam('plank-hip-dips',-128,18)

# ================================================================ lying on the side, as in the drawings the app came with: the head in the hand of the lower arm, its elbow on the floor
_SIDE=np.stack([np.cross((1.,0,0),(0,0,1.)),(1.,0,0),(0,0,1.)],1)
def sideshoe(p,sd,low,far=36.):
    """the leg moves in or out until the lowest point of the shoe is at this height"""
    l=dict(p['leg'+sd])
    def g(d): _,RR,XX=look({**p,'leg'+sd:dict(l,fk=(l['fk'][0],l['fk'][1]+d,l['fk'][2]))}); return lowest(RR,XX,PIX['shoe'+sd])-low
    D=np.linspace(-far,far,13); G=np.array([g(d) for d in D]); k=[i for i in range(12) if G[i]*G[i+1]<=0]
    if not k: return float(D[np.abs(G).argmin()])
    i=min(k,key=lambda i:abs(D[i]+D[i+1])); a,b,fa,fb=D[i],D[i+1],G[i],G[i+1]
    for _ in range(9):
        m=min(max(a-(b-a)*fa/(fb-fa),a+.05*(b-a)),b-.05*(b-a)); fm=g(m)
        if abs(fm)<2e-4: break
        if fa*fm<=0: b,fb=m,fm
        else: a,fa=m,fm
    return float(m)
def sidelie_(legs,bend=15.9,neck=-5.,parts='hips thigh trunk shin'):
    """the body lies still: its height is found once, at the start"""
    memo={}
    def f(s):
        p=dict(Rp=_SIDE,sp=(0,-bend,0),hd=(0,neck,0),pel=(0,.172,0))
        for _ in range(2 if 'y' not in memo else 0): q={**p,**legs(0.,p)}; _,RR,XX=look(q); memo['q']=p['pel'][1]-.005-lowest(RR,XX,pix(parts)); p['pel']=(0,memo['q'],0)
        memo.setdefault('y',p['pel'][1]); p['pel']=(0,memo['y'],0); p.update(legs(s,p)); return p
    return f
def _stack(s,p):
    """both legs long, one on the other; the upper one opens"""
    k=round(p['pel'][1],4)
    if k not in _STK: q={**p,'legL':dict(fk=(0,0,10),kn=1.5,an=4),'legR':dict(fk=(0,0,0),kn=1.5,an=4)}; _STK[k]=(sideshoe(q,'L',0.),sideshoe(q,'R',.094))
    a,b=_STK[k]; return dict(legL=dict(fk=(0,a,10),kn=1.5,an=4),legR=dict(fk=(0,b+(40-b)*ease_(s),0),kn=1.5,an=4))
_STK={}
def _headhand(slugs):
    hold(slugs,'L','head',(.074,1.752,-.012),(.05,1,-.30),e=(1,-.9,.45),eb=0,hb=pt(8.5),th=(30,16,2,10,12),start=(-2,3,3),most=(55.,60.,44.),spins=range(-60,61,15))
def _bellyhand(slugs,x=.140,z=.385,yaw=30.,e=(-.50,.50,1.05)):
    c,s_=np.cos(np.radians(yaw)),np.sin(np.radians(yaw)); post(slugs,lambda p,s:{**p,'armR':dict(g=(x,.034,z),lat=(-c,0,s_),fd=(s_,0,c),e=e,curl=.06,thumb=.05)}); put(slugs,R=F_(.30,46.))
for _s in('side-lying-hip-abduction','side-lying-leg-raise'): renew(_s,sidelie_(_stack)); _headhand(_s); _bellyhand(_s)
# the lower leg lifts, the upper foot stands on the floor in front of it
_INNER={}
def _inner(s,p):
    k=round(p['pel'][1],4); top=dict(x=.335,z=.205,y=0.,yaw=42,heel=0.,k=(-.3,1.,.45))
    if k not in _INNER: _INNER[k]=sideshoe({**p,'legL':dict(fk=(0,0,10),kn=1.5,an=4),'legR':dict(top)},'L',0.)
    return dict(legL=dict(fk=(0,_INNER[k]-17.*ease_(s),10),kn=1.5,an=4),legR=top)
renew('side-lying-inner-thigh-raise',sidelie_(_inner,parts='hips thighL trunk shinL')); _headhand('side-lying-inner-thigh-raise'); _bellyhand('side-lying-inner-thigh-raise')
# clamshell: hips and knees bent, the feet stay together, the upper knee opens around the line from hip to foot; the free hand on the hip
_CLAM={}
def _clam(s,p,f=46.,kn=90.,open_=46.):
    low=dict(fk=(f,0,0),kn=kn,an=-6)
    k=round(p['pel'][1],4)
    if k not in _CLAM: q={**p,'legL':dict(low),'legR':dict(low)}; _CLAM[k]=(sideshoe(q,'L',.028),sideshoe(q,'R',.119))
    a,b=_CLAM[k]; low=dict(fk=(f,a,0),kn=kn,an=-6); top=dict(fk=(f,b,0),kn=kn,an=-6); q={**p,'legL':low,'legR':top}; v=ease_(s)
    if v<=0: return dict(legL=low,legR=top)
    _,RR,XX=look(q); H,K,A=XX[IX['thR']],XX[IX['caR']],XX[IX['ftR']]; ax=nrm(A-H); g=rad(open_) if (rot(ax,.1)@(K-H))[1]>(K-H)[1] else -rad(open_); M=rot(ax,g*v); K2=H+M@(K-H)
    return dict(legL=low,legR=dict(f=(tuple(A),M@RR[IX['ftR']],M@RR[IX['toR']]),k=tuple(K2-(H+A)/2)))
for _s in('clamshell','banded-clamshell'): renew(_s,sidelie_(_clam,parts='hips thigh trunk')); _headhand(_s); onbody(_s,'R','pelvis',HIPPT,(-60,-50,-40,-30,-20),(1,.05,-.45),want=-38)
cam('side-lying-hip-abduction side-lying-leg-raise side-lying-inner-thigh-raise',-20,10)
# ================================================================ on hands and knees: thighs upright over the knees, arms long; the back does the work
_L1,_L2=rig.leg['L']['l1'],rig.leg['L']['l2']; _YK,_YA=.0575,.0885
def shins(p,xk,zk,xa=None,zoff=0.):
    """both shins flat on the floor behind the knees, the top of the feet down"""
    xa=xk if xa is None else xa; p=dict(p); p.pop('leg',None)
    for sd in 'LR':
        s_=sg(sd); K=np.array([s_*xk,_YK,zk]); A=np.array([s_*xa,_YA,zk-np.sqrt(_L2**2-(_YA-_YK)**2-(xk-xa)**2)]); R=Ry(s_*float(np.degrees(np.arctan2(xk-xa,zk-A[2]))))@Rx(142.); p['leg'+sd]=dict(f=(tuple(A),R,R),k=tuple(K-(np.asarray(p['pel'],float)+Rx(p['rp'][0])@_HJ(sd)+A)/2))
    return p
def hipover(p,xk,zk,a):
    """hips on the thighs: a degrees back from upright over the knees"""
    R=Rx(p['rp'][0]); J=R@_HJ('L'); xh=J[0]; r=np.sqrt(_L1**2-(xh-xk)**2)*np.cos(np.radians(1.)); return {**p,'pel':(0.,_YK+r*np.cos(np.radians(a))-J[1],zk-r*np.sin(np.radians(a))-J[2])}
def _tiltto(make,far=.5905,lo=-40.,hi=24.):
    """the trunk tips until the shoulder is `far` from the wrist (.5927: arm quite straight)"""
    def g(d): _,_,X=look(make(d)); return float(np.linalg.norm(X[IX['uaL']]-X[IX['hdL']]))+max(0.,rig.info['armL']-1.)*.6-far
    D=np.linspace(lo,hi,9); G=[g(d) for d in D]; k=[i for i in range(8) if G[i]*G[i+1]<=0]
    if not k: return float(D[int(np.abs(G).argmin())])
    i=min(k,key=lambda i:abs(D[i]+D[i+1])); a,b,fa,fb=D[i],D[i+1],G[i],G[i+1]
    for _ in range(8):
        m=min(max(a-(b-a)*fa/(fb-fa),a+.05*(b-a)),b-.05*(b-a)); fm=g(m)
        if abs(fm)<1e-4: break
        if fa*fm<=0: b,fb=m,fm
        else: a,fa=m,fm
    return float(m)
_ZK=-.30; _XK=.115
def catcow3(s,zw=.155):
    v=1-2*s; c=max(0.,v); w_=tuple(np.array((.17,.38,.62,.83,1.))*(.5+.5*v)+np.array((.30,.56,.77,.91,1.))*(.5-.5*v)); a=palm(.195,zw+.098,6,e=(.55,.1,-1))
    def make(d): p=dict(rp=(84.-23.*v+d,0,0),sp=(8.+42.*v,0,0),hd=(-2.+40.*v,0,0),spw=w_,pel=(0,.5,0)); p=hipover(p,_XK,_ZK,2.); return up(shins(p,_XK,_ZK),arm=a)
    return make(_tiltto(make))
renew('cat-cow-stretch',catcow3); put('cat-cow-stretch',F_(.35,46.))
# ---------------------------------------------------------------- child's pose: from hands and knees the hips sink back onto the heels, the arms stay long on the floor, the forehead comes down
def _headto(p,y=.0,lo=-60.,hi=50.):
    """the neck bends until the head just touches the floor"""
    h=p.get('hd',(0,0,0))
    def g(d): _,RR,XX=look({**p,'hd':(d,h[1],h[2])}); return lowest(RR,XX,PIX['head'])-y
    D=np.linspace(lo,hi,12); G=np.array([g(d) for d in D]); k=[i for i in range(11) if G[i]*G[i+1]<=0]
    if not k: return float(D[int(np.abs(G).argmin())])
    i=min(k,key=lambda i:abs(D[i]+D[i+1])); a,b,fa,fb=D[i],D[i+1],G[i],G[i+1]
    for _ in range(8):
        m=min(max(a-(b-a)*fa/(fb-fa),a+.05*(b-a)),b-.05*(b-a)); fm=g(m)
        if abs(fm)<2e-4: break
        if fa*fm<=0: b,fb=m,fm
        else: a,fa=m,fm
    return float(m)
_CHZ=-.18; _CH={}
def child3(s,zh=.612,xk=.185,xa=.085):
    v=ease_(s); a=palm(.205,zh,4,e=(.8,-.45,-.35))
    def make(v,h): p=dict(rp=(82.-13.*v,0,0),sp=(2.+30.*v,0,0),hd=(h,0,0),pel=(0,.5,0)); p=hipover(p,xk,_CHZ,4.+59.*v); return up(shins(p,xk,_CHZ,xa),arm=a)
    if 'h' not in _CH: _CH['h']=_headto(make(1.,0.),.0)
    return make(v,-10.+(_CH['h']+10.)*v)
renew('childs-pose',child3); put('childs-pose',F_(.45,44.)); armfloor('childs-pose')
# ================================================================ planted hands stay flat: the body never goes further from them than the arm is long
def within(slugs,far=.9945,piv='to',who='LR'):
    """turns the whole body a little about its toes wherever a planted hand would have to let go of the floor"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def need(p): look(p); return max(rig.info['arm'+k] for k in who)-far
        def fn(u,f=f,sl=sl,need=need):
            rig.cur=sl; p=fin(f(u)); n0=need(p)
            if n0<=0: return 0.
            _,_,X0=look(p); P0=np.mean([X0[IX[piv+k]] for k in 'LR'],0); D=np.radians(np.linspace(-14,14,15)); G=[need(turnabout_(p,X0,P0,(1,0,0),float(d))) for d in D]; k=[i for i in range(14) if G[i]*G[i+1]<=0]
            if not k: return float(D[int(np.argmin(G))])
            i=min(k,key=lambda i:abs(D[i]+D[i+1])); a,b,fa,fb=D[i],D[i+1],G[i],G[i+1]
            for _ in range(7):
                m=min(max(a-(b-a)*fa/(fb-fa),a+.05*(b-a)),b-.05*(b-a)); fm=need(turnabout_(p,X0,P0,(1,0,0),float(m)))
                if fa*fm<=0: b,fb=m,fm
                else: a,fa=m,fm
            return float(m)
        def g(u,f=f,e=e,fn=fn,memo=memo):
            if 't' not in memo: memo['t']=_table(e,fn,96 if e.mode=='loop' else 33)
            p=fin(f(u)); a=float(memo['t'](u))
            if abs(a)<1e-5: return p
            _,_,X0=look(p); return turnabout_(p,X0,np.mean([X0[IX[piv+k]] for k in 'LR'],0),(1,0,0),a)
        e.f=g
from moves_hand import HAZ,HHZ
def hindu3(u):
    """hips high on long arms, dive down between the hands, chest up, and back"""
    ah=palm(.235,HHZ,8,e=(.6,.15,-.8)); foot_=lambda h:dict(x=.09,z=HAZ,yaw=2,heel=h,k=(.05,-1,.3)); LL=.9035; ank=lambda h:rig.foot('L',.09,HAZ,2,h,0,0)[0]
    def pose(y,t0,sp,hd,h): A=ank(h); hy=y+.018; return up(dict(pel=(0,y,A[2]+np.sqrt(max(.01,LL**2-(hy-A[1])**2))),rp=(t0,0,0),sp=(sp,0,0),hd=(hd,0,0),leg=foot_(h)),arm=ah)
    A=ank(38); S_=np.array([0,.655,HHZ-.165]); d=S_-A*[0,1,1]; L_=np.linalg.norm(d); a=(LL**2-.475**2+L_*L_)/(2*L_); h=np.sqrt(max(0,LL**2-a*a)); e=d/L_; n=np.array([0,e[2],-e[1]]); H_=A*[0,1,1]+e*a+n*h; t=S_-H_
    A_=up(dict(pel=tuple(H_),rp=(deg(atan2(t[2],t[1])),0,0),sp=(0,0,0),hd=(8,0,0),leg=foot_(38)),arm=ah); D=pose(.36,100,-4,-16,64); C=pose(.215,50,-34,-10,80); return flow((0,A_),(.30,D),(.56,C),(.70,C))(u)
renew('hindu-push-up',hindu3); within('hindu-push-up'); put('hindu-push-up',F_(.50,52.))
# ---------------------------------------------------------------- the bar rolls on its plates, the arms stay long, hips and shoulders go down together
def rollout3(s,zk=-.55,xk=.10):
    th=80.-61.2*s; el=35.-20.*s; p=dict(rp=(90.-el-6.*(1-s),0,0),sp=(12.-6.*s,0,0),hd=(-10.-8.*s,0,0),pel=(0,.5,0)); p=hipover(p,xk,zk,-(90.-th)); p=shins(p,xk,zk); S_=shoulders(p); y=.1055; z=S_[2]+np.sqrt(max(1e-4,.612**2-(S_[1]-y)**2)); q=lambda z:{**p,'bar':(0,y,z),'hold':dict(w=.24,o=1,e=(.6,.3,-.4),we=0)}
    for _ in range(8): _,_,X=look(q(z)); d=X[IX['hdL']]-X[IX['uaL']]; n_=np.linalg.norm(d); z+=float(np.clip((.9945-rig.info['armL'])*.5927*n_/max(.16,d[2]),-.06,.06))
    return q(z)
renew('barbell-rollout',rollout3)
# ---------------------------------------------------------------- push-up with the knee to the elbow: the same knee as in the plank, while the chest goes down
_PU0=BOOK['push-up'].f
def spu5(u):
    k=np.sin(2*np.pi*u); a,b=ease_(max(0,k)),ease_(max(0,-k)); v=max(a,b); p=fin(_PU0(.90*(1-np.cos(np.pi*min(1.,abs(k)*1.08)))/2)); sd='L' if a>=b else 'R'; return kneeout(p,sd,v,dict(p['leg'+sd]),thigh=(.90,-.15,.13),bend=7.,open_=10.)
renew('spiderman-push-up',spu5,keys=72); put('spiderman-push-up',F_(.60,54.)); cam('spiderman-push-up',-38,30)
# ---------------------------------------------------------------- vertical row: both hands on an upright pole, the straight body leans back from the feet and is pulled in
import gear as G; from gear import rod
_POLEZ=.52
def vrow(s,fz=.42,y=1.235):
    v=s; r=.9955-.380*v
    def make(d): t=90.-d; dd=np.array([0,np.sin(rad(t)),-np.cos(rad(t))]); p=dict(pel=tuple(np.array([0,.085,fz])+dd*.9112),rp=(-d,0,0),sp=(0,0,1.7),hd=(3.+.4*d,0,-1.7),leg=dict(x=.115,z=fz,yaw=8,toe=max(0.,d-10.)*.9,k=(.05,.3,1)));                        return up(p,armL=dict(loose=13,g=(0.,y+.052,_POLEZ),lat=(-.05,-1.,0),e=(1.,-.75,-.35),we=0,curl=.95),armR=dict(loose=13,g=(0.,y-.052,_POLEZ),lat=(.05,-1.,0),e=(-1.,-.75,-.35),we=0,curl=.95))
    def g(d): look(make(d)); return (rig.info['armL']+rig.info['armR'])/2-r
    a,b=-2.,34.; fa,fb=g(a),g(b)
    for _ in range(12):
        m=min(max(a-(b-a)*fa/(fb-fa),a+.05*(b-a)),b-.05*(b-a)); fm=g(m)
        if abs(fm)<2e-4: break
        if fa*fm<=0: b,fb=m,fm
        else: a,fa=m,fm
    return make(m)
renew('doorway-row',vrow); BOOK['doorway-row'].gear=[(fixed((0,0,_POLEZ)),rod((0,0,0),(0,2.05,0),.022,G.STEEL,9,.08).done())]
HB_=__import__('handbook'); HB_.H.pop('doorway-row',None); put('doorway-row',bar(9.,2.,9.)); cam('doorway-row',-62,8)
# ================================================================ arms crossed close on the chest, a hand on the front of the other shoulder, elbows by the ribs
from moves_touch import chestarms
chestarms('chair-squat reverse-nordic-curl sit-up back-extension banded-hip-thrust','hug')
# ================================================================ superman: seen a little from above, both arms and legs in view; chest, arms and legs lift together
def legdown(p,sd,low=0.):
    """the thigh turns until the shoe is at this height; gives the new angle forward"""
    l=dict(p['leg'+sd] if 'leg'+sd in p else p['leg'])
    def g(d): _,RR,XX=look({**{k:v for k,v in p.items() if k!='leg'},'legL':p.get('legL',p.get('leg')),'legR':p.get('legR',p.get('leg')),'leg'+sd:dict(l,fk=(l['fk'][0]+d,*l['fk'][1:]))}); return lowest(RR,XX,PIX['shoe'+sd])-low
    a,b=-12.,12.; fa,fb=g(a),g(b)
    for _ in range(9):
        m=(a+b)/2 if fa*fb>0 else min(max(a-(b-a)*fa/(fb-fa),a+.05*(b-a)),b-.05*(b-a)); fm=g(m)
        if abs(fm)<2e-4: break
        if fa*fm<=0: b,fb=m,fm
        else: a,fa=m,fm
    return l['fk'][0]+float(m)
_SU={}
def superman3(s):
    """arms in line with the ears, hands about a foot off the floor at the top"""
    v=s
    def make(f): p=up(dict(pel=(0,.105,-.05),rp=(90,0,0),sp=(-(4.+27.*v),0,0),hd=(-10.-9.*v,0,0),leg=dict(fk=(f,4,0),kn=2.5,an=-56.))); S_=shoulders(p); a0=float(np.arcsin(np.clip((.040-S_[1])/.585,-1,1))); a=a0+(rad(15.)-a0)*v; t=rad(10.); return up(p,arm=dict(g=(.20+.585*np.sin(t)*np.cos(a),S_[1]+.585*np.sin(a),S_[2]+.585*np.cos(t)*np.cos(a)),lat=(1.,-.12*v,-.16),fd=(.16,np.sin(a)*v,np.cos(a)),e=(.8,.25,-.4),curl=.05))
    if 'f' not in _SU:
        v=0.; p=make(4.); _,RR,XX=look(p); p['pel']=(0,.105-.005-lowest(RR,XX,pix('trunk hips thigh')),-.05); _SU['f']=legdown(p,'L'); v=s
    return make(_SU['f']-(_SU['f']+13.)*v)
renew('superman',superman3); renew('superman-hold',lambda s:superman3(1.)); put('superman superman-hold',free(LONG)); cam('superman superman-hold',-64,18)
rest('superman superman-hold','trunk hips thigh'); reach('superman superman-hold',5,mode='flat'); armfloor('superman')
# ================================================================ a leg that lies on the floor: heel and calf touch it, the knee stays a hand's breadth lower than it would in the air
def legrest(p,sd,heel=0.,calf=-.009):
    """thigh and knee angle of a leg that rests on its heel and calf"""
    q={k:v for k,v in p.items() if k!='leg'}; q.setdefault('legL',p.get('leg')); q.setdefault('legR',p.get('leg')); l=dict(q['leg'+sd]); x=np.array([l['fk'][0],l['kn']],float)
    def g(x): _,RR,XX=look({**q,'leg'+sd:dict(l,fk=(float(x[0]),*l['fk'][1:]),kn=float(x[1]))}); return np.array([lowest(RR,XX,PIX['shoe'+sd])-heel,lowest(RR,XX,PIX['shin'+sd])-calf])
    for _ in range(8):
        r=g(x)
        if np.abs(r).max()<3e-4: break
        J=np.stack([(g(x+[1.,0])-r),(g(x+[0,1.])-r)],1); d=-np.linalg.solve(J+1e-7*np.eye(2),r); x=x+np.clip(d,-6,6)
    return float(x[0]),float(x[1])
def restlegs(slugs,who='LR',high=.22):
    """legs given by angles: where a leg lies down it lies on heel and calf; as it rises the difference fades"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def fn(u,f=f,sl=sl,memo=memo):
            rig.cur=sl; p=fin(f(u)); _,RR,XX=look(p); o=[]
            for sd in who:
                h=lowest(RR,XX,PIX['shoe'+sd]); w=(1.-ease_(min(1.,max(0.,h-.045)/high)))*(1.-ease_(min(1.,max(0.,p['leg'+sd]['kn']-10.)/16.)))
                if w<=0: o+=[0.,0.]; continue
                l=p['leg'+sd]; a,b=legrest(p,sd); o+=[(a-l['fk'][0])*w,(b-l['kn'])*w]
            return np.array(o)
        def g(u,f=f,e=e,fn=fn,memo=memo,sl=sl):
            if 't' not in memo: memo['t']=_table(e,fn)
            rig.cur=sl; p=fin(f(u)); o=np.atleast_1d(memo['t'](u)); return {**p,**{'leg'+sd:(lambda l:dict(l,fk=(l['fk'][0]+float(o[2*i]),*l['fk'][1:]),kn=l['kn']+float(o[2*i+1])))(p['leg'+sd]) for i,sd in enumerate(who)}}
        e.f=g
def seatlegs(slugs,who='LR',calf=-.009):
    """legs that lie long in front of a seated body: the heels stay where they are, the seat moves until the calves just press on the floor"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def fn(u,f=f,sl=sl):
            rig.cur=sl; p=fin(f(u))
            def g_(d): _,RR,XX=look({**p,**{'leg'+k:dict(p['leg'+k],z=p['leg'+k]['z']+d) for k in who}}); return float(np.mean([lowest(RR,XX,PIX['shin'+k]) for k in who]))-calf
            D=np.linspace(-.09,.02,9); G=[g_(d) for d in D]; k=[i for i in range(8) if G[i]*G[i+1]<=0]
            if not k: return float(D[int(np.abs(G).argmin())])
            i=max(k); a,b,fa,fb=D[i],D[i+1],G[i],G[i+1]
            for _ in range(8):
                m=min(max(a-(b-a)*fa/(fb-fa),a+.05*(b-a)),b-.05*(b-a)); fm=g_(m)
                if fa*fm<=0: b,fb=m,fm
                else: a,fa=m,fm
            return float(m)
        def g(u,f=f,e=e,fn=fn,memo=memo,sl=sl):
            if 't' not in memo: memo['t']=_table(e,fn,13)
            rig.cur=sl; p=fin(f(u)); d0=float(memo['t'](0.)); d=float(memo['t'](u)); p={**p,**{'leg'+k:dict(p['leg'+k],z=p['leg'+k]['z']+d0) for k in who}}; p['pel']=tuple(np.asarray(p['pel'],float)-[0,0,d-d0]); return p
        e.f=g
def _bothlegs(slugs):
    for sl in slugs.split(): e=BOOK[sl]; e.f=(lambda f:lambda u:(lambda p:p if 'legL' in p and 'legR' in p else {**{k:v for k,v in p.items() if k!='leg'},'legL':dict(p.get('legL',p.get('leg'))),'legR':dict(p.get('legR',p.get('leg')))})(fin(f(u))))(e.f)
def handsstay(sl,change,bones):
    """after the body or the legs were moved by `change`, each hand is where it was on the body. bones(sd,u): the parts it lies on and how much each counts"""
    e=BOOK[sl]; f0=e.f; change(); f1=e.f
    def g(u):
        rig.cur=sl; p0,p1=fin(f0(u)),fin(f1(u)); _,R0,X0=look(p0); R0,X0=R0.copy(),X0.copy(); _,R1,X1=look(p1); R1,X1=R1.copy(),X1.copy(); p=dict(p1)
        for sd in 'LR':
            h=IX['hd'+sd]; W=np.zeros(3); H=np.zeros((3,3)); E_=np.zeros(3)
            for b,w in bones(sd,u): i=IX[b]; M=R1[i]@R0[i].T; W+=w*(X1[i]+M@(X0[h]-X0[i])); H+=w*(M@R0[h]); E_+=w*(X1[i]+M@(X0[IX['fa'+sd]]-X0[i]))
            U,_,Vt=np.linalg.svd(H); S=X1[IX['ua'+sd]]; a=p0.get('arm'+sd,p0.get('arm',{})); p['arm'+sd]={k:v for k,v in a.items() if k in('curl','thumb','cl','auto')}|dict(w=tuple(W),Rh=U@Vt,e=tuple(nrm(E_-(S+W)/2)))
        return p
    e.f=g
_bothlegs('seated-forward-fold-stretch banded-row knee-to-chest-stretch towel-hamstring-curl alternating-toe-touch v-up')
def _fold(sl,who='LR',parts='trunk hips thigh',deep=.005): return lambda:(rest(sl,parts,deep=deep),seatlegs(sl,who))
_two=lambda a,b,u0,u1:(lambda sd,u:(lambda w:[(a if a[-1] in 'LR' and a!='pelvis' else a+sd,1.-w),(b if b[-1] in 'LR' else b+sd,w)])(ease_(min(1.,max(0.,(u-u0)/(u1-u0))))))
handsstay('seated-forward-fold-stretch',_fold('seated-forward-fold-stretch'),_two('tk','ft',.25,.75))
_fold('banded-row')()
_fold('hamstring-stretch','R','trunk hips thigh',.013)(); from moves_hold import slide
slide('hamstring-stretch','L','caR',(-.128,.470,.085),(-.150,.215,.078),(-.25,-1,0),(-.25,-1,.15),eA=(.7,-.35,-.3),eb=0,spins=range(-60,61,15)); slide('hamstring-stretch','R','caR',(.188,.440,.080),(.200,.185,.066),(-.2,-1,0),(-.2,-1,.15),eA=(.7,-.35,-.3),eb=0,spins=range(-60,61,15)); reach('hamstring-stretch',5,mode='cap',each=True)
rest('towel-hamstring-curl','trunk hips thigh shoulder',carryarms=True); restlegs('towel-hamstring-curl','R'); restlegs('alternating-toe-touch v-up')
def _k2c(): rest('knee-to-chest-stretch','trunk hips thigh shoulder'); restlegs('knee-to-chest-stretch')
handsstay('knee-to-chest-stretch',_k2c,lambda sd,u:(lambda w:[('sp5',1.-w),('caL',w)])(ease_(min(1.,max(0.,(u-.45)/.27)))))
kneel('cable-crunch')
# ---------------------------------------------------------------- arms that lie on the floor: by the sides, or straight out; palms down, elbow and wrist down too
SIDEARM=dict(g=(.312,.034,.205),lat=(.998,0,-.07),fd=(.07,0,.998),e=(.7,-.25,-.4),curl=.06,thumb=.05)
TARM=dict(g=(.880,.034,-.395),lat=(.16,0,-.987),fd=(.987,0,.16),e=(.15,-.35,-1.),curl=.06,thumb=.05)
for _s in('windshield-wipers','lying-knee-rolls'): post(_s,lambda p,s:{**bare(p),'armL':dict(TARM),'armR':mirror(TARM)}); put(_s,F_(.45,40.)); reach(_s,8,mode='flat'); armfloor(_s)
def fromfloor(sl,arm,until=.26):
    """the arms lie on the floor at the start and glide into what they do then"""
    e=BOOK[sl]; f=e.f
    def g(s):
        rig.cur=sl; p=fin(f(s))
        if s>=until: return p
        w=ease_(s/until); q={**bare(p),'armL':dict(arm),'armR':mirror(arm)}; _,R0,X0=look(q); R0,X0=R0.copy(),X0.copy(); _,R1,X1=look(p); p=dict(p)
        for sd in 'LR':
            h=IX['hd'+sd]; j=IX['fa'+sd]; W=X0[h]*(1-w)+X1[h]*w; H=R0[h]@powR(R0[h].T@R1[h],w); E_=X0[j]*(1-w)+X1[j]*w; S=X1[IX['ua'+sd]]; a=p.get('arm'+sd,{}); p['arm'+sd]={k:v for k,v in a.items() if k in('curl','thumb','cl','auto')}|dict(w=tuple(W),Rh=H,e=tuple(nrm(E_-(S+W)/2)))
        return p
    e.f=g
fromfloor('knee-to-chest-stretch',{**SIDEARM,'g':(.330,.034,.190),'lat':(.985,0,-.17),'fd':(.17,0,.985)}); armfloor('knee-to-chest-stretch')
put('knee-to-chest-stretch',dict(touch(at=pt(8.)[0],tilt=PALM[1],side=(1.,0.,0.,-1.),start=(-6,2,2),most=(34.,34.,24.),thumb=(36,18,2,8,12),on='body'),open=(.12,.74),rest=np.array(LONG)))
# ---------------------------------------------------------------- open book: on the side with bent knees, both arms long in front; the upper arm opens over the body until the chest looks up, the knees stay
_OB={}
def openbook(s):
    v=ease_(s); hip=(78.,96.)
    def body(b,tw,neck): return dict(Rp=_SIDE@Ry(-7.*v),sp=(4.*(1-v),-b,-tw),hd=(0.,neck,-18.*v),pel=(0,_OB.get('y',.185),0))
    if 'y' not in _OB:
        _OB['y']=.185
        for _ in range(4): p=dict(body(4.,0.,10.),legL=dict(fk=(hip[0],_OB.get('L',0.),0),kn=hip[1],an=-14),legR=dict(fk=(hip[0],0,0),kn=hip[1],an=-14)); _OB['L']=_OB.get('L',0.)+sideshoe(p,'L',.010); p['legL']['fk']=(hip[0],_OB['L'],0); _,RR,XX=look(p); _OB['y']+=-.012-lowest(RR,XX,pix('hips thighL trunk shinL kneeL'))
        p['pel']=(0,_OB['y'],0); _OB['R']=sideshoe(p,'R',.105)
        q=dict(p,legL=dict(fk=(hip[0],_OB['L'],0),kn=hip[1],an=-14),legR=dict(fk=(hip[0],_OB['R'],0),kn=hip[1],an=-14)); _,RR,XX=look(q); _OB['f']={k:(tuple(XX[IX['ft'+k]]),RR[IX['ft'+k]].copy(),RR[IX['to'+k]].copy(),tuple(XX[IX['ca'+k]]-(XX[IX['th'+k]]+XX[IX['ft'+k]])/2)) for k in 'LR'}
    tw=52.*v; legs={'leg'+k:dict(f=_OB['f'][k][:3],k=_OB['f'][k][3]) for k in 'LR'}
    def low(b): _,RR,XX=look({**body(b,tw,30.),**legs,'armL':dict(g=(.55,.034,.62),lat=(0,0,-1),fd=(0,0,1.),e=(1.,-.2,0),curl=.05),'armR':dict(fk=(90,0,0),el=5)}); return lowest(RR,XX,pix('trunk shoulderL upperarmL'))+.006
    a,b_=-14.,30.; fa,fb=low(a),low(b_)
    for _ in range(9):
        m=(a+b_)/2 if fa*fb>0 else min(max(a-(b_-a)*fa/(fb-fa),a+.05*(b_-a)),b_-.05*(b_-a)); fm=low(m)
        if abs(fm)<3e-4: break
        if fa*fm<=0: b_,fb=m,fm
        else: a,fa=m,fm
    p={**body(m,tw,30.),**legs}; _,RR,XX=look({**p,'armL':dict(fk=(90,0,0),el=5),'armR':dict(fk=(90,0,0),el=5)}); SL,SR=XX[IX['uaL']],XX[IX['uaR']]
    r=.672; an=rad(-29.+197.*v); up_=np.array([.06+.10*v,np.sin(an),np.cos(an)]); up_=nrm(up_); f=nrm(up_); la=nrm(np.cross(f,(1.,0,0))); p['armL']=dict(g=(SL[0]+.02,.036,SL[2]+.70),lat=(-1.,0,.02),fd=(.02,0,1.),e=(.9,.25,-.1),curl=.06); p['armR']=dict(g=tuple(SR+r*up_),lat=(-1.,0,0) if 0 else tuple(-np.array([1.,0,0])+f*f[0]),fd=tuple(f),e=(-.3,-.5,-.6),curl=.05); return p
renew('open-book-stretch',openbook); reach('open-book-stretch',7,mode='flat'); armfloor('open-book-stretch','L'); put('open-book-stretch',free(LONG)); cam('open-book-stretch',-30,24)

# ---------------------------------------------------------------- face down: the toes rest on the floor
def pronelegs(slugs):
    for sl in slugs.split():
        memo={}
        def f(p,s,sl=sl,memo=memo):
            if 'f' not in memo: memo['f']=legdown(p,'L')
            l=dict(p.get('legL',p.get('leg'))); l['fk']=(memo['f'],*l['fk'][1:]); return {**{k:v for k,v in p.items() if k[:3]!='leg'},'leg':l}
        post(sl,f)
pronelegs('prone-i-raise prone-t-raise prone-w-raise prone-y-raise')
_PH={}
def _PHA(sd,g_,ye=.046):
    """a flat hand under the forehead; the elbow lies on the floor beside it"""
    if sd in _PH: return _PH[sd]
    sx=sg(sd); mk=lambda y:dict(g=g_,lat=(sx*.10,0,1.),fd=(-sx,0,.10),e=(sx,y,-.70),curl=.06,thumb=.05); P=prone(8,0,-6); P['pel']=(0,.115,-.05); a,b=-1.6,.8
    for _ in range(18): m=(a+b)/2; _,_,XX=look({**{k:v for k,v in P.items() if k!='arm'},'armL':mk(m) if sd=='L' else dict(fk=(5,0,0),el=5),'armR':mk(m) if sd=='R' else dict(fk=(5,0,0),el=5)}); a,b=(a,m) if XX[IX['fa'+sd]][1]>ye else (m,b)
    _PH[sd]=mk((a+b)/2); return _PH[sd]
def phx3(u):
    """one straight leg lifts from the hip, only as far as the pelvis stays down"""
    k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); armL=dict(_PHA('L',(.060,.080,.738))); armR=dict(_PHA('R',(-.060,.034,.715)))
    def mk(f,a=0.,b=0.): p=prone(8,0,-6); p.pop('leg'); p['pel']=(0,_PH.get('y',.13),-.05); p['legL']=dict(fk=(f-a,3,0),kn=2.5,an=-54+10*L_); p['legR']=dict(fk=(f-b,3,0),kn=2.5,an=-54+10*R_); return up(p,armL=armL,armR=armR)
    if 'f' not in _PH: _,RR,XX=look(mk(4.)); _PH['y']=.13-.005-lowest(RR,XX,pix('trunk hips thigh')); _PH['f']=legdown({**mk(4.),'pel':(0,_PH['y'],-.05)},'L')
    f=_PH['f']; return mk(f,(f+13.)*L_,(f+13.)*R_)
renew('prone-hip-extension',phx3)
# ---------------------------------------------------------------- split stance for the cable fly: the other foot in front, so that both legs can be seen
post('cable-fly',lambda p,s:{**{k:v for k,v in p.items() if k[:3]!='leg'},'legR':dict(x=.105,z=.25,yaw=5),'legL':dict(x=.105,z=-.27,yaw=2,heel=17)})
# ---------------------------------------------------------------- kneeling hip stretch: the knee stays, the hips travel forward over it, the chest stays tall
def hipfl3(s,zk=-.02,xk=.105):
    v=ease_(s); a=2.+24.*v; p=dict(rp=(-2.-2.*v,0,0),sp=(1.+3.*v,0,0),hd=(1.,0,0),pel=(0,.5,0)); R=Rx(p['rp'][0]); J=R@_HJ('R'); r=np.sqrt(_L1**2-(J[0]+xk)**2)*np.cos(np.radians(1.)); p['pel']=(0.,_YK+r*np.cos(rad(a))-J[1],zk+r*np.sin(rad(a))-J[2]); q=shins(p,xk,zk); return dict(p,legL=dict(x=.11,z=.485,yaw=4,k=(.1,.5,1)),legR=q['legR'],armL=dict(HIP_['arm']),armR=dict(HIP_['arm']))
from moves_last import HIP_
renew('kneeling-hip-flexor-stretch',hipfl3); hold('kneeling-hip-flexor-stretch','L','tkL',(.125,.640,.095),(-.25,-1,0),e=(.7,-.5,-.6),eb=0,spins=range(-60,61,15)); __import__('moves_hold').fisthip('kneeling-hip-flexor-stretch',who='R')
# ---------------------------------------------------------------- shoulder blades: seen from behind, elbows bent by the sides are drawn back and together
def sbs3(s):
    v=ease_(s); return up({k:v_ for k,v_ in stand(.13,9).items() if k!='arm'},sp=(3.-6.*v,0,0),hd=(-1.,0,0),arm=dict(fk=sw(8.-42.*v,17.-3.*v,14.),el=88.+8.*v,curl=.45,cl=(-2.*v,8.-22.*v)))
renew('shoulder-blade-squeeze',sbs3); BOOK['shoulder-blade-squeeze'].gear=[]; put('shoulder-blade-squeeze',free(RUNF)); cam('shoulder-blade-squeeze',-146,9)
armfloor('worlds-greatest-stretch','L')
# ---------------------------------------------------------------- get-up: while the body rolls up and back down the palm of the free arm stays on the floor and slides out as the body lies down
def _freearm():
    e=BOOK['kettlebell-turkish-get-up']; f=e.f; memo={}; U0,U1=.925,.085
    def g(u):
        rig.cur='kettlebell-turkish-get-up'; p=fin(f(u)); u=u%1.
        if U1<=u<=U0: return p
        if not memo:
            for k,x in(('a',U0),('b',U1)): _,RR,XX=look(fin(f(x))); h,j,s_=IX['hdR'],IX['faR'],IX['uaR']; memo[k]=(XX[h].copy(),RR[h].copy(),nrm(XX[j]-(XX[s_]+XX[h])/2))
            _,RR,XX=look({**{k:v for k,v in fin(f(0.)).items() if k!='armR'},'armR':dict(g=(-.675,.034,-.035),lat=nrm((-.72,0,-.70)),fd=nrm((-.70,0,.72)),e=(-.3,.25,-.9),curl=.06)}); h=IX['hdR']; memo['l']=(XX[h].copy(),RR[h].copy(),nrm(np.array([-.35,.30,-.85])))
        k,w=('a',ease_(min(1.,(u-U0)/(.992-U0)))) if u>.5 else ('b',1.-ease_(min(1.,max(0.,(u-.012)/(U1-.012))))); W0,H0,E0=memo[k]; W1,H1,E1=memo['l']; W=W0*(1-w)+W1*w; a=p['armR']
        return {**p,'armR':{x:v for x,v in a.items() if x in('curl','thumb','cl','auto')}|dict(w=tuple(W),Rh=H0@powR(H0.T@H1,w),e=tuple(nrm(E0*(1-w)+E1*w)))}
    e.f=g
_freearm(); armfloor('kettlebell-turkish-get-up','R')
# ================================================================ front crawl: the body rolls around its own length, the shoulder of the arm that comes forward is the high one; six kicks per round
from moves_smooth import around
_CR3=np.array([(.00,.02,-.05,.748,-5),(.12,.03,-.24,.672,-30),(.25,.00,-.520,.19,-84),(.38,.04,-.44,-.30,-126),(.50,.08,-.14,-.55,-158),(.60,.19,.04,-.37,-140),(.70,.27,.03,-.02,-104),(.81,.20,.04,.36,-54),(.91,.08,.01,.620,-16)]); _CP3=around(_CR3[:,0],_CR3[:,1:])
def crawl3(u):
    b=-np.cos(2*np.pi*(u-.10)); p=dict(pel=(0,.60,0),Rp=Rx(90)@Ry(27.*b),sp=(-4,0,14.*b),hd=(-16.,0,-36.*b))
    for sd,ph in(('L',0.),('R',.5)): w=6*np.pi*(u+ph); k=np.sin(w); p['leg'+sd]=dict(fk=(-1.+11.*k,2,0),kn=12.-10.*np.sin(w+.8),an=-44.)
    p['armL']=dict(curl=.08,thumb=.08); p['armR']=dict(curl=.08,thumb=.08); X=rig.pose(settle({k:v for k,v in p.items() if k[:3]!='arm'}))[1]
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)): x,y,z,t=_CP3((u+ph)%1.); f=np.array([0,np.sin(rad(t)),np.cos(rad(t))]); p['arm'+sd]=dict(g=X[IX['sh'+sd]]+np.array([sx*x,y,z]),lat=(sx*1.,0,0),fd=tuple(f),e=(sx*.95,.75,.15),curl=.10,thumb=.08)
    return p
renew('swimming',crawl3,keys=72); __import__('moves_form').clampfree('swimming'); cam('swimming',-52,20)
cam('tuck-human-flag',-32,17)

# ================================================================ small things at the floor
def thighoff(slugs,lim=.004):
    """face down on the knees: where the thigh would press into the floor the hips lift a little and the chest stays as low as it was; the shins do not move"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def shape(p,K,Y,d):
            def g(t):
                q=dict(p); q['rp']=(p['rp'][0]+t,*p['rp'][1:])
                if 'Rp' in p: q['Rp']=Rx(t)@np.asarray(p['Rp'])
                for k in 'LR': l=p['leg'+k]; q['leg'+k]=dict(l,fk=(l['fk'][0]+d+t,*l['fk'][1:]),kn=l['kn']+d)
                _,RR,XX=look(q); v=K-(XX[IX['caL']]+XX[IX['caR']])/2; q['pel']=tuple(np.asarray(p['pel'],float)+v*[0,1,1]); return q,float(XX[IX['uaL']][1]+v[1]),RR,XX+v*[0,1,1]
            a,b=0.,2.; fa,fb=g(a)[1]-Y,g(b)[1]-Y
            for _ in range(5):
                if abs(fa-fb)<1e-9: break
                c=b-fb*(b-a)/(fb-fa); a,fa,b=b,fb,c; fb=g(b)[1]-Y
                if abs(fb)<1e-4: break
            q,_,RR,XX=g(b); return q,lowest(RR,XX,pix('thigh')),b
        def fn(u,f=f,sl=sl):
            rig.cur=sl; p=_legs2(fin(f(u))); _,RR,XX=look(p); XX=XX.copy(); lo=lowest(RR,XX,pix('thigh')); 
            if lo>-lim: return 0.
            K=(XX[IX['caL']]+XX[IX['caR']])/2; Y=float(XX[IX['uaL']][1]); a,b=0.,8.; fa=lo+lim; fb=shape(p,K,Y,b)[1]+lim
            for _ in range(7):
                m=min(max(a-(b-a)*fa/(fb-fa),a+.05*(b-a)),b-.05*(b-a)); fm=shape(p,K,Y,m)[1]+lim
                if abs(fm)<2e-4: break
                if fa*fm<=0: b,fb=m,fm
                else: a,fa=m,fm
            return m
        def g(u,f=f,e=e,fn=fn,memo=memo,sl=sl):
            if 't' not in memo: memo['t']=_table(e,fn)
            rig.cur=sl; p=_legs2(fin(f(u))); d=max(0.,float(memo['t'](u)))
            if d<1e-4: return p
            _,RR,XX=look(p); return shape(p,(XX[IX['caL']]+XX[IX['caR']])/2,float(XX[IX['uaL']][1]),d)[0]
        e.f=g
def _legs2(p): return p if 'legL' in p and 'legR' in p else {**{k:v for k,v in p.items() if k!='leg'},'legL':dict(p.get('legL',p.get('leg'))),'legR':dict(p.get('legR',p.get('leg')))}
thighoff('knee-push-up nordic-hamstring-curl banded-nordic-curl')
BOOK['floor-dip'].f=(lambda f:lambda s:f(.955*s))(BOOK['floor-dip'].f)
kneel('banded-lat-pulldown reverse-nordic-curl'); kneel('half-kneeling-pallof-press',who='R'); armfloor('spiderman-plank')
post('donkey-kick banded-donkey-kick',lambda p,s:{**p,'legL':dict(p['legL'],kn=p['legL']['kn']+2.6*(1.-ease_(min(1.,2.*s))))})
def _sidelift(sl):
    """the free foot stands next to the other one and clears the floor as it goes out: a little bend in hip and knee, the sole level"""
    e=BOOK[sl]; f=e.f; memo={}
    def wk(p,k): l=p['legR']; return {**p,'legR':dict(l,fk=(l['fk'][0]+k*.5,*l['fk'][1:]),kn=l['kn']+k,an=l.get('an',0.)+k*.5)}
    def base(u): p=fin(f(u)); return {**p,'pel':(p['pel'][0],p['pel'][1]+.0055,p['pel'][2])}
    def fn(u):
        rig.cur=sl; p=base(u); goal=.001+.03*min(1.,u/.25)
        def g(k): _,RR,XX=look(wk(p,k)); return lowest(RR,XX,PIX['shoeR'])-goal
        if g(0.)>=0: return 0.
        a,b=0.,45.
        for _ in range(13): m=(a+b)/2; a,b=(a,m) if g(m)>0 else (m,b)
        return b
    def g_(u):
        if 't' not in memo: memo['t']=_table(e,fn,33)
        rig.cur=sl; return wk(base(u),max(0.,float(memo['t'](u))))
    e.f=g_
_sidelift('standing-side-leg-lift'); _sidelift('banded-standing-hip-abduction')
# ================================================================ side shuffle: low and level, two quick steps one way and two back; the leading foot reaches, the other follows, they never cross
_E5=lambda x:x*x*x*(10-15*x+6*x*x)
_SHA={k:dict(v) for k,v in fin(BOOK['lateral-shuffle'].f(0.)).items() if k in('armL','armR')}
def shuffle3(u,W=.285,D=.36,X=.395):
    h=(u%.5)*2.; k=1. if u%1.<.5 else -1.; x=-X+2*X*(3*h*h-2*h**3); st=lambda a,b:min(1.,max(0.,(h-a)/(b-a)))
    a1,a2=st(.05,.29),st(.47,.70); b1,b2=st(.27,.50),st(.68,.91); lead=-D+W+D*(_E5(a1)+_E5(a2)); trail=-D-W+D*(_E5(b1)+_E5(b2)); up_=lambda t,y:y*np.sin(np.pi*t)**2
    ly=up_(a1,.050)+up_(a2,.050); ty=up_(b1,.040)+up_(b2,.040); push=lambda t:float(np.interp(t,[0,1],[0,0])); turn=np.exp(-(h/.15)**2)+np.exp(-((1-h)/.15)**2)
    hl=9.+13.*np.sin(np.pi*a1)+13.*np.sin(np.pi*a2); ht=9.+20.*np.exp(-((h-.27)/.07)**2)+20.*np.exp(-((h-.68)/.07)**2); c=np.cos(2*np.pi*u)
    p=dict(pel=(k*x,.800-.026*turn,-.115),rp=(27.,6.*c,0.),sp=(4.,-3.*c,0.),hd=(-19.,-3.*c,0.),**{a:dict(b) for a,b in _SHA.items()})
    A=dict(z=0.,y=ly,yaw=12.,heel=float(hl)); B=dict(z=0.,y=ty,yaw=12.,heel=float(ht)); L_,R_=(A,B) if k>0 else (B,A); xL,xR=(lead,trail) if k>0 else (-trail,-lead)
    p['legL']=dict(L_,x=xL,k=(.30,.2,1.)); p['legR']=dict(R_,x=-xR,k=(-.30,.2,1.)); return p
renew('lateral-shuffle',shuffle3,keys=96); cam('lateral-shuffle',-12,8)
# v-up: long arms lie next to the head on the floor before they come up
fromfloor('v-up',dict(g=(.235,.050,-1.095),lat=(0.,-1.,0.),fd=(0.,0.,-1.),e=(1.,.2,0.),curl=.05),until=.30)
# ================================================================ gear stands on the floor, not in it
def _remesh(slug,i,fn):
    """the points of a piece that stands still, moved by fn (world, metres)"""
    import copy; rig.cur=slug; e=BOOK[slug]; g=list(e.gear); f,m=g[i]; c=e.solve(0.); R,t=f(c); R=np.asarray(R,float); t=np.asarray(t,float); m=copy.deepcopy(m); w=lambda P:((fn(np.asarray(P,float)@R.T+t)-t)@R); m.V=w(m.V); m.L=[(w(P),*o) for P,*o in m.L]; g[i]=(f,m); e.gear=g
def standson(slug,i):
    """a piece whose feet are below the floor gets shorter legs; its top stays where it is"""
    rig.cur=slug; e=BOOK[slug]; f,m=e.gear[i]; c=e.solve(0.); R,t=f(c); y=np.asarray(m.V,float)@np.asarray(R,float).T[:,1]+np.asarray(t,float)[1]; lo,hi=float(y.min()),float(y.max())
    if lo<-.002: k=hi/(hi-lo); _remesh(slug,i,lambda W:np.stack([W[:,0],(W[:,1]-lo)*k,W[:,2]],1))
def hoist(slugs,d):
    """from the floor: at the start hands, bar and hips are higher by d, at the top nothing changes"""
    def f(p,s):
        w=d*(1.-s); p=dict(p); mv=lambda v:(v[0],float(v[1])+w,v[2])
        p['pel']=mv(p['pel']); 
        if 'bar' in p: p['bar']=mv(p['bar'])
        for k in('armL','armR','arm'):
            if k in p: p[k]={**p[k],**{x:mv(p[k][x]) for x in('g','w') if x in p[k]}}
        return p
    post(slugs,f)
hoist('deadlift',.0245); hoist('sumo-deadlift',.0155); hoist('kettlebell-sumo-deadlift',.0525); hoist('trap-bar-deadlift',-.049)
for _s,_i in(('hip-thrust',1),('dumbbell-hip-thrust',1),('banded-hip-thrust',0),('smith-machine-hip-thrust',2),('bench-hip-extension',0),('preacher-curl',1),('towel-biceps-curl',0),('tricep-kickback',1),('lying-rear-lateral-raise',2),('one-arm-dumbbell-row',1),('kettlebell-row',0)): standson(_s,_i)
def higher(sl,d,bar,tower):
    """body, bar and tower are higher by d: room for the platform under the feet"""
    def f(p,s):
        mv=lambda v:(v[0],float(v[1])+d,v[2]); p={**p,'pel':mv(p['pel'])}
        for k in('armL','armR'): p[k]={**p[k],**{x:mv(p[k][x]) for x in('g','w') if x in p[k]}}
        return p
    post(sl,f); _remesh(sl,bar,lambda W:W+[0,d,0]); _remesh(sl,tower,lambda W:np.stack([W[:,0],W[:,1]*(1.+d/2.07),W[:,2]],1))
higher('assisted-chin-up',.135,0,2); higher('assisted-pull-up',.035,0,2)
def apart(slugs,x,until=None):
    """two dumbbells next to each other never go into one another: the hands stay at least x from the middle. until: only this early in the movement"""
    sm=lambda v,w=.012:(v+np.sqrt(v*v+w*w))/2
    def f(p,s):
        p=dict(p); w=1. if until is None else 1.-ease_(min(1.,s/until))
        for k in('armL','armR'):
            if 'g' in p[k]: g=p[k]['g']; a=abs(float(g[0])); p[k]={**p[k],'g':(sg(k[-1])*(a+sm(x-a)*w),g[1],g[2])}
        return p
    post(slugs,f)
apart('dumbbell-close-grip-press',.066); apart('dumbbell-sumo-deadlift',.137); apart('tate-press',.114,.30); apart('dumbbell-lying-triceps-extension',.206,.55)
# ================================================================ to both sides with folded hands: only the body is mirrored, the left fist stays in the right palm all the time
_MX=np.array([-1.,1.,1.]); _MM=np.diag(_MX)
def mirrorpose(p):
    q={k:v for k,v in p.items() if k[:3] not in('arm','leg') and k not in('Rbar',)}
    if 'pel' in p: q['pel']=tuple(np.asarray(p['pel'],float)*_MX)
    for k in('rp','sp','hd'):
        if k in p: a=p[k]; q[k]=(float(a[0]),-float(a[1]),-float(a[2]))
    if 'Rp' in p: q['Rp']=_MM@np.asarray(p['Rp'],float)@_MM
    for a,b in(('legL','legR'),('legR','legL')):
        l=dict(p[a]); 
        if 'k' in l: l['k']=tuple(np.asarray(l['k'],float)*_MX)
        if 'f' in l: A,R,Rt=l['f']; l['f']=(tuple(np.asarray(A,float)*_MX),_MM@np.asarray(R)@_MM,_MM@np.asarray(Rt)@_MM)
        q[b]=l
    return q
def _asfoot(l,sd):
    if 'f' in l: A,R,Rt=l['f']; return np.asarray(A,float),np.asarray(R,float),np.asarray(Rt,float),np.asarray(l.get('k',(0,.3,1.)),float)
    s_=sg(sd); A,R,Rt=rig.foot(sd,s_*l['x'],l.get('z',0.),s_*l.get('yaw',0.),l.get('heel',0.),l.get('toe',0.),l.get('y',0.)); return A,R,Rt,np.asarray(l.get('k',(s_*.05,.3,1.)),float)
def blendpose(a,b,w):
    """halfway between two poses that are nearly the same"""
    if w<=0: return a
    q=dict(a)
    for k in('pel','rp','sp','hd'):
        if k in a: q[k]=tuple(np.asarray(a[k],float)*(1-w)+np.asarray(b[k],float)*w)
    if 'Rp' in a: q['Rp']=a['Rp']@powR(np.asarray(a['Rp']).T@b['Rp'],w)
    for sd in 'LR': (A,R,T_,k),(B,S,U,m)=_asfoot(a['leg'+sd],sd),_asfoot(b['leg'+sd],sd); q['leg'+sd]=dict(f=(tuple(A*(1-w)+B*w),R@powR(R.T@S,w),T_@powR(T_.T@U,w)),k=tuple(nrm(k)*(1-w)+nrm(m)*w))
    return q
def bothsides(sl,arms,keys=96):
    e=BOOK[sl]; f=e.f
    def g(u):
        rig.cur=sl; u=u%1.; s=(1-np.cos(4*np.pi*u))/2; p=_legs2({k:v for k,v in fin(f(s)).items() if k[:3]!='arm'}); m=mirrorpose(p); w=.5*max(0.,1-s/.14)**2; return blendpose(p,m,w) if u<.5 else blendpose(m,p,w)
    e.f=g; e.mode='loop'; e.both=0; e.keys=keys; arms(sl)
bothsides('lateral-lunge',fistinpalm); bothsides('curtsy-lunge',fistinpalm)
# ================================================================ hands on the floor: flat palms, fingers that lie there
def onpalm(sl,sd,over=.25,n=61):
    """a hand that stands on its fingertips comes down onto the palm; the higher it is lifted, the less it changes"""
    e=BOOK[sl]; f=e.f; memo={}; low_=lambda RR,XX:float(_pts(RR,XX,_AIX[sd][1])[:,1].min())
    def g(u):
        rig.cur=sl; p=fin(f(u)); _,RR,XX=look(p)
        if 'y' not in memo:
            def lw_(v): q=fin(f(v)); _,A,B=look(q); return low_(A,B)
            memo['y']=min(lw_(v) for v in np.linspace(0,1,n))-.001
        y0=memo['y']; y=low_(RR,XX); d=y0*(1-ease_(min(1.,max(0.,(y-y0-.001)/over))))
        if d<2e-4: return p
        W=XX[IX['hd'+sd]]-[0,d,0]; S,E=XX[IX['ua'+sd]],XX[IX['fa'+sd]]; a=p.get('arm'+sd,{}); return {**p,'arm'+sd:{k:v for k,v in a.items() if k in('curl','thumb','cl','auto')}|dict(w=tuple(W),Rh=RR[IX['hd'+sd]],e=tuple(nrm(E-(S+XX[IX['hd'+sd]])/2)))}
    e.f=g
put('kettlebell-turkish-get-up',R=F_(.35,44.)); onpalm('kettlebell-turkish-get-up','R'); armfloor('kettlebell-turkish-get-up','R')
put('worlds-greatest-stretch',F_(.4,44.)); armfloor('worlds-greatest-stretch'); armfloor('sprawl bird-dog')
def handup(slugs,who,allow):
    """the wrist goes up so far that the fingers, which reach a little lower than the palm, stay over the floor"""
    soft_=lambda x,w=.008:(x+np.sqrt(x*x+w*w))/2
    def f(p,s):
        _,RR,XX=look(p); q=dict(p)
        for sd in who:
            d=soft_(-allow-lowest(RR,XX,PIX['hand'+sd]))
            if d<3e-4: continue
            S,E,W=XX[IX['ua'+sd]],XX[IX['fa'+sd]],XX[IX['hd'+sd]]; q['arm'+sd]={k:v for k,v in p.get('arm'+sd,{}).items() if k in('curl','thumb','cl','auto')}|dict(w=tuple(W+[0,d,0]),Rh=RR[IX['hd'+sd]],e=tuple(nrm(E-(S+W)/2)))
        return q
    post(slugs,f)
handup('side-plank-rotation','R',.018); handup('heel-tap','LR',.006)
for _ in range(2): rest('prone-i-raise prone-t-raise prone-w-raise prone-y-raise','trunk hips thigh',deep=.008); pronelegs('prone-i-raise prone-t-raise prone-w-raise prone-y-raise')
handup('superman','LR',.024); rest('kettlebell-turkish-get-up','kneeR shinR',deep=.002,free=True)
# ================================================================ elbow to the opposite knee: the trunk turns towards the knee that comes up, the elbow comes forward and down to it
import moves_body as MB_, bodyhand as BH_
def _headr(sl,sd,H=None):
    H=H or MB_.HD_BACK; sx=sg(sd); mir=np.array([sx,1,1]); p0=np.array(H['pt'],float)*mir; n=BH_.spot(p0)[3]*mir; fr=MB_.frame_; f0=fr(n,H['want'])[1]*mir; tn=1 if np.cross(n*mir,f0)@(fr(n,H['want']+10)[1]*mir)>0 else -1
    return BH_.place(sl,sd,'head',p0,f0,[(x-H['want'])*tn for x in H['spins']],H['e'],eb=1,hb=H['at'],cl=(0,0),sws=range(-60,61,12),side=(1.,0.,0.,-1.),start=H['start'],most=H['most'],lift0=-.001)[1]
def headelbows(sl,way,far=(1,.05,-.10),near=(.25,-.95,.95)):
    """hands stay on the back of the head; way(u) -> how far the elbows have come forward to a knee, left and right (0..1)"""
    r={sd:_headr(sl,sd) for sd in 'LR'}; put(sl,**{sd:touch(on='body',at=MB_.HD_BACK['at'][0],tilt=MB_.HD_BACK['at'][1],side=(1.,0.,0.,-1.),start=MB_.HD_BACK['start'],most=MB_.HD_BACK['most'],thumb=MB_.HD_BACK['th'],still=True) for sd in 'LR'})
    def f(p,s):
        q=bare(p); was=rig.lite; rig.lite=True; RR,XX=rig.pose(settle(q)); rig.lite=was; w=dict(zip('LR',way(s)))
        for sd in 'LR': q['arm'+sd]=BH_.armof(sd,RR,XX,r[sd],tuple(_dirs(far,(.75,-.35,.75),near,w[sd])*1.),1,(0,0))
        return q
    post(sl,f)
def _halves(u): k=np.sin(2*np.pi*u); return ease_(max(0.,k)),ease_(max(0.,-k))
_KE=dict(bend=50.,turn=38.,side=-15.,ab=10.,F=102.,B=94.,hx=16.,hz=8.)
def rising(p,sd,w,plant,goal):
    """a leg between a foot that stands somewhere and a pose in the air: thigh and knee turn evenly from one to the other"""
    if w<=0: return dict(plant)
    sx=sg(sd); o='R' if sd=='L' else 'L'; M=[]
    for l in(plant,goal): q={k:v for k,v in p.items() if k!='leg'}; q['leg'+sd]=dict(l); q.setdefault('leg'+o,dict(l,**({'k':(-l['k'][0],*l['k'][1:])} if 'k' in l else {}))); _,RR,XX=look(q); M.append((XX[IX['th'+sd]],XX[IX['ca'+sd]],XX[IX['ft'+sd]],RR[IX['ft'+sd]],RR[IX['to'+sd]]))
    (H,K0,A0,F0,T0),(H1,K1,A1,F1,T1)=M; l1,l2=np.linalg.norm(K0-H),np.linalg.norm(A0-K0); an=lambda v:np.degrees(np.arctan2(v[2],-v[1])); turn_=lambda a,b:a+((b-a+180)%360-180)*w
    f=turn_(an(K0-H),an(K1-H1)); g=turn_(an(A0-K0),an(A1-K1)); x=(K0-H)[0]*(1-w)+(K1-H1)[0]*w; r=np.sqrt(max(1e-6,l1*l1-x*x)); K=H+[x,-r*np.cos(rad(f)),r*np.sin(rad(f))]; y=(A0-K0)[0]*(1-w)+(A1-K1)[0]*w; r=np.sqrt(max(1e-6,l2*l2-y*y)); A=K+[y,-r*np.cos(rad(g)),r*np.sin(rad(g))]
    return dict(f=(tuple(A),F0@powR(F0.T@F1,w),T0@powR(T0.T@T1,w)),k=tuple(K-(H+A)/2))
def ske5(u,c=_KE):
    L_,R_=_halves(u); v=L_+R_; d=L_-R_; p=dict(pel=(-.05*d,1.004-.006*v,.012),rp=(0,0,0),sp=(c['bend']*v,c['side']*d,c['turn']*d),hd=(c['hx']*v,0,c['hz']*d)); st={k:dict(x=.10,z=.02,y=0.,yaw=6,k=(sg(k)*.08,.9,1)) for k in 'LR'}
    p.update({'leg'+k:st[k] for k in 'LR'}); return {**p,**{'leg'+k:rising(p,k,w,st[k],dict(fk=(c['F'],c['ab'],0),kn=c['B'],an=12)) for k,w in(('L',L_),('R',R_))}}
renew('standing-knee-to-elbow',ske5); headelbows('standing-knee-to-elbow',lambda u:_halves(u)[::-1])
cam('standing-knee-to-elbow',-12,7)
def bicyc3(u):
    """one elbow to the other knee while the other leg goes long; the shoulders stay up all the time"""
    k=np.sin(2*np.pi*u); a=np.sign(k)*ease_(min(1.,abs(k)))*.5+k*.5; p=dict(pel=(0,.1,0),rp=(-82,0,0),sp=(40.+7.*abs(a)**1.5,17.*a,-34.*a),hd=(16,0,-10.*a),**CURLW)
    for sd,sx,w in(('L',1,-a),('R',-1,a)): v=(w+1)/2; p['leg'+sd]=dict(fk=(28+82*v,3+7*v*v,0),kn=12+106*v,an=-20+8*v)
    return p
def _pull1(u): k=np.sin(2*np.pi*u); return max(0.,k)**1.4,max(0.,-k)**1.4
renew('bicycle-crunch',bicyc3); headelbows('bicycle-crunch',_pull1,near=(.2,-1.,.6)); rest('bicycle-crunch')
def cross3(u):
    """from the floor: one elbow and the other knee meet over the belly, the other foot stays on the floor"""
    L_,R_=_halves(u); v=L_+R_; d=L_-R_; p=dict(pel=(0,.112,0),rp=(-90+8*v,0,0),sp=(53*v,18*d,-34*d),hd=(8+10*v,0,-12*d),**CURLW); st={k:dict(KBN,k=(sg(k)*KBN['k'][0],*KBN['k'][1:])) for k in 'LR'}
    p.update({'leg'+k:st[k] for k in 'LR'}); return {**p,**{'leg'+k:rising(p,k,w,st[k],dict(fk=(103,9,0),kn=118,an=-8)) for k,w in(('L',R_),('R',L_))}}
renew('cross-body-crunch',cross3); headelbows('cross-body-crunch',_halves,near=(.2,-1.,.6)); rest('cross-body-crunch','trunk hips')
cam('bicycle-crunch cross-body-crunch',-86,56)
cam('crunch vertical-leg-crunch',-72,30)
# ================================================================ as deep as the steps say
def deeper(slugs,dy,dz=0.,rp=0.,power=2.,n=33,hands=True):
    """the deeper the hips already are, the more they go down by up to dy; hands that belong to the trunk go along"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def g(u,f=f,sl=sl,memo=memo,e=e):
            rig.cur=sl; p=fin(f(u))
            if not memo: y=[float(fin(f(v))['pel'][1]) for v in (np.arange(n)/n if e.mode=='loop' else np.linspace(0,1,n))]; memo['a'],memo['b']=max(y),min(y)
            w=max(0.,(memo['a']-float(p['pel'][1]))/(memo['a']-memo['b']))**power; d=np.array([0,-dy*w,dz*w]); p=dict(p); p['pel']=tuple(np.asarray(p['pel'],float)+d)
            if rp: r=p.get('rp',(0,0,0)); p['rp']=(r[0]+rp*w,*r[1:]); p.pop('Rp',None)
            for k in('armL','armR') if hands else():
                a=p.get(k)
                if a: p[k]={**a,**{x:tuple(np.asarray(a[x],float)+d) for x in('g','w') if x in a}}
            for k in('bar','kc','pc','dbk') if hands else():
                if k in p: p[k]=tuple(np.asarray(p[k],float)+d)
            return p
        e.f=g
deeper('shrimp-squat weighted-shrimp-squat advanced-shrimp-squat',.086); deeper('bulgarian-split-squat bodyweight-bulgarian-split-squat barbell-single-leg-split-squat',.066); deeper('smith-machine-bulgarian-split-squat',.112)
deeper('forward-lunge barbell-lunge dumbbell-forward-lunge dumbbell-contralateral-lunge reverse-lunge barbell-reverse-lunge dumbbell-reverse-lunge kettlebell-reverse-lunge',.026); deeper('deficit-reverse-lunge',.045); deeper('smith-machine-reverse-lunge',.016); deeper('barbell-hack-squat',.10,-.075)
# ================================================================ good morning on the rails: the feet stand a little behind the bar, so the hips can go back until the trunk is almost level
from moves_hand import SGM0,SGM1
from moves_touch import onback
from moves_smooth import tallen
renew('smith-good-morning',rep(up(SGM0,leg=dict(z=-.22),rp=(7,0,0),hd=(-4,0,0)),up(SGM1,leg=dict(z=-.22),rp=(74,0,0),pel=(0,.948,0),hd=(-20,0,0)))); onback('smith-good-morning',True); __import__('moves_hand').legcap('smith-good-morning',9,how='y')
# ================================================================ pulled up until the chin is over the bar (towels and rings: until the hands are at the chest)
def rise(slugs,dy,dz=0.,power=2.,n=33):
    """the higher the hips already are, the more they go up by up to dy and back by dz; the hands stay where they hold"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def g(u,f=f,sl=sl,memo=memo,e=e):
            rig.cur=sl; p=fin(f(u))
            if not memo: y=[float(fin(f(v))['pel'][1]) for v in (np.arange(n)/n if e.mode=='loop' else np.linspace(0,1,n))]; memo['a'],memo['b']=max(y),min(y)
            w=max(0.,(float(p['pel'][1])-memo['b'])/(memo['a']-memo['b']))**power; return {**p,'pel':tuple(np.asarray(p['pel'],float)+[0,dy*w,dz*w])}
        e.f=g
def gripby(slugs,dx,dy=0.):
    """hands further apart (left-hand numbers); the body goes up a little where the arms get longer for that"""
    post(slugs,lambda p,s:{**p,'pel':tuple(np.asarray(p['pel'],float)+[0,dy,0]),**{'arm'+k:{**p['arm'+k],**{x:tuple(np.asarray(p['arm'+k][x],float)+[sg(k)*dx,0,0]) for x in('g','w') if x in p['arm'+k]}} for k in 'LR'}})
gripby('chin-up weighted-chin-up',.045,.004); gripby('ring-chin-up',.060,.020); gripby('archer-pull-up',.038,.026)
rise('chin-up weighted-chin-up',.090); rise('assisted-chin-up',.080); rise('ring-chin-up',.080); rise('ring-pull-up',.080,-.020); rise('towel-pull-up',.105,-.060); rise('archer-pull-up',.080,-.045); cam('chin-up weighted-chin-up ring-chin-up',-15,4)
def archer():
    """the arm that does not pull stays long all the way: the body swings around that hand"""
    e=BOOK['archer-pull-up']; f=e.f; memo={}
    def g(u):
        rig.cur='archer-pull-up'; p=fin(f(u)); k='R' if u%1.<.5 else 'L'; L=lambda q:(lambda X:float(np.linalg.norm(X[IX['ua'+k]]-X[IX['hd'+k]])))(look(q)[2])
        if 'L' not in memo: q=fin(f(0.)); X=look(q)[2]; memo['L']=float(np.linalg.norm(X[IX['uaR']]-X[IX['hdR']]))
        mk=lambda x:{**p,'pel':(x,*p['pel'][1:])}; a=float(p['pel'][0]); s_=1. if k=='R' else -1.; b=a+s_*.02
        def gap(x): _,_,X=look(mk(x)); S=X[IX['ua'+k]]; W=np.asarray(memo['W'+k]) if 'W'+k in memo else X[IX['hd'+k]]; return float(np.linalg.norm(S-W))-memo['L']
        ga,gb=gap(a),gap(b)
        for _ in range(7):
            if abs(gb)<3e-4 or abs(gb-ga)<1e-9: break
            c=b-gb*(b-a)/(gb-ga); c=min(max(c,-.62),.62); a,ga,b=b,gb,c; gb=gap(b)
        return mk(b)
    e.f=g
archer()
# ---------------------------------------------------------------- dips: until the upper arms are nearly level
deeper('weighted-bench-dip bench-dip chair-dip triceps-dip',.044,hands=False); deeper('assisted-dip',.055,hands=False)
# ---------------------------------------------------------------- upright rows: until the elbows are as high as the shoulders
def handsup(slugs,dy,dz=0.,power=1.6,n=33):
    """the higher the hands already are, the more they go up by up to dy; a bar in the hands goes along"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}; hy=lambda p:float((p['armL'].get('g') if 'g' in p['armL'] else p['armL']['w'])[1])
        def g(u,f=f,sl=sl,memo=memo,e=e,hy=hy):
            rig.cur=sl; p=fin(f(u))
            if not memo: y=[hy(fin(f(v))) for v in (np.arange(n)/n if e.mode=='loop' else np.linspace(0,1,n))]; memo['a'],memo['b']=max(y),min(y)
            w=max(0.,(hy(p)-memo['b'])/(memo['a']-memo['b']))**power; d=np.array([0,dy*w,dz*w]); p=dict(p)
            if 'bar' in p: p['bar']=tuple(np.asarray(p['bar'],float)+d)
            for k in('armL','armR'): p[k]={**p[k],**{x:tuple(np.asarray(p[k][x],float)+d) for x in('g','w') if x in p[k]}}
            return p
        e.f=g
handsup('upright-row smith-upright-row',.075); handsup('dumbbell-upright-row',.068); handsup('band-upright-row',.085); handsup('cable-upright-row',.105)
# ================================================================ hip thrust: from sitting on the floor with the shoulder blades on the edge of the bench up to a level body; the back lies on the bench all the time
_BACKPTS=np.concatenate([PIX['trunk'],PIX['shoulderL'],PIX['shoulderR']])
def onbench(sl,i,kind,A=-40.,B=-96.,at_=.0,n=25):
    e=BOOK[sl]; f=e.f; h,m=e.gear[i]; R,t=h(e.solve(0.)); Q=m.V@np.asarray(R).T+np.asarray(t); yt=float(Q[:,1].max()); zf=float(Q[Q[:,1]>yt-.09][:,2].max()); memo={}
    def turned_(u):
        p=fin(f(u)); r0=float(p['rp'][0]); r1=A+(B-A)*u; q=dict(p); q['rp']=(r1,*p['rp'][1:]); q['hd']=(p['hd'][0]-10.*(1-u),*p['hd'][1:]); q.pop('Rp',None); return p,q,r1-r0
    def place_(u):
        rig.cur=sl; _,q,_=turned_(u); _,RR,XX=look(q); P=_pts(RR,XX,_BACKPTS); P=P[np.abs(P[:,0])<.46]; s5,pe=XX[IX['sp5']],XX[IX['pelvis']]; t_=nrm((s5-pe)*[0,1,1]); n_=np.array([0,-t_[2],t_[1]]); lo,hi=.02,.22
        for _ in range(22):
            m_=(lo+hi)/2; D=np.array([0,yt,zf])+t_*at_+n_*m_-s5*[0,1,1]; d=np.maximum(P[:,1]+D[1]-yt,P[:,2]+D[2]-zf).min(); lo,hi=(m_,hi) if d<-.004 else (lo,m_)
        D=np.array([0,yt,zf])+t_*at_+n_*(lo+hi)/2-s5*[0,1,1]; return np.asarray(q['pel'],float)+D
    def g(u):
        rig.cur=sl
        if 'c' not in memo: us=np.linspace(0,1,n); memo['c']=_CS(us,np.array([place_(float(v)) for v in us]),bc_type='natural')
        p,q,dr=turned_(u); c0=np.asarray(p['pel'],float); c1=memo['c'](min(1.,max(0.,u))); q['pel']=tuple(c1)
        if kind=='bar':
            b=c1+Rx(dr*.55)@(np.asarray(p['bar'],float)-c0); d=b-np.asarray(p['bar'],float); q['bar']=tuple(b); 
            for k in('armL','armR'): q[k]={**p[k],**{x:tuple(np.asarray(p[k][x],float)+d) for x in('g','w') if x in p[k]}}
        elif kind=='body':
            M=Rx(dr)
            for k in('armL','armR'): a=dict(p[k]); a.update({x:tuple(c1+M@(np.asarray(a[x],float)-c0)) for x in('g','w') if x in a}); a.update({x:tuple(M@np.asarray(a[x],float)) for x in('lat','fd','e') if x in a and not a.get('ec')}); a.update({'Rh':M@np.asarray(a['Rh'])} if 'Rh' in a else {}); q[k]=a
        return q
    e.f=g
onbench('hip-thrust',1,'bar'); onbench('smith-machine-hip-thrust',2,'bar'); onbench('dumbbell-hip-thrust',1,'body'); onbench('banded-hip-thrust',0,'body'); onbench('bench-hip-extension',0,'none')
# ---------------------------------------------------------------- the bar rests in the bend of the hips; in the smith machine it goes straight up and down
_LAPPTS=np.concatenate([PIX['trunk'],PIX['hips'],PIX['thighL'],PIX['thighR']])
def onhips(slugs,r=.022,straight=None,n=25):
    for sl in slugs.split():
        __import__('stage').OFFS.pop(sl,None)
        e=BOOK[sl]; f=e.f; memo={}
        def place(u,f=f,sl=sl,e=e):
            rig.cur=sl; p=fin(f(u)); _,RR,XX=look(p); P=_pts(RR,XX,_LAPPTS); P=P[np.abs(P[:,0])<.27][:,1:]; h,w_=_bend(RR,XX)
            if straight is None: at=lambda d:h+w_*d
            else: at=lambda d:np.array([d,straight])
            lo,hi=(.02,.40) if straight is None else (float(p['bar'][1])-.12,float(p['bar'][1])+.14)
            for d in np.linspace(hi,lo,120):
                if np.hypot(*(P-at(d)).T).min()<r: break
            lo,hi=d,d+(hi-lo)/119.
            for _ in range(14): m_=(lo+hi)/2; lo,hi=(m_,hi) if np.hypot(*(P-at(m_)).T).min()<r else (lo,m_)
            return at((lo+hi)/2)
        def g(u,f=f,sl=sl,memo=memo,place=place):
            rig.cur=sl
            if 'c' not in memo:
                us=np.linspace(0,1,n); Y=np.array([place(float(v)) for v in us]); K=np.array([.25,.5,.25])
                for _ in range(2): Y[1:-1]=K[0]*Y[:-2]+K[1]*Y[1:-1]+K[2]*Y[2:]
                memo['c']=_CS(us,Y,bc_type='natural')
            p=dict(fin(f(u))); b=np.asarray(p['bar'],float); q=np.array([b[0],*memo['c'](min(1.,max(0.,u)))]); d=q-b; p['bar']=tuple(q)
            for k in('armL','armR'): p[k]={**p[k],**{x:tuple(np.asarray(p[k][x],float)+d) for x in('g','w') if x in p[k]}}
            return p
        e.f=g
def _bend(RR,XX):
    """the middle between the belly and the front of the thighs, seen from the hips"""
    h=(XX[IX['thL']]+XX[IX['thR']])/2; t=nrm((XX[IX['sp5']]-h)*[0,1,1]); l=nrm(((XX[IX['caL']]+XX[IX['caR']])/2-h)*[0,1,1]); a,b=np.arctan2(t[2],t[1]),np.arctan2(l[2],l[1]); b=b+2*np.pi if b<a else b; m=(a+b)/2; return h[1:],np.array([np.cos(m),np.sin(m)])
onhips('hip-thrust barbell-glute-bridge'); onhips('smith-machine-hip-thrust',straight=.060)
_h,_m=BOOK['smith-machine-hip-thrust'].gear[1]; BOOK['smith-machine-hip-thrust'].gear[1]=(fixed((0,0,.060)),_m)
# the dumbbell lies in the bend of the hips, not on the belly
def dbinlap(slugs,r=.066,w=.190,n=25):
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def place(u,f=f,sl=sl):
            rig.cur=sl; _,RR,XX=look(fin(f(u))); P=_pts(RR,XX,_LAPPTS); O=P[(np.abs(P[:,0])<w)&(np.abs(P[:,0])>.095)][:,1:]; I=P[np.abs(P[:,0])<.09][:,1:]; h,d_=_bend(RR,XX); near=lambda d:min(np.hypot(*(O-(h+d_*d)).T).min(),np.hypot(*(I-(h+d_*d)).T).min()+.042)
            d=next((x for x in np.linspace(.45,.02,130) if near(x)<r),.02); lo,hi=d,d+.0034
            for _ in range(12): m_=(lo+hi)/2; lo,hi=(m_,hi) if near(m_)<r else (lo,m_)
            return h+d_*(lo+hi)/2
        def g(u,f=f,sl=sl,memo=memo,place=place):
            rig.cur=sl
            if 'c' not in memo:
                us=np.linspace(0,1,n); Y=np.array([place(float(v)) for v in us])
                for _ in range(2): Y[1:-1]=.25*Y[:-2]+.5*Y[1:-1]+.25*Y[2:]
                memo['c']=_CS(us,Y,bc_type='natural')
            p=dict(fin(f(u))); _,RR,XX=look(p); R=RR[IX['pelvis']]; c=np.array([0.,*memo['c'](min(1.,max(0.,u)))]); p['dbc']=tuple(c)
            for k,sx in(('armL',1),('armR',-1)): p[k]={**p[k],'g':tuple(c+R@V3(sx*.206,.010,0))}
            return p
        e.f=g; e.gear=[((lambda c:(c.rot('pelvis'),np.asarray(c.p['dbc'],float))),m) if i==0 else (h,m) for i,(h,m) in enumerate(e.gear)]
dbinlap('dumbbell-hip-thrust dumbbell-glute-bridge')
# ================================================================ elbows that stay where they are: the upper arm keeps its place and only the forearm swings
def updir(sx,fwd,out): f_,o=rad(fwd),rad(out); return np.array([sx*np.sin(o),np.cos(o)*np.cos(f_),np.cos(o)*np.sin(f_)])
def armnow(p,XX,sd):
    """how the arm stands: upper arm forward from straight up, out to its side, and the bend of the elbow"""
    S,E_,W=XX[IX['ua'+sd]],XX[IX['fa'+sd]],XX[IX['hd'+sd]]; a,b=nrm(E_-S),nrm(W-E_); return deg(np.arctan2(a[2],a[1])),deg(np.arcsin(np.clip(a[0]*sg(sd),-1,1))),deg(np.arccos(np.clip(a@b,-1,1)))
def pin(slugs,fwd=None,out=None,flex=(None,None),who='LR',x=None,drift=8.,sign=None,straightout=None):
    """fwd, out, flex: (at s=0, at s=1); what is not given comes from the move as it was"""
    _S=__import__('stage')
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}; _S.SWING.pop(sl,None); _S.OFFS.pop(sl,None); l1,l2=rig.arm['L']['l1'],rig.arm['L']['l2']
        def plan(sd,f=f,sl=sl,memo=memo):
            if sd in memo: return memo[sd]
            rig.cur=sl; A=[]
            for v in(0.,1.): p=fin(f(v)); _,RR,XX=look(p); A.append((armnow(p,XX,sd),XX.copy(),np.asarray(p['arm'+sd]['g'],float)))
            fl=[A[k][0][2] if flex[k] is None else flex[k] for k in(0,1)]; k0=int(fl[1]>fl[0])                        # k0: the bent end
            if fwd is None:
                a,b=A[0][0][0],A[1][0][0]; b=a+(b-a+180)%360-180; m,h=(a+b)/2,max(-drift/2,min(drift/2,(b-a)/2)); fw=(m-h,m+h)
            else: fw=fwd
            o=list(out) if out is not None else [A[0][0][1],A[1][0][1]]
            if straightout is None:
                k=1-k0; S=A[k][1][IX['ua'+sd]]; off=A[k][2]-A[k][1][IX['hd'+sd]]; gx=A[k][2][0] if x is None else x[k]*sg(sd); o[k]=deg(np.arcsin(np.clip((gx-off[0]-S[0])*sg(sd)/(l1+l2),-.9,.9)))
            else: o[1-k0]=straightout
            XX=A[k0][1]; U=nrm(XX[IX['fa'+sd]]-XX[IX['ua'+sd]]); w=nrm(XX[IX['hd'+sd]]-XX[IX['fa'+sd]]); sn=np.sign(U[1]*w[2]-U[2]*w[1]) if sign is None else sign
            memo[sd]=(fw,o,fl,sn); return memo[sd]
        def g(s,f=f,sl=sl,plan=plan):
            rig.cur=sl; pl={sd:plan(sd) for sd in who}; p=dict(fin(f(s))); g0={sd:np.asarray(p['arm'+sd]['g'],float) for sd in who}
            for sd in who: a=dict(p['arm'+sd]); a.pop('ec',None); a.pop('sw',None); p['arm'+sd]=a
            for it in range(7):
                _,RR,XX=look(p); p=dict(p)
                for sd in who:
                    fw,o,fl,sn=pl[sd]; sx=sg(sd); a=dict(p['arm'+sd]); S=XX[IX['ua'+sd]]; off=np.asarray(a['g'],float)-XX[IX['hd'+sd]]; ph=fl[0]+(fl[1]-fl[0])*s; U=updir(sx,fw[0]+(fw[1]-fw[0])*s,o[0]+(o[1]-o[0])*s); E_=S+l1*U
                    gx=g0[sd][0] if x is None else sx*(x[0]+(x[1]-x[0])*s); cx=np.clip((gx-off[0]-E_[0])/l2,-.95,.95); r_=np.sqrt(1-cx*cx); m=np.hypot(U[1],U[2]); be=np.arctan2(U[2],U[1]); c=np.clip((np.cos(rad(ph))-U[0]*cx)/(m*r_),-1,1); th=be+sn*np.arccos(c)
                    w=np.array([cx,r_*np.cos(th),r_*np.sin(th)]); W=E_+l2*w; a['g']=W+off; k=E_-S-nrm(W-S)*((E_-S)@nrm(W-S)); a['e']=tuple(nrm(k)); p['arm'+sd]=a
            if 'bar' in p and len(who)>1: d=sum(np.asarray(p['arm'+sd]['g'],float)-g0[sd] for sd in who)/2*[0,1,1]; p['bar']=tuple(np.asarray(p['bar'],float)+d)
            if 'kc' in p: p['kc']=tuple(np.asarray(p['kc'],float)+sum(np.asarray(p['arm'+sd]['g'],float)-g0[sd] for sd in who)/len(who)*[0,1,1])
            return p
        e.f=g
def recup(sl,k=0.,R_=.066,half=.085,tau=30,phi=48,back=(0,0,-1.)):
    """the dumbbell held by its upper plate hangs straight down (k: how much it leans with the forearms)"""
    def f(p,s):
        p=fin(p); _,RR,XX=look(p); d=nrm(((XX[IX['hdL']]+XX[IX['hdR']])-(XX[IX['faL']]+XX[IX['faR']]))*[0,1,1]); c=np.asarray(p['kc'],float)+np.asarray(p['kR'],float)[:,0]*half; A=nrm(UP_*(1-k)+d*k); o,M=cup(c,A,V3(*back),R_,phi=phi,tau=tau); q={**p,'kc':tuple(c-A*half),'kR':M}
        for sd in 'LR': q['arm'+sd]={**o['arm'+sd],'e':p['arm'+sd]['e']}
        return q
    post(sl,f)
for _sl,_a in(('single-dumbbell-skullcrusher',((-38,-20),(4,0),(99,8))),('dumbbell-overhead-tricep-extension',((6,0),(4,0),(127,8)))): pin(_sl,*_a); recup(_sl); pin(_sl,*_a)
pin('cable-incline-triceps-extension',(-12,-6),(8,0),(113,7)); pin('kettlebell-overhead-triceps-extension',(5,0),(16,0),(128,8))
pin('single-arm-cable-pushdown',(176,177),(8,4),(112,7),who='L'); pin('tricep-pushdown',(174,177),(9,0),(108,7)); pin('single-arm-dumbbell-tricep-extension',(5,0),(14,3),(135,7),who='L',x=(.10,.215))
_KBw=lambda c:(lambda F:(lambda t:nrm(np.array([0,-np.cos(rad(8+32*t)),-np.sin(rad(8+32*t))])))(min(1.,max(0.,(F[1]+.55)/1.5))))(nrm((c.bone('hdL')+c.bone('hdR'))-(c.bone('faL')+c.bone('faR'))))
def _kbhang(c): d=_KBw(c); return np.stack([np.array([1.,0,0]),-d,np.cross([1.,0,0],-d)],1),(c.grip('L')+c.grip('R'))/2*[0,1,1]-d*.010
_h,_m=BOOK['kettlebell-overhead-triceps-extension'].gear[0]; BOOK['kettlebell-overhead-triceps-extension'].gear[0]=(_kbhang,_m)
cam('dumbbell-overhead-tricep-extension single-arm-dumbbell-tricep-extension',-122,10); cam('kettlebell-overhead-triceps-extension',-116,10)
pin('barbell-behind-head-triceps-extension',(-34,-24),(2,0),(119,8)); pin('barbell-seated-overhead-triceps-extension',(-1,2),(10,0),(132,8)); pin('barbell-incline-triceps-extension',(-25,-18),(4,0),(130,8)); pin('cable-lying-triceps-extension',(-22,-12),(8,0),(126,8)); pin('skull-crusher',(-18,-12),(4,0),(128,8)); pin('decline-close-grip-skull-press',(-16,-11),(4,0),(130,8))
pin('spider-curl',flex=(8,133)); pin('concentration-curl',flex=(8,131),who='L'); pin('cable-kneeling-concentration-extension',(176,176),(6,5),(138,8),who='L')
_ez=__import__('moves_fine').ez; _ez('spider-curl',True); _ez('skull-crusher barbell-behind-head-triceps-extension barbell-incline-triceps-extension decline-close-grip-skull-press barbell-seated-overhead-triceps-extension',False)
reach('dumbbell-close-grip-press',8,how='pair'); legcap('wall-push-up',5,mode='flat'); reach('wall-push-up',7,how='toes'); legcap('wall-push-up',5,mode='flat'); reach('reverse-grip-lat-pulldown',9,how='pair')
def pinned(sl,sd,fw,ot,fl,gx,sn=-1.):
    """one arm over a whole loop: every value is a function of the moment u; sn=-1 swings the forearm up in front of the body"""
    _S=__import__('stage'); _S.SWING.pop(sl,None); _S.OFFS.pop(sl,None); e=BOOK[sl]; f=e.f; l1,l2=rig.arm['L']['l1'],rig.arm['L']['l2']; sx=sg(sd)
    def g(u):
        rig.cur=sl; p=dict(fin(f(u))); a=dict(p['arm'+sd]); a.pop('ec',None); a.pop('sw',None); p['arm'+sd]=a; U=updir(sx,fw(u),ot(u)); ph=rad(fl(u))
        for it in range(7):
            _,RR,XX=look(p); p=dict(p); a=dict(p['arm'+sd]); S=XX[IX['ua'+sd]]; off=np.asarray(a['g'],float)-XX[IX['hd'+sd]]; E_=S+l1*U; cx=np.clip((sx*gx(u)-off[0]-E_[0])/l2,-.95,.95); lim=np.sin(ph)*np.hypot(U[1],U[2])*.985; c0=np.cos(ph)*U[0]; cx=c0+np.clip(cx-c0,-lim,lim)
            r_=np.sqrt(1-cx*cx); m=np.hypot(U[1],U[2]); th=np.arctan2(U[2],U[1])+sn*np.arccos(np.clip((np.cos(ph)-U[0]*cx)/(m*r_),-1,1)); W=E_+l2*np.array([cx,r_*np.cos(th),r_*np.sin(th)]); a['g']=W+off; k=E_-S-nrm(W-S)*((E_-S)@nrm(W-S)); a['e']=tuple(nrm(k)); p['arm'+sd]=a
        return p
    e.f=g
_vL,_vR=(lambda u:max(0.,np.sin(2*np.pi*u))**1.2),(lambda u:max(0.,-np.sin(2*np.pi*u))**1.2)
for _s in('ball-seated-curl','ball-curl-leg-raised-alternating'):
    for _k,_v in(('L',_vL),('R',_vR)): pinned(_s,_k,(lambda v:lambda u:181-5*v(u))(_v),(lambda v:lambda u:9+3*v(u))(_v),(lambda v:lambda u:8+122*v(u))(_v),(lambda v:lambda u:.302-.03*v(u))(_v))
pin('ball-curl-leg-raised',(181,176),(9,12),(8,130),x=(.302,.272)); pin('machine-triceps-extension',flex=(122,8))
# ================================================================ bodies that stay one straight line from the ankles to the shoulders
def rigid(slugs,hip=5.,knee=5.,pick=None):
    a_,b_=rig.leg['L']['l1'],rig.leg['L']['l2']; dr=lambda f_:np.array([0,np.cos(rad(f_)),np.sin(rad(f_))]); an=lambda v:deg(np.arctan2(v[2],v[1]))
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f
        def g(u,f=f,sl=sl):
            rig.cur=sl; p=fin(f(u))
            if pick is not None and pick(u)<=0: return p
            _,RR,XX=look(p); m=lambda j:(XX[IX[j+'L']]+XX[IX[j+'R']])/2*[0,1,1]; A,H,S=m('ft'),m('th'),m('ua'); t=np.linalg.norm(S-H); d0=an(S-A); fs=d0
            for _ in range(6): v=b_*dr(fs)+a_*dr(fs-knee)+t*dr(fs-knee+hip); fs+=d0-an(v)
            H2=A+b_*dr(fs)+a_*dr(fs-knee); dp=(fs-knee+hip)-an(S-H); dp=(dp+180)%360-180; w=1. if pick is None else pick(u); q=turnb(p,XX,H,rad(dp)*w); q['pel']=tuple(np.asarray(q['pel'],float)+(H2-H)*w); return q
        e.f=g
_ROWS='inverted-row weighted-inverted-row wide-inverted-row ring-row incline-row ring-face-pull ring-bicep-curl ring-push-up'
rigid(_ROWS); reach(_ROWS,6,how='toes'); rigid(_ROWS)
def feetaway(slugs,el=5.,n=13,at=None):
    """both feet stand further from the hands, by the same amount all the time, until the legs are straight"""
    a_,b_=rig.leg['L']['l1'],rig.leg['L']['l2']; T=float(np.sqrt(a_*a_+b_*b_+2*a_*b_*cos(rad(el))))
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def mv(p,d):
            p=dict(p)
            for k in('legL','legR'): l=dict(p[k]); l.update({'f':(tuple(np.asarray(l['f'][0],float)+[0,0,d]),*l['f'][1:])} if 'f' in l else {'z':l['z']+d}); p[k]=l
            return p
        def g(u,f=f,sl=sl,memo=memo,mv=mv):
            rig.cur=sl
            if 'd' not in memo:
                P=[]
                for v in (np.linspace(0,1,n) if at is None else at): _,_,XX=look(fin(f(v))); P+=[XX[IX['ft'+k]]-XX[IX['th'+k]] for k in 'LR']
                P=np.array(P); sn=np.sign(P[:,2].mean()); lo,hi=-.05,.30
                for _ in range(30): m=(lo+hi)/2; lo,hi=(lo,m) if np.linalg.norm(P+[0,0,sn*m],axis=1).max()>T else (m,hi)
                memo['d']=sn*(lo+hi)/2
            return mv(fin(f(u)),memo['d'])
        e.f=g
feetaway('plank-arm-reach'); feetaway('t-push-up',at=(0.,.5))
def tline(sl='t-push-up',hip=5.):
    """the T push-up: one straight line from the ankles to the shoulders all the time, the arm that carries the body is straight whenever the chest is up"""
    from moves_form import _tang
    e=BOOK[sl]; f=e.f; a_,b_=rig.leg['L']['l1'],rig.leg['L']['l2']; T=float(np.sqrt(a_*a_+b_*b_+2*a_*b_*cos(rad(5.)))); T5=rch(5); an=lambda v:np.arctan2(v[2],v[1])
    def g(u):
        rig.cur=sl; p=fin(f(u)); h=(u*2)%1; t=abs(_tang(u))/62.; k=1 if u%1.<.5 else -1; sup='LR' if h<.43 else 'R' if k>0 else 'L'; sup=[x for x in sup if 'g' in p['arm'+x] and 'J' not in p['arm'+x]] or ['L']
        i0,_,_=look(p); want=T5 if h>=.42 else min(T5,float(np.mean([i0['arm'+x] for x in sup])))
        if h<.42: w=(1-np.cos(2*np.pi*h/.42))/2; want=T5+(want-T5)*w if w<.02 else want
        def step(q):
            _,_,XX=look(q); m=lambda j:(XX[IX[j+'L']]+XX[IX[j+'R']])/2*[0,1,1]; S,H,A=m('ua'),m('th'),m('ft'); d=an(H-A)+rad(hip*(1-t))-an(S-H); q=turnb(q,XX,H,d); _,_,XX=look(q); M=[]
            for x in 'LR': v=XX[IX['ft'+x]]*0+np.asarray(q['leg'+x]['f'][0] if 'f' in q['leg'+x] else XX[IX['ft'+x]],float)-XX[IX['th'+x]]; M.append(-v[2]-np.sqrt(max(1e-4,T*T-v[0]**2-v[1]**2)))
            M=np.array(M); w=.003; x=w*np.log(np.exp((M-M.max())/w).sum())+M.max(); q={**q,'pel':tuple(np.asarray(q['pel'],float)+[0,0,-x])}; return q
        def arm(q): i,_,_=look(q); return float(np.mean([i['arm'+x] for x in sup]))
        for _ in range(7):
            p=step(p); _,_,XX=look(p); A=(XX[IX['ftL']]+XX[IX['ftR']])/2*[0,1,1]; r0=arm(p); 
            if abs(r0-want)<2e-5: break
            a,ra,b=0.,r0,.004
            for _ in range(6):
                rb=arm(turnb(p,XX,A,b))
                if abs(rb-want)<1e-5 or abs(rb-ra)<1e-9: break
                a,b,ra=b,float(np.clip(b+(want-rb)*(b-a)/(rb-ra),-.12,.12)),rb
            p=turnb(p,XX,A,b)
        return p
    e.f=g
tline()
from moves_smooth import glide,UPARM
BOOK['t-push-up'].f=(lambda f:lambda u:f(u%1.+.0006) if (u%.5)<1e-9 else f(u))(BOOK['t-push-up'].f)      # the hand lands exactly where it then stays
glide('t-push-up','armL',.215,(.345,UPARM('L',.05)),(.375,UPARM('L',.05)),.5,soft=True,late=1.8); glide('t-push-up','armR',.715,(.845,UPARM('R',.05)),(.875,UPARM('R',.05)),1.,soft=True,late=1.8)
def legslong(slugs,el=6,free=False):
    """free feet go in and out so that the legs stay long"""
    a_,b_=rig.leg['L']['l1'],rig.leg['L']['l2']; T=float(np.sqrt(a_*a_+b_*b_+2*a_*b_*cos(rad(el))))
    for sl in slugs.split():
        def g(p,s):
            for _ in range(4):
                _,RR,XX=look(p); q=dict(p)
                for k in 'LR': H,A=XX[IX['th'+k]],XX[IX['ft'+k]]; d=A-H; z=np.sqrt(max(1e-4,T*T-d[0]**2-d[1]**2))*np.sign(d[2])-d[2]; q['leg'+k]=dict(p['leg'+k],z=p['leg'+k]['z']+z)
                p=q
            return p
        post(sl,g)
legslong('plank-jack')
_h,_m=BOOK['weighted-inverted-row'].gear[1]; BOOK['weighted-inverted-row'].gear[1]=((lambda c:(c.rot('sp4')@Ry(90),c.bone('sp4',(0,-.130,.182)))),_m)      # the plate lies on the belly, clear of the bar
reach('deadlift sumo-deadlift',6,how='body',mode='flat')
# ================================================================ typewriter: down over one hand, across to the other one, up again; then from the other side
def typew4(u,X=.250,t1=.27,t2=.73):
    from moves_lines import _nearfeet
    h_=(2*u)%1; k=1 if (u%1)<.5 else -1; E=lambda t:(1-np.cos(np.pi*min(1.,max(0.,t))))/2; slide=t1<h_<t2; x=k*(X*E(h_/t1) if h_<=t1 else X*(1-2*E((h_-t1)/(t2-t1))) if slide else -X*(1-E((h_-t2)/(1-t2))))
    def at_(h,x):
        w=abs(x)/X; p=body_line(solve_th(h)); p['pel']=(.70*x,p['pel'][1],p['pel'][2]); p['rp']=(p['rp'][0],0,float(np.degrees(np.arcsin(.30*x/.47)))); p['leg']=dict(p['leg'],x=.15); p=_nearfeet(p)
        for sd,sx in(('L',1),('R',-1)): v=(1+sx*x/X)/2 if slide else w if sx*x>0 else 0.; b=palm(.600,_AZ-.02,58,0,e=(.55,.45*v-.1,-.80)); p['arm'+sd]=b if sx>0 else mirror(b)
        return p
    def low(x):
        T_=rch(7); lo,hi=.15,.62
        for _ in range(17): h=(lo+hi)/2; i=look(at_(h,x))[0]; lo,hi=(h,hi) if max(i['armL'],i['armR'])<T_ else (lo,h)
        return lo
    return at_(max(low(X),.205)-.022*(1-(x/X)**2),x) if slide else at_(max(low(x),.205),x)
from moves_lines import _AZ; from moves_push import body_line,solve_th; from moves_hand import palm
renew('typewriter-push-up',typew4,keys=144)
reach('banded-row machine-chest-press incline-chest-press-machine decline-chest-press-machine jm-press standing-dumbbell-press incline-dumbbell-press arnold-press',8); reach('straight-arm-pulldown plate-front-raise cable-front-raise',9,how='pair',mode='flat')
# ================================================================ landmine rotation: long arms, from in front of the face down beside one hip, up and down to the other side
def lrot4(u,P0=np.array([0,.03,2.02]),LA=2.02):
    w=float(np.sin(2*np.pi*u)); v=w*w; x,y=-.425*w,1.50-.47*v; h=np.array([x,y,P0[2]-np.sqrt(LA*LA-x*x-(y-P0[1])**2)]); yw=-38.*(.45*w+.55*w**3)
    P=dict(pel=(-.030*w,.955-.030*v,.0),rp=(4+3*v,0,yw*.46),sp=(3+3*v,0,yw*.54),hd=(-2+6*v,0,-yw*.18)); P['legL']=dict(x=.25,z=0,yaw=12-20*w-8*v,heel=16.*max(0.,w)**2); P['legR']=dict(x=.25,z=0,yaw=12+20*w-8*v,heel=16.*max(0.,-w)**2)
    q=up(P,armL=dict(g=tuple(h+[.028,0,0]),lat=(-.2,-1,.35),e=(.6,-1,-.1),we=-10,curl=.6),armR=dict(g=tuple(h-[.028,0,0]),lat=(.2,-1,.35),e=(-.6,-1,-.1),we=-10,curl=.6))
    return _lmh(settle({**q,'pel':(q['pel'][0],q['pel'][1],-.123-.074*(1-(1-v)**3))}),0.)      # as far away as the arms allow, without swaying
from moves_form import lmhands as _lmh
renew('landmine-rotation',lrot4,keys=96); cam('landmine-rotation',-38,11)
# ================================================================ palms toward the floor when the steps say so, forehead on the folded hands
post('swimmers',lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],lat=(sg(k),0,0)) for k in 'LR'}}); cam('swimmers',-82,24); cam('prone-y-raise',-76,24)
_SNOW={}
def snow3(s,y=.130,r=.592):
    """the arms sweep around the shoulders just over the floor, palms down from the hips to overhead"""
    if not _SNOW: _SNOW['p']={k:v for k,v in fin(_SNOWF(0.)).items() if k[:3]!='arm'}; _SNOW['S']=rig.pose(settle(_SNOW['p']))[1][IX['shL']].copy()
    t=rad(13+152*s); y=y+.030*s*s; S_=_SNOW['S']; h=np.sqrt(r*r-(S_[1]-y)**2); d=np.array([np.sin(t),0,-np.cos(t)]); return up(_SNOW['p'],arm=dict(g=tuple(np.array([S_[0],y,S_[2]])+d*h),lat=tuple(-np.array([np.cos(t),0,np.sin(t)])),fd=tuple(nrm(d-np.array([0,.06,0]))),e=(.25+.25*np.sin(np.pi*s),1.,-.45+.9*s),curl=.05,thumb=.05))
_SNOWF=BOOK['reverse-snow-angel'].f; renew('reverse-snow-angel',snow3); reach('reverse-snow-angel',7,mode='flat')
from moves_hold import F_
put('prone-hip-extension',F_(.60,54.)); cam('prone-hip-extension',-56,20)
# ================================================================ joints inside what a trained body can do: heels rise before the ankle is pressed too far, the back bends less in the cobra
from moves_true import soles
soles('sprawl squat-thrust half-burpee burpee star-jump',lo=-62,hi=40)
# ================================================================ nothing goes through anything else
def armsby(slugs,d,w=lambda s:1.,who='LR'):
    """both hands (or one) move by d; x counts outward"""
    def g(p,s):
        k=float(w(s)); return {**p,**{'arm'+sd:{**p['arm'+sd],**{x:tuple(np.asarray(p['arm'+sd][x],float)+np.array([sg(sd)*d[0],d[1],d[2]])*k) for x in('g','w') if x in p['arm'+sd]}} for sd in who}}
    post(slugs,g)
def poles(slugs,e_,who='LR'): post(slugs,lambda p,s:{**p,**{'arm'+k:{**p['arm'+k],'e':(sg(k)*e_[0],e_[1],e_[2])} for k in who}})
poles('hip-thrust smith-machine-hip-thrust dumbbell-hip-thrust',(.80,.24,-.55))
armsby('russian-twist',(0,.040,-.012)); armsby('lateral-lunge',(0,.050,.024),lambda u:np.sin(2*np.pi*u)**2); armsby('concentration-curl',(0,.018,0),who='R')
post('sit-up',lambda p,s:{**p,'rp':(p['rp'][0]-8.5*s*s,*p['rp'][1:])}); chestarms('sit-up','hug')
def _bexleg(p,s,A=[]):
    """the hips stay on the pad and the legs stay long while the trunk goes down"""
    p={**p,'rp':(p['rp'][0]-9.*(1-s)**2,*p['rp'][1:])}; _,_,XX=look(p); H=(XX[IX['thL']]+XX[IX['thR']])/2; F_=(XX[IX['ftL']]+XX[IX['ftR']])/2
    if not A: q=fin(_BEXF(1.)); _,_,X1=look(q); H1=(X1[IX['thL']]+X1[IX['thR']])/2; F1=(X1[IX['ftL']]+X1[IX['ftR']])/2; a_,b_=rig.leg['L']['l1'],rig.leg['L']['l2']; T=float(np.sqrt(a_*a_+b_*b_+2*a_*b_*cos(rad(8.)))); d=(H1-F1)*[0,1,1]; hx=abs(X1[IX['thL']][0]-X1[IX['ftL']][0]); A.append(F1*[0,1,1]+nrm(d)*np.sqrt(T*T-hx*hx))
    return {**p,'pel':tuple(np.asarray(p['pel'],float)+(A[0]-H)*[0,1,1])}
_BEXF=BOOK['back-extension'].f; post('back-extension',_bexleg); chestarms('back-extension','hug')
post('chair-squat',lambda p,s:{**p,'rp':(p['rp'][0]*(1-.13*np.sin(np.pi*min(1.,s/.8))),*p['rp'][1:])}); chestarms('chair-squat','hug')
post('dumbbell-sumo-deadlift',lambda p,s:{**p,**{'leg'+k:dict(p['leg'+k] if 'leg'+k in p else p['leg'],x=(p['leg'+k] if 'leg'+k in p else p['leg'])['x']+.052) for k in 'LR'}})
# the feet stay where they stood, between the hands; the knees come forward between the arms
def _narrow(p,s,x=.122):
    q=dict(p)
    for k in 'LR':
        l=p.get('leg'+k)
        if l and 'x' in l: c=l.get('k',(0,.2,1.)); h=float(l.get('heel',0.)); w=min(1.,max(0.,(h-22.)/22.)); q['leg'+k]=dict(l,x=x,k=(-sg(k)*.04,c[1],c[2]),heel=h*(.22+.78*w*w*(3-2*w)))
    return q
post('burpee half-burpee sprawl',_narrow)
# the squat thrust starts and ends standing, and the plank is held for a second
def _thrust(u,T=4.2,t=3.2): u=u%1.; r=T/t; a=.44/r; b=1-(1-.44)/r; return BOOK['half-burpee'].f(r*u if u<a else .44 if u<b else 1-r*(1-u))
renew('squat-thrust',_thrust,keys=126); HB_.H['squat-thrust']=HB_.H['half-burpee']; __import__('stage').OFFS.pop('squat-thrust',None)
reach('heel-tap',10,each=True,mode='flat'); armsby('heel-tap',(.064,.014,0)); reach('heel-tap',10,each=True,mode='flat')
# ================================================================ the head follows the hand where the steps say to look at it
def gaze(slugs,sd,w=lambda u:1.,turn=62.,up=36.,down=30.):
    """sd: 'L', 'R' or a function of the moment; w: how much of the way the head goes"""
    def g(p,s):
        k=float(w(s))
        if k<=0: return p
        _,RR,XX=look(p); h=XX[IX['head']]; d=nrm(XX[IX['hd'+(sd(s) if callable(sd) else sd)]]-h); t=RR[IX['sp5']].T@d; q=float(np.hypot(t[0],t[2])); a=deg(np.arctan2(t[0],t[2]))*q/(q+.22)*1.12; b=-deg(np.arcsin(np.clip(t[1],-1,1))); soft_=lambda v,m:m*np.tanh(v/m); a=soft_(a,turn); b=-soft_(-b,up) if b<0 else soft_(b,down); h0=np.array(p.get('hd',(0,0,0)),float); return {**p,'hd':tuple(h0*(1-k)+np.array([b,h0[1]*.35,a])*k)}
    post(slugs,g)
gaze('kettlebell-windmill','R'); gaze('open-book-stretch','R')
from moves_form import _tang as _TANG
gaze('t-push-up',lambda u:'L' if u%1.<.5 else 'R',lambda u:ease_(min(1.,abs(_TANG(u))/50.)))
_gu=PchipInterpolator([0,.02,.30,.385,.62,.70,.98,1.],[1,1,1,0,0,1,1,1]); gaze('kettlebell-turkish-get-up','L',lambda u:float(_gu(u%1.)))
# ================================================================ hip airplane: the body stays level like a T and rolls around its own length, over the standing hip: free hip down, then open to the ceiling
def airplane(s,pitch=79.,a=12.,b=-46.,hip=(.105,.905,-.075)):
    t=a+(b-a)*s; v=max(0.,-t)/46.; p=dict(pel=(0,.95,-.1),Rp=Rx(pitch)@Ry(t),sp=(-3,0,0),hd=(-14,0,8*v),legL=dict(x=.095,z=0,yaw=4+10*v,k=(.10+.25*v,.15,1.)),legR=dict(fk=(-3,2,0),kn=7,an=-4),arm=dict(fk=(86,-6,0),el=6,curl=.08))
    for _ in range(2): _,_,XX=look(p); p['pel']=tuple(np.asarray(p['pel'],float)+np.array(hip)-XX[IX['thL']])
    return p
renew('hip-airplane',airplane); cam('hip-airplane',35,12)
# ================================================================ gear where it belongs
def halo6(u):
    """the bell starts low in front of the chest, goes up past the ear, round behind the neck and back"""
    q=MTO_.halo5(u); t=2*np.pi*u; w=((1+np.cos(t))/2)**2.2; d=np.array([0,-.265*w,.030*w]); q=dict(q)
    for k in('armL','armR'): q[k]={**q[k],'g':tuple(np.asarray(q[k]['g'],float)+d)}
    q['kc']=tuple(np.asarray(q['kc'],float)+d); q['hd']=(q['hd'][0]+4.*w,*q['hd'][1:]); return q
import moves_touch as MTO_
BOOK['kettlebell-halo'].f=halo6
cam('machine-shoulder-press',-58,8)
armsby('zottman-curl',(.024,0,.014),lambda u:max(0.,np.cos(2*np.pi*u))**2)
from moves_touch import carry
carry('lying-rear-lateral-raise',(0,.018,0))
def _seat(m,pose,pts,at,up_,rot0,lo=-.10,hi=.40,deep=.003):
    """how far along up_ a piece has to be from the point at, so that it just presses into the skin; pts: skin points"""
    import trimesh; from scipy.spatial import cKDTree
    D=trimesh.remesh.subdivide_to_size(np.asarray(m.V,float),np.asarray(m.T),max_edge=.02,max_iter=12)[0]@np.asarray(rot0).T+np.asarray(at); u=nrm(np.asarray(up_,float)); a=nrm(orth(np.array([1.,0,.01]),u)); b=np.cross(u,a); g=.012
    key=lambda P:np.round(np.stack([P@a,P@b],1)/g).astype(int); top={}
    for k,h in zip(map(tuple,key(pts)),pts@u): top[k]=max(top.get(k,-9),h)
    return max((top[k]-h for k,h in zip(map(tuple,key(D)),D@u) if k in top),default=0.)-deep
def onthigh(sl,i,sd='L',along=.075,side=0.,lift=0.):
    """a dumbbell lies across the thigh just above the knee and moves with it, the hand holds it there"""
    e=BOOK[sl]; f=e.f; memo={}; h,m=e.gear[i]
    def g(s):
        rig.cur=sl; p=fin(f(s)); _,RR,XX=look(p)
        def frame(RR,XX): K,H=XX[IX['ca'+sd]],XX[IX['th'+sd]]; z=nrm(K-H); x=nrm(orth(np.array([1.,0,0]),z)); return K,np.stack([x,np.cross(z,x),z],1)
        if 'c' not in memo:
            p0=fin(f(0.)); _,R0,X0=look(p0); K,F=frame(R0,X0); at=K-F[:,2]*along; P=_pts(R0,X0,np.concatenate([PIX['thigh'+sd],PIX['knee'+sd]])); P=P[(P-K)@F[:,1]>0]; memo['c']=F.T@(at+F[:,1]*(_seat(m,None,P,at,F[:,1],F)+lift)-K)
        K,F=frame(RR,XX); c=K+F@memo['c']; p=dict(p); p['dbk']=tuple(c); p['dbR']=F; a={k:v for k,v in p['arm'+sd].items() if k!='Rh'}; p['arm'+sd]={**a,'g':tuple(c),'lat':tuple(F[:,0]),'we':-8}; return p
    e.f=g; e.gear[i]=((lambda c:(np.asarray(c.p['dbR'],float),np.asarray(c.p['dbk'],float))),m)
onthigh('dumbbell-seated-one-leg-calf-raise',2,lift=.012)
def onback2(sl,i,at=(0,.045,-.10)):
    """a plate lies flat on the small of the back"""
    e=BOOK[sl]; h,m=e.gear[i]; memo={}
    def g(c):
        if 'M' not in memo:
            c0=e.solve(0.); R,X=np.asarray(c0.rot('pelvis')),c0.XX[IX['pelvis']]; P=(_pts(np.array(c0.RR),np.array(c0.XX),np.concatenate([PIX['trunk'],PIX['hips']]))-X)@R; r=float(np.ptp(m.V[:,1]))/2; best=None
            Q=P[(P[:,2]<0)&(np.abs(P[:,0])<r)]
            for t in np.arange(-30,31,2.):          # the lean at which the plate comes closest to the skin all over
                n=np.array([0,np.sin(rad(t)),-np.cos(rad(t))]); v=np.array([0,np.cos(rad(t)),np.sin(rad(t))]); C=np.array(at,float); k=(Q[:,0]**2+((Q-C)@v)**2)<r*r; hgt=(Q[k]-C)@n; y_=(Q[k]-C)@v; hi=hgt.max(); a,b=hgt[y_>.4*r].max(),hgt[y_<-.4*r].max(); s_=abs(a-b)
                if best is None or s_<best[0]: best=(s_,t,hi,n,v)
            _,t,hi,n,v=best; memo['M']=(np.stack([n,v,np.cross(n,v)],1),np.array(at,float)+n*(hi+float(np.ptp(m.V[:,0]))/2-.004)); 
        F,o=memo['M']; R=np.asarray(c.rot('pelvis')); return R@F,c.XX[IX['pelvis']]+R@o
    e.gear[i]=(g,m)
onback2('weighted-donkey-calf-raise',2); cam('weighted-donkey-calf-raise',-62,22)
poles('open-book-stretch',(-1,-.4,0),who='L'); post('open-book-stretch',lambda p,s:{**p,'sp':(*p['sp'][:2],p['sp'][2]*.86)}); gaze('open-book-stretch','R')
# ---------------------------------------------------------------- cable towers: the wheel stands out in front of the tower on its arm, so that it can always be seen where the cable leaves
import gear as GG
def _iswheel(m): return len(m.V)==202 and np.allclose(np.sort(np.ptp(np.asarray(m.V,float),axis=0)),[.03,.1,.1],atol=2e-3)
def _istower(m): z=np.ptp(np.asarray(m.V,float),axis=0); return z[1]>1.3 and abs(z[2]-.44)<.01
def wheel(out,w,s):
    """in its own place the wheel is at 0; the tower stands at s*out along z"""
    return GG.many(GG.pulley(),GG.rod((0,0,s*.046),(0,0,s*(out-.028)),.0105,GG.FRAME,8,.05),GG.box((-w-.032,-.026,s*out-.030),(w+.032,.026,s*out+.030),GG.FRAME,.12))
def wheels(sl,out=.21):
    e=BOOK[sl]; c=e.solve(0.); T_=[g[0](c)+(g[1],) for g in e.gear if _istower(g[1])]
    for i,(h,m) in enumerate(e.gear):
        if not _iswheel(m): continue
        R,t=h(c); R=np.asarray(R,float); t=np.asarray(t,float); Rc,tc,mc=min(T_,key=lambda x:np.hypot(*(np.asarray(x[1])-t)[[0,2]])); d=(t-np.asarray(tc,float))*[1,0,1]; ax=np.asarray(Rc,float)[:,2]*[1,0,1]; ax=ax*np.sign(ax@d); side=d-ax*(ax@d); new=np.asarray(tc,float)*[1,0,1]+side+ax*out+[0,t[1],0]; sh=new-t
        w=float(np.ptp(np.asarray(mc.V,float)[:,0]))/2-.05; s=float(np.sign(-(R[:,2]@ax))); off=float(-(side@np.asarray(Rc,float)[:,0])); e.gear[i]=(fixed(tuple(new),R),wheel(out,w,s).done())
        def moved(f,t=t,sh=sh):
            def g(c):
                P=[np.asarray(p,float) for p in f(c)]; return [p+sh if np.linalg.norm(p-t)<.075 else p for p in P]
            return g
        e.links=[(l[0],l[1],moved(l[2]),*l[3:]) for l in e.links]
def towerback(sl,d):
    """the whole tower farther away"""
    e=BOOK[sl]; c=e.solve(0.); T_=[i for i,g in enumerate(e.gear) if _istower(g[1])]
    for i,(h,m) in enumerate(e.gear):
        if _iswheel(m) or _istower(m):
            R,t=h(c); t=np.asarray(t,float); e.gear[i]=(fixed(tuple(t+np.asarray(d,float)),R),m)
            if _iswheel(m):
                def moved(f,t=t):
                    def g(c): return [np.asarray(p,float)+(np.asarray(d,float) if np.linalg.norm(np.asarray(p,float)-t)<.075 else 0.) for p in f(c)]
                    return g
                e.links=[(l[0],l[1],moved(l[2]),*l[3:]) for l in e.links]
towerback('straight-arm-pulldown',(0,0,.17))
for k in('pallof-press','cable-pallof-hold','half-kneeling-pallof-press'): cam(k,-42,13)
WHEELS=[k for k in BOOK if any(_iswheel(m) for _,m in BOOK[k].gear) and any(_istower(m) for _,m in BOOK[k].gear)]
for k in WHEELS: wheels(k,.26 if k=='cable-kneeling-concentration-extension' else .30 if 'pallof' in k else .21)
# ---------------------------------------------------------------- third look: what still went into something else, let go of its bar or bent too far
def upbody(sl,sd,d,w,e_=None,bone='sp5'):
    """the hand goes along by d in the directions of the trunk, as much as w(s) says; e_: where the elbow points then"""
    def g(p,s):
        k=float(w(s)); 
        if k<=0: return p
        _,RR,XX=look(p); v=np.asarray(RR[IX[bone]])@np.array(d,float)*k; a=dict(p['arm'+sd])
        for x in('g','w'):
            if x in a: a[x]=tuple(np.asarray(a[x],float)+v)
        if e_ is not None: e0=np.asarray(a.get('e',e_),float); a['e']=tuple(e0/np.linalg.norm(e0)*(1-k)+np.array(e_,float)/np.linalg.norm(e_)*k)
        return {**p,'arm'+sd:a}
    post(sl,g)
_wsk=lambda s:ease_(max(0.,min(1.,(s-.30)/.70)))
upbody('weighted-shrimp-squat','L',(.0,.092,.0),_wsk,(.95,-.55,.10)); post('weighted-shrimp-squat',lambda p,s:{**p,'plk':.092*_wsk(s)})
def _higher(h):
    def g(c): R,t=h(c); return R,np.asarray(t,float)+np.asarray(c.rot('sp5'))@np.array([0,c.p.get('plk',0.),0])
    return g
e=BOOK['weighted-shrimp-squat']; e.gear=[(_higher(h),G.plate(.135,.034).done()) if abs(float(np.ptp(np.asarray(m.V)[:,1]))-.30)<.01 else (h,m) for h,m in e.gear]
_end=lambda s:ease_(max(0.,min(1.,(s-.45)/.55))); _start=lambda s:1-ease_(min(1.,s/.5))
from moves_touch import handsby, feetby
handsby('tricep-pushdown',(0,0,.028),_end); handsby('reverse-grip-triceps-pushdown',(0,0,.022),_end); handsby('rope-tricep-pushdown',(.002,0,.018),_end); handsby('v-bar-pushdown',(0,0,.017),_end); handsby('single-arm-cable-pushdown',(.006,0,.016),_end,who='L')
handsby('cable-lying-close-grip-curl',(0,.026,0),_start); handsby('barbell-close-grip-curl',(0,0,.024),lambda s:1-ease_(min(1.,s/.75)))
armsby('side-plank-rotation',(.012,-.030,.030),lambda s:ease_(max(0.,(s-.4)/.6)),who='R')
def moveg(sl,i,d):
    """one piece of gear stands elsewhere"""
    e=BOOK[sl]; h,m=e.gear[i]; d=np.array(d,float)
    def g(c): R,t=h(c); return R,np.asarray(t,float)+d
    e.gear[i]=(g,m)
def bodyby(slugs,d,w=lambda s:1.):
    """the trunk goes along by d, planted hands and feet stay"""
    post(slugs,lambda p,s:{**p,'pel':tuple(np.asarray(p['pel'],float)+np.array(d,float)*float(w(s)))})
bodyby('bench-dip chair-dip',(0,0,.024),lambda s:ease_(min(1.,s/.6))); armsby('bench-dip chair-dip',(.012,0,0)); bodyby('triceps-dip',(0,0,.012),lambda s:ease_(min(1.,s/.6)))
from moves_fine import bellon
_press3=lambda c,sd:nrm(c.bone('fa'+sd)-c.grip(sd))*.52-c.ax(sd,'m')*.86
for _s,_i,_k in(('kettlebell-one-arm-military-press',0,'L'),('kettlebell-arnold-press',0,'L'),('kettlebell-arnold-press',1,'R'),('kettlebell-push-press',0,'L'),('kettlebell-turkish-get-up',0,'L')): BOOK[_s].gear[_i]=(bellon(_k,_press3),BOOK[_s].gear[_i][1])
# the rings go round the ankle and carry the leg from below
def _under(c,sd): a,k=np.asarray(c.bone('ft'+sd),float),np.asarray(c.bone('ca'+sd),float); d=nrm(a-k); f=nrm(np.cross(np.array([1.,0,0]),d)); f=f*(1 if f[1]>0 else -1); return a-d*.050-f*.049
def ringfoot2(sd):
    sx=1 if sd=='L' else -1
    def f(c): g=_under(c,sd); top=np.array([sx*.14,1.45,.80]); u=nrm(top-g); x=orth(np.array([1.,0,0]),u); return np.stack([x,u,np.cross(x,u)],1),g+u*.088
    return f
e=BOOK['ring-hamstring-curl']; e.gear=[(ringfoot2(sd),m) for sd,(h,m) in zip('LR',e.gear)]
e.links=[(l[0],l[1],(lambda sx,sd:lambda c:(lambda g,top:[top,g+nrm(top-g)*.176])(_under(c,sd),np.array([sx*.14,1.45,.80])))(sx,sd)) for l,sx,sd in zip(e.links,(1,-1),'LR')]
def lessbend(slugs,k,w=lambda s:1.): post(slugs,lambda p,s:{**p,**{'leg'+sd:{**p['leg'+sd],'kn':p['leg'+sd]['kn']-k*float(w(s)),'an':p['leg'+sd].get('an',0)-k*float(w(s))} for sd in 'LR' if 'kn' in p.get('leg'+sd,{})}})
lessbend('hip-abduction-machine hip-adduction-machine',5)
feetby('kettlebell-swing',lambda sd,s:(.018,0,0)); armsby('kettlebell-swing',(.006,0,0))
handsby('curl-up',(0,-.010,-.125))
for _s,_i in(('bodyweight-bulgarian-split-squat',0),('barbell-single-leg-split-squat',1),('smith-machine-bulgarian-split-squat',2),('bulgarian-split-squat',2)): moveg(_s,_i,(0,0,-.024))
feetby('dumbbell-seated-one-leg-calf-raise',lambda sd,s:(.115,0,-.02),who='R')
post('dumbbell-seated-one-leg-calf-raise',lambda p,s:{**p,'armL':{**p['armL'],'e':(1,.4,-.4),'we':12}})
def polew(slugs,e_,w,who='L'):
    """the elbow turns towards e_ as much as w(s) says"""
    def g(p,s):
        k=float(w(s)); q={**p}
        for sd in who:
            a=q['arm'+sd]
            if k>0 and 'e' in a: e0=np.asarray(a['e'],float); q['arm'+sd]={**a,'e':tuple(e0/max(1e-9,np.linalg.norm(e0))*(1-k)+np.array([sg(sd)*e_[0],e_[1],e_[2]])/np.linalg.norm(e_)*k)}
        return q
    post(slugs,g)
polew('side-plank-rotation',(1,-.3,1),lambda s:ease_(max(0.,min(1.,(s-.35)/.45))),'R')
def turned_(a,ax,deg):
    """the hand turns by deg about ax, what it holds stays where it is"""
    M_=rot(nrm(np.array(ax,float)),rad(deg)); q=dict(a)
    for x in('lat','fd'):
        if x in q: q[x]=tuple(M_@np.asarray(q[x],float))
    if 'Rh' in q: q['Rh']=M_@np.asarray(q['Rh'],float)
    return q
def handturn(slugs,ax,deg,w=lambda s:1.,who='LR'):
    """ax is written for the left hand; the right one mirrors it. w(s) or w(s,sd) says how much"""
    import inspect; two_=len(inspect.signature(w).parameters)>1
    post(slugs,lambda p,s:{**p,**{'arm'+sd:turned_(p['arm'+sd],np.array(ax,float)*np.array([1,sg(sd),sg(sd)]),deg*float(w(s,sd) if two_ else w(s))) for sd in who if 'J' not in p['arm'+sd]}})
poles('dumbbell-hip-thrust',(1,0,-.4)); handturn('dumbbell-hip-thrust',(1,0,0),30,ease_); poles('hip-thrust smith-machine-hip-thrust',(.9,.12,-.5))
handturn('archer-pull-up',(0,1,0),36,lambda u,sd:max(0.,np.sin(2*np.pi*u)*(1 if sd=='R' else -1))**.8)
handturn('side-lying-leg-raise side-lying-hip-abduction side-lying-inner-thigh-raise',(0,1,0),36,who='R')
handturn('typewriter-push-up',(0,1,0),-13)
polew('cable-lying-triceps-extension',(1,.1,.62),lambda s:ease_(max(0.,(s-.55)/.45)),'LR')
polew('dumbbell-overhead-tricep-extension',(.32,.07,.95),lambda s:1.,'LR'); polew('kettlebell-overhead-triceps-extension',(.58,.36,.78),lambda s:1.,'LR'); polew('cable-kneeling-concentration-extension',(.42,-.12,-.90),lambda s:ease_(s)); polew('single-arm-dumbbell-tricep-extension',(.30,.05,.95),lambda s:ease_(s))
from stage import aside as _aside
import collide as _CO
_HD=PIX['head']
def _open(p,a):
    """the upper back opens by a degrees, everything below stays"""
    fl,sd_,tw=p.get('sp',(0,0,0)); th=np.array(p.get('spw',(.24,.46,.66,.84,1.)),float)*fl; th[4]-=a; f1=th[4]
    if abs(f1)<.4: f1=.4 if f1>=0 else -.4; th[4]=f1
    return {**p,'sp':(f1,sd_,tw),'spw':tuple(th/f1)} if abs(sd_)+abs(tw)<1e-6 else {**p,'sp':(fl-a*.8,sd_,tw)}
def headdown(slugs,held=False,amax=8.,hmax=14.,hw=None,gap=.002,at=0.,top=1.25):
    """whoever lies on the back has the head on the floor or the bench: the upper back opens a little and the neck gives; what the hands hold goes along with the shoulders. hw(s): only that much of it (the head leaves the floor)"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def mk(p,t):
            q=_open(p,amax*t); hd=q.get('hd',(0,0,0)); return {**q,'hd':(hd[0]-hmax*t,*hd[1:])}
        def under(e=e,f=f,sl=sl,memo=memo):
            """the line under the head: how far down the floor or the bench is, seen out of the back"""
            rig.cur=sl; c=e.solve(at); c2=e.solve(1. if e.mode!='loop' else .5); n_=np.asarray(c.rot('sp5'),float)[:,2]; memo['b']=np.array([0,-1.,0]); memo['L']=0.
            H=_pts(np.array(c.RR),np.array(c.XX),_HD); best=float(H[:,1].min())
            for h,m in e.gear:
                (R1,t1),(R2,t2)=h(c),h(c2); R1=np.asarray(R1,float); t1=np.asarray(t1,float)
                if np.abs(R1-np.asarray(R2,float)).max()>1e-6 or np.abs(t1-np.asarray(t2,float)).max()>1e-6: continue
                G_=_CO.dense(m)@R1.T+t1; b_=-n_; a_=nrm(orth(np.array([1.,0,.01]),b_)); d_=np.cross(b_,a_); g_=.02; kH={}
                for k,z in zip(map(tuple,np.floor(np.stack([H@a_,H@d_],1)/g_).astype(int)),H@b_): kH[k]=max(kH.get(k,-9),float(z))
                ok=np.linalg.norm(G_-H.mean(0),axis=1)<.35; G_=G_[ok]; z=G_@b_; w=[(float(v)-kH[k],float(v)) for k,v in zip(map(tuple,np.floor(np.stack([G_@a_,G_@d_],1)/g_).astype(int)),z) if k in kH and v>kH[k]-.05]
                if w and min(w)[0]<best: best=min(w)[0]; memo['b']=b_; memo['L']=float((H@b_).max())+best
        def free(p,memo=memo): _,RR,XX=look(p); return memo['L']-float((_pts(RR,XX,_HD)@memo['b']).max())-gap
        def find(p,free=free):
            if free(p)<=0: return 0.
            a,b=0.,top
            if free(mk(p,b))>0: return b
            for _ in range(12):
                m=(a+b)/2
                if free(mk(p,m))>0: a=m
                else: b=m
            return (a+b)/2
        def g(s,e=e,f=f,sl=sl,memo=memo,under=under,find=find):
            rig.cur=sl; p=fin(f(s))
            if 'L' not in memo: me_=e.f; e.f=f; under(); e.f=me_; rig.cur=sl
            if hw is None: t=find(p)
            else:
                if 't' not in memo: memo['t']=find(fin(f(at)))
                t=memo['t']*float(hw(s))
            if t<1e-4: return p
            q=mk(p,t)
            if held:
                _,R0,X0=look(p); _,R1,X1=look(q); d=(X1[IX['uaL']]-X0[IX['uaL']]+X1[IX['uaR']]-X0[IX['uaR']])/2*[0,1,1]
                if sl[:5]=='smith': d=d*[0,1,0]
                q=_aside(q,d,d)
            return q
        e.f=g
headdown('dead-bug banded-dead-bug heel-slides lying-leg-raise lying-knee-raise lying-knee-rolls windshield-wipers reverse-crunch pelvic-tilt tabletop-toe-taps knee-to-chest-stretch figure-four-stretch towel-hamstring-curl')
headdown('glute-bridge banded-glute-bridge barbell-glute-bridge dumbbell-glute-bridge frog-pump banded-frog-pump single-leg-glute-bridge long-lever-bridge elevated-glute-bridge')
headdown('neutral-grip-floor-press bench-press barbell-wide-bench-press barbell-decline-wide-grip-press decline-bench-press decline-dumbbell-press close-grip-bench-press reverse-grip-bench-press smith-machine-bench-press smith-close-grip-bench-press smith-incline-bench-press incline-bench-press incline-dumbbell-press incline-dumbbell-hammer-press incline-dumbbell-fly incline-cable-fly dumbbell-bench-press dumbbell-close-grip-press dumbbell-fly dumbbell-decline-fly flat-bench-cable-fly jm-press tate-press single-arm-dumbbell-bench-press',held=True)
headdown('barbell-behind-head-triceps-extension barbell-incline-triceps-extension cable-incline-triceps-extension cable-lying-triceps-extension decline-close-grip-skull-press dumbbell-decline-triceps-extension dumbbell-lying-triceps-extension single-dumbbell-skullcrusher skull-crusher',held=True)
headdown('barbell-bent-arm-pullover barbell-decline-wide-grip-pullover barbell-front-raise-and-pullover dumbbell-around-pullover dumbbell-pullover cable-lying-close-grip-curl cable-lying-curl',held=True)
_lift=lambda s:1-ease_(min(1.,s/.40))
headdown('sit-up v-up curl-up decline-sit-up',hw=_lift); headdown('alternating-toe-touch',hw=lambda u:max(0.,np.cos(4*np.pi*u))**2); headdown('kettlebell-turkish-get-up',hw=lambda u:max(0.,np.cos(2*np.pi*u*2.2))**2 if min(u,1-u)<.11 else 0.)
cam('dumbbell-overhead-tricep-extension',-82,8); cam('kettlebell-overhead-triceps-extension',-60,8); cam('single-arm-dumbbell-tricep-extension',-60,8); cam('smith-machine-hip-thrust',-40,22)
cam('standing-knee-to-elbow',-2,7); cam('swimmers',-42,24); cam('spider-curl',-122,14); cam('barbell-seated-overhead-triceps-extension',-48,12)
def _bothsides(sl):
    """the first half goes as high as the second, on the other side"""
    e=BOOK[sl]; f=e.f
    def g(u):
        p=f(u); v=u%1.
        if 0<v<.5: q=fin(f(v+.5)); p=dict(fin(p)); p['pel']=(-q['pel'][0],q['pel'][1],q['pel'][2])
        return p
    e.f=g
_bothsides('commando-pull-up')
rise('ring-pull-up',.060,-.010)
handturn('ring-pull-up',(1,0,0),12,ease_)
post('cobra-stretch',lambda p,s:{**p,'sp':(p['sp'][0]-2.6*(1-s)**2,*p['sp'][1:])}); armfloor('cobra-stretch')
post('landmine-rotation',lambda p,u:{**p,**{'arm'+sd:turned_(p['arm'+sd],(0,1,0),20*np.sin(2*np.pi*u)) for sd in 'LR'}})
armsby('explosive-push-up',(.011,0,0),lambda u:np.exp(-((u-.625)/.035)**2)); armsby('seal-jack',(.011,0,0),lambda u:((1+np.cos(2*np.pi*u))/2)**3); armsby('diamond-push-up',(.009,0,0))
# ---------------------------------------------------------------- fourth look, all of them
cam('alternating-toe-touch v-up',-58,27); cam('hollow-body-hold hollow-rock',-62,18); cam('archer-pull-up',174,4)
# the rope row holds a rope, as its steps say: palms facing at first, elbows out at shoulder height, hands apart in front of the chest
_e=BOOK['cable-rear-delt-row']; _e.gear=[(h,g) for h,g in _e.gear if np.ptp(np.asarray(g.V,float),axis=0)[1]>.05]
MS_.facehands('cable-rear-delt-row',(-.125,-.055,.585),(.055,-.065,.175),(0,-.995,.09),(.5,-.35,.75),(-.12,0,.99),(-.78,-.05,.6),e0=(1,-.5,0),e1=(1,.1,-.3)); reach('cable-rear-delt-row',9)
def ropes(slugs,s,L=.30,r=.019):
    """a rope: two strands of one length from the ring of the cable to the hands, and a knob where each strand ends"""
    for sl in slugs.split():
        e=BOOK[sl]; c=e.solve(0.); m=(c.grip('L')+c.grip('R'))/2; f,a=max(((l[2],k) for l in e.links for k in(0,-1)),key=lambda x:np.linalg.norm(np.asarray(x[0](c)[x[1]],float)-m)); from_=lambda c,f=f,a=a:np.asarray(f(c)[a],float)
        def ring(c,from_=from_):
            m=(c.grip('L')+c.grip('R'))/2; h=np.linalg.norm(c.grip('L')-c.grip('R'))/2; return m+nrm(from_(c)-m)*np.sqrt(max(L*L-h*h,.0009))
        def half(c,sd,ring=ring): la=nrm(c.ax(sd,'lat'))*s; g=c.grip(sd); return [ring(c),g+la*.043,g,g-la*.056]
        e.links=[(.005,96,lambda c,a=from_,b=ring:[a(c),b(c)])]+[(.008,96,lambda c,sd=sd,h=half:h(c,sd)) for sd in 'LR']
        e.gear=list(e.gear)+[((lambda c,sd=sd:(np.eye(3),c.grip(sd)-nrm(c.ax(sd,'lat'))*s*.060)),GG.ball((0,0,0),r).done()) for sd in 'LR']
ropes('cable-rear-delt-row face-pull rope-hammer-curl',1); ropes('overhead-tricep-extension rope-tricep-pushdown',-1)

# the cable crunch turns its back to the machine, as its steps say: the rope lies over both shoulders behind the head, a fist holds each end in front of the shoulder
from moves_arm import CB as _CBX
_TRAP=[(.13,.160),(.10,.186),(.07,.203),(.04,.212),(.01,.200),(-.02,.172),(-.05,.132)]
def _taut(a,b,obst):
    """the way of a tight rope from a to b over the shoulder, seen from the side (z,y)"""
    P=[np.asarray(a,float)]+[np.asarray(o,float) for o in obst if o[0]<a[0]-.004]+[np.asarray(b,float)]; H=[]
    for q in P:
        while len(H)>1 and (lambda u,v:u[0]*v[1]-u[1]*v[0])(H[-1]-H[-2],q-H[-1])<=0: H.pop()
        H.append(q)
    return H
def _cablecrunch():
    e=BOOK['cable-crunch']; f0=e.f; PUL=np.array([0,1.90,-.78])
    def f(s):
        p=dict(fin(f0(s))); _,RR,XX=look(noarm(p)); R=RR[IX['sp5']]; x=XX[IX['sp5']]
        for sd in 'LR': m=np.array([sg(sd),1,1]); p['arm'+sd]=dict(g=tuple(x+R@(np.array([.128,.098,.246])*m)),lat=tuple(R@(np.array([.10,-.60,.79])*m)),e=tuple(R@(np.array([1.,-.22,.34])*m)),we=0,curl=.92)
        return p
    e.f=f
    def strand_(c,sd):
        R=c.rot('sp5'); x=c.bone('sp5'); m=np.array([sg(sd),1,1]); la=nrm(c.ax(sd,'lat')); g=c.grip(sd); top=g-la*.043; T=(R.T@(top-x))*m; P=R.T@(PUL-x); H=_taut((T[2],T[1]),(P[2],P[1]),[(z,y+.009) for z,y in _TRAP])
        d=[0.]; 
        for a,b in zip(H,H[1:]): d.append(d[-1]+np.linalg.norm(b-a))
        d=np.array(d); H=np.array(H); at_=lambda t:np.array([np.interp(t,d,H[:,0]),np.interp(t,d,H[:,1])]); ts=np.linspace(0,d[-1],400); zs=np.interp(ts,d,H[:,0]); d1=ts[np.argmax(zs<=.08)]; d0=max(ts[np.argmax(zs<=.0)],d[-2] if len(d)>2 else 0.); dk=d0+.24
        out=[]
        for t in np.linspace(0,dk,26): z,y=at_(t); w=float(np.interp(t,[0,d1,d0,dk],[T[0],.097,.095,0.])); out.append(x+R@(np.array([w,y,z])*m))
        return [g+la*.056,g]+out
    e.links=[(.005,96,lambda c:[PUL,(strand_(c,'L')[-1]+strand_(c,'R')[-1])/2])]+[(.008,96,lambda c,sd=sd:strand_(c,sd)) for sd in 'LR']
    e.gear=[(h,g.done()) for h,g in _CBX(-.99,1.90,top=2.04)]+[((lambda c,sd=sd:(np.eye(3),c.grip(sd)+nrm(c.ax(sd,'lat'))*.060)),GG.ball((0,0,0),.019).done()) for sd in 'LR']
    wheels('cable-crunch',.21)
_cablecrunch(); cam('cable-crunch',-62,8)
# the hand gripper stands out above and below the fist, and its handles open wide enough to see them close
import moves_form as MFO_
from handbook import touch as _touch
def _gripper():
    e=BOOK['handgrip']; T_=np.array([-.082,.008,.013]); hand=MFO_._hand
    def lever(c): R,t=hand(c); g=.058-.040*c.p['gs']; d=np.array([.150,.006,.0085+g-T_[2]-.004]); a=float(np.arctan2(d[2],d[0])); return R@ry(-deg(a)),t+R@(T_+[0,0,.004])
    coil=GG.many(*[GG.tube([tuple(T_+np.array([np.cos(q)*.0135,z_,np.sin(q)*.0135])) for q in np.linspace(0,2*np.pi,17)],.0034,GG.STEEL,6) for z_ in(-.0045,.0045)])
    e.gear=[(hand,GG.many(coil,GG.rod(tuple(T_+[.004,0,-.006]),(.072,.004,.0088),.0088,96,10,.10)).done()),(lever,GG.rod((.004,0,.002),(.156,0,0),.0088,96,10,.10).done())]
_gripper()
cam('handgrip',18,8)
# ---------------------------------------------------------------- hands, bars and weights touch the body, they do not sink into it
_near0=lambda a:(lambda s:1-ease_(min(1.,max(0.,s/a)))); _near1=lambda a:(lambda s:ease_(min(1.,max(0.,(s-1+a)/a)))); _at=lambda m,w:(lambda u:float(np.exp(-(((u-m+.5)%1.-.5)/w)**2)))
for _s,_v in(('close-grip-bench-press',(0,.019,0)),('smith-close-grip-bench-press',(0,.017,0)),('barbell-wide-bench-press',(0,.016,0)),('smith-machine-bench-press',(0,.016,0)),('incline-bench-press',(0,.013,.007)),('barbell-decline-wide-grip-press',(0,.011,0)),('decline-bench-press',(0,.011,0)),('reverse-grip-bench-press',(0,.009,0)),('dumbbell-close-grip-press',(0,.016,-.006))): handsby(_s,_v,_near0(.55))
handsby('cable-lying-curl',(0,.020,-.005),_near0(.45)); handsby('cable-lying-close-grip-curl',(0,.011,0),_at(.22,.22))
handsby('reverse-curl',(0,0,.018),_near0(.5)); handsby('cable-curl',(0,0,.017),_near0(.5)); handsby('dumbbell-reverse-curl',(0,0,.011),_near0(.5)); handsby('zottman-curl',(.004,0,.008),_near0(.35)); handsby('bicep-curl',(.006,0,.007),_near0(.5)); handsby('hammer-curl',(.010,0,0),_near0(.5)); handsby('barbell-close-grip-curl',(0,0,.010),_near0(.6))
handsby('cable-front-raise',(0,-.003,.013),_near0(.4)); handsby('plate-front-raise',(0,0,.012),_near0(.4)); handsby('cable-shrug',(0,0,.012)); handsby('band-upright-row',(0,0,.011),_near0(.5)); handsby('dumbbell-upright-row',(0,0,.010))
handsby('kettlebell-romanian-deadlift dumbbell-sumo-squat',(0,0,.014),_near0(.5)); handsby('kettlebell-sumo-deadlift',(0,0,.014),_near1(.5)); handsby('cable-pull-through',(0,0,.013),_near1(.85)); handsby('dumbbell-sumo-deadlift',(-.006,0,.009),_near1(.85))
handsby('arnold-press',(0,0,.009),_near0(.4)); handsby('half-kneeling-pallof-press',(0,0,.012),_near0(.5)); handsby('kettlebell-single-leg-deadlift',(0,0,.010),_near0(.4)); handsby('incline-dumbbell-curl',(.012,0,0),_at(.62,.25))
handsby('cross-body-hammer-curl',(0,.004,.012),_at(.25,.14),who='L'); handsby('cross-body-hammer-curl',(0,.004,.012),_at(.75,.14),who='R')
armsby('push-up-shoulder-tap',(0,-.004,.013),_at(.88,.07),who='R'); armsby('push-up-shoulder-tap',(0,-.004,.011),_at(.56,.07),who='L'); armsby('plank-shoulder-tap',(-.004,-.005,.010),_at(.81,.10),who='R'); armsby('plank-shoulder-tap',(-.004,-.005,.010),_at(.31,.10),who='L')
armsby('seated-forward-fold-stretch',(.006,.021,.006),_near0(.6)); handsby('kettlebell-halo',(0,.012,0),_at(.31,.12)); handsby('kettlebell-halo',(0,.012,0),_at(.69,.12))
post('sit-up',lambda p,s:{**p,'rp':(p['rp'][0]-3.*s*s,*p['rp'][1:])}); armsby('single-arm-dumbbell-bench-press',(0,.011,0),who='R')
armfloor('lying-knee-rolls windshield-wipers curl-up')
# ---------------------------------------------------------------- arm across the chest: it comes over first, then the other forearm hooks under it, lies on its outer side just above the elbow and pulls it closer
from moves_lines import crossb3 as _CB3
from moves_hold import WALK as _WALKH
from handbook import free as _freeh, put as _puth
def _xstretch(sl='cross-body-shoulder-stretch'):
    e=BOOK[sl]; S_=__import__('stage'); S_.SWING.pop(sl,None); S_.OFFS.pop(sl,None); l1,l2=rig.arm['L']['l1'],rig.arm['L']['l2']; sm=lambda x:ease_(min(1.,max(0.,x))); UP=np.array([0,1.,0])
    e.f=lambda s:_CB3(.74*sm(s/.62)+.26*sm((s-.62)/.38)); post(sl,lambda p,s:{**p,'armR':dict(p['armR'],sw=p['armR'].get('sw',0)-8.)}); reach(sl,9,'R',mode='flat')
    K=_CS([0.,.30,.50],np.array([(.176,1.136,.396),(-.015,1.245,.425),(-.120,1.345,.440)]),bc_type=((1,np.zeros(3)),(2,np.zeros(3)))); KP=_CS([0.,.30,.50],np.array([(.128,-.927,.353),(.20,-.93,.30),(.10,-.95,.28)]),bc_type=((1,np.zeros(3)),(2,np.zeros(3))))
    def hook(p,s):
        b=sm((s-.46)/.27); t=min(s,.50); W0=K(t)+(K(.50,1)*(s-.50)*.5 if s>.50 else 0.); P0=KP(t); q=dict(p); Sx=None
        for _ in range(4):
            _,RR,XX=look(q); SR,ER,SL=XX[IX['uaR']],XX[IX['faR']],XX[IX['uaL']]
            d=nrm(ER-SR); out=nrm(np.cross(d,UP)); T=ER-d*.030+out*(.083+.045*(1-sm((s-.60)/.24))); v=T-SL; D=np.linalg.norm(v); r=min(.25,max(.198+.042*(1-sm((s-.72)/.28)),D-l1*.985)); u=v/D; a=(l1*l1-r*r+D*D)/(2*D); h=np.sqrt(max(1e-6,l1*l1-a*a)); dn=nrm(-UP+u*(UP@u)); E=SL+u*a+dn*h; W1=E+(T-E)/np.linalg.norm(T-E)*l2
            W=W0*(1-b)+W1*b; po=nrm(P0)*(1-b)+nrm(E-SL)*b; f=nrm(W-(SL+nrm(po)*l1)); aa=nrm(po); p0=nrm(aa-f*(aa@f)); p1=np.cross(f,p0); ph=rad(40)*sm((s-.25)/.45); la=p0*cos(ph)-p1*sin(ph)
            q['armL']=dict(w=tuple(W),lat=tuple(la),e=tuple(po),curl=.25)
        return q
    post(sl,hook); _puth(sl,L=_freeh(_WALKH))
_xstretch()
cam('barbell-curl wide-grip-barbell-curl barbell-close-grip-curl barbell-calf-raise rocking-calf-raise barbell-step-up',-38,8); cam('seated-calf-raise',-38,9)      # the far end of the bar shows as a bar, not as a loose mark
cam('standing-side-leg-lift',-150,8)      # the lifted leg is clear of the chair
cam('trap-bar-deadlift',-30,20)      # the frame of the trap bar with its two handles shows
armsby('side-plank side-plank-hip-dip',(0,.008,0),who='R')
post('seal-jack',lambda p,u:{**p,**{'arm'+sd:{**p['arm'+sd],'pit':(-sg(sd)*float(np.sin(rad(p['arm'+sd]['fk'][1]))),.0,float(np.cos(rad(p['arm'+sd]['fk'][1]))))} for sd in 'LR' if 'fk' in p['arm'+sd]}})      # the elbows face the same way from the clap to the side
def evenhands(sl,sig=.040,n=144):
    """the way both hands face runs smoothly over the loop"""
    from scipy.spatial.transform import Rotation as _Ro
    e=BOOK[sl]; f=e.f; memo={}
    def build():
        P=[fin(f(i/n)) for i in range(n)]
        for sd in 'LR':
            M=[]
            for p in P: a=p['arm'+sd]; la=nrm(a['lat']); fw=nrm(np.asarray(a['fd'],float)-la*(np.asarray(a['fd'],float)@la)); M.append(np.stack([fw,la,np.cross(fw,la)],1))
            Q=_Ro.from_matrix(np.array(M)).as_quat()
            for i in range(1,n): Q[i]*=1 if Q[i]@Q[i-1]>=0 else -1
            c=1 if Q[-1]@Q[0]>=0 else -1; k=np.arange(-n//2,n//2); w=np.exp(-(k/(sig*n))**2/2); w/=w.sum(); T=np.concatenate([Q*c,Q,Q*c]); memo[sd]=np.array([w@T[n+i+k] for i in range(n)]); memo[sd+'c']=c
    def g(u):
        if not memo: build()
        p=dict(fin(f(u))); x=(u%1.)*n; i=int(x); t=x-i
        for sd in 'LR': Q=memo[sd]; c=memo[sd+'c']; q=Q[i%n]*(1-t)+(Q[(i+1)%n]*(c if i+1>=n else 1))*t; M=_Ro.from_quat(q/np.linalg.norm(q)).as_matrix(); p['arm'+sd]=dict(p['arm'+sd],fd=tuple(M[:,0]),lat=tuple(M[:,1]))
        return p
    e.f=g
evenhands('landmine-rotation')
handsby('rope-tricep-pushdown',(.014,0,.020),_near1(.6))
# curl-up: both palms lie under the hollow of the lower back, elbows out on the floor
def _underback(p,s):
    a=palm(.105,-.118,-72,-.008,e=(1.,-.25,.25)); return {**p,'armL':a,'armR':mirror(a)}
post('curl-up',_underback); armfloor('curl-up')
cam('barbell-one-arm-snatch',-34,7); cam('barbell-lunge barbell-reverse-lunge',-38,12)
import moves_grip as MGR_
MGR_._WH[:,14]=np.maximum(MGR_._WH[:,14],12.); MGR_._WH[:,15]=np.maximum(MGR_._WH[:,15],16.)      # the little finger does not reach the bar at the fingertips; it stays a little bent instead of bending back
# the flagged ones once more: crossed arms that read at a glance, the free leg shows on both sides, the hips dip deeper and to both sides alike
cam('chair-squat',-44,9); cam('skater-hop',0,8); cam('plank-hip-dips',-142,17)
# flat bench: seen more from the side, so that the bench and the lying body read at a glance
cam('barbell-wide-bench-press bench-press close-grip-bench-press dumbbell-bench-press dumbbell-fly jm-press reverse-grip-bench-press single-arm-dumbbell-bench-press smith-close-grip-bench-press smith-machine-bench-press tate-press skull-crusher barbell-behind-head-triceps-extension',-38,26); cam('flat-bench-cable-fly',-31,28)
# four more views that read at a glance: both legs on the box, both towers with their cables, the dumbbell behind the head, the knees falling to both sides
cam('barbell-step-up',-60,8); cam('cable-rear-delt-fly',174,24); cam('dumbbell-overhead-tricep-extension',-128,9); cam('lying-knee-rolls',-78,52)
