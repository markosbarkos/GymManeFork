from moves_legs import *
def topfoot(x,y,z,a=158,yaw=0): R=Ry(yaw)@Rx(a); return dict(f=((x,y,z),R,R))
def lunge(pel=(0,.575,0),lean=4,front=.43,back=-.60,x=.10,heel=62,hd=-2,**k): return up(dict(pel=pel,rp=(lean,0,0),sp=(0,0,0),hd=(hd,0,0),legL=dict(x=x,z=front,yaw=5),legR=dict(x=x,z=back,yaw=0,heel=heel),arm=dict(fk=(8,0,0),el=10,curl=.25)),**k)
def at_z(z,x=.10,**k): return up(dict(pel=(0,1.012,z+.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=x,z=z,yaw=5),legR=dict(x=x,z=z,yaw=5,heel=0),arm=dict(fk=(8,0,0),el=10,curl=.25)),**k)
HIP_=dict(arm=dict(wb=('pelvis',(.176,.075,.035),(-.25,-1,.10),(-.45,-.1,1.)),e=(1.,.12,-.55),curl=.30,thumb=.1))
def onhips(p): return up(p,**HIP_)
CR=dict(arm=dict(fk=(16,60,0),el=122,pr=-20,curl=.7))
def stepf(A,B,leg,mid,y=.10):
    M=mix(A,B,.5); M=up(M,**{leg:dict(z=mid,y=y,heel=18)}); return rep(A,B,M)
F0,F1=at_z(-.60),lunge()
for sl,arm,g in (('forward-lunge',onhips({})['arm'],()),('barbell-lunge',None,[('bar',BB)])):
    a,b=(up(F0,arm=arm),up(F1,arm=arm)) if arm else (up(F0,**BACK),up(F1,**BACK)); ex(sl,stepf(a,b,'legL',-.05),*g,cam=(-58,7))
R0,R1=at_z(.43),lunge()
def revl(slug,ar,*g,A=R0,B=R1,leg='legR',mid=-.12,cam=(-58,7),**k): a,b=up(A,**ar),up(B,**ar); return ex(slug,stepf(a,b,leg,mid),*g,cam=cam,**k)
revl('reverse-lunge',onhips({})); revl('barbell-reverse-lunge',BACK,('bar',BB)); 
revl('smith-machine-reverse-lunge',{**BACK,'barv':(-.02,)},(fixed((0,0,-.02)),RAIL()),('bar',smithbar()),A=up(at_z(.30),pel=(0,.985,.09)),B=lunge(pel=(0,.58,.05),front=.30,back=-.56),mid=-.10)
DEF=up(at_z(.43),pel=(0,1.16,.44),legL=dict(y=.14),legR=dict(y=.14)); revl('deficit-reverse-lunge',dict(arm=SIDE_DB),*DBL,(fixed((0,0,.49)),G.step(.52,.14,.40)),A=DEF,B=lunge(pel=(0,.60,.03),legL=dict(y=.14)),mid=0)
def split(slug,ar,*g,B=None,A=None,cam=(-58,7),**k): 
    A=A or lunge(pel=(0,.90,-.02),lean=2,heel=40); B=B or lunge(); return ex(slug,rep(up(A,**ar),up(B,**ar)),*g,cam=cam,**k)
split('bodyweight-split-squat',onhips({})); split('split-squat',dict(arm=SIDE_DB),*DBL)
split('smith-machine-split-squat',{**BACK,'barv':(-.07,)},(fixed((0,0,-.07)),RAIL()),('bar',smithbar()))
st_=G.step(.44,.13,.36); fe=dict(legL=dict(y=.13)); split('front-foot-elevated-split-squat',dict(arm=SIDE_DB),*DBL,(fixed((.10,0,.50)),st_),A=lunge(pel=(0,.93,.02),lean=2,heel=40,**fe),B=lunge(pel=(0,.565,.04),lean=6,**fe))
BENCHX=lambda z:(fixed((-.10,0,z),Ry(90)),G.bench_flat(.92))
def bulg(slug,ar,*g,**k):
    rf=topfoot(-.10,.515,-.66); a=dict(pel=(0,.95,-.06),rp=(6,0,0),sp=(0,0,0),hd=(-2,0,0),legL=dict(x=.10,z=.22,yaw=5),legR={**rf,'k':(-.05,-1,.55)},arm=dict(fk=(8,0,0),el=10,curl=.25)); b=up(a,pel=(0,.575,-.17),rp=(16,0,0),hd=(-10,0,0),legR=dict(k=(-.05,-1,.25))); return ex(slug,rep(up(a,**ar),up(b,**ar)),*g,BENCHX(-.76),cam=(-60,8),**k)
bulg('bulgarian-split-squat',dict(arm=SIDE_DB),*DBL); bulg('barbell-single-leg-split-squat',BACK,('bar',BB)); bulg('smith-machine-bulgarian-split-squat',{**BACK,'barv':(-.02,)},(fixed((0,0,-.02)),RAIL()),('bar',smithbar()))
# side and cross lunges
def side(slug,ar0,ar1,*g,x=.92,y=.60,lean=34,cam=(-12,8),turn=0,**k):
    a=dict(pel=(0,1.012,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.11,z=0,yaw=8),legR=dict(x=.11,z=0,yaw=6,roll=0)); b=dict(pel=(x*.80,y,-.17),rp=(lean,-4,0),sp=(2,0,0),hd=(-20,0,0),legL=dict(x=x,z=.0,yaw=14),legR=dict(x=.11,z=0,yaw=6,roll=0,k=(-.1,.4,1)))
    a['legR']['k']=(-.1,.4,1); a,b=up(a,**ar0),up(b,**ar1); m=up(mix(a,b,.5),legL=dict(x=.55,y=.09)); return ex(slug,rep(a,b,m),*g,cam=cam,**k)
side('lateral-lunge',CR,CR); side('dumbbell-lateral-lunge',dict(arm=SIDE_DB),dict(armL=dict(fk=(26,60,0),el=6,lat=(0,0,-1),curl=.95),armR=dict(fk=(20,75,0),el=8,lat=(0,0,-1),curl=.95)),*DBL)
def cossack(slug,ar,*g,y=.42,**k):
    c=dict(rp=(20,0,0),sp=(4,0,0),hd=(-16,0,0)); L=dict(c,pel=(.40,y,-.12),legL=dict(x=.62,z=0,yaw=26,toe=0),legR=dict(x=.62,z=0,yaw=30,toe=26,k=(-.4,.5,1))); M=dict(c,pel=(0,.80,-.10),legL=dict(x=.62,z=0,yaw=26,toe=0,k=(.4,.4,1)),legR=dict(x=.62,z=0,yaw=30,toe=0,k=(-.4,.4,1)))
    L['legL']['k']=(.55,.35,1); R=dict(c,pel=(-.40,y,-.12),legL=dict(x=.62,z=0,yaw=30,toe=26,k=(.4,.5,1)),legR=dict(x=.62,z=0,yaw=26,toe=0,k=(-.55,.35,1))); return ex(slug,flow((0,up(L,**ar)),(.25,up(M,**ar)),(.5,up(R,**ar)),(.75,up(M,**ar))),*g,mode='loop',cam=(-12,8),**k)
cossack('bodyweight-cossack-squat',CR)
fc=lambda c:(c.rot('sp5')@DBV[1],(c.grip('L')+c.grip('R'))/2+c.rot('sp5')@np.array((0,-.075,.028))); cossack('cossack-squat',CUPD,(fc,DBV[0]))
def curtsy(slug,ar,*g):
    a=dict(pel=(0,1.012,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.11,z=0,yaw=8),legR=dict(x=.11,z=0,yaw=6,heel=0)); b=dict(pel=(-.02,.60,-.12),rp=(14,0,8),sp=(0,0,-6),hd=(-8,0,0),legL=dict(x=.11,z=0,yaw=10),legR=dict(x=-.30,z=-.62,yaw=-14,heel=58,k=(-.65,-.2,.75))); a['legR']['k']=(-.1,.35,1); a,b=up(a,**ar),up(b,**ar); m=up(mix(a,b,.5),legR=dict(y=.08,x=-.02,z=-.36)); return ex(slug,rep(a,b,m),*g,cam=(-22,7))
curtsy('curtsy-lunge',CR); curtsy('dumbbell-curtsy-lunge',dict(arm=SIDE_DB),*DBL)
