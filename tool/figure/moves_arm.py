from moves_row import *
# ---------------------------------------------------------------- curls
def ham(b,x=-.10): return (x,-sin(rad(b)),-cos(rad(b)))
def curlf(P,lat,x0=8,plane=(0,60),b0=10,b1=136,we=0,both=True,ab=None,other=None,lat1=None,e1=None,**k):
    """elbow bends, upper arm stays; lat may turn on the way up"""
    def f(s):
        a=dict(fk=((x0 if ab is None else ab[0]+(ab[1]-ab[0])*s),plane[0]+(plane[1]-plane[0])*0+30,0),el=b0+(b1-b0)*s,lat=ham(b0+(b1-b0)*s) if lat1=='h' else lat if lat1 is None else tuple(mix(lat,lat1,ease_(min(1,s*1.6)))),we=we,curl=.95); q={k_:v for k_,v in P.items() if k_!='arm'}
        return up(q,arm=a) if both else up(q,armL=a,armR=other or HIPR)
    return f
SUP=(-1,0,-.14); NEU=(0,0,-1); PRO=(1,0,-.1)
def cur(slug,lat,*g,P=None,cam=(-34,7),gear=(),mode='rep',**k): return ex(slug,curlf(P or stand(.13,10),lat,**k),*g,*gear,cam=cam,mode=mode)
def bcurl(slug,bar,w,o=-1,P=None,cam=(-46,7),x=.0,b0=12,b1=134,links=(),gear=(),drag=False,**k):
    """bar curl: elbows by the sides"""
    P=P or stand(.13,10); S_=shoulders(P); R=Rx(P['rp'][0]); ua,fa=rig.arm['L']['l1'],rig.arm['L']['l2']+.055
    def f(s):
        t=(-3-(22*s if drag else -6*s)); E_=S_+np.array([0,-cos(rad(t)),sin(rad(t))])*ua*.985; b=b0+(b1-b0)*s; d=np.array([0,-cos(rad(t+b)),sin(rad(t+b))]); H_=E_+d*fa
        if drag: H_=np.array([0,S_[1]-.60+.42*s,.150]); 
        return up({k_:v for k_,v in P.items() if k_!='arm'},bar=tuple(H_),hold=dict(w=w,o=o,e=(.22,-1,-.75 if drag else -.35),we=0))
    return ex(slug,f,('bar',bar),*gear,cam=cam,links=links,**k)
cur('bicep-curl',NEU,*DBL,lat1=SUP); cur('hammer-curl',NEU,*DBL,lat1='h'); cur('dumbbell-reverse-curl',PRO,*DBL,lat1=(1,0,-.2)); bcurl('ez-bar-curl',EZ,.12); bcurl('barbell-close-grip-curl',BB,.13); bcurl('wide-grip-barbell-curl',BB,.36); bcurl('reverse-curl',EZ,.16,o=1); bcurl('drag-curl',BB,.24,drag=True,cam=(-56,7))
def zott(u):
    """up with the palms up, down with the palms down"""
    s=(1-np.cos(2*np.pi*u))/2; upw=u<.5; t=ease_(min(1,max(0,(u-.42)/.16)))-ease_(min(1,max(0,(u-.92)/.08)))-0; r=rad(180*(1-t)-0); lat=(-cos(rad(180*t)),0,-sin(rad(180*t))*1.-.12); return up({k_:v for k_,v in stand(.13,10).items() if k_!='arm'},arm=dict(fk=(8,30,0),el=10+126*s,lat=lat,curl=.95))
ex('zottman-curl',zott,*DBL,mode='loop',cam=(-34,7))
def cbh(u):
    k=np.sin(2*np.pi*u); L_,R_=max(0,k)**1.4,max(0,-k)**1.4; q={k_:v for k_,v in stand(.13,10).items() if k_!='arm'}
    for sd,sx,v in(('L',1,L_),('R',-1,R_)): q['arm'+sd]=dict(fk=(8,30,-34*v),el=10+118*v,lat=(-.10*sx,-sin(rad(10+118*v)),-cos(rad(10+118*v))),curl=.95)
    return q
ex('cross-body-hammer-curl',cbh,*DBL,mode='loop',cam=(-22,7))
LSIT=lie(58,feet=(.26,.50)); LSIT=up(LSIT,hd=(2,0,0))
INC58=(fixed(),G.bench_inc(58,.80))
def incc(lat0,lat1): 
    def f(s): return up({k_:v for k_,v in LSIT.items() if k_!='arm'},arm=dict(fk=(34,-72,0) if 0 else (30,-78,0),el=8+122*s,lat=tuple(mix(lat0,lat1,ease_(min(1,s*1.5)))),pit=None,curl=.95))
    return f
def incf(lat0,lat1):
    S_=shoulders(LSIT); X=rig.pose(settle(LSIT))[1][IX['shL']][0]
    def f(s):
        E_=np.array([X+.02,S_[1]-.268,S_[2]-.02]); b=6+128*s; d=np.array([.0,-cos(rad(b)),sin(rad(b))]); H_=E_+d*(rig.arm['L']['l2']+.055); return up({k_:v for k_,v in LSIT.items() if k_!='arm'},arm=dict(g=tuple(H_),lat=ham(b) if lat1=='h' else tuple(mix(lat0,lat1,ease_(min(1,s*1.5)))),e=(.15,-1,-.45),we=0,curl=.95))
    return f
ex('incline-dumbbell-curl',incf(NEU,SUP),*DBL,INC58,cam=(-54,9)); ex('incline-hammer-curl',incf(NEU,'h'),*DBL,INC58,cam=(-54,9)); cur('seated-dumbbell-curl',NEU,*DBL,P=SITB,gear=SEATB,lat1=SUP,cam=(-42,8))
def conc(s,bar=False):
    p=dict(pel=(0,.555,-.08),rp=(38,0,0),sp=(12,0,0),hd=(-14,0,0),legL=dict(x=.30,z=.34,yaw=26,k=(.6,1,.4)),legR=dict(x=.30,z=.34,yaw=26,k=(-.6,1,.4))); X=rig.pose(settle(p))[1]; K_=X[IX['caL']]; E_=K_+np.array([-.115,-.055,.02]); b=10+118*s; d=np.array([-.55*sin(rad(b)),-cos(rad(b)),.62*sin(rad(b))]); d=nrm(d); H_=E_+d*(rig.arm['L']['l2']+.06)
    return up(p,armL=dict(g=tuple(H_),lat=(-.75,-.1,-.62) if 0 else (-.8,0,-.6),e=(.25,-.6,.1),we=0,curl=.95),armR=dict(wb=('tkR',(.02,-.30,.10),(-1,0,0),(-.2,-1,.2)),e=(.7,.1,-.5),eb=0,curl=.25))
BNK=(fixed((0,0,-.10),Ry(90)),G.bench_flat(.95)); ex('concentration-curl',conc,DBL[0],BNK,cam=(-22,8))
def bconc(s):
    p=dict(pel=(0,.555,-.08),rp=(40,0,0),sp=(12,0,0),hd=(-16,0,0),leg=dict(x=.36,z=.34,yaw=30,k=(.7,1,.4))); S_=shoulders(p); b=10+112*s; E_=S_+np.array([0,-.268,.03]); d=np.array([0,-cos(rad(b)),sin(rad(b))]); H_=E_+d*(rig.arm['L']['l2']+.055); return up(p,bar=tuple(H_),hold=dict(w=.13,o=-1,e=(.3,-1,-.2),we=0))
ex('barbell-concentration-curl',bconc,('bar',G.straightbar(.14,.52)),BNK,cam=(-34,9))
def spid(s):
    P=dict(pel=(0,.80,-.30),rp=(52,0,0),sp=(0,0,0),hd=(-12,0,0),leg=dict(x=.20,z=-.62,yaw=8,heel=34,k=(.15,.1,1))); S_=shoulders(P); b=6+122*s; E_=S_+np.array([0,-.27,.0]); d=np.array([0,-cos(rad(b)),sin(rad(b))]); H_=E_+d*(rig.arm['L']['l2']+.055); return up(P,bar=tuple(H_),hold=dict(w=.15,o=-1,e=(.2,-1,-.1),we=0))
ex('spider-curl',spid,('bar',EZ),(fixed((0,.0,-.34),Ry(180)),many(at(at(G.padbox(.28,.84),(0,0,-.42)),(0,.72,.0),Rx(38)),G.feet(-.62),G.feet(.10),rod((0,.04,-.60),(0,1.02,-.52),.024,G.FRAME,8,.1),rod((0,.04,.08),(0,.70,-.04),.024,G.FRAME,8,.1),box((-.03,0,-.62),(.03,.045,.10),G.FRAME,.13))),cam=(-60,9))
ex('band-biceps-curl',curlf(stand(.13,10),NEU,lat1=SUP),links=[(.0080,96,(lambda sd,sx:lambda c:[(sx*.125,.012,.12),c.grip(sd)])(sd,sx)) for sd,sx in(('L',1),('R',-1))],cam=(-40,7))
st1=up({k:v for k,v in ONE.items() if k!='arm'},legR=dict(fk=(58,4,0),kn=88,an=-20)); ex('stork-stance-curl',curlf(st1,NEU,lat1=SUP),*DBL,cam=(-40,7))
# ---------------------------------------------------------------- cables: a column in front (or behind), a pulley, one line
def CB(z,hp,x=0,top=2.10,yaw=0): return [(fixed((x,0,z),Ry(yaw)),G.column(top,.17)),(fixed((x,hp,z+(.10 if z<0 else -.10))),G.pulley())]
def wire(p,sd=None,off=(0,0,0)): return (.005,96,lambda c:[p,(np.array(c.p['bar']) if sd is None else c.grip(sd))+np.array(off)])
SHB=G.shortbar(.24); P1=stand(.13,10)
bcurl('cable-curl',SHB,.17,cam=(-58,7),gear=CB(.98,.20,top=1.9),links=[wire((0,.20,.86))])
def rope(c): return None
ROP=[(.008,96,(lambda sd:lambda c:[(c.grip('L')+c.grip('R'))/2+np.array(c.p.get('kn',(0,.16,.05))),c.grip(sd),c.grip(sd)-c.ax(sd,'lat')*-.055])(sd)) for sd in 'LR']
def ropew(p): return ROP+[(.005,96,lambda c:[p,(c.grip('L')+c.grip('R'))/2+np.array(c.p.get('kn',(0,.16,.05)))])]
def rhc(s): f=curlf(P1,NEU,lat1='h',b1=128); p=f(s); p['kn']=(0,-.10,.16-.06*s); return p
ex('rope-hammer-curl',rhc,*CB(.98,.20,top=1.9),links=ropew((0,.20,.86)),cam=(-58,7))
ex('single-arm-cable-curl',curlf(P1,SUP,both=False),('L',HND),*CB(.98,.20,x=.22,top=1.9),links=[wire((.22,.20,.86),'L')],cam=(-56,7))
def baye(s): P=lunge(pel=(0,.985,.06),lean=8,front=.26,back=-.26,heel=16); q={k:v for k,v in P.items() if k!='arm'}; return up(q,legL=dict(x=.10,z=-.24,heel=16,yaw=2),legR=dict(x=.10,z=.28,yaw=5),armL=dict(fk=(30,-86,0),el=8+118*s,lat=(-1,0,-.1),curl=.95),armR=HIPR)
ex('bayesian-cable-curl',baye,('L',HND),*CB(-1.02,.20,x=.22,top=1.9),links=[wire((.22,.20,-.90),'L')],cam=(-64,7))
FLIE=bridge(.112,.0,k=0); FLIE={k:v for k,v in bridge(.112).items() if k!='arm'}
def lcur(s,w=.17):
    S_=shoulders(FLIE); b=8+118*s; E_=S_+np.array([0,-.0,.268]) ; d=np.array([0,sin(rad(b)),cos(rad(b))]); H_=E_+d*(rig.arm['L']['l2']+.055); return up(FLIE,bar=tuple(H_+[0,.02,0]),hold=dict(w=w,o=-1,e=(.2,-.6,1),we=0))
for sl,w in(('cable-lying-curl',.17),('cable-lying-close-grip-curl',.085)): ex(sl,(lambda w:lambda s:lcur(s,w))(w),('bar',G.shortbar(max(.14,w+.07))),*CB(1.12,.20,top=1.75),links=[wire((0,.20,1.00))],cam=(-62,11))
preach('cable-preacher-curl',(lambda c:(c.p['Rbar'],np.array(c.p['bar'])),SHB),w=.15); BOOK['cable-preacher-curl'].gear+=[(h,g.done()) for h,g in CB(1.36,.20,top=1.9)]; BOOK['cable-preacher-curl'].links=[wire((0,.20,1.24))]
def ckc(s):
    p=dict(pel=(0,.525,-.10),rp=(24,0,0),sp=(10,0,0),hd=(-10,0,0),leg=dict(fk=(24,5,0),kn=94,an=-60)); S_=shoulders(p); E_=np.array([.10,.60,S_[2]+.22]); b=104-92*s; d=nrm(np.array([0,sin(rad(88-b*-1*0-b*0))*0+cos(rad(b))*-1*-1*0,0])) if 0 else np.array([0,cos(rad(180-b*1.0-0)) if 0 else -cos(rad(b)),sin(rad(b))]); H_=E_+np.array([0,.06+.18*(1-s)-.06*s,.10+.20*s])*1.0; return up(p,arm=dict(g=(.06,H_[1],H_[2]),lat=(0,-1+1.0*0,-.5),e=(.25,-1,.0),we=0,curl=.9))
def kce(s):
    """kneeling, elbows on the bench, forearms push down and forward"""
    p=dict(pel=(0,.525,-.36),rp=(40,0,0),sp=(12,0,0),hd=(-22,0,0),leg=dict(fk=(40,5,0),kn=94,an=-60)); E_=np.array([.15,.52,.14]); b=112*(1-s)-2*s; d=np.array([0,sin(rad(b)),cos(rad(b))]); H_=E_+d*(rig.arm['L']['l2']+.055); return up(p,bar=(0,H_[1],H_[2]),hold=dict(w=.12,o=1,e=(.3,-1,.4),we=0))
ex('cable-kneeling-concentration-extension',kce,('bar',G.shortbar(.20)),(fixed((0,.02,.20),Ry(90)),G.bench_flat(.70)),*CB(-1.10,1.02,top=1.75),links=[(.005,96,lambda c:[(0,1.02,-.98),np.array(c.p['bar'])])],cam=(-62,9))
# ---------------------------------------------------------------- triceps
def pushd(slug,bar,w,lat=None,o=1,P=None,b0=104,b1=8,cam=(-58,7),one=False,gear=None,kn=None,links=None,spread=0,**k):
    P=P or up(P1,rp=(8,0,0),hd=(-4,0,0)); S_=shoulders(P); X=rig.pose(settle(P))[1][IX['shL']][0]
    def f(s):
        t=4; E_=S_+np.array([0,-cos(rad(t)),sin(rad(t))])*.268; b=b0+(b1-b0)*s; d=np.array([0,-cos(rad(b)),sin(rad(b))]); H_=E_+d*(rig.arm['L']['l2']+.055); q={k_:v for k_,v in P.items() if k_!='arm'}; xx=w+spread*s
        a=dict(g=(xx,H_[1],H_[2]),lat=lat,e=(.25,-1,-.3),we=0,curl=.95)
        if one: return up(q,armL=a,armR=HIPR)
        if lat is not None: return up(q,arm=a,**({} if kn is None else dict(kn=tuple(mix(kn[0],kn[1],s)))))
        return up(q,bar=tuple(H_),hold=dict(w=w,o=o,e=(.25,-1,-.3),we=0))
    return ex(slug,f,*([('bar',bar)] if bar is not None else []),*([('L',HND)] if one else []),*(gear or CB(.86,1.84,top=1.92)),links=links or [wire((0,1.84,.74))],cam=cam,**k)
pushd('tricep-pushdown',SHB,.14); pushd('reverse-grip-triceps-pushdown',SHB,.14,o=-1); VB3=many(rod((-.13,-.05,0),(0,.05,0),.0145,G.STEEL,8,.03),rod((.13,-.05,0),(0,.05,0),.0145,G.STEEL,8,.03)); pushd('v-bar-pushdown',VB3,.09); pushd('rope-tricep-pushdown',None,.055,lat=(.25,-.75,-.6) if 0 else (0,-.55,-.8),kn=((0,.17,.05),(0,.24,.06)),spread=.09,links=ropew((0,1.84,.74))); pushd('single-arm-cable-pushdown',None,.20,lat=(1,0,0),one=True,gear=CB(.86,1.84,x=.20,top=1.92),links=[wire((.20,1.84,.74),'L')])
def ohx(slug,*g,P=None,w=.12,kind='bar',lat=None,one=False,cam=(-62,7),gear=(),b0=122,b1=10,links=(),**k):
    """upper arms by the ears, forearms drop behind the head and straighten"""
    P=P or stand(.14,10)
    def f(s):
        q={k_:v for k_,v in P.items() if k_!='arm'}; S_=shoulders(P)+np.array([0,.045,0]); t=8; E_=S_+np.array([0,cos(rad(t)),-sin(rad(t))*-.4])*.268; b=b0+(b1-b0)*s; d=np.array([0,cos(rad(b)),-sin(rad(b))]); H_=E_+d*(rig.arm['L']['l2']+.055); la=np.cross((1,0,0),d)
        a=dict(g=(w,H_[1],H_[2]),lat=tuple(la) if lat is None else lat,e=(.30,1,.35),we=0,curl=.95)
        if one: return up(q,armL=a,armR=HIPR)
        return up(q,bar=tuple(H_),hold=dict(w=w,o=1,e=(.30,1,.35),we=0)) if kind=='bar' else up(q,arm=a)
    return ex(slug,f,*g,*gear,cam=cam,links=links,**k)
SDB2=lambda c:(lambda d:(np.stack([-d,np.array([1.,0,0]),np.cross(-d,[1.,0,0])],1),(c.grip('L')+c.grip('R'))/2+d*.02))(nrm((c.grip('L')+c.grip('R'))/2-(c.bone('faL')+c.bone('faR'))/2))
ohx('overhead-tricep-extension',(SDB2,G.dumbbell(.30,.066)),kind='db',w=.045,P=SITB,gear=[SEATB[0]]); ohx('dumbbell-overhead-tricep-extension',(SDB2,G.dumbbell(.30,.066)),kind='db',w=.045); ohx('barbell-seated-overhead-triceps-extension',('bar',EZ),P=SITB,gear=SEATB); ohx('barbell-behind-head-triceps-extension',('bar',EZ)); ohx('single-arm-dumbbell-tricep-extension',DBL[0],kind='db',w=.17,lat=(1,0,0),one=True,cam=(-40,7))
def cinc(s):
    P=lie(38,feet=(.26,.50)); S_=shoulders(P); E_=S_+np.array([0,.25,-.08]); b=118-112*s; a0=72; d=np.array([0,sin(rad(a0+b)),cos(rad(a0+b))]); H_=E_+d*(rig.arm['L']['l2']+.055); return up({k:v for k,v in P.items() if k!='arm'},bar=tuple(H_),hold=dict(w=.12,o=1,e=(.3,1,-.2),we=0))
ex('cable-incline-triceps-extension',cinc,('bar',SHB),INC(38),*CB(-1.38,.30,top=1.75),links=[wire((0,.30,-1.26))],cam=(-60,9))
skull('cable-lying-triceps-extension',('bar',SHB),FB); BOOK['cable-lying-triceps-extension'].gear+=[(h,g.done()) for h,g in CB(-1.42,.30,top=1.75)]; BOOK['cable-lying-triceps-extension'].links=[wire((0,.30,-1.30))]
def kick(s):
    P=bent(62,.90,-.17,.14,10,hd=-18); S_=shoulders(P); u=nrm(np.array([0,.30,-1])); E_=S_+u*.265; b=96*(1-s)+4*s; d=np.array([0,-sin(rad(b))*1.0+.30*cos(rad(b))*.6,-cos(rad(b))]); d=nrm(d); H_=E_+d*(rig.arm['L']['l2']+.055); return up({k:v for k,v in P.items() if k!='arm'},arm=dict(g=(.23,H_[1],H_[2]),lat=tuple(np.cross((1,0,0),d)*-1 if 0 else -np.cross(d,(1,0,0))*-1*-1),e=(.25,.6,-1),we=0,curl=.95))
ex('tricep-kickback',kick,*DBL,cam=(-62,8))
def bwt(s):
    """bodyweight extension against a bar: body straight, elbows bend, head goes under the bar"""
    hy=.92; p=body_line(solve_th(hy+.50-.34*s,az=-.92),az=-.92,hd=-6); return p
_zb=shy(bwt(0))[2]
ex('bodyweight-tricep-extension',lambda s:up(bwt(s),arm=dict(g=(.16,.92,_zb+.14),lat=(1,0,0),e=(.2,-.95,.9),we=0,curl=.95)),(fixed((0,.92,_zb+.14)),many(G.pullbar(.62),*[rod((s*.60,-.89,0),(s*.60,.02,0),.022,G.FRAME,8,.1) for s in(-1,1)],*[box((s*.60-.03,-.92,-.24),(s*.60+.03,-.875,.24),G.FRAME,.12) for s in(-1,1)])),cam=(-62,8))
print(len(BOOK))
