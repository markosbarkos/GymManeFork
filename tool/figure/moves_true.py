"""the very last layer: every movement shows what its instructions say"""
from moves_smooth import *
from moves_smooth import _SW,_OV
import moves_mach as MM_, moves_over as MO_
from moves_legs3 import PLC,shr,FR,FR1,ONE
from moves_core import HOLDP,CURLW,sup
from moves_mach import bdip,BHX,DBL
from moves_calf import BLK,RAIL,smithbar,onbar
from moves_legs import BACK,A as STD,squat_,stand,SIDE_DB
from moves_hinge import LB,dbhip,bf,thrust,loopband
from moves_over import KBP,HIPR
from moves_fix import noarm,var
def cam(slugs,*c):
    for s in slugs.split(): BOOK[s].cam=c
# ================================================================ clearer views
cam('side-plank side-plank-hip-dip side-plank-leg-lift side-plank-rotation knee-side-plank copenhagen-plank',36,13); cam('open-book-stretch',-50,25)
reach('open-book-stretch',7,'L',mode='flat')
# ================================================================ banded squat: the loop sits above the knees, arms in front
ex('banded-squat',rep(up(noarm(stand(.19,20)),arm=dict(fk=(20,80,0),el=14,curl=.15)),up(noarm(squat_(.46,-.17,30,.19,20,-14)),arm=dict(fk=(112,88,0),el=8,curl=.1))),links=LB,cam=(-36,8)); forward('banded-squat'); tallen('banded-squat',9)
# ================================================================ heel touches: only the shoulders come off the floor
def heelt2(u):
    k=np.sin(2*np.pi*u); p=sup(-90,24,9,**CURLW,leg=dict(x=.15,z=.40,yaw=6,k=(.1,1,.25))); p['sp']=(25,17*k,0); q=settle(noarm(p)); _,XX=rig.pose(q)
    for sd,sx in(('L',1),('R',-1)): v=max(0.,sx*k*-1) if 0 else max(0.,k*sx); S_=XX[IX['sh'+sd]]; d=nrm(np.array([sx*(.30-.10*v),-.16-.05*v,1.])); p['arm'+sd]=dict(g=tuple(S_+d*(.600+.012*v)),lat=(0,-1,.1),fd=tuple(d),e=(sx*.6,-1,.1),curl=.1)
    return p
renew('heel-tap',heelt2,cam=(-48,16)); reach('heel-tap',5,mode='cap',each=True); soft('heel-tap',.02,3)
# ================================================================ one dumbbell across the hips
DBH2=((lambda c:(c.rot('pelvis'),c.bone('pelvis',(0,.088,.188)))),G.dumbbell(.40,.066).done())
for sl in('dumbbell-glute-bridge','dumbbell-hip-thrust'):
    e=BOOK[sl]; e.gear=[DBH2 if i==0 else g for i,g in enumerate(e.gear)]
    post(sl,lambda p,s:up(noarm(p),arm=dict(wb=('pelvis',(.168,.086,.272),(.15,-1,.0),(-.55,-.35,-.25)),e=(1,-.45,.1),eb=0,curl=.42)))
# ================================================================ hand gripper: the forearm in front of the body, the gripper in clear view
def hgrip2(s):
    q=noarm(stand(.13,10)); X=rig.pose(settle(q))[1]; S_=X[IX['shL']]; return up(q,armL=dict(g=(S_[0]-.02,S_[1]-.300,S_[2]+.335),lat=(0,-1,0),fd=(0,-.02,1),e=(.25,-1,-.5),curl=.58+.36*s,thumb=.45+.25*s),armR=dict(fk=(8,0,0),el=10,curl=.25),gs=s)
BOOK['handgrip'].f=hgrip2; cam('handgrip',-64,8)
# ================================================================ arm circles with light dumbbells
e=BOOK['arm-circles']; post('arm-circles',lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],curl=.95,g=np.array(p['arm'+k]['g'],float)-[sg(k)*.03,0,0]) for k in 'LR'}}); e.gear=Ex('_',e.f,(('L',G.dumbbell(.19,.043)),('R',G.dumbbell(.19,.043)))).gear
# ================================================================ decline sit-up with a plate on the chest
CHP=dict(wb=('sp5',(.155,.0,.185),(0,-.35,1.),(-1,.25,0)),e=(1,-.9,.1),curl=.5)
e=BOOK['decline-sit-up']; post('decline-sit-up',lambda p,s:up(noarm(p),arm=CHP)); e.gear=e.gear+Ex('_',e.f,((HOLDP,G.plate(.155,.034)),)).gear
# ================================================================ bench dip with a plate: it lies on the thighs
def lap(c): H_=(c.bone('tkL')+c.bone('tkR'))/2; K_=(c.bone('caL')+c.bone('caR'))/2; d=nrm(K_-H_); ax=np.array([1.,0,0]); up_=nrm(np.cross(d,ax)); return np.stack([up_,np.cross(up_,ax)*-1,ax],1),H_+(K_-H_)*.82+up_*.118
cam("weighted-bench-dip",-60,18); e=BOOK["weighted-bench-dip"]; e.gear=e.gear[:-1]+Ex('_',e.f,((lap,G.plate(.185,.05)),)).gear
# ================================================================ curls on the preacher bench, one arm after the other
def turnarms(slug,old):
    f=BOOK[old].f; e0=BOOK[old]
    def g(u):
        v=(1-np.cos(4*np.pi*u))/2; a,b=(v,0.) if u<.5 else (0.,v); p,q=fin(f(a)),fin(f(b)); p['armR']=q['armR']; return p
    e=Ex(slug,g,[],mode='loop',cam=e0.cam); e.gear=list(e0.gear); e.links=list(e0.links); e.keys=64; BOOK[slug]=e
turnarms('dumbbell-alternate-preacher-curl','dumbbell-preacher-curl'); turnarms('dumbbell-alternate-hammer-preacher-curl','dumbbell-hammer-preacher-curl')
# ================================================================ Arnold press with two kettlebells
def karn2(s):
    P=stand(.15,12); p=noarm(P); S_=shoulders(P); t=rad(170*(1-ease_(min(1,s*1.25)))); x0=.222; return up(p,arm=dict(g=(x0-.055+.20*sin(pi*min(1,s*1.1))*.8+.015*s,S_[1]+.62*s,S_[2]+.18*(1-ease_(min(1,s*1.5)))),lat=(cos(t),0,-sin(t)),e=(1*min(1,s*1.8)+.15,-1,.5*(1-min(1,s*1.6))),we=0,curl=.95))
ex('kettlebell-arnold-press',karn2,*KBP,cam=(-30,7)); grip('kettlebell-arnold-press',0,fn=lambda s:170*(1-ease_(min(1,s*1.3)))+6); reach('kettlebell-arnold-press',6,mode='cap')
# ================================================================ shrimp squats, from easy to hard
def shrimp0():
    a=dict(pel=(.075,1.0,.03),rp=(6,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.075,z=0,yaw=6),legR=dict(fk=(-8,3,0),kn=96,an=-30)); b=dict(pel=(.055,.52,-.20),rp=(46,0,0),sp=(2,0,0),hd=(-32,0,0),legL=dict(x=.075,z=0,yaw=6,k=(.12,.3,1)),legR=dict(fk=(34,3,0),kn=104,an=-34)); return lambda s:{**mix(a,b,s),'arm':mix(FR,FR1,s)}
ex('beginner-shrimp-squat',shrimp0(),cam=(-62,7)); forward('beginner-shrimp-squat'); soft('beginner-shrimp-squat',.03,3); tallen('beginner-shrimp-squat',10,'L')
# the weighted one hugs a plate with the free hand
e=BOOK['weighted-shrimp-squat']; post('weighted-shrimp-squat',lambda p,s:{**p,'armL':settle(dict({k:v for k,v in p.items() if k[:3]!='arm'},armL=dict(wb=('sp5',(-.035,-.01,.190),(0,-.55,-1.) if 0 else (-.35,-1,-.05),(-1,.35,.10)),e=(.8,-1,.1),curl=.25)))['armL']}); e.gear=Ex('_',e.f,((PLC,G.plate(.150,.034)),)).gear
# ================================================================ dips with straight legs
bdip('triceps-dip',BHX,fz=1.00)
def longlegs(slug,el=6):
    """the heels stand just far enough away for straight legs at the top"""
    f=BOOK[slug].f; T=legT(el); m=lambda d:max(look(fin(up(f(0.),leg=dict(z=d))))[0]['leg'+k] for k in 'LR'); lo,hi=.6,1.3
    for _ in range(16):
        c=(lo+hi)/2
        if m(c)<T: lo=c
        else: hi=c
    BOOK[slug].f=lambda s:up(f(s),leg=dict(z=lo,toe=42))
longlegs('triceps-dip')
# ================================================================ calf raise under the Smith bar, on a step
e0=BOOK['barbell-calf-raise']; _b=fin(e0.f(0.)); _z=float(settle(e0.f(0.))['bar'][2]); e=Ex('smith-calf-raise',e0.f,((fixed((0,0,_z)),RAIL()),('bar',smithbar())),cam=(-48,7)); e.gear=e.gear+[g for g in e0.gear[2 if 0 else 0:] if g is not e0.gear[-1]] if 0 else e.gear+Ex('_',e0.f,(BLK(),)).gear; BOOK['smith-calf-raise']=e
post('smith-calf-raise',lambda p,s:{**p,'pel':(p['pel'][0],p['pel'][1],p['pel'][2])})
# ================================================================ clap push-up: down, push off, clap, land
CLT=2.5; C1,C2=.565,.725; _hc=9.81*(CLT*(C2-C1))**2/8; _vc=4*_hc/(C2-C1); _yt,_yb=.640,.255
_yl=.612; _cy=CubicHermiteSpline([0,.34,.38,C1,C2,.83,1.],[_yt,_yb,_yb,_yl,_yl,_yt-.135,_yt],[0,0,0,_vc*.92,-_vc*.92,0,0])
_cz=shy(body_line(solve_th(.645)))[2]-.02
def clap(u):
    y=float(_cy(u)); 
    if C1<u<C2: x=(u-C1)/(C2-C1); y=_yl+4*_hc*x*(1-x)
    p=body_line(solve_th(y)); d=_cz-(shy(p)[2]-.02) if 0 else 0.; return up(p,arm=palm(.255,_cz,6,e=(.62,.25,-.8)))
renew('explosive-push-up',clap,72); BOOK['explosive-push-up'].mode='loop'; feetin('explosive-push-up',5)
def clapped(sd):
    def g(c): S_=(c.XX[IX['shL']]+c.XX[IX['shR']])/2; sx=sg(sd); return dict(g=(sx*.022,S_[1]-.37,S_[2]+.05),lat=(0,-.80,-.60),fd=(0,-.60,.80),e=(1,.1,-.3) if sd=='L' else (-1,.1,-.3),curl=.04)
    return g
for sd in 'LR': glide('explosive-push-up','arm'+sd,C1-.004,(.632,clapped(sd)),(.654,clapped(sd)),C2+.004,late=1.3)
soft('explosive-push-up',.012,3)
# ================================================================ hamstring stretch on the floor: one leg long, the other foot tucked in
def hams2(s):
    """one leg long with a soft knee, the sole of the other foot along the inside of the thigh, its outer edge on the floor"""
    p=dict(pel=(0,.118,-.10),rp=(-4+25*s,0,0),sp=(8+33*s,0,0),hd=(3+3*s,0,0),legR=dict(x=.11,z=.918,yaw=2,toe=74,k=(-.03,1,.1))); R=np.stack([(0,-1.,0),(.995,0,.10),(-.10,0,.995)],1); p['legL']=dict(f=((.062,.058,.250),R,R),k=(1.,.05,.30))
    return up(p,arm=dict(g=tuple(mix((.10,.33,.36),(.045,.185,.78),s)),lat=(.5,-.7,-.2),fd=(0,-.2,1),e=(.7,-.1,-.5),curl=.30),armL=dict(g=tuple(mix((.06,.33,.36),(-.045,.190,.78),s))),armR=dict(g=tuple(mix((-.16,.33,.36),(-.150,.185,.78),s))))
BOOK['hamstring-stretch'].gear=[]; renew('hamstring-stretch',hams2,cam=(-60,14)); reach('hamstring-stretch',8,how='tilt',mode='cap')
# ================================================================ goblet hold on a kettlebell: elbows down, the bell on the chest
from moves_legs import goblet,KBU
CUPK2=dict(cup=(.062,.085,.215,(0,-1.,.42)),cc=.9,cwe=-6,ce=(.22,-1,-.02))
goblet('kettlebell-goblet-squat',KBU,up(noarm(stand(.18,22)),**CUPK2),up(noarm(squat_(.44,-.14,20,.18,22,-10)),**CUPK2),(0,.030,.0)); tallen('kettlebell-goblet-squat',9)
# ================================================================ front raise with a short bar on a low cable between the legs
from moves_arm import CB,wire,SHB,P1
def cfr(s): S_=shoulders(P1); a=rad(13+75*s); return up(noarm(P1),bar=(0,S_[1]-.600*cos(a),S_[2]+.600*sin(a)),hold=dict(w=.15,o=1,e=(.55,-.35,-.75),we=0,cl=(2*s,4*s)))
e=ex('cable-front-raise',cfr,('bar',SHB),links=[wire((0,.20,-.68))],cam=(-60,7)); e.gear+=[(h,g.done()) for h,g in CB(-.80,.20,x=0,top=1.9)]; reach('cable-front-raise',7)
# ================================================================ pull-ups under a bar that runs front to back: the head goes past the left, then past the right
import moves_pull as MP2_
def comm2(u):
    w=(1-np.cos(4*np.pi*u))/2; sd=1 if u<.5 else -1; p=MP2_.comm(w); p['pel']=(p['pel'][0]*sd,p['pel'][1],p['pel'][2]); k=min(1,2*w) if sd<0 else 0.; p['armL']=dict(p['armL'],e=tuple(mix((.7,-1.,.5),(.4,-1.,1.),k))); p['armR']=dict(p['armR'],e=tuple(mix((-.7,-1.,-.4),(-1.0,-1.,.45),k))); p['pel']=(p['pel'][0],p['pel'][1],p['pel'][2]-.165*ease_(w)*(sd<0)); return p
e=BOOK['commando-pull-up']; e.f=comm2; e.mode='loop'; e.keys=64; lat('commando-pull-up',(0,0,1)); reach('commando-pull-up',5,how='body',mode='cap',agg='max')
# ================================================================ step-ups from the floor
def stepon(slug,ar,*g):
    F_=dict(rp=(0,0,0),sp=(0,0,0),hd=(0,0,0)); Z=-.20; k=[(0,dict(pel=(0,1.008,Z+.012),legL=dict(x=.10,z=Z,y=0.,yaw=6,heel=0.),legR=dict(x=.10,z=Z,y=0.,yaw=6,heel=0.),**F_)),(.17,dict(pel=(-.030,1.004,Z+.015),legL=dict(x=.10,z=Z+.17,y=.44,yaw=6,heel=0.),legR=dict(x=.10,z=Z,y=0.,yaw=6,heel=0.),**F_)),
        (.34,dict(pel=(.0,1.0,Z+.10),rp=(9,0,0),sp=(0,0,0),hd=(-4,0,0),legL=dict(x=.10,z=.27,y=.40,yaw=6,heel=0.),legR=dict(x=.10,z=Z,y=0.,yaw=6,heel=14.))),(.62,dict(pel=(.045,1.155,.12),rp=(17,0,0),sp=(0,0,0),hd=(-8,0,0),legL=dict(x=.10,z=.27,y=.40,yaw=6,heel=0.),legR=dict(x=.10,z=Z+.05,y=.12,yaw=6,heel=40.))),
        (.84,dict(pel=(.040,1.345,.235),rp=(7,0,0),sp=(0,0,0),hd=(-2,0,0),legL=dict(x=.10,z=.27,y=.40,yaw=6,heel=0.),legR=dict(x=.10,z=.13,y=.455,yaw=6,heel=22.))),(1.,dict(pel=(0,1.408,.282),legL=dict(x=.10,z=.27,y=.40,yaw=6,heel=0.),legR=dict(x=.10,z=.27,y=.40,yaw=6,heel=0.),**F_))]
    e=BOOK[slug]; f=seq(*k); e.f=lambda s:up(f(s),**ar); tallen(slug,8); e.both=1
stepon('dumbbell-step-up',dict(arm=SIDE_DB)); stepon('barbell-step-up',BACK); stepon('step-up',HIP_); BOOK['step-up'].both=0   # without weights the app counts each leg by itself, so the drawing keeps to one leg
# ================================================================ one leg after the other: the second half of the loop is the mirror image of the first
for sl in 'forward-lunge reverse-lunge barbell-lunge barbell-reverse-lunge dumbbell-forward-lunge dumbbell-reverse-lunge kettlebell-reverse-lunge deficit-reverse-lunge smith-machine-reverse-lunge curtsy-lunge dumbbell-curtsy-lunge lateral-lunge dumbbell-lateral-lunge'.split(): BOOK[sl].both=1
# ================================================================ shoulder warm-up: straight arms take the band from overhead to behind the hips
from moves_cable import BANDX
_PT=PchipInterpolator([0,.28,.52,.76,1.],np.array([[166,30],[132,4],[97,-22],[64,-48],[30,-74]],float))
def passthru(s): ab,pl=_PT(s); return up(noarm(stand(.15,10)),arm=dict(fk=(float(ab),float(pl),120.),el=4,curl=.9,pr=60.),rp=(2*np.sin(np.pi*s),0,0))
ex('band-pass-through',passthru,links=BANDX,cam=(150,9))
post('dumbbell-lateral-lunge',lambda p,s:{**p,**{'arm'+k:dict(fk=tuple(mix((9.,5.,0.),t,s)),el=8.,lat=(0,0,-1),curl=.95,fp=1) for k,t in(('L',(26.,60.,0.)),('R',(20.,75.,0.)))}})
# ================================================================ stair climber: four steps that go round. Out of the column, down with the feet, into the base and back inside
from moves_last import stairs,SCF
def _round(t,Y=.62,Z=.33,rise=.20,run_=.26,ends=3.26,base=.070,out=-.06):
    """where a step is, t in stairs; the foot lands on it at t=1"""
    t=(t-out)%4+out; at_=lambda x:np.array([0,Y-rise*(x-1),Z-run_*(x-1)])
    if t<=ends: return at_(t)
    a,b=at_(ends),at_(out); w=(t-ends)/(4+out-ends); q=[a,np.array([0,base,a[2]+.03]),np.array([0,base,b[2]]),b]; L_=np.r_[0,np.cumsum([np.linalg.norm(q[i+1]-q[i]) for i in range(3)])]; L_/=L_[-1]; return np.array([np.interp(w,L_,[p[k] for p in q]) for k in range(3)])
def stairs2(u):
    """the foot rides down 1.24 stairs, then goes straight up past the edge of the next stair before it goes forward to the one after that"""
    p=dict(rp=(10,0,3*np.cos(4*np.pi*u)),sp=(2,0,0),hd=(-6,0,0),u=u); rise,run_=.20,.26
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        h=(2*u+ph)%1
        if h<.62: y,z,pt=.62-2*rise*h,.18-2*run_*h,26*ease_(max(0,(h/.62-.62)/.38))
        else:
            t=(h-.62)/.38; up_=ease_(min(1,t/.80)); go=ease_(max(0,(t-.24)/.76)); y=.62-2*rise*h+2*rise*up_+.035*np.sin(np.pi*t)**2; z=.18-2*run_*h+2*run_*go; pt=26*(1-ease_(min(1,t/.7)))
        footpath(p,sd,sx,z,y,pt,.10,3)
    p['pel']=(.0,1.372+.020*np.cos(8*np.pi*(u+.01)),-.005); return up(p,arm=dict(g=(.33,1.40,.30),lat=(.2,0,-1),e=(.6,-1,-.4),we=0,curl=.9))
_HR=PchipInterpolator([0,.22,.48,.72,1.],np.array([[.05,-.60],[.62,-.52],[1.12,-.26],[1.36,.12],[1.45,.58]]))
STM=many(box((-.34,0,-.68),(-.30,.18,.44),58,.09),box((.30,0,-.68),(.34,.18,.44),58,.09),box((-.30,0,-.68),(.30,.18,-.64),58,.09),box((-.34,0,.44),(.34,.96,.80),58,.09),*[rod((s*.30,.96,.64),(s*.30,1.60,.58),.024,G.FRAME,8,.08) for s in(-1,1)],box((-.30,1.50,.53),(.30,1.72,.59),58,.09),*[tube([(s*.36,float(a_),float(b_)) for a_,b_ in _HR(np.linspace(0,1,17))],.018,G.STEEL,8) for s in(-1,1)])
e=ex('stair-climber',stairs2,(fixed(),STM),*[((lambda k:lambda c:(np.eye(3),_round(c.p['u']*4+k)))(k),box((-.29,-.045,-.15),(.29,0,.15),58,.10)) for k in range(4)],mode='loop',cam=(-62,8)); e.keys=96
# ================================================================ the bell turns over the hand at an even pace, passing in front of it
def kbd2(c):
    g=c.grip('L'); la,m=nrm(c.ax('L','lat')),c.ax('L','m'); d1=nrm(g-c.bone('shL')); d2=nrm(nrm(c.bone('faL')-g)*.72-m*.72); a=nrm(d1-la*(la@d1)); b=nrm(d2-la*(la@d2)); th=np.arctan2(np.cross(a,b)@la,a@b); al=th-2*np.pi*np.sign(th); F=np.array([.2,.25,1.])
    if c.p.get('over'): th=min(th,al) if abs(th)>1.2 else th
    elif abs(th)>1.2 and (rot(la,al/2)@a)@F>(rot(la,th/2)@a)@F: th=al
    d=rot(la,th*min(1,max(0,c.p.get('flip',0))))@a; x=la; return np.stack([x,-d,np.cross(x,-d)],1),g
post('kettlebell-snatch',lambda p,s:{**p,'over':1})
for sl in 'kettlebell-snatch kettlebell-clean-and-press'.split(): BOOK[sl].gear=[(kbd2,BOOK[sl].gear[0][1])]+list(BOOK[sl].gear[1:])
# ================================================================ muscle-up on rings: the rings keep their plane while the hands turn over them
def ringstay(sd):
    sx=1 if sd=='L' else -1
    def f(c): g=c.grip(sd); u=nrm(np.array([sx*c.p.get('rx',.30),c.p.get('rt',2.5),c.p.get('rz',0.)])-g); la=orth(np.array([0,0,1.]),u); return np.stack([la,u,np.cross(la,u)],1),g+u*.088
    return f
BOOK['ring-muscle-up'].gear=[(ringstay(sd),m) for sd,(_,m) in zip('LR',BOOK['ring-muscle-up'].gear)]
# ================================================================ arms without any equipment: your own hand, a towel, your own grip
from moves_new import SITC,CHR
from moves_arm import SUP
def selfcurl(s):
    """the other hand presses on the wrist from above, all the way up"""
    q=noarm(stand(.13,10)); b=34+88*s; L_=dict(fk=(6,34,0),el=b,lat=SUP,we=0,curl=.95); p=up(q,armL=L_); X=rig.pose(settle(p))[1]; W_,E_=X[IX['hdL']],X[IX['faL']]; f=nrm(W_-E_); n=nrm(orth(np.array([0,f[2],-f[1]]),f))
    return up(p,armR=dict(g=tuple(W_-f*.012+n*.052),lat=tuple(f),fd=tuple(nrm(np.array([1,.0,.0])-n*.10)),e=(-.75,-.9,.15),curl=.42,thumb=.30))
ex('self-resisted-curl',selfcurl,cam=(-52,9))
def towcurl(s):
    """the foot pushes into the towel while both hands curl; the towel keeps its length"""
    q=noarm(SITC); q['sp']=(5-3*s,0,0); q['rp']=(4,0,0); S_=shoulders(q); b=rad(76+50*s); hy,hz=S_[1]-.262-cos(b)*.315,S_[2]+.02+sin(b)*.315; L_=.655; fz=.60-.10*s; fy=hy-np.sqrt(L_**2-(fz+.06-hz)**2-.13**2); d=lambda x:tuple(nrm(np.array([.10+np.sign(x-.1)*.05-x,fy-hy,fz+.10-hz])))
    return up(q,legL=dict(x=.10,z=fz,y=float(fy),yaw=2,toe=10+8*s,k=(.10,.9,.6)),armL=dict(g=(.235,hy,hz),lat=d(.235),e=(.35,-1,-.3),we=0,curl=.95),armR=dict(g=(-.035,hy,hz),lat=d(-.035),e=(-.35,-1,-.3),we=0,curl=.95))
def twl(sx,sd): return lambda c:[c.bone('toL',(sx*.050,-.046,-.02)),c.grip(sd),c.grip(sd)-c.ax(sd,'lat')*.075,c.grip(sd)-c.ax(sd,'lat')*.095+np.array([0,-.035,.030])]
ex('towel-biceps-curl',towcurl,CHR,links=[(.0125,96,twl(1,'L')),(.0125,96,twl(-1,'R')),(.0125,96,lambda c:[c.bone('toL',(.050,-.046,-.02)),c.bone('toL',(0,-.050,-.02)),c.bone('toL',(-.050,-.046,-.02))])],cam=(-56,10))
def twist(u):
    """wringing out a rolled towel: one wrist bends up while the other bends down"""
    k=np.sin(2*np.pi*u); q=noarm(stand(.13,10)); S_=shoulders(q); r={}
    for sd,sx in(('L',1),('R',-1)):
        a=rad(40*k*sx); fd=np.array([0,sin(a),cos(a)]); n=np.array([0,cos(a),-sin(a)]); W=np.array([sx*.155,S_[1]-.255,S_[2]+.285]); r['arm'+sd]=dict(g=tuple(W+fd*.088-n*.022),lat=(sx,0,0),fd=tuple(fd),e=(sx*.45,-1,-.25),curl=.95)
    return up(q,**r)
def tend(sd,sx): return lambda c:[c.grip(sd),c.grip(sd)+np.array([sx*.085,0,0]),c.grip(sd)+np.array([sx*.115,0,0])+c.ax(sd,'f')*.018-np.array([0,.020,0]),c.grip(sd)+np.array([sx*.125,0,0])+c.ax(sd,'f')*.030-np.array([0,.055,0])]
ex('towel-twist',twist,mode='loop',links=[(.0165,96,lambda c:[c.grip('L'),c.grip('R')]),(.0165,96,tend('L',1)),(.0165,96,tend('R',-1))],cam=(-30,14))
# ================================================================ seen from the side of the head, so the crossed leg reads as a four
cam('figure-four-stretch',-118,14)
# ================================================================ dumbbell curls while sitting: arms hang outside the thighs, the palms turn up once the weights are above them
def scarm(S_,x,v,b0=6,b1=134,turn=(74,52)):
    b=b0+(b1-b0)*v; r=rad(b); E_=np.array([x,S_[1]-.262,S_[2]+.012]); d=np.array([0,-cos(r),sin(r)]); t=rad(90*ease_(min(1,max(0,(b-turn[0])/turn[1])))); lat=cos(t)*np.array([-.04,-sin(r),-cos(r)])+sin(t)*np.array([-1,0,-.05]); return dict(g=tuple(E_+d*(rig.arm['L']['l2']+.055)),lat=tuple(lat),e=(.30,-1,-.45),we=0,curl=.95)
def scurl(P,x=.285,**k):
    P=noarm(P); S_=shoulders(P); return lambda s:up(P,arm=scarm(S_,x,s,**k))
def scurl2(P,x=.285,**k):
    P=noarm(P); S_=shoulders(P)
    def f(u):
        w=np.sin(2*np.pi*u); q=dict(P); q['armL']=scarm(S_,x,max(0,w)**1.2,**k); q['armR']=mirror(scarm(S_,x,max(0,-w)**1.2,**k)); return q
    return f
from moves_over import SITB; from moves_skill import SITBALL; from moves_arm import ham,NEU,SUP
from moves_press import lie,shoulders
SITN=up(SITB,leg=dict(x=.135,yaw=9,k=(.10,1,.4))); SBN=up(SITBALL,leg=dict(x=.145,yaw=9,k=(.10,.6,1))); SBR={**{k:v for k,v in SBN.items() if k!='leg'},'legL':dict(x=.145,z=.46,yaw=9,k=(.10,.6,1)),'legR':dict(fk=(82,2,0),kn=8,an=-5)}
renew('seated-dumbbell-curl',scurl(SITN)); renew('ball-curl-leg-raised',scurl(SBR,.30)); renew('ball-seated-curl',scurl2(SBN,.30)); renew('ball-curl-leg-raised-alternating',scurl2(SBR,.30)); soft('ball-seated-curl ball-curl-leg-raised-alternating',.02)
# the same on the incline bench, legs a little closer together
LS2=up(lie(58,feet=(.17,.50)),hd=(2,0,0)); LS2['leg']=dict(LS2['leg'],k=(.14,1,.4))
def inc2(hammer):
    P=noarm(LS2); S_=shoulders(P)
    def f(s): return up(P,arm={**scarm(S_,.275,s,4,132,(74,52) if not hammer else (999,1)),'e':(.2,-1,-.45)})
    return f
renew('incline-dumbbell-curl',inc2(False)); renew('incline-hammer-curl',inc2(True))
# ================================================================ deadlifts: the knees straighten first, so the bar rises in front of them
from moves_hinge import hinge,hang_,T0
def lift3(slug,A,M,B): renew(slug,rep(A,B,M)); reach(slug,4,mode='flat'); tallen(slug,10)
lift3('deadlift',hinge(.62,-.26,56,**hang_(.225,.105)),hinge(.865,-.27,55,hd=-24,**hang_(.50,.125)),T0())
lift3('rack-pull',hinge(.865,-.27,50,hd=-22,**hang_(.47,.115)),hinge(.94,-.15,28,hd=-12,**hang_(.62,.125)),T0())
# ================================================================ weights on the body lie on it, not in it
def shift(slug,i,d,bone):
    """moves gear number i by d, in the frame of a bone"""
    e=BOOK[slug]; h,g=e.gear[i]; e.gear[i]=((lambda c,h=h:(lambda R,t:(R,np.asarray(t,float)+c.rot(bone)@np.array(d,float)))(*h(c))),g)
def onbody(slugs,bone,g,**k):
    """both hands (or one) resting on a weight that lies on the body: g in the frame of the bone"""
    for sl in slugs.split(): post(sl,lambda p,s:up(noarm(p),arm=dict(wb=(bone,*g),**k)))
for sl,i in(('weighted-crunch',0),('decline-sit-up',1)): shift(sl,i,(0,0,.048),'sp5'); onbody(sl,'sp5',((.155,.0,.233),(0,-.35,1.),(-1,.25,0)),e=(1,-.9,.1),curl=.5)
shift('weighted-sissy-squat',0,(0,0,.055),'sp5'); onbody('weighted-sissy-squat','sp5',((.045,.02,.240),(-1.,-.15,-.05),(-.3,1,.2)),e=(.5,-1,.1),curl=.2)
shift('weighted-shrimp-squat',0,(0,0,.055),'sp5'); post('weighted-shrimp-squat',lambda p,s:{**p,'armL':settle(dict({k:v for k,v in p.items() if k[:3]!='arm'},armL=dict(wb=('sp5',(-.035,-.01,.245),(-.35,-1,-.05),(-1,.35,.10)),e=(.8,-1,.1),curl=.25)))['armL']})
shift('weighted-inverted-row',1,(0,0,.052),'sp4')
# ================================================================ the plate on the belt hangs in front of the legs
for sl in('weighted-pull-up','weighted-chin-up'):
    e=BOOK[sl]; h,g=e.gear[1]; e.gear[1]=((lambda c,h=h:(h(c)[0],np.asarray(h(c)[1],float)+np.array([0,.02,.095]))),g); e.links=[(.005,60,(lambda sx:lambda c:[c.bone('pelvis',(sx*.105,.03,.128)),c.bone('pelvis',(sx*.075,-.10,.165)),c.bone('pelvis')+np.array([sx*.012,-.46+.02+.17,.195])])(sx)) for sx in(-1,1)]
e=BOOK['weighted-dip']; e.links=[(.005,60,(lambda sx:lambda c:[c.bone('pelvis',(sx*.105,.03,.128)),c.bone('pelvis',(sx*.075,-.10,.165)),c.bone('pelvis')+np.array([sx*.012,-.50+.17,.10])])(sx)) for sx in(-1,1)]
# ================================================================ side lunge with dumbbells: the inner one crosses in front of the standing leg and ends beside the shin
def latl(p,s):
    q=settle(noarm(p)); _,XX=rig.pose(q); t=ease_(s); r=dict(noarm(p))
    for sd,sx,a,b,z1,up_ in(('L',1,.34,1.13,.05,0.),('R',-1,-.34,.735,.06,.30)):
        S_=XX[IX['sh'+sd]]; T_=np.array([a+(b-a)*t,.80+(.30-.80)*s,.06+(z1-.06)*s+up_*sin(pi*min(1,s*1.12))]); d=T_-S_; r['arm'+sd]=dict(g=tuple(S_+d*min(1,.605/np.linalg.norm(d))),lat=(0,0,-1) if sd=='L' else tuple(nrm((-.0-.75*sin(pi*s),0,-1))),e=(sx*.5,0,-1),curl=.95)
    return r
post('dumbbell-lateral-lunge',latl)
# ================================================================ landmine squat: the end of the bar swings round its pivot, so the lifter sits back under it
from moves_legs import LM,land
land('landmine-squat',up(stand(.17,18),pel=(0,.985,-.085),rp=(13,0,0),hd=(-8,0,0),leg=dict(z=-.13),**LM(1.285,.300)),up(squat_(.47,-.33,27,hd=-18),leg=dict(z=-.13),**LM(.830,.047)),(0,.03,2.02),2.16,cam=(-58,8)); forward('landmine-squat')
# ================================================================ split squat in the smith machine: the bar lies on the back
e=BOOK['smith-machine-bulgarian-split-squat']; post('smith-machine-bulgarian-split-squat',lambda p,s:{**p,'pel':(p['pel'][0],p['pel'][1],p['pel'][2]+.040),**{l:({**p[l],'z':p[l]['z']+.040} if 'z' in p.get(l,{}) else p[l]) for l in('legL','legR') if l in p}})
# ================================================================ bodies lie on pads and pass bars, they do not go through them
def carry(slugs,v,hands=True):
    """moves the lifter, with what the hands hold, by v; the feet stay on the floor"""
    v=np.array(v,float)
    for sl in slugs.split():
        def g(p,s):
            p=dict(p); p['pel']=tuple(np.asarray(p['pel'],float)+v)
            if hands:
                if 'bar' in p: p['bar']=tuple(np.asarray(p['bar'],float)+v)
                for k in('arm','armL','armR'):
                    if 'g' in p.get(k,{}): p[k]=dict(p[k],g=tuple(np.asarray(p[k]['g'],float)+v))
            return p
        post(sl,g)
carry('captains-chair-knee-raise',(0,.14,0))
# doorway stretch, seen from behind: the forearms stay flat on the posts while the chest goes through
def flatfore(slugs,z,gz):
    """the elbow comes to rest at the same depth as the hand, on the face of the post"""
    def g(p,s):
        p=dict(p)
        for sd in 'LR':
            a=dict(p['arm'+sd]); a['g']=(a['g'][0],a['g'][1],gz); p['arm'+sd]=a
        for it in range(4):
            _,RR,XX=look(p)
            for sd in 'LR':
                a=p['arm'+sd]; S,W,E=XX[IX['ua'+sd]],XX[IX['hd'+sd]],XX[IX['fa'+sd]]; u=nrm(W-S); l=rig.arm[sd]; D_=np.linalg.norm(W-S); c=(D_*D_+l['l1']**2-l['l2']**2)/(2*D_); r=np.sqrt(max(1e-9,l['l1']**2-c*c)); C=S+u*c; a1=orth(np.array([sg(sd)*1.,-1.,0]),u); a2=np.cross(u,a1); A_,B_,K_=r*a1[2],r*a2[2],z-C[2]; R_=np.hypot(A_,B_)
                t0=np.arctan2(B_,A_); t=[t0+q*np.arccos(np.clip(K_/R_,-1,1)) for q in(1,-1)]; P_=[C+r*(np.cos(x)*a1+np.sin(x)*a2) for x in t]; b=max(P_,key=lambda q:q[0]*sg(sd)-q[1]); a['e']=tuple(b-(S+W)/2)
        return p
    post(slugs,g)
flatfore('doorway-chest-stretch',.112,.124); cam('doorway-chest-stretch',-150,8)
# sitting on the seat, not a finger over it
for _d,_s,_h in((.022,'machine-row machine-lateral-raise reverse-pec-deck',False),(.023,'barbell-seated-overhead-triceps-extension kettlebell-seated-military-press seated-dumbbell-press chin-tuck shoulder-blade-squeeze neck-side-stretch towel-biceps-curl',True),(.026,'seated-row single-arm-cable-row',False),(.026,'banded-seated-hip-abduction',False),(.018,'seated-knee-tuck',False),(.015,'rowing',False),(.028,'barbell-concentration-curl concentration-curl cable-kneeling-concentration-extension',True),(.032,'wrist-curl wrist-extension',True)): carry(_s,(0,-_d,0),hands=_h)
_HEEL={sd:np.array([0,-rig.J[IX['ft'+sd]][1],-.055]) for sd in 'LR'}; _BALL={sd:np.array([0,-rig.J[IX['to'+sd]][1],0]) for sd in 'LR'}; _TIP={sd:np.array([0,-rig.J[IX['to'+sd]][1]*.75,.075]) for sd in 'LR'}
def lowfoot(q,sd): _,RR,XX=look(q); return min((XX[IX['ft'+sd]]+RR[IX['ft'+sd]]@_HEEL[sd])[1],(XX[IX['to'+sd]]+RR[IX['to'+sd]]@_BALL[sd])[1],(XX[IX['to'+sd]]+RR[IX['to'+sd]]@_TIP[sd])[1])
def lifted(slugs,sd='R',how='step',gap=.014,w=.012):
    """the free foot passes over the floor: a little more bend in the knee (or hip) where it would touch"""
    def g(p,s):
        q={k:v for k,v in p.items() if k[:3]!='arm'}; l0=dict(p['leg'+sd]); y0=lowfoot(q,sd); x=gap-y0; want=y0+(x+np.sqrt(x*x+w*w))/2; d=0.
        def at_(d): l=dict(l0); f=l['fk']; l['fk']=(f[0]+d,*f[1:]); l['kn']=l.get('kn',0)+(2*d if how=='step' else 0); return l
        if want-y0<2e-4: return p
        a,b=0.,45.
        for it in range(16):
            d=(a+b)/2; q['leg'+sd]=at_(d); a,b=(d,b) if lowfoot(q,sd)<want else (a,d)
        return {**p,'leg'+sd:at_((a+b)/2)}
    post(slugs,g)
lifted('pistol-squat eccentric-pistol-squat barbell-one-leg-squat single-leg-box-squat assisted-pistol-squat',how='hip'); lifted('banded-kickback cable-kickback standing-leg-kickback bodyweight-single-leg-deadlift kettlebell-single-leg-deadlift single-leg-romanian-deadlift leg-swings-stretch machine-glute-kickback')
def gearof(slug,like):
    """number of the piece of gear with as many points as this one"""
    n=len(like.done().V); return [k for k,(_,g) in enumerate(BOOK[slug].gear) if len(g.V)==n][0]
IBN=(fixed((0,.0,-.34),Ry(180)),many(at(at(G.padbox(.28,.50),(0,0,-.37)),(0,.72,.0),Rx(38)),G.feet(-.62),G.feet(.10),rod((0,.04,-.60),(0,1.02,-.52),.024,G.FRAME,8,.1),rod((0,.04,.08),(0,.76,-.12),.024,G.FRAME,8,.1),box((-.03,0,-.62),(.03,.045,.10),G.FRAME,.13)).done())
for sl in('chest-supported-row','spider-curl','dumbbell-incline-y-raise'): BOOK[sl].gear[-1]=IBN; carry(sl,(0,.075,-.058))
from moves_hinge import BNC
for sl in('hip-thrust','smith-machine-hip-thrust','banded-hip-thrust','dumbbell-hip-thrust','bench-hip-extension'):
    k=gearof(sl,BNC()[1]); h,g=BOOK[sl].gear[k]; BOOK[sl].gear[k]=(fixed((0,0,-.440),Ry(90)),g)
import moves_core as MC_
_f=MC_._F; HYB2=many(at(box((-.17,-.065,-.20),(.17,0,.08),G.PAD,.07),(0,.925,.073),Rx(-47)),at(box((-.22,-.03,-.18),(.22,0,.16),62,.08),(_f*[0,1,1]+np.array([0,-.100,.030])),Rx(45)),rod((-.22,_f[1]+.05,_f[2]-.075),(.22,_f[1]+.05,_f[2]-.075),.042,G.PAD,12,.06),rod((0,.04,.30),(0,.873,.111),.026,G.FRAME,8,.1),rod((0,_f[1]-.12,_f[2]+.06),(0,.62,.16),.024,G.FRAME,8,.1),rod((0,.04,_f[2]-.02),(0,_f[1]-.10,_f[2]+.04),.024,G.FRAME,8,.1),box((-.03,0,_f[2]-.05),(.03,.045,.34),G.FRAME,.12),box((-.24,0,.28),(.24,.045,.34),G.FRAME,.12),box((-.24,0,_f[2]-.08),(.24,.045,_f[2]-.02),G.FRAME,.12)).done()
BOOK['back-extension'].gear=[(fixed(),HYB2)]
carry('leg-extension seated-leg-curl hip-abduction-machine hip-adduction-machine',(0,.03,0)); carry('reverse-hyperextension',(0,.012,-.055),hands=False); carry('lying-rear-lateral-raise',(0,.022,0),hands=False)
e=BOOK['lying-rear-lateral-raise']; e.gear[-1]=(fixed((0,0,.34)),e.gear[-1][1])
# neutral grip: two handles that reach out from the bar, the head rises between them behind the bar
from moves_pull import BY,LOWB,irow,rng
BOOK['neutral-grip-pull-up'].gear=[(fixed((0,BY,0)),many(at(G.pullbar(.72),(0,0,.175)),*[rod((sx*.24,0,-.12),(sx*.24,0,.175),.016,G.STEEL,8,.04) for sx in(-1,1)]).done())]
irow('incline-row',LOWB,th=(17,40),x=.32,gap=.215); reach('incline-row',6,how='toes'); feetout('incline-row',4); e=BOOK['incline-row']; h,g=e.gear[0]; e.gear[0]=((lambda c,h=h:(h(c)[0],np.asarray(h(c)[1],float)+[0,0,.06])),g); post('incline-row',lambda p,s:{**p,**{k:dict(p[k],g=tuple(np.asarray(p[k]['g'],float)+[0,0,.06])) for k in('armL','armR')}})
# muscle-ups: the chest swings back round the bar while the elbows turn over
for sl in('bar-muscle-up','band-muscle-up'): post(sl,lambda p,s:{**p,'pel':(p['pel'][0],p['pel'][1],p['pel'][2]-.165*np.exp(-((s-.725)/.140)**2))})
# leg press: the back lies on the pad
for sl in('leg-press','leg-press-calf-raise'): post(sl,lambda p,s:up(p,rp=(-51,0,0),sp=(3,0,0),hd=(16,0,0)))
# triceps on the rings: the rings hang in front of the face when the elbows are bent
from moves_push import body_line,solve_th,shy
def rtx2(s):
    p=body_line(solve_th(1.05-.33*s),az=-.95,hd=-10+4*s); return p
_rta=lambda s,z:up(rtx2(s),arm=dict(g=(.17,.62,z),lat=(1,0,-.1),e=(.18,-.75,1),we=0,curl=.95))
_lo,_hi=shy(rtx2(0))[2],shy(rtx2(0))[2]+.60      # the rings hang just where straight arms reach them
for _ in range(30):
    _zr=(_lo+_hi)/2
    if look(fin(_rta(0.,_zr)))[0]['armL']<rch(8): _lo=_zr
    else: _hi=_zr
rng('ring-tricep-extension',lambda s:up(rtx2(s),arm=dict(g=(.17,.62,_zr),lat=(1,0,-.1),e=(.18,-.75,1),we=0,curl=.95),rz=_zr,rt=1.75,rx=.2),cam=(-60,8)); feetin('ring-tricep-extension')
# ================================================================ legs that cross pass in front of each other
def xcl(p,u):
    k=(1+np.cos(2*np.pi*u))/2; p=dict(p)
    for sd,sx,v in(('L',1,k),('R',-1,1-k)): v=ease_(v); c=ease_(min(1,max(0,(v-.76)/.24))); d=ease_(min(1,max(0,(v-.3)/.7))); q=p['leg'+sd]; p['leg'+sd]=dict(q,x=.09-.20*c,z=q['z']+.12*d,heel=q['heel']-25*d,k=(sx*(.12-.60*c),-1,.5+.5*v))
    return p
post('cross-body-mountain-climber',xcl)
def bendmore(p,s,d,o): f,a,t=p['legR']['fk']; return {**p,'legR':dict(p['legR'],fk=(f+d,a+o,t))}
post('cable-standing-hip-abduction',lambda p,s:bendmore(p,s,22*(1-ease_(min(1,s/.5))),3*(1-ease_(min(1,s/.5))))); post('cable-standing-hip-adduction',lambda p,s:bendmore(p,s,18*ease_(min(1,max(0,(s-.40)/.60))),4*ease_(min(1,max(0,(s-.40)/.60)))))
post('worlds-greatest-stretch',lambda p,s:{**p,'legL':dict(p['legL'],x=p['legL']['x']+.040)})
post('commando-pull-up',lambda p,s:{**p,'pel':(p['pel'][0]*1.38,p['pel'][1],p['pel'][2])})
# ================================================================ figure four: the outer ankle rests on the front of the other thigh, toes toward the knee
def turnabout(a,d): a=nrm(a); c,s=cos(rad(d)),sin(rad(d)); x,y,z=a; return np.array([[c+x*x*(1-c),x*y*(1-c)-z*s,x*z*(1-c)+y*s],[y*x*(1-c)+z*s,c+y*y*(1-c),y*z*(1-c)-x*s],[z*x*(1-c)-y*s,z*y*(1-c)+x*s,c+z*z*(1-c)]])
def ankleon(p,s):
    q={a:b for a,b in p.items() if a[:3]!='arm'}; X=rig.pose(settle(q))[1]; K_,H_=X[IX['caR']],X[IX['thR']]; t=nrm(K_-H_); n=nrm(np.cross((1,0,0),t)); n=n if n[2]<0 else -n
    A=K_+(H_-K_)*.20+n*.11+np.array([-.05,0,0]); R=np.stack([-n,np.cross(t,-n),t],1); R=turnabout(R[:,1],10)@R; return {**p,'legL':dict(f=(tuple(A),R,R),k=(1.4,.35,-.3))}
post('figure-four-stretch',ankleon)
def behind(p,s):
    q={a:b for a,b in p.items() if a[:3]!='arm'}; X=rig.pose(settle(q))[1]; K_,H_=X[IX['caR']],X[IX['thR']]; d=nrm(K_-H_); b=nrm(np.cross((1,0,0),d)); b=b if b[2]>0 else -b; T_=H_+(K_-H_)*.62+b*.125; q=dict(p)
    for sd,x,e_,f_ in(('L',.112,(-.60,.19,.25),(-1,0,1.70)),('R',-.102,(-.88,.56,.98),(1,0,.33))): q['arm'+sd]=dict(g=(T_[0]+x,T_[1],T_[2]),lat=tuple(-d),fd=f_,e=e_,curl=.35)
    return q
post('figure-four-stretch',behind)
# ================================================================ hands that keep their hold: on a pole, on a wall, on the end of a bar that turns about a point on the floor
def keep(slugs,fn): post(slugs,lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],g=fn(k,p['arm'+k]['g'],s)) for k in 'LR'}})
def pole(slug,x,z,y): e=BOOK[slug]; e.gear=[(fixed((x,0,z)),e.gear[0][1])]; keep(slug,lambda k,g,s:(x,y+(.052 if k=='L' else -.052),z))
pole('assisted-squat',0,.45,1.11); pole('assisted-pistol-squat',.045,.43,1.07); post('assisted-pistol-squat',lambda p,s:{**p,'legR':dict(p['legR'],fk=(p['legR']['fk'][0],p['legR']['fk'][1]+4,p['legR']['fk'][2]))})
keep('bodyweight-calf-raise bodyweight-single-leg-calf-raise',lambda k,g,s:(g[0],1.355,g[2]-.030))
def onarc(slug,p0,R,el=4,lo=6.,hi=44.):
    """both arms straight, the hands on the end of the bar"""
    def f(p,s):
        a,b=lo,hi
        for _ in range(16):
            m=(a+b)/2; h=np.array(p0)+R*np.array([0,sin(rad(m)),-cos(rad(m))]); q={**p,**{'arm'+k:dict(p['arm'+k],g=(sg(k)*.044,h[1],h[2])) for k in 'LR'}}
            if look(q)[0]['armL']>rch(el): a=m
            else: b=m
        return q
    post(slug,f)
e=BOOK['landmine-romanian-deadlift']; e.gear=[(pivot((0,.03,2.10)),e.gear[0][1])]; onarc('landmine-romanian-deadlift',(0,.03,2.10),1.965)
def samelen(slug,p0,who='LR'):
    """the hands stay at one place of the bar"""
    e=BOOK[slug]; p0=np.array(p0,float); mid=lambda c:sum(c.grip(k) for k in who)/len(who); R=np.mean([np.linalg.norm(mid(e.solve(float(u)))-p0) for u in np.linspace(0,1,9)])
    def f(p,s): q=settle(p); RR,XX=rig.pose(q); h=mid(Ctx(q,RR,XX)); d=p0+R*nrm(h-p0)-h; return {**p,**{'arm'+k:dict(p['arm'+k],g=np.asarray(p['arm'+k]['g'],float)+d) for k in who}}
    post(slug,f)
samelen('landmine-squat',(0,.03,2.02)); samelen('meadows-row',(.30,.03,-1.55),'L')
def samex(slugs):
    """both hands stay at one place of the handle"""
    for sl in slugs.split(): e=BOOK[sl]; X_=float(np.mean([abs(e.solve(float(u)).grip(k)[0]) for u in np.linspace(0,1,9) for k in 'LR'])); keep(sl,lambda k,g,s,X_=X_:(sg(k)*X_,g[1],g[2]))
samex('kettlebell-romanian-deadlift dumbbell-sumo-squat kettlebell-sumo-deadlift')
def lrot2(u,A=None):
    x=np.sin(2*np.pi*u); yw=-44*x; P=dict(pel=(-.03*x,.95,-.02),rp=(4,0,yw*.42),sp=(3,0,yw*.68),hd=(-2,0,-yw*.4),legL=dict(x=.25,z=0,yaw=12-10*x),legR=dict(x=.25,z=0,yaw=12+10*x)); p0=np.array([0,.03,2.02]); az=rad((LA_ if A is None else A)*x); el=rad(43-7.5*abs(x)**1.6); h=p0+2.02*np.array([-sin(az)*cos(el),sin(el),-cos(el)*cos(az)])
    return up(P,armL=dict(g=tuple(h+[.028,0,0]),lat=(-.2,-1,.35),e=(.7,-1,-.1),we=-10,curl=.6),armR=dict(g=tuple(h-[.028,0,0]),lat=(.2,-1,.35),e=(-.7,-1,-.1),we=-10,curl=.6))
a_,b_=6.,24.
for _ in range(12):
    LA_=(a_+b_)/2; r_=max(max(look(lrot2(u))[0]['armL'],look(lrot2(u))[0]['armR']) for u in(.25,.20,.15,.10,.0))
    if r_>rch(9): b_=LA_
    else: a_=LA_
renew('landmine-rotation',lrot2)
def onhand(slug): post(slug,lambda p,s:{**p,'bar':tuple((lambda q:Ctx(q,*rig.pose(q)).grip('L'))(settle(p)))})
onhand('barbell-one-arm-snatch')
# ================================================================ hack squat: the handles reach the hands
e=BOOK['hack-squat']; from moves_calf import HKP; from gear import many,rod,box,disc
e.gear=[e.gear[0],(HKP,many(box((-.19,-.62,-.055),(.19,.22,0),G.PAD,.09),*[box((s*.20-.055,.17,-.04),(s*.20+.055,.225,.17),G.PAD,.07) for s in(-1,1)],*[rod((s*.20,.185,.12),(s*.20,.09,.332),.0135,G.STEEL,7,.05) for s in(-1,1)],*[rod((s*.185,.09,.332),(s*.345,.09,.332),.0155,G.STEEL,8,.05) for s in(-1,1)],*[disc((s*.42,-.45,-.09),(1,0,0),.19,.05,G.IRON,26,rings=(.75,.3)) for s in(-1,1)],rod((-.48,-.45,-.09),(.48,-.45,-.09),.02,G.STEEL,8,.07)).done())]
# ================================================================ side stretch: the lower hand slides down the outside of the thigh
def sidest3(u):
    k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); p=dict(pel=(-.03*(L_-R_),1.008,.012),rp=(0,0,0),sp=(0,30*(L_-R_),0),hd=(0,8*(L_-R_),0),leg=dict(x=.16,z=0,yaw=8)); p['armR']=dict(fk=(10+160*L_+15.5*R_,6,0),el=8+14*L_,curl=.12); p['armL']=dict(fk=(10+160*R_+15.5*L_,6,0),el=8+14*R_,curl=.12); return p
BOOK['standing-side-stretch'].f=sidest3
# ================================================================ side plank with rotation: the arm sweeps in front of the chest and through the gap under the ribs
from scipy.interpolate import CubicSpline as _CS
_SPR=_CS([0,.25,.5,.75,1.],np.array([(-.060,1.363,.045),(-.22,1.10,.47),(-.40,.585,.52),(-.36,.27,.32),(-.20,.185,-.17)]),bc_type='clamped'); _SPF=_CS([0,.25,.5,.75,1.],np.array([(0,1,.05),(-.05,.62,.78),(-.22,-.25,.95),(-.15,-1,.0),(0,-.25,-1.)])); _SPE=_CS([0,.5,.75,1.],np.array([(-.4,-.3,.7),(-.5,-.5,.4),(-.3,.1,1),(-.2,.4,1.)]))
def sprot2(s):
    v=ease_(s); p=BOOK['side-plank'].f(0); p.pop('armR'); p['sp']=(6*v,0,50*v); p['armR']=dict(g=tuple(_SPR(s)),lat=tuple(nrm(mix((-1,0,-.1),(-.9,0,.3),v))),fd=tuple(nrm(_SPF(s))),e=tuple(_SPE(s)),curl=.08); return p
renew('side-plank-rotation',sprot2)
# ================================================================ pull-through: a wide stance, so that the hands reach back between the thighs
def wide(p,s):
    p=dict(p); w=ease_(s)
    for k in 'LR': p['leg'+k]=dict(p['leg'+k],x=.34,yaw=30,k=(sg(k)*(1.-.5*w),.3,1)); a=p['arm'+k]; g=np.asarray(a['g'],float); p['arm'+k]=dict(a,g=(sg(k)*.034,g[1]+.012*w,g[2]+.085*w-.02*(1-w)),e=(sg(k)*.25,0,-.8))
    return p
post('cable-pull-through',wide); cam('cable-pull-through',-60,9)
# ================================================================ halo: the bell goes round the head with room for both arms
_HP=(0.199,0.225,1.698,0.154,0.112,0.043); _HK=np.array([[0.95,0.43,0.17],[1.6,0.6,0.19],[1.05,0.37,0.19],[1.48,0.59,0.23],[0.67,0.21,0.1],[0.43,0.17,0.04],[1.62,0.73,0.2],[1.36,0.66,0.26]]); _HS=around(np.arange(8)/8,_HK)
def halo3(u):
    P=stand(.15,10); q={k:v for k,v in P.items() if k!='arm'}; t=2*np.pi*u; S,c=np.sin(t),np.cos(t); rx,rz,y0,ys,yb,z0=_HP; C=np.array([rx*S,y0+yb*(1-c)/2+ys*S*S,z0+rz*c]); q['sp']=(0,0,0); q['hd']=(0,0,0)
    for sd,sx,ph in(('L',1,u),('R',-1,-u)): e=_HS(ph%1.); up_=max(0.,e[1])/max(.6,np.linalg.norm(e)); q['arm'+sd]=dict(g=tuple(C+np.array([sx*.055,0,0])),lat=(0,1.,0),e=(sx*e[0],e[1],e[2]),we=0,curl=.9,cl=(16*up_,0))
    q['kc']=tuple(C); return q
BOOK['kettlebell-halo'].f=halo3
# ================================================================ elliptical: one real linkage, walking forward (crank, foot bar, lever that turns on the post)
_EC,_EO,_ER,_EL=np.array([-.62,.34]),np.array([.65,.98]),.21,.82; _EB=float(np.linalg.norm(_EO-[0,_EL]-_EC)); _LV=[(0,-_EL),(0,.12),(-.24,.31),(-.24,.53)]
def linkage(t):
    """(z, y) of the crank pin and of the foot of the lever, and how far the lever leans"""
    A=_EC+_ER*np.array([np.cos(t),-np.sin(t)]); d=_EO-A; D_=np.linalg.norm(d); a=(D_*D_+_EB*_EB-_EL*_EL)/(2*D_); h=np.sqrt(_EB*_EB-a*a); d/=D_; B=A+d*a+h*np.array([d[1],-d[0]]); return A,B,np.arctan2(B[0]-_EO[0],_EO[1]-B[1])
def lever(th,q): c,s=np.cos(th),np.sin(th); return _EO+np.array([q[0]*c-q[1]*s,q[0]*s+q[1]*c])
def ellip2(u):
    p=dict(pel=(0,1.213+.020*np.cos(4*np.pi*u),-.02),rp=(7,0,-6*np.cos(2*np.pi*u)),sp=(2,0,9*np.cos(2*np.pi*u)),hd=(-3,0,-3*np.cos(2*np.pi*u)))
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        A,B,th=linkage(2*np.pi*(u+ph)); w=B-A; ti=-np.arctan2(w[1],w[0]); R=Rx(np.degrees(ti)); m=A+.5*w; P=np.array([sx*.11,m[1],m[0]])+R@np.array([0,.05,0]); g=lever(th,(-.24,.44))
        p['leg'+sd]=dict(f=(tuple(P+R@np.array([0,.097,-.05])),R,R),k=(sx*.06,.4,1)); p['P'+sd]=tuple(P); p['Q'+sd]=R; p['A'+sd]=A; p['B'+sd]=B; p['T'+sd]=th
        p['arm'+sd]=dict(g=(sx*.26,g[1],g[0]),lat=(0,-np.cos(th),np.sin(th)),e=(sx*.5,-1,-.4),we=0,curl=.95)
    return p
_PD=lambda sd:((lambda c:(np.array(c.p['Q'+sd]),np.array(c.p['P'+sd]))),box((-.075,-.035,-.16),(.075,0,.20),58,.07))
def _lv(sd,sx): return lambda c:[(lambda q,x:np.array([sx*x,q[1],q[0]]))(lever(c.p['T'+sd],q),x) for q,x in zip(_LV,(.19,.20,.26,.26))]
def _br(sd,sx): return lambda c:[np.array([sx*.05,c.p['A'+sd][1],c.p['A'+sd][0]]),np.array([sx*.19,c.p['B'+sd][1],c.p['B'+sd][0]])]
ex('elliptical',ellip2,(fixed(),ELF),(fixed(),many(rod((-.20,_EO[1],_EO[0]),(.20,_EO[1],_EO[0]),.016,G.STEEL,8,.05))),_PD('L'),_PD('R'),links=[(.0155,G.STEEL,_lv(sd,sx)) for sd,sx in(('L',1),('R',-1))]+[(.0155,G.FRAME,_br(sd,sx)) for sd,sx in(('L',1),('R',-1))],mode='loop',cam=(-64,7))
# the levers of the air bike are stiff and turn on the hub
_AO=np.array([.36,.38]); _ab=BOOK['assault-bike'].f
def turnq(O,th,q): c,s=np.cos(th),np.sin(th); return O+np.array([q[0]*c+q[1]*s,-q[0]*s+q[1]*c])
def abike(u):
    p=dict(_ab(u))
    for sd,sx in(('L',1),('R',-1)): a=dict(p['arm'+sd]); th=-sx*.18*np.cos(2*np.pi*u-np.pi/4); g=turnq(_AO,th,(.04,.78)); a['g']=(a['g'][0],g[1],g[0]); p['arm'+sd]=a; p['T'+sd]=th
    return p
BOOK['assault-bike'].f=abike
def _al(sd,sx): return lambda c:[(lambda q:np.array([sx*x,q[1],q[0]]))(turnq(_AO,c.p['T'+sd],q_)) for x,q_ in((.09,(0,0)),(.14,(.04,.24)),(.17,(.04,.78)),(.27+.075,(.04,.78)))]
BOOK['assault-bike'].links=BOOK['assault-bike'].links[:2]+[(.0155,G.STEEL,_al(sd,sx)) for sd,sx in(('L',1),('R',-1))]
# ================================================================ ankles bend only as far as ankles can
def ankleof(RR,XX,sd):
    """0 standing, positive toes pulled up, negative pointed"""
    Rs=RR[IX['ca'+sd]]; f=RR[IX['ft'+sd]]@np.array([0,0,1.]); n=Rs@np.array([1.,0,0]); f0=Rs@np.array([0,0,1.]); f_=nrm(f-n*(f@n)); f0=nrm(f0-n*(f0@n)); return -deg(atan2(np.cross(f0,f_)@n,f0@f_))
def over0(x,w=6.): return (x+np.sqrt(x*x+w*w))/2
def soles(slugs,lo=-40.,hi=37.,who='LR'):
    def fn(p,s):
        p=dict(p); q={k:v for k,v in p.items() if k[:3]!='arm'}; _,RR,XX=look(q); goal={sd:(lambda b:b+over0(lo-b)-over0(b-hi))(ankleof(RR,XX,sd)) for sd in who}
        for it in range(5):
            if it: _,RR,XX=look(q)
            for sd in who:
                l=dict(p['leg'+sd]); d=goal[sd]-ankleof(RR,XX,sd)
                if 'J' in l: continue
                if 'fk' in l: l['an']=l.get('an',0)+d
                elif 'f' in l: A_,R,Rt=l['f']; Q_=rot(R@np.array([1.,0,0]),rad(-d)); l['f']=(A_,Q_@R,Q_@Rt)
                else: t=l.get('toe',0)-l.get('heel',0)+d; l['toe'],l['heel']=max(0.,t),max(0.,-t)
                p['leg'+sd]=l; q['leg'+sd]=l
        return p
    post(slugs,fn)
soles('elevated-glute-bridge',lo=-26); soles('lying-hamstring-walkout inverted-row weighted-inverted-row wide-inverted-row ring-row',lo=-24); soles('weighted-bench-dip bench-dip',lo=-40); soles('heel-slides cross-body-crunch',lo=-38)
soles('kneeling-hip-flexor-stretch smith-machine-bulgarian-split-squat barbell-single-leg-split-squat bodyweight-bulgarian-split-squat',lo=-54,who='R'); soles('childs-pose',lo=-56)
soles('mountain-climber cross-body-mountain-climber sprawl squat-thrust half-burpee burpee reverse-lunge barbell-reverse-lunge dumbbell-reverse-lunge kettlebell-reverse-lunge smith-machine-reverse-lunge deficit-reverse-lunge worlds-greatest-stretch',lo=-55,hi=33)
# ================================================================ a bench under a lying lifter ends at the head, so that the weight can pass behind it
def benchend(slugs,over=.300):
    for sl in slugs.split():
        e=BOOK[sl]; c=e.solve(0.); z=(c.XX[IX['uaL']][2]+c.XX[IX['uaR']][2])/2
        for i,(h,g) in enumerate(e.gear):
            R,o=h(c); W=g.V@R.T+np.asarray(o,float)
            if np.ptp(W[:,0])<.6 and np.ptp(W[:,2])>.9 and W[:,1].min()<.02: d=(z-over)-W[:,2].min(); e.gear[i]=((lambda h,d:lambda c:(lambda r:(r[0],np.asarray(r[1],float)+np.array([0,0,d])))(h(c)))(h,d),g); break
        else: raise Exception(sl)
benchend('barbell-behind-head-triceps-extension dumbbell-lying-triceps-extension dumbbell-pullover barbell-bent-arm-pullover barbell-front-raise-and-pullover single-dumbbell-skullcrusher dumbbell-around-pullover')
# ================================================================ who hangs from the hands, or stands on them, has the weight right under or over them
def weight(XX):
    """middle of the body's weight (share of each part after Dempster)"""
    X=lambda n:XX[IX[n]]; o=[(X('head')+(X('head')-X('sp5'))*.25,.081),(((X('uaL')+X('uaR'))*.5+(X('thL')+X('thR'))*.5)/2,.497)]
    for s in 'LR': o+=[(X('ua'+s)*.564+X('fa'+s)*.436,.028),(X('fa'+s)*.57+X('hd'+s)*.43,.016),(X('hd'+s),.006),(X('th'+s)*.567+X('ca'+s)*.433,.100),(X('ca'+s)*.567+X('ft'+s)*.433,.0465),(X('ft'+s)+np.array([0,-.05,0]),.0145)]
    return sum(p*m for p,m in o)/sum(m for _,m in o)
def poise(slugs,how='slide',to=0.,k=1.,low=True):
    """slide: the body moves over the hands, the elbows stay as bent as they are; swing: body and arms turn together about the hands, the legs keep their angle to the floor"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f
        def g(s,f=f):
            q=fin(f(s)); _,RR,XX=look(q); H=(np.array(q['armL']['g'],float)+np.array(q['armR']['g'],float))/2 if 'g' in q['armL'] else (XX[IX['hdL']]+XX[IX['hdR']])/2; S0=(XX[IX['uaL']]+XX[IX['uaR']])/2; L0=np.hypot(*(S0-H)[1:]); up_=1 if S0[1]>H[1] else -1; d0=(H[2]+to-weight(XX)[2])*k; goal=weight(XX)[2]+d0
            for _ in range(7):
                _,RR,XX=look(q); d=goal-weight(XX)[2]
                if abs(d)<2e-4: break
                if how=='slide':
                    S_=(XX[IX['uaL']]+XX[IX['uaR']])/2; z=S_[2]+d/.93; y=H[1]+up_*np.sqrt(max(1e-4,L0*L0-(z-H[2])**2)) if low else S_[1]; q=dict(q); q['pel']=tuple(np.array(q['pel'],float)+[0,y-S_[1],d/.93])
                else:
                    C=weight(XX); r=C-H; dl=float(d/(-r[1])); q=turnb(q,XX,H,-dl)
                    for key in('leg','legL','legR'):
                        if key in q and 'fk' in q[key]: q[key]={**q[key],'fk':(q[key]['fk'][0]-deg(dl),*q[key]['fk'][1:])}
            return q
        e.f=g
poise('full-back-lever straddle-back-lever adv-tuck-back-lever'); poise('full-planche straddle-planche adv-tuck-planche tuck-planche',to=.03); poise('chest-dip weighted-dip negative-dip ring-dip',k=.85); poise('l-sit-hold ring-l-sit',k=.85)
poise('hanging-leg-raise hanging-knee-raise',how='swing',k=.85)
def hipsin(sl,left=.3):
    """the head goes past the bar on one side, the hips stay under it"""
    e=BOOK[sl]; f=e.f
    def g(s):
        q=fin(f(s)); _,RR,XX=look(q); x0=weight(XX)[0]
        for _ in range(4):
            _,RR,XX=look(q); C=weight(XX); P=XX[IX['head']]; dl=float((x0*left-C[0])/max(.2,P[1]-C[1]))
            if abs(dl)<1e-4: break
            a,b,c=q.get('rp',(0,0,0)); R=q.get('Rp'); R=ry(c)@rx(a)@rz(-b) if R is None else np.asarray(R); M=rot((0,0,1),dl); q=dict(q); q['Rp']=M@R; q['pel']=tuple(P+M@(np.array(q['pel'],float)-P))
        return q
    e.f=g
hipsin('commando-pull-up'); poise('commando-pull-up',k=.35,low=False)
# ================================================================ a fly ends with the hands together: each arm swings on around its shoulder, as bent as before
def together(slugs,x1,pw=1.3):
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def turned(p,ph):
            p=dict(p); _,RR,XX=look(p); ax=RR[IX['sp5']]@np.array([0,1.,0]); ax=nrm(ax*[0,1,1])
            for sd,sx in(('L',1),('R',-1)):
                S_=XX[IX['ua'+sd]]; R=rot(ax,sx*ph); a=dict(p['arm'+sd]); a['g']=tuple(S_+R@(np.array(a['g'],float)-S_))
                for k in('lat','fd','e'):
                    if a.get(k) is not None: a[k]=tuple(R@np.array(a[k],float))
                p['arm'+sd]=a
            return p
        def g(s,f=f,memo=memo,turned=turned):
            if 'ph' not in memo:
                p=fin(f(1.)); x=lambda v:float(np.array(turned(p,v)['armL']['g'])[0]); v=0.; h=.02
                for _ in range(30): d=(x(v+h)-x(v))/h; v-=max(-.2,min(.2,(x(v)-x1)/d))
                memo['ph']=v
            return turned(fin(f(s)),memo['ph']*max(0.,s)**pw)
        e.f=g
together('cable-fly flat-bench-cable-fly incline-cable-fly band-chest-fly pec-deck',.055); together('dumbbell-fly incline-dumbbell-fly dumbbell-decline-fly',.070)
# ================================================================ loops with fast turns get their key moments closer together
for _s,_k in (('push-up-shoulder-tap',96),('t-push-up',96),('barbell-one-arm-snatch',96),('kettlebell-turkish-get-up',144),('bird-dog',72),('plank-shoulder-tap',72)): BOOK[_s].keys=_k
