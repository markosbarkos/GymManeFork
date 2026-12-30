from moves_skill import *
# ---------------------------------------------------------------- walking and running: the camera moves along, one full stride per loop
def gait(u,run=False,speed=.36,lift=.10,lean=3,arm=26,el=18,kneeup=0,y0=None,incl=0,stride=None,st_=None,armf=None,hip=.02,bounce=.018):
    """legs from joint curves, body height from the standing foot"""
    p=dict(rp=(lean,0,5*np.sin(2*np.pi*u)),sp=(1,0,-9*np.sin(2*np.pi*u)),hd=(-lean*.5,0,4*np.sin(2*np.pi*u)),pel=(0,1.0,0)); A_={}
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        h=(u+ph)%1.; w=2*np.pi*h
        if run: th=8+38*np.cos(w-.2)+8*np.cos(2*w); kn=48-38*np.cos(w-3.4+1.15)*1.0+18*np.cos(2*w+.6)-2; kn=max(12,kn); an=4-22*np.sin(w-.2)*(1 if h<.55 else .5)
        else: th=6+23*np.cos(w)+3*np.cos(2*w+.3); kn=22-20*np.cos(w-3.15+1.05)+17*np.cos(2*w-.0-2.75+3.14); kn=max(4,kn); an=5*np.cos(2*w)-9*np.sin(w-.5)*.8
        A_[sd]=(th+kneeup,kn,an); p['leg'+sd]=dict(fk=(th+kneeup,1.5,0),kn=kn,an=-an)
        if armf is None: a=arm*np.cos(w+np.pi); p['arm'+sd]=dict(fk=(max(2.,abs(a)+6),86 if a>=0 else -80,0),el=el+(14 if run else 10)*max(0,np.cos(w+np.pi)),curl=.45 if run else .25)
    return p
def runleg(h,L=.38,air=.16,lift=.20,duty=.36):
    """foot path of a runner: h 0 touches the ground, moves back, swings forward high"""
    if h<duty: t=h/duty; z=.20-L*t*1.35; y=0; pitch=-6+ 6*min(1,t*4)+ (44*max(0,(t-.45)/.55)**1.4); return z,y,pitch
    t=(h-duty)/(1-duty); z=.20-L*1.35+(L*1.35)*ease_(t); y=lift*np.sin(np.pi*min(1,t*1.12))**.9*(1 if t<.9 else (1-t)/.1*.6+.0) if 0 else lift*np.sin(np.pi*t)*(1.35-.7*t); pitch=44+30*np.sin(np.pi*min(1,t*1.6))-52*ease_(min(1,t*1.15)); return z,y,pitch
def footpath(p,sd,sx,z,y,pitch,x=.09,yaw=3,base=0.,zoff=0.):
    """pitch>0: heel up on the ball, <0: toes up on the heel"""
    p['leg'+sd]=dict(x=x,z=z+zoff,y=y+base,yaw=yaw,heel=max(0,pitch),toe=max(0,-pitch),k=(sx*.04,.10,1)); return p
def runf(u,L=.42,lift=.24,lean=8,by=.955,bob=.022,armA=46,el=96,duty=.36,base=0.,x=.075,incl=0.):
    p=dict(rp=(lean,0,7*np.cos(2*np.pi*(u-.05))),sp=(2,0,-12*np.cos(2*np.pi*(u-.05))),hd=(-lean*.6,0,5*np.cos(2*np.pi*(u-.05))),pel=(0,by+bob*np.cos(4*np.pi*(u-duty/2-.25))+base,0))
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        h=(u+ph)%1.; z,y,pt=runleg(h,L,0,lift,duty); footpath(p,sd,sx,z,y,pt,x,2,base-incl*0+incl*z)
        a=-np.cos(2*np.pi*(h-.03)); v=armA*a; p['arm'+sd]=dict(fk=(abs(v)*.95+8,74 if v>=0 else -84,-14*max(0,a)),el=el+10*a,lat=None,curl=.75) ; p['arm'+sd].pop('lat')
    return p
def wleg(h,L=.62,lift=.05,duty=.61):
    if h<duty: t=h/duty; z=L*(.5-t)+.02; y=0; pitch=-20*max(0,1-t/.16)+34*max(0,(t-.60)/.40)**1.5; return z,y,pitch
    t=(h-duty)/(1-duty); z=-L*.5+.02+L*ease_(t); y=lift*np.sin(np.pi*t)*(1.3-.6*t); pitch=34*(1-ease_(min(1,t*1.5)))-20*ease_(max(0,(t-.45)/.55)); return z,y,pitch
def walkf(u,L=.62,lean=2,by=.985,bob=.014,armA=24,el=14,base=0.,incl=0.,x=.085,lift=.05,poles=False,arms=True):
    p=dict(rp=(lean,0,5*np.cos(2*np.pi*u)),sp=(1,0,-9*np.cos(2*np.pi*u)),hd=(-lean*.5,0,4*np.cos(2*np.pi*u)),pel=(.0,by-bob*np.cos(4*np.pi*u)+base,.0))
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        h=(u+ph)%1.; z,y,pt=wleg(h,L,lift); footpath(p,sd,sx,z,y,pt,x,5,base+incl*z)
        if arms: a=-np.cos(2*np.pi*h); v=armA*a; p['arm'+sd]=dict(fk=(abs(v)+6,78 if v>=0 else -80,0),el=el+10*max(0,a),curl=.3)
    return p
SIDEV=(-68,6)
ex('walking',walkf,mode='loop',cam=SIDEV); ex('outdoor-walk',lambda u:walkf(u,L=.66,armA=28,el=20),mode='loop',cam=(-58,7)); ex('running',runf,mode='loop',cam=SIDEV); ex('outdoor-run',lambda u:runf(u,L=.46,lift=.28,lean=9),mode='loop',cam=(-58,7))
PACK=((lambda c:(c.rot('sp4'),c.bone('sp4',(0,.02,-.205)))),many(box((-.135,-.21,-.085),(.135,.20,.085),60,.08),box((-.10,-.17,-.125),(.10,.02,-.085),60,.08)))
STRAPS=[(.0085,96,(lambda sx:lambda c:[c.bone('sp5',(sx*.095,.105,-.115)),c.bone('sp5',(sx*.105,.185,-.02)),c.bone('sp5',(sx*.120,.110,.128)),c.bone('sp4',(sx*.150,.02,.120)),c.bone('sp3',(sx*.165,.03,.02)),c.bone('sp3',(sx*.120,.04,-.10))])(sx)) for sx in(1,-1)]
def hikef(u,incl=.22): 
    p=walkf(u,L=.60,lean=12,by=.955,incl=incl,lift=.09,armA=22,el=40); return p
RAMP=lambda a,l=1.5:many(box((-.34,-.05,-l/2),(.34,0,l/2),52,.1))
ex('hiking',hikef,PACK,links=STRAPS,mode='loop',cam=(-62,6)); ex('outdoor-hike',lambda u:hikef(u,.16),PACK,links=STRAPS,mode='loop',cam=(-50,8))
def TREAD(a=0,l=1.45):
    R=Rx(-a); return many(at(box((-.36,-.12,-l/2),(.36,-.005,l/2),58,.1),(0,0,0),R),*[rod(R@np.array([s*.405,-.06,l/2-.10]),np.array([s*.405,1.16,l/2+.06]),.022,G.FRAME,8,.09) for s in(-1,1)],box((-.425,1.12,l/2-.02),(.425,1.30,l/2+.05),58,.09),*[rod((s*.405,1.02,l/2+.0),(s*.405,.98,l/2-.42),.018,G.STEEL,8,.06) for s in(-1,1)])
ex('treadmill-incline-walk',lambda u:walkf(u,L=.56,lean=11,by=.96,incl=tan_(9),armA=26,el=34) if 0 else walkf(u,L=.56,lean=9,by=.965,incl=.158,armA=26,el=34),(fixed((0,.0,0)),TREAD(9)),mode='loop',cam=(-62,7))
def hknees(u): 
    p=runf(u,L=.10,lift=.10,lean=2,by=.985,bob=.02,armA=48,el=96); 
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        h=(u+ph)%1.; v=max(0,np.sin(2*np.pi*h))**1.1; p['leg'+sd]=dict(x=.09,z=.02+.14*v,y=.44*v,heel=20*v*(1-v)*2+6*v,yaw=3,k=(sx*.04,.9,1))
    return p
ex('high-knees',hknees,mode='loop',cam=(-56,7))
def fastf(u):
    p=squat_(.84,-.12,26,.17,10,-18,2); p.pop('leg'); k=np.sin(2*np.pi*u)
    for sd,sx,v in(('L',1,max(0,k)),('R',-1,max(0,-k))): p['leg'+sd]=dict(x=.19,z=0,y=.085*v,yaw=10,heel=26*v+12,k=(sx*.25,.3,1))
    p['pel']=(0,.86+.006*np.cos(4*np.pi*u),-.12); return up(p,arm=dict(fk=(30,70,0),el=96,curl=.6))
ex('fast-feet',fastf,mode='loop',cam=(-40,8))
def shuf(u):
    """quick side steps, low"""
    p=lwalk(u); p['pel']=(0,.80+.02*np.sin(2*np.pi*u)**2,-.16); p['rp']=(26,0,0); p['hd']=(-18,0,0); return up({k:v for k,v in p.items() if k!='arm'},arm=dict(fk=(36,62,0),el=88,curl=.5))
ex('lateral-shuffle',shuf,mode='loop',cam=(-14,8))
def skate(u):
    """jump from one leg to the other"""
    k=np.cos(2*np.pi*u); x=.42*np.tanh(2.2*k)/np.tanh(2.2); air=np.exp(-((((u-.25)%.5)-0)/.085)**2)+np.exp(-((((u-.25)%.5)-.5)/.085)**2); sg=np.tanh(3*k); L_=(sg+1)/2; y=.80+.16*air; p=dict(pel=(x*.86,y,-.10),rp=(34-14*air,0,14*sg),sp=(4,0,16*sg),hd=(-22,0,-8*sg)); 
    for sd,sx,w in(('L',1,L_),('R',-1,1-L_)):
        st=ease_(w); fx=x+sx*.02; bx=x-sx*0; # standing foot under the body, free foot crosses behind
        gx=(sx*.46)*st+(x-sx*.10*0-sx*.0)*(1-st); gz=0*st-.42*(1-st); gy=.0*st+.20*(1-st); p['leg'+sd]=dict(x=sx*(gx if st>.0 else gx)*1.0,z=gz,y=gy+.10*air*st,yaw=6,heel=(1-st)*46+10*air,k=(sx*.10,.0,1))
    for sd,sx,w in(('L',1,L_),('R',-1,1-L_)): p['arm'+sd]=dict(fk=(26+34*(1-w),84-150*w*.9,0),el=40+16*(1-w),curl=.4)
    return p
ex('skater-hop',skate,mode='loop',cam=(-10,8))
# ---------------------------------------------------------------- jumps
def hop(u,y=.10): return y*max(0,np.sin(np.pi*min(1,max(0,(u-.18)/.64))))
def jack(u,seal=False):
    k=(1-np.cos(2*np.pi*u))/2; a=abs(np.sin(2*np.pi*u)); y=.075*a**1.2; p=dict(pel=(0,.985+y-.050*k*(1),.0),rp=(2,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.09+.36*k,z=0,y=y,yaw=6+10*k,heel=20*a**.8,k=(.2,.2,1))); S_=.0
    if seal: th=rad(86*(1-k)+(-6)*k); return up(p,arm=dict(g=(.02+.0+.215*0+.60*np.cos(th)*0+ (.03+.80*(1-k)*0) if 0 else (.045*(1-k)*0+ .045+.76*np.sin(rad(90*k))),1.40+y-.05*k,.62*np.cos(rad(90*k))+.02),lat=(0,-1,0),fd=(np.sin(rad(90*k)),0,np.cos(rad(90*k))),e=(1,-.5,-.2),curl=.06))
    return up(p,arm=dict(fk=(8+158*k,6,0),el=8+6*a,curl=.08))
ex('jumping-jack',jack,mode='loop',cam=(-10,6)); ex('seal-jack',lambda u:jack(1-u,True) if 0 else jack(u,True),mode='loop',cam=(-24,8))
ex('jump-squat',flow((0,squat_(.62,-.18,36,arm=dict(fk=(44,-86,0),el=14))),(.26,up(stand(.17,14),pel=(0,1.035,.02),leg=dict(heel=30,y=0),arm=dict(fk=(100,80,0),el=8))),(.44,up(stand(.15,10),pel=(0,1.33,.02),leg=dict(heel=34,y=.29),arm=dict(fk=(150,70,0),el=6))),(.64,up(stand(.17,14),pel=(0,1.02,.01),leg=dict(heel=24,y=0),arm=dict(fk=(70,60,0),el=10))),(.84,squat_(.62,-.18,36,arm=dict(fk=(44,-86,0),el=14)))),mode='loop',cam=(-46,7))
def rope_(u):
    y=.055*abs(np.sin(np.pi*u*2))**1.2; return None
def jrope(u):
    a=max(0,np.sin(2*np.pi*(u-.05))); y=.06*a; p=dict(pel=(0,.985+y,.0),rp=(2,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.075,z=0,y=y,yaw=5,heel=16+16*a,k=(.05,.2,1))); w=2*np.pi*u; return up(p,arm=dict(g=(.43+.012*np.cos(w),.94+.018*np.sin(w)+y*.6,.12+.018*np.cos(w)),lat=(1,0,-.15),e=(.6,-.6,-1),we=0,curl=.95),w=u)
def ropel(c):
    """the rope: an arc from hand to hand that turns once per jump"""
    A_,B=c.grip('L'),c.grip('R'); t=2*np.pi*(c.p['w']+.30); r=1.02; m=(A_+B)/2; ax=nrm(A_-B); d=np.array([0,np.cos(t),np.sin(t)]); P=[]; 
    for k in np.linspace(0,1,26): f=np.sin(np.pi*k)**.62; x=np.cos(np.pi*k); P.append(m+ax*((np.linalg.norm(A_-B)/2)*x*(1+.10*np.sin(np.pi*k)))+d*r*f+np.array([0,0,0]))
    return P
ex('jump-rope',jrope,links=[(.006,96,ropel)],mode='loop',cam=(-24,7))
# ---------------------------------------------------------------- burpee family: key poses joined softly
_pt=body_line(solve_th(.645)); _pz=shy(_pt)[2]-.02
def toes(p,x=.12): return p
HZ=.36
def pk(th,down=0,**k):
    """push-up position with the hands at HZ"""
    q=body_line(solve_th(.645 if not down else .245),x=.12); d=HZ-(shy(body_line(solve_th(.645),x=.12))[2]-.02); q['pel']=(0,q['pel'][1],q['pel'][2]+d); q['leg']=dict(q['leg'],z=q['leg']['z']+d,k=(.1,-.2,1) if 0 else (.05,-1,.1)); return up(q,arm=palm(.235,HZ,6,e=(.62,.2,-.8)))
def crouch(hands=True): p=dict(pel=(0,.42,-.12),rp=(66,0,0),sp=(18,0,0),hd=(-24,0,0),leg=dict(x=.17,z=.0,yaw=14,heel=34,k=(.35,.3,1))); return up(p,arm=palm(.235,HZ,6,e=(.6,.2,-.8)))
def topj(y=0,arms=True): return dict(pel=(0,1.02+y,.02),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.14,z=0,yaw=10,y=y,heel=24 if y else 0,k=(.2,.2,1)),arm=dict(g=(.20,1.52+y+.56,.06),lat=(.2,0,-1),fd=(0,1,0),e=(1,-.3,.3),curl=.1) if arms else dict(g=(.27,.86+y,.02),lat=(0,0,-1),fd=(0,-1,.1),e=(.5,-.2,-1),curl=.2))
def feetz(p,z,heel,y=0): return up(p,leg=dict(z=z,heel=heel,y=y))
P_=pk(0); PZ=P_['leg']['z']; PH=P_['leg']['heel']
def burp(kind):
    A_=topj(0,False); C=crouch(); D=pk(0); E_=pk(0,1); J=topj(.20); S0=squat_(.58,-.18,34,.14,10); S0=up({k:v for k,v in S0.items() if k!='arm'},arm=dict(g=(.30,.70,.30),lat=(1,0,-.2),fd=(0,-.6,1),e=(.5,-.3,-1),curl=.2))
    mid=mix(C,D,.5); mid=up(mid,leg=dict(y=.05),pel=(0,.52,-.30))
    if kind=='burpee': return flow((0,A_),(.12,C),(.20,mid),(.27,D),(.38,E_),(.49,D),(.56,mid),(.63,C),(.80,J),(.92,up(S0,pel=(0,.80,-.09),rp=(18,0,0))))
    if kind=='half': return flow((0,A_),(.16,C),(.27,mid),(.36,D),(.50,D),(.59,mid),(.70,C),(.88,A_))
    if kind=='thrust': return flow((0,C),(.24,mid),(.40,D),(.56,D),(.74,mid),(.92,C))
    if kind=='sprawl': 
        SP=up(D,pel=(0,.20,D['pel'][2]+.02),rp=(62,0,0),sp=(-14,0,0),hd=(-8,0,0)); 
        return flow((0,S0),(.16,C),(.26,mid),(.38,SP),(.50,SP),(.62,mid),(.74,C),(.90,S0))
for sl,k in(('burpee','burpee'),('half-burpee','half'),('squat-thrust','thrust'),('sprawl','sprawl')): ex(sl,burp(k),mode='loop',cam=(-60,8))
def inch(u):
    """hands walk out to a plank and back, legs straight"""
    return None
FOLD=dict(pel=(0,.93,-.20),rp=(112,0,0),sp=(34,0,0),hd=(10,0,0),leg=dict(x=.11,z=0,yaw=6,k=(.05,.3,1)))
def inchf(u):
    v=(1-np.cos(2*np.pi*min(1,max(0,(u-.16)/.84))))/2 if u>.16 else 0; st=ease_(u/.16) if u<.16 else 1; 
    A_=dict(pel=(0,1.012,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.11,z=0,yaw=6,k=(.05,.3,1)))
    return st,v
def inchw(u):
    if u<.14 or u>.86:
        s=ease_(u/.14) if u<.14 else ease_((1-u)/.14); A_=dict(pel=(0,1.012,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.11,z=0,yaw=6,k=(.05,.3,1)),arm=dict(g=(.26,.86,.05),lat=(1,0,-.2),fd=(0,-1,.2),e=(.5,-.2,-1),curl=.12)); B=up(FOLD,arm=palm(.20,.30,6,e=(.5,.2,-1))); M=mix(A_,B,.5); return mix(A_,B,s)
    v=(1-np.cos(2*np.pi*(u-.14)/.72))/2; hz=.30+.98*v; S_=np.array([0,.605-.03*(1-v),hz-.02-.12*(1-v)]); 
    h=62*v; F_,_,_=rig.foot('L',.11,0,6,h,0); F_=F_*[0,1,1]; d=np.linalg.norm(S_-F_); lt=.475-.055*(1-v); ll=.905; c=(ll*ll+d*d-lt*lt)/(2*ll*d); c=min(1,max(-1,c)); e_=nrm(S_-F_); n_=np.array([0,e_[2],-e_[1]]); n_=n_ if n_[1]>0 else -n_; H_=F_+e_*ll*c+n_*ll*np.sqrt(1-c*c); t=nrm(S_-H_); p=dict(pel=tuple(H_),rp=(deg(atan2(t[2],t[1]))-17*(1-v),0,0),sp=(34*(1-v),0,0),hd=(10-24*v,0,0),leg=dict(x=.11,z=0,yaw=6,heel=h,k=(.05,.3,1)))
    n=4
    for sd,sx,o in(('L',1,0.),('R',-1,.5)):
        k=v*n+o; i=np.floor(k); fr=k-i; mv=ease_(min(1,max(0,(fr-.4)/.6))); z=.30+.98*min(1,max(0,(i+mv-o)/n)); y=.05*np.sin(np.pi*min(1,max(0,(fr-.4)/.6)))*(1 if .02<v<.98 else 0); b=palm(.20+.03*v,z,6,y,e=(.5,.2,-1)); p['arm'+sd]=b if sx>0 else mirror(b)
    return p
ex('inchworm',inchw,mode='loop',cam=(-64,8))
def hindu(u):
    """dive down between the hands, chest up, and back"""
    T0=(lambda s:pikeb((0,.98,-.16),0,az=-.70)); A_=pikeb((0,.98,-.16),0,az=-.70,hz=.42); D=body_line(solve_th(.235),az=-.70,x=.09); D=up(D,pel=(0,.30,D['pel'][2]),rp=(96,0,0),sp=(-6,0,0),arm=palm(.23,.42,10,e=(.6,.2,-.7))); C=up(D,pel=(0,.165,.245),rp=(54,0,0),sp=(-36,0,0),hd=(-14,0,0),arm=palm(.23,.42,10,e=(.6,.1,-.8))); return flow((0,A_),(.30,D),(.58,C),(.72,C))(u)
ex('hindu-push-up',hindu,mode='loop',cam=(-64,8))
def crab(u):
    p=dict(pel=(0,.30+.012*np.cos(4*np.pi*u),.02),rp=(-58,0,0),sp=(6,0,0),hd=(34,0,0)); st_=.22
    def fp(ph): ph%=1; return (st_*(-.5+ph/.55) if ph<.55 else st_*(.5-ease_((ph-.55)/.45)), 0 if ph<.55 else .06*np.sin(np.pi*(ph-.55)/.45))
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)): z,y=fp(u+ph); p['leg'+sd]=dict(x=.17,z=.42+z,y=y,yaw=8,k=(sx*.2,1,.3)); z2,y2=fp(u+ph+.5); b=palm(.25,-.44+z2,172,y2,e=(.5,.2,-1)); p['arm'+sd]=b if sx>0 else mirror(b)
    return p
ex('crab-walk',crab,mode='loop',cam=(-58,9))
print(len(BOOK))
