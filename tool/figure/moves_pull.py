from moves_mach import *
# ---------------------------------------------------------------- hanging from a bar
BY=2.24
def reach_(p): q=settle(p); rig.pose(q); return max(rig.info['armL'],rig.info['armR'])
_D={}
def fulldrop(key,mk):
    """how low the shoulders hang when the arms are straight"""
    if key not in _D:
        a,b=.40,.72
        for _ in range(16):
            m=(a+b)/2
            if reach_(mk(m))>=.996: b=m
            else: a=m
        _D[key]=(a+b)/2
    return _D[key]
def hangp(s,x=.36,o=1,we=0,y=BY,legs=dict(fk=(2,2,0),kn=10,an=-35),drop=None,rise=.60,back=(2,-14),chest=.10,e=(.8,-.9,-.05),lat=None,cl=(8,-6),z=0.,off=0.,rec=0):
    """s: 0 straight arms .. 1 chin over the bar"""
    def at_(s,d):
        p=dict(pel=(0,1,0),rp=(back[0]+(back[1]-back[0])*s,0,0),sp=(-2-6*s,0,0),hd=(2-10*s,0,0),leg=dict(legs)); S_=shoulders(p); p['pel']=(off,1+y-d-S_[1],-S_[2]-chest*s-.03+z); return up(p,arm=dict(g=(x,y,0),lat=lat or (o,0,0),e=e,we=we,curl=.95,cl=(cl[0]*(1-s)+cl[1]*s*0,0)))
    d0=fulldrop((x,o,y,back[0],lat,cl[0],z),lambda d:at_(0,d)) if drop is None else drop; return at_(s,d0-rise*s)
HB_=(fixed((0,BY,0)),G.pullbar(.72))
CROSS=dict(fk=(6,-1,0),kn=62,an=-30)
def pull(slug,*g,cam=(160,4),mode='rep',fn=None,gear=None,links=(),**k): f=lambda s:hangp(s,**k); return ex(slug,(lambda s:fn(f,s)) if fn else f,*([HB_] if gear is None else gear),*g,cam=cam,mode=mode,links=links)
pull('pull-up',x=.40); pull('negative-pull-up',x=.40); pull('chin-up',x=.20,o=-1,e=(.35,-1,.35),cam=(-28,4),back=(2,-16)); pull('neutral-grip-pull-up',lat=(0,0,-1),x=.24,e=(.45,-1,.2),cam=(-34,4),gear=[(fixed((0,BY,0)),many(G.pullbar(.72),*[rod((sx*.24,0,-.16),(sx*.24,0,.16),.016,G.STEEL,8,.04) for sx in(-1,1)],*[rod((-.24,0,z),(.24,0,z),.014,G.STEEL,8,.05) for z in(-.14,.14)]))])
def wpull(slug,**k): pull(slug,BELT(.17,.46),links=chain(.46),**k)
wpull('weighted-pull-up',x=.40,cam=(-28,4)); wpull('weighted-chin-up',x=.20,o=-1,e=(.35,-1,.35),cam=(-28,4),back=(2,-16))
pull('dead-hang',fn=lambda f,s:f(.004*s),mode='hold',x=.26,cam=(-24,4)); pull('active-hang',fn=lambda f,s:hangp(.0,x=.30,drop=fulldrop(('ah',),lambda d:hangp(0,x=.30,drop=d,cl=(8,0),back=(-5,-5)))-.065*(.94+.06*s),cl=(-9,0),back=(-5,-5)),mode='hold',x=.30,cam=(-24,4))
pull('scapular-pull-up',fn=lambda f,s:up(hangp(0,x=.34,drop=fulldrop(('sc',),lambda d:hangp(0,x=.34,drop=d,cl=(10,0)))-.075*s,back=(2-8*s,0),cl=(10-24*s,0))),x=.34)
def archhang(f,s): return hangp(0,x=.34,drop=fulldrop(('arch',),lambda d:hangp(0,x=.34,drop=d,back=(-30,0),cl=(-8,0)))-.004,back=(-30-1.5*s,0),cl=(-8,0),legs=dict(fk=(-22-1.5*s,2,0),kn=18,an=-35))
pull('arch-hang',fn=archhang,mode='hold',cam=(-60,4))
def highp(f,s): return hangp(s,x=.36,rise=.84,chest=.20,back=(2,-20))
pull('high-pull-up',fn=highp,cam=(-62,4))
def archp(u):
    w=(1-np.cos(4*np.pi*u))/2; sg=1 if u<.5 else -1; p=hangp(w,x=.50,rise=.52); a=dict(p['arm']); del p['arm']; dx=.350*w*sg; p['pel']=(dx,p['pel'][1],p['pel'][2]); p['rp']=(p['rp'][0],-13*sg*w,0); p['armL']=dict(a,g=(.52,BY,0)); p['armR']=mirror(dict(a,g=(.52,BY,0))); return p
ex('archer-pull-up',archp,HB_,mode='loop',cam=(160,4))
def comm(s):
    p=hangp(s,x=.0,rise=.56,chest=.0,back=(2,-10)); p['pel']=(.13*s,p['pel'][1],0.); a=dict(e=(.8,-.9,.1),we=0,curl=.95); del p['arm']; p['armL']=dict(a,g=(0,BY,.07),lat=(0,0,-1),e=(.7,-1,.5)); p['armR']=dict(a,g=(0,BY,-.05),lat=(0,0,1) if 0 else (0,0,-1),e=(-.7,-1,-.4)); return p
ex('commando-pull-up',comm,(fixed((0,BY,0),Ry(90)),G.pullbar(.72)),cam=(-30,5))
def lpull(s): p=hangp(s,x=.34,legs=dict(fk=(88,2,0),kn=6,an=-20),back=(6,-4)); return p
ex('l-sit-pull-up',lpull,HB_,cam=(-58,4))
pull('assisted-pull-up',(PADK,many(box((-.22,-.06,-.22),(.22,0,.16),G.PAD,.08),rod((0,-.06,.0),(0,-.46,.0),.02,G.STEEL,8,.08))),(fixed((0,0,.46)),G.column(2.02,.16)),legs=dict(fk=(0,4,0),kn=88,an=-25),x=.38,cam=(-46,5),back=(4,-6))
def bandloop(y0,z=.0): return [(.0085,96,(lambda s:lambda c:[np.array([s*.035,BY,0]),(c.bone('ftR')+np.array([s*.05,-.07,.02]))])(s)) for s in(-1,1)]
pull('assisted-chin-up',legs=dict(fk=(4,2,0),kn=36,an=-10),x=.20,o=-1,e=(.35,-1,.35),cam=(-28,4),links=bandloop(0))
TW=lambda c,s,sd:[np.array([s*.24,BY+.02,0]),c.grip(sd),c.grip(sd)+np.array([0,-.17,0])]
def towelp(s): return hangp(s,x=.24,y=BY-.24,lat=(0,-.0,-1) if 0 else (0,-1,0),e=(.5,-1,.2),back=(2,-12))
def towel(w=.05,l=.62): return box((-.010,-l,-w),(.010,.018,w),58,.05)
ex('towel-pull-up',lambda s:up(towelp(s),arm=dict(lat=(0,-1,0))),HB_,*[(fixed((sx*.24,BY,0)),many(box((-.012,-.50,-.045),(.012,.020,.045),58,.06))) for sx in(1,-1)],cam=(-34,5))
def hkr(fn): return fn
def capt(s): p=dict(pel=(0,1.02,.0),rp=(-2-10*s,0,0),sp=(2+14*s,0,0),hd=(4,0,0),leg=dict(fk=(4+92*s,2,0),kn=12+76*s,an=-10),arm=dict(g=(.29,1.225,.27),lat=(0,-1,-.1) if 0 else (0,-.25,-1) if 0 else (0,1,0) if 0 else (.0,-1,.0),e=(.4,-1,-.35),we=0,curl=.95)); return p
CC=many(*[box((s*.29-.05,1.10,-.12),(s*.29+.05,1.16,.24),G.PAD,.07) for s in(-1,1)],*[rod((s*.29,1.14,.27),(s*.29,1.31,.27),.0165,G.STEEL,8,.04) for s in(-1,1)],*[rod((s*.29,1.09,.22),(s*.29,1.14,.27),.0165,G.STEEL,8,.04) for s in(-1,1)],box((-.15,.98,-.215),(.15,1.50,-.155),G.PAD,.08),*[rod((s*.29,-.10,-.24),(s*.29,1.60,-.24),.024,G.FRAME,8,.1) for s in(-1,1)],rod((-.29,1.13,-.24),(.29,1.13,-.24),.022,G.FRAME,8,.08),*[box((s*.29-.03,-.14,-.42),(s*.29+.03,-.095,.34),G.FRAME,.12) for s in(-1,1)],*[rod((s*.29,1.13,-.22),(s*.29,1.13,-.12),.022,G.FRAME,8,.06) for s in(-1,1)])
ex('captains-chair-knee-raise',capt,(fixed((0,.14,0)),CC),cam=(-46,7))
HD_=fulldrop(('hk',),lambda d:hangp(0,x=.27,drop=d,cl=(4,0)))-.004
def hknee(s): return hangp(0,x=.27,back=(2-22*s,0),legs=dict(fk=(2+104*s,2,0),kn=10+88*s,an=-15),cl=(4,0),drop=HD_,z=0)
def hleg(s): return hangp(0,x=.27,back=(2-26*s,0),legs=dict(fk=(2+86*s,1,0),kn=6,an=-20),cl=(4,0),drop=HD_)
ex('hanging-knee-raise',hknee,HB_,cam=(-56,5)); ex('hanging-leg-raise',hleg,HB_,cam=(-60,5))
# ---------------------------------------------------------------- muscle-ups: pull, turn over, press
MD_=fulldrop(('mu',),lambda d:hangp(0,x=.27,drop=d,cl=(0,0)))
def mup(slug,y=BY,*g,ring=False,cam=(-62,4),links=(),**k):
    def f(s):
        # the shoulders travel from under the bar to over it, round the front
        a=min(1,s/.55); b=max(0,(s-.55)/.45); a_=ease_(a)*.35+a*.65; S_=np.array([0,y-MD_+(MD_-.04)*a_+.62*b,-.05-.20*np.sin(np.pi*min(1,a_*.9+b*.6))*(1-b*.55)+.10*b*(1-b)*0+.0]); le=4-22*a_*(1-b)+30*b*(1-b)*1.6+4*b
        p=dict(pel=(0,1,0),rp=(le,0,0),sp=(-3,0,0),hd=(-le*.4,0,0),leg=dict(fk=(6+26*np.sin(np.pi*min(1,a_*.8+b*.4)),2,0),kn=14,an=-35)); q=shoulders(p); p['pel']=tuple(np.array([0,1,0])+S_-q); e=mix((.8,-.9,-.05),(.55,.35,-1),ease_(min(1,max(0,(s-.40)/.25)))); return up(p,arm=dict(g=(.27,y,0),lat=(1,0,0),e=e,we=mix(0.,-46.,ease_(min(1,max(0,(s-.40)/.3)))),curl=.95))
    return ex(slug,f,*g,cam=cam,links=links,**k)
mup('bar-muscle-up',BY,HB_); mup('band-muscle-up',BY,HB_,links=bandloop(0))
# ---------------------------------------------------------------- rings
RT=2.5
def ringlinks(top=RT,xs=None): return [(.006,96,(lambda sx,sd:lambda c:[np.array([sx*.30,top,0]),c.grip(sd)+ (c.p.get('rup') and np.array(c.p['rup'])*0.176 if c.p.get('rup') else np.array([0,.176,0]))])(sx,sd)) for sx,sd in((1,'L'),(-1,'R'))]
def ringat(sd):
    """ring whose lower edge is in the hand; it hangs in the plane of the strap"""
    sx=1 if sd=='L' else -1
    def f(c):
        g=c.grip(sd); top=np.array([sx*c.p.get('rx',.30),c.p.get('rt',RT),c.p.get('rz',0.)]); u=nrm(top-g); la=orth(c.ax(sd,'lat'),u); return np.stack([la,u,np.cross(la,u)],1),g+u*.094
    return f
RING=G.ring(); RG2=[(ringat('L'),RING),(ringat('R'),RING)]
RLK=[(.006,96,(lambda sx,sd:lambda c:(lambda g,top:[top,g+nrm(top-g)*.176])(c.grip(sd),np.array([sx*c.p.get('rx',.30),c.p.get('rt',RT),c.p.get('rz',0.)])))(sx,sd)) for sx,sd in((1,'L'),(-1,'R'))]
def rng(slug,f,cam=(-40,5),mode='rep',*g,**k): return ex(slug,f,*RG2,*g,links=RLK,cam=cam,mode=mode,**k)
RYH=2.12
rng('ring-pull-up',lambda s:up(hangp(s,x=.30-.04*s,y=RYH,back=(2,-14)),arm=dict(lat=mix((1,0,-.1),(.25,0,-1),s),e=(.7,-1,.05)),rt=2.52),cam=(-34,4)); rng('ring-chin-up',lambda s:up(hangp(s,x=.24-.02*s,y=RYH,back=(2,-14)),arm=dict(lat=mix((-.2,0,-1),(-1,0,-.1),s),e=(.4,-1,.3)),rt=2.52,rx=.24),cam=(-30,4))
def rmup(slug='ring-muscle-up'):
    e=mup('_m',RYH); f0=e.f; del BOOK['_m']; rng(slug,lambda s:up(f0(s),rt=2.60,arm=dict(lat=mix((.2,0,-1),(.15,0,-1),s),we=0,g=(.27-.0*s,RYH,0))),cam=(-54,4))
rmup()
def rdip(s,bot=.27): 
    y=1.32; le=4+20*s; p=dict(pel=(0,1,0),rp=(le,0,0),sp=(2,0,0),hd=(-le*.5,0,0),leg=dict(fk=(2-8*s,2,0),kn=26+34*s,an=-30)); S_=shoulders(p); p['pel']=(0,1+y+.60-bot*s-S_[1],-S_[2]+.02+.05*s); return up(p,arm=dict(g=(.255+.03*s,y,0),lat=(.25*(1-s),0,-1),e=(.35,.1,-1),we=0,curl=.95),rt=2.30)
rng('ring-dip',rdip,cam=(-48,6)); rng('ring-support-hold',lambda s:rdip(.012*s),cam=(-34,6),mode='hold')
rng('ring-l-sit',lambda s:up(rdip(.012*s),leg=dict(fk=(88,1,0),kn=2,an=-28)),cam=(-56,6),mode='hold')
# ring rows and push-ups: straight body on the heels / toes
def heelbody(th,az=.86,hd=4,ay=0.,toe=30,x=.09,sp=0,**k):
    """face up, straight, heels on the floor; th = tilt of the body"""
    d=np.array([0,sin(rad(th)),-cos(rad(th))]); A_=np.array([0,.085+ay,az]); return up(dict(pel=tuple(A_+d*.905),rp=(-90+th,0,0),sp=(sp,0,0),hd=(hd,0,0),leg=dict(x=x,z=az,y=ay,yaw=4,toe=toe,k=(.05,1,.3))),**k)
def irow(slug,*g,y=1.02,x=.32,o=1,lat=None,th=(8,32),e=(.7,-1,.1),cam=(-58,8),rings=False,ay=0,toe=34,extra=None,links=(),we=0,mode='rep',gap=.165,**k):
    def f(s):
        t=th[0]+(th[1]-th[0])*s; p=heelbody(t,ay=ay,toe=toe-6*s); S_=shoulders(p); dz=-S_[2]; p['pel']=(0,p['pel'][1],p['pel'][2]); return p
    z=0.
    # bar height: arms straight at the start; the tilt at the end brings the chest to it
    S0=shoulders(f(0)); y=S0[1]+.605; lo_,hi_=th[0],70.
    for _ in range(18):
        m=(lo_+hi_)/2; pm_=heelbody(m,ay=ay,toe=toe)
        if shoulders(pm_)[1]<y-gap: lo_=m
        else: hi_=m
    th=(th[0],(lo_+hi_)/2); S1=shoulders(f(1)); z=S0[2]*.42+(S1[2]+.11)*.58
    def F(s):
        p=f(s); return up(p,arm=dict(g=(x,y,z),lat=(mix(lat[0],lat[1],s) if isinstance(lat[0],tuple) else lat) if lat else (o,0,0),e=e,we=we,curl=.95),**({} if not rings else dict(rz=z,rt=y+1.05,rx=x)))
    e_=ex(slug,F,*(RG2 if rings else []),*[(h(y,z) if callable(h) and not isinstance(h,tuple) else h) for h in g],cam=cam,links=(RLK if rings else [])+list(links),mode=mode); e_.by=(y,z); return e_
LOWB=lambda y,z:(fixed((0,y,z)),many(G.pullbar(.62),*[rod((s*.60,-y+.03,0),(s*.60,.02,0),.022,G.FRAME,8,.1) for s in(-1,1)],*[box((s*.60-.03,-y,-.24),(s*.60+.03,-y+.045,.24),G.FRAME,.12) for s in(-1,1)]))
irow('inverted-row',LOWB); irow('weighted-inverted-row',LOWB,((lambda c:(c.rot('sp4')@Ry(90),c.bone('sp4',(0,.02,.150)))),G.plate(.17,.034)),th=(8,26)); irow('ring-row',rings=True,lat=((1,0,.2),(.15,0,1)),x=.24,e=(.45,-1,.1),th=(14,38))
def rface(s): return s
irow('ring-face-pull',rings=True,lat=(1,0,-.1),x=.26,e=(1,.35,-.2),th=(24,46),we=0,gap=.02)
def ringarm(slug,fn,cam=(-58,8),mode='rep',rz=.36,rt=None): return rng(slug,fn,cam=cam,mode=mode)
def rcurl(s):
    t=28+20*s; p=heelbody(t,toe=30); S_=shoulders(p); return p
_p0=rcurl(0); _S0=shoulders(_p0); _H=np.array([0,_S0[1]+.50,_S0[2]+.30])
rng('ring-bicep-curl',lambda s:up(rcurl(s),arm=dict(g=(.20,_H[1],_H[2]),lat=(-1,0,0),e=(.25,.3,1) if 0 else (.25,.1,1),we=0,curl=.95),rz=_H[2],rt=_H[1]+1.0,rx=.22),cam=(-60,8))
def rpush(slug,x=(.27,.30),bot=.245,e=(.62,.25,-.8),lat=((.4,0,-1),(1,0,-.2)),flyx=None,cam=(-58,10)):
    hy=.17; t0,t1=solve_th(.645+hy),solve_th(bot+hy); zs=shy(body_line(t0))[2]
    def f(s): p=body_line(t0+(t1-t0)*s); return up(p,arm=dict(g=((x[0]+(x[1]-x[0])*s) if flyx is None else flyx[0]+(flyx[1]-flyx[0])*s,hy,zs-.02),lat=mix(lat[0],lat[1],s),e=e,we=0,curl=.95),rz=zs-.02,rt=1.5,rx=.32 if flyx is None else .42)
    return rng(slug,f,cam=cam)
rpush('ring-push-up'); rpush('ring-chest-fly',flyx=(.24,.66),bot=.335,e=(1,.45,-.1),lat=((.0,0,-1),(.0,0,-1)),cam=(-34,14))
def rtri(s): t=solve_th(1.02+.0-.0*s); return s
def rtx(s):
    hy=.62; p=body_line(solve_th(hy+.52-.36*s),az=-.95,hd=-10); return p
_z0=shy(rtx(0))[2]
rng('ring-tricep-extension',lambda s:up(rtx(s),arm=dict(g=(.17,.62,_z0+.16),lat=(1,0,-.1),e=(.25,.35,1) if 0 else (.2,-.9,.9),we=0,curl=.95),rz=_z0+.16,rt=1.75,rx=.2),cam=(-60,8))
def rroll(s):
    hy=.30; K_=np.array([0,.058,-.55]); th=52-44*s; d=np.array([0,sin(rad(th)),cos(rad(th))]); p=dict(pel=tuple(K_+d*.462),rp=(90-th,0,0),sp=(3,0,0),hd=(-6,0,0),leg=dict(fk=(0,2,0),kn=th+2,an=-60)); return p
def rrolla(s):
    p=rroll(s); S_=shoulders(p); hy=.34+.10*s; dz=np.sqrt(max(1e-6,.585**2-(S_[1]-hy)**2)); return up(p,arm=dict(g=(.17,hy,S_[2]+dz*.98),lat=(1,0,0),e=(.4,.4,-.6),we=0,curl=.95),rz=.30,rt=2.0,rx=.18)
rng('ring-ab-rollout',rrolla,cam=(-62,8))
def rham(s):
    """feet in the rings: hips up, heels pulled in"""
    a=20+12*s; p=dict(rp=(-90-a,0,0),sp=(0,0,0),hd=(8+a,0,0),pel=(0,.1,0)); L_=.905-.40*s; p=lay(p,(SH[0]+.01,SH[1])); H_=np.array(p['pel']); 
    F_=np.array([0,.30,0.]); F_=np.array([0,.33,H_[2]+np.sqrt(max(.01,L_**2-(H_[1]-.33)**2))]); R=Rx(-60+14*s); 
    for sd,sx in(('L',1),('R',-1)): p['leg'+sd]=dict(f=((sx*.12,F_[1],F_[2]),R,R),k=(sx*.1,1,.2))
    p['fz']=F_[2]; return up(p,arm=palm(.36,SH[1]+.42,6,e=(.6,.2,-.4)))
def ringfoot(sd):
    sx=1 if sd=='L' else -1
    def f(c): g=c.bone('ft'+sd)+np.array([0,-.045,-.015]); top=np.array([sx*.14,1.45,.80]); u=nrm(top-g); x=np.array([1.,0,0]); x=orth(x,u); return np.stack([x,u,np.cross(x,u)],1),g+u*.088
    return f
ex('ring-hamstring-curl',rham,(ringfoot('L'),RING),(ringfoot('R'),RING),links=[(.006,96,(lambda sx,sd:lambda c:(lambda g,top:[top,g+nrm(top-g)*.176])(c.bone('ft'+sd)+np.array([0,-.045,-.015]),np.array([sx*.14,1.45,.80])))(sx,sd)) for sx,sd in((1,'L'),(-1,'R'))],cam=(-62,9))
