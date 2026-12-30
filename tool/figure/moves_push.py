from moves_calf import *
# ---------------------------------------------------------------- straight body on hands and toes
BL=.914; SHO=.475
def body_line(th,az=-.86,ay=0.,x=.075,heel=None,sag=0,hd=-14,knees=False,pike=0,**k):
    """body straight, head toward +z, tilted th degrees from flat; toes stay where they are"""
    p=dict(rp=(90-th+sag*.5,0,0),sp=(-sag,0,0),hd=(hd,0,0))
    if knees:
        d=np.array([0,sin(rad(th)),cos(rad(th))]); K_=np.array([0,.058+ay,az]); p['pel']=tuple(K_+d*.462+np.array([0,.0,0])); p['leg']=dict(fk=(0,2,0),kn=knees,an=-25)
    else:
        h=(84-th*.8) if heel is None else heel; A_,_,_=rig.foot('L',x,az,2,h,0,ay); d=np.array([0,sin(rad(th)),cos(rad(th))]); p['pel']=tuple(np.array([0,A_[1],A_[2]])+d*BL); p['leg']=dict(x=x,z=az,yaw=2,heel=h,y=ay,k=(.05,-1,.1))
    return up(p,**k)
def shy(p,sd='L'):
    q=settle({k:v for k,v in p.items() if k[:3]!='arm'}); XX=rig.pose(q)[1]; return XX[IX['sh'+sd]]
def solve_th(target,**k):
    """tilt that puts the shoulders at a height"""
    a,b=-12.,60.
    for _ in range(24):
        m=(a+b)/2
        if shy(body_line(m,**k))[1]<target: a=m
        else: b=m
    return (a+b)/2
def push(slug,*g,x=.255,yaw=6,dz=.02,top=.645,bot=.245,e=(.62,.25,-.8),hy=0.,cam=(-62,9),fn=None,mode='rep',**k):
    t0,t1=solve_th(top+hy,**k),solve_th(bot+hy,**k); zs=shy(body_line(t0,**k))[2]
    def f(s): p=body_line(t0+(t1-t0)*s,**k); return up(p,arm=palm(x,zs-dz,yaw,hy,e=e))
    return ex(slug,(lambda s:fn(f,s)) if fn else f,*g,cam=cam,mode=mode)
push('push-up'); push('negative-push-up'); push('wide-push-up',x=.43,yaw=20,top=.605,e=(1,.25,-.3)); push('diamond-push-up',x=.055,yaw=-42,dz=.10,top=.625,bot=.265,e=(.7,.25,-.8),cam=(-55,11))
push('knee-push-up',knees=70,az=-.50); push('decline-push-up',(fixed((0,0,-.98),Ry(90)),G.bench_flat(1.0)),ay=.445,top=.645,bot=.27,az=-.86,hd=-8)
push('incline-push-up',(fixed((0,0,.44),Ry(90)),G.bench_flat(1.0)),hy=.445,bot=.27,e=(.62,.1,-.8),cam=(-60,9)); 
PL=lambda c:(c.rot('sp4')@Ry(90),c.bone('sp4',(0,.0,-.122))); push('weighted-push-up',(PL,G.plate(.19,.036)))
# wall
def wallpush(s): 
    th=72-0*s; p=dict(pel=(0,0,0)); A_=np.array([0,.097,-.62]); a=66+10*0-0*s; t=74-9.5*s; d=np.array([0,sin(rad(t)),cos(rad(t))]); h=4+14*s; F,_,_=rig.foot('L',.10,-.62,4,h,0); p=dict(pel=tuple(np.array([0,F[1],F[2]])+d*BL),rp=(90-t,0,0),sp=(0,0,0),hd=(-6,0,0),leg=dict(x=.10,z=-.62,yaw=4,heel=h,k=(.05,.1,1))); return up(p,arm=dict(g=(.27,1.36,.345),lat=(1,0,0),fd=(0,1,0),e=(.7,-.9,-.2),curl=.06,thumb=.05))
ex('wall-push-up',wallpush,(fixed(),G.wall(.41,1.0,1.75)),cam=(-62,7))
def onearm(f,s):
    p=f(s); th=p['rp'][0]; p['leg']=dict(p['leg'],x=.26); z=p['arm']['g'][2]; p['armL']=palm(.10,z,2,0,e=(.55,.25,-.85)); p['armR']=dict(wb=('sp2',(.03,-.02,-.118),(0,-1,0),(-1,0,0)),e=(1,-.1,-.45),curl=.3); del p['arm']; p['pel']=(-.02,p['pel'][1],p['pel'][2]); return p
push('one-arm-push-up',fn=onearm,x=.255)
def archer(u):
    c=np.cos(2*np.pi*u); side=(1-np.cos(4*np.pi*u))/2*(1 if u<.5 else -1); d=abs(side); t0,t1=solve_th(.60),solve_th(.27); return t0,t1,side,d
_a0,_a1=solve_th(.585),solve_th(.265); _az=shy(body_line(_a0))[2]
def archerf(u):
    w=(1-np.cos(4*np.pi*u))/2; sg=1 if u<.5 else -1; p=body_line(_a0+(_a1-_a0)*w); p['pel']=(.0+.17*sg*w,p['pel'][1],p['pel'][2]); p['rp']=(p['rp'][0],0,0); p['leg']=dict(p['leg']); p['yw']=0
    p['rp']=(p['rp'][0],0,9*sg*w); p['armL']=palm(.56,_az-.02,30,0,e=(.8,.35,-.45)); p['armR']=mirror(palm(.56,_az-.02,30,0,e=(.8,.35,-.45))); return p
ex('archer-push-up',archerf,mode='loop',cam=(-38,16))
def typew(u):
    x_=np.sin(2*np.pi*u); p=body_line(_a1+.6); p['pel']=(.17*x_,p['pel'][1],p['pel'][2]); p['rp']=(p['rp'][0],0,9*x_); p['armL']=palm(.56,_az-.02,30,0,e=(.8,.35,-.45)); p['armR']=mirror(palm(.56,_az-.02,30,0,e=(.8,.35,-.45))); return p
ex('typewriter-push-up',typew,mode='loop',cam=(-30,18))
def explode(s):
    """s: 0 bottom .. 1 in the air"""
    t0,t1=solve_th(.645),solve_th(.245); z=shy(body_line(t0))[2]; hop=max(0,(s-.72)/.28); t=t1+(t0-t1)*min(1,s/.72)*1.0+5.5*ease_(hop); p=body_line(t); y=.13*ease_(hop); return up(p,arm={**palm(.255,z-.02,6,y,e=(.62,.25,-.8))})
ex('explosive-push-up',lambda s:explode(1-s),cam=(-62,9)); 
def scap(f,s):
    p=f(0); d=.045*s; p['pel']=(0,p['pel'][1]-.012*s,p['pel'][2]); p['rp']=(p['rp'][0]+1.4*s,0,0); p['arm']=dict(p['arm'],cl=(0,-13*s+4)); p['hd']=(-10,0,0); return p
push('scapular-push-up',fn=scap,top=.64)
def pseudo(f,s): p=f(s); p['arm']=dict(palm(.24,p['arm']['g'][2]-.24,72,0,e=(.45,.2,-1))); return p
push('pseudo-planche-push-up',fn=pseudo,top=.60,bot=.235,hd=-10)
def tap(u,lean=.0,top=.645,x=.225,wide=.20):
    """one hand leaves the floor and touches the other shoulder, then the other hand"""
    t=solve_th(top,x=wide); p=body_line(t,x=wide); z=shy(p)[2]-.02; k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); sway=.055*(R_-L_); p['pel']=(sway*.8,p['pel'][1],p['pel'][2]); p['rp']=(p['rp'][0],0,0); q=settle({k_:v for k_,v in p.items()}); RR,XX=rig.pose(q)
    for sd,sx,v in(('L',1,L_),('R',-1,R_)):
        fl=palm(x,z,6,0,e=(.5,.1,-1)); fl=fl if sx>0 else mirror(fl); o='R' if sd=='L' else 'L'; S_=XX[IX['sh'+o]]+RR[IX['sp5']]@np.array([sx*.02,-.02,.105]); g0=np.array(fl['g']); g=g0+(S_-g0)*v+np.array([0,-.0,.10])*np.sin(np.pi*v)*.6; la=nrm(np.array(fl['lat'])*(1-v)+np.array([0,-.5,-1.])*v*0+np.array([sx*.2,.3,-1.])*v) ; fd=nrm(np.array(fl['fd'])*(1-v)+np.array([-sx*1.,.35,.15])*v); p['arm'+sd]=dict(g=tuple(g),lat=tuple(la),fd=tuple(fd),e=(sx*(.5+.3*v),.1-.9*v,-1+.6*v),curl=.06+.2*v,thumb=.05)
    return p
ex('plank-shoulder-tap',tap,mode='loop',cam=(-52,11))
def putap(u):
    if u<.4: s=(1-np.cos(2*np.pi*u/.4))/2; t0,t1=solve_th(.645,x=.20),solve_th(.245,x=.20); p=body_line(t0+(t1-t0)*s,x=.20); return up(p,arm=palm(.225,shy(body_line(t0,x=.20))[2]-.02,6,0,e=(.6,.25,-.8)))
    p=tap((u-.4)/.6); return p
ex('push-up-shoulder-tap',putap,mode='loop',cam=(-52,11))
# ---------------------------------------------------------------- pike and handstand
PKY=.683
def pikehip(S_,az,ay,heel=40):
    """where the hips are when back and legs are long"""
    A_=rig.foot('L',.09,az,2,heel,0,ay)[0]*np.array([0,1,1]); r1,r2=.475,(rig.leg['L']['l1']+rig.leg['L']['l2'])*.992; v=A_-S_; d=np.linalg.norm(v); u=v/d; a=(r1*r1-r2*r2+d*d)/(2*d); h=np.sqrt(max(1e-6,r1*r1-a*a)); w=np.array([0,-u[2],u[1]]); w=w if w[1]>0 else -w; return S_+u*a+w*h
def pikeb(hip=(0,.98,-.18),dn=0,ay=0.,az=-.72,hz=.42,hy=0.,x=.23,sp=0,bend=0,heel=40):
    """hips high, hands and feet on the floor; dn: head goes to the floor"""
    S_=np.array([0,PKY-(.33+PKY-.60)*dn+hy,hz-.07+.09*dn]); H_=np.array(hip)+np.array([0,-.10*dn,.05*dn]); H_=pikehip(S_,az,ay,heel); d=nrm(S_-H_); t=deg(atan2(d[2],d[1])); p=dict(pel=tuple(H_-d*0),rp=(t,0,0),sp=(0,0,0),hd=(-6+0*dn,0,0),leg=dict(x=.09,z=az,yaw=2,y=ay,heel=heel,k=(.05,-1,.6))); return up(p,arm=palm(x,hz,10,hy,e=(.75,.2,-.65)))
ex('pike-push-up',lambda s:pikeb((0,.99,-.16),.88*s,az=-.70),cam=(-64,8))
ex('feet-elevated-pike-push-up',lambda s:pikeb((0,1.06,.16),.80*s,ay=.445,az=-.76,hz=.42,heel=58+22*s),(fixed((0,0,-.80),Ry(90)),G.bench_flat(.95)),cam=(-64,8))
def hstand(dn=0,lean=0,legs=None,arch=0,x=.235,z=0.,e=(.75,-.2,-.65),hd=-24):
    """upside down: hands on the floor at z, chest faces -z"""
    a=180-lean; R=Rx(a); d=R@np.array([0,1.,0]); up_=-d; S_y=.62-.345*dn; S_=np.array([0,S_y,z-.0+.02*dn-.10*dn*0]); H_=S_-d*.475; p=dict(pel=tuple(H_+np.array([0,0,0.])),rp=(a,0,0),sp=(-arch,0,0),hd=(hd,0,0),leg=dict(fk=(arch*.4,1,0),kn=0,an=-38) if legs is None else legs); return up(p,arm=palm(x,z,180-8,0,e=e))
def hs_arm(p,x,z,hy=0): return up(p,arm=dict(g=(x,hy+.034,z),lat=(-1,0,0) if 0 else (1,0,0),fd=(0,0,1),e=(.75,-.2,.65),curl=.06,thumb=.05))
def hst(dn=0,lean=0,x=.235,z=0.,hy=0.,arch=4,hd=-26,**k):
    """upside down, belly toward -z ... fingers toward +z side where the face looks"""
    a=180+lean; d=Rx(a)@np.array([0,1.,0]); S_=np.array([0,hy+.625-.345*dn,z-.085*dn]); H_=S_-d*.475; p=dict(pel=tuple(H_),rp=(a,0,0),sp=(-arch,0,0),hd=(hd+10*dn,0,0),leg=dict(fk=(-arch*.5,1,0),kn=2,an=-40)); return up(p,arm=dict(g=(x,hy+.034,z+.02),lat=(1,0,0) if 0 else (-1,0,0),fd=(0,0,-1),e=(.7,0,.9),curl=.06,thumb=.05),**k)
q=1
ex('freestanding-handstand',lambda s:hst(0,1.2*(s-.5)*2),mode='hold',cam=(-58,6)); ex('handstand-push-up',lambda s:hst(.80*s,0),cam=(-58,6))
WZ=.20
ex('wall-handstand-hold',lambda s:hst(0,-3.5+.3*s,arch=2),(fixed(),G.wall(.245,.9,2.12)),mode='hold',cam=(-122,7)); ex('wall-handstand-push-up',lambda s:hst(.80*s,-3.5,arch=2),(fixed(),G.wall(.245,.9,2.12)),cam=(-122,7))
