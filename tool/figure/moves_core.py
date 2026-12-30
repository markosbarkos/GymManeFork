from moves_cable import *
# ---------------------------------------------------------------- on the back
HEADH=dict(arm=dict(wb=('head',(.086,-.005,-.062),(-.15,-1,.15),(-.5,.45,-1)),e=(1,.2,-.15),curl=.25,thumb=.1))
KBN=dict(x=.13,z=.46,yaw=6,k=(.1,1,.25))
def sup(rp=-90,sp=0,hd=6,y=.112,z=0,leg=None,**k): return up(dict(pel=(0,y,z),rp=(rp,0,0),sp=(sp,0,0),hd=(hd,0,0),leg=leg or KBN),**k)
CURLW=dict(spw=(.10,.28,.52,.78,1.))
def crunchf(s,sp=36,roll=5,**k): return sup(-90+roll*s,sp*s,8+10*s,**CURLW,**k)
ex('crunch',lambda s:up(crunchf(s),**HEADH),cam=(-62,11))
HOLDP=lambda c:(c.rot('sp5')@Ry(90),c.bone('sp5',(0,-.01,.175))); ex('weighted-crunch',lambda s:up(crunchf(s,42),arm=dict(wb=('sp5',(.155,.0,.185),(0,-.2,1) if 0 else (0,-.35,1.),(-1,.25,0)),e=(1,-.9,.1),curl=.5)),(HOLDP,G.plate(.155,.034)),cam=(-60,12))
def cross(u):
    k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); v=L_+R_; t=34*(L_-R_); p=sup(-90+7*v,44*v,8+8*v,**CURLW); p['sp']=(44*v,0,t*-1); del p['leg']
    for sd,sx,w in(('L',1,R_),('R',-1,L_)): p['leg'+sd]=dict(x=.13-.03*w,z=.46-.15*w,y=.36*w,toe=56*w,yaw=6,k=(sx*(.1-.32*w),1,.25-1.25*w))
    return up(p,**HEADH)
ex('cross-body-crunch',cross,mode='loop',cam=(-56,12))
def bicyc(u):
    k=np.sin(2*np.pi*u); p=sup(-84,40,14,**CURLW); p['sp']=(38,0,-30*k); p.pop('leg'); 
    for sd,sx,w in(('L',1,-k),('R',-1,k)): v=(w+1)/2; p['leg'+sd]=dict(fk=(30+76*v,3,0),kn=14+82*v,an=-20)
    return up(p,**HEADH)
ex('bicycle-crunch',bicyc,mode='loop',cam=(-60,11))
FLATA=dict(arm=palm(.30,-.02,4,e=(.6,.2,-.4)))
def ghold(p,hands=None): return up(p,arm=palm(.31,SH[1]+.47,4,e=(.6,.2,-.4)))
def revc_(s): 
    r=34*s; p=dict(rp=(-90-r,0,0),sp=(r*.9,0,0),hd=(4,0,0),pel=(0,.1,0),leg=dict(fk=(86+30*s,3,0),kn=92+8*s,an=-15),spw=(.45,.8,1,1,1)); return ghold(lay(p,(SH[0],SH[1])))
ex('reverse-crunch',revc_,cam=(-64,10))
def lraise(a0,a1,kn=4,bend=None): 
    def f(s): p=sup(-90+0*s,2,4); p['leg']=dict(fk=(a0+(a1-a0)*s,2,0),kn=kn,an=-20); return ghold(p)
    return f
ex('lying-leg-raise',lraise(6,84),cam=(-66,9))
def flut(u): k=np.sin(4*np.pi*u); p=sup(-90,8,14,**CURLW); p.pop('leg'); p['legL']=dict(fk=(22+11*k,2,0),kn=4,an=-35); p['legR']=dict(fk=(22-11*k,2,0),kn=4,an=-35); return ghold(p)
ex('flutter-kick',flut,mode='loop',cam=(-64,9))
def bleg(s): p=lie(0,head=4); p['leg']=dict(fk=(2+80*s,2,0),kn=6,an=-20); p['pel']=(0,.545,.46); return up(p,arm=dict(g=(.155,.50,-.42),lat=(0,.3,-1),e=(1,.8,-.3),we=0,curl=.8))
ex('bench-leg-raise',bleg,FB,cam=(-62,10))
def heelt(u): k=np.sin(2*np.pi*u); p=sup(-84,34,10,**CURLW,leg=dict(x=.15,z=.44,yaw=6,k=(.1,1,.25))); p['sp']=(34,20*k,0); return up(p,arm=dict(fk=(16,30,0),el=6,lat=(0,-.3,-1) if 0 else (.0,-1,.2),curl=.1))
ex('heel-tap',heelt,mode='loop',cam=(-46,20))
def toet(s): p=sup(-88+4*s,8+40*s,8+6*s,**CURLW,leg=dict(fk=(88,2,0),kn=4,an=-8)); return up(p,arm=dict(fk=(100+22*s,86,0),el=4,curl=.05))
ex('toe-touch',toet,cam=(-64,9))
def vup(s): 
    a=52*s; p=dict(pel=(0,.112+.012*s,0),rp=(-90+a*.92,0,0),sp=(4+26*s,0,0),hd=(4+4*s,0,0),leg=dict(fk=(4+84*s,2,0),kn=4,an=-28)); return up(p,arm=dict(fk=(168-52*s,76,0),el=4,curl=.05))
ex('v-up',vup,cam=(-66,8))
def sktuck(s): 
    p=dict(pel=(0,.122,0),rp=(-46+16*s,0,0),sp=(10+22*s,0,0),hd=(4,0,0),leg=dict(fk=(42+60*s,3,0),kn=14+94*s,an=-20)); return up(p,arm=palm(.26,-.24,170,0,e=(.5,.1,-1)))
ex('seated-knee-tuck',sktuck,cam=(-64,9))
def rtw(u,g=(.045,.0,.30)):
    k=np.sin(2*np.pi*u); p=dict(pel=(0,.122,0),rp=(-42,0,0),sp=(20,0,44*k),hd=(6,0,-24*k),leg=dict(fk=(84,4,0),kn=74,an=8)); q=settle(p); RR,XX=rig.pose(q); C=XX[IX['sp5']]+RR[IX['sp5']]@np.array([0,-.06,.40-.05*abs(k)]); ax=RR[IX['sp5']]@np.array([1.,0,0]); return up(p,armL=dict(g=tuple(C+ax*.03),lat=tuple(RR[IX['sp5']]@np.array([0,-1.,.2])),e=tuple(RR[IX['sp5']]@np.array([.7,-1,-.1])),curl=.55),armR=dict(g=tuple(C-ax*.03),lat=tuple(RR[IX['sp5']]@np.array([0,-1.,.2])),e=tuple(RR[IX['sp5']]@np.array([-.7,-1,-.1])),curl=.55))
ex('russian-twist',rtw,mode='loop',cam=(-40,12))
def wrt(u): 
    p=rtw(u); q=settle({k:v for k,v in p.items() if k[:3]!='arm'}); RR,XX=rig.pose(q); k=np.sin(2*np.pi*u); C=XX[IX['sp5']]+RR[IX['sp5']]@np.array([0,-.01,.37-.03*abs(k)]); ax=RR[IX['sp5']]@np.array([1.,0,0]); up_=RR[IX['sp5']]
    for sd,sx in(('L',1),('R',-1)): p['arm'+sd]=dict(g=tuple(C+ax*.115*sx),lat=tuple(up_@np.array([0,-.3,1.])),e=tuple(up_@np.array([sx*.8,-1,-.1])),curl=.55)
    p['pc']=tuple(C); return p
ex('weighted-russian-twist',wrt,((lambda c:(c.rot('sp5')@Ry(90),np.array(c.p['pc']))),G.plate(.13,.034)),mode='loop',cam=(-40,12))
def holb(t,a=0): 
    p=dict(pel=(0,.110,0),rp=(-90+0,0,0),sp=(26,0,0),hd=(10,0,0),leg=dict(fk=(24,1,0),kn=2,an=-38),spw=(.16,.36,.60,.82,1.)); p=up(p,arm=dict(fk=(164,70,0),el=4,curl=.05)); return p
ex('hollow-body-hold',lambda s:up(holb(0),sp=(26+.8*s,0,0)),mode='hold',cam=(-68,8))
def hrock(u): 
    a=11*np.sin(2*np.pi*u); p=holb(0); p['rp']=(-90+a,0,0); p['pel']=(0,.115+.0009*abs(a)**1.3,.0); return p
ex('hollow-rock',hrock,mode='loop',cam=(-68,8))
def dbug(u,band=False):
    k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); p=sup(-90,2,4); p.pop('leg'); 
    for sd,sx,a,l in(('L',1,L_,R_),('R',-1,R_,L_)): p['arm'+sd]=dict(fk=(90+76*a,86,0),el=6,curl=.1); p['leg'+sd]=dict(fk=(90-76*l,3,0),kn=90-82*l,an=-10)
    return p
ex('dead-bug',dbug,mode='loop',cam=(-60,12))
def footband(r=.0085,o=.055):
    """small loop round both feet"""
    return [(.0080,96,lambda c:[c.bone('ftL',(.052,-.03,.05)),c.bone('ftL',(.0,-.088,.055)),c.bone('ftR',(-.0,-.088,.055)),c.bone('ftR',(-.052,-.03,.05)),c.bone('ftR',(0,.045,.035)),c.bone('ftL',(0,.045,.035)),c.bone('ftL',(.052,-.03,.05))])]
def bdb(u): p=dbug(u); 
ex('banded-dead-bug',lambda u:{**dbug(u),'armL':dict(fk=(90,86,0),el=6,curl=.1),'armR':dict(fk=(90,86,0),el=6,curl=.1)},mode='loop',cam=(-60,12),links=footband())
# ---------------------------------------------------------------- hands and knees
def quad(z0=-.02,hd=-6,**k): 
    p=dict(pel=(0,.520,-.30),rp=(84,0,0),sp=(0,0,0),hd=(hd,0,0),leg=dict(fk=(84,3,0),kn=92,an=-52)); return up(p,arm=palm(.20,.20,6,e=(.4,.1,-1)),**k)
_q=shoulders(quad()); QZ=_q[2]
def quadp(**k): p=quad(**k); p['arm']=palm(.20,QZ-.0,6,e=(.4,.1,-1)); return p
def birdd(u):
    k=np.sin(2*np.pi*u); L_,R_=ease_(max(0,k)),ease_(max(0,-k)); p=quadp(); a=p.pop('arm'); p.pop('leg'); 
    for sd,sx,al,l in(('L',1,L_,R_),('R',-1,R_,L_)):
        base=a if sx>0 else mirror(a); S_=np.array([sx*.20,_q[1],QZ]); g0=np.array(base['g']); th=rad(94*al); rr=.595; g=S_+np.array([0,-cos(th),sin(th)])*rr if al>0 else g0; w=ease_(min(1,al*5)); g=g0*(1-w)+g*w; p['arm'+sd]=dict(g=tuple(g),lat=tuple(nrm(mix(tuple(base['lat']),(0,-1,0) if 0 else (sx*.2,-1,0),ease_(min(1,al*1.6))))),fd=tuple(nrm(mix((0.02*sx,0,1),(0,.05,1),al))),e=(sx*.4,-.3*al+.1,-1+1.*al),curl=.06)
        p['leg'+sd]=dict(fk=(84-86*l,2,0),kn=92-88*l,an=-52+42*ease_(l))
    return p
ex('bird-dog',birdd,mode='loop',cam=(-62,9))
def donkick(s): p=quadp(); l=p.pop('leg'); p['legR']=dict(l); p['legL']=dict(fk=(84-96*s,2,0),kn=92-4*s,an=-52+52*ease_(min(1,1.5*s))); p['rp']=(84+3*s,0,0); return p
ex('donkey-kick',donkick,cam=(-60,9))
def hydr(s): p=quadp(); l=p.pop('leg'); p['legR']=dict(l); a=62*s; p['legL']=dict(l); p['hy']=a; return p
def hyd(s):
    p=quadp(); l=p.pop('leg'); p['legR']=dict(l); a=rad(64*s); R=rx(84); H_=None; q=settle({**p,'legL':dict(l)}); RR,XX=rig.pose(q); H_=XX[IX['thL']]; l1,l2=rig.leg['L']['l1'],rig.leg['L']['l2']; K0=XX[IX['caL']]-H_; A0=XX[IX['ftL']]-H_; Q=rot((0,0,1),a); R_=Q@RR[IX['ftL']]; p['legL']=dict(f=(tuple(H_+Q@A0),R_,R_),k=tuple(Q@K0+Q@np.array([0,-.05,.05]))); return p
ex('fire-hydrant',hyd,cam=(-34,10))
ex('banded-donkey-kick',donkick,links=LB,cam=(-60,9)); ex('banded-fire-hydrant',hyd,links=LB,cam=(-34,10))
def bkick(s): p=quadp(); l=p.pop('leg'); p['legR']=dict(l); p['legL']=dict(fk=(84-90*s,2,0),kn=92-82*s,an=-52+52*ease_(min(1,1.5*s))); return p
ex('banded-kickback',bkick,links=LB,cam=(-60,9))
def catcow(s):
    """round the back, then let it sink"""
    v=1-2*s; p=dict(pel=(0,.520,-.30),rp=(84-16*v,0,0),sp=(34*v,0,0),hd=(26*v-6,0,0),leg=dict(fk=(84-16*v,3,0),kn=92,an=-52),spw=(.2,.45,.68,.86,1.)); S_=shoulders(p); return up(p,arm=palm(.20,QZ-.02,6,e=(.4,.1,-1)))
ex('cat-cow-stretch',catcow,cam=(-66,8))
def bearp(s,lift=.075): p=quadp(); p['pel']=(0,.520+lift+.004*s,-.30); p['leg']=dict(x=.12,z=-.66,yaw=2,heel=66,k=(.05,-1,.6)); return p
ex('bear-plank',bearp,mode='hold',cam=(-62,9))
def bcrawl(u):
    """opposite hand and foot step together; the camera moves along"""
    p=dict(pel=(0,.60,-.28),rp=(86,0,0),sp=(0,0,0),hd=(-10,0,0)); st_=.26
    def foot_(ph): ph%=1; return (st_*(.5-ph/.5) if ph<.5 else st_*(-.5+(ph-.5)/.5), 0 if ph<.5 else .07*np.sin(np.pi*(ph-.5)/.5))
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        z,y=foot_(u+ph); b=palm(.20,QZ+z,6,y,e=(.5,.1,-1)); p['arm'+sd]=b if sx>0 else mirror(b); z2,y2=foot_(u+ph+.5); p['leg'+sd]=dict(x=.13,z=-.62+z2,y=y2,yaw=2,heel=62,k=(sx*.2,-1,.6))
    return p
ex('bear-crawl',bcrawl,mode='loop',cam=(-56,10))
# ---------------------------------------------------------------- planks
def fplank(s=0,x=.21,**k):
    th=solve_th(.345,**k); p=body_line(th+.12*s,**k); z=shy(p)[2]; return up(p,arm=dict(g=(.17,.038,z+.30),lat=(1,0,0),fd=(-.12,0,1),e=(.12,-1,-.35),curl=.06,thumb=.05))
ex('plank',fplank,mode='hold',cam=(-64,9)); ex('weighted-plank',fplank,(PL,G.plate(.19,.036)),mode='hold',cam=(-64,9))
def pjack(s): x=.06+.26*s; p=fplank(0); p['leg']=dict(p['leg'],x=x,y=.05*np.sin(np.pi*s)); return p
ex('plank-jack',pjack,cam=(-48,14))
def mclimb(u):
    k=(1+np.cos(2*np.pi*u))/2; t=solve_th(.645); p=body_line(t); z=shy(p)[2]; p.pop('leg'); p['pel']=(0,p['pel'][1]+.03,p['pel'][2]); 
    for sd,sx,v in(('L',1,k),('R',-1,1-k)): v=ease_(v); p['leg'+sd]=dict(x=.09,z=-.86+.62*v,yaw=2,heel=68-8*v,y=.07*np.sin(np.pi*v),k=(sx*.12,-1,.5+.5*v))
    return up(p,arm=palm(.235,z-.02,6,0,e=(.5,.2,-1)))
ex('mountain-climber',mclimb,mode='loop',cam=(-62,9))
def splank(s,dip=0,cop=False):
    """on one forearm, body in one line, chest to the camera"""
    y0=.335; dy=.13*dip*s; sh=np.array([0,y0+.215,0]); th=rad(17.5-7*dip*s) if not cop else rad(4); d=np.array([-cos(th)*1.,-sin(th),0]) ; R=np.stack([np.array([sin(th),-cos(th),0])*-1*-1,np.array([cos(th),sin(th),0]),np.array([0,0,1.])],1); R=np.stack([-np.array([-sin(th),cos(th),0])*-1*-1,np.array([cos(th),sin(th),0]),np.array([0,0,1.])],1); return R
def sidep(s,dip=0,cop=False,legs=None):
    """lying on the left side with the head toward +x; the left forearm is on the floor"""
    Sy=.325; Lt,Ll=.475,.93; Fy=.062 if not cop else .165; tot=Lt+Ll; a0=np.arcsin((Sy-Fy)/tot); Hy=Sy-Lt*np.sin(a0)-(.17*s if dip else 0); al=np.arcsin((Hy-Fy)/Ll); at_a=np.arcsin((Sy-Hy)/Lt); a=al; u=np.array([cos(a),sin(a),0]); f_=np.array([0,0,1.]); x_=np.cross(u,f_); R=np.stack([x_,u,f_],1)   # body axes in the world: left side points down
    p=dict(Rp=R,sp=(0,-deg(at_a-al),0),hd=(0,deg(at_a-al)*.6,0),pel=(0,0,0),leg=dict(fk=(0,-3,0),kn=2,an=-6)); q=settle(p); XX=rig.pose(q)[1]; SL=XX[IX['shL']]; p['pel']=tuple(np.array([.0,.325,0])-SL); return p
def sideplank(slug,mode='hold',dip=0,cop=False,gear=(),cam=(8,8)):
    def f(s):
        p=sidep(s,dip,cop); q=settle(p); XX=rig.pose(q)[1]; SL=XX[IX['shL']]; p['armL']=dict(g=(SL[0]+.02,.038,.33),lat=(-1,0,0) if 0 else (1,0,0) if 0 else (-1,0,0),fd=(0,0,1),e=(.02,-1,.0),curl=.08) ; p['armL']['lat']=(1,0,0); p['armR']=dict(wb=('pelvis',(.176,.075,.035),(-.25,-1,.10),(-.45,-.1,1.)),e=(1.,.12,-.55),curl=.30)
        if cop: p.pop('leg',None); p['legR']=dict(fk=(2,1,0),kn=4,an=-10); p['legL']=dict(fk=(1,-1,0),kn=4,an=-10)
        return p
    return ex(slug,f,*gear,mode=mode,cam=cam)
sideplank('side-plank'); sideplank('side-plank-hip-dip','rep',1); sideplank('copenhagen-plank','hold',0,True); 
_c=BOOK['copenhagen-plank'].solve(0); _f=_c.bone('ftR'); BOOK['copenhagen-plank'].gear.append((fixed((_f[0]+.02,0,_f[2])),G.bench_flat(.9).done()))
def pjk(u): return pjack((1-np.cos(2*np.pi*u))/2)
# ---------------------------------------------------------------- face down
def prone(up_=0,legup=0,hd=-4,**k): return up(dict(pel=(0,.105,-.05),rp=(90,0,0),sp=(-up_,0,0),hd=(hd,0,0),leg=dict(fk=(3-legup,3,0),kn=3,an=-54)),**k)
def sman(s,al=(168,64)): p=prone(8+18*s,15*s,-8-2*s); S_=shoulders(p); a=float(np.arcsin((.045-S_[1])/.585)); a=a+(rad(24)-a)*s; t=rad(9); return up(p,arm=dict(g=(.20+.585*np.sin(t)*np.cos(a),S_[1]+.585*np.sin(a),S_[2]+.585*np.cos(t)*np.cos(a)),lat=(.9,-.35*s,-.1),fd=(.1,np.sin(a),np.cos(a)),e=(.6,.5-.5*s,-.3),curl=.05))
ex('superman',sman,cam=(-64,9)); ex('superman-hold',lambda s:sman(.94+.06*s),mode='hold',cam=(-64,9))
def snow(s): p=prone(16,6,-6); S_=shoulders(p); t=rad(14+150*s); r=.585; return up(p,arm=dict(g=(.21+r*sin(t),.20+.0*s,S_[2]-r*cos(t)),lat=tuple(nrm(np.array([cos(t),0,sin(t)]))),fd=(sin(t),0,-cos(t)),e=(cos(t)*.2+.3,.9,.0) if 0 else (.4,.9,-.2),curl=.05))
ex('reverse-snow-angel',snow,cam=(-34,26))
def pr(ab,pl,slug,lat):
    def f(s): p=prone(10+8*s,2,-8); S_=shoulders(p); d=np.array([sin(rad(ab)),0,cos(rad(ab))]); r=.585; g=np.array([.21,.0,S_[2]])+d*r; g[1]=.045+.26*s; return up(p,arm=dict(g=tuple(g),lat=lat,fd=tuple(d+np.array([0,.1*s,0])),e=(.2,-.2 if 0 else .6,-1),curl=.15,cl=(0,-10*s)))
    return ex(slug,f,cam=(-34,18))
pr(88,0,'prone-t-raise',(0,-1,0) if 0 else (0,-.9,-.4)); pr(32,0,'prone-y-raise',(.4,-.9,0))
# back extension bench, reverse hyper
def hyper(s,rounded=False,glute=False):
    a=100-62*s; h=.97; legd=45; Hp=np.array([0,h+.13,.03]); p=dict(pel=tuple(Hp),rp=(42+68*(1-s)*1.0,0,0),sp=(12*(1-s)+(18 if glute else 0),0,0),hd=(-6 if not glute else 12,0,0)); L_=.905; d=np.array([0,-sin(rad(47)),-cos(rad(47))]); F_=Hp+d*L_+np.array([0,0,0]); R=Rx(45); p['leg']=dict(k=(.05,.2,1)); 
    for sd,sx in(('L',1),('R',-1)): p['leg'+sd]=dict(f=((sx*.12,F_[1],F_[2]),R,R),k=(sx*.05,.3,1))
    del p['leg']; return up(p,arm=dict(wb=('sp5',(.085,.02,.150),(-.5,-1,.0),(-1,.7,.1)),e=(.7,-1,.1),curl=.12))
_e=hyper(0); _F=np.array(_e['legL']['f'][0]); 
HYB=many(at(box((-.17,-.065,-.16),(.17,0,.14),G.PAD,.07),(0,1.03,.10),Rx(-45) if 0 else Rx(43)),at(box((-.22,-.03,-.18),(.22,0,.16),62,.08),(_F*[0,1,1]+np.array([0,-.075,.055])),Rx(45)),rod((-.22,_F[1]+.05,_F[2]-.075),(.22,_F[1]+.05,_F[2]-.075),.042,G.PAD,12,.06),rod((0,.04,.30),(0,.97,.10),.026,G.FRAME,8,.1),rod((0,_F[1]-.12,_F[2]+.06),(0,.62,.16),.024,G.FRAME,8,.1),rod((0,.04,_F[2]-.02),(0,_F[1]-.10,_F[2]+.04),.024,G.FRAME,8,.1),box((-.03,0,_F[2]-.05),(.03,.045,.34),G.FRAME,.12),box((-.24,0,.28),(.24,.045,.34),G.FRAME,.12),box((-.24,0,_F[2]-.08),(.24,.045,_F[2]-.02),G.FRAME,.12))
ex('back-extension',lambda s:hyper(s),(fixed(),HYB),cam=(-64,8)); ex('glute-focused-back-extension',lambda s:hyper(s,glute=True),(fixed(),HYB),cam=(-64,8))
def rhyp(s): return dict(pel=(0,.965,-.16),rp=(90,0,0),sp=(-2,0,0),hd=(-8,0,0),leg=dict(fk=(84-90*s,3,0),kn=6,an=12-30*s),arm=dict(g=(.26,.90,.42),lat=(0,-.2,-1) if 0 else (1,0,0),e=(1,-.2,-.5),we=0,curl=.95))
ex('reverse-hyperextension',rhyp,(fixed(),many(at(G.padbox(.40,.86),(0,.86,.24)),*[rod((sx*.17,.04,z),(sx*.17,.80,z*.8+.05),.026,G.FRAME,8,.1) for sx in(-1,1) for z in(-.10,.60)],*[box((sx*.17-.03,0,-.22),(sx*.17+.03,.045,.72),G.FRAME,.12) for sx in(-1,1)],rod((-.32,.90,.42),(-.20,.88,.42),.016,G.STEEL,8,.04),rod((.20,.88,.42),(.32,.90,.42),.016,G.STEEL,8,.04))),cam=(-64,8))
def abw(s):
    K_=np.array([0,.058,-.55]); th=62-50*s; d=np.array([0,sin(rad(th)),cos(rad(th))]); p=dict(pel=tuple(K_+d*.462),rp=(98-th+4*s-8*(1-s)*-1,0,0),sp=(16-14*s,0,0),hd=(-8,0,0),leg=dict(fk=(8+ (98-th+4*s+8*(1-s)) - (90-th) -8,2,0),kn=88,an=-52)); p['leg']['fk']=(p['rp'][0]-(90-th),2,0); p['leg']['kn']=th+2; S_=shoulders(p); y=.105; r=.60; dz=np.sqrt(max(1e-6,r*r-(S_[1]-y)**2)); p['wy']=(0,y,S_[2]+dz*(.60+.40*s) if 0 else S_[2]+dz); return up(p,arm=dict(g=(.125,y,p['wy'][2]),lat=(1,0,0),e=(.5,.3,-.4),we=0,curl=.95))
ex('ab-wheel',abw,((lambda c:(Rx(deg(c.p['wy'][2]/.10)),np.array(c.p['wy']))),G.wheel()),cam=(-64,8))
def dragon(s):
    a=62*(1-s); p=dict(rp=(-90-a,0,0),sp=(0,0,0),hd=(10+a*.9,0,0),pel=(0,.1,0),leg=dict(fk=(0,1,0),kn=2,an=-38)); p=lay(p,(G.BH+.158,-.36)); return up(p,arm=dict(g=(.150,G.BH+.06,-.60),lat=(0,.4,-1) if 0 else (0,1,.2),e=(.8,.7,.3),we=0,curl=.9))
ex('dragon-flag',dragon,FB,cam=(-62,8))
def lsit(s): p=dict(pel=(0,.5,0),rp=(2,0,0),sp=(4,0,0),hd=(0,0,0),leg=dict(fk=(88+.6*s,2,0),kn=2,an=-30)); S_=shoulders(p); p['pel']=(0,.5+.12+.605-S_[1],0); return up(p,arm=dict(g=(.24,.12,S_[2]+.02),lat=(0,0,-1),e=(.3,.1,-1),we=0,curl=.95,cl=(-7,0)))
ex('l-sit-hold',lsit,(fixed((0,0,.02)),G.paral(.12)),mode='hold',cam=(-60,8))
print(len(BOOK))
