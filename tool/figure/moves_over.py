from moves_press import *
# ---------------------------------------------------------------- overhead presses
def sitp(z=0.,h=.445,lean=0,fz=.44,x=.17,**k): return up(dict(pel=(0,h+.105,z),rp=(-lean,0,0),sp=(3,0,0),hd=(2,0,0),leg=dict(x=x,z=z+fz,yaw=12,k=(.3,1,.4)),arm=dict(fk=(8,0,0),el=10)),**k)
def ohp(slug,*g,P=None,w=.29,kind='bar',lat=None,b0=(-.02,.16),top=.60,e=(.45,-1,.12),we=-14,cam=(-35,7),wt=None,gear=(),hold=None,**k):
    """from the collarbone to overhead; b0: height and depth measured from the shoulders"""
    P=P or stand(.15,12); S_=shoulders(P)
    def f(s):
        v=ease_(s); b=S_+np.array([0,b0[0]+(top+.02-b0[0])*s,b0[1]*(1-ease_(min(1,s*1.35)))+.0*s])
        if kind=='bar': return up(P,bar=tuple(b),hold=dict(w=w,o=1,e=e,we=we,cl=(3*s,0),**(hold or {})))
        x=w[0]+(w[1]-w[0])*s; return up(P,arm=dict(g=(x,b[1],b[2]),lat=mix(lat[0],lat[1],s) if isinstance(lat[0],tuple) else lat,e=e,we=we,curl=.95))
    return ex(slug,f,*g,*gear,cam=cam,**k)
SEATB=[(fixed((0,0,-.03)),many(at(G.padbox(.32,.36),(0,.445,.05)),at(box((-.15,0,-.065),(.15,.70,0),G.PAD,.075),(0,.455,-.115),Rx(-6)),G.feet(-.34),G.feet(.18),G.post(.10,.39),rod((0,.04,-.34),(0,.72,-.20),.024,G.FRAME,8,.1),box((-.03,0,-.34),(.03,.045,.18),G.FRAME,.12)))]
SITB=sitp(.0,lean=4)
ohp('overhead-press',('bar',BB)); ohp('barbell-seated-overhead-press',('bar',BB),P=SITB,gear=SEATB,cam=(-38,8)); 
DPL=dict(kind='db',w=(.38,.19),lat=((1,0,.12),(1,0,.0)),b0=(.09,.02),e=(1,-1,.15),top=.62,we=-4)
ohp('standing-dumbbell-press',*DBL,**DPL); ohp('seated-dumbbell-press',*DBL,P=SITB,gear=SEATB,cam=(-38,8),**DPL)
def pushp(s):
    """a small dip of the knees, then the press"""
    d=ease_(min(1,s/.22))-ease_(min(1,max(0,(s-.22)/.18))); v=max(0,(s-.30)/.70); P=mix(stand(.15,12),squat_(.86,-.04,4,.15,12,-2,0),d); S_=shoulders(P); y=-.02+.64*v; return up(P,bar=(0,S_[1]+y,S_[2]+.16*(1-ease_(min(1,v*1.35)))),hold=dict(w=.29,o=1,e=(.45,-1,.12),we=-14,cl=(3*v,0)))
ex('push-press',pushp,('bar',BB))
def arnold(s): 
    P=SITB; S_=shoulders(P); a=100*(1-ease_(min(1,s*1.4))); la=(cos(rad(a))*1-0*sin(rad(a)),0,sin(rad(a)) if 0 else -sin(rad(a))*0+.0) ; t=rad(180*(1-ease_(min(1,s*1.25)))); la=(cos(t),0,-sin(t)*1.); x=.15+.20*sin(rad(90*min(1,s*1.6)))-.15*max(0,(s-.55)/.45); return up(P,arm=dict(g=(x,S_[1]-.02+.64*s,S_[2]+.19*(1-ease_(min(1,s*1.5)))),lat=la,e=(1*min(1,s*1.8)+.12,-1,.6*(1-min(1,s*1.6))),we=0,curl=.95))
ex('arnold-press',arnold,*DBL,*SEATB,cam=(-34,8)); 
def oneover(slug,P,g,side=True,cam=(-32,7),gear=()):
    S_=shoulders(P); x0=rig.pose(settle({k:v for k,v in P.items() if k!='arm'}))[1][IX['shL']][0]
    def f(s): p=dict(P); p.pop('arm',None); return up(p,armL=dict(g=(x0+.13-.09*s,S_[1]+.06+.56*s,S_[2]+.10*(1-s)),lat=mix((.5,0,-.8),(1,0,-.1),s),e=(1,-1,.1),we=0,curl=.95),armR=dict(wb=('pelvis',(.176,.075,.035),(-.25,-1,.10),(-.45,-.1,1.)),e=(1.,.12,-.55),curl=.30))
    return ex(slug,f,g,*gear,cam=cam)
oneover('single-arm-dumbbell-shoulder-press',stand(.15,12),DBL[0])
def kbo(sd,s0=0):
    """kettlebell in the press: the bell lies against the back of the forearm"""
    def f(c): la,m=c.ax(sd,'lat'),c.ax(sd,'m'); d=nrm(nrm(c.bone('fa'+sd)-c.grip(sd))*.72-m*.72); x=orth(la,d); return np.stack([x,-d,np.cross(x,-d)],1),c.grip(sd)
    return f
KBP=[(kbo('L'),G.kettlebell(.090)),(kbo('R'),G.kettlebell(.090))]; KPL=dict(kind='db',w=(.27,.20),lat=((.3,0,-.95),(1,0,-.1)),b0=(.03,.13),e=(.7,-1,.1),top=.62,we=0)
ohp('kettlebell-two-arm-military-press',*KBP,**KPL); ohp('kettlebell-seated-military-press',*KBP,P=SITB,gear=SEATB,cam=(-38,8),**KPL); oneover('kettlebell-one-arm-military-press',stand(.15,12),KBP[0])
def karn(s): 
    P=stand(.15,12); p=dict(P); p.pop('arm'); S_=shoulders(P); t=rad(170*(1-ease_(min(1,s*1.25)))); x0=.222; return up(p,armL=dict(g=(x0-.07+.20*sin(pi*min(1,s*1.1))*.8+.03*s,S_[1]-.0+.62*s,S_[2]+.18*(1-ease_(min(1,s*1.5)))),lat=(cos(t),0,-sin(t)),e=(1*min(1,s*1.8)+.15,-1,.5*(1-min(1,s*1.6))),we=0,curl=.95),armR=dict(wb=('pelvis',(.176,.075,.035),(-.25,-1,.10),(-.45,-.1,1.)),e=(1.,.12,-.55),curl=.30))
ex('kettlebell-arnold-press',karn,KBP[0],cam=(-30,7))
# landmine press, one arm
def lmp(s): 
    P=lunge(pel=(0,.985,-.02),lean=10-2*s,front=.24,back=-.34,heel=20); p=dict(P); p.pop('arm'); return up(p,legL=dict(x=.11,z=-.34,heel=20,yaw=2),legR=dict(x=.11,z=.24,yaw=5),armL=dict(g=(.17-.09*s,.03+2.06*sin(rad(40+17*s)),1.80-2.06*cos(rad(40+17*s))),lat=(-.25,-.35,-.9),e=(.6,-1,-.2),we=0,curl=.85),armR=HIP_['arm'] if 0 else dict(wb=('pelvis',(.176,.075,.035),(-.25,-1,.10),(-.45,-.1,1.)),e=(1.,.12,-.55),curl=.30))
LP0=np.array([.06,.03,1.80]); ex('landmine-press',lmp,(lambda c:(minrot((0,0,1),nrm(c.grip('L')-LP0)),LP0),G.lever(2.12)),cam=(-62,7))
# ---------------------------------------------------------------- raises
def raise_(slug,a0,a1,plane,*g,P=None,el=12,lat0=None,lat1=None,cam=(-28,7),both=True,sw=0,arm=None,**k):
    P=P or stand(.14,10)
    def f(s):
        ab=a0+(a1-a0)*s; pl=plane if not isinstance(plane,tuple) else plane[0]+(plane[1]-plane[0])*s; A_=dict(fk=(ab,pl,0),el=el,lat=tuple(mix(lat0,lat1,s)),curl=.95); return up(P,arm=A_) if both else up({q:v for q,v in P.items() if q!='arm'},armL=A_,armR=HIPR)
    return ex(slug,f,*g,cam=cam,**k)
HIPR=dict(wb=('pelvis',(.176,.075,.035),(-.25,-1,.10),(-.45,-.1,1.)),e=(1.,.12,-.55),curl=.30)
raise_('lateral-raise',8,88,(20,8),*DBL,lat0=(.15,0,-1),lat1=(.1,0,-1),el=14); raise_('front-raise',14,90,(74,86),*DBL,lat0=(1,0,-.12),lat1=(1,0,0),el=8,cam=(-48,7))
PLT=(lambda c:(np.eye(3) if 0 else np.stack([nrm(np.cross((c.grip('L')-c.grip('R')),nrm((c.grip('L')+c.grip('R'))/2-(c.bone('shL')+c.bone('shR'))/2))),np.array([1.,0,0]),nrm(np.cross(nrm(np.cross((c.grip('L')-c.grip('R')),nrm((c.grip('L')+c.grip('R'))/2-(c.bone('shL')+c.bone('shR'))/2))),(1.,0,0)))],1),(c.grip('L')+c.grip('R'))/2),G.plate(.19,.034))
def plr(s): 
    P=stand(.14,10); S_=shoulders(P); t=rad(16+76*s); d=np.array([0,-cos(t),sin(t)]); H_=S_+d*.565; u=np.array([0,sin(t),cos(t)]); return up(P,arm=dict(g=(.185,H_[1],H_[2]),lat=tuple(-u*1.),fd=tuple(d*1.+np.array([0,0,0])),e=(.7,-.6,-.2),curl=.8))
ex('plate-front-raise',plr,PLT,cam=(-46,7))
def bfr(s): 
    P=stand(.14,10); S_=shoulders(P); t=rad(12+80*s); H_=S_+np.array([0,-cos(t),sin(t)])*.60; return up(P,bar=tuple(H_),hold=dict(w=.24,o=1,e=(.6,-.7,-.2),we=0))
def bfp(s): P=lie(0); S_=shoulders(P); t=rad(103*(1-s)-62*s); d=np.array([0,cos(t),-sin(t)]); H_=S_+d*.595; return up(P,bar=tuple(H_),hold=dict(w=.20,o=1,e=(.9,.2,-.2),we=0))
ex('barbell-front-raise-and-pullover',bfp,('bar',G.straightbar()),FB,cam=(-60,12))
# upright rows and shrugs
def upr(slug,*g,w=.13,kind='bar',lat=(1,0,0),y0=.80,y1=1.36,z=.135,cam=(-32,7),P=None,**k):
    P=P or stand(.13,10); f=lambda s:up(P,**(dict(bar=(0,y0+(y1-y0)*s,z+.02*s),hold=dict(w=w,o=1,e=(1,.55,-.15),we=0)) if kind=='bar' else dict(arm=dict(g=(w,y0+(y1-y0)*s,z+.02*s),lat=lat,e=(1,.55,-.15),we=0,curl=.95)))); return ex(slug,f,*g,cam=cam,**k)
upr('upright-row',('bar',EZ)); upr('dumbbell-upright-row',*DBL,kind='db',w=.17); upr('smith-upright-row',('bar',smithbar()),(fixed((0,0,.145)),RAIL()),w=.20,cam=(-38,7)); upr('band-upright-row',kind='db',w=.09,links=[(.0075,96,lambda c:[(.12,.012,.12),c.grip('L')]),(.0075,96,lambda c:[(-.12,.012,.12),c.grip('R')])])
def shrug(slug,ar,*g,cam=(-28,7),P=None,**k):
    P=P or stand(.13,10); f=lambda s:up(up(P,**ar(s)),**{}); return ex(slug,f,*g,cam=cam,**k)
CLS=lambda s:(17*s,-2*s)
shrug('dumbbell-shrug',lambda s:dict(arm=dict(fk=(9,5,0),el=5,lat=(0,0,-1),curl=.95,cl=CLS(s))),*DBL); shrug('shrug',lambda s:dict(bar=(0,.775+.070*s,.135),hold=dict(w=.27,o=1,e=(.4,0,-1),we=0,cl=CLS(s))),('bar',BB),cam=(-34,7)); shrug('smith-shrug',lambda s:dict(bar=(0,.775+.070*s,.135),hold=dict(w=.27,o=1,e=(.4,0,-1),we=0,cl=CLS(s))),('bar',smithbar()),(fixed((0,0,.135)),RAIL()),cam=(-38,7))
# bent-over raises
BENT=up(hinge(.90,-.20,72,.14,10,hd=-20)); 
def rear(slug,P,*g,cam=(-40,10),lo=6,hi=84,**k): return raise_(slug,lo,hi,(60,2),*g,P=P,lat0=(.35,0,-1),lat1=(.0,0,-1) if 0 else (.05,0,-1),el=16,cam=cam,**k)
rear('rear-delt-fly',BENT,*DBL)
def lrl(s):
    P=dict(pel=(0,.765,-.10),rp=(90,0,0),sp=(-4,0,0),hd=(-16,0,0),leg=dict(x=.10,z=-1.06,yaw=2,heel=74,k=(.05,-1,.2))); S_=shoulders(P); t=rad(4+80*s); return up(P,arm=dict(g=(.215+.55*sin(t),S_[1]-.55*cos(t),S_[2]),lat=(.1,0,-1),e=(.6,.7,-.1),we=0,curl=.95))
ex('lying-rear-lateral-raise',lrl,*DBL,(fixed((0,0,.24)),many(at(G.padbox(.28,1.05),(0,.665,0)),G.feet(-.36),G.feet(.36),G.post(-.36,.605),G.post(.36,.605))),cam=(-46,14))
