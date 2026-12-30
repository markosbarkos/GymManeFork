from stage import *
# ---------------------------------------------------------------- common starts
def stand(x=.12,yaw=8,**k): return up(dict(pel=(0,1.012,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=x,yaw=yaw,z=0.),arm=dict(fk=(8,0,0),el=10,curl=.25)),**k)
def squat_(y=.52,z=-.20,lean=32,x=.17,yaw=18,hd=-20,sp=3,**k): return up(stand(x,yaw),pel=(0,y,z),rp=(lean,0,0),sp=(sp,0,0),hd=(hd,0,0),**k)
FWD=dict(fk=(84,86,0),el=6,curl=.1); HIPS=dict(w=(.20,1.03,-.02),e=(1,.0,-.6),wf=-30,curl=.5)
BACK=dict(barat=('sp5',(0,.112,-.052)),hold=dict(w=.455,e=(.34,-1,-.08),ec=1,we=-25,cl=(3,-8)))
FRONT=dict(barat=('sp5',(0,.085,.150)),hold=dict(w=.225,e=(.25,-.25,1.),we=-86,curl=.75,cl=(4,8)))
SIDE_DB=dict(fk=(9,5,0),el=8,lat=(0,0,-1),curl=.95)
BB=G.barbell(); DBL=[('L',G.dumbbell()),('R',G.dumbbell())]
def pair(slug,A,B,*g,**k): return ex(slug,rep(A,B),*g,**k)
# ---------------------------------------------------------------- squats
A,B=stand(.17,18),squat_()
pair('bodyweight-squat',up(A,arm=dict(fk=(12,40,0),el=12)),up(B,arm=FWD))
D=squat_(.33,-.13,34,.19,26,-22); pair('deep-squat',up(stand(.19,26),arm=dict(fk=(12,40,0),el=12)),up(D,arm=FWD))
pair('narrow-stance-squat',up(stand(.075,4),arm=FWD),up(squat_(.50,-.23,38,.075,4,-26,2),arm=FWD))
pair('squat',up(A,**BACK),up(squat_(.50,-.21,34),**BACK),('bar',BB))
pair('barbell-wide-squat',up(stand(.30,34),**BACK),up(squat_(.54,-.13,24,.30,34,-14),**BACK),('bar',BB),cam=(-20,7))
pair('front-squat',up(A,**FRONT),up(squat_(.46,-.14,18,hd=-8),**FRONT),('bar',BB))
CRATE=((0,0,-.40),I3); 
for sl,rk in (('barbell-bench-squat',BACK),('barbell-bench-front-squat',FRONT)): pair(sl,up(stand(.20,20),**rk),up(squat_(.545,-.29,30 if rk is BACK else 20,.20,20,-16),**rk),('bar',BB),((((0,0,-.36)),Ry(90)),G.bench_flat(1.1)),cam=(-38,9))
OH=lambda lean,y,z:dict(bar=(0,y,z),hold=dict(w=.50,e=(.9,-.2,-.3),we=-14,cl=(4,0)))
pair('overhead-squat',up(stand(.20,22),**OH(0,2.17,-.01)),up(squat_(.44,-.13,24,.20,24,-18),**OH(24,1.565,.01)),('bar',BB))
ZER=dict(barat=('sp3',(0,.197,.199)),arm=dict(fk=(34,75,0),el=118,pr=-60,curl=.9))
pair('zercher-squat',up(A,**ZER),up(squat_(.50,-.16,18,hd=-8),**ZER),('bar',BB))
HK=lambda y,z:dict(bar=(0,y,z),hold=dict(w=.27,e=(.3,.2,-1),we=0,o=1))
pair('barbell-hack-squat',up(stand(.13,10),**HK(.80,-.165)),up(squat_(.56,-.05,30,.13,10,-22),**HK(.29,-.20)),('bar',BB),cam=(-125,8))
GOB=lambda dz=0:dict(arm=dict(fk=(14,72,0),el=128,pr=-80,curl=.35))
def goblet(slug,tool,A,B,off,**k):
    def f(c): a=(c.grip('L')+c.grip('R'))/2; R=c.rot('sp5'); return R@tool[1],a+R@np.array(off)
    return pair(slug,A,B,(f,tool[0]),**k)
DBV=(G.dumbbell(.32,.070),Rz(90)); KBU=(G.kettlebell(),I3)
CUPD=dict(cup=(.055,-.03,.185,(-.25,-.2,-1.)),cwe=-35,cc=.35); CUPK=dict(cup=(.070,-.005,.175,(0,-1.,.12)),cc=.9,cwe=-10)
for sl in ('goblet-squat',): goblet(sl,DBV,up(A,**CUPD),up(squat_(.44,-.14,20,.18,22,-10),**CUPD),(0,-.075,.028))
goblet('kettlebell-goblet-squat',KBU,up(A,**CUPK),up(squat_(.44,-.14,20,.18,22,-10),**CUPK),(0,.030,.0))
WEDGE=box((-.26,0,-.135),(.26,.052,-.010),62,.09)
goblet('heel-elevated-goblet-squat',DBV,up(stand(.10,6),pel=(0,1.05,.05),leg=dict(heel=17),**CUPD),up(squat_(.42,-.06,12,.10,6,-6),**CUPD,leg=dict(heel=17)),(0,-.075,.028)); BOOK['heel-elevated-goblet-squat'].gear.append((fixed((0,0,0)),WEDGE.done()))
pair('dumbbell-squat',up(A,arm=SIDE_DB),up(squat_(.52,-.18,30),arm=SIDE_DB),*DBL)
pair('dumbbell-bench-squat',up(stand(.18,18),arm=SIDE_DB),up(squat_(.545,-.29,28,.18,18,-14),arm=dict(SIDE_DB,fk=(14,30,0))),*DBL,(((0,0,-.80),Ry(0)),G.bench_flat(1.1)),cam=(-38,9))
FWD=dict(fk=(112,88,0),el=6,curl=.1)
for n in ('bodyweight-squat','deep-squat'): BOOK[n].f=rep(up(A if n[0]=='b' else stand(.19,26),arm=dict(fk=(12,40,0),el=12)),up(B if n[0]=='b' else D,arm=FWD))
BOOK['narrow-stance-squat'].f=rep(up(stand(.075,4),arm=dict(fk=(84,88,0),el=6,curl=.1)),up(squat_(.50,-.23,38,.075,4,-26,2),arm=dict(fk=(120,88,0),el=6,curl=.1)))
# one weight hanging between the legs
def between(slug,tool,A,B,g0,g1,**k):
    f=lambda c:(tool[1],(c.grip('L')+c.grip('R'))/2+tool[1]@np.array([0,0,0])); return pair(slug,up(A,arm=dict(g=g0,lat=(0,-.2,-1),e=(.5,-.4,-1),we=0,curl=.8)),up(B,arm=dict(g=g1,lat=(0,-.2,-1),e=(.5,-.4,-1),we=0,curl=.8)),(f,tool[0]),**k)
SUMO=lambda y,z,l=18:squat_(y,z,l,.33,40,-10)
between('dumbbell-sumo-squat',(at(G.dumbbell(.32,.070),(0,-.09,0),Rz(90)),I3),stand(.33,40),SUMO(.55,-.10),(.045,.77,.09),(.045,.40,.10),cam=(-15,7))
pair('dumbbell-sumo-deadlift',up(stand(.30,36),arm=dict(fk=(3,75,0),el=8,lat=(1,0,-.1),curl=.95)),up(SUMO(.60,-.20,46),hd=(-26,0,0),leg=dict(x=.30,yaw=36),arm=dict(g=(.085,.17,.10),lat=(1,0,0),e=(.4,0,-1),curl=.95)),*DBL,cam=(-25,7))
def rack2(we=-15): return dict(arm=dict(fk=(16,62,0),el=142,pr=-60,curl=.9))
KBR=[(inhand('L',(0,0,0)),G.kettlebell()),(inhand('R',(0,0,0)),G.kettlebell())]
def kbrest(sd):
    """bell lies on the outside of the forearm"""
    sx=1 if sd=='L' else -1
    def f(c): la,m=c.ax(sd,'lat'),c.ax(sd,'m'); d=nrm(nrm(c.bone('fa'+sd)-c.grip(sd))*.72-m*.72); x=orth(la,d); return np.stack([x,-d,np.cross(x,-d)],1),c.grip(sd)
    return f
KB2=[(kbrest('L'),G.kettlebell(.090)),(kbrest('R'),G.kettlebell(.090))]
RACK=dict(arm=dict(fk=(20,68,0),el=140,lat=(-.80,-.1,-.55),curl=.9))
pair('kettlebell-front-squat',up(A,**RACK),up(squat_(.46,-.14,18,hd=-8),**RACK),*KB2)
# ---- belt, landmine, band, machine
def beltsq():
    b=lambda p:p; T_=box((-.34,.0,-.22),(-.02,.30,.30),60,.09)
    A_=up(stand(.34,14),pel=(0,1.30,.01),leg=dict(y=.30),arm=dict(fk=(24,80,0),el=70,curl=.5)); B_=up(squat_(.84,-.16,18,.34,24,-8),leg=dict(y=.30),arm=dict(fk=(60,86,0),el=30,curl=.4))
    f=lambda c:(I3,c.bone('pelvis')+[0,-.42,.10]); return pair('belt-squat',A_,B_,(fixed(),T_),(fixed((.36,0,0)),T_),(f,at(G.plate(.19,.06),(0,-.06,0),Rz(90))),links=[(.006,60,lambda c:[c.bone('pelvis',(.13,-.02,.09)),f(c)[1]+[0,.05,0]]),(.006,60,lambda c:[c.bone('pelvis',(-.13,-.02,.09)),f(c)[1]+[0,.05,0]])],cam=(-30,8))
beltsq()
def land(slug,A,B,p,g,tool='end',**k):
    """landmine: pivot p, the lifter holds the end"""
    def f(c): e=(c.grip('L')+c.grip('R'))/2; d=nrm(e-p); return minrot((0,0,1),d),np.array(p,float)
    return pair(slug,A,B,(f,G.lever(g)),**k)
P0=(0,.03,1.72); LM=lambda y,z,we=-30:dict(arm=dict(g=(.030,y,z),lat=(-.2,-1,.35),e=(.45,-1,-.1),we=we,curl=.55))
land('landmine-squat',up(stand(.17,18),**LM(1.33,.235)),up(squat_(.46,-.16,16,hd=-8),**LM(.86,.135)),P0,2.0,cam=(-58,8))
BANDSQ=[(.0075,96,lambda c:[(sx*.17,.02,.05),c.grip('L' if sx>0 else 'R')]) for sx in(1,-1)]
pair('banded-squat',up(A,arm=dict(fk=(34,40,0),el=142,lat=(-.8,0,-.6),curl=.9)),up(squat_(.50,-.18,28),arm=dict(fk=(34,40,0),el=142,lat=(-.8,0,-.6),curl=.9)),links=[(.0075,96,lambda c:[(.255,.012,.06),c.grip('L')]),(.0075,96,lambda c:[(-.255,.012,.06),c.grip('R')])])
# ---- jump, wall, reach
J=[(0.,squat_(.60,-.18,38,arm=dict(fk=(50,-88,0),el=14))),(.30,up(stand(.17,16),pel=(0,1.02,.02),leg=dict(heel=22),arm=dict(fk=(60,86,0),el=10))),(.46,up(stand(.17,14),pel=(0,1.30,.02),leg=dict(y=.26,heel=0,fall=0),arm=dict(fk=(20,60,0),el=10))),(.62,up(stand(.17,16),pel=(0,.98,.0),leg=dict(heel=12),arm=dict(fk=(20,20,0),el=12))),(.80,squat_(.60,-.18,38,arm=dict(fk=(50,-88,0),el=14)))]
WALLB=G.wall(-.262,.86,1.42)
pair('wall-sit',up(squat_(.53,-.12,0,.13,6,0,0),leg=dict(z=.33),arm=dict(fk=(5,0,0),el=8)),up(squat_(.527,-.12,0,.13,6,0,0),leg=dict(z=.33),arm=dict(fk=(6,0,0),el=9)),(fixed(),WALLB),mode='hold',cam=(-58,8))
pair('squat-to-overhead-reach',up(squat_(.44,-.17,34,.19,24,-22),arm=dict(fk=(40,80,0),el=8,curl=.1)),up(stand(.19,24),pel=(0,1.02,.03),sp=(-4,0,0),leg=dict(heel=0),arm=dict(fk=(168,60,0),el=4,curl=.05)))
RAIL=lambda x=.70,h=1.96,z=0:many(*[rod((s*x,.03,z),(s*x,h,z),.02,G.STEEL,8,.09,caps=False) for s in(-1,1)],*[box((s*x-.03,0,z-.30),(s*x+.03,.045,z+.30),G.FRAME,.12) for s in(-1,1)],box((-x-.03,h,z-.03),(x+.03,h+.05,z+.03),G.FRAME,.12))
def smithbar(R=.20): return many(rod((-1.0,0,0),(1.0,0,0),.0145,G.STEEL,8,.05),*[rod((s*.70-.045,0,0),(s*.70+.045,0,0),.034,G.FRAME,10) for s in(-1,1)],*[disc((s*.86,0,0),(1,0,0),R,.042,G.IRON,30,rings=(.8,.34)) for s in(-1,1)])
def smith(slug,A,B,z=0,**k): return pair(slug,A,B,(fixed((0,0,z)),RAIL()),('bar',smithbar()),**{**dict(cam=(-35,8)),**k})
SB=lambda z:{**BACK,'barv':(z,)}
smith('smith-machine-squat',up(stand(.17,16),leg=dict(z=.10),pel=(0,1.0,.02),**SB(-.10)),up(squat_(.50,-.07,14,hd=-6),leg=dict(z=.10),**SB(-.10)),-.10)
smith('smith-hack-squat',up(stand(.15,14),leg=dict(z=.22),pel=(0,.99,.05),rp=(-6,0,0),**SB(-.075)),up(squat_(.50,.0,-2,.15,16,2),leg=dict(z=.24),**SB(-.075)),-.075)
