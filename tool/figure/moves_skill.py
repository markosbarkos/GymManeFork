from moves_core import *
# ---------------------------------------------------------------- levers: straight arms, body held flat under the bar
LEG_={'full':dict(fk=(0,1,0),kn=2,an=-38),'straddle':dict(fk=(4,38,0),kn=2,an=-38),'tuck':dict(fk=(118,3,0),kn=128,an=-20),'adv':dict(fk=(92,4,0),kn=112,an=-20),'one':None}
def flev(slug,kind,a=0,round_=0,cam=(-66,5)):
    """front lever: face up under the bar"""
    def f(s):
        p=dict(rp=(-90+a+.5*s-round_*.0,0,0),sp=(round_,0,0),hd=(6,0,0),pel=(0,1,0)); 
        if kind=='one': p['legL']=dict(LEG_['full']); p['legR']=dict(LEG_['adv'])
        else: p['leg']=dict(LEG_[kind])
        S_=shoulders(p); p=lay(p,(0,0)); 
        def at_(d): q=dict(p); S1=shoulders(q); q['pel']=(0,q['pel'][1]+BY-d-S1[1],q['pel'][2]-S1[2]-.36); return up(q,arm=dict(g=(.27,BY,0),lat=(1,0,0),e=(.5,.3,-.6),we=0,curl=.95,cl=(-6,0)))
        d=fulldrop(('fl',kind,a),at_); return at_(d)
    return ex(slug,f,HB_,mode='hold',cam=cam)
flev('full-front-lever','full'); flev('straddle-front-lever','straddle',cam=(-66,30)); flev('one-leg-front-lever','one'); flev('tuck-front-lever','tuck',2,26); flev('adv-tuck-front-lever','adv',2,4)
def blev(slug,kind,round_=0,cam=(-66,5)):
    """back lever: face down under the bar, arms behind"""
    def f(s):
        p=dict(rp=(90-.5*s,0,0),sp=(round_,0,0),hd=(-14,0,0),pel=(0,1,0),leg=dict(LEG_[kind])); p=lay(p,(0,0))
        def at_(d): q=dict(p); S1=shoulders(q); q['pel']=(0,q['pel'][1]+BY-d-S1[1],q['pel'][2]-S1[2]+.24); return up(q,arm=dict(g=(.25,BY,0),lat=(-1,0,0),e=(.4,.4,.5),we=0,curl=.95,cl=(-4,-10)))
        d=fulldrop(('bl',kind),at_); return at_(d)
    return ex(slug,f,HB_,mode='hold',cam=cam)
blev('full-back-lever','full'); blev('straddle-back-lever','straddle',cam=(-66,30)); blev('tuck-back-lever','tuck',22); blev('adv-tuck-back-lever','adv',4)
def planche(slug,kind,round_=0,lean=.27,cam=(-66,7),mode='hold',a=0):
    def f(s):
        p=dict(rp=(90+a-.5*s,0,0),sp=(round_,0,0),hd=(-14,0,0),pel=(0,1,0),leg=dict(LEG_[kind])); p=lay(p,(.555+.003*s,lean)); return up(p,arm=palm(.24,0.,60,0,e=(.2,.1,-1)))
    return ex(slug,f,mode=mode,cam=cam)
planche('full-planche','full',4,.34); planche('straddle-planche','straddle',4,.30,(-62,32)); planche('tuck-planche','tuck',26,.18); planche('adv-tuck-planche','adv',6,.25)
ex('planche-lean',lambda s:(lambda p:up(p,arm=palm(.235,shy(body_line(solve_th(.585)))[2]-.27-.012*s,60,0,e=(.25,.1,-1))))(body_line(solve_th(.585),sag=-6)),mode='hold',cam=(-64,8))
def frogs(s): 
    p=dict(rp=(112+1.*s,0,0),sp=(26,0,0),hd=(-34,0,0),pel=(0,1,0),leg=dict(fk=(118,46,0),kn=128,an=-30)); p=lay(p,(.44,.155)); return up(p,arm=palm(.20,0.,14,0,e=(1,.25,-.75)))
ex('frog-stand',frogs,mode='hold',cam=(-52,10))
def flagp(slug,kind):
    """human flag: body straight out from an upright pole; chest to the camera"""
    def f(s):
        a=0+.5*s; u=np.array([-1.,0,0]); u=np.array([-cos(rad(a)),-sin(rad(a)),0]); f_=np.array([0,0,1.]); x_=np.cross(u,f_); R=np.stack([x_,u,f_],1); p=dict(Rp=R,sp=(0,0,0),hd=(0,0,0),pel=(0,1.15,.0),leg=dict(fk=(0,0,0),kn=2,an=-36) if kind=='full' else dict(fk=(104,3,0),kn=118,an=-20)); q=settle(p); X=rig.pose(q)[1]; SL,SR=X[IX['shL']],X[IX['shR']]; top,bot=('L','R') if SL[1]>SR[1] else ('R','L'); c=(SL+SR)/2; px=c[0]-.50; 
        def sx_(q): return 1 if q=='L' else -1
        p['arm'+top]=dict(g=(px,c[1]+.42,0),lat=(0,1,0) if 0 else (0,-1,0),e=(-.1,.2,-1),we=0,curl=.95); p['arm'+bot]=dict(g=(px,c[1]-.42,0),lat=(0,-1,0),e=(.1,-.2,-1),we=0,curl=.95); p['px']=px; return p
    e=ex(slug,f,mode='hold',cam=(14,6)); e.gear.append(((lambda c:(np.eye(3),np.array([c.p['px'],0,0]))),rod((0,0,0),(0,2.05,0),.024,G.STEEL,9,.08).done())); return e
flagp('human-flag-hold','full'); flagp('tuck-human-flag','tuck')
def skin(s):
    """from a hang the hips go up and over until the body hangs behind the bar"""
    a=-4-316*s; tk=ease_(min(1,s/.22))*(1-ease_(min(1,max(0,(s-.60)/.34)))); b=rad(-30*np.sin(np.pi*min(1,s/.50)) if s<.5 else 34*ease_((s-.5)/.5)); p=dict(rp=(a,0,0),sp=(2+24*tk,0,0),hd=(8*tk-10*max(0,s-.6),0,0),pel=(0,1,0),leg=dict(fk=(2+114*tk-8*max(0,s-.6),3,0),kn=8+114*tk,an=-25)); S1=shoulders(p)
    def at_(d): q=dict(p); q['pel']=(0,1+BY-d*cos(b)-S1[1],-S1[2]+d*sin(b)); return up(q,arm=dict(g=(.26,BY,0),lat=(1,0,0),e=(1,0,-.12+.24*s),we=0,curl=.95,cl=(-4,0)))
    return at_(fulldrop(('skin',round(s,3)),at_))
ex('skin-the-cat',skin,HB_,cam=(-60,6))
def wwalk(s):
    """from a push-up with the feet on the wall to a handstand against it"""
    v=s; F_=np.array([0,.30+1.62*v**.9*1.0,-1.06]); hz=-1.06+1.30-.98*ease_(v)*1.0; S_=np.array([0,.60,hz+.02]); d=F_-S_; L_=np.linalg.norm(d); u=-d/L_; want=1.385; F_=S_-u*want; F_[2]=-1.06+.0; 
    dz=S_[2]-(-1.0); dy=np.sqrt(max(1e-4,want**2-dz**2)); F_=np.array([0,S_[1]+dy,-1.0]); 
    if dz>=want: F_=np.array([0,S_[1]+.05,S_[2]-want])
    u=nrm(S_-F_); t=deg(atan2(u[2],u[1])); p=dict(rp=(t,0,0),sp=(-4,0,0),hd=(-18,0,0),pel=(0,1,0),leg=dict(fk=(-2,1,0),kn=2,an=-8)); p=lay(p,(S_[1],S_[2])); return p
def wwf(u):
    s=(1-np.cos(2*np.pi*u))/2; hz=.30-1.05*s; return s
def ww(s):
    hz=.36-1.16*ease_(s); S_=np.array([0,.605,hz+.015]); wall_=-.98; dz=min(1.38,S_[2]-wall_); dy=np.sqrt(max(1e-4,1.385**2-dz**2)); u=nrm(np.array([0,-dy,dz])); t=deg(atan2(u[2],u[1])); p=dict(rp=(t,0,0),sp=(-3,0,0),hd=(-20,0,0),pel=(0,1,0),leg=dict(fk=(-2,1,0),kn=2,an=14)); p=lay(p,(S_[1],S_[2])); return p
def wwalkf(s):
    p=ww(s); hz=.36-1.16*ease_(s); n=5; 
    # hands step in turn
    for sd,sx,o in(('L',1,0.),('R',-1,.5)):
        k=ease_(s)*n+o; i=np.floor(k); fr=k-i; mv=ease_(min(1,max(0,(fr-.35)/.65))); z=.36-1.16*((i+mv-o)/n); y=.07*np.sin(np.pi*min(1,max(0,(fr-.35)/.65))); z=min(.36,max(-.80,z)); b=palm(.235,z,6,y if 0<s<1 else 0,e=(.6,.1,-.9)); p['arm'+sd]=b if sx>0 else mirror(b)
    return p
ex('wall-walk',wwalkf,(fixed(),G.wall(-1.172,.86,2.05)),cam=(-64,7))
# ---------------------------------------------------------------- on the side
def sidelie(s,kind):
    """lying on the right side, chest to the camera, head toward -x ... top leg moves"""
    u=np.array([-1.,0,0]); f_=np.array([0,0,1.]); x_=np.cross(u,f_); R=np.stack([x_,u,f_],1); p=dict(Rp=R,sp=(0,-3,0),hd=(0,-8,0),pel=(0,.175,0)); return p
def slie(slug,fn,cam=(12,12),links=(),mode='rep',fr=0):
    def f(s):
        u=np.array([1.,0,0]); f_=np.array([0,0,1.]); x_=np.cross(u,f_); R=np.stack([x_,u,f_],1)     # left side down (x_ points down), head to +x
        p=dict(Rp=R,sp=(0,-13,0),hd=(0,16,0),pel=(0,.170,0)); p.update(fn(s)); p['armL']=dict(fk=(150,40,0),el=100,curl=.2) if 0 else dict(g=(.60,.052,.10),lat=(-.2,-.0,-1),fd=(.6,0,.6),e=(1,-.3,.4),curl=.15); p['armR']=dict(g=(.22,.034,.34),lat=(-1,0,-.1) if 0 else (-.2,0,1) if 0 else (-1,0,.0),fd=(.2,0,1) if 0 else (0,0,1),e=(.2,.6,.5) if 0 else (-.3,.8,.6),curl=.08); return p
    return ex(slug,f,cam=cam,links=links,mode=mode)
def legs_(top,bot): return dict(legR=top,legL=bot)
slie('side-lying-leg-raise',lambda s:legs_(dict(fk=(2,4+42*s,0),kn=2,an=6),dict(fk=(10,-1,0),kn=16,an=-8))); slie('side-lying-hip-abduction',lambda s:legs_(dict(fk=(-3,3+34*s,-6),kn=3,an=10),dict(fk=(34,-1,0),kn=62,an=-8)))
def clam(s): return legs_(dict(fk=(46,4+44*s,34*s),kn=88,an=-10),dict(fk=(46,-2,0),kn=88,an=-10))
def clamf(s):
    """feet stay together, the top knee opens"""
    fl=rad(46); return None
def clamx(s):
    t=rad(46); a=rad(4+46*s); base=np.array([0,-1.,0]); return None
def clamp(slug,links=()):
    def fn(s):
        # thigh turns about the line from the hip to the foot
        f=46; kn=88; d0=rx(-f)@np.array([0,-1.,0]); n0=np.array([1.,0,0]); K0=d0*rig.leg['R']['l1']; sh=rot(n0,rad(kn))@d0 if 0 else (rx(-f+kn)@np.array([0,-1.,0])); A0=K0+sh*rig.leg['R']['l2']; ax=nrm(A0); Q=rot(ax,rad(-46*s)); return dict(Q=Q)
    def f(s): return clam_solve(s)
    return None
def clam_f(s):
    f=46; kn=88; dn=np.array([0,-1.,0]); d0=rx(-f)@dn; sh0=rx(-f+kn)@dn; K0=d0*rig.leg['R']['l1']; A0=K0+sh0*rig.leg['R']['l2']; ax=nrm(A0); u=np.array([1.,0,0]); f_=np.array([0,0,1.]); x_=np.cross(u,f_); R=np.stack([x_,u,f_],1); Hp=np.array([0,.170,0])+R@(rig.leg['R']['H']-rig.r('pelvis')); 
    Q0=rot(ax,rad(-50*s)); 
    if (R@(Q0@K0))[1]<(R@K0)[1]: Q0=rot(ax,rad(50*s))
    Kw=Hp+R@(Q0@K0); Aw=Hp+R@(A0+np.array([-.02,0,0])); RF=R@Q0@rx(-f+kn); return dict(legR=dict(f=(tuple(Aw),RF,RF),k=tuple((Kw-Hp)*1.0-(Aw-Hp)*((Kw-Hp)@(Aw-Hp))/((Aw-Hp)@(Aw-Hp)))),legL=dict(fk=(46,-2,0),kn=88,an=-10))
slie('clamshell',clam_f,cam=(30,30)); slie('banded-clamshell',clam_f,links=LB,cam=(30,30))
def cband(slug,f,**k): return ex(slug,f,links=LB,**k)
def lwalk(u):
    """side steps with a band; the camera moves along"""
    w0,w1=.13,.27; k=(1-np.cos(2*np.pi*u))/2; a=u; 
    # first half: the lead foot steps out; second half: the other foot follows
    lead=ease_(min(1,u/.42)); foll=ease_(min(1,max(0,(u-.5)/.42))); D=.30; xl=.13+D*lead; xr=-.13+D*foll; c=(xl+xr)/2; p=squat_(.86,-.12,18,.13,10,-10,2); p.pop('leg'); p['pel']=(0,.86,-.12); yl=.05*np.sin(np.pi*min(1,u/.42)); yr=.05*np.sin(np.pi*min(1,max(0,(u-.5)/.42))); p['legL']=dict(x=xl-c,z=0,yaw=8,y=yl,k=(.25,.3,1)); p['legR']=dict(x=-(xr-c),z=0,yaw=8,y=yr,k=(-.25,.3,1)); return up(p,**HIP_)
cband('banded-lateral-walk',lwalk,mode='loop',cam=(-16,8))
def mwalk(u):
    """wide steps forward with a band"""
    p=squat_(.88,-.10,16,.22,8,-10,2); p.pop('leg'); st_=.34
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        h=(u+ph)%1; z=st_*(.5-h/.6) if h<.6 else st_*(-.5+ease_((h-.6)/.4)); y=0 if h<.6 else .06*np.sin(np.pi*(h-.6)/.4); p['leg'+sd]=dict(x=.22,z=z,yaw=8,y=y,k=(sx*.25,.3,1))
    p['pel']=(.03*np.sin(2*np.pi*(u+.05)),.88+.012*np.cos(4*np.pi*u),-.10); return up(p,**HIP_)
cband('banded-monster-walk',mwalk,mode='loop',cam=(-34,8))
SITX=dict(pel=(0,.555,-.10),rp=(4,0,0),sp=(4,0,0),hd=(0,0,0))
def bsa(s): a=5+27*s; p=up(SITX,leg=dict(x=.15+.10*s,z=.34,yaw=6+16*s,k=(.10+.75*s,.75,.55))); return up(p,**{'arm':dict(g=(.25,.482,-.17),lat=(.25,0,-1),fd=(1,0,.25),e=(.4,0,-1),curl=.1)})
ex('banded-seated-hip-abduction',bsa,BNK,links=LB,cam=(-24,10))
def bsta(s): P=dict(pel=(.05,1.012,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.075,z=0,yaw=5),legR=dict(fk=(0,3+32*s,0),kn=4,an=0)); return up(P,**HIP_)
def ankband(): return [(.0080,96,lambda c:(lambda a,b:[a+np.array([.052,0,0]),a+np.array([0,0,.060]),b+np.array([0,0,.060]),b+np.array([-.052,0,0])])(c.bone('ftL')*.74+c.bone('caL')*.26,c.bone('ftR')*.74+c.bone('caR')*.26))]
ex('banded-standing-hip-abduction',bsta,links=ankband(),cam=(-14,7))
# ---------------------------------------------------------------- hamstrings
def nordarm(p,s):
    S_=shoulders(p); w=ease_(min(1,max(0,(s-.35)/.65))); f=nrm(np.array([0,.85-.85*w,.5+.5*w])); g=np.array([.20+.05*w,(S_[1]-.17)*(1-w)+.036*w,S_[2]+.30*(1-w)+.05*w]); return up(p,arm=dict(g=tuple(g),lat=(1,0,0),fd=tuple(f),e=(.6,-.75+.6*w,-.35),curl=.08,thumb=.08))
def nordic(s):
    """knees and ankles held, body falls forward in one line"""
    a=4+72*s; K_=np.array([0,.060,-.42]); d=np.array([0,cos(rad(a)),sin(rad(a))]); p=dict(pel=tuple(K_+d*.462),rp=(a+2,0,0),sp=(0,0,0),hd=(-6-6*s,0,0),leg=dict(fk=(2,2,0),kn=92-a,an=-52)); return nordarm(p,s) if 1 else up(p,arm=dict(fk=(24+44*s,70,0),el=92-22*s,curl=.12,lat=(1,.0,0) if 0 else None) if 0 else dict(fk=(24+44*s,70,0),el=92-22*s,curl=.12))
ANKR=many(rod((-.30,.172,-.84),(.30,.172,-.84),.036,G.PAD,12,.06),*[rod((s*.30,.02,-.84),(s*.30,.172,-.84),.02,G.FRAME,8,.08) for s in(-1,1)],*[box((min(s*.24,s*.36),0,-1.00),(max(s*.24,s*.36),.03,-.68),G.FRAME,.12) for s in(-1,1)])
ex('nordic-hamstring-curl',nordic,(fixed(),ANKR),cam=(-64,8))
def heelp(s,F_z,F_y,ay=0,toe=30):
    """shoulders on the floor, heels at F, hips up as far as the legs let them"""
    return None
def hbridge(Fz,Fy,lift,toe=28):
    p=dict(rp=(-90-lift,0,0),sp=(0,0,0),hd=(6+lift,0,0),pel=(0,.1,0)); p=lay(p,(SH[0]+.012*min(1,lift/20),SH[1])); return ghold(p,None) if 0 else up(p,leg=dict(x=.11,z=Fz,y=Fy,yaw=4,toe=toe,k=(.05,1,.2)),arm=palm(.33,SH[1]+.47,4,e=(.6,.2,-.4)))
def hwalk(u):
    """hips stay up, the heels walk out and back"""
    k=(1-np.cos(2*np.pi*u))/2; n=3; w=k*n; z=[]; 
    p=hbridge(.5,0,24-12*k); p.pop('leg'); 
    for sd,sx,o in(('L',1,0.),('R',-1,.5)): q=w+o*np.sin(np.pi*min(1,2*min(u,1-u)*4)) if 0 else w; ph=2*np.pi*(k*n)+ (0 if sx>0 else np.pi); st_=k; dz=.055*np.sin(ph)*np.sin(np.pi*min(1,k*4 if k<.25 else (1-k)*4 if k>.75 else 1))**1; y=max(0,np.cos(ph))*.045*(1 if .02<k<.98 else 0)*min(1,k*8,(1-k)*8); p['leg'+sd]=dict(x=.11,z=.46+.42*k+dz,y=y,yaw=4,toe=26,k=(sx*.05,1,.2))
    return p
ex('lying-hamstring-walkout',hwalk,mode='loop',cam=(-64,9))
def ballc(s): p=hbridge(.80-.36*s,.615,14+12*s,toe=0); R=Rx(-28-26*s); q=settle(p); p.pop('leg'); 
def ballcurl(s):
    r=.30; bz=.86-.34*s; lift=15+16*s; p=dict(rp=(-90-lift,0,0),sp=(0,0,0),hd=(6+lift,0,0),pel=(0,.1,0)); p=lay(p,(SH[0]+.012,SH[1])); F_=np.array([0,2*r+.055,bz-.03+.06*s]); R=Rx(-100+45*s); 
    for sd,sx in(('L',1),('R',-1)): p['leg'+sd]=dict(f=((sx*.10,F_[1]+.02,F_[2]-.02),R,R),k=(sx*.05,1,.2))
    p['bc']=(0,r,bz); return up(p,arm=palm(.36,SH[1]+.42,6,e=(.6,.2,-.4)))
ex('stability-ball-hamstring-curl',ballcurl,((lambda c:(Rx(-deg((.86-c.p['bc'][2])/.30)),np.array(c.p['bc']))),G.bigball(.30)),cam=(-62,9))
def towh(s):
    p=hbridge(.90-.40*s,.012,8+18*s,toe=12*(1-s)); return p
ex('towel-hamstring-curl',towh,((lambda c:(np.eye(3),(c.bone('ftL')+c.bone('ftR'))/2*[1,0,1]+np.array([0,.006,.05]))),box((-.24,0,-.16),(.24,.012,.17),58,.07)),cam=(-62,9))
# ---------------------------------------------------------------- ball
BAL=lambda z=-.02,r=.31:(fixed((0,r,z)),G.bigball(r)); SITBALL=dict(pel=(0,.71,-.02),rp=(-2,0,0),sp=(3,0,0),hd=(0,0,0),leg=dict(x=.20,z=.46,yaw=14,k=(.3,.6,1)))
ex('ball-seated-curl',curlf(SITBALL,NEU,lat1=SUP),*DBL,BAL(),cam=(-36,8)); BR_={k:v for k,v in SITBALL.items() if k!='leg'}; ex('ball-curl-leg-raised',curlf({**BR_,'legL':dict(x=.17,z=.46,yaw=10,k=(.3,.6,1)),'legR':dict(fk=(82,4,0),kn=8,an=-5)},NEU,lat1=SUP),*DBL,BAL(),cam=(-40,8))
def ballsb(s):
    """side of the hip on the ball, trunk bends up sideways"""
    u=nrm(np.array([.62,.78,0])); f_=np.array([0,0,1.]); x_=np.cross(u,f_); R=np.stack([x_,u,f_],1); p=dict(Rp=R,sp=(0,-28*-1+ -46*s*1.0,0),hd=(0,-6*(1-s)*-1,0),pel=(0,.62,0)); p['legL']=dict(f=((-.86,.105,.20),np.eye(3),np.eye(3)),k=(-.2,.2,1)); p['legR']=dict(f=((-.98,.105,-.18),np.eye(3),np.eye(3)),k=(-.2,.2,1)); return up(p,**HEADH)
ex('ball-side-bend',ballsb,(fixed((.10,.31,0)),G.bigball(.31)),cam=(10,8))
print(len(BOOK))
