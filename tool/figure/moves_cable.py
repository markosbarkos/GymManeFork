from moves_arm import *
# ---------------------------------------------------------------- cable and band moves
def two_(z=0,x=.78,hp=1.84,top=1.92): return [(fixed((s*x,0,z),Ry(90)),G.column(top,.17)) for s in(1,-1)]+[(fixed((s*(x-.10),hp,z),Ry(90)),G.pulley()) for s in(1,-1)]
def wires2(p): return [(.005,96,(lambda sd,sx:lambda c:[(sx*p[0],p[1],p[2]),c.grip(sd)])(sd,sx)) for sd,sx in(('L',1),('R',-1))]
HH=[('L',HND),('R',HND)]
def cfly(s):
    P=lunge(pel=(0,.985,.02),lean=16,front=.24,back=-.26,heel=16); S_=shoulders(P); t=rad(12+66*s); r=.56; q={k:v for k,v in P.items() if k!='arm'}; return up(q,arm=dict(g=(.235+r*cos(t)*(1)-.10*s,S_[1]-.04-.24*s,S_[2]+r*sin(t)),lat=(-.2,-1,0) if 0 else (0,-1,.1),e=(1,-.35,-.45),we=0,curl=.95))
ex('cable-fly',cfly,*two_(-.18,.92),*HH,links=wires2((.82,1.84,-.18)),cam=(-26,8))
def lfly(a):
    P=lie(a,feet=(.26,.50) if a else (.27,.52)); S_=shoulders(P)
    def f(s): t=rad(80-74*s); return up(P,arm=dict(g=(.235+.56*sin(t)-.12*s,S_[1]+.56*cos(t),S_[2]+.02),lat=(0,0,-1),e=(1,-.9,-.05),we=0,curl=.95))
    return f,S_
for sl,a,b in(('flat-bench-cable-fly',0,FB),('incline-cable-fly',38,INC(38))): f_,S_=lfly(a); ex(sl,f_,*two_(S_[2],.98,.24,1.35),*HH,b,links=wires2((.88,.24,S_[2])),cam=(-40,13))
raise_('cable-front-raise',12,88,(74,86),('L',HND),P=P1,lat0=(1,0,-.12),lat1=(1,0,0),el=8,cam=(-60,7),both=False); BOOK['cable-front-raise'].gear+=[(h,g.done()) for h,g in CB(-.80,.20,x=.22,top=1.9)]; BOOK['cable-front-raise'].links=[wire((.22,.20,-.68),'L')]
def clat(s): q={k:v for k,v in P1.items() if k!='arm'}; t=-8+94*s; return up(q,armL=dict(fk=(max(2,t),14 if t>4 else 60,0),el=12,lat=(.1,0,-1),curl=.95) if 0 else dict(g=tuple(np.array([.222+.595*sin(rad(t)),1.486-.595*cos(rad(t)),.13-.06*s])),lat=(.1,0,-1),e=(.5,.2,-1) if 0 else (.3,-.6,-1),we=0,curl=.95),armR=HIPR)
ex('cable-lateral-raise',clat,('L',HND),(fixed((-.90,0,.10),Ry(90)),G.column(1.9,.17)),(fixed((-.80,.20,.10),Ry(90)),G.pulley()),links=[(.005,96,lambda c:[(-.78,.20,.10),c.grip('L')])],cam=(-16,8))
def cint(s): q={k:v for k,v in P1.items() if k!='arm'}; t=rad(68-108*s); E_=np.array([.262,1.225,.0]); return up(q,armL=dict(g=(E_[0]+.335*sin(t),1.215,E_[2]+.335*cos(t)),lat=(0,-1,0),e=(.15,-1,-.2),we=0,curl=.95),armR=HIPR)
ex('cable-internal-rotation',cint,('L',HND),(fixed((1.10,0,.20),Ry(90)),G.column(1.9,.17)),(fixed((1.0,1.20,.20),Ry(90)),G.pulley()),links=[(.005,96,lambda c:[(.98,1.20,.20),c.grip('L')])],cam=(-24,14))
# legs on the cable
CUF=lambda sd:((lambda c:(c.rot('cb'+sd),c.bone('ft'+sd)*.80+c.bone('ca'+sd)*.20)),tube([(.052*cos(2*pi*k/12),0,.056*sin(2*pi*k/12)-.004) for k in range(13)],.013,70,6))
def cleg(slug,fk0,fk1,col,p,sup,cam,hold,lean=0,leg='R'):
    def f(s):
        P=dict(pel=(.05 if leg=='R' else -.05,1.012,.012),rp=(lean,0,0),sp=(0,0,0),hd=(-lean*.4,0,0)); st_,mv=('L','R') if leg=='R' else ('R','L'); P['leg'+st_]=dict(x=.075,z=0,yaw=5); P['leg'+mv]=dict(fk=tuple(mix(fk0,fk1,s)),kn=6,an=0); return up(P,**hold)
    return ex(slug,f,*col,CUF(leg),*sup,links=[(.005,96,lambda c:[p,c.bone('ft'+leg)*.80+c.bone('ca'+leg)*.20])],cam=cam)
TOWH=lambda z:dict(arm=dict(g=(.17,1.30,z-.02),lat=(0,-1,0),e=(.5,-.8,-.3),curl=.9))
cleg('cable-kickback',(8,2,0),(-27,2,0),CB(.62,.20,top=1.9),(0,.20,.50),[],(-66,7),TOWH(.60),lean=18)
def sidepole(x): return [(fixed((x,0,.10),Ry(90)),G.column(1.9,.17))]
HS=lambda x:dict(armL=dict(g=(x,1.24,.27),lat=(0,-1,0),e=(.5,-.8,-.4),curl=.95),armR=HIPR)
cleg('cable-standing-hip-abduction',(2,-10,0),(2,34,0),[*sidepole(.70),(fixed((.60,.20,.10),Ry(90)),G.pulley())],(.58,.20,.10),[],(-14,7),HS(.70)); 
def cadd(slug='cable-standing-hip-adduction'):
    def f(s): P=dict(pel=(.05,1.012,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.075,z=0,yaw=5),legR=dict(fk=(8+4*s,32-46*s,0),kn=6,an=0)); return up(P,armR=dict(g=(-.74,1.22,.10),lat=(0,-1,0),e=(-.5,-.8,-.4),curl=.9) if 0 else HIPR,armL=dict(fk=(30,10,0),el=14))
    return ex(slug,f,(fixed((-1.12,0,.08),Ry(90)),G.column(1.9,.17)),(fixed((-1.02,.20,.08),Ry(90)),G.pulley()),CUF('R'),links=[(.005,96,lambda c:[(-1.0,.20,.08),c.bone('ftR')*.80+c.bone('caR')*.20])],cam=(-14,7))
cadd()
# rear delts
def crf(s): t=rad(8+80*s); q={k:v for k,v in P1.items() if k!='arm'}; S_=shoulders(P1); return up(q,armL=dict(g=(.02+.0+ (.80*sin(t)-.06),S_[1]+.02,S_[2]+.56*cos(t)),lat=(0,-1,0),e=(1,-.2,-.2),we=0,curl=.95),armR=dict(g=(-(.02+(.80*sin(t)-.06)),S_[1]-.03,S_[2]+.56*cos(t)),lat=(0,-1,0),e=(-1,-.2,-.2),we=0,curl=.95))
def xw(p,z): return [(.005,96,lambda c:[(-p[0],p[1],z),c.grip('L')]),(.005,96,lambda c:[(p[0],p[1],z),c.grip('R')])]
def crf2(s): t=rad(-14+92*s); q={k:v for k,v in P1.items() if k!='arm'}; S_=shoulders(P1); X=.225; r=.585; return up(q,arm=dict(g=(X+r*sin(t),S_[1]+.0,S_[2]+r*cos(t)),lat=(0,-1,0),e=(1,-.25,-.2),we=0,curl=.95))
ex('cable-rear-delt-fly',crf2,*[(fixed((s*.52,0,1.0)),G.column(1.92,.15)) for s in(1,-1)],*[(fixed((s*.52,1.52,.90)),G.pulley()) for s in(1,-1)],*HH,links=xw((.52,1.52),.88),cam=(152,11))
rear('cable-bent-over-rear-delt-raise',BENT,*HH,cam=(-36,11),lo=-4,hi=80); BOOK['cable-bent-over-rear-delt-raise'].gear+=[(h,g.done()) for h,g in two_(.24,1.02,.20,1.5)]; BOOK['cable-bent-over-rear-delt-raise'].links=[(.005,96,lambda c:[(-.90,.20,.24),c.grip('L')]),(.005,96,lambda c:[(.90,.20,.24),c.grip('R')])]
def crow(slug,z1,y,lat,e,pull,w0=.10,w1=.30,**k): return None
def crdr(s): 
    P=up(stand(.16,10),pel=(0,.93,-.10),rp=(-4,0,0),leg=dict(z=.06,k=(.2,.4,1))); S_=shoulders(P); q={k:v for k,v in P.items() if k!='arm'}; return up(q,bar=(0,S_[1]-.06+.04*s,S_[2]+.60-.38*s),hold=dict(w=.36,o=1,e=(1,.05,-.35),we=0,cl=(0,8-14*s)))
ex('cable-rear-delt-row',crdr,('bar',G.shortbar(.44)),*CB(1.35,1.40,top=1.92),links=[wire((0,1.40,1.23))],cam=(-56,9))
shrug('cable-shrug',lambda s:dict(bar=(0,.775+.070*s,.145),hold=dict(w=.20,o=1,e=(.4,0,-1),we=0,cl=CLS(s))),('bar',G.shortbar(.28)),*CB(.95,.20,top=1.9),links=[wire((0,.20,.83))],cam=(-54,7)); upr('cable-upright-row',('bar',SHB),w=.13,cam=(-54,7)); BOOK['cable-upright-row'].gear+=[(h,g.done()) for h,g in CB(.95,.20,top=1.9)]; BOOK['cable-upright-row'].links=[wire((0,.20,.83))]
# rotation
def woodf(hi=True,x=.92):
    def f(s):
        yw=34-68*s if 0 else 30-62*s; P=dict(pel=(.06-.12*s,.955-.05*s,.0),rp=(6+6*s,0,yw*.45),sp=(4+6*s,0,yw*.9),hd=(-4,0,yw*.3),legL=dict(x=.27,z=0,yaw=12,heel=0),legR=dict(x=.27,z=0,yaw=12,heel=0)); a,b=np.array([.56,1.70,.34]),np.array([-.50,.74,.42]); a,b=(a,b) if hi else (b*[-1,1,1],a*[-1,1,1]); c=a+(b-a)*s+np.array([0,0,.26])*4*s*(1-s)*.55; d=nrm(b-a); return up(P,armL=dict(g=tuple(c+np.array([.02,.03,0])),lat=(-.5,-.8,.0),e=(.6,-.8,-.2),we=0,curl=.9),armR=dict(g=tuple(c-np.array([.02,.03,0])),lat=(-.5,-.8,.0) if 0 else (.5,-.8,0),e=(-.6,-.8,-.2),we=0,curl=.9))
    return f
MIDG=lambda c:(np.eye(3),(c.grip('L')+c.grip('R'))/2)
ex('cable-woodchop',woodf(),(fixed((1.10,0,.24),Ry(90)),G.column(1.95,.17)),(fixed((1.0,1.86,.24),Ry(90)),G.pulley()),(MIDG,G.grip1()),links=[(.005,96,lambda c:[(.98,1.86,.24),(c.grip('L')+c.grip('R'))/2])],cam=(-20,8)); ex('banded-woodchop',woodf(),(fixed((.98,0,.24)),rod((0,0,0),(0,1.98,0),.024,G.STEEL,9,.09)),links=[(.0080,96,lambda c:[(.98,1.86,.24),(c.grip('L')+c.grip('R'))/2])],cam=(-20,8))
def crun(s):
    p=dict(rp=(2,0,0),sp=(10+72*s,0,0),hd=(16,0,0),leg=dict(fk=(2+20*s*0,5,0),kn=92,an=-60)); a=2+26*s; p['rp']=(a,0,0); p['leg']=dict(fk=(a+0,5,0),kn=92.5,an=-52); K_=np.array([0,.525,-.05]); p['pel']=tuple(K_); q=settle(p); RR,XX=rig.pose(q); hd_=XX[IX['head']]+RR[IX['head']]@np.array([0,-.02,.16]); return up(p,arm=dict(g=(.105,hd_[1]-.0,hd_[2]-.05),lat=(.0,-.8,-.55) if 0 else tuple(RR[IX['head']]@np.array([.1,-1,.1])),e=tuple(RR[IX['sp5']]@np.array([.55,-1,.45])),we=0,curl=.9),kn=(0,.16,.06),hp=tuple(hd_))
ex('cable-crunch',crun,*CB(.80,1.80,top=1.9),links=ROP+[(.005,96,lambda c:[(0,1.80,.68),(c.grip('L')+c.grip('R'))/2+np.array([0,.16,.06])])],cam=(-62,8))
def pallof(slug,kn=False,band=False,mode='rep',cam=(-50,13)):
    P=dict(pel=(0,.955,-.04),rp=(4,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.20,z=0,yaw=10,k=(.25,.3,1))) if not kn else dict(pel=(0,.545,0),rp=(2,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.11,z=.40,yaw=4),legR=dict(fk=(2,3,0),kn=92,an=-52)); S_=shoulders(P); y=S_[1]-.08; X_=1.06
    def f(s): v=s if mode=='rep' else 1.; return up(P,armL=dict(g=(.015,y+.03+.004*(s if mode=='hold' else 0),S_[2]+.19+.39*v),lat=(0,-1,0),e=(.7,-.9,-.1),we=0,curl=.9),armR=dict(g=(-.015,y-.03+.004*(s if mode=='hold' else 0),S_[2]+.19+.37*v),lat=(0,-1,0),e=(-.7,-.9,-.1),we=0,curl=.9))
    g=[(MIDG,at(G.grip1(),(0,0,0),Rz(90)))]
    if band: return ex(slug,f,(fixed((X_,0,.24)),rod((0,0,0),(0,1.7,0),.024,G.STEEL,9,.09)),links=[(.0080,96,lambda c:[(X_,y,.24),(c.grip('L')+c.grip('R'))/2])],cam=cam,mode=mode)
    return ex(slug,f,(fixed((X_+.10,0,.24),Ry(90)),G.column(1.9,.17)),(fixed((X_,y,.24),Ry(90)),G.pulley()),*g,links=[(.005,96,lambda c:[(X_-.02,y,.24),(c.grip('L')+c.grip('R'))/2])],cam=cam,mode=mode)
pallof('pallof-press'); pallof('cable-pallof-hold',mode='hold'); pallof('banded-pallof-press',band=True); pallof('half-kneeling-pallof-press',kn=True)
def sapd(s): 
    P=up(P1,rp=(14-4*s,0,0),hd=(-6,0,0)); S_=shoulders(P); t=rad(108-92*s); H_=S_+np.array([0,-cos(t),sin(t)])*.585; return up({k:v for k,v in P.items() if k!='arm'},bar=tuple(H_),hold=dict(w=.20,o=1,e=(.6,-.6,-.5),we=0))
ex('straight-arm-pulldown',sapd,('bar',G.shortbar(.28)),*CB(1.02,1.84,top=1.92),links=[wire((0,1.84,.90))],cam=(-62,7))
def facep(s): 
    q={k:v for k,v in P1.items() if k!='arm'}; S_=shoulders(P1); return up(q,arm=dict(g=(.055+.20*s,S_[1]+.10+.12*s,S_[2]+.58-.42*s),lat=(-.2+1.1*s,-1+1.*s,-.2),e=(1,.25,-.35),we=0,curl=.9,cl=(0,8-14*s)),kn=(0,.0,.16-.02*s))
ex('face-pull',facep,*CB(1.35,1.66,top=1.92),links=ropew((0,1.66,1.23)),cam=(-54,8)); ex('banded-face-pull',facep,(fixed((0,0,1.20)),rod((0,0,0),(0,1.95,0),.024,G.STEEL,9,.09)),links=[(.0080,96,(lambda sd:lambda c:[(0,1.66,1.18),c.grip(sd)])(sd)) for sd in'LR'],cam=(-54,8))
BANDX=[(.0080,96,lambda c:[c.grip('L'),c.grip('R')])]
def bpa(s): q={k:v for k,v in P1.items() if k!='arm'}; S_=shoulders(P1); t=rad(8+76*s); return up(q,arm=dict(g=(.20+.585*sin(t),S_[1]+.0,S_[2]+.585*cos(t)),lat=(1,0,-.0) if 0 else tuple(nrm(np.array([cos(t)*.6,-.8*0-0,-sin(t)*.6])) if 0 else (0,-1,0)),e=(1,-.35,-.2),we=0,curl=.95,cl=(0,8-14*s)))
ex('band-pull-apart',bpa,links=BANDX,cam=(-28,10))
def opa(s): q={k:v for k,v in P1.items() if k!='arm'}; S_=shoulders(P1); t=rad(6+72*s); return up(q,arm=dict(g=(.20+.60*sin(t),S_[1]+.045*(1-s)+.60*cos(t),S_[2]-.01),lat=(0,0,-1) if 0 else (.6,0,-.8) if 0 else (0,0,-1),e=(1,-.4,-.4),we=0,curl=.95))
ex('banded-overhead-pull-apart',opa,links=BANDX,cam=(-20,7))
def bcf(s): q={k:v for k,v in P1.items() if k!='arm'}; S_=shoulders(P1); t=rad(8+76*s); return up(q,arm=dict(g=(.225+.57*cos(t)-.10*s,S_[1]-.06,S_[2]+.57*sin(t)),lat=(0,-1,0),e=(1,-.35,-.45),we=0,curl=.95))
def backband(c,sd): sx=1 if sd=='L' else -1; return [c.bone('sp4',(0,.02,-.135)),c.bone('sp4',(sx*.12,.04,-.115)),c.bone('sp4',(sx*.195,.07,-.01)),c.grip(sd)]
ex('band-chest-fly',bcf,links=[(.0080,96,(lambda sd:lambda c:backband(c,sd))(sd)) for sd in'LR'],cam=(-26,10))
rear('band-reverse-fly',BENT,cam=(-38,10),lo=6,hi=82); BOOK['band-reverse-fly'].links=[(.0080,96,(lambda sd,sx:lambda c:[(sx*.15,.012,.12),c.grip(sd)])(sd,sx)) for sd,sx in(('L',-1),('R',1))]
def lrot(u):
    x=np.sin(2*np.pi*u); yw=-34*x; P=dict(pel=(-.03*x,.95,-.02),rp=(4,0,yw*.4),sp=(3,0,yw*.7),hd=(-2,0,-yw*.4),legL=dict(x=.25,z=0,yaw=12-6*x),legR=dict(x=.25,z=0,yaw=12+6*x)); th=rad(42); R_=2.0; p0=np.array([0,.03,2.02]); az=rad(17*x); el=rad(43-10*abs(x)**1.5); h=p0+R_*np.array([-sin(az)*cos(el)*1.45,sin(el),-cos(el)*cos(az)]); return up(P,armL=dict(g=tuple(h+[.03,0,0]),lat=(-.2,-1,.35),e=(.7,-1,-.1),we=-10,curl=.6),armR=dict(g=tuple(h-[.03,0,0]),lat=(.2,-1,.35),e=(-.7,-1,-.1),we=-10,curl=.6))
ex('landmine-rotation',lrot,(pivot((0,.03,2.02)),G.lever(2.06,.17)),mode='loop',cam=(-40,10))
# forearms
def wr(slug,up_=True,tool=None,**k):
    def f(s):
        p=dict(pel=(0,.555,-.10),rp=(26,0,0),sp=(12,0,0),hd=(8,0,0),leg=dict(x=.17,z=.38,yaw=6,k=(.15,1,.4))); X=rig.pose(settle(p))[1]; K_=X[IX['caL']]; H_=X[IX['thL']]; d=nrm(K_-H_); W=K_+d*.055+np.array([0,.085,0]); a=(-44+92*s) if up_ else (-52+92*s); 
        sg=-1 if up_ else 1; la=np.array([sg,0,0]); th=rad(a); fd=np.array([0,sin(th),cos(th)]); hw=HN['L']; g=W+fd*.10+np.array([0,(.026 if up_ else -.026)*cos(th),-(.026 if up_ else -.026)*sin(th)]); return up(p,arm=dict(g=(W[0],g[1],g[2]),lat=tuple(la),fd=tuple(fd),e=(.3,-.4,-1),curl=.9 if up_ else .95),bar=(0,g[1],g[2]))
    return ex(slug,f,(onbar,G.straightbar(.12,.46)),BNK,cam=(-50,10))
wr('wrist-curl'); wr('wrist-extension',False)
def hgrip(s): q={k:v for k,v in P1.items() if k!='arm'}; return up(q,armL=dict(fk=(10,60,0),el=84,lat=(0,-1,0),curl=.62+.33*s,thumb=.45+.2*s),armR=dict(fk=(8,0,0),el=10,curl=.25))
def grp(c): g=c.grip('L'); a=.030*(1-.55*c.u); return np.eye(3),g
def gripa(k): return lambda c:[c.grip('L')+np.array([0,.055,.0])+np.array([0,0,.0]),c.grip('L')+np.array([0,.0,0])+np.array([0,0,0]) ]
def ghand(side):
    def f(c):
        s=c.p['gs']; g=c.grip('L'); f_=c.ax('L','f'); m=c.ax('L','m'); la=c.ax('L','lat'); w=.034*(1-s*.62); top=g-la*.085+f_*.0+m*.02; return [top+f_*.0+m*(side*.008),g+la*.055+m*(.004+side*w)+f_*(.018 if side>0 else -.018)]
    return f
ex('handgrip',lambda s:{**hgrip(s),'gs':s},links=[(.0085,110,ghand(1)),(.0085,110,ghand(-1))],cam=(-40,8))
print(len(BOOK))
