from moves_over import *
# ---------------------------------------------------------------- dips
def dip(slug,*g,y=1.30,x=.29,top=.0,bot=.27,lean=(6,24),legs=dict(fk=(-6,2,0),kn=62,an=-30),e=(.35,.1,-1),cam=(-52,7),lat=(0,0,-1),fn=None,gear=None,x1=None,**k):
    def f(s):
        le=lean[0]+(lean[1]-lean[0])*s; S_y=y+.600-bot*s*1.0-(0 if s>0 else 0); p=dict(pel=(0,1.0,0),rp=(le,0,0),sp=(2,0,0),hd=(-le*.5,0,0),leg=dict(legs)); S_=shoulders(p); p['pel']=(0,1.0+S_y-S_[1],-S_[2]+.02+.05*s); xx=x if x1 is None else x+(x1-x)*s; p=up(p,arm=dict(g=(xx,y,0),lat=lat,e=e,we=0,curl=.95,cl=(-6*(1-s),0))); return fn(p,s) if fn else p
    return ex(slug,f,*g,*([(fixed(),G.dipbars(y,x))] if gear is None else gear),cam=cam,**k)
dip('chest-dip',lean=(12,34)); dip('negative-dip'); 
BELT=lambda r=.17,d=.50:((lambda c:(I3,c.bone('pelvis')+np.array([0,-d,.10]))),at(G.plate(r,.05),(0,0,0),Ry(90)))
def chain(d=.50,r=.17): return [(.005,60,lambda c,s=s:[c.bone('pelvis',(s*.15,.02,.06)),c.bone('pelvis')+np.array([0,-d+r*.2,.10])]) for s in(-1,1)]
dip('weighted-dip',BELT(),links=chain()); 
PADK=lambda c:(I3,(c.bone('caL')+c.bone('caR'))/2+np.array([0,-.10,-.02]))
dip('assisted-dip',(PADK,many(box((-.22,-.06,-.22),(.22,0,.16),G.PAD,.08),rod((0,-.06,.0),(0,-.50,.0),.02,G.STEEL,8,.08))),legs=dict(fk=(0,4,0),kn=88,an=-25),lean=(4,16)); BOOK['assisted-dip'].gear.append((fixed((0,0,.44)),G.column(1.95,.16).done()))
def scapd(p,s): p=dict(p); p['pel']=(0,p['pel'][1],p['pel'][2]); a=dict(p['arm']); a['cl']=(-8+22*s,0); a['auto']=0; p['arm']=a; return p
dip('scapula-dips',bot=.075,lean=(4,4),fn=scapd); 
dip('parallel-bar-support-hold',bot=.004,lean=(3,3),mode='hold',legs=dict(fk=(2,1,0),kn=4,an=-35))
# bench dip
def bdip(slug,*g,bh=.445,fz=.80,kn=False,cam=(-66,8),lap=None,**k):
    def f(s):
        y=bh+.60-.30*s; p=dict(pel=(0,1,0),rp=(-6+4*s,0,0),sp=(3,0,0),hd=(4,0,0),leg=dict(x=.10,z=fz,yaw=4,toe=34 if fz>.7 else 0,k=(.05,1,.2))); S_=shoulders(p); p['pel']=(0,1+y-S_[1],-S_[2]+.10+.02*s); return up(p,arm=dict(g=(.23,bh+.034,-.01),lat=(1,0,0) if 0 else (1,0,0),fd=(.1,-.25,1),e=(.35,.1,-1),curl=.45))
    return ex(slug,f,*g,cam=cam,**k)
BHX=(fixed((0,0,-.10),Ry(90)),G.bench_flat(1.0)); bdip('bench-dip',BHX,(fixed((0,0,.98),Ry(90)),many(at(G.padbox(.28,1.0),(0,.445,0)),G.feet(-.36),G.feet(.36),G.post(-.36,.39),G.post(.36,.39)))); 
def bdf(s,lap=False): p=BOOK['_bd'].f(s); return p
def bdraise(s): 
    p=BOOK['bench-dip'].f0(s); return p
b_=BOOK['bench-dip']; b_.f0=b_.f; b_.f=lambda s:up(b_.f0(s),leg=dict(x=.10,z=.92,y=.445,yaw=3,toe=30,k=(.03,1,.2)))
bdip('weighted-bench-dip',BHX,(fixed((0,0,1.04),Ry(90)),many(at(G.padbox(.28,1.0),(0,.445,0)),G.feet(-.36),G.feet(.36),G.post(-.36,.39),G.post(.36,.39))),((lambda c:(np.eye(3),(c.bone('tkL')+c.bone('tkR'))/2+np.array([0,.10,.17]))),at(G.plate(.19,.045),(0,0,0),Rz(90)))); w_=BOOK['weighted-bench-dip']; w_.f0=w_.f; w_.f=lambda s:up(w_.f0(s),leg=dict(x=.10,z=.92,y=.445,yaw=3,toe=30,k=(.03,1,.2)))
bdip('chair-dip',(fixed((0,0,-.168)),G.chair()),bh=.455,fz=.66)
# ---------------------------------------------------------------- press machines: a seat, a stack behind, two arms
def mseat(back=.72,ba=6,w=.36,h=.47): return many(at(G.padbox(w,.42),(0,h,.04),Rx(-3)),at(box((-w/2,0,-.065),(w/2,back,0),G.PAD,.075),(0,h+.02,-.155),Rx(-ba)),box((-.03,0,-.52),(.03,.045,.34),G.FRAME,.12),box((-.26,0,.28),(.26,.045,.34),G.FRAME,.12),box((-.26,0,-.55),(.26,.045,-.49),G.FRAME,.12),rod((0,.04,.12),(0,h-.06,.10),.028,G.FRAME,8,.1),rod((0,.04,-.50),(0,1.30,-.36),.026,G.FRAME,8,.1),rod((0,.86,-.40),(0,.86,-.24),.02,G.FRAME,7,.06))
SEATP=dict(pel=(0,.575,-.03),rp=(-5,0,0),sp=(3,0,0),hd=(3,0,0),leg=dict(x=.19,z=.42,yaw=14,k=(.3,1,.4)))
HND=rod((-.075,0,0),(.075,0,0),.0165,96,8,.03)
def mpress(slug,g0,g1,piv,lat=(1,0,0),e=(1,-.35,-.2),P=SEATP,cam=(-52,9),gear=None,we=0,mid=None,upgrip=None,**k):
    """handles on two arms that turn about a pivot"""
    piv=np.array(piv,float)
    def f(s):
        a,b=np.array(g0,float),np.array(g1,float); c=a+(b-a)*s
        if mid is not None: c=c+np.array(mid,float)*4*s*(1-s)
        return up(P,arm=dict(g=tuple(c),lat=lat,e=e,we=we,curl=.95))
    L_=[(.0155,G.FRAME,(lambda sx:lambda c:[piv*[sx,1,1],c.grip('L' if sx>0 else 'R')+np.array([sx*.085,0,0])] if lat[0]>.7 else [piv*[sx,1,1],c.grip('L' if sx>0 else 'R')+np.array([sx*.0,0,-.0])-np.array(lat)*[sx,1,1]*.085])(sx)) for sx in(1,-1)]
    return ex(slug,f,*(gear or [(fixed(),mseat())]),('L',HND),('R',HND),links=L_,cam=cam,**k)
TOPB=many(rod((-.42,1.62,-.42),(.42,1.62,-.42),.022,G.FRAME,8,.08),rod((0,1.28,-.36),(0,1.62,-.42),.024,G.FRAME,8,.08))
def pm(slug,g0,g1,**k): mpress(slug,g0,g1,(.40,1.62,-.42),gear=[(fixed(),many(mseat(),TOPB))],**k)
pm('machine-chest-press',(.30,.995,.16),(.24,.995,.56)); pm('incline-chest-press-machine',(.30,1.06,.17),(.24,1.33,.52),e=(1,-.7,-.1)); pm('decline-chest-press-machine',(.30,.92,.17),(.24,.78,.55),e=(1,-.1,-.4))
mpress('machine-shoulder-press',(.36,1.13,.05),(.27,1.60,.02),(.44,1.05,-.50),e=(1,-1,.1),gear=[(fixed(),many(mseat(.80,4),rod((-.44,1.05,-.50),(.44,1.05,-.50),.022,G.FRAME,8,.08)))],cam=(-42,8))
def pec(s): 
    t=rad(4+80*s); S_=np.array([.235,.965,-.02]); return up(SEATP,arm=dict(g=(.235+.50*cos(t)*1.0-.03*s,1.02,.02+.50*sin(t)),lat=(0,-1,0),e=(1,-.35,-.25),we=0,curl=.9))
VH=rod((-.085,0,0),(.085,0,0),.0165,96,8,.03)
ex('pec-deck',pec,(fixed(),many(mseat(),rod((0,1.28,-.36),(0,1.78,-.30),.024,G.FRAME,8,.08),rod((-.30,1.78,-.12),(.30,1.78,-.12),.022,G.FRAME,8,.08),rod((0,1.78,-.32),(0,1.78,-.12),.022,G.FRAME,8,.08))),('L',VH),('R',VH),links=[(.0155,G.FRAME,(lambda sx,sd:lambda c:[np.array([sx*.27,1.78,-.12]),np.array([0,1.78,0])+(c.grip(sd)*[1,0,1]*[1,1,1]),c.grip(sd)+np.array([0,.085,0])])(sx,sd)) for sx,sd in((1,'L'),(-1,'R'))],cam=(-32,12))
# facing the pad
SEATF=dict(pel=(0,.575,-.02),rp=(3,0,0),sp=(2,0,0),hd=(2,0,0),leg=dict(x=.21,z=.36,yaw=18,k=(.4,1,.3)))
def fseat(py0=.86,py1=1.26,pz=.155,post_=True): return many(at(G.padbox(.32,.34),(0,.47,-.03)),box((-.13,py0,pz),(.13,py1,pz+.055),G.PAD,.07),box((-.03,0,-.30),(.03,.045,.62),G.FRAME,.12),box((-.24,0,-.32),(.24,.045,-.26),G.FRAME,.12),rod((0,.04,-.02),(0,.41,-.03),.026,G.FRAME,8,.1),rod((0,.04,.44),(0,py1+.02,.30),.026,G.FRAME,8,.1),rod((0,(py0+py1)/2,.32),(0,(py0+py1)/2,pz+.05),.018,G.FRAME,7,.06))
def rpec(s): t=rad(84-88*s); return up(SEATF,arm=dict(g=(.22+.53*cos(t),1.10,.02+.53*sin(t)),lat=(0,-1,0),e=(1,-.3,-.2),we=0,curl=.9))
ex('reverse-pec-deck',rpec,(fixed(),many(fseat(),rod((0,1.26,.30),(0,1.80,.22),.024,G.FRAME,8,.08),rod((-.26,1.80,.16),(.26,1.80,.16),.022,G.FRAME,8,.08))),('L',VH),('R',VH),links=[(.0155,G.FRAME,(lambda sx,sd:lambda c:[np.array([sx*.24,1.80,.16]),c.grip(sd)*[1,0,1]+np.array([0,1.80,0]),c.grip(sd)+np.array([0,.085,0])])(sx,sd)) for sx,sd in((1,'L'),(-1,'R'))],cam=(-40,14))
def mrow(s): return up(SEATF,rp=(5-6*s,0,0),arm=dict(g=(.22,1.03,.60-.36*s),lat=(0,-.25,-1) if 0 else (0,-1,-.0),e=(.45,-.45,-1),we=0,curl=.95,cl=(0,10-16*s)))
ex('machine-row',mrow,(fixed(),fseat(.80,1.10)),('L',HND),('R',HND),links=[(.0155,G.FRAME,(lambda sx,sd:lambda c:[np.array([sx*.22,.26,.62]),c.grip(sd)+np.array([0,-.085,0])])(sx,sd)) for sx,sd in((1,'L'),(-1,'R'))]+[(.02,G.FRAME,lambda c:[(-.24,.26,.62),(.24,.26,.62)]),(.02,G.FRAME,lambda c:[(0,.03,.58),(0,.26,.62)])],cam=(-58,9))
def mlat(s): t=6+78*s; return up(SEATF,rp=(1,0,0),arm=dict(fk=(t,6,0),el=88,lat=(-.2,.0,-1) if 0 else tuple(nrm((cos(rad(t))*-1,-sin(rad(t))*-1*-1,0)))if 0 else (0,-1,0) if 0 else (-cos(rad(t)),-sin(rad(t)),0),curl=.95))
def lpad(sd):
    sx=1 if sd=='L' else -1
    def f(c): a,b=c.bone('ua'+sd),c.bone('fa'+sd); d=nrm(b-a); n=nrm(np.cross(d,(0,0,1)))*(1 if sx>0 else -1); n=n if n[0]*sx>=-.2 and (n[1]>-.3) else -n; m=a+(b-a)*.80+n*.075; x=np.cross(d,n); return np.stack([n,d,np.cross(n,d)],1),m
    return f
ex('machine-lateral-raise',mlat,(fixed(),fseat(.80,1.20)),(lpad('L'),box((-.03,-.10,-.06),(.03,.08,.06),G.PAD,.05)),(lpad('R'),box((-.03,-.10,-.06),(.03,.08,.06),G.PAD,.05)),links=[(.0155,G.FRAME,(lambda sx,sd:lambda c:[np.array([sx*.20,1.42,.30]),np.array([sx*.20,1.42,.16])*0+np.array([sx*.22,1.42,.12]),lpad(sd)(c)[1]+np.array([sx*.03,0,.05])])(sx,sd)) for sx,sd in((1,'L'),(-1,'R'))]+[(.02,G.FRAME,lambda c:[(-.24,1.42,.30),(.24,1.42,.30)])],cam=(-34,9))
# arm machines
PRS=lambda a=52,h=.99:(fixed((0,0,0)),G.preacher(a,h-.028,.34)); 
PADAT={}; _ax=lambda slug:PADAT[slug][0]
def preach(slug,*g,kind='bar',w=.15,P=None,o=-1,lat=None,b0=22,b1=132,a=45,h=None,one=False,cam=(-58,9),dz=0,**k):
    P=P or dict(pel=(0,.565,-.05),rp=(12,0,0),sp=(4,0,0),hd=(6,0,0),leg=dict(x=.20,z=.36,yaw=14,k=(.35,1,.35))); S_=shoulders(P); ua,fa=rig.arm['L']['l1'],rig.arm['L']['l2']+.07; u=np.array([0,-sin(rad(a)),cos(rad(a))]); S_=S_+np.array([0,.012,.045]); E_=S_+u*ua; c_=S_+u*.33-np.array([0,cos(rad(a)),sin(rad(a))])*.052; PADAT[slug]=(E_,c_,a)
    def f(s):
        b=b0+(b1-b0)*s; d=np.array([0,-sin(rad(a-b)),cos(rad(a-b))]); H_=E_+d*fa; p=dict(P)
        if kind=='bar': return up(p,bar=tuple(H_),hold=dict(w=w,o=o,e=(.35,-1,.35),we=4))
        n=np.cross((1,0,0),d); A_=dict(g=(w,H_[1],H_[2]),lat=lat or (-1,0,0),e=(.35,-1,.35),we=4,curl=.95)
        if lat=='h': A_['lat']=tuple(-np.cross((1,0,0),d)*-1)
        if one: return up(p,armL=A_,armR=dict(g=(-.17,E_[1]-.05,E_[2]+.06),lat=(-.3,-.8,.6),fd=(1,.1,.2),e=(-.6,-1,-.1),curl=.4))
        return up(p,arm=A_)
    return ex(slug,f,*g,(fixed((0,0,0)),G.preacher(a,c_[1],c_[2])),cam=cam,**k)
preach('preacher-curl',('bar',EZ)); preach('dumbbell-preacher-curl',*DBL,kind='db',w=.17); preach('dumbbell-hammer-preacher-curl',*DBL,kind='db',w=.17,lat='h'); preach('dumbbell-one-arm-preacher-curl',DBL[0],kind='db',w=.12,one=True)
preach('machine-biceps-curl',(lambda c:(c.p['Rbar'],np.array(c.p['bar'])),G.shortbar(.26)),w=.16,links=[(.016,G.FRAME,(lambda sx:lambda c:[_ax('machine-biceps-curl')+np.array([sx*.32,0,0]),np.array(c.p['bar'])+np.array([sx*.32,0,0]),np.array(c.p['bar'])+np.array([sx*.24,0,0])])(sx)) for sx in(1,-1)])
preach('machine-triceps-extension',(lambda c:(c.p['Rbar'],np.array(c.p['bar'])),G.shortbar(.26)),w=.14,o=1,b0=118,b1=14,links=[(.016,G.FRAME,(lambda sx:lambda c:[_ax('machine-biceps-curl')+np.array([sx*.32,0,0]),np.array(c.p['bar'])+np.array([sx*.32,0,0]),np.array(c.p['bar'])+np.array([sx*.24,0,0])])(sx)) for sx in(1,-1)])
