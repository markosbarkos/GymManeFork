from moves_legs2 import *
# ---------------------------------------------------------------- one-leg squats
def one(slug,A,B,*g,**k): return ex(slug,rep(A,B),*g,**{**dict(cam=(-58,7)),**k})
ONE=dict(pel=(.075,1.012,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.075,z=0,yaw=6),legR=dict(fk=(23,3,0),kn=22,an=10),arm=dict(fk=(12,40,0),el=12,curl=.2))
PIS=dict(pel=(.055,.335,-.155),rp=(34,0,0),sp=(16,0,0),hd=(-30,0,0),legL=dict(x=.075,z=0,yaw=8,k=(.15,.5,1)),legR=dict(fk=(127,2,0),kn=5,an=12),arm=dict(fk=(118,88,0),el=6,curl=.1))
one('pistol-squat',ONE,PIS); one('eccentric-pistol-squat',ONE,PIS,cam=(-50,8))
POLE=rod((0,0,0),(0,1.55,0),.022,G.STEEL,9,.09); gp=lambda y,z=.50:dict(arm=dict(g=(.018,y,z),lat=(-.05,-1,0),e=(.35,-1,-.2),curl=.95))
one('assisted-pistol-squat',up(ONE,**gp(1.12)),up(up(PIS,rp=(20,0,0),sp=(6,0,0),hd=(-12,0,0)),armL=dict(g=(.02,.98,.50),lat=(-.05,-1,0),e=(.35,-1,-.2),curl=.95),armR=dict(g=(-.02,.90,.50),lat=(.05,-1,0),e=(-.35,-1,-.2),curl=.95)) if 0 else up({k:v for k,v in PIS.items() if k!='arm'},rp=(18,0,0),sp=(4,0,0),hd=(-12,0,0),**gp(.92)),(fixed((0,0,.50)),POLE))
ASQ=dict(arm=dict(g=(.018,1.1,.60),lat=(-.05,-1,0),e=(.35,-1,-.2),curl=.95)); pair('assisted-squat',up(stand(.17,16),**ASQ),up(squat_(.42,-.20,12,hd=-8),arm=dict(g=(.018,.98,.60),lat=(-.05,-1,0),e=(.35,-1,-.2),curl=.95)),(fixed((0,0,.60)),POLE),cam=(-55,8))
BXS=dict(pel=(.055,.545,-.27),rp=(34,0,0),sp=(8,0,0),hd=(-22,0,0),legL=dict(x=.075,z=0,yaw=8,k=(.15,.4,1)),legR=dict(fk=(118,4,0),kn=17,an=6),arm=dict(fk=(118,88,0),el=6,curl=.1))
one('single-leg-box-squat',ONE,BXS,(fixed((0,0,-.40)),G.crate(.52,.44,.40)))
one('barbell-one-leg-squat',up({k:v for k,v in ONE.items() if k!='arm'},**BACK),up({k:v for k,v in PIS.items() if k!='arm'},pel=(.055,.50,-.20),rp=(34,0,0),sp=(4,0,0),legR=dict(fk=(120,4,0),kn=13,an=6),**BACK),('bar',BB))
SK0=dict(pel=(.075,1.0,.02),rp=(4,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.075,z=0,yaw=6),legR=dict(fk=(2,3,0),kn=70,an=-20),arm=dict(fk=(30,80,0),el=30,curl=.2))
SK1=dict(pel=(.055,.56,-.19),rp=(44,0,0),sp=(4,0,0),hd=(-30,0,0),legL=dict(x=.075,z=0,yaw=6,k=(.12,.3,1)),legR=dict(fk=(44,3,0),kn=109,an=-32),arm=dict(fk=(116,88,0),el=8,curl=.1)); one('skater-squat',SK0,SK1)
def shrimp(slug,ar0,ar1,*g,both=False):
    hold=dict(wb=('cbR',(0,0,0),(1,0,0),(0,-1,0)))
    a=dict(pel=(.075,1.0,.03),rp=(6,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.075,z=0,yaw=6),legR=dict(fk=(-4,3,0),kn=128,an=-35)); b=dict(pel=(.055,.52,-.20),rp=(46,0,0),sp=(2,0,0),hd=(-32,0,0),legL=dict(x=.075,z=0,yaw=6,k=(.12,.3,1)),legR=dict(fk=(36,3,0),kn=122,an=-35)); return one(slug,up(a,**ar0),up(b,**ar1),*g)
def ankle(sd='R',o=(0,.05,.03)): sx=1 if sd=='R' else -1; return dict(wb=('ft'+sd,(0,.03,.055),(-1,0,0),(0,-.5,-1)),e=(.3,-.2,-1),eb=0,curl=.9)
FR=dict(fk=(84,84,0),el=8,curl=.1); FR1=dict(fk=(118,86,0),el=8,curl=.1)
def footgrip(both):
    """hand(s) holding the lifted foot"""
    def f(p,o=.0):
        return p
    return f
def shr(slug,arL0,arL1,*g,two=False):
    a=dict(pel=(.075,1.0,.03),rp=(6,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.075,z=0,yaw=6),legR=dict(fk=(-12,3,0),kn=148,an=-30)); b=dict(pel=(.055,.52,-.20),rp=(46,0,0),sp=(2,0,0),hd=(-32,0,0),legL=dict(x=.075,z=0,yaw=6,k=(.12,.3,1)),legR=dict(fk=(30,3,0),kn=146,an=-30))
    def gr(p):
        q=settle({k:v for k,v in p.items() if k[:3]!='arm'}); RR,XX=rig.pose(q); F=XX[IX['ftR']]+RR[IX['ftR']]@(rig.J[IX['toR']]-rig.J[IX['ftR']])*.25+np.array([0,0,0]); 
        n=RR[IX['ftR']]@np.array([0,1.,0]); s_=RR[IX['ftR']]@np.array([1.,0,0]); d=RR[IX['ftR']]@np.array([0,0,1.])
        o=dict(g=F+n*.035-s_*.0+d*.0,lat=-d if 0 else s_*-1,e=(-.4,-.1,-1),curl=.6); r=dict(armR=o)
        if two: r['armL']=dict(g=F+n*.035+s_*.05,lat=s_,e=(.6,-.1,-1),curl=.6)
        return r
    def f(s): p=mix(a,b,s); r=gr(p); return {**p,**({} if two else dict(armL=mix(arL0,arL1,s))),**r}
    return ex(slug,f,*g,cam=(-62,7))
shr('shrimp-squat',FR,FR1); shr('advanced-shrimp-squat',None,None,two=True); W_=dict(fk=(22,68,0),el=126,lat=(-1,-.1,-.3),curl=.95); shr('weighted-shrimp-squat',W_,W_,('L',G.dumbbell(.26,.055)))
# ---------------------------------------------------------------- sissy
SI0=dict(pel=(0,1.03,.03),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.12,yaw=6,heel=6,k=(0,.2,1))); SI1=dict(pel=(0,.62,.17),rp=(-44,0,0),sp=(0,0,0),hd=(14,0,0),leg=dict(x=.12,yaw=6,heel=44,k=(0,.2,1)))
pair('sissy-squat',up(SI0,arm=dict(fk=(10,60,0),el=14)),up(SI1,arm=dict(fk=(60,88,0),el=6,curl=.1)),cam=(-62,6))
PLC=lambda c:(c.rot('sp5')@Ry(90),c.bone('sp5',(0,.0,.165))); HUG=dict(arm=dict(wb=('sp5',(.045,.02,.185),(-1.,-.15,-.05),(-.3,1,.2)),e=(.5,-1,.1),curl=.2)); pair('weighted-sissy-squat',up(SI0,**HUG),up(SI1,**HUG),(PLC,G.plate(.185,.036)),cam=(-62,6))
# ---------------------------------------------------------------- steps
CR_=G.crate(.52,.40,.40)
def stepup(slug,ar,*g):
    a=dict(pel=(.02,1.0,-.10),rp=(6,0,0),sp=(0,0,0),hd=(-2,0,0),legL=dict(x=.10,z=.26,y=.40,yaw=5),legR=dict(x=.10,z=-.12,yaw=5,heel=8)); b=dict(pel=(.05,1.41,.255),rp=(2,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.10,z=.26,y=.40,yaw=5),legR=dict(x=.10,z=.27,y=.42,yaw=5,heel=0)); a,b=up(a,**ar),up(b,**ar); m=up(mix(a,b,.5),pel=(.07,1.16,.14),rp=(16,0,0),legR=dict(z=-.06,y=.30,heel=34)); return ex(slug,rep(a,b,m),(fixed((0,0,.30)),CR_),*g,cam=(-58,7))
stepup('step-up',HIP_); stepup('barbell-step-up',BACK,('bar',BB))
sd0=dict(pel=(.06,1.31,.0),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.10,z=0,y=.30,yaw=5),legR=dict(x=.10,z=.02,y=.31,yaw=5,heel=0,toe=0)); sd1=dict(pel=(.05,1.02,-.06),rp=(16,0,0),sp=(0,0,0),hd=(-8,0,0),legL=dict(x=.10,z=0,y=.30,yaw=5,k=(.1,.2,1)),legR=dict(x=.10,z=.30,y=.02,yaw=5,toe=6)); ex('step-down',rep(up(sd0,**HIP_),up(sd1,**HIP_),up(mix(up(sd0,**HIP_),up(sd1,**HIP_),.5),legR=dict(z=.30,y=.24))),(fixed((0,0,.02)),G.crate(.52,.30,.36)),cam=(-58,7))
# walking
def walkl(u):
    """two lunges, one step each, seen from a camera that walks along"""
    k=[(0.,dict(pel=(0,1.005,0),legL=dict(z=0.),legR=dict(z=0.))),(.25,dict(pel=(0,.60,0),legL=dict(z=.43),legR=dict(z=-.58,heel=60))),(.5,dict(pel=(0,1.005,0),legL=dict(z=0.),legR=dict(z=0.))),(.75,dict(pel=(0,.60,0),legL=dict(z=-.58,heel=60),legR=dict(z=.43)))]
    return None
def ground_track(f,strideL): return f
W0=up(at_z(0),**HIP_)
def wl(u):
    h=u*2%1; left=u<.5; A_,B_='LR' if left else 'RL'   # leg A steps forward, body follows over it
    D=.98; s=ease_(min(1,h/.42)); r=ease_(max(0,(h-.50)/.50)); y=1.0-.42*s+.42*r; za=D*s-D*.5*0; zb=0.
    body=.50*s+.48*r; step=np.sin(np.pi*min(1,h/.42))*.10; t=np.sin(np.pi*max(0,(h-.5)/.5))*.12
    p=dict(pel=(0,y,body+.012),rp=(4*s*(1-r),0,0),sp=(0,0,0),hd=(0,0,0)); off=body+(0)   # keep the lifter in the middle
    p['leg'+A_]=dict(x=.10,z=D*s,y=step,yaw=4,heel=14*step/.10); p['leg'+B_]=dict(x=.10,z=D*r,y=t,yaw=2,heel=62*s*(1-r)+18*np.sin(np.pi*r))
    c=body; p['pel']=(0,y,.012+body-c); 
    for k in('legL','legR'): p[k]['z']-=c
    return up(p,**HIP_)
ex('walking-lunge',wl,mode='loop',cam=(-58,7))
