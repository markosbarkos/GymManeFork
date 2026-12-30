from moves_cardio import *
# ---------------------------------------------------------------- bikes and other cardio machines
def pedal(u,c,r=.165): return None
def bike(slug,arms='hold',cam=(-66,7)):
    C_=np.array([0,.38,.18]); r=.165; SY=.93
    def f(u):
        p=dict(pel=(0,SY+.085,-.16),rp=(30 if arms=='hold' else 14,0,0),sp=(8,0,0),hd=(-16 if arms=='hold' else -4,0,0)); 
        for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
            t=2*np.pi*(u+ph); P=C_+np.array([sx*.10,r*np.cos(t),r*np.sin(t)]); a=10-16*np.sin(t+.6); R=Rx(a); off=np.array([0,-.080,.105]); A_=P-R@off+np.array([0,.018,0]); p['leg'+sd]=dict(f=(tuple(A_),R,R),k=(sx*.06,.6,1)); p['P'+sd]=tuple(P)
        k=np.cos(2*np.pi*u)
        if arms=='hold': return up(p,arm=dict(g=(.20,1.06,.50),lat=(1,0,-.2),e=(.5,-1,-.2),we=0,curl=.95))
        for sd,sx in(('L',1),('R',-1)): p['arm'+sd]=dict(g=(sx*.27,1.16-.01*k*sx,.40-.14*k*sx),lat=(0,-1,.1) if 0 else (sx*1.,0,0),e=(sx*.5,-1,-.4),we=0,curl=.95)
        return p
    return f,C_
f1,CC_=bike('c'); 
CRK=lambda sd:((lambda c:(np.eye(3),np.array(c.p['P'+sd]))),box((-.045,-.012,-.045),(.045,.012,.045),58,.05))
FRB=many(rod((0,.38,.18),(0,.90,-.17),.022,G.FRAME,8,.08),G.saddle(.930),rod((0,.38,.18),(0,.10,-.42),.024,G.FRAME,8,.08),rod((0,.38,.18),(0,.12,.62),.024,G.FRAME,8,.08),rod((0,.40,.22),(0,1.0,.46),.024,G.FRAME,8,.08),rod((-.26,1.06,.50),(.26,1.06,.50),.016,G.STEEL,8,.05),rod((0,.98,.45),(0,1.06,.50),.018,G.FRAME,7,.05),*[rod((-.26,.03,z),(.26,.03,z),.026,G.FRAME,8,.08) for z in(-.44,.64)],*[rod((0,.03,z),(0,.12,z*.95),.02,G.FRAME,7,.05) for z in(-.44,.64)],disc((0,.32,.50),(1,0,0),.235,.035,IRON_:=62,34,rings=(.84,.25)))
CRW=[(.013,G.STEEL,(lambda sd,sx:lambda c:[CC_+np.array([sx*.045,0,0]),np.array(c.p['P'+sd])*[0,1,1]+np.array([sx*.045,0,0])])(sd,sx)) for sd,sx in(('L',1),('R',-1))]
ex('cycling',f1,(fixed(),FRB),CRK('L'),CRK('R'),links=CRW,mode='loop',cam=(-66,7))
f2,_=bike('a','swing'); FRA=many(rod((0,.38,.18),(0,.90,-.17),.022,G.FRAME,8,.08),G.saddle(.930,w=.092),rod((0,.38,.18),(0,.10,-.42),.024,G.FRAME,8,.08),rod((0,.38,.18),(0,.10,.62),.024,G.FRAME,8,.08),disc((0,.46,.60),(1,0,0),.34,.05,62,40,rings=(.90,.62,.22)),*[rod((-.26,.03,z),(.26,.03,z),.026,G.FRAME,8,.08) for z in(-.44,.70)],rod((0,.03,-.44),(0,.12,-.42),.02,G.FRAME,7,.05),rod((0,.03,.70),(0,.14,.66),.02,G.FRAME,7,.05))
ex('assault-bike',f2,(fixed(),FRA),CRK('L'),CRK('R'),links=CRW+[(.0155,G.STEEL,(lambda sd,sx:lambda c:[np.array([sx*.09,.38,.36]),np.array([sx*.14,.62,.40]),c.grip(sd)*[0,1,1]+np.array([sx*.17,-.0,0]),c.grip(sd)+np.array([sx*.075,0,0])])(sd,sx)) for sd,sx in(('L',1),('R',-1))],mode='loop',cam=(-62,7))
def ellip(u):
    p=dict(pel=(0,1.21+.012*np.cos(4*np.pi*u),-.02),rp=(7,0,6*np.cos(2*np.pi*u)),sp=(2,0,-9*np.cos(2*np.pi*u)),hd=(-3,0,3*np.cos(2*np.pi*u)))
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        t=2*np.pi*(u+ph); z=.02+.24*np.cos(t); y=.24+.085*np.sin(t); a=12*np.sin(t)*-1+4; R=Rx(a); p['leg'+sd]=dict(f=((sx*.11,y+.097,z-.05),R,R),k=(sx*.06,.4,1)); p['P'+sd]=(sx*.11,y,z); w=np.cos(t+np.pi); p['arm'+sd]=dict(g=(sx*.26,1.42,.42+.17*w),lat=(0,-1,.0),e=(sx*.5,-1,-.4),we=0,curl=.95)
    return p
PED=lambda sd:((lambda c:(Rx(4),np.array(c.p['P'+sd]))),box((-.075,-.035,-.16),(.075,0,.20),58,.07))
ELF=many(disc((0,.34,-.62),(1,0,0),.27,.07,62,36,rings=(.86,.3)),box((-.05,.02,-.92),(.05,.07,.86),G.FRAME,.12),*[rod((-.30,.03,z),(.30,.03,z),.028,G.FRAME,8,.08) for z in(-.88,.82)],rod((0,.05,.62),(0,1.36,.66),.028,G.FRAME,8,.09),box((-.10,1.34,.63),(.10,1.50,.68),58,.08))
ex('elliptical',ellip,(fixed(),ELF),PED('L'),PED('R'),links=[(.0155,G.STEEL,(lambda sd,sx:lambda c:[np.array(c.p['P'+sd])+np.array([sx*.05,-.02,.18]),np.array([sx*.17,.30,.66]),np.array([sx*.20,1.02,.62]),c.grip(sd)+np.array([0,-.09,.0]),c.grip(sd)+np.array([0,.07,0])])(sd,sx)) for sd,sx in(('L',1),('R',-1))]+[(.0155,G.FRAME,(lambda sd,sx:lambda c:[np.array(c.p['P'+sd])+np.array([sx*.05,-.02,-.14]),np.array([sx*.05,.34+.20*np.sin(np.arctan2((c.p['P'+sd][1]-.24)/.085,(c.p['P'+sd][2]-.02)/.24)),-.62+.20*(c.p['P'+sd][2]-.02)/.24])])(sd,sx)) for sd,sx in(('L',1),('R',-1))],mode='loop',cam=(-64,7))
def stairs(u):
    """steps come down as the lifter climbs"""
    p=dict(rp=(10,0,3*np.cos(2*np.pi*u)),sp=(2,0,0),hd=(-6,0,0)); rise,run_=.20,.26; ys=[]
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        h=(u+ph)%1
        if h<.62: t=h/.62; y=.62-2*rise*.62*t*(1); z=.18-2*run_*.62*t; pt=30*max(0,(t-.72)/.28)
        else: t=(h-.62)/.38; e_=ease_(t); y0=.62-2*rise*.62; z0=.18-2*run_*.62; y=y0+(.62-y0)*ease_(min(1,t*1.25))+.05*np.sin(np.pi*t); z=z0+(.18-z0)*ease_(t); pt=30*(1-ease_(min(1,t*1.6)))
        footpath(p,sd,sx,z,y,pt,.10,3); ys.append(y)
    p['pel']=(.0,1.375+.022*np.cos(4*np.pi*(u+.02)),-.015); p['u']=u; return up(p,arm=dict(g=(.33,1.40,.30),lat=(.2,0,-1),e=(.6,-1,-.4),we=0,curl=.9))
def stp(k):
    rise,run_=.20,.26
    def f(c): t=(c.p['u']*2+k)%5; return np.eye(3),np.array([0,.62+rise*(1.0-0)-rise*t+.0,.18+run_*1.0-run_*t+.02])
    return f
STEPB=box((-.30,-.20,-.05),(.30,.0,.21),58,.10)
def stairsolid(c): return np.eye(3),np.zeros(3)
SCF=many(*[rod((s*.36,.03,-.42),(s*.36,.80,-.30),.024,G.FRAME,8,.1) for s in(-1,1)],*[rod((s*.36,.03,.62),(s*.36,1.62,.56),.024,G.FRAME,8,.1) for s in(-1,1)],*[tube([(s*.36,.80,-.30),(s*.36,1.16,-.16),(s*.36,1.36,.20),(s*.36,1.44,.56)],.018,G.STEEL,8) for s in(-1,1)],box((-.30,1.52,.50),(.30,1.74,.56),58,.09),*[box((s*.36-.03,0,-.56),(s*.36+.03,.045,.74),G.FRAME,.12) for s in(-1,1)],rod((-.36,1.60,.56),(.36,1.60,.56),.02,G.FRAME,8,.08))
def stepslid(u):
    return None
ex('stair-climber',stairs,(fixed(),SCF),*[((lambda k:lambda c:(np.eye(3),(lambda t:np.array([0,.62+.20*(1.5-t),.18+.26*(1.5-t)+.03]))( (c.p['u']*2+k)%4 )))(k),box((-.30,-.045,-.13),(.30,0,.15),58,.10)) for k in range(4)],mode='loop',cam=(-62,8))
def rowerg(s):
    """catch .. finish"""
    v=ease_(s); lg=min(1,s/.62); lg=lg*lg*(3-2*lg); bk=ease_(min(1,max(0,(s-.30)/.50))); ar=ease_(min(1,max(0,(s-.52)/.48))); sz=-.185-.395*lg; p=dict(pel=(0,.435,sz),rp=(21-45*bk,0,0),sp=(17-11*bk,0,0),hd=(-14+16*bk,0,0)); R=Rx(-46)
    for sd,sx in(('L',1),('R',-1)): p['leg'+sd]=dict(f=((sx*.12,.30,.34),R,R),k=(sx*.22,1,.35))
    S_=shoulders({**p,'leg':None} if 0 else p); hx=np.array([0,.66+.10*ar,S_[2]+.585*cos(rad(8))-.34*ar]); hx[2]=min(hx[2],S_[2]+.575); p['sz']=sz; return up(p,bar=tuple(hx),hold=dict(w=.17,o=1,e=(.5,-.5+.2*ar,-1),we=0,cl=(0,10-16*ar)))
ROW=many(*[rod((s*.05,.03,.90),(s*.05,.50,.92),.018,G.FRAME,8,.07) for s in(-1,1)],box((-.05,.26,-.98),(.05,.32,.86),G.FRAME,.1),rod((-.20,.03,-.94),(.20,.03,-.94),.026,G.FRAME,8,.08),rod((0,.03,-.94),(0,.27,-.90),.022,G.FRAME,8,.08),rod((-.24,.03,.90),(.24,.03,.90),.026,G.FRAME,8,.08),disc((0,.50,.92),(1,0,0),.29,.09,62,38,rings=(.88,.60,.2)),rod((0,.60,.80),(0,1.06,.62),.018,G.FRAME,8,.07),box((-.10,1.02,.57),(.10,1.16,.61),58,.07),at(box((-.24,-.16,-.015),(.24,.13,.015),62,.08),(0,.256,.454),Rx(44)))
ex('rowing',rowerg,(fixed(),ROW),((lambda c:(np.eye(3),np.array([0,.335,c.p['sz']]))),box((-.14,-.03,-.13),(.14,0,.13),G.PAD,.07)),('bar',G.shortbar(.24)),links=[(.005,96,lambda c:[(0,.56,.78),np.array(c.p['bar'])])],cam=(-66,8))
def ski(s):
    v=s; P=dict(pel=(0,1.00-.20*v,.0-.16*v),rp=(6+42*v,0,0),sp=(4+16*v,0,0),hd=(-4-12*v,0,0),leg=dict(x=.15,z=0,yaw=8,k=(.2,.3,1))); S_=shoulders(P); th=rad(143-167*s); r=.575-.155*np.sin(np.pi*s); H_=S_+np.array([0,-cos(th)*r,sin(th)*r]); return up(P,arm=dict(g=(.20,H_[1],H_[2]),lat=(1,0,-.1),e=(.7,-.5,-.8),we=0,curl=.95))
SKI=many(box((-.10,.10,.98),(.10,2.06,1.06),58,.12),disc((0,.62,.93),(0,0,1),.24,.07,62,36,rings=(.86,.55,.2)),box((-.36,0,-.30),(.36,.035,1.10),52,.13),rod((-.20,2.12,.96),(.20,2.12,.96),.026,G.FRAME,8,.07),box((-.13,2.06,.94),(.13,2.16,1.08),58,.09),box((-.10,1.34,.93),(.10,1.52,.98),62,.07))
ex('skierg',lambda s:up(ski(s),leg=dict(y=.035),pel=(0,ski(s)['pel'][1]+.035,ski(s)['pel'][2])),(fixed(),SKI),*HH,links=[(.005,96,(lambda sd,sx:lambda c:[(sx*.18,2.11,.93),c.grip(sd)])(sd,sx)) for sd,sx in(('L',1),('R',-1))],cam=(-46,7))
def swim(u):
    """front crawl"""
    roll=26*np.sin(2*np.pi*u); p=dict(pel=(0,.60,0),rp=(90,roll,0),sp=(-4,0,0),hd=(-8,0,0)); 
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        t=2*np.pi*(u+ph); k=np.sin(3*t); p['leg'+sd]=dict(fk=(-2+9*k,2,0),kn=8-6*k,an=-42)
        h=(u+ph)%1; 
        ang=170-360*h; bend=70*np.sin(np.pi*max(0,(h-.5)/.5))**1.2 if h>.5 else 34*np.sin(np.pi*h/.5); S_=None; p['arm'+sd]=(ang,bend,h)
    q=settle({k_:v for k_,v in p.items() if k_[:3]!='arm'}); RR,XX=rig.pose(q); 
    for sd,sx in(('L',1),('R',-1)):
        ang,bend,h=p['arm'+sd]; S_=XX[IX['sh'+sd]]; a=rad(ang); 
        # circle: forward (head side) -> down -> back -> over the top
        d=np.array([0,-sin(a)*1.0,cos(a)*-1*-1]) if 0 else np.array([sx*.10,sin(rad(360*h))*-1.,cos(rad(360*h))]); r=.585-.0030*bend*1.0; d=nrm(d+np.array([sx*(.10+.35*max(0,-sin(rad(360*h)))),0,0])); fd=nrm(np.array([0,-.5 if h<.5 else .1,1.-1.7*min(1,h/.42) if h<.42 else -.7+1.7*ease_((h-.42)/.58)])+np.array([0,-.35,0])); p['arm'+sd]=dict(g=tuple(S_+d*r),lat=tuple(orth(np.array([sx*1.,0,0]),fd)),fd=tuple(fd),e=(sx*.7,.9 if h>.42 else .35,-.35),curl=.08)
    return p
WAV=lambda z0,ph:(lambda c:[np.array([x_,.565+.018*np.sin(5.2*z_+ph),z_]) for z_ in np.linspace(-1.05,1.05,2)]) 
ex('swimming',swim,mode='loop',cam=(-62,12))
# ---------------------------------------------------------------- battle ropes, carries
def bropes(u):
    P=squat_(.80,-.18,30,.18,14,-18,2); P={k:v for k,v in P.items() if k!='arm'}; k=np.sin(2*np.pi*u)
    for sd,sx in(('L',1),('R',-1)): P['arm'+sd]=dict(g=(sx*.21,.98+.20*k*sx,.42),lat=(sx*.2,-1,-.3) if 0 else (0,-.35,-1),e=(sx*.5,-1,-.3),we=0,curl=.95)
    P['w']=u; P['pel']=(0,.80+.006*np.cos(4*np.pi*u),-.18); return P
def broper(sx,sd):
    def f(c):
        h=c.grip(sd)+c.ax(sd,'lat')*.10; e_=np.array([sx*.05,.035,2.55]); P=[c.grip(sd)-c.ax(sd,'lat')*.07]; 
        for t in np.linspace(0,1,40): b=h+(e_-h)*np.array([t,1-(1-t)**2.2,t]); a=.17*np.sin(np.pi*min(1,t*1.05))*(1-t*.75)*np.sin(2*np.pi*(c.p['w']-t*2.0)+ (0 if sx>0 else np.pi)); y=b[1]+a; P.append(np.array([b[0],max(.03,y),b[2]]))
        return P
    return f
ex('battle-ropes',bropes,(fixed((0,0,2.55)),box((-.10,0,-.05),(.10,.09,.05),62,.06)),links=[(.0255,110,broper(1,'L')),(.0255,110,broper(-1,'R'))],mode='loop',cam=(-50,9))
ex('farmer-carry',lambda u:{**walkf(u,L=.50,arms=False),'arm':dict(fk=(10,4,0),el=5,lat=(0,0,-1),curl=.95)},*DBL,mode='loop',cam=(-46,7))
def dbsb(u): k=np.sin(2*np.pi*u); P=stand(.16,10); q={a:b for a,b in P.items() if a!='arm'}; q['sp']=(0,26*k,0); q['hd']=(0,6*k,0); q['pel']=(-.03*k,1.008,.012); return up(q,armL=dict(fk=(6+ (0),4,0),el=6,lat=(0,0,-1),curl=.95),armR=dict(wb=('head',(.086,-.005,-.062),(-.15,-1,.15),(-.5,.45,-1)),e=(1,.2,-.15),curl=.25,thumb=.1))
ex('dumbbell-side-bend',dbsb,DBL[0],mode='loop',cam=(-10,7))
def around(u):
    """from the hips out to the sides, over the head and back"""
    s=(1-np.cos(2*np.pi*u))/2; P=lie(0); S_=shoulders(P); t=rad(12+156*s); r=.57; g=np.array([.235+r*np.sin(t)*.98,S_[1]-.02+.10*abs(np.cos(t)),S_[2]+r*np.cos(t)]); return up({k:v for k,v in P.items() if k!='arm'},arm=dict(g=tuple(g),lat=tuple(nrm(np.array([np.cos(t),0,-np.sin(t)]))),e=(np.cos(t)*.0+.4,-.9,.0),we=0,curl=.95))
ex('dumbbell-around-pullover',around,*DBL,FB,mode='loop',cam=(-34,26))
# ---------------------------------------------------------------- kettlebell flows
def halo(u):
    P=stand(.15,10); q={k:v for k,v in P.items() if k!='arm'}; t=2*np.pi*u; C=np.array([.19*np.sin(t),1.665+.015*np.cos(t),.055+.215*np.cos(t)]); yw=deg(t); d=np.array([np.cos(t),0,-np.sin(t)]); return up(q,armL=dict(g=tuple(C+np.array([.055,.0,0])),lat=(.0,1,0),e=(1,-.55,.25),we=0,curl=.9),armR=dict(g=tuple(C-np.array([.055,.0,0])),lat=(0,1,0),e=(-1,-.55,.25),we=0,curl=.9),kc=tuple(C))
ex('kettlebell-halo',halo,((lambda c:(Rx(180),np.array(c.p['kc'])+np.array([0,-.035,0]))),G.kettlebell(.082)),mode='loop',cam=(-24,9))
def windm(s):
    P=dict(pel=(-.10*s,1.0-.06*s,-.06*s),rp=(26*s,16*s,-12*s) if 0 else (20*s,24*s,0),sp=(4*s,24*s,34*s) if 0 else (6*s,26*s,-36*s),hd=(-4*s,-8*s,46*s),legL=dict(x=.27,z=0,yaw=22,k=(.4,.2,1)),legR=dict(x=.27,z=-.02,yaw=12,k=(-.2,.2,1))); q=settle(P); X=rig.pose(q)[1]; SR,SL=X[IX['shR']],X[IX['shL']]; return up(P,armR=dict(g=tuple(SR+np.array([-.02,.62,.0])),lat=(-1,0,-.2),e=(-1,-.2,-.6),we=0,curl=.95),armL=dict(g=tuple(mix((.29,.86,.06),(.22,.16,.10),s)),lat=(.2,0,-1),fd=(0,-1,.1),e=(.5,-.1,-1),curl=.12))
ex('kettlebell-windmill',windm,KBP[1],cam=(-16,8))
def passt(u):
    """down into a lunge, pass the bell under the front thigh, change legs"""
    left=u<.5; h=(u*2)%1; s=np.sin(np.pi*h)**.9; s=ease_(min(1,h/.34)) if h<.34 else 1 if h<.66 else 1-ease_((h-.66)/.34); A_,B_=('L','R') if left else ('R','L'); sx=1 if left else -1
    zz=-.40*s; p=dict(pel=(0,1.0-.42*s,zz),rp=(4+20*s,0,0),sp=(6*s,0,0),hd=(-12*s,0,0)); p['leg'+A_]=dict(x=.10,z=.02,y=0,yaw=4,k=(sx*.1,.3,1)); p['leg'+B_]=dict(x=.10,z=.02-1.0*s,yaw=2,heel=62*s,y=.055*np.sin(np.pi*min(1,max(0,h/.34 if h<.34 else (1-h)/.34 if h>.66 else 0)))**2,k=(-sx*.05,-.1+.4*(1-s),1)); 
    m=ease_(min(1,max(0,(h-.40)/.20))); xk=sx*(.24-.44*m)*s+ sx*(.24*(1-ease_(min(1,h/.34)))*0)+ (sx*.24*(1-s)*(1 if h<.5 else -1)); gy=.80-.448*s; gz=.05+.17*s+zz; P0=np.array([xk,gy,gz]); 
    out='L' if left else 'R'; inn='R' if left else 'L'; hold=out if h<.5 else inn
    tgt=P0; 
    for sd in 'LR':
        s2=1 if sd=='L' else -1; near=np.exp(-((h-.5)/.10)**2); own=1. if (sd==hold) else near; rest_=np.array([s2*.27,.86-.36*s,.06+.10*s+zz]); g=rest_*(1-own)+tgt*own; p['arm'+sd]=dict(g=tuple(g+np.array([0,0,(.030 if sd==inn else -.030)*near])),lat=(0,0,-1),e=(s2*.5,-.1,-1),we=0,curl=.35+.6*own)
    p['kc']=tuple(tgt); return p
ex('kettlebell-lunge-pass-through',passt,((lambda c:(Ry(90),np.array(c.p['kc']))),G.kettlebell(.088)),mode='loop',cam=(-44,8))
def kbarm(P,g,lat,e,we=0): return up({k:v for k,v in P.items() if k!='arm'},armL=dict(g=g,lat=lat,e=e,we=we,curl=.95),armR=dict(fk=(26,20,0),el=22,curl=.3))
KS0=hinge(.78,-.24,62,.21,14,hd=-28); KS1=hinge(.93,-.10,26,.21,14,hd=-14); KS2=up(stand(.21,14),pel=(0,1.0,.02))
def kbd(c):
    """the bell trails the hand in the swing and lies on the forearm above"""
    g=c.grip('L'); S_=c.bone('shL'); d1=nrm(g-S_); la,m=c.ax('L','lat'),c.ax('L','m'); d2=nrm(nrm(c.bone('faL')-g)*.72-m*.72); t=ease_(min(1,max(0,c.p.get('flip',0)))); d=nrm(d1*(1-t)+d2*t+np.array([.25*np.sin(np.pi*t),0,.55*np.sin(np.pi*t)])); x=orth(la,d); return np.stack([x,-d,np.cross(x,-d)],1),g
SN=[(0.,{**kbarm(KS0,(.03,.56,-.10),(1,0,0),(.4,0,-.6)),'flip':0.}),(.24,{**kbarm(KS1,(.05,.82,.40),(1,0,0),(.4,-.3,-.6)),'flip':0.}),(.42,{**kbarm(KS2,(.16,1.52,.40),(1,0,-.1),(.8,-.2,-.4)),'flip':.12}),(.56,{**kbarm(KS2,(.23,2.09,.03),(1,0,-.1),(1,-.2,.1)),'flip':1.}),(.68,{**kbarm(KS2,(.23,2.09,.03),(1,0,-.1),(1,-.2,.1)),'flip':1.}),(.80,{**kbarm(KS2,(.16,1.52,.42),(1,0,-.1),(.8,-.2,-.4)),'flip':.12}),(.91,{**kbarm(KS1,(.05,.82,.40),(1,0,0),(.4,-.3,-.6)),'flip':0.})]
ex('kettlebell-snatch',flow(*SN),(kbd,G.kettlebell(.090)),mode='loop',cam=(-54,7))
RK=((.17,1.30,.20),(.25,-.35,-.9) if 0 else (.35,.0,-.95),(.35,-1,.15)); CP=[(0.,{**kbarm(KS0,(.03,.56,-.10),(1,0,0),(.4,0,-.6)),'flip':0.}),(.18,{**kbarm(KS1,(.05,.82,.36),(1,0,0),(.4,-.3,-.6)),'flip':0.}),(.34,{**kbarm(KS2,*RK),'flip':1.}),(.44,{**kbarm(KS2,*RK),'flip':1.}),(.60,{**kbarm(KS2,(.23,2.09,.03),(1,0,-.1),(1,-.3,.2)),'flip':1.}),(.68,{**kbarm(KS2,(.23,2.09,.03),(1,0,-.1),(1,-.3,.2)),'flip':1.}),(.80,{**kbarm(KS2,*RK),'flip':1.}),(.91,{**kbarm(KS1,(.05,.82,.38),(1,0,0),(.4,-.3,-.6)),'flip':0.})]
ex('kettlebell-clean-and-press',flow(*CP),(kbd,G.kettlebell(.090)),mode='loop',cam=(-50,7))
def oas(): 
    H=lambda P,y,z,e: up({k:v for k,v in P.items() if k!='arm'},armL=dict(g=(0.0,y,z),lat=(1,0,0),e=e,we=0,curl=.95),armR=dict(fk=(34,30,0),el=30,curl=.3),bar=(0,y,z))
    A_=up(squat_(.52,-.18,48,.19,16,-26),hd=(-28,0,0)); M=hinge(.86,-.16,34,.19,16,hd=-16); T=up(stand(.19,14),pel=(0,1.03,.02),leg=dict(heel=18)); C=squat_(.80,-.10,10,.21,18,-4,0); U=up(stand(.20,14),pel=(0,1.0,.02)); return flow((0,H(A_,.225,.09,(.4,0,-1))),(.20,H(M,.62,.13,(.5,.1,-1))),(.34,H(T,1.20,.17,(1,.5,-.2))),(.48,H(C,1.80,.02,(1,.0,-.2))),(.62,H(U,2.06,.02,(1,-.1,-.2))),(.74,H(U,2.06,.02,(1,-.1,-.2))),(.88,H(M,.70,.17,(.5,.1,-1))))
ex('barbell-one-arm-snatch',oas(),('bar',BB),mode='loop',cam=(-40,7))
def tgu():
    """get-up: floor, elbow, hand, high bridge, kneel, stand; and the same way down"""
    up_=lambda S_,x=.0,z=0.:(S_[0]+x,S_[1]+.60,S_[2]+z)
    def arm_(P,fr,xl=.02,zl=0.):
        S_=rig.pose(settle({k:v for k,v in P.items() if k[:3]!='arm'}))[1][IX['shL']]; return up(P,armL=dict(g=(S_[0]+xl,S_[1]+.61,S_[2]+zl),lat=(1,0,-.15),e=(.6,-.3,.2),we=0,curl=.95),armR=fr)
    F=dict(pel=(0,.112,0),rp=(-90,0,0),sp=(0,0,0),hd=(8,0,0),legL=dict(x=.17,z=.44,yaw=8,k=(.15,1,.2)),legR=dict(x=.30,z=.88,yaw=20,toe=60,k=(-.2,1,.1))); a=arm_(F,palm(.52,-.36,40,0,e=(.5,.3,-.2)) if 0 else dict(g=(-.60,.034,-.28),lat=(-.6,0,-.8),fd=(-.8,0,.6),e=(-.4,.6,.0),curl=.06))
    E=dict(pel=(.0,.125,0),rp=(-48,-16,-14),sp=(22,-6,-16),hd=(6,0,20),legL=dict(x=.17,z=.44,yaw=8,k=(.15,1,.2)),legR=dict(x=.30,z=.88,yaw=20,toe=60,k=(-.2,1,.1))); b=arm_(E,dict(g=(-.52,.034,-.20),lat=(-1,0,-.2),fd=(-.2,0,1),e=(-.4,-.6,-1),curl=.06))
    H_=dict(pel=(.0,.14,0),rp=(-22,-12,-14),sp=(10,-6,-14),hd=(4,0,20),legL=dict(x=.17,z=.44,yaw=8,k=(.15,1,.2)),legR=dict(x=.30,z=.88,yaw=20,toe=60,k=(-.2,1,.1))); c=arm_(H_,dict(g=(-.46,.034,-.30),lat=(-1,0,-.2),fd=(-.5,0,-.9) if 0 else (-.3,0,1),e=(-.3,.0,-1),curl=.06))
    K=dict(pel=(-.02,.50,-.10),rp=(24,-34,0),sp=(4,-8,0),hd=(-4,14,10),legL=dict(x=.17,z=.44,yaw=8,k=(.25,.6,1)),legR=dict(x=.16,z=-.52,yaw=0,heel=66,k=(-.2,-1,.5))); d=arm_(K,dict(g=(-.52,.034,-.16),lat=(-1,0,-.1),fd=(-.1,0,1),e=(-.3,.1,-1),curl=.06))
    L_=dict(pel=(0,.56,.0),rp=(4,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.17,z=.44,yaw=8,k=(.15,.4,1)),legR=dict(x=.10,z=-.52,yaw=0,heel=66,k=(-.05,-1,.5))); e=arm_(L_,dict(g=(-.30,.44,.02),lat=(0,0,-1),fd=(-.2,-1,.1),e=(-.6,-.3,-.8),curl=.2))
    U=dict(pel=(0,1.0,.26),rp=(2,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.15,z=.26,yaw=8,k=(.15,.4,1)),legR=dict(x=.13,z=.24,yaw=8,heel=0,k=(-.05,.4,1))); f=arm_(U,dict(g=(-.30,.88,.26),lat=(0,0,-1),fd=(-.1,-1,.1),e=(-.6,-.3,-.8),curl=.2))
    return flow((0,a),(.09,b),(.17,c),(.27,d),(.37,e),(.49,f),(.55,f),(.67,e),(.77,d),(.86,c),(.93,b))
ex('kettlebell-turkish-get-up',tgu(),KBP[0],mode='loop',cam=(-46,10))
# ---------------------------------------------------------------- stretches: ease in, hold, ease out
def stretch(slug,A,B,*g,cam=(-60,8),links=(),**k): return ex(slug,rep(A,B),*g,cam=cam,links=links,mode='rep',**k)
ex('arm-circles',lambda u:up({k:v for k,v in stand(.14,10).items() if k!='arm'},arm=dict(g=(.80,1.44+.12*np.sin(2*np.pi*u),.02+.12*np.cos(2*np.pi*u)),lat=(0,0,-1),fd=(1,0,0),e=(.2,-.4,-1),curl=.08)),mode='loop',cam=(-26,8))
bf=dict(pel=(0,.118,0),rp=(-4,0,0),sp=(6,0,0),hd=(4,0,0)); 
def butt(s):
    p=dict(pel=(0,.118,0),rp=(-2+24*s,0,0),sp=(8+22*s,0,0),hd=(4,0,0)); 
    for sd,sx in(('L',1),('R',-1)): R=Ry(sx*62)@Rz(-sx*52) if 0 else Ry(sx*58)@Rz(sx*62); p['leg'+sd]=dict(f=((sx*.075,.075,.335),R,R),k=(sx*1.,.52-.30*s,.12))
    return up(p,arm=dict(g=(.05,.075,.45),lat=(.6,-.2,-.6) if 0 else (.2,-.6,-.7),e=(.8,-.2,-.5),we=0,curl=.7))
ex('butterfly-stretch',butt,cam=(-34,14))
def child(s):
    p=dict(pel=(0,.52-.262*s,-.30-.42*s),rp=(84+10*s,0,0),sp=(10*s,0,0),hd=(-6-2*s,0,0)); R=Rx(162)
    for sd,sx in(('L',1),('R',-1)): p['leg'+sd]=dict(f=((sx*(.09+.02*s),.085+.022*s,-.735),R,R),k=(sx*(.10+.30*s),-.6+.12*s,1))
    return up(p,arm=palm(.20,.36,4,e=(.5,.3,-.7)))
ex('childs-pose',child,cam=(-66,9))
def crossb(s): q={k:v for k,v in stand(.13,10).items() if k!='arm'}; return up(q,armR=dict(g=(.30-.02*(1-s)-.26*(1-s),1.36,.34+.06*(1-s)),lat=(0,-1,.1),fd=(1,0,0),e=(-.3,-.2,1),curl=.15) if 0 else dict(g=tuple(mix((-.10,1.36,.55),(.33,1.385,.235),s)),lat=(0,-1,.0),fd=tuple(nrm(mix((.3,0,1),(1,0,.05),s))),e=(-.6,-.35,.6),curl=.12),armL=dict(g=tuple(mix((.18,1.10,.40),(.045,1.375,.325),s)),lat=(0,-1,0) if 0 else (.5,-.8,.2),fd=(-.8,.5,-.2),e=(.7,-1,.1),curl=.55))
ex('cross-body-shoulder-stretch',crossb,cam=(-16,8))
def doorc(s): 
    p=lunge(pel=(0,.965,.02+.14*s),lean=4+4*s,front=.34,back=-.36,heel=16+10*s); q={k:v for k,v in p.items() if k!='arm'}; return up(q,arm=dict(g=(.465,1.66,.10),lat=(1,0,0),fd=(-.05,1,0),e=(1,-.9,-.1),curl=.06))
ex('doorway-chest-stretch',doorc,(fixed(),many(box((-.62,0,.158),(-.42,2.0,.258),52,.12),box((.42,0,.158),(.62,2.0,.258),52,.12))),cam=(-40,8))
def hamst(s):
    """heel on a low bench, hips fold over the straight leg"""
    p=dict(pel=(0,.985,-.14-.05*s),rp=(6+34*s,0,0),sp=(2+10*s,0,0),hd=(-4,0,0),legR=dict(x=.09,z=-.16,yaw=6,k=(-.05,.2,1))); H_=.445; R=Rx(-40); p['legL']=dict(f=((.10,H_+.075,.62),R,R),k=(.05,1,.2)); return up(p,arm=dict(g=tuple(mix((.15,.84,.22),(.14,.70,.44),s)),lat=(1,0,-.2) if 0 else (.6,.2,-.8),fd=(0,-.55,1),e=(.8,.1,-.7),curl=.15))
ex('hamstring-stretch',hamst,(fixed((.10,0,.66),Ry(90)),G.bench_flat(.80)),cam=(-66,7))
def hipfl(s):
    p=dict(pel=(0,.525-.015*s,-.02+.17*s),rp=(-2-8*s,0,0),sp=(-2-4*s,0,0),hd=(2,0,0),legL=dict(x=.11,z=.44,yaw=4,k=(.1,.5,1))); R=Rx(160); p['legR']=dict(f=((-.11,.085,-.43),R,R),k=(-.05,-1,.6)); return up(p,arm=dict(wb=('tkL',(.0,-.33,.11),(1,0,0),(-.0,-1,.1)),e=(.8,.1,-.6),eb=0,curl=.12) if 0 else dict(HIP_['arm']))
ex('kneeling-hip-flexor-stretch',hipfl,cam=(-66,7))
def lswing(u): k=np.cos(2*np.pi*u); p=dict(pel=(.05,1.008,.012),rp=(-4*k+1,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.075,z=0,yaw=5),legR=dict(fk=(12+41*k+7*np.exp(-(k/.4)**2),2,0),kn=10-6*k+17*np.exp(-(k/.4)**2),an=8)); return up(p,armL=dict(g=(.588,1.18,.12),lat=(1,0,0) if 0 else (0,-1,0),fd=(1,0,.1),e=(.4,-1,-.3),curl=.06),armR=HIPR)
ex('leg-swings-stretch',lswing,(fixed((.685,0,.10),Ry(90)),G.wall(0,.80,1.75)),mode='loop',cam=(58,8))
def foldf(s): 
    p=dict(pel=(0,.118,-.10),rp=(-2+34*s,0,0),sp=(6+36*s,0,0),hd=(4+4*s,0,0),leg=dict(x=.07,z=.862,yaw=2,toe=74,k=(.03,1,.2))); return up(p,arm=dict(g=tuple(mix((.12,.40,.30),(.105,.19,.80),s)),lat=(.8,-.0,-.4) if 0 else (.5,-.7,-.2),fd=(0,-.2,1),e=(.7,-.1,-.5),curl=.35))
ex('seated-forward-fold-stretch',foldf,cam=(-66,9))
def quadst(s):
    a=dict(pel=(.05,1.008,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.075,z=0,yaw=5),legR=dict(fk=(10-16*s,3,0),kn=112+30*s,an=-30)); q=settle(a); RR,XX=rig.pose(q); F=XX[IX['ftR']]+RR[IX['ftR']]@((rig.J[IX['toR']]-rig.J[IX['ftR']])*.35); n=RR[IX['ftR']]@np.array([0,1.,0]); s_=RR[IX['ftR']]@np.array([-1.,0,0]); return up(a,armR=dict(g=tuple(F+n*.040),lat=tuple(s_),e=(-.5,-.2,-1),curl=.7),armL=dict(g=(.588,1.18,.12),lat=(0,-1,0),fd=(1,0,.1),e=(.4,-1,-.3),curl=.06))
ex('standing-quad-stretch',quadst,(fixed((.685,0,.10),Ry(90)),G.wall(0,.80,1.75)),cam=(52,7))
def wcalf(s):
    p=dict(pel=(0,.93-.02*s,-.16+.10*s),rp=(12+2*s,0,0),sp=(0,0,0),hd=(-8,0,0),legL=dict(x=.10,z=.12,yaw=3,k=(.08,.3,1)),legR=dict(x=.10,z=-.62,yaw=3,heel=0,k=(-.05,.2,1))); return up(p,arm=dict(g=(.20,1.36,.445),lat=(1,0,0),fd=(0,1,0),e=(.6,-1,-.2),curl=.06))
ex('wall-calf-stretch',wcalf,(fixed(),G.wall(.51,.86,1.75)),cam=(-64,7))
def wgs(u):
    """long lunge, elbow to the floor, then open the chest to the ceiling"""
    B=dict(pel=(0,.40,-.12),rp=(58,0,0),sp=(12,0,0),hd=(-8,0,0),legL=dict(x=.20,z=.32,yaw=6,k=(.35,.6,1)),legR=dict(x=.10,z=-1.055,yaw=2,heel=66,k=(-.05,-1,.2))); fl=dict(g=(-.16,.034,.36),lat=(-1,0,0),fd=(0,0,1),e=(-.4,.1,-1),curl=.06); a=up(B,armR=fl,armL=dict(g=(.06,.034,.34),lat=(1,0,0),fd=(0,0,1),e=(.6,.1,-1),curl=.06)); b=up(B,pel=(0,.37,-.12),rp=(66,0,0),sp=(20,0,0),armR=fl,armL=dict(g=(.02,.045,.56),lat=(1,0,.28),fd=(-.30,-.06,1),e=(-.35,-1,-.30),curl=.06)); c=up(B,rp=(52,-16,0),sp=(4,-6,46),hd=(-4,0,40),armR=fl,armL=dict(g=(.42,1.13,.10),lat=(0,.1,-1) if 0 else (.1,.1,-1),fd=(.35,1,0),e=(.5,-.1,-.8),curl=.06)); return flow((0,a),(.24,b),(.36,b),(.62,c),(.80,c))(u)
ex('worlds-greatest-stretch',wgs,mode='loop',cam=(-44,10))
def wprep(s): p=quad(); p['pel']=(0,.52,-.36+.20*s); p['leg']=dict(fk=(84-0,3,0),kn=88,an=-55); K_=None; q=dict(p); p['rp']=(84,0,0); a=rad(-10+22*s); p['pel']=(0,.058+.462*cos(a),-.30+.462*sin(a)-.0); p['leg']=dict(fk=(84-deg(a)*-1*-1*-1 if 0 else 84-(-10+22*s)*1.0*-1*-1,3,0),kn=92-(-10+22*s),an=-52); return up(p,arm=palm(.17,QZ-.02,6,e=(.35,.1,-1)))
ex('wrist-prep',wprep,cam=(-62,9))
def declsit(s):
    a=60*s; P=declp(-15); Q=dict(P); R_=np.array(P['pel']); H0=R_; p=dict(rp=(-105+a*1.12,0,0),sp=(4+26*np.sin(np.pi*min(1,s*.8)),0,0),hd=(10,0,0),pel=tuple(R_)); q=settle(P); X=rig.pose(q)[1]; RRl=rig.pose(q)[0]
    for sd,sx in(('L',1),('R',-1)): p['leg'+sd]=dict(f=(tuple(X[IX['ft'+sd]]),RRl[IX['ft'+sd]],RRl[IX['ft'+sd]]),k=(sx*.12,1,.35))
    return up(p,**HEADH)
ex('decline-sit-up',declsit,(fixed((0,.045,-.02)),G.bench_dec()),cam=(-62,9))
print(len(BOOK))
