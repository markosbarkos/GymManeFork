from moves_last import *
def var(new,old,f=None,add=(),drop=None,links=None,**k):
    """a second version of a movement with other gear"""
    e=BOOK[old]; n=Ex(new,f or e.f,[],mode=k.get('mode',e.mode),cam=k.get('cam',e.cam)); n.gear=[g for i,g in enumerate(e.gear) if drop is None or i not in (range(len(e.gear)) if drop=='all' else drop)]+Ex('_',e.f,add).gear; n.links=list(e.links) if links is None else list(links); BOOK[new]=n; return n
def noarm(p): return {k:v for k,v in p.items() if k not in('arm','armL','armR')}
def witharm(old,arm): f=BOOK[old].f; return lambda s:{**noarm(settle_free(f(s))),**arm}
def settle_free(p): return {k:v for k,v in p.items() if k not in('barat','hold','cup')}
def rekit(new,old,arm,add,**k): return var(new,old,witharm(old,arm),add,drop=k.pop('drop',None),**k)
SD=dict(arm=SIDE_DB)
# ---- right gear for the right exercise
rekit('dumbbell-walking-lunge','walking-lunge',SD,DBL); rekit('dumbbell-forward-lunge','forward-lunge',SD,DBL); rekit('dumbbell-reverse-lunge','reverse-lunge',SD,DBL); rekit('dumbbell-step-up','step-up',SD,DBL)
KSD=[('hangL',G.kettlebell(.088)),('hangR',G.kettlebell(.088))]; KARM=dict(arm=dict(fk=(12,5,0),el=6,lat=(0,0,-1),curl=.95)); rekit('kettlebell-reverse-lunge','reverse-lunge',KARM,KSD)
rekit('bodyweight-calf-raise','calf-raise',HIP_,[],drop=[0,1]); rekit('bodyweight-bulgarian-split-squat','bulgarian-split-squat',HIP_,[],drop=[0,1])
def bck(old): f=BOOK[old].f; return lambda s:{**noarm(settle_free(f(s))),**BACK}
var('barbell-calf-raise','calf-raise',bck('calf-raise'),[('bar',BB)],drop=[0,1],cam=(-46,7)); var('rocking-calf-raise','rocking-calf-raise',bck('rocking-calf-raise'),[('bar',BB)],cam=(-46,7))
def bsc(s):
    p=seatc()(s); q=settle(noarm(p)); K=rig.pose(q)[1][IX['caL']]; return {**noarm(p),'bar':(0,K[1]+.085,K[2]-.045),'hold':dict(w=.26,o=1,e=(.5,-.7,-.5),we=0)}
ex('seated-calf-raise',bsc,('bar',BB),(fixed((0,0,-.10),Ry(90)),G.bench_flat(.95)),BLK(.56,.10,.56,.16),cam=(-48,9))
def inclY(s):
    P=dict(pel=(0,.80,-.30),rp=(52,0,0),sp=(-4*s,0,0),hd=(-12,0,0),leg=dict(x=.20,z=-.62,yaw=8,heel=34,k=(.15,.1,1))); S_=shoulders(P); t=rad(6+134*s); d0=np.array([0,-1.,0]); ax=nrm(np.array([sin(rad(28)),0,cos(rad(28))])) ; d=d0*cos(t)+np.array([sin(rad(30)),0,cos(rad(30))])*sin(t); g=np.array([.225,S_[1],S_[2]])+d*.60; la=orth((0,0,-1) if s<.02 else np.cross(np.cross(d,(0,1,0)),d)*-1,d); return up(P,arm=dict(g=tuple(g),lat=tuple(nrm(np.array([.2,0,-1])*(1-s)+np.array([.55,-.65,-.3])*s)),e=(.6,-.1,-.6),we=0,curl=.95,cl=(0,-8*s)))
_IB=BOOK['chest-supported-row'].gear[-1]; ex('dumbbell-incline-y-raise',inclY,*DBL,cam=(-52,9)); BOOK['dumbbell-incline-y-raise'].gear.append(_IB)
RB=G.barbell(.105); 
def bro(s): p=BOOK['ab-wheel'].f(s); z=p['wy'][2]; return {**noarm(p),'bar':(0,.105,z),'hold':dict(w=.24,o=1,e=(.6,.3,-.4),we=0)}
ex('barbell-rollout',bro,('bar',RB),cam=(-58,9))
def dcg(s): P=lie(0); S_=shoulders(P); y=S_[1]+.20+.40*s; return up(P,arm=dict(g=(.055,y,S_[2]+.10*(1-s)),lat=(0,0,-1),e=(.5,-.9,.6),we=0,curl=.95))
ex('dumbbell-close-grip-press',dcg,*DBL,FB,cam=(-55,14))
def dlc(s): 
    p=dict(pel=(0,.555,-.02),rp=(90,0,0),sp=(-6,0,0),hd=(-12,0,0),leg=dict(fk=(3,-1.2,0),kn=8+92*s,an=-14),arm=dict(g=(.165,.40,.52),lat=(0,.3,1),e=(1,-.2,-.2),we=0,curl=.8)); return p
DBF=(lambda c:(lambda d:(np.stack([d,np.array([1.,0,0]),np.cross(d,[1.,0,0])],1),(c.bone('ftL')+c.bone('ftR'))/2+d*.085+np.array([0,0,0])))(nrm(c.bone('ftL')-c.bone('caL')+c.bone('ftR')-c.bone('caR'))),G.dumbbell(.26,.055))
ex('dumbbell-lying-leg-curl',dlc,DBF,(fixed((0,0,.14)),many(at(G.padbox(.28,1.15),(0,.45,.0)),G.feet(-.36),G.feet(.40),G.post(-.36,.39),G.post(.40,.39))),cam=(-62,9))
# ---- kettlebells
KC=lambda c:(np.eye(3),(c.grip('L')+c.grip('R'))/2)
def kb2h(g,e=(.5,0,-1)): return dict(arm=dict(g=g,lat=(1,0,0),e=e,we=0,curl=.95))
ex('kettlebell-sumo-deadlift',rep(up(noarm(SUMO(.60,-.20,46)),hd=(-26,0,0),leg=dict(x=.30,yaw=36),**kb2h((.034,.262,.06))),up(noarm(stand(.30,36)),**kb2h((.034,.80,.12)))),(KC,G.kettlebell(.100)),cam=(-25,8))
ex('kettlebell-romanian-deadlift',rep(up(noarm(H0),**kb2h((.034,.80,.14))),up(noarm(H1),**kb2h((.034,.44,.14)))),(KC,G.kettlebell(.098)),cam=(-60,8))
b0,b1=BOOK['bodyweight-single-leg-deadlift'].f(0),BOOK['bodyweight-single-leg-deadlift'].f(1); _k=lambda y,z:dict(armR=dict(g=(-.16,y,z),lat=(-1,0,0),e=(-.3,0,-1),we=0,curl=.95),armL=dict(fk=(24,20,0),el=14,curl=.2)); ex('kettlebell-single-leg-deadlift',rep(up(noarm(b0),**_k(.80,.10)),up(noarm(b1),**_k(.42,.17))),('hangR',G.kettlebell(.095)),cam=(-62,8))
var('kettlebell-row','one-arm-dumbbell-row',None,[('hangL',G.kettlebell(.095))],drop=[0])
def kpp(s): 
    d=ease_(min(1,s/.22))-ease_(min(1,max(0,(s-.22)/.18))); v=max(0,(s-.30)/.70); P=mix(stand(.15,12),squat_(.86,-.04,4,.15,12,-2,0),d); S_=shoulders(P); p=noarm(P); return up(p,armL=dict(g=(.27-.05*v,S_[1]+.03+.59*v,S_[2]+.13*(1-v)),lat=tuple(mix((.3,0,-.95),(1,0,-.1),v)),e=(.7,-1,.1),we=0,curl=.95),armR=HIPR)
ex('kettlebell-push-press',kpp,KBP[0],cam=(-32,7))
HPK=[(0.,{**kbarm(KS0,(.03,.56,-.10),(1,0,0),(.4,0,-.6)),'flip':0.}),(.24,{**kbarm(KS1,(.05,.82,.38),(1,0,0),(.4,-.3,-.6)),'flip':0.}),(.42,{**kbarm(KS2,(.23,1.36,.26),(.77,0,.62),(1,.35,-.5)),'flip':.0}),(.52,{**kbarm(KS2,(.23,1.38,.24),(.77,0,.62),(1,.35,-.5)),'flip':.0}),(.74,{**kbarm(KS1,(.05,.82,.38),(1,0,0),(.4,-.3,-.6)),'flip':0.})]
def kbh(c): g=c.grip('L'); S_=c.bone('shL'); d=nrm(nrm(g-S_)*np.array([.4,1,1])+np.array([0,-.55 if g[1]>1.1 else -.1,.35 if g[1]>1.1 else 0])); la=c.ax('L','lat'); x=orth(la,d); return np.stack([x,-d,np.cross(x,-d)],1),g
def kbh2(c):
    g=c.grip('L'); S_=c.bone('shL'); t=ease_(min(1,max(0,(g[1]-.95)/.35))); d=nrm(nrm(g-S_)*(1-t)+np.array([0,-.62,.78])*t); la=c.ax('L','lat'); x=orth(la,d); return np.stack([x,-d,np.cross(x,-d)],1),g
ex('kettlebell-high-pull',flow(*HPK),(kbh2,G.kettlebell(.090)),mode='loop',cam=(-50,7))
KF=dict(fk=(12,5,0),el=5,lat=(0,0,-1),curl=.95); shrug('kettlebell-shrug',lambda s:dict(arm=dict(KF,cl=CLS(s))),*KSD); ex('kettlebell-farmer-carry',lambda u:{**walkf(u,L=.50,arms=False),'arm':KF},*KSD,mode='loop',cam=(-46,7))
KBO=lambda c:(lambda d:(np.stack([np.array([1.,0,0]),-d,np.cross([1.,0,0],-d)],1),(c.grip('L')+c.grip('R'))/2))(nrm((c.grip('L')+c.grip('R'))/2-(c.bone('faL')+c.bone('faR'))/2)); ohx('kettlebell-overhead-triceps-extension',(KBO,G.kettlebell(.092)),kind='db',w=.034)
var('kettlebell-russian-twist','weighted-russian-twist',None,[((lambda c:(c.rot('sp5')@Rx(-14),np.array(c.p['pc'])+c.rot('sp5')@np.array([0,.092,0]))),G.kettlebell(.088))],drop=[0])
def ksb(u): p=BOOK['dumbbell-side-bend'].f(u); p['armL']=dict(fk=(17,4,0),el=6,lat=(0,0,-1),curl=.95); return p
var('kettlebell-side-bend','dumbbell-side-bend',ksb,[('hangL',G.kettlebell(.095))],drop=[0]); K1=dict(armL=dict(fk=(20,68,0),el=140,lat=(-.80,-.1,-.55),curl=.9),armR=dict(fk=(70,80,0),el=20,curl=.2)); A,B=stand(.17,18),squat_()
ex('kettlebell-front-squat',rep(up(noarm(A),**K1),up(noarm(squat_(.46,-.14,18,hd=-8)),**K1)),KB2[0],cam=(-34,7))
# ---- bands and cables
POST=lambda x,z,h=1.75:(fixed((x,0,z)),rod((0,0,0),(0,h,0),.024,G.STEEL,9,.09))
def bnord(s): return nordic(s)
BNL=[(.0085,96,lambda c:[np.array([0,1.95,-1.25]),c.bone('sp4',(0,.06,-.115))])]+[(.0085,96,(lambda sx:lambda c:[c.bone('sp4',(0,.06,-.115)),c.bone('sp4',(sx*.13,.06,-.105)),c.bone('sp4',(sx*.195,.075,.0)),c.bone('sp5',(sx*.14,-.045,.120)),c.bone('sp5',(0,-.05,.130))])(sx)) for sx in(1,-1)]
var('banded-nordic-curl','nordic-hamstring-curl',bnord,[POST(0,-1.25,2.0)],links=BNL,cam=(-62,8))
def brf(s): q=noarm(P1); S_=shoulders(P1); t=rad(4+80*s); return up(q,arm=dict(g=(.20+.585*sin(t),S_[1]-.03,S_[2]+.585*cos(t)),lat=(0,-1,0),e=(1,-.35,-.2),we=0,curl=.95,cl=(0,8-14*s)))
ex('band-reverse-fly',brf,POST(0,1.35),links=[(.0080,96,(lambda sd:lambda c:[(0,1.40,1.33),c.grip(sd)])(sd)) for sd in'LR'],cam=(-46,10))
ex('band-chest-fly',bcf,POST(0,-.95),links=[(.0080,96,(lambda sd,sx:lambda c:[(0,1.40,-.93),c.grip(sd)])(sd,sx)) for sd,sx in(('L',1),('R',-1))],cam=(-38,12))
def bdbg(u):
    p=dbug(u); a=dict(g=(.055,.68,-.42),lat=(.6,0,-.8),e=(.6,-.4,.2),curl=.9); S_=shoulders({k:v for k,v in p.items() if k[:3]!='arm'}); g=(.05,S_[1]+.60,S_[2]+.06); p['armL']=dict(a,g=g); p['armR']=mirror(dict(a,g=g)); return p
ex('banded-dead-bug',bdbg,(fixed((0,0,-1.75)),rod((0,0,0),(0,.95,0),.024,G.STEEL,9,.09)),links=[(.0080,96,(lambda sd:lambda c:[(0,.62,-1.73),c.grip(sd)])(sd)) for sd in'LR'],mode='loop',cam=(-60,12))
def bkb(s):
    P=dict(pel=(.05,1.012,.012),rp=(16,0,0),sp=(0,0,0),hd=(-6,0,0),legL=dict(x=.075,z=0,yaw=5),legR=dict(fk=(18-46*s,2,0),kn=8,an=0)); return up(P,arm=dict(g=(.035,1.22,.60),lat=(0,-1,0),e=(.5,-.8,-.3),curl=.9))
ex('banded-kickback',bkb,POST(0,.62,1.5),links=[(.0080,96,lambda c:[(0,.12,.60),c.bone('ftR')*.80+c.bone('caR')*.20+np.array([0,0,-.055])])],cam=(-66,7))
SITK=dict(leg=dict(x=.17,z=.30,yaw=10))
def skt(s): 
    p=dict(pel=(0,.560,-.05),rp=(-34+22*s,0,0),sp=(10+22*s,0,0),hd=(6,0,0),leg=dict(fk=(46+64*s,3,0),kn=14+96*s,an=-20)); return up(p,arm=dict(g=(.175,.485,-.20),lat=(.2,0,-1),fd=(0,-.6,1) if 0 else (0,-1,.2),e=(.5,.1,-1),curl=.6))
ex('seated-knee-tuck',skt,(fixed((0,0,-.42)),G.bench_flat(1.05)),cam=(-60,9))
def hjack(s): x=.06+.26*s; p=body_line(solve_th(.645),x=.075); z=shy(p)[2]-.02; p['leg']=dict(p['leg'],x=x,y=.05*np.sin(np.pi*s)); return up(p,arm=palm(.235,z,6,e=(.5,.2,-1)))
ex('plank-jack',hjack,cam=(-48,14))
def bsb(u): k=(1-np.cos(2*np.pi*u))/2; P=noarm(SITBALL); return up(P,sp=(3,26*k-6*(1-k)*0,0),hd=(0,6*k,0),pel=(-.02*k,.71,-.02),armL=dict(fk=(6,4,0),el=6,lat=(0,0,-1),curl=.95),armR=HIPR)
ex('ball-side-bend',lambda s:up(noarm(SITBALL),sp=(3,26*s,0),hd=(0,6*s,0),pel=(-.02*s,.71,-.02),armL=dict(fk=(15+24*s,4,0),el=6,lat=(0,0,-1),curl=.95),armR=HIPR),DBL[0],BAL(),cam=(-14,8))
ex('assisted-chin-up',lambda s:hangp(s,x=.24,o=-1,e=(.4,-1,.35),legs=dict(fk=(6,3,0),kn=16,an=4),back=(2,-12)),HB_,((lambda c:(np.eye(3),(c.bone('ftL')+c.bone('ftR'))/2+np.array([0,-.10,.04]))),many(box((-.24,-.05,-.16),(.24,0,.20),62,.08),rod((0,-.05,.18),(0,-.05,.50),.02,G.FRAME,8,.07))),(fixed((0,0,.62)),G.column(2.02,.16)),cam=(-46,5))
# cables that were drawn for another exercise
def crosslat(s):
    q=noarm(P1); t=-6+92*s; return up(q,armL=dict(g=(.222+.595*sin(rad(t)),1.486-.595*cos(rad(t)),.15-.06*s),lat=(.1,0,-1),e=(.3,-.6,-1),we=0,curl=.95),armR=dict(g=(-(.222+.595*sin(rad(t))),1.486-.595*cos(rad(t)),.20-.10*s),lat=(-.1,0,-1),e=(-.3,-.6,-1),we=0,curl=.95))
ex('cable-lateral-raise',crosslat,*two_(.14,1.02,.20,1.9),*HH,links=[(.005,96,lambda c:[(-.90,.20,.14),c.grip('L')]),(.005,96,lambda c:[(.90,.20,.14),c.grip('R')])],cam=(-12,8))
def ohrope(s):
    P=lunge(pel=(0,.975,.04),lean=12,front=.26,back=-.28,heel=16); q=noarm(P); S_=shoulders(P)+np.array([0,.045,0]); t=16; E_=S_+np.array([0,cos(rad(t)),sin(rad(t))*.9])*.268; b=118-112*s-8; d=np.array([0,cos(rad(b)),-sin(rad(b))+.10*s]); d=nrm(d); H_=E_+d*.325; la=np.cross((1,0,0),d); return up(q,arm=dict(g=(.055+.05*s,H_[1],H_[2]),lat=tuple(la),e=(.30,1,.35),we=0,curl=.9),kn=tuple(-d*.0+np.array([0,-.02,-.16])))
ex('overhead-tricep-extension',ohrope,*CB(-1.05,1.78,top=1.92),links=ropew((0,1.78,-.93)),cam=(-62,7))
def lcb(s,w):
    P=lie(0); S_=shoulders(P); b=6+122*s; E_=S_+np.array([0,.012,.268]); d=np.array([0,sin(rad(b)),cos(rad(b))]); H_=E_+d*(rig.arm['L']['l2']+.055); return up(P,bar=tuple(H_+[0,.04,0]),hold=dict(w=w,o=-1,e=(.2,-.6,1),we=0))
for sl,w in(('cable-lying-curl',.17),('cable-lying-close-grip-curl',.06)): ex(sl,(lambda w:lambda s:lcb(s,w))(w),('bar',G.shortbar(max(.14,w+.07))),FB,*CB(1.50,.24,top=1.75),links=[wire((0,.24,1.38))],cam=(-60,11))
def ccon(s):
    p=dict(pel=(0,.555,-.10),rp=(34,0,0),sp=(12,0,0),hd=(-12,0,0),legL=dict(x=.28,z=.32,yaw=24,k=(.6,1,.4)),legR=dict(x=.28,z=.32,yaw=24,k=(-.6,1,.4))); X=rig.pose(settle(p))[1]; K_=X[IX['caL']]; E_=K_+np.array([-.105,.03,-.01]); b=128-116*s; d=nrm(np.array([-.42*sin(rad(b)),-cos(rad(b)),.75*sin(rad(b))])); H_=E_+d*(rig.arm['L']['l2']+.06); return up(p,armL=dict(g=tuple(H_),lat=(1,0,.3),e=(.4,-.4,-.1),we=0,curl=.95),armR=dict(wb=('tkR',(.02,-.30,.10),(1,0,0),(-.2,-1,.2)),e=(.7,.1,-.5),eb=0,curl=.25))
ex('cable-kneeling-concentration-extension',ccon,('L',HND),BNK,*CB(.98,1.70,top=1.85),links=[wire((0,1.70,.86),'L')],cam=(-46,9))
def cbo(s):
    P=bent(72,.88,-.20,.18,10,hd=-20); S_=shoulders(P); t=rad(-22+104*s); q=noarm(P); return up(q,armL=dict(g=(.215+.58*sin(t),S_[1]-.58*cos(t),S_[2]),lat=(.35*(1-s),0,-1),e=(.7,.6,-.1),we=0,curl=.95),armR=dict(wb=('tkR',(.04,-.26,.10),(1,0,0),(-.1,-1,.1)),e=(.8,-.1,-.4),eb=0,curl=.2))
ex('cable-bent-over-rear-delt-raise',cbo,('L',HND),(fixed((-1.02,0,.26),Ry(90)),G.column(1.6,.17)),(fixed((-.92,.20,.26),Ry(90)),G.pulley()),links=[(.005,96,lambda c:[(-.90,.20,.26),c.grip('L')])],cam=(-28,11))
def cinr(s):
    p=dict(pel=(0,.118,0),rp=(-4,0,0),sp=(6,0,0),hd=(0,0,0),leg=dict(x=.12,z=.62,yaw=6,k=(.08,1,.2))); X=rig.pose(settle(p))[1]; E_=X[IX['shL']]+np.array([.035,-.262,.0]); t=rad(66-108*s); return up(p,armL=dict(g=(E_[0]+.335*sin(t),E_[1]-.005,E_[2]+.335*cos(t)),lat=(0,-1,0),e=(.15,-1,-.2),we=0,curl=.95),armR=dict(palm(.30,-.16,150,e=(.5,.1,-1))) if 0 else mirror(palm(.30,-.18,140,e=(.5,.1,-1))))
ex('cable-internal-rotation',cinr,('L',HND),(fixed((1.08,0,.10),Ry(90)),G.column(1.45,.17)),(fixed((.98,.34,.10),Ry(90)),G.pulley()),links=[(.005,96,lambda c:[(.96,.34,.10),c.grip('L')])],cam=(-30,14))
def crev(s):
    """bar in front, one-arm kickback over the bench"""
    return s
def kb1(s):
    p=dict(pel=(.02,.925,-.18),rp=(76,0,0),sp=(-2,0,0),hd=(-24,0,0),legL=dict(x=.20,z=-.09,yaw=6,k=(.2,.4,1)),legR=dict(fk=(80,4,0),kn=96,an=-54)); S_=rig.pose(settle(p))[1][IX['shL']]; u=nrm(np.array([.05,.06,-1.])); E_=S_+u*.265; b=92*(1-s)+2*s; d=nrm(np.array([0,-sin(rad(b))+.06*cos(rad(b)),-cos(rad(b))])); H_=E_+d*(rig.arm['L']['l2']+.055); return up(p,armL=dict(g=(E_[0],H_[1],H_[2]),lat=tuple(np.cross((1,0,0),d)*-1) if 0 else tuple(np.cross(d,(1,0,0))),e=(.25,.6,-1),we=0,curl=.95),armR=dict(g=(-.20,.480,rig.pose(settle(p))[1][IX['shR']][2]-.02),lat=(-1,0,0),fd=(0,0,1),e=(-.4,.1,-1),curl=.06))
ex('tricep-kickback',kb1,DBL[0],(fixed((-.17,0,.18)),G.bench_flat(1.18)),cam=(-54,9))
def sphinx(s,az=-.86):
    """elbow plank to straight arms: hands stay, elbows leave the floor"""
    t0,t1=solve_th(.335),solve_th(.60); p0=body_line(t0); z0=shy(p0)[2]; p=body_line(t0+(t1-t0)*s); return up(p,arm=palm(.20,z0+.265,4,e=(.25,-1,-.55)))
ex('bodyweight-tricep-extension',sphinx,cam=(-62,9))
st2=up({k:v for k,v in ONE.items() if k!='arm'},legR=dict(fk=(2,3,0),kn=92,an=-25)); ex('stork-stance-curl',curlf(st2,NEU,lat1=SUP),*DBL,cam=(-52,7))
# ---- floor and bench
def ttouch(s): 
    a=dict(pel=(0,1.012,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.15,z=0,yaw=6,k=(.1,.3,1)),arm=dict(g=(.27,.86,.02),lat=(0,0,-1),fd=(0,-1,.05),e=(.5,-.2,-1),curl=.12)); b=dict(pel=(0,.975,-.20),rp=(88,0,0),sp=(34,0,0),hd=(12,0,0),leg=dict(x=.15,z=0,yaw=6,k=(.1,.3,1)),arm=dict(g=(.17,.16,.15),lat=(1,0,-.1),fd=(0,-1,.35),e=(.5,-.1,-1),curl=.1)); m=mix(a,b,.5); m['arm']['g']=(.24,.60,.30); return rep(a,b,m)(s)
ex('toe-touch',ttouch,cam=(-64,7))
def tstretch(s):
    p=sup(-90,2,4); p.pop('leg'); p['legR']=dict(fk=(2,3,0),kn=2,an=-15); p['legL']=dict(fk=(52+34*s,1,0),kn=6-2*s,an=14); q=settle(p); X=rig.pose(q)[1]; F=X[IX['toL']]; S_=(X[IX['shL']]+X[IX['shR']])/2; d=nrm(S_-F); H_=S_+np.array([0,.02,.0])-d*(.46-.05*s); p['tw']=tuple(H_); return up(p,arm=dict(g=(H_[0]+.055,H_[1],H_[2]),lat=(0,-.55,-.84),e=(.6,-.9,-.1),we=0,curl=.9))
def towl(sx,sd): return lambda c:[c.bone('toL',(sx*.045,-.045,.0)),c.grip(sd),c.grip(sd)+np.array([0,-.10,-.02])]
ex('towel-hamstring-curl',tstretch,links=[(.0085,96,towl(1,'L')),(.0085,96,towl(-1,'R')),(.0085,96,lambda c:[c.bone('toL',(.045,-.045,0)),c.bone('toL',(-.045,-.045,0))])],cam=(-64,9))
bt=lambda s:up(noarm(thrust(s)),**dict(arm=dict(g=(.44,.434,-.36),lat=(0,0,-1),fd=(1,0,.0),e=(.3,.5,-1),we=0,curl=.1))); ex('bench-hip-extension',bt,BNC(),cam=(-52,10)); BOOK['glute-focused-back-extension']=BOOK['bench-hip-extension']
skull('barbell-behind-head-triceps-extension',('bar',EZ),FB,behind=34)
def cadd2(s):
    """top leg on the bench, the lower leg comes up to meet it"""
    p=BOOK['copenhagen-plank'].f0(s); p['legL']=dict(fk=(2,13-13*s,0),kn=4,an=-10); return p
b_=BOOK['copenhagen-plank']; b_.f0=b_.f; b_.f=cadd2; b_.mode='rep'
bdip('bench-dip',BHX,fz=.62)
def alt(P,lat0,lat1):
    def f(u):
        k=np.sin(2*np.pi*u); q=noarm(P)
        for sd,sx,v in(('L',1,max(0,k)**1.2),('R',-1,max(0,-k)**1.2)): m=mix(lat0,lat1,ease_(min(1,v*1.6))); q['arm'+sd]=dict(fk=(8,30,0),el=10+126*v,lat=(m[0]*sx,m[1],m[2]),curl=.95)
        return q
    return f
ex('ball-seated-curl',alt(SITBALL,NEU,SUP),*DBL,BAL(),mode='loop',cam=(-36,8)); ex('ball-curl-leg-raised-alternating',alt({**BR_,'legL':dict(x=.17,z=.46,yaw=10,k=(.3,.6,1)),'legR':dict(fk=(82,4,0),kn=8,an=-5)},NEU,SUP),*DBL,BAL(),mode='loop',cam=(-40,8))
PHIP=((lambda c:(c.rot('pelvis')@Ry(90),c.bone('pelvis',(0,.035,-.165)))),G.plate(.17,.045)); var('weighted-donkey-calf-raise','donkey-calf-raise',None,[PHIP])
skull('dumbbell-decline-triceps-extension',*DBL,(fixed((0,.045,-.02)),G.bench_dec()),P=declp(),kind='db',w=.16); bcurl('barbell-curl',BB,.24)
def psh(slug,**k): return ohp(slug,**k)
ohp('barbell-wide-military-press',('bar',BB),w=.42,e=(1,-1,.1)); ohp('smith-shoulder-press',('bar',smithbar()),P=SITB,gear=SEATB,b0=(-.02,.14),cam=(-42,8))
def ssp(s): P=SITB; S_=shoulders(P); return up(P,bar=(0,S_[1]+.0+.60*s,S_[2]+.13),hold=dict(w=.34,o=1,e=(1,-1,.2),we=-10))
BOOK['smith-shoulder-press'].f=ssp; BOOK['smith-shoulder-press'].gear.append((fixed((0,0,shoulders(SITB)[2]+.13)),RAIL(.70,1.90).done()))
D2=squat_(.36,-.12,34,.19,24,-22); ex('barbell-full-squat',rep(up(noarm(stand(.19,24)),**BACK),up(noarm(D2),**BACK)),('bar',BB))
# rows: wide, and a steeper body
irow('wide-inverted-row',LOWB,x=.50,e=(1,-.55,.05)); irow('incline-row',LOWB,th=(26,50),x=.32); 
# treadmill versions, real bicycle, climber, swim bench
TRD=(fixed((0,0,0)),TREAD(0,1.5)); ex('running',lambda u:runf(u,L=.42),TRD,mode='loop',cam=(-62,7)); ex('walking',lambda u:walkf(u,L=.56,armA=22),TRD,mode='loop',cam=(-62,7))
def bic(u):
    p=f1(u); p=noarm(p); p['rp']=(44,0,0); p['sp']=(12,0,0); p['hd']=(-34,0,0); return up(p,arm=dict(g=(.21,1.0,.56),lat=(1,0,-.25),e=(.5,-1,-.2),we=0,curl=.95))
WH=lambda z:many(tube([(0,.34+.33*sin(2*pi*k/40),z+.33*cos(2*pi*k/40)) for k in range(41)],.016,62,6),disc((0,.34,z),(1,0,0),.035,.07,96,14),*[rod((0,.34+.040*sin(2*pi*k/8+.2),z+.040*cos(2*pi*k/8+.2)),(0,.34+.32*sin(2*pi*k/8+.2),z+.32*cos(2*pi*k/8+.2)),.0035,96,4,.3,caps=False) for k in range(8)])
BIKE=many(WH(-.42),WH(.74),rod((0,.38,.18),(0,.90,-.17),.017,G.FRAME,8,.08),rod((0,.38,.18),(0,.84,.50),.019,G.FRAME,8,.08),rod((0,.80,-.13),(0,.86,.49),.017,G.FRAME,8,.08),rod((0,.38,.18),(0,.34,-.42),.012,G.FRAME,7,.08),rod((0,.80,-.13),(0,.34,-.42),.012,G.FRAME,7,.08),rod((0,.96,.45),(0,.34,.74),.016,G.FRAME,8,.08),G.saddle(.930,w=.074),rod((-.24,1.0,.56),(.24,1.0,.56),.014,G.STEEL,8,.05),rod((0,.96,.45),(0,1.0,.56),.014,G.FRAME,7,.05),disc((.02,.38,.18),(1,0,0),.085,.012,96,22,rings=(.6,)))
ex('outdoor-cycling',bic,(fixed(),BIKE),CRK('L'),CRK('R'),links=CRW,mode='loop',cam=(-66,7))
def vclimb(u):
    p=dict(pel=(0,1.06+.02*np.cos(4*np.pi*u),-.06),rp=(10,0,0),sp=(3,0,0),hd=(-6,0,0)); k=np.cos(2*np.pi*u)
    for sd,sx,v in(('L',1,(1+k)/2),('R',-1,(1-k)/2)): v=ease_(v)*.5+v*.5; y=.16+.34*v; p['leg'+sd]=dict(x=.13,z=.20-.0*v,y=y,yaw=5,k=(sx*.15,.6,1)); p['P'+sd]=(sx*.13,y,.24); h=1.30+.40*(1-v); p['arm'+sd]=dict(g=(sx*.20,h,.40),lat=(sx*1.,0,0),e=(sx*.7,-1,-.3),we=0,curl=.95); p['H'+sd]=(sx*.20,h,.40)
    return p
VCF=many(box((-.09,.04,.44),(.09,2.02,.52),58,.12),*[rod((-.34,.03,z),(.34,.03,z),.026,G.FRAME,8,.08) for z in(-.28,.78)],box((-.04,.0,-.30),(.04,.05,.80),G.FRAME,.12)); VP=lambda sd:((lambda c:(np.eye(3),np.array(c.p['P'+sd]))),many(box((-.07,-.03,-.13),(.07,0,.13),58,.06),rod((0,-.015,.12),(-.06*(1 if sd=='L' else -1),-.015,.20),.014,G.STEEL,7,.05)))
ex('vertical-climber',vclimb,(fixed(),VCF),VP('L'),VP('R'),*HH,links=[(.018,G.STEEL,(lambda sd,sx:lambda c:[np.array(c.p['H'+sd])+np.array([-sx*.07,0,.0]),np.array(c.p['H'+sd])+np.array([-sx*.12,0,.06])])(sd,sx)) for sd,sx in(('L',1),('R',-1))],mode='loop',cam=(-54,7))
def swb(u):
    p=dict(pel=(0,.70,-.16),rp=(88,0,0),sp=(-5,0,0),hd=(-12,0,0),leg=dict(fk=(0,3,0),kn=4,an=-42)); S_=shoulders(p)
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        h=(u+ph)%1; v=ease_(h/.55) if h<.55 else 1-ease_((h-.55)/.45); a=rad(82-160*v); g=np.array([sx*(.24+.05*np.sin(np.pi*v)),S_[1]-.10-.30*np.cos(a)*1.0,S_[2]+.52*np.sin(a)]); p['arm'+sd]=dict(g=tuple(g),lat=(sx*1.,0,-.1),e=(sx*1.,.2,.15),we=0,curl=.9)
    return p
SWB=many(at(G.padbox(.34,.96),(0,.595,.02),Rx(2)),box((-.10,.44,-.62),(.10,.50,1.30),G.FRAME,.12),*[rod((-.28,.03,z),(.28,.03,z),.026,G.FRAME,8,.08) for z in(-.56,1.24)],*[rod((0,.03,z),(0,.45,z),.024,G.FRAME,8,.08) for z in(-.56,1.24)],box((-.24,.46,1.22),(.24,.60,1.32),58,.08),rod((0,.50,.02),(0,.54,.02),.05,G.FRAME,10))
ex('swim-bench',swb,(fixed(),SWB),*HH,links=[(.005,96,(lambda sd,sx:lambda c:[(sx*.20,.56,1.22),c.grip(sd)])(sd,sx)) for sd,sx in(('L',1),('R',-1))],mode='loop',cam=(-58,12))
# back levers and skin the cat hang from rings in the app
for sl in('tuck-back-lever','adv-tuck-back-lever','straddle-back-lever','full-back-lever','skin-the-cat'):
    e=BOOK[sl]; f=e.f; e.f=(lambda f:lambda s:{**f(s),'rx':.26,'rt':BY+.62})(f); e.gear=[(ringat('L'),RING.done() if isinstance(RING.V,list) else RING),(ringat('R'),RING.done() if isinstance(RING.V,list) else RING)]; e.links=list(RLK)
def plr2(s):
    P=stand(.14,10); S_=shoulders(P); t=rad(16+74*s); d=np.array([0,-cos(t),sin(t)]); H_=S_+d*.555; ph=rad(46+44*s); la=np.array([0,-sin(ph),-cos(ph)]); la=nrm(la); return up(P,arm=dict(g=(.185,H_[1],H_[2]),lat=tuple(la),fd=tuple(orth(d,la)),e=(.7,-.6,-.2),curl=.8),pn=tuple(np.cross((1.,0,0),la)))
ex('plate-front-raise',plr2,((lambda c:(lambda n:(np.stack([n,np.array([1.,0,0]),np.cross(n,[1.,0,0])],1),(c.grip('L')+c.grip('R'))/2))(np.array(c.p['pn']))),G.plate(.19,.034)),cam=(-46,7))
def windm2(s):
    P=dict(pel=(-.13*s,.985-.02*s,-.10*s),rp=(22*s,40*s,0),sp=(4*s,30*s,-44*s),hd=(-4*s,-6*s,50*s),legL=dict(x=.30,z=0,yaw=26,k=(.4,.2,1)),legR=dict(x=.27,z=-.02,yaw=10,k=(-.2,.2,1))); X=rig.pose(settle(P))[1]; SR=X[IX['shR']]; return up(P,armR=dict(g=tuple(SR+np.array([-.02,.615,.0])),lat=(-1,0,-.2),e=(-1,-.2,-.6),we=0,curl=.95),armL=dict(g=tuple(mix((.29,.86,.06),(.30,.24,.10),s)),lat=(.3,0,-1),fd=(0,-1,.1),e=(.5,-.1,-1),curl=.12))
ex('kettlebell-windmill',windm2,KBP[1],cam=(-16,8))
print(len(BOOK))
