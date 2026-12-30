from moves_fix import *
import moves_hinge as MH_
BRG=MH_.bridgef(); A_,B_q=stand(.17,18),squat_()
CRS=dict(arm=dict(wb=('sp5',(.02,.035,.155),(.3,-.9,-.05),(-.9,-.2,.1)),e=(.9,-1,.1),curl=.12,thumb=.05))
def arms(p,**k): return {**noarm(settle_free(p)),**k}
FW0=dict(arm=dict(fk=(12,40,0),el=12)); HIP0=HIP_
def loop3(*k): return flow(*k)
# ---------------------------------------------------------------- legs, standing
def s2s(s):
    A=dict(pel=(0,.560,-.31),rp=(2,0,0),sp=(4,0,0),hd=(0,0,0),leg=dict(x=.15,z=0,yaw=8,k=(.2,.6,1))); M=dict(pel=(0,.62,-.24),rp=(40,0,0),sp=(4,0,0),hd=(-24,0,0),leg=dict(x=.15,z=0,yaw=8,k=(.2,.5,1))); B=dict(pel=(0,1.010,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.15,z=0,yaw=8,k=(.2,.3,1)))
    p=mix(A,M,ease_(s/.38)) if s<.38 else mix(M,B,ease_((s-.38)/.62)); return arms(p,**CRS)
ex('chair-squat',s2s,(fixed((0,0,-.40)),G.chair()),cam=(-54,8))
ex('sumo-squat',rep(arms(stand(.33,40),**CR),arms(SUMO(.55,-.10),**CR)),cam=(-14,7))
FWS=dict(arm=dict(fk=(110,88,0),el=6,curl=.1)); ex('squat-pulse',lambda u:arms(mix(squat_(.50,-.21,34),squat_(.66,-.17,26),(1-np.cos(2*np.pi*u))/2),**FWS),mode='loop',cam=(-42,7))
ex('squat-hold',lambda s:arms(squat_(.525+.004*s,-.20,32),**FWS),mode='hold',cam=(-46,7))
def lift(sd,a=38):
    p=dict(pel=(.075 if sd=='R' else -.075,1.008,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0)); o='L' if sd=='R' else 'R'; p['leg'+o]=dict(x=.17,z=0,yaw=12,k=((1 if o=='L' else -1)*.2,.2,1)); return p,o
def ssl(u):
    """squat, stand and lift one leg out, squat, then the other leg"""
    h=(u*2)%1; sd='L' if u<.5 else 'R'; sx=1 if sd=='L' else -1; o='R' if sd=='L' else 'L'; q=ease_(h/.40) if h<.40 else 1-0 if h<.62 else 1-ease_((h-.62)/.38); up1=ease_(min(1,h/.42)) if h<.62 else 1-ease_((h-.62)/.38); l=np.sin(np.pi*min(1,max(0,(h-.26)/.48)))**1.0; l=ease_(l)
    p=dict(pel=(-sx*.10*l,.56+.45*up1,-.17+.18*up1),rp=(30*(1-up1),0,0),sp=(3*(1-up1),0,0),hd=(-18*(1-up1),0,0)); p['leg'+o]=dict(x=.17,z=0,yaw=14,k=(-sx*.25,.35,1)); p['leg'+sd]=dict(x=.17+.52*l,z=0,y=.30*l,yaw=14,k=(sx*.25,.35,1)); return up(p,**CR)
ex('squat-side-leg-lift',ssl,mode='loop',cam=(-14,7))
ex('squat-calf-raise',flow((0,arms(squat_(.52,-.20,32),**FWS)),(.34,arms(up(stand(.17,18),leg=dict(heel=0)),**FW0)),(.50,arms(up(stand(.17,18),pel=(0,1.105,.10),leg=dict(heel=38)),**FW0)),(.60,arms(up(stand(.17,18),pel=(0,1.105,.10),leg=dict(heel=38)),**FW0)),(.74,arms(up(stand(.17,18),leg=dict(heel=0)),**FW0))),mode='loop',cam=(-52,7))
RUNA=lambda k:dict(armL=dict(fk=(8+40*abs(k),78 if k<0 else -82,0),el=86,curl=.5),armR=dict(fk=(8+40*abs(k),78 if k>0 else -82,0),el=86,curl=.5))
def jl(u):
    """change legs in the air"""
    c=np.cos(2*np.pi*u); k=np.tanh(3.2*c)/np.tanh(3.2); a=np.exp(-((((u-.25)%.5+.25)%.5-.25)/.075)**2); p=dict(pel=(0,.60+.36*a,0),rp=(6-3*a,0,0),sp=(0,0,0),hd=(-3,0,0)); f=(k+1)/2
    for sd,sx,v in(('L',1,f),('R',-1,1-f)): p['leg'+sd]=dict(x=.10,z=-.58+1.0*v,y=.20*a,yaw=4,heel=60*(1-v)+18*a*v,k=(sx*.05,-.4+1.0*v,1)); 
    return {**p,**RUNA(k)}
ex('jumping-lunge',jl,mode='loop',cam=(-58,7))
DIP=arms(squat_(.70,-.15,34,.13,8,-18),arm=dict(fk=(46,-86,0),el=14)); TAKE=arms(up(stand(.12,6),pel=(0,1.05,.02),leg=dict(heel=32)),arm=dict(fk=(110,82,0),el=20)); 
def airp(y,**k): return up(dict(pel=(0,1.0+y,.02),rp=(2,0,0),sp=(4,0,0),hd=(0,0,0),leg=dict(x=.12,z=.02,y=y,yaw=5,heel=30,k=(.05,.4,1))),**k)
TUCKP=airp(.36,rp=(10,0,0),sp=(12,0,0),leg=dict(z=.10,y=.86,heel=10,k=(.05,1,.8)),arm=dict(fk=(64,82,0),el=40,curl=.3)); ex('tuck-jump',flow((0,DIP),(.20,TAKE),(.42,TUCKP),(.62,TAKE),(.80,DIP)),mode='loop',cam=(-54,7))
ex('star-jump',flow((0,arms(squat_(.66,-.16,30,.13,10,-16),arm=dict(fk=(20,70,0),el=30))),(.20,arms(up(stand(.13,8),pel=(0,1.05,.02),leg=dict(heel=30)),arm=dict(fk=(50,30,0),el=14))),(.42,airp(.30,leg=dict(x=.52,y=.36,z=0,heel=24),arm=dict(fk=(142,4,0),el=4,curl=.05))),(.62,arms(up(stand(.13,8),pel=(0,1.05,.02),leg=dict(heel=30)),arm=dict(fk=(50,30,0),el=14))),(.82,arms(squat_(.66,-.16,30,.13,10,-16),arm=dict(fk=(20,70,0),el=30)))),mode='loop',cam=(-8,6))
def sqj(u):
    k=(1-np.cos(2*np.pi*u))/2; a=abs(np.sin(2*np.pi*u))**1.3; x=.12+.26*k; return arms(squat_(.76-.12*k+.06*a,-.16,28,x,10+16*k,-16),**CR)|dict(leg=dict(x=x,z=0,y=.06*a,yaw=10+16*k,heel=18*a,k=(.25,.35,1)))
ex('squat-jack',sqj,mode='loop',cam=(-14,8))
def sh(p,z): p=dict(p); p['pel']=(p['pel'][0],p['pel'][1],p['pel'][2]+z); p['leg']=dict(p['leg'],z=p['leg'].get('z',0)+z); return p
BJ=[(0.,sh(arms(squat_(.62,-.18,44,.14,8,-24),arm=dict(fk=(56,-86,0),el=10)),-.55)),(.20,sh(up(TAKE,rp=(20,0,0),pel=(0,1.0,.22)),-.55)),(.40,sh(airp(.26,rp=(16,0,0),leg=dict(y=.42,z=.14,heel=6,toe=0),arm=dict(fk=(120,84,0),el=10)),.05)),(.58,sh(arms(squat_(.54,-.26,40,.14,8,-22),arm=dict(fk=(84,86,0),el=10)),.55)),(.70,sh(arms(squat_(.54,-.26,40,.14,8,-22),arm=dict(fk=(84,86,0),el=10)),.55)),(.84,sh(arms(stand(.13,8),arm=dict(fk=(10,30,0),el=10)),.55))]
def bjump(u):
    if u<=.88: return flow(*BJ,(.999999,BJ[-1][1]))(min(u,.88)/.88*.86)
    s=ease_((u-.88)/.12); p=mix(BJ[-1][1],BJ[0][1],s); z=.55-1.10*s; p['pel']=(p['pel'][0],p['pel'][1],p['pel'][2]); return p
ex('broad-jump',lambda s:flow(*BJ[:-1],(1.2,BJ[0][1]))(s*.62),mode='rep',cam=(-66,7))
def sideh(u): k=np.cos(2*np.pi*u); x=.22*np.tanh(2.4*k)/np.tanh(2.4); a=np.exp(-((((u-.25)%.5+.25)%.5-.25)/.10)**2); p=dict(pel=(x*.92,.88+.12*a,-.08),rp=(16-6*a,0,0),sp=(2,0,0),hd=(-10,0,0)); p['legL']=dict(x=x+.075,z=0,y=.13*a,yaw=4,heel=12+18*a,k=(.1,.3,1)); p['legR']=dict(x=-(x-.075),z=0,y=.13*a,yaw=4,heel=12+18*a,k=(-.1,.3,1)); return up(p,arm=dict(fk=(26,60,0),el=84,curl=.5))
ex('side-hops',sideh,mode='loop',cam=(-12,7))
def pogo(u): a=np.sin(np.pi*u)**1.0; y=.13*np.sin(np.pi*min(1,max(0,(u-.16)/.68))) if .16<u<.84 else 0; p=dict(pel=(0,1.035+y-.035*(1-min(1,a*3)),.05),rp=(2,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.10,z=0,y=y,yaw=5,heel=26+14*min(1,a*2),k=(.05,.2,1))); return up(p,arm=dict(fk=(16,40,0),el=70,curl=.4))
ex('pogo-hops',pogo,mode='loop',cam=(-50,7))
def buttk(u):
    p=runf(u,L=.06,lift=.08,lean=4,by=.985,bob=.016,armA=30,el=96)
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        h=(u+ph)%1.; v=max(0,np.sin(2*np.pi*h))**1.1; p['leg'+sd]=dict(fk=(3+4*v,2,0),kn=4+116*v,an=-8-22*v)
    return p
def buttk2(u):
    """standing foot stays on the floor, the other heel comes up behind"""
    p=noarm(runf(u,L=.06,lift=.08,lean=4,by=.985,bob=.014,armA=30,el=96)); a=runf(u,L=.06,lift=.08,lean=4,by=.985,bob=.014,armA=30,el=96)
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        h=(u+ph)%1.; v=max(0,np.sin(2*np.pi*h))**1.15; p['leg'+sd]=dict(x=.09,z=-.02-.40*np.sin(np.pi*min(1,v*.62))*1.0,y=.62*v,heel=8+82*ease_(min(1,v*1.25)),yaw=3,k=(sx*.04,-.75*v+.1,1)); p['arm'+sd]=a['arm'+sd]
    return p
ex('butt-kicks',buttk2,mode='loop',cam=(-64,7))
def marchf(u):
    p=dict(pel=(0,1.008,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0)); 
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)): h=(u+ph)%1.; v=ease_(max(0,np.sin(2*np.pi*h))); p['leg'+sd]=dict(x=.10,z=.02+.22*v,y=.36*v,heel=8*v,yaw=4,k=(sx*.05,.9,1)); w=np.sin(2*np.pi*h+np.pi); p['arm'+sd]=dict(fk=(8+30*abs(w),80 if w>0 else -82,0),el=60+20*max(0,w),curl=.4)
    return p
ex('marching',marchf,mode='loop',cam=(-54,7))
def sjack(u):
    """step to one side, then the other, arms go up each time"""
    k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); v=L_+R_; return dict(pel=(.11*(L_-R_),1.0-.025*v,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.10+.36*L_,z=0,y=.05*np.sin(np.pi*L_),yaw=8,k=(.2,.2,1)),legR=dict(x=.10+.36*R_,z=0,y=.05*np.sin(np.pi*R_),yaw=8,k=(-.2,.2,1)),arm=dict(fk=(8+150*v,6,0),el=8,curl=.08))
ex('step-jack',sjack,mode='loop',cam=(-10,6))
def boxing(u):
    """guard, lead hand, guard, rear hand"""
    k=np.sin(2*np.pi*u); L_,R_=max(0,k)**1.6,max(0,-k)**1.6; yw=-26+ (18*L_) -(-46*R_)*1.0; p=dict(pel=(0,.955-.012*(L_+R_),.02+.05*R_),rp=(6,0,-24+34*R_-6*L_),sp=(4,0,-6+30*R_-14*L_),hd=(-4,0,24-52*R_+16*L_),legL=dict(x=.12,z=.24,yaw=-4,k=(.05,.3,1)),legR=dict(x=.16,z=-.26,yaw=36,heel=8+34*R_,k=(-.3,.2,1))); X=rig.pose(settle(p)); XX=X[1]
    for sd,sx,v,t in(('L',1,L_,(.02,1.47,.74)),('R',-1,R_,(-.02,1.47,.76))): S_=XX[IX['sh'+sd]]; g0=XX[IX['head']]+X[0][IX['sp5']]@np.array([sx*.085,-.115,.215]); g=g0+(np.array(t)-g0)*v; p['arm'+sd]=dict(g=tuple(g),lat=tuple(nrm(np.array([sx*.15,-1,-.1])*(1-v)+np.array([sx*1.,-.25,0])*v)),e=(sx*(.25+.4*v),-1+.5*v,-.1),we=0,curl=.95,thumb=.7)
    return p
ex('shadow-boxing',boxing,mode='loop',cam=(-40,7))
def rnord(s): a=-4-44*s; K_=np.array([0,.060,.02]); d=np.array([0,cos(rad(a)),sin(rad(a))]); p=dict(pel=tuple(K_+d*.462),rp=(a,0,0),sp=(0,0,0),hd=(-a*.35,0,0),leg=dict(fk=(0,2,0),kn=92-a,an=-52)); return up(p,**CRS)
ex('reverse-nordic-curl',rnord,cam=(-64,8))
def slws(s): p=squat_(.527+.002*s,-.12,0,.10,4,0,0); p.pop('leg'); p['legL']=dict(x=.10,z=.33,yaw=4,k=(.05,.5,1)); p['legR']=dict(fk=(88+.8*s,2,0),kn=6,an=0); return arms(p,arm=dict(fk=(12,0,0),el=8,curl=.1))|{k:v for k,v in p.items() if k[:3]=='leg'}
ex('single-leg-wall-sit',slws,(fixed(),WALLB),mode='hold',cam=(-58,8))
CHB=(fixed((0,0,.42),Ry(180)),G.chair()); HC=dict(arm=dict(g=(.13,.905,.20),lat=(1,0,-.1),e=(.6,-.7,-.4),we=0,curl=.8))
CHF=(fixed((0,0,.43)),G.chair()); 
def hx(s): return up(dict(pel=(.05,1.008,.012),rp=(4+10*s,0,0),sp=(0,0,0),hd=(-4,0,0),legL=dict(x=.075,z=0,yaw=5),legR=dict(fk=(13-29*s,2,0),kn=26-22*s,an=8-8*s)),arm=dict(g=(.15,.915,.21),lat=(1,0,-.1),e=(.6,-.7,-.4),we=0,curl=.8))
ex('standing-leg-kickback',hx,CHF,cam=(-64,7))
def hab(s): return up(dict(pel=(.05,1.008,.012),rp=(3,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.075,z=0,yaw=5),legR=dict(fk=(6-4*s,3+32*s,0),kn=14-11*s,an=6-6*s)),arm=dict(g=(.15,.915,.21),lat=(1,0,-.1),e=(.6,-.7,-.4),we=0,curl=.8))
ex('standing-side-leg-lift',hab,CHF,cam=(150,8))
ex('bodyweight-good-morning',rep(up(noarm(stand(.15,10)),**HEADH),up(noarm(hinge(.94,-.22,76,.15,10,hd=-18)),**HEADH)),cam=(-62,8))
WALLK=G.wall(-.285,.86,1.75)
def tib(s): p=dict(pel=(0,.985,-.12),rp=(-3,0,0),sp=(0,0,0),hd=(2,0,0),leg=dict(x=.12,z=.12,yaw=5,toe=30*s,k=(.05,.2,1))); return up(p,arm=dict(fk=(12,0,0),el=6,curl=.1))
ex('tibialis-raise',tib,(fixed(),WALLK),cam=(-60,7))
def bkc(s): A=rig.foot('L',.12,0,5,36*s,0,0)[0]; p=dict(pel=(0,A[1]+.800,A[2]-.10),rp=(14,0,0),sp=(0,0,0),hd=(-8,0,0),leg=dict(x=.12,z=0,yaw=5,heel=36*s,k=(.05,.2,1))); return up(p,**HIP_)
ex('bent-knee-calf-raise',bkc,cam=(-62,7))
ex('one-leg-stand',lambda s:up(dict(pel=(.06,1.008+.002*s,.012),rp=(0,0,0),sp=(0,.6*s,0),hd=(0,0,0),legL=dict(x=.075,z=0,yaw=5),legR=dict(fk=(52,4,0),kn=78,an=-10)),**HIP_),mode='hold',cam=(-40,7))
def h2t(u):
    p=walkf(u,L=.27,lean=0,by=.992,bob=.006,armA=0,el=8,x=.0,lift=.05); p=noarm(p)
    for sd in'LR': p['leg'+sd]=dict(p['leg'+sd],x=.012,yaw=0)
    return up(p,arm=dict(fk=(62,14,0),el=8,curl=.1))
ex('heel-to-toe-walk',h2t,mode='loop',cam=(-42,8))
# ---------------------------------------------------------------- floor: glutes and thighs
def inner(s):
    """lower leg lifts, upper leg rests in front"""
    return dict(legL=dict(fk=(2,-(2+17*s),0),kn=2,an=6),legR=dict(fk=(64,-6,0),kn=84,an=-10))
slie('side-lying-inner-thigh-raise',inner,cam=(16,16))
def phx(u): k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); p=prone(8,0,-6); p.pop('leg'); p['legL']=dict(fk=(3-25*L_,3,0),kn=3,an=-54+14*L_); p['legR']=dict(fk=(3-25*R_,3,0),kn=3,an=-54+14*R_); return up(p,arm=dict(g=(.10,.040,.62),lat=(1,0,0),fd=(-1,0,.1),e=(1,.55,.1),curl=.08))
ex('prone-hip-extension',phx,mode='loop',cam=(-62,10))
def egb(s): a=30*s; p=dict(rp=(-90-a,0,0),sp=(0,0,0),hd=(6+a,0,0),pel=(0,.1,0)); p=lay(p,(SH[0]+.012*s,SH[1])); return up(p,leg=dict(x=.12,z=.60,y=.455,yaw=4,toe=0,k=(.05,1,.1)),arm=palm(.33,SH[1]+.47,4,e=(.6,.2,-.4)))
ex('elevated-glute-bridge',egb,(fixed((0,0,.62),Ry(0)),G.chair()),cam=(-64,9))
ex('long-lever-bridge',lambda s:hbridge(.78,0,3+17*s,toe=26),cam=(-64,9)); ex('glute-bridge-hold',lambda s:BRG(.985+.015*s),mode='hold',cam=(-66,10))
def hipsw(u):
    """both knees fall to one side, then the other"""
    k=np.tanh(2.2*np.sin(2*np.pi*u))/np.tanh(2.2); p=dict(pel=(0,.125,0),rp=(-16,0,0),sp=(16,0,10*k),hd=(4,0,0)); 
    for sd,sx in(('L',1),('R',-1)): fx=np.array([sx*.24,.075,.42]); K_=np.array([sx*.26-k*.34 if 0 else sx*.24+k*.36, .52-.40*abs(k) if 1 else 0, .30-.06*abs(k)]); H_=np.array([sx*.11,.12,0]); yaw=0; p['leg'+sd]=dict(x=.27,z=.44,yaw=8-sx*k*40 if 0 else 8,roll=-sx*k*58 if 0 else 0,k=(k*1.6+sx*.12,1-.86*abs(k),.18))
    return up(p,arm=palm(.27,-.30,170,e=(.5,.1,-1)))
ex('hip-switch',hipsw,mode='loop',cam=(-20,18))
# ---------------------------------------------------------------- core
def situp(s): p=dict(pel=(0,.112+.008*s,0),rp=(-90+76*s,0,0),sp=(4+34*np.sin(np.pi*min(1,s*.85)),0,0),hd=(8,0,0),leg=dict(x=.13,z=.46,yaw=6,k=(.1,1,.25)),spw=(.14,.32,.55,.8,1.)); return up(p,**CRS)
ex('sit-up',situp,cam=(-64,9))
def curlup(s): p=sup(-90,13*s,3*s,spw=(.02,.06,.22,.60,1.)); p.pop('leg'); p['legL']=dict(x=.12,z=.46,yaw=4,k=(.08,1,.25)); p['legR']=dict(x=.09,z=.985,yaw=8,toe=70,k=(-.05,1,.1)); return up(p,arm=dict(g=(.075,.055,.075),lat=(.0,0,1) if 0 else (.2,0,1),fd=(-1,0,.15),e=(1,.05,-.3),curl=.05))
ex('curl-up',curlup,cam=(-62,10))
def vlc(s): return up(sup(-90+2*s,34*s,8+6*s,**CURLW,leg=dict(fk=(88,3,0),kn=8,an=-6)),**HEADH)
ex('vertical-leg-crunch',vlc,cam=(-64,9))
def sciss(u): k=np.sin(2*np.pi*u); p=sup(-90,16,16,**CURLW); p.pop('leg'); p['legL']=dict(fk=(44+30*k,2,0),kn=4,an=-34); p['legR']=dict(fk=(44-30*k,2,0),kn=4,an=-34); return ghold(p)
ex('scissor-kicks',sciss,mode='loop',cam=(-64,9))
def wiper(u):
    k=np.sin(2*np.pi*u); a=46*k; R=Rx(-90)@Ry(0); Rp=R@Ry(a*.62); p=dict(Rp=Rp,sp=(0,0,-a*.62),hd=(4,0,0),pel=(0,.115+.022*abs(k),0)); 
    Hc=np.array([0,.115,0]); d=np.array([np.sin(rad(-a*-1.)),np.cos(rad(a)),0]); 
    for sd,sx in(('L',1),('R',-1)): q=settle({**p,'leg':dict(fk=(88,0,0))}); 
    p['leg']=dict(fk=(88,0,0),kn=4,an=-10); p['legL']=dict(fk=(88,-24*k*-1*-1 if 0 else 0,0),kn=4,an=-10); p['legR']=dict(fk=(88,0,0),kn=4,an=-10); p.pop('leg'); return up(p,arm=dict(fk=(88,-3,0),el=5,curl=.05))
ex('windshield-wipers',wiper,mode='loop',cam=(-16,30))
def lkr(s): p=sup(-90-16*s,14*s,4,spw=(.4,.8,1,1,1),leg=dict(fk=(18+92*s,3,0),kn=20+96*s,an=-15)); return ghold(p)
ex('lying-knee-raise',lkr,cam=(-64,9))
def ttap(u): k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); p=sup(-90,2,4); p.pop('leg'); p['legL']=dict(fk=(90-46*L_,3,0),kn=90,an=-8); p['legR']=dict(fk=(90-46*R_,3,0),kn=90,an=-8); return ghold(p)
ex('tabletop-toe-taps',ttap,mode='loop',cam=(-62,10))
def hslide(u): k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); p=sup(-90,2,4); p.pop('leg'); 
def hslidef(u):
    k=np.sin(2*np.pi*u); p=sup(-90,2,4); p.pop('leg')
    for sd,sx,v in(('L',1,ease_(max(0,k))),('R',-1,ease_(max(0,-k)))): p['leg'+sd]=dict(x=.13,z=.44+.46*v,toe=14*np.sin(np.pi*v)+4*v,yaw=5,k=(sx*.08,1,.2))
    return ghold(p)
ex('heel-slides',hslidef,mode='loop',cam=(-62,10))
def ptilt(s): p=dict(pel=(0,.112+.012*s,0),rp=(-90-13*s,0,0),sp=(15*s-4*(1-s),0,0),hd=(4,0,0),spw=(.45,.85,1,1,1),leg=KBN); return ghold(lay(p,(SH[0],SH[1])))
ex('pelvic-tilt',ptilt,cam=(-64,9))
def slv(u):
    k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); v=L_+R_; p=dict(pel=(0,.112+.006*v,0),rp=(-90+22*v,0,0),sp=(4+36*v,0,10*(R_-L_)),hd=(6+4*v,0,0),**CURLW); p['legL']=dict(fk=(4+88*L_-14*v*0+22*v*(1-L_)*0,2,0),kn=3,an=-20); p['legR']=dict(fk=(4+88*R_,2,0),kn=3,an=-20); p['legL']['fk']=(4+92*L_-(18*v)*(1-L_)*-1*0+ (22*v)*(1 if R_>0 else 0),2,0); p['legR']['fk']=(4+92*R_+(22*v)*(1 if L_>0 else 0),2,0)
    for sd,w in(('L',R_),('R',L_)): p['arm'+sd]=dict(fk=(160-44*w,78,0),el=5,curl=.05)
    return p
ex('alternating-toe-touch',slv,mode='loop',cam=(-62,9))
ex('boat-hold',lambda s:up(dict(pel=(0,.074,0),rp=(-42-.8*s,0,0),sp=(6,0,0),hd=(2,0,0),leg=dict(fk=(86,2,0),kn=8,an=-24)),arm=dict(fk=(52,82,0),el=6,curl=.06)),mode='hold',cam=(-64,8))
def ske(u):
    """standing: opposite elbow and knee meet"""
    k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); v=L_+R_; p=dict(pel=(-.05*(L_-R_),1.004,.012),rp=(4*v,0,0),sp=(26*v,0,-30*(L_-R_)),hd=(6*v,0,0)); 
    for sd,sx,w in(('L',1,L_),('R',-1,R_)): p['leg'+sd]=dict(x=.10-.06*w,z=.02+.20*w,y=.52*w,heel=6*w,yaw=6,k=(sx*(.08-.25*w),.9,1))
    return up(p,**HEADH)
ex('standing-knee-to-elbow',ske,mode='loop',cam=(-24,7))
def xclimb(u):
    p=mclimb(u); k=(1+np.cos(2*np.pi*u))/2
    for sd,sx,v in(('L',1,k),('R',-1,1-k)): v=ease_(v); p['leg'+sd]=dict(p['leg'+sd],x=.09-.24*v,k=(sx*.12-sx*.9*v,-1,.5+.5*v))
    return p
ex('cross-body-mountain-climber',xclimb,mode='loop',cam=(-46,13))
def kplank(s=0): 
    p=body_line(9.5+.1*s,az=-.50,knees=70); z=shoulders(p)[2]; S_=shoulders(p); p['pel']=(0,p['pel'][1]+.345-S_[1],p['pel'][2]); return up(p,arm=dict(g=(.17,.038,z+.30),lat=(1,0,0),fd=(-.12,0,1),e=(.12,-1,-.35),curl=.06,thumb=.05))
_t=[t for t in np.linspace(0,30,301) if abs(shoulders(body_line(t,az=-.50,knees=70))[1]-.345)<.004][0]
def kplank2(s=0): p=body_line(_t+.12*s,az=-.50,knees=70); z=shoulders(p)[2]; return up(p,arm=dict(g=(.17,.038,z+.30),lat=(1,0,0),fd=(-.12,0,1),e=(.12,-1,-.35),curl=.06,thumb=.05))
ex('knee-plank',kplank2,mode='hold',cam=(-64,9))
def hplank(s=0,x=.225,wide=.075,**k): p=body_line(solve_th(.645)+.10*s,x=wide,**k); return up(p,arm=palm(x,_pz0,6,e=(.5,.2,-1)))
_pz0=shy(body_line(solve_th(.645)))[2]-.02; ex('high-plank',hplank,mode='hold',cam=(-64,9))
def updn(u):
    """down onto one forearm, then the other, and back up"""
    lo,hi=solve_th(.345,x=.16),solve_th(.645,x=.16); zf=shy(body_line(lo,x=.16))[2]; zh=shy(body_line(hi,x=.16))[2]-.02; E1=lambda a,b:ease_(min(1,max(0,(u-a)/(b-a)))); aL=E1(.06,.22)-E1(.56,.72); aR=E1(.24,.40)-E1(.74,.90); v=(aL+aR)/2; p=body_line(hi+(lo-hi)*v,x=.16); p['rp']=(p['rp'][0],0,0); p['pel']=(.035*(aR-aL),p['pel'][1],p['pel'][2])
    for sd,sx,a in(('L',1,aL),('R',-1,aR)):
        g0=np.array([sx*.225,.034,zh]); g1=np.array([sx*.17,.038,zf+.30]); g=g0+(g1-g0)*a+np.array([0,.055*np.sin(np.pi*a),0]); p['arm'+sd]=dict(g=tuple(g),lat=(sx*1.,0,0),fd=(-sx*.12*a+sx*.1*(1-a),0,1),e=(sx*(.5-.38*a),.2-1.2*a,-1+.65*a),curl=.06,thumb=.05)
    return p
ex('plank-to-push-up',updn,mode='loop',cam=(-58,10))
def pll(u): k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); p=fplank(0); l=p.pop('leg'); q=settle({**noarm(p),'leg':l}); RR,XX=rig.pose(q); 
def plank_leg(u):
    k=np.sin(2*np.pi*u); p=fplank(0,x=.10) if 0 else fplank(0); l=p.pop('leg'); 
    for sd,sx,v in(('L',1,ease_(max(0,k))),('R',-1,ease_(max(0,-k)))): p['leg'+sd]=dict(x=l['x'],z=l['z'],y=.20*v,yaw=2,heel=l['heel']+10*v,k=(sx*.05,-1,.1))
    return p
ex('plank-leg-lift',plank_leg,mode='loop',cam=(-62,9))
def plank_arm(u):
    k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); p=fplank(0); a=p.pop('arm'); p['leg']=dict(p['leg'],x=.15); S_=shoulders(p); p['pel']=(.03*(R_-L_),p['pel'][1],p['pel'][2])
    for sd,sx,v in(('L',1,L_),('R',-1,R_)): b=a if sx>0 else mirror(a); g0=np.array(b['g']); g1=np.array([sx*.20,S_[1]+.02,S_[2]+.56]); p['arm'+sd]=dict(g=tuple(g0+(g1-g0)*v),lat=tuple(nrm(mix(tuple(b['lat']),(sx*.2,-1,0),v))),fd=tuple(nrm(mix(tuple(b['fd']),(0,.05,1),v))),e=(sx*(.12+.3*v),-1+.6*v,-.35),curl=.06)
    return p
ex('plank-arm-reach',plank_arm,mode='loop',cam=(-58,10))
def plank_dip(u): k=np.sin(2*np.pi*u); p=fplank(0); p['rp']=(p['rp'][0],30*k,0); p['sp']=(p['sp'][0],0,-30*k*-1*-1 if 0 else 30*k*-1); p['pel']=(.02*k,p['pel'][1]-.045*abs(k),p['pel'][2]); return p
def pdipf(u):
    k=np.sin(2*np.pi*u); p=fplank(0); base=Rx(p['rp'][0]); Rp=base@Ry(26*k); p['Rp']=Rp; p['sp']=(0,0,-26*k); p['pel']=(.015*k,p['pel'][1]-.050*abs(k),p['pel'][2]); return p
ex('plank-hip-dips',pdipf,mode='loop',cam=(-46,12))
def spider(u,src=None):
    k=np.sin(2*np.pi*u); p=fplank(0) if src is None else src; l=p.pop('leg')
    for sd,sx,v in(('L',1,ease_(max(0,k))),('R',-1,ease_(max(0,-k)))):
        if v<=1e-6: p['leg'+sd]=dict(l,k=(sx*.05,-1,.1)); continue
        p['leg'+sd]=dict(x=l['x']+.30*v,z=l['z']+.40*v,y=.16*np.sin(np.pi*min(1,v*.5+.0))+.06*v,yaw=2+30*v,heel=l['heel']-14*v,k=(sx*(.05+1.6*v),-1+1.0*v,.1+.5*v))
    return p
ex('spiderman-plank',spider,mode='loop',cam=(-40,16))
def saw(s):
    p=fplank(0); g=p['arm']['g']; th=solve_th(.345); d=.10*(1-2*s); l=dict(p['leg']); h=l['heel']+16*(s-.5)*1.0; p['pel']=(0,p['pel'][1],p['pel'][2]); A0=rig.foot('L',.075,l['z'],2,l['heel'],0,0)[0]; A1=rig.foot('L',.075,l['z'],2,l['heel']-22*(s-.5)*-1,0,0)[0]; dz=(A1-A0); q=dict(p); q['leg']=dict(l,heel=l['heel']+22*(s-.5)); q['pel']=(0,p['pel'][1]+dz[1]*.4,p['pel'][2]+.085*(s-.5)*2); return q
ex('body-saw',saw,cam=(-64,9))
def revpl(s=0,th=20.,bent=False):
    d=np.array([0,sin(rad(th)),-cos(rad(th))]); A0=np.array([0,.085,.86]); p=dict(pel=tuple(A0+d*.905),rp=(-90+th,0,0),sp=(-2,0,0),hd=(-6,0,0),leg=dict(x=.09,z=.86,yaw=5,toe=24,k=(.05,1,.3))); S_=shoulders(p); return up(p,arm=palm(.22,S_[2]-.02,178,e=(.4,.1,-1)))
def rvth():
    a,b=5.,45.
    for _ in range(22):
        m=(a+b)/2
        if shoulders(noarm(revpl(0,m)))[1]<.60: a=m
        else: b=m
    return a
_rv=rvth(); ex('reverse-plank',lambda s:revpl(0,_rv+.15*s),mode='hold',cam=(-64,8))
def ttop(s):
    """sit, then lift the hips to a table"""
    A=dict(pel=(0,.135,-.08),rp=(-14,0,0),sp=(2,0,0),hd=(4,0,0)); B=dict(pel=(0,.52,-.02),rp=(-86,0,0),sp=(-4,0,0),hd=(-4,0,0)); p=mix(A,B,s); S0=np.array([0,.605,-.36]); q=dict(p); X=shoulders(q); t=ease_(s); p['pel']=tuple(np.array(p['pel'])+(np.array([0,.60,-.34])-X)*np.array([0,1,1])*t+(np.array([0,.60,-.26])-X)*np.array([0,1,1])*(1-t)); return up(p,leg=dict(x=.15,z=.42,yaw=6,k=(.1,1,.25)),arm=palm(.23,-.36,178,e=(.4,.1,-1)))
ex('tabletop-bridge',ttop,cam=(-62,9))
def skn(s):
    """on the forearm and the lower knee"""
    p=sidep(0); Sy=.325; Ly=.462+.475; Fy=.062; a=np.arcsin((Sy-Fy)/Ly)+rad(.15*s); u=np.array([cos(a),sin(a),0]); f_=np.array([0,0,1.]); x_=np.cross(u,f_); p=dict(Rp=np.stack([x_,u,f_],1),sp=(0,0,0),hd=(0,0,0),pel=(0,0,0),leg=dict(fk=(0,-3,0),kn=88,an=-30)); SL=rig.pose(settle(p))[1][IX['shL']]; p['pel']=tuple(np.array([0,Sy,0])-SL); X=rig.pose(settle(p))[1]; SL=X[IX['shL']]; p['armL']=dict(g=(SL[0]+.02,.038,.33),lat=(1,0,0),fd=(0,0,1),e=(.02,-1,.0),curl=.08); p['armR']=HIPR; return p
ex('knee-side-plank',skn,mode='hold',cam=(14,10))
def spl(s): p=BOOK['side-plank'].f(0); p.pop('leg',None); p['legL']=dict(fk=(0,-3,0),kn=2,an=-6); p['legR']=dict(fk=(0,-1+32*s,0),kn=2,an=0); return p
ex('side-plank-leg-lift',spl,cam=(8,8))
def sprot(s):
    """arm reaches up, then under the body"""
    v=ease_(s); p=BOOK['side-plank'].f(0); p.pop('armR'); R=p['Rp']; p['Rp']=R@Ry(0); p['sp']=(6*v,0,-0-52*v*-1*-1 if 0 else 50*v); q=settle(noarm(p)); RR,XX=rig.pose(q); S_=XX[IX['shR']]; a=S_+np.array([-.02,.60,.0]); b=np.array([.02,.17,-.26]); m=S_+np.array([-.10,.12,.50]); g=(1-v)**2*a+2*v*(1-v)*m+v*v*b; p['armR']=dict(g=tuple(g),lat=tuple(nrm(mix((-1,0,-.1),(-.9,0,.3),v))),fd=tuple(nrm(mix((0,1,0),(0,-.4,-1),v))),e=(-.4,-.3+.6*v,.7),curl=.08); return p
ex('side-plank-rotation',sprot,cam=(10,10))
# ---------------------------------------------------------------- back and shoulders
def swimr(u):
    k=np.sin(2*np.pi*u); a,b=(1+k)/2,(1-k)/2; p=prone(16,0,-8); p.pop('leg'); p['legL']=dict(fk=(-4-13*b,3,0),kn=3,an=-42); p['legR']=dict(fk=(-4-13*a,3,0),kn=3,an=-42); p['armL']=dict(fk=(154+20*a,84,0),el=5,curl=.05); p['armR']=dict(fk=(154+20*b,84,0),el=5,curl=.05)
    return p
ex('swimmers',swimr,mode='loop',cam=(-62,9))
def prw(s): p=prone(9+7*s,2,-8); S_=shoulders(p); return up(p,arm=dict(g=(.42+.02*s,.05+.17*s,S_[2]+.10-.06*s),lat=(.25,-.0,-1) if 0 else (.9,0,-.3),fd=(.35,0,1),e=(.6,.1,-1) if 0 else (.3,.55,-1),curl=.1,cl=(0,-10*s)))
ex('prone-w-raise',prw,cam=(-34,20))
def pri(s): p=prone(8+8*s,2,-8); return up(p,arm=dict(fk=(158+12*s,72,-60),el=4,curl=.05))
ex('prone-i-raise',pri,cam=(-40,18))
def wsl(s):
    p=dict(pel=(0,.985,-.115),rp=(-2,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.13,z=.10,yaw=8,k=(.1,.2,1))); return up(p,arm=dict(g=(.46-.17*s,1.66+.38*s,-.214),lat=(1,0,.0) if 0 else (1,0,0),fd=(-.05,1,0),e=(1,-.9,.05),curl=.1,cl=(4*s,-8)))
ex('wall-slide',wsl,(fixed(),G.wall(-.285,1.25,2.12)),cam=(-22,7))
SITC=dict(pel=(0,.560,-.03),rp=(0,0,0),sp=(3,0,0),hd=(0,0,0),leg=dict(x=.15,z=.42,yaw=8,k=(.15,.8,1))); CHR=(fixed((0,0,-.05)),G.chair())
def sbs(s): return up(SITC,arm=dict(fk=(14+4*s,34-70*s*1.0,0),el=88-4*s,curl=.3,cl=(-2*s,12-30*s)),sp=(5-7*s,0,0))
ex('shoulder-blade-squeeze',sbs,CHR,cam=(-46,8))
def srolls(u): t=2*np.pi*u; return up(noarm(stand(.13,10)),arm=dict(fk=(9,4,0),el=8,curl=.25,cl=(8+9*np.cos(t),12*np.sin(t))))
ex('shoulder-rolls',srolls,mode='loop',cam=(-46,7))
ex('downward-dog',lambda s:(lambda p:up(p,hd=(4,0,0)))(pikeb((0,.99-.004*s,-.16),0,az=-.74,hz=.52)),mode='hold',cam=(-66,8))
def dogd(s):
    H_=np.array([0,.86-.006*s,-.20]); hz=.66; hy=.034; S_=None
    d=nrm(np.array([0,-.60,1.0])); p=dict(pel=tuple(H_),rp=(deg(atan2(d[2],d[1])),0,0),sp=(0,0,0),hd=(10,0,0),leg=dict(x=.10,z=-.70,yaw=2,heel=16,k=(.05,.4,1))); X=shoulders(p); g=X+nrm(np.array([0,hy,0])-X*[0,1,0]+np.array([0,0,1.])*np.sqrt(max(.01,.60**2-(X[1]-hy)**2)))*.60; return up(p,arm=palm(.21,g[2],6,e=(.7,.3,-.5)))
ex('downward-dog',dogd,mode='hold',cam=(-66,8))
def cobra(s):
    """from the elbows up to long arms, hips stay down"""
    p=dict(pel=(0,.105,-.04),rp=(88-7*s,0,0),sp=(-(30+31*s),0,0),hd=(-14-2*s,0,0),leg=dict(fk=(1-7*s,3,0),kn=3,an=-54),spw=(.26,.50,.72,.88,1.)); return up(p,arm=palm(.215,.62-.0*s,4,e=(.25,-1,-.55)))
ex('cobra-stretch',cobra,cam=(-64,9))
# ---------------------------------------------------------------- push-ups
def pushc(u): return (1-np.cos(4*np.pi*u))/2
def spu(u):
    """knee to the elbow on every rep, sides change"""
    w=pushc(u); k=np.sin(2*np.pi*u); p=body_line(solve_th(.645)+(solve_th(.265)-solve_th(.645))*w); p=up(p,arm=palm(.255,_pz0,6,e=(.62,.25,-.8))); sg=1 if u<.5 else -1; l=p.pop('leg')
    for sd,sx,v in(('L',1,w if sg>0 else 0),('R',-1,w if sg<0 else 0)): p['leg'+sd]=dict(l,k=(sx*.05,-1,.1)) if v<1e-6 else dict(x=l['x']+.32*v,z=l['z']+.44*v,y=.10*np.sin(np.pi*v)+.06*v,yaw=2+34*v,heel=l['heel']-14*v,k=(sx*(.05+1.7*v),-1+1.05*v,.1+.5*v))
    return p
ex('spiderman-push-up',spu,mode='loop',cam=(-38,17))
def tpu(u):
    """push up, then turn to the side and reach for the ceiling"""
    h=(u*2)%1; sg=1 if u<.5 else -1; w=np.sin(np.pi*min(1,h/.46))**2 if h<.46 else 0; t=ease_(min(1,max(0,(h-.48)/.20)))-ease_(min(1,max(0,(h-.80)/.20))); th=solve_th(.645,x=.16)+(solve_th(.265,x=.16)-solve_th(.645,x=.16))*w; p=body_line(th,x=.16); 
    base=Rx(p['rp'][0]); p['Rp']=base@Ry(78*sg*t); p['hd']=(-14+8*t,0,0); p['pel']=(sg*-.02*t,p['pel'][1]+.02*t,p['pel'][2]); q=settle(noarm(p)); RR,XX=rig.pose(q)
    for sd,sx in(('L',1),('R',-1)):
        fl=palm(.255-.10*t,_pz0,6,e=(.62,.25,-.8)); fl=fl if sx>0 else mirror(fl); 
        if sx==sg: S_=XX[IX['sh'+sd]]; g0=np.array(fl['g']); g1=S_+np.array([sg*.05,.60,0]); m=S_+np.array([sg*.50,.10,.05]); g=(1-t)**2*g0+2*t*(1-t)*m+t*t*g1; p['arm'+sd]=dict(g=tuple(g),lat=tuple(nrm(mix(tuple(fl['lat']),(0,0,-1),t))),fd=tuple(nrm(mix(tuple(fl['fd']),(0,1,.1),t))),e=(sx*(.62-.2*t),.25-.6*t,-.8),curl=.06)
        else: p['arm'+sd]=dict(fl,e=(sx*.62,.25-.1*t,-.8))
    l=p.pop('leg'); 
    for sd,sx in(('L',1),('R',-1)): p['leg'+sd]=dict(l,yaw=2+ (0)*t,k=(sx*.05,-1+.0*t,.1))
    return p
ex('t-push-up',tpu,mode='loop',cam=(-44,13))
def stag(s): p=body_line(solve_th(.625)+(solve_th(.25)-solve_th(.625))*s); return up(p,armL=palm(.26,_pz0+.13,6,e=(.62,.25,-.8)),armR=mirror(palm(.26,_pz0-.09,6,e=(.55,.3,-1))))
ex('staggered-push-up',stag,cam=(-54,11))
def slpu(s): p=body_line(solve_th(.645)+(solve_th(.245)-solve_th(.645))*s); l=p.pop('leg'); p['legL']=dict(l,k=(.05,-1,.1)); p['legR']=dict(x=l['x'],z=l['z'],y=.20,yaw=2,heel=l['heel']+8,k=(-.05,-1,.1)); return up(p,arm=palm(.255,_pz0,6,e=(.62,.25,-.8)))
ex('single-leg-push-up',slpu,cam=(-60,10))
def dolph(s):
    """forearms down, hips high; the head moves over the hands and back"""
    S_=np.array([0,.345-.03*s,.02+.20*s]); H_=np.array([0,.80-.10*s,-.28+.12*s]); d=nrm(S_-H_); H_=S_-d*.475; p=dict(pel=tuple(H_),rp=(deg(atan2(d[2],d[1])),0,0),sp=(0,0,0),hd=(-4,0,0),leg=dict(x=.10,z=-.92,yaw=2,heel=34,k=(.05,.4,1))); return up(p,arm=dict(g=(.16,.038,.36),lat=(1,0,0),fd=(-.12,0,1),e=(.14,-1,-.25),curl=.06,thumb=.05))
ex('dolphin-push-up',dolph,cam=(-64,8))
def fdip(s): 
    p=dict(pel=(0,.26-.10*s,-.02-.06*s),rp=(-46+4*s,0,0),sp=(4,0,0),hd=(20,0,0)); X=shoulders(p); y=.60-.150*s; p['pel']=(0,p['pel'][1]+y-X[1],p['pel'][2]); X=shoulders(p); p['pel']=(0,p['pel'][1],p['pel'][2]-.36-X[2]-.05*s); return up(p,leg=dict(x=.15,z=.40,yaw=6,k=(.12,1,.3)),arm=palm(.23,-.36,4,e=(.3,.3,-1)))
ex('floor-dip',fdip,cam=(-62,9))
# ---------------------------------------------------------------- stretches
def fig4(s):
    p=sup(-90,2,4); p.pop('leg'); p['legR']=dict(fk=(58+34*s,-2,0),kn=92-4*s,an=-10); q=settle(p); X=rig.pose(q)[1]; K_=X[IX['caR']]; H_=X[IX['thR']]; M=K_+(H_-K_)*.14; A_g=M+np.array([.055,.085,.02]); R=Rx(-60)@Ry(80); p['legL']=dict(f=(tuple(A_g+np.array([-.03,.0,.0])),Rx(-90+50)@Ry(66)@Rz(0),Rx(-90+50)@Ry(66)),k=(1.4,.35,.35)); T_=H_+(K_-H_)*.62; return up(p,arm=dict(g=(.04,T_[1]-.075,T_[2]+.02),lat=(0,.6,-.6),fd=(-1,0,.1),e=(.8,-.5,-.1),curl=.35))
ex('figure-four-stretch',fig4,cam=(-28,16))
def k2c(s):
    p=sup(-90,2,4); p.pop('leg'); p['legR']=dict(fk=(2,3,0),kn=3,an=-15); p['legL']=dict(fk=(70+56*s,1,0),kn=100+24*s,an=-12); q=settle(p); X=rig.pose(q)[1]; K_,F=X[IX['caL']],X[IX['ftL']]; M=K_+(F-K_)*.16; d=nrm(F-K_); n=nrm(np.cross((1,0,0),d)); n=n if n[2]<0 else n; f_=nrm(np.cross(d,(1,0,0))); front=f_ if f_[2]>0 or f_[1]<0 else -f_; g=M+front*.075; return up(p,arm=dict(g=(.045+.10,g[1],g[2]),lat=tuple(d*1.),fd=(-1,0,0),e=(.8,-.6,-.2),curl=.5),armR=dict(g=(.045+.02,g[1],g[2]),lat=tuple(d*1.),fd=(1,0,0),e=(-.8,-.6,-.2),curl=.5))
ex('knee-to-chest-stretch',k2c,cam=(-60,10))
def kroll(u):
    k=np.tanh(1.6*np.sin(2*np.pi*u))/np.tanh(1.6); a=44*k; R=Rx(-90)@Ry(a); p=dict(Rp=R,sp=(0,0,-a),hd=(4,0,-16*k),pel=(0,.115+.030*abs(k),0),leg=dict(fk=(62,0,0),kn=92,an=-15)); return up(p,arm=dict(fk=(88,-3,0),el=5,curl=.05))
ex('lying-knee-rolls',kroll,mode='loop',cam=(-18,30))
def threadn(s):
    """on hands and knees: open the arm to the ceiling, then slide it under"""
    v=ease_(s); p=quadp(); a=p.pop('arm'); w=ease_(max(0,(s-.35)/.65)); p['rp']=(84+20*w,0,0); p['sp']=(2+16*w,-6*w,46-92*v); p['hd']=(p['hd'][0]*(1-w)+6*w,0,-10*w) if 'hd' in p else (0,0,-10*w); q=settle(noarm(p)); RR,XX=rig.pose(q); SL=XX[IX['shL']]; g0=SL+np.array([.03,.60,0]); g1=np.array([-.50,.055,QZ+.10]); m=np.array([.50,.36,QZ+.06]); g=(1-v)**2*g0+2*v*(1-v)*m+v*v*g1
    p['armL']=dict(g=tuple(g),lat=tuple(nrm(mix((0,0,-1),(0,.35,-1),v))),fd=tuple(nrm(mix((0,1,.05),(-1,0,.15),v))),e=(.5*(1-v)+.1,-.2+.1*v,-.6),curl=.06); p['armR']=dict(mirror(a),e=(-.8,.3,-.6)); return p
ex('thread-the-needle',threadn,cam=(-38,14))
def openb(s):
    """lying on the side, the top arm opens like a page"""
    v=ease_(s); u=np.array([1.,0,0]); f_=np.array([0,0,1.]); x_=np.cross(u,f_); R=np.stack([x_,u,f_],1); p=dict(Rp=R,sp=(0,-14*(1-v),-64*v),hd=(0,16-10*v,-34*v),pel=(0,.170,0),leg=dict(fk=(78,0,0),kn=88,an=-12)); q=settle(p); RR,XX=rig.pose(q); S_=XX[IX['shR']]; t=rad(172*v); g=S_+np.array([.02,np.sin(t)*.66,np.cos(t)*.66]); g[1]=max(g[1],.07); SL=XX[IX['shL']]; p['armL']=dict(g=(SL[0]+.0,.075,.60),lat=(-1,0,0) if 0 else (1,0,0) if 0 else (-1,0,0),fd=(0,0,1),e=(.2,-.5,-.2),curl=.06); p['armR']=dict(g=tuple(g),lat=(-1,0,0),fd=(0,np.sin(t),np.cos(t)),e=(-.5,-.3,-.3),curl=.06); return p
ex('open-book-stretch',openb,cam=(6,50))
def otri(s):
    q=noarm(stand(.13,10)); X=rig.pose(settle(q))[1]; h=X[IX['head']]; return up(q,armL=dict(g=(.055-.02*s,1.50-.05*s,-.135),lat=(-1,0,0) if 0 else (.9,0,.2) if 0 else (-1,0,0),fd=(-.1,-1,0),e=(.55-.15*s,1,.1),curl=.1),armR=dict(g=(.225-.085*s,1.80+.01*s,-.055),lat=(0,.2,-1) if 0 else (-.1,-.2,-1) if 0 else (0,-.6,-.6),fd=(1,.1,0),e=(-1,.4,-.1),curl=.5))
ex('overhead-triceps-stretch',otri,cam=(158,8))
def necks(s):
    """the hand rests over the head and guides it to the side"""
    q=noarm(SITC); q['hd']=(0,-(6+30*s),0); q['sp']=(3,-2*s,0); return up(q,armR=dict(wb=('head',(-.040,.158,.015),(0,.05,1),(-.85,-.60,.05)),e=(1,.35,.15),curl=.28,thumb=.1),armL=dict(fk=(10,10,0),el=8,curl=.2))
ex('neck-side-stretch',necks,CHR,cam=(-16,8))
def chint(s): q=dict(SITC); q['hd']=(9*s,0,0); q['sp']=(3-5*s,0,0); q['nk']=s; return up(q,arm=dict(g=(.17,.665,.24),lat=(1,0,0),fd=(0,-.1,1),e=(.5,-.6,-.7),curl=.12))
ex('chin-tuck',chint,CHR,cam=(-74,8))
def sidest(u): k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); p=dict(pel=(.03*(L_-R_)*-1,1.008,.012),rp=(0,0,0),sp=(0,30*(R_-L_),0),hd=(0,8*(R_-L_),0),leg=dict(x=.16,z=0,yaw=8)); a=lambda v:dict(fk=(10+158*v,6,0),el=8+16*v,curl=.12); p['armL']=a(R_*0+ (1 if 0 else 0)+L_*0+ (R_ if 0 else L_*0)) if 0 else dict(fk=(10+158*R_*0+158*(1 if 0 else 0)*0+158*L_*0,6,0),el=10,curl=.12); return p
def sidest2(u):
    k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); p=dict(pel=(-.03*(L_-R_),1.008,.012),rp=(0,0,0),sp=(0,30*(L_-R_),0),hd=(0,8*(L_-R_),0),leg=dict(x=.16,z=0,yaw=8)); p['armR']=dict(fk=(10+160*L_,6,0),el=8+14*L_,curl=.12); p['armL']=dict(fk=(10+160*R_,6,0),el=8+14*R_,curl=.12); return p
ex('standing-side-stretch',sidest2,mode='loop',cam=(-10,7))
def dsh(s): p=squat_(.325+.004*s,-.115,26,.22,30,-18,4); p.pop('arm'); return up(p,leg=dict(k=(.75,.5,1)),arm=dict(g=(.028,.72,.24),lat=(0,-.35,1) if 0 else (0,-1,.0) if 0 else (.1,-.5,.85) if 0 else (0,0,-1) if 0 else (0,-.2,-1),fd=(0,1,-.2),e=(1,-.45,.2),curl=.04))
ex('deep-squat-hold',dsh,mode='hold',cam=(-30,8))
def wflex(s): q=noarm(stand(.13,10)); S_=shoulders(q); g=np.array([.12,S_[1]-.03,S_[2]+.55]); a=rad(20+62*s); return up(q,armL=dict(g=(.13,S_[1]-.02+.03*s,S_[2]+.54),lat=(1,0,0),fd=(0,np.sin(a),np.cos(a)),e=(.5,-1,-.2),curl=.05),armR=dict(g=(.115,S_[1]+.055,S_[2]+.575-.02*s),lat=(0,-1,.1) if 0 else (.1,.9,.3) if 0 else (-.2,-1,.1),fd=(1,.15,-.1),e=(-.8,-.8,.2),curl=.5))
ex('wrist-flexor-stretch',wflex,cam=(-46,8))
print(len(BOOK))
