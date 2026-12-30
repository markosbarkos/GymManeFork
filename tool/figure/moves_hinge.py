from moves_legs3 import *
# ---------------------------------------------------------------- deadlifts and hinges
def hinge(y,z,lean,x=.13,yaw=8,sp=0,hd=None,**k): return up(stand(x,yaw),pel=(0,y,z),rp=(lean,0,0),sp=(sp,0,0),hd=(-lean*.45 if hd is None else hd,0,0),**k)
def hang_(y,z,w=.26,o=1,**k): return dict(bar=(0,y,z),hold=dict(w=w,o=o,e=(.35,0,-1),we=0,**k))
def dl(slug,A,B,*g,x=.13,yaw=8,w=.26,**k): return pair(slug,A,B,*g,**{**dict(cam=(-52,8)),**k})
T0=lambda x=.13,yaw=8,w=.26:up(stand(x,yaw),pel=(0,1.012,.015),**hang_(.785,.135,w))
dl('deadlift',hinge(.690,-.275,59,**hang_(.225,.095)),T0(),('bar',BB))
dl('rack-pull',hinge(.80,-.24,44,**hang_(.47,.105)),T0(),('bar',BB),*[(fixed((s*.60,0,.105)),many(box((-.05,0,-.16),(.05,.42,.16),62,.1))) for s in(-1,1)])
dl('sumo-deadlift',up(squat_(.56,-.17,42,.40,42,-22),**hang_(.225,.045,.165)),up(stand(.40,42),pel=(0,.955,.0),**hang_(.74,.095,.165)),('bar',BB),cam=(-22,8))
RD0=T0(); RD1=hinge(.93,-.24,74,hd=-26,**hang_(.40,.115))
RD0['leg']['k']=(.1,.2,1); RD1['leg']['k']=(.1,.2,1); dl('romanian-deadlift',RD0,RD1,('bar',BB),cam=(-60,8))
def two(y,z,x=.21,lat=(1,0,0)): return dict(arm=dict(g=(x,y,z),lat=lat,e=(.35,0,-1),curl=.95))
def norig(p): return {k:v for k,v in p.items() if k not in('bar','hold')}
H0,H1=norig(RD0),norig(RD1)
dl('dumbbell-romanian-deadlift',up(H0,**two(.785,.13,.19)),up(H1,**two(.42,.12,.19)),*DBL,cam=(-60,8)); dl('kettlebell-romanian-deadlift',up(H0,**two(.785,.12,.17,(1,0,0))),up(H1,**two(.46,.12,.17,(1,0,0))),('hangL',G.kettlebell(.090)),('hangR',G.kettlebell(.090)),cam=(-60,8))
dl('bodyweight-romanian-deadlift',up(H0,arm=dict(fk=(10,70,0),el=10)),up(H1,arm=dict(fk=(60,80,0),el=8)),cam=(-60,8))
land('landmine-romanian-deadlift',up(H0,**LM(.80,.16,0)),up(H1,**LM(.40,.24,0)),(0,.03,2.05),2.0,cam=(-60,8))
smith('smith-machine-romanian-deadlift',RD0,up(RD1,bar=(0,.42,.135)),.135,cam=(-52,8))
TB=lambda y:dict(arm=dict(g=(.34,y,0.),lat=(0,0,-1),e=(.6,-.2,-1),curl=.95)); fT=lambda c:(I3,(c.grip('L')+c.grip('R'))/2)
pair('trap-bar-deadlift',up(squat_(.60,-.20,42,.14,10,-24),**TB(.225)),up(stand(.14,10),**TB(.79)),(fT,G.trapbar()),cam=(-40,9))
GM0=up(stand(.15,10),**BACK); GM1=hinge(.94,-.22,76,.15,10,hd=-20,**BACK)
dl('good-morning',GM0,GM1,('bar',BB),cam=(-60,8)); smith('smith-good-morning',up(GM0,leg=dict(z=.08),barv=(-.10,)),up(GM1,leg=dict(z=.08),rp=(58,0,0),pel=(0,.95,-.44),barv=(-.10,)),-.10,cam=(-55,8))
def sl(slug,ar0,ar1,*g,**k):
    a=dict(pel=(.05,1.008,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.075,z=0,yaw=6,k=(.1,.2,1)),legR=dict(fk=(6,2,0),kn=38,an=4)); b=dict(pel=(.05,.955,-.10),rp=(82,0,0),sp=(0,0,0),hd=(-22,0,0),legL=dict(x=.075,z=0,yaw=6,k=(.1,.2,1)),legR=dict(fk=(-4,1,0),kn=8,an=0)); return ex(slug,rep(up(a,**ar0),up(b,**ar1)),*g,cam=(-66,7),**k)
sl('single-leg-romanian-deadlift',two(.785,.13,.19),two(.42,.16,.19),*DBL); sl('bodyweight-single-leg-deadlift',dict(arm=dict(fk=(12,60,0),el=10)),dict(arm=dict(fk=(78,80,0),el=8)))
sl('hip-airplane',dict(arm=dict(fk=(80,0,0),el=6,curl=.05)),dict(arm=dict(fk=(88,0,0),el=4,curl=.05)))
a_=mix(BOOK['hip-airplane'].f(1),BOOK['hip-airplane'].f(1),0); BOOK['hip-airplane'].f=rep(up(a_,rp=(74,-24,0),hd=(-20,0,0)),up(a_,rp=(74,34,0),hd=(-20,0,0))); BOOK['hip-airplane'].cam=(-50,12)
# swing and pull-through
KSW=lambda c:(lambda d:(np.stack([np.array([1.,0,0]),-d,np.cross([1.,0,0],-d)],1),(c.grip('L')+c.grip('R'))/2))(nrm((c.grip('L')+c.grip('R'))/2-(c.bone('shL')+c.bone('shR'))/2))
SW0=hinge(.80,-.26,62,.19,14,hd=-28,arm=dict(g=(.034,.60,-.12),lat=(1,0,0),e=(.5,0,-.6),curl=.95)); SW1=up(stand(.19,14),pel=(0,1.0,.03),rp=(-3,0,0),arm=dict(g=(.034,1.36,.66),lat=(1,0,0),e=(.5,-1,0),curl=.95)); SWM=hinge(.94,-.10,26,.19,14,hd=-14,arm=dict(g=(.034,.80,.42),lat=(1,0,0),e=(.5,-.3,-.6),curl=.95))
ex('kettlebell-swing',rep(SW0,SW1,SWM),(KSW,G.kettlebell()),cam=(-60,7))
def cable(top,sd='both',r=.005): 
    t=np.array(top,float); return (r,96,lambda c:[t,(c.grip('L')+c.grip('R'))/2 if sd=='both' else c.grip(sd)])
COL=lambda z,hp,yaw=0,top=2.10,x=0:[(fixed((x,0,z),Ry(yaw)),G.column(top)),(fixed((x,hp,z+(.10 if z<0 else -.10))),G.pulley())]
pair('cable-pull-through',hinge(.88,-.26,70,.20,12,hd=-28,arm=dict(g=(.03,.50,-.16),lat=(0,-.4,-1),e=(.6,0,-.6),curl=.9)),up(stand(.20,12),pel=(0,1.0,.03),rp=(-3,0,0),arm=dict(g=(.03,.80,.10),lat=(0,-.4,-1),e=(.6,0,-.6),curl=.9)),*COL(-1.05,.32,top=1.75),links=[(.0055,96,lambda c:[(0,.32,-.92),(0,.42,-.45),(c.grip('L')+c.grip('R'))/2] if 0 else [(0,.32,-.92),(c.grip('L')+c.grip('R'))/2])],cam=(-68,8))
# ---------------------------------------------------------------- bridges and thrusts
def bridge(y,z=.0,lean=-90,**k): return up(dict(pel=(0,y,z),rp=(lean,0,0),sp=(0,0,0),hd=(10,0,0),leg=dict(x=.13,z=.50,yaw=6,k=(.1,1,.25)),arm=palm(.33,-.02,4)),**k)
BR0=bridge(.112); BR1=bridge(.335,.055,-114,hd=(28,0,0))
# shoulders stay where they are: the trunk is laid between fixed shoulders and the raised hips
def lay(p,sh):
    """moves the pelvis so that the shoulders sit at sh=(y,z)"""
    q=settle({k:v for k,v in p.items() if k[:3]!='arm'}); RR,XX=rig.pose(q); s_=(XX[IX['clL']]+XX[IX['clR']])/2; x=p['pel']; return up(p,pel=(x[0],x[1]+sh[0]-s_[1],x[2]+sh[1]-s_[2]))
def br(slug,A,B,*g,**k): return ex(slug,k.pop('fn',None) or rep(A,B),*g,**{**dict(cam=(-68,10)),**k})
q_=settle({k:v for k,v in BR0.items() if k!='arm'}); r_=rig.pose(q_)[1]; SH=((r_[IX['clL']][1]),(r_[IX['clL']][2]))
BRA=dict(arm=palm(.33,SH[1]+.47,4,e=(.6,.2,-.4)))
def bridgef(deg_=26,**k):
    def f(s):
        a=deg_*s; p=bridge(.112,0,-90-a,hd=(6+a*.95,0,0),**{**BRA,**k}); return lay(p,(SH[0]+.012*s,SH[1]))
    return f
br('glute-bridge',0,0,fn=bridgef()); 
bf=bridgef()
def march(u):
    s=1; p=bf(1); k=np.sin(2*np.pi*u); L_=max(0,k)**.8; R_=max(0,-k)**.8; w=lambda v:v*v*(3-2*v)
    for sd,sx,v in (('L',1,w(L_)),('R',-1,w(R_))): p['leg'+sd]=dict(x=.13,z=.50-.40*v,y=.52*v,yaw=6,k=(sx*.1,1,.25+.5*v),toe=0)
    del p['leg']; return p
ex('glute-bridge-march',march,mode='loop',cam=(-68,10))
def slb(s): p=bf(s); p['legL']=dict(x=.09,z=.50,yaw=4,k=(.05,1,.25)); del p['leg']; p['legR']=dict(fk=(34-30*s,2,0),kn=4,an=0); return p
ex('single-leg-glute-bridge',slb,cam=(-68,10))
HB=lambda h=.155,w=.30:dict(barat=('pelvis',(0,-.012,h)),hold=dict(w=w,e=(.8,-.6,-.2),we=-20,curl=.9))
gb=lambda s:up({k:v for k,v in bf(s).items() if k!='arm'},**HB())
ex('barbell-glute-bridge',gb,('bar',BB),cam=(-50,12)); 
def dbhip(f): return lambda s:up({k:v for k,v in f(s).items() if k!='arm'},arm=dict(wb=('pelvis',(.115,-.01,.185),(0,1,0) if 0 else (0,-1,.0),(-.2,0,-1.) if 0 else (-.6,.0,-.6)),e=(1,.3,-.2),curl=.7))
DBH=(lambda c:(c.rot('pelvis'),c.bone('pelvis',(0,-.01,.175))),G.dumbbell(.36,.066))
ex('dumbbell-glute-bridge',dbhip(bf),DBH,cam=(-50,12))
BND=lambda c:[c.bone('tkL',(0,0,0))]
def loopband(y=.40,r=.0028,pad=.088,n=16):
    """elastic loop round both thighs just above the knees"""
    def f(c):
        a=[]; 
        for sd in 'LR':
            H_,K_=c.XX[IX['tk'+sd]],c.XX[IX['ca'+sd]]; a.append(H_+(K_-H_)*(y/.455))
        ax=nrm(a[0]-a[1]); d=nrm(nrm(c.XX[IX['caL']]-c.XX[IX['tkL']])+nrm(c.XX[IX['caR']]-c.XX[IX['tkR']])); f_=orth(np.cross(ax,d),ax); P=[]
        for k in range(n+1):
            t=2*np.pi*k/n; s_=np.cos(t); P.append((a[0] if s_>=0 else a[1])+ax*pad*s_*(.92)+f_*pad*np.sin(t))
        return P
    return (r,150,f)
LB=[loopband()]
def bw(slug,fn,**k): return ex(slug,fn,**{**dict(cam=(-55,12),links=LB),**k})
bw('banded-glute-bridge',lambda s:up(bf(s),leg=dict(x=.17,k=(.35,1,.25))))
frog=dict(leg=dict(x=.045,z=.40,yaw=66,roll=34,k=(1,.55,.15)))
def fp(d): 
    g_=bridgef(d,**{}); return lambda s:up(g_(s),leg=dict(x=.05,z=.42,yaw=62,roll=-38,k=(1.2,.55,.10)))
ex('frog-pump',fp(24),cam=(-40,16)); bw('banded-frog-pump',fp(24),cam=(-40,16))
# hip thrust: shoulder blades on the bench edge
def thrust(s,**k):
    a=-62-30*s; p=dict(pel=(0,.3,0),rp=(a,0,0),sp=(4*(1-s),0,0),hd=(20+14*s,0,0),leg=dict(x=.15,z=.60,yaw=10,k=(.2,1,.3)),arm=dict(fk=(70,-10,0),el=40)); return up(lay(p,(.50,-.31)),**k)
BNC=lambda z=-.36:(fixed((0,0,z),Ry(90)),many(at(G.padbox(.30,1.05),(0,.40,0)),G.feet(-.36),G.feet(.36),G.post(-.36,.34),G.post(.36,.34)))
ARMB=dict(arm=dict(g=(.46,.41,-.40),lat=(0,0,-1),e=(.2,.5,-1),we=0,curl=.4))
tb=lambda s:up({k:v for k,v in thrust(s).items() if k!='arm'},**HB(.150,.34)); ex('hip-thrust',tb,('bar',BB),BNC(),cam=(-50,10)); ex('dumbbell-hip-thrust',dbhip(thrust),DBH,BNC(),cam=(-55,10)); 
def onbench(s): return up({k:v for k,v in thrust(s).items() if k!='arm'},**HIP_)
def bh(s): return up(onbench(s),leg=dict(x=.19,k=(.4,1,.3)))
bw('banded-hip-thrust',bh); BOOK['banded-hip-thrust'].gear.append((fixed((0,0,-.36),Ry(90)),many(at(G.padbox(.30,1.05),(0,.40,0)),G.feet(-.36),G.feet(.36),G.post(-.36,.34),G.post(.36,.34)).done()))
q_=[BOOK['hip-thrust'].solve(u).p['bar'][2] for u in(0,1)]
ex('smith-machine-hip-thrust',tb,('bar',smithbar()),(fixed((0,0,sum(q_)/2)),RAIL(.70,1.5)),BNC(),cam=(-50,10))
