from moves_pull import *
# ---------------------------------------------------------------- bent-over rows
def bent(lean=66,y=.90,z=-.19,x=.14,yaw=10,hd=-22,**k): return hinge(y,z,lean,x,yaw,hd=hd,**k)
def brow(slug,*g,P=None,w=.30,o=1,kind='bar',lat=(1,0,0),lift=.36,back=.10,e=(.55,.4,-.75),cam=(-54,9),start=.625,x1=None,cl=(6,-8),**k):
    P=P or bent(); S_=shoulders(P)
    def f(s):
        b=np.array([0,S_[1]-start+lift*s,S_[2]-.02-back*s])
        if kind=='bar': return up(P,bar=tuple(b),hold=dict(w=w,o=o,e=e,we=0,cl=(0,cl[0]*(1-s)+cl[1]*s)))
        xx=w if x1 is None else w+(x1-w)*s; return up(P,arm=dict(g=(xx,b[1],b[2]),lat=mix(lat[0],lat[1],s) if isinstance(lat[0],tuple) else lat,e=e,we=0,curl=.95,cl=(0,cl[0]*(1-s)+cl[1]*s)))
    return ex(slug,f,*g,cam=cam,**k)
brow('barbell-row',('bar',BB),P=bent(62)); brow('dumbbell-bent-over-row',*DBL,P=bent(62),kind='db',w=.24,lat=(0,0,-1),e=(.35,.4,-1)); 
def pend(s): return s
P8=bent(82,.90,-.235,hd=-26); S8=shoulders(P8); brow('pendlay-row',('bar',BB),P=P8,start=S8[1]-.218,lift=.36); brow('barbell-rear-delt-row',('bar',BB),P=bent(80,.88,-.20,hd=-24),w=.44,e=(1,.5,-.1),back=-.02,lift=.38); brow('smith-rear-delt-row',('bar',smithbar()),P=bent(80,.88,-.20,hd=-24),w=.44,e=(1,.5,-.1),back=0.,lift=.38,cam=(-46,9)); BOOK['smith-rear-delt-row'].gear.append((fixed((0,0,BOOK['smith-rear-delt-row'].solve(.5).p['bar'][2])),RAIL(.70,1.40).done()))
TWL=lambda c:(np.eye(3),(c.grip('L')+c.grip('R'))/2)
def onearmrow(s):
    p=dict(pel=(.02,.925,-.18),rp=(78,0,0),sp=(-2,0,0),hd=(-24,0,0),legL=dict(x=.20,z=-.09,yaw=6,k=(.2,.4,1)),legR=dict(fk=(82,4,0),kn=96,an=-54)); S_=shoulders(p); 
    return up(p,armL=dict(g=(.25-.02*s,S_[1]-.63+.38*s,S_[2]-.02-.13*s),lat=(0,0,-1),e=(.3,.5,-1),we=0,curl=.95,cl=(0,6-14*s)),armR=dict(g=(-.20,.480,S_[2]-.02),lat=(-1,0,0),fd=(0,0,1),e=(-.4,.1,-1),curl=.06))
ex('one-arm-dumbbell-row',onearmrow,DBL[0],(fixed((-.17,0,.18)),G.bench_flat(1.18)),cam=(-52,9))
def csr(s):
    P=dict(pel=(0,.80,-.30),rp=(52,0,0),sp=(0,0,0),hd=(-12,0,0),leg=dict(x=.20,z=-.62,yaw=8,heel=34,k=(.15,.1,1))); S_=shoulders(P); return up(P,arm=dict(g=(.27-.03*s,S_[1]-.62+.36*s,S_[2]-.02-.16*s),lat=(.15,0,-1),e=(.5,.4,-.9),we=0,curl=.95,cl=(0,6-14*s)))
_i=G.bench_inc(38); ex('chest-supported-row',csr,*DBL,(fixed((0,.0,-.34),Ry(180)),many(at(at(G.padbox(.28,.84),(0,0,-.42)),(0,.72,.0),Rx(38)),G.feet(-.62),G.feet(.10),rod((0,.04,-.60),(0,1.02,-.52),.024,G.FRAME,8,.1),rod((0,.04,.08),(0,.70,-.04),.024,G.FRAME,8,.1),box((-.03,0,-.62),(.03,.045,.10),G.FRAME,.13))),cam=(-56,9))
# landmine rows
def tbar(s): 
    P=bent(58,.88,-.16,.20,12); S_=shoulders(P); return up(P,arm=dict(g=(.045,S_[1]-.62+.34*s,S_[2]+.02-.02*s),lat=(0,0,-1),e=(.6,.3,-1),we=0,curl=.95,cl=(0,6-14*s)))
def pivot(p0,off=(0,0,0),sd=None):
    p0=np.array(p0,float); return lambda c:(minrot((0,0,1),nrm(((c.grip('L')+c.grip('R'))/2 if sd is None else c.grip(sd))+np.array(off)-p0)),p0)
_h0=(lambda c:(c.grip('L')+c.grip('R'))/2)(BOOK.setdefault('_x',Ex('_x',tbar)).solve(0)); del BOOK['_x']
ex('t-bar-row',tbar,(pivot((0,.03,-1.42),(0,-.035,0)),G.lever(2.12,.20)),(lambda c:((np.eye(3)),(c.grip('L')+c.grip('R'))/2+np.array([0,-.035,0])),many(rod((-.05,.035,-.09),(-.05,.035,.09),.0155,96,7,.04),rod((.05,.035,-.09),(.05,.035,.09),.0155,96,7,.04))),cam=(-62,9))
def meadow(s):
    P=dict(pel=(0,.84,-.10),rp=(66,0,0),sp=(-2,0,0),hd=(-20,0,0),legL=dict(x=.12,z=-.34,yaw=4,heel=14,k=(.1,.3,1)),legR=dict(x=.12,z=.26,yaw=10,k=(-.15,.3,1))); S_=shoulders(P); return up(P,armL=dict(g=(.27,S_[1]-.62+.36*s,S_[2]-.0-.10*s),lat=(1,0,-.1),e=(.8,.5,-.5),we=0,curl=.95,cl=(0,6-14*s)),armR=dict(wb=('tkR',(.06,-.20,.115),(-1,0,0),(-.2,-1,0)),e=(.6,-.1,-.6),eb=0,curl=.3))
ex('meadows-row',meadow,(pivot((.30,.03,-1.55),(0,0,0),'L'),G.lever(2.05,.18)),cam=(-46,10))
# towel and doorway rows: lean back, pull the body to the frame
def leanrow(slug,*g,y=1.08,x=.10,lat=(0,-1,0),d=.62,cam=(-60,8),th=(66,82),fz=.42,links=(),w2=None,e=(.4,-.8,-.4),**k):
    def f(s):
        t=th[0]+(th[1]-th[0])*s; dd=np.array([0,sin(rad(t)),-cos(rad(t))]); A_=np.array([0,.085,fz]); p=dict(pel=tuple(A_+dd*.905),rp=(-(90-t),0,0),sp=(0,0,0),hd=(4,0,0),leg=dict(x=.12,z=fz,yaw=6,toe=12*(1-s),k=(.05,.3,1))); return up(p,arm=dict(g=(x,y,fz+.18),lat=lat,e=e,we=0,curl=.95,cl=(0,6-12*s)))
    return ex(slug,f,*g,cam=cam,links=links,**k)
def doorf(z,h=2.05): return many(box((-.50,0,z-.05),(-.40,h,z+.05),52,.12),box((.40,0,z-.05),(.50,h,z+.05),52,.12),box((-.50,h,z-.05),(.50,h+.09,z+.05),52,.12))
leanrow('doorway-row',(fixed(),doorf(.60)),y=1.12,x=.385,lat=(-.0,-1,.0),e=(.8,-.7,-.3)); 
leanrow('towel-row',(fixed(),many(box((-.42,0,.95),(.42,2.0,.99),46,.13),rod((.0,1.12,.93),(.0,1.12,1.02),.02,G.STEEL,8,.03))),y=1.12,x=.055,lat=(0,-1,0),links=[(.0085,96,(lambda sd:lambda c:[(0,1.12,.93),c.grip(sd),c.grip(sd)+np.array([0,-.20,-.0])])(sd)) for sd in'LR'],cam=(-56,8))
# ---------------------------------------------------------------- pulldowns and seated rows
SEATL=dict(pel=(0,.585,-.06),rp=(-6,0,0),sp=(2,0,0),hd=(-4,0,0),leg=dict(x=.16,z=.30,yaw=10,k=(.2,1,.3)))
LATF=many(at(G.padbox(.34,.34),(0,.48,-.06)),rod((0,.04,-.04),(0,.42,-.05),.026,G.FRAME,8,.1),rod((-.24,.735,.20),(.24,.735,.20),.046,G.PAD,12,.06),rod((0,.42,.10),(0,.72,.20),.018,G.FRAME,7,.06),box((-.03,0,-.24),(.03,.045,.70),G.FRAME,.12),box((-.24,0,-.27),(.24,.045,-.21),G.FRAME,.12),at(G.column(2.12,.17),(0,0,.72)),box((-.025,2.12,.10),(.025,2.17,.72),G.FRAME,.12),at(disc((0,0,0),(1,0,0),.045,.026,96,18,rings=(.35,)),(0,2.08,.12)))
LTOP=np.array([0,2.06,.10])
def pdown(slug,bar,w=.44,o=1,lat=None,y0=1.70,y1=1.13,z0=.10,z1=.13,e=(.8,-1,-.25),cam=(-46,7),P=SEATL,lean=(0,-10),dy=0,P_=None,off=(0,0,0),kind='bar',**k):
    def f(s):
        p=up(P,rp=(P['rp'][0]+lean[0]+(lean[1]-lean[0])*s,0,0)); b=(0,y0+(y1-y0)*s,z0+(z1-z0)*s); return up(p,bar=b,hold=dict(w=w,o=o,e=e,we=0,cl=(6-10*s,-4*s),dy=dy,**({} if lat is None else dict(lat=lat))))
    return ex(slug,f,(fixed(),LATF),('bar',bar),links=[(.005,96,lambda c:[LTOP,np.array(c.p['bar'])+np.array(off)])],cam=cam,**k)
VBAR=many(tube([(-.055,0,-.06),(-.055,0,.05),(0,.10,.0)],.0036,G.STEEL,7),tube([(.055,0,-.06),(.055,0,.05),(0,.10,.0)],.0036,G.STEEL,7))
pdown('lat-pulldown',G.latbar(.50)); pdown('wide-grip-lat-pulldown',G.latbar(.56),w=.54,y0=1.67,e=(1,-1,-.1)); pdown('reverse-grip-lat-pulldown',G.latbar(.50),w=.20,o=-1,e=(.3,-1,.2)); pdown('close-grip-lat-pulldown',VBAR,w=.055,lat=(0,0,-1),y0=1.68,y1=1.12,e=(.45,-1,.1),off=(0,.10,0))
def bpd(s): 
    p=dict(pel=(0,.525,-.05),rp=(-2-6*s,0,0),sp=(0,0,0),hd=(-4,0,0),leg=dict(fk=(6,5,0),kn=100.5+6*s,an=-52)); S_=shoulders(p); return up(p,arm=dict(g=(.18+.13*s,S_[1]+.60-.56*s,.12),lat=(1,0,0),e=(1,-1,-.1),we=0,curl=.95,cl=(6-10*s,0)))
KNEEL=dict(fk=(4,5,0),kn=94,an=-62)
ex('banded-lat-pulldown',lambda s:gnd(bpd(s)) if 0 else bpd(s),HBB:=(fixed((0,2.0,.16)),G.pullbar(.45)),links=[(.0080,96,(lambda sd,x:lambda c:[(x,2.0,.16),c.grip(sd)])(sd,x)) for sd,x in(('L',.06),('R',-.06))],cam=(-38,7))
SROW=dict(pel=(0,.445,-.12),rp=(-3,0,0),sp=(3,0,0),hd=(0,0,0),leg=dict(x=.13,z=.60,y=.10,yaw=4,toe=24,k=(.15,1,.4)))
SRF=many(at(G.padbox(.34,.62),(0,.34,-.16)),rod((0,.04,-.16),(0,.28,-.16),.026,G.FRAME,8,.1),box((-.03,0,-.42),(.03,.045,1.12),G.FRAME,.12),box((-.24,0,-.45),(.24,.045,-.39),G.FRAME,.12),at(box((-.24,-.16,-.018),(.24,.14,.018),62,.08),(0,.20,.80),Rx(24)),at(G.column(1.9,.17),(0,0,1.18)),at(disc((0,0,0),(1,0,0),.045,.026,96,18,rings=(.35,)),(0,.64,1.02)))
def srow(slug,bar,w=.055,lat=(0,-.25,-1) if 0 else (0,0,-1),kind=1,lean=(16,-4),e=(.35,-.7,-1),one=False,top=(0,.64,.98),cam=(-62,8),off=(0,0,0),**k):
    def f(s):
        p=up(SROW,rp=(lean[0]+(lean[1]-lean[0])*s,0,0),hd=(-(lean[0]+(lean[1]-lean[0])*s)*.5,0,0)); b=np.array([0,.80,.60-.42*s])
        if one: return up(p,armL=dict(g=(.10+.08*s,b[1],b[2]),lat=(-.2+.2*s,-1+.3*s,-.2-.7*s),e=e,we=0,curl=.95,cl=(0,10-16*s)),armR=dict(wb=('tkR',(.02,-.24,.10),(-1,0,0),(-.1,-1,0)),e=(.6,-.1,-.6),eb=0,curl=.25))
        return up(p,bar=tuple(b),hold=dict(w=w,lat=lat,e=e,we=0,cl=(0,10-16*s)))
    return ex(slug,f,(fixed(),SRF),*([('L',HND)] if one else [('bar',bar)]),links=[(.005,96,(lambda c:[np.array(top),c.grip('L')+np.array([0,0,.03])]) if one else (lambda c:[np.array(top),np.array(c.p['bar'])+np.array(off)]))],cam=cam,**k)
VB2=many(tube([(-.055,0,-.055),(-.055,0,.055),(0,0,.12)],.0036,G.STEEL,7),tube([(.055,0,-.055),(.055,0,.055),(0,0,.12)],.0036,G.STEEL,7)); srow('seated-row',VB2,off=(0,0,.12)); srow('single-arm-cable-row',None,one=True)
def bandrow(s): 
    p=dict(pel=(0,.118,-.10),rp=(6-10*s,0,0),sp=(8-4*s,0,0),hd=(-6,0,0),leg=dict(x=.09,z=.79,yaw=2,toe=60,k=(.05,1,.3))); S_=shoulders(p); return up(p,arm=dict(g=(.10+.13*s,.42+.03*s,.44-.36*s),lat=(0,-1+.5*s,-.3-.6*s),e=(.35,-.7,-1),we=0,curl=.95,cl=(0,10-16*s)))
ex('banded-row',bandrow,links=[(.0080,96,(lambda sd,sx:lambda c:[c.bone('to'+sd,(sx*.035,-.050,.0)),c.grip(sd)])(sd,sx)) for sd,sx in(('L',1),('R',-1))]+[(.0080,96,lambda c:[c.bone('toL',(.035,-.050,.0)),c.bone('toR',(-.035,-.050,.0))])],cam=(-60,9))
print(len(BOOK))
