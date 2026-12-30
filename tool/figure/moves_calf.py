from moves_hinge import *
# ---------------------------------------------------------------- calves: heels go under the edge of a block and up onto the toes
def calf(slug,ar,*g,x=.12,h=.10,lo=-14,hi=38,z=0,both=True,cam=(-62,7),lean=0,**k):
    def f(s):
        he=lo+(hi-lo)*s; p=dict(pel=(0,0,0),rp=(lean,0,0),sp=(0,0,0),hd=(0,0,0)); L_=dict(x=x,yaw=5,z=z,y=h,heel=he,k=(.05,.2,1)); A_,_,_=rig.foot('L',x,z,5,he,0,h); hip=A_[1]+.9165; p['pel']=(0,hip+.007,A_[2]*.6-.02+z*.0)
        if both: p['leg']=L_
        else: p['legL']={**L_,'x':.06}; p['legR']=dict(fk=(6,2,0),kn=70,an=-25); p['pel']=(.05,hip+.007,p['pel'][2])
        a=ar(p) if callable(ar) else ar; return up(p,**a)
    return ex(slug,f,*g,cam=cam,**k)
BLK=lambda z=.135,h=.10,w=.62,d=.17:(fixed((0,0,z)),box((-w/2,0,-d/2),(w/2,h,d/2),62,.08))
SUP=dict(arm=dict(g=(.30,1.22,.52),lat=(1,0,0),e=(.5,-1,-.2),curl=.9)); RAILB=(fixed((0,0,.52)),many(rod((-.44,1.22,0),(.44,1.22,0),.018,G.STEEL,8,.05),*[rod((s*.44,0,0),(s*.44,1.22,0),.018,G.FRAME,8,.1) for s in(-1,1)]))
calf('bodyweight-single-leg-calf-raise',{**SUP},BLK(),RAILB,both=False)
calf('single-leg-calf-raise',{**dict(armL=dict(fk=(9,5,0),el=8,lat=(0,0,-1),curl=.95),armR=dict(g=(-.30,1.22,.52),lat=(-1,0,0),e=(-.5,-1,-.2),curl=.9))},BLK(),RAILB,('L',G.dumbbell()),both=False)
calf('calf-raise',dict(arm=SIDE_DB),*DBL,BLK()); calf('standing-calf-raise',BACK,('bar',BB),BLK(),cam=(-48,7))
YOKE=many(*[box((s*.21-.07,-.02,-.12),(s*.21+.07,.055,.14),G.PAD,.07) for s in(-1,1)],rod((-.36,.03,-.16),(.36,.03,-.16),.022,G.FRAME,8,.07),*[rod((s*.23,-.02,.10),(s*.23,-.10,.30),.014,G.STEEL,7) for s in(-1,1)])
BOOK['standing-calf-raise'].gear=BOOK['standing-calf-raise'].gear[1:]
YOK=lambda c:(I3,c.bone('sp5',(0,.215,-.02)))
def yk(p): return dict(arm=dict(wb=('sp5',(.23,.11,.26),(1,0,0),(0,1,-.2)),e=(.5,-1,.2),curl=.95))
BOOK['standing-calf-raise'].f=calf('_t',yk).f; BOOK['standing-calf-raise'].gear+=[(YOK,YOKE.done()),(fixed((0,0,-.42)),G.column(1.95,.16).done())]; del BOOK['_t']; BOOK['standing-calf-raise'].cam=(-52,8)
BP=lambda c:(I3,(0,0,0)); BANDC=[(.0075,96,lambda c,s=s:[(s*.13,.014,.150),c.grip('L' if s>0 else 'R')]) for s in(1,-1)]
calf('band-calf-raise',dict(arm=dict(fk=(24,62,0),el=144,lat=(-.9,0,-.5),curl=.9)),h=0,lo=0,hi=40,links=BANDC)
calf('smith-reverse-calf-raise',{**BACK,'barv':(-.13,)},(fixed((0,0,-.13)),RAIL()),('bar',smithbar()),h=.0,lo=0,hi=1)
def revc(s):
    t=20*s; p=dict(pel=(0,1.012,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.12,yaw=6,z=.02,y=.06,toe=-14+38*s,k=(.05,.2,1))); A_=rig.foot('L',.12,.02,6,0,-14+38*s,.06)[0]; p['pel']=(0,A_[1]+.9165,A_[2]*1.+.0); return up(p,**BACK,barv=(p['pel'][2]*0-.10,))
BOOK['smith-reverse-calf-raise'].f=revc; BOOK['smith-reverse-calf-raise'].gear=[(fixed((0,0,-.10)),RAIL().done()),(onbar,smithbar().done()),(fixed((0,0,.0)),box((-.30,0,-.10),(.30,.06,.07),62,.08).done())]; BOOK['smith-reverse-calf-raise'].cam=(-50,7)
def rock(s):
    h=max(0,s-.5)*2; t=max(0,.5-s)*2; p=dict(pel=(0,1.01,.012+.05*(h-t)),rp=(2*t,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.12,yaw=6,heel=36*ease_(h),toe=26*ease_(t),k=(.05,.2,1))); A_=rig.foot('L',.12,0,6,36*ease_(h),26*ease_(t))[0]; p['pel']=(0,A_[1]+.9150,A_[2]*.7+.01); return up(p,**HIP_)
ex('rocking-calf-raise',rock,cam=(-62,7))
def donk(s):
    he=-14+52*s; A_=rig.foot('L',.12,0,5,he,0,.10)[0]; p=dict(rp=(84,0,0),sp=(-4,0,0),hd=(-14,0,0),leg=dict(x=.12,yaw=5,y=.10,heel=he,k=(.05,.2,1))); p['pel']=(0,A_[1]+.905,A_[2]-.10); return up(p,arm=dict(g=(.20,.965,.52),lat=(1,0,0),e=(.6,.2,-1),curl=.9))
ex('donkey-calf-raise',donk,BLK(),(fixed((0,0,.52)),many(rod((-.44,.965,0),(.44,.965,0),.018,G.STEEL,8,.05),*[rod((s*.44,0,0),(s*.44,.965,0),.018,G.FRAME,8,.1) for s in(-1,1)])),cam=(-66,7))
# seated
def seatc(one=False):
    def f(s):
        he=-12+44*s; A_=rig.foot('L',.12,.42,3,he,0,.10)[0]; p=dict(pel=(0,.555,-.02),rp=(4,0,0),sp=(4,0,0),hd=(2,0,0),leg=dict(x=.12,z=.42,yaw=3,y=.10,heel=he,k=(.03,1,.4)))
        if one: p['legR']=dict(x=.12,z=.40,yaw=6,heel=0,y=0,k=(-.1,1,.4)); p['legL']=p.pop('leg')
        q=settle(p); XX=rig.pose(q)[1]; K=XX[IX['caL']]; 
        if one: p['armL']=dict(g=(K[0],K[1]+.115,K[2]-.05),lat=(-.3,0,-1),e=(.5,-.6,-.8),curl=.95); p['armR']=dict(g=(-.16,.665,.28),lat=(-1,0,-.2),fd=(.2,-.2,1),e=(-.6,-.6,-.6),curl=.2)
        else: p['arm']=dict(g=(.20,K[1]+.135,K[2]+.02),lat=(1,0,0),e=(.5,-1,-.3),curl=.95)
        return p
    return f
STOOL=many(at(G.padbox(.34,.34),(0,.455,-.05)),G.post(-.05,.39),box((-.20,0,-.24),(.20,.045,.14),G.FRAME,.12))
KP=lambda c:(I3,(c.bone('caL')+c.bone('caR'))/2+[0,.090,-.01]); KPAD=many(rod((-.26,0,0),(.26,0,0),.045,G.PAD,12,.06),rod((-.24,.045,.03),(.24,.045,.03),.014,G.STEEL,7,.05),*[rod((s*.30,0,0),(s*.30,-.02,.34),.018,G.FRAME,7,.07) for s in(-1,1)],rod((-.36,-.02,.34),(.36,-.02,.34),.018,G.STEEL,8,.06),*[disc((s*.35,-.02,.34),(1,0,0),.14,.04,G.IRON,26,rings=(.75,.3)) for s in(-1,1)])
ex('seated-calf-raise',seatc(),(fixed(),STOOL),(KP,KPAD),BLK(.56,.10,.50,.16),cam=(-52,9))
ex('dumbbell-seated-one-leg-calf-raise',seatc(True),(fixed((0,0,-.10),Ry(90)),G.bench_flat(1.0)),BLK(.56,.10,.30,.16),('L',G.dumbbell(.30,.062)),cam=(-52,9)); BOOK['dumbbell-seated-one-leg-calf-raise'].gear[1]=(fixed((.12,0,.56)),box((-.13,0,-.08),(.13,.10,.08),62,.08).done())
# ---------------------------------------------------------------- leg machines
def seat(a=8,h=.47,back=.62,w=.40,bz=-.20,ba=100): return many(at(G.padbox(w,.46),(0,h,.02),Rx(-3)),at(G.padbox(w,back),(0,h+.02,bz),Rx(ba)@Rx(180)) if 0 else at(box((-w/2,0,-.065),(w/2,back,0),G.PAD,.075),(0,h+.02,bz),Rx(-(ba-90))))
def lext(s): 
    e=88-84*s; return dict(pel=(0,.565,-.10),rp=(-10,0,0),sp=(6,0,0),hd=(4,0,0),leg=dict(fk=(78,4,0),kn=e,an=0),arm=dict(g=(.25,.50,-.06),lat=(0,0,-1),e=(.5,.1,-1),curl=.95))
def shin(k=.36,o=.062,sd='L',back=False):
    """roller in front of (or behind) both shins"""
    def f(c):
        a=[]
        for q in 'LR': K_,A_=c.bone('ca'+q),c.bone('ft'+q); a.append(K_+(A_-K_)*k/.465)
        m=(a[0]+a[1])/2; d=nrm(c.bone('ftL')-c.bone('caL')+c.bone('ftR')-c.bone('caR')); n=np.array([0,-d[2],d[1]])*(-1 if not back else 1); return I3,m+n*(o+.045)
    return f
ROLL=rod((-.24,0,0),(.24,0,0),.045,G.PAD,12,.06)
MBASE=many(box((-.03,-.03,-.50),(.03,.02,.24),G.FRAME,.12),box((-.22,-.03,-.52),(.22,.02,-.45),G.FRAME,.12),box((-.22,-.03,.02),(.22,.02,.09),G.FRAME,.12),rod((0,.02,-.34),(0,.42,-.16),.028,G.FRAME,8,.1),rod((0,.02,.20),(0,.40,.16),.028,G.FRAME,8,.1),*[rod((s*.25,.44,-.10),(s*.25,.50,-.02),.015,G.STEEL,7,.05) for s in(-1,1)],*[rod((s*.20,.42,-.06),(s*.25,.44,-.10),.015,G.STEEL,7,.05) for s in(-1,1)])
def lever2(k,back=False,r=.018):
    """arm of the machine from the knee pivot to the roller"""
    g=shin(k,back=back); return lambda c,s=1:[(s*.27,(c.bone('caL')[1]+c.bone('caR')[1])/2,(c.bone('caL')[2]+c.bone('caR')[2])/2),g(c)[1]+[s*.27,0,0],g(c)[1]+[s*.20,0,0]]
ex('leg-extension',lext,(fixed((0,.03,0)),many(seat(),MBASE)),(shin(),ROLL),links=[(.017,G.FRAME,lambda c:lever2(.36)(c,1)),(.017,G.FRAME,lambda c:lever2(.36)(c,-1))],cam=(-58,8))
def scurl(s): return up(lext(.95-.0*s),leg=dict(fk=(80,4,0),kn=8+80*s,an=6))
ex('seated-leg-curl',scurl,(fixed((0,.03,0)),many(seat(),MBASE)),(shin(.38,back=True),ROLL),links=[(.017,G.FRAME,lambda c:lever2(.38,True)(c,1)),(.017,G.FRAME,lambda c:lever2(.38,True)(c,-1))],cam=(-58,8)); 
def lcurl(s): return dict(pel=(0,.60,.10),rp=(90,0,0),sp=(-6,0,0),hd=(-14,0,0),leg=dict(fk=(4,3,0),kn=10+100*s,an=8),arm=dict(g=(.262,.392,.72),lat=(1,0,0),e=(.8,-.4,-.4),curl=.95))
LCB=many(at(G.padbox(.40,1.02),(0,.50,.36)),box((-.17,0,-.55),(.17,.045,.85),G.FRAME,.12),rod((0,.04,.70),(0,.44,.70),.028,G.FRAME,8,.1),rod((0,.04,-.05),(0,.44,-.05),.028,G.FRAME,8,.1),rod((-.325,.392,.72),(.325,.392,.72),.015,G.STEEL,8,.05))
for n in('leg-curl','lying-leg-curl'): ex(n,lcurl,(fixed(),LCB),(shin(.40,back=True),ROLL),links=[(.017,G.FRAME,lambda c:lever2(.40,True)(c,1)),(.017,G.FRAME,lambda c:lever2(.40,True)(c,-1))],cam=(-62,9))
# leg press, 45 degrees
def press45(kn):
    """kn: 0 stretched .. 1 folded; the platform slides on a line of 45 degrees"""
    d=.96-.33*kn; H_=np.array([0,.36,-.02]); u=np.array([0,sin(rad(45)),cos(rad(45))]); P=H_+u*(d-.02)+np.array([0,.7071,-.7071])*.075; return P,u
def lpress(s,extra=0):
    P,u=press45(s); n=Rx(-45); foot=P-u*.0; R=Rx(-45)@Ry(8)
    p=dict(pel=(0,.345,-.05),rp=(-38,0,0),sp=(10,0,0),hd=(8,0,0),arm=dict(g=(.29,.40,-.02),lat=(0,0,-1),e=(.5,-.2,-1),curl=.95))
    for sd,sx in(('L',1),('R',-1)): R=Rx(-135)@Ry(sx*8); p['leg'+sd]=dict(f=(tuple(P+np.array([sx*.15,0,0])-u*(.099)+R@np.array([0,0,-.03])),R,R),k=(sx*.35,1,.2))
    return p
def lpg(c): P=(c.bone('ftL',(0,-.099,.03))+c.bone('ftR',(0,-.099,.03)))/2; return I3,P*np.array([0,1,1])
SLED=many(at(box((-.34,0,-.27),(.34,.05,.27),62,.09),(0,0,0),Rx(45)),*[at(disc((s*.44,.08,0),(1,0,0),.20,.05,G.IRON,28,rings=(.78,.34)),(0,0,0),Rx(45)) for s in(-1,1)],at(rod((-.50,.08,0),(.50,.08,0),.022,G.STEEL,9,.07),(0,0,0),Rx(45)))
LPB=many(at(box((-.21,-.065,-.02),(.21,0,.30),G.PAD,.075),(0,.255,-.10),Rx(-8)),at(box((-.21,-.0,-.065),(.21,.72,0),G.PAD,.075),(0,.255,-.11),Rx(-52)),*[rod((s*.32,.05,.20),(s*.32,1.25,1.40),.024,G.FRAME,8,.1) for s in(-1,1)],*[rod((s*.32,.04,1.36),(s*.32,1.21,1.36),.022,G.FRAME,8,.1) for s in(-1,1)],box((-.36,0,-.66),(.36,.045,-.58),G.FRAME,.12),box((-.36,0,1.32),(.36,.045,1.40),G.FRAME,.12),*[rod((s*.30,.035,-.62),(s*.30,.035,1.36),.02,G.FRAME,8,.12) for s in(-1,1)],rod((0,.04,-.60),(0,.70,-.66),.024,G.FRAME,8,.1),*[rod((s*.29,.34,-.06),(s*.29,.41,.02),.015,G.STEEL,7,.05) for s in(-1,1)])
ex('leg-press',lambda s:lpress(.04+.76*s),(fixed(),LPB),(lpg,SLED),cam=(-58,9))
def lpcalf(s):
    """long legs; the balls of the feet push the platform away while the heels hang free"""
    p=lpress(.03); a=-14+46*s; up_=np.array([0,.7071,-.7071]); u=np.array([0,.7071,.7071]); q=settle({k:v for k,v in p.items() if k[:3]!='arm'}); X=rig.pose(q)[1]
    for sd in 'LR':
        A_,R,_=p['leg'+sd]['f']; A_=np.array(A_); t=rig.J[IX['to'+sd]]-rig.J[IX['ft'+sd]]; B_=A_+R@t; R0=rot((1,0,0),rad(-14))@R; R2=rot((1,0,0),rad(a))@R; H_=X[IX['th'+sd]]; L_=(rig.leg[sd]['l1']+rig.leg[sd]['l2'])*.990; lo,hi=-.2,.35
        for _ in range(24):
            m=(lo+hi)/2
            if np.linalg.norm(B_+u*m-R2@t-H_)>L_: hi=m
            else: lo=m
        p['leg'+sd]=dict(f=(tuple(B_+u*lo-R2@t),R2,R),k=(sg_(sd)*.15,1,.2))
    return p
sg_=lambda sd:1 if sd=='L' else -1
def lpcg(c):
    """platform under the balls of the feet, its lower edge just below them"""
    b=(c.bone('toL')+c.bone('toR'))/2; u=np.array([0,.7071,.7071]); up_=np.array([0,.7071,-.7071]); return I3,(b+u*.030+up_*.215)*np.array([0,1,1])
ex('leg-press-calf-raise',lpcalf,(fixed(),LPB),(lpcg,SLED),cam=(-58,9))
def hack(s): 
    t=22; u=np.array([0,cos(rad(t)),-sin(rad(t))]); y0=np.array([0,1.02,-.16]); q=y0-u*(.47*s); p=dict(pel=tuple(q),rp=(-t,0,0),sp=(0,0,0),hd=(t*.6,0,0),leg=dict(x=.16,z=.30,yaw=10,y=.04,k=(.25,.2,1)))
    return up(p,arm=dict(wb=('sp5',(.27,.09,.20),(1,0,0),(0,1,0)),e=(.6,-1,.1),curl=.95))
HKC=many(box((-.19,-.62,-.055),(.19,.22,0),G.PAD,.09),*[box((s*.20-.055,.17,-.04),(s*.20+.055,.225,.17),G.PAD,.07) for s in(-1,1)],*[rod((s*.27,.19,.02),(s*.27,.13,.23),.015,G.STEEL,7,.05) for s in(-1,1)],*[disc((s*.42,-.45,-.09),(1,0,0),.19,.05,G.IRON,26,rings=(.75,.3)) for s in(-1,1)],rod((-.48,-.45,-.09),(.48,-.45,-.09),.02,G.STEEL,8,.07))
HKF=many(at(box((-.30,-.05,-.18),(.30,0,.22),62,.09),(0,.04,.36),Rx(-0)),*[rod((s*.28,.08,.13),(s*.28,1.80,-.62),.024,G.FRAME,8,.1) for s in(-1,1)],*[rod((s*.28,.03,-.62),(s*.28,1.80,-.62),.022,G.FRAME,8,.1) for s in(-1,1)],rod((-.28,1.80,-.62),(.28,1.80,-.62),.022,G.FRAME,8,.08),*[rod((s*.28,.03,-.66),(s*.28,.03,.55),.02,G.FRAME,8,.12) for s in(-1,1)])
HKP=lambda c:(Rx(-22),c.bone('sp5',(0,.0,-.132))); ex('hack-squat',hack,(fixed(),HKF),(HKP,HKC),cam=(-58,8))
def hips_(a0,a1):
    def f(s): a=a0+(a1-a0)*s; return dict(pel=(0,.565,-.10),rp=(-12,0,0),sp=(8,0,0),hd=(4,0,0),leg=dict(fk=(76,a,0),kn=84,an=0),arm=dict(g=(.25,.52,-.06),lat=(0,0,-1),e=(.5,.1,-1),curl=.95))
    return f
def kpad(sd,inner):
    sx=1 if sd=='L' else -1
    def f(c): K_,H_=c.bone('ca'+sd),c.bone('tk'+sd); d=nrm(K_-H_); n=nrm(np.cross(d,(0,1,0)))*(-sx if 0 else 1); n=n*sx*(1 if n[0]*sx>0 else -1)*sx; n=n if n[0]*sx>0 else -n; m=H_+(K_-H_)*.86+(-n if inner else n)*(.088+.02); y=nrm(np.cross(np.cross(d,(0,1,0)),d)); x=np.cross(y,d); return np.stack([x,y,d],1),m
    return f
KP2=box((-.025,-.07,-.13),(.025,.08,.10),G.PAD,.06)
for n,a0,a1,i in(('hip-abduction-machine',4,36,False),('hip-adduction-machine',38,6,True)): ex(n,hips_(a0,a1),(fixed((0,.03,0)),many(seat(),MBASE)),(kpad('L',i),KP2),(kpad('R',i),KP2),cam=(-28,16))
def kickm(s): return dict(pel=(0,.97,-.05),rp=(38,0,0),sp=(2,0,0),hd=(-18,0,0),legL=dict(x=.09,z=-.02,yaw=4,k=(.1,.2,1)),legR=dict(fk=(66-74*s,2,0),kn=78-66*s,an=0),arm=dict(g=(.20,1.06,.50),lat=(1,0,0),e=(.4,-1,-.2),curl=.95))
def kfoot(c): return c.rot('ftR'),c.bone('ftR',(0,-.075,.05))
KGB=many(at(G.padbox(.34,.44),(0,1.00,.30),Rx(38)) if 0 else at(box((-.17,-.06,-.22),(.17,0,.22),G.PAD,.075),(0,.96,.30),Rx(-38)),rod((0,.04,.52),(0,.88,.34),.028,G.FRAME,8,.1),box((-.24,0,.30),(.24,.045,.62),G.FRAME,.12),rod((-.26,1.06,.50),(.26,1.06,.50),.016,G.STEEL,8,.05),rod((0,.88,.36),(0,1.06,.50),.018,G.FRAME,7,.06),box((-.22,0,-.24),(.24,.03,.24),62,.1))
ex('machine-glute-kickback',kickm,(fixed(),KGB),(kfoot,box((-.09,-.03,-.13),(.09,0,.13),62,.07)),links=[(.018,G.FRAME,lambda c:[(-.20,.88,.36),c.bone('ftR',(-.10,-.09,.05)),c.bone('ftR',(0,-.09,.05))])],cam=(62,8))
