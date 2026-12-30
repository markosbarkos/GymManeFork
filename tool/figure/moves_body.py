"""the layer on top: hands, grips and joints as a real body has them"""
from moves_true import *
from arms import *
import handbook as HB
from handbook import put,bar,flat,free,touch
def setarm(slugs,sd,d): post(slugs,lambda p,s:{**p,'arm'+sd:dict(d(p,s) if callable(d) else d)})
import bodyhand as BH
def onbody(slugs,who,bone,pt,spins,e,want=None,cl=(0,0),eb=1,th=(52,22,0,10,12),side=(1.,0.,0.,-1.),start=(-6,0,0),most=(70.,80.,50.),sink=.001,at=PALM,still=True,when=None,sws=range(-60,61,12),**k):
    """the hand rests on the own body: pt is a point near the skin of the resting body (left side); spins and want: 0 fingers forward, 90 up, -90 down, 180 back"""
    want=want if want is not None else spins[len(spins)//2]
    for sl in slugs.split():
        for sd in who:
            sx=1 if sd=='L' else -1; mir=np.array([sx,1,1]); b=bone if bone[-1] not in 'LR' or bone in('head','pelvis') else bone[:-1]+sd; p0=np.array(pt,float)*mir; n=BH.spot(p0)[3]*mir; f0=frame_(n,want)[1]*mir; tn=1 if np.cross(n*mir,f0)@(frame_(n,want+10)[1]*mir)>0 else -1
            r=BH.place(sl,sd,b,p0,f0,[(x-want)*tn for x in spins],e,eb=1 if eb else 0,hb=at,cl=cl,sws=sws,side=side,start=start,most=most,lift0=-sink)
            if r[0]-r[3]*1.3>1.2 or r[3]>2.6: print('uneasy',sl,sd,round(r[0],1),'inside',round(r[3],1),'lift',round(r[1]['lift']*100,1),[tuple(round(x) for x in j) for j in r[4]])
            def f(p,s,sd=sd,r=r[1]): was=rig.lite; rig.lite=True; q=rig.pose(settle({x:v for x,v in p.items() if x[:3]!='arm'})); rig.lite=was; return {**p,'arm'+sd:BH.armof(sd,*q,r,e,1 if eb else 0,cl)}
            post(sl,f); put(sl,**{sd:touch(on='body',at=at[0],tilt=at[1],side=side,start=start,most=most,thumb=th,still=still)})
def hold(slugs,who,bone,p,fdir,e=(.6,-.6,-.4),eb=1,of=None,th=(48,24,2,10,12),side=(1.,0.,0.,-1.),start=(-4,2,2),most=(80.,90.,56.),hb=PALM,still=True,on='body',cl=(0,0),spins=range(-60,61,15),tell=True,**k):
    """a hand lies on or closes around a part of the body. p: a point near the skin of the resting body; fdir: where the fingers point there; of: the arm whose skin it is"""
    for sl in slugs.split():
        for sd in who:
            r=BH.place(sl,sd,bone,p,fdir,spins,e,eb=eb,of=of,hb=hb,cl=cl,side=side,start=start,most=most,**k)
            if tell and(r[0]-r[3]*1.3>1.2 or r[3]>2.6): print('uneasy',sl,sd,round(r[0],1),'inside',round(r[3],1),'lift',round(r[1]['lift']*100,1),'spin',r[2],'swing',r[1]['sw'],[tuple(round(x) for x in j) for j in r[4]])
            def f(p_,s,sd=sd,r=r[1]):
                q={a:v for a,v in p_.items() if a!='arm'+sd and (of is not None or a[:3]!='arm')}; was=rig.lite; rig.lite=True; q=rig.pose(settle(q)); rig.lite=was; return {**p_,'arm'+sd:BH.armof(sd,*q,r,e,eb,cl)}
            post(sl,f); put(sl,**{sd:touch(on=on,at=hb[0],tilt=hb[1],side=side,start=start,most=most,thumb=th,still=still)})
# ================================================================ handles that turn with the hand (dumbbells, bands, ropes, cable handles): the wrist never has to bend far sideways
for _s in 'arm-circles arnold-press ball-curl-leg-raised ball-curl-leg-raised-alternating ball-seated-curl ball-side-bend band-biceps-curl band-calf-raise band-chest-fly band-pass-through band-pull-apart band-reverse-fly band-upright-row banded-dead-bug banded-face-pull banded-lat-pulldown banded-overhead-pull-apart banded-pallof-press banded-row banded-woodchop bayesian-cable-curl bicep-curl cable-bent-over-rear-delt-raise cable-crunch cable-fly cable-internal-rotation cable-kneeling-concentration-extension cable-lateral-raise cable-pull-through cable-rear-delt-fly chest-supported-row concentration-curl cross-body-hammer-curl decline-dumbbell-press deficit-reverse-lunge dumbbell-alternate-hammer-preacher-curl dumbbell-alternate-preacher-curl dumbbell-around-pullover dumbbell-bench-press dumbbell-bench-squat dumbbell-bent-over-row dumbbell-close-grip-press dumbbell-contralateral-lunge dumbbell-curtsy-lunge dumbbell-decline-fly dumbbell-decline-triceps-extension dumbbell-fly dumbbell-forward-lunge dumbbell-incline-y-raise dumbbell-lateral-lunge dumbbell-lying-triceps-extension dumbbell-preacher-curl dumbbell-reverse-curl dumbbell-reverse-lunge dumbbell-romanian-deadlift dumbbell-seated-one-leg-calf-raise dumbbell-shrug dumbbell-side-bend dumbbell-squat dumbbell-step-up dumbbell-sumo-deadlift dumbbell-upright-row face-pull flat-bench-cable-fly front-foot-elevated-split-squat front-raise hammer-curl incline-cable-fly incline-dumbbell-curl incline-dumbbell-fly incline-dumbbell-hammer-press incline-dumbbell-press incline-hammer-curl jump-rope lateral-raise lying-rear-lateral-raise machine-lateral-raise neutral-grip-floor-press one-arm-dumbbell-row overhead-tricep-extension rear-delt-fly rope-hammer-curl rope-tricep-pushdown seated-dumbbell-curl seated-dumbbell-press self-resisted-curl single-arm-cable-curl single-arm-cable-pushdown single-arm-cable-row single-arm-dumbbell-bench-press single-arm-dumbbell-shoulder-press single-arm-dumbbell-tricep-extension single-leg-calf-raise single-leg-romanian-deadlift split-squat standing-dumbbell-press stork-stance-curl tate-press towel-biceps-curl towel-hamstring-curl towel-row towel-twist tricep-kickback zottman-curl'.split():
    for _k in 'LR': HB.LOOSE[(_s,_k)]=(-12.,20.)
for _s in 'machine-chest-press incline-chest-press-machine decline-chest-press-machine machine-row machine-shoulder-press pec-deck reverse-pec-deck vertical-climber swim-bench skierg'.split():
    for _k in 'LR': HB.LOOSE[(_s,_k)]=(-20.,28.)
# ================================================================ hands on the hips: palm on the crest of the hip, fingers forward and down, thumb behind
HIPPT=(.165,1.085,.010)
onbody('banded-standing-hip-abduction bent-knee-calf-raise one-leg-stand step-down','LR','pelvis',HIPPT,(-60,-50,-40,-30,-20),(1,.05,-.45),want=-38)
onbody('single-arm-dumbbell-shoulder-press single-arm-dumbbell-tricep-extension kettlebell-one-arm-military-press kettlebell-push-press landmine-press cable-standing-hip-adduction cable-standing-hip-abduction single-arm-cable-curl bayesian-cable-curl single-arm-cable-pushdown leg-swings-stretch side-plank side-plank-hip-dip side-plank-leg-lift knee-side-plank copenhagen-plank','R','pelvis',HIPPT,(-60,-50,-40,-30,-20),(1,.05,-.45),want=-38)
def bare(p): return {k:v for k,v in p.items() if k[:3]!='arm'}
def both(f):
    """arms from one description of the left side: f(p,s,sd,sx) -> arm"""
    return lambda p,s:{**bare(p),**{'arm'+k:f(p,s,k,sg(k)) for k in 'LR'}}
V3=lambda *a:np.array(a,float)
SK=lambda y:round(3.013-.112*y,3)      # how far the skin of the palm is from the bones, y cm from the wrist
def pt(y,x=0.): return ((x,float(y),SK(y)-.08*x),PALM[1])
# ================================================================ hands behind the head: fingers on the back of the head, elbows wide
HD_BACK=dict(bone='head',pt=(.055,1.745,-.045),spins=(150,160,170,180,190,200),e=(1,.05,-.10),want=178,at=pt(13.5),th=(30,16,8,10,10),start=(-4,2,2),most=(60.,60.,40.))
onbody('crunch bicycle-crunch cross-body-crunch vertical-leg-crunch bodyweight-good-morning standing-knee-to-elbow','LR',**HD_BACK); onbody('kettlebell-side-bend dumbbell-side-bend','R',**HD_BACK)
# ================================================================ arms crossed on the chest, the right one in front
for _s in('chair-squat','reverse-nordic-curl','sit-up'):
    onbody(_s,'L','sp5',(-.120,1.462,.085),(140,155,170,185,200),(.25,-1,.12),want=170,at=pt(8.),th=(45,20,0,8,10)); onbody(_s,'R','sp5',(-.150,1.425,.080),(140,155,170,185,200),(.40,-.75,.75),want=165,at=pt(8.),th=(45,20,0,8,10))
# ================================================================ palms pressed together in front of the chest
def pray(y,z): return both(lambda p,s,sd,sx:(lambda R,X:dict(g=tuple(X+R@V3(0,y,z)),lat=tuple(R@V3(0,.12,1)),fd=tuple(R@V3(0,1,-.12)),e=tuple(R@V3(sx*1.,-.35,.25)),curl=.05))(*(lambda RR,XX:(RR[IX['sp5']],XX[IX['sp5']]))(*rig.pose(settle(bare(p))))))
post('deep-squat-hold',pray(-.045,.235)); put('deep-squat-hold',dict(flat(.12,az=20.),kind='free',hp=HD.shape((1.5,0,0,0),(0,0,0,0),(0,0,0,0),(-1.5,0,0,0),(18,6,0,4,2)),at=pt(8.)[0],tilt=PALM[1]))
# ================================================================ a weight held by its upper plate, cupped from below with both hands: goblet, overhead and lying presses with one dumbbell
CUP=((0.,6.5,SK(6.5)),PALM[1]); CUPT=dict(at=CUP[0],tilt=CUP[1],side=(-5.,-1.,4.,9.),start=(0,6,6),most=(62.,72.,50.),thumb=(58,16,-8,8,10))
def cup(C,A,Z,R_,phi=30,tau=56,e=(.38,-1,.12),Re=np.eye(3)):
    """C the middle of the under side of the plate, A out through the plate, Z the way the fingers open; both arms and the turn of the weight"""
    A=nrm(A); Z=orth(np.asarray(Z,float),A); Xv=np.cross(A,Z); o={}
    if Xv[0]<0: Xv=-Xv
    for sd,sx in(('L',1),('R',-1)): r=Xv*sx*cos(rad(phi))+Z*sin(rad(phi)); m=A*cos(rad(tau))-r*sin(rad(tau)); f=A*sin(rad(tau))+r*cos(rad(tau)); o['arm'+sd]=dict(g=tuple(C+r*R_),lat=tuple(np.cross(f,m)*sx),fd=tuple(f),e=tuple(Re@(V3(*e)*[sx,1,1])),curl=.4,hb=CUP)
    return o,np.stack([A,np.cross(Z,A),Z],1)
def weight(slug,i,mesh):
    """the gear number i follows p['kc'], p['kR']"""
    e=BOOK[slug]; h=(lambda c:(np.array(c.p['kR'],float),np.array(c.p['kc'],float))); g=[(h,mesh)]; e.gear=[g[0] if k==i else x for k,x in enumerate(e.gear)]
def goblet2(slugs,C=(0,-.012,.225),half=.095,R_=.070,lean=0.,**k):
    def f(p,s):
        RR,XX=rig.pose(settle(bare(p))); R,X=RR[IX['sp5']],XX[IX['sp5']]; A=R@V3(0,cos(rad(lean)),sin(rad(lean))); c=X+R@V3(*C); o,M=cup(c,A,R@V3(0,0,1),R_,Re=R,**k); return {**bare(p),**o,'kc':tuple(c-A*half),'kR':M}
    for sl in slugs.split(): post(sl,f); weight(sl,0,G.dumbbell(.32,.070).done()); put(sl,touch(**CUPT))
goblet2('goblet-squat cossack-squat heel-elevated-goblet-squat')
# ---------------- one dumbbell over the head or over the chest: it hangs from its upper plate, the lower plate between the forearms
UP_=V3(0,1,0)
def overcup(slugs,i,R_=.068,L_=.30,tau=30,phi=48,k=.35,back=(0,0,-1.),el=8,mode='cap'):
    half=L_/2-.065
    def f(p,s):
        _,RR,XX=look(p); E=(XX[IX['faL']]+XX[IX['faR']])/2; W=(XX[IX['hdL']]+XX[IX['hdR']])/2; d=nrm((W-E)*[0,1,1]); A=nrm(UP_*(1-k)+d*k); g=(np.asarray(p['armL']['g'],float)+np.asarray(p['armR']['g'],float))/2; c=g+d*.01; o,M=cup(c,A,V3(*back),R_,phi=phi,tau=tau,e=tuple(p['armL']['e'])); return {**bare(p),**o,'kc':tuple(c-A*half),'kR':M}
    for sl in slugs.split(): post(sl,f); weight(sl,i,G.dumbbell(L_,R_).done()); put(sl,touch(**{**CUPT,'side':(-3.,0.,3.,7.),'start':(0,3,3),'most':(45.,60.,45.),'thumb':(48,20,0,8,10)}))
    reach(slugs,el,how='pair',mode=mode)
overcup('dumbbell-pullover',0,el=16,mode='flat'); overcup('single-dumbbell-skullcrusher',1,R_=.066); overcup('dumbbell-overhead-tricep-extension',0,R_=.066)
# ---------------- one dumbbell hanging between the legs: palms on both sides of the upper plate, fingers hooked under it
HOOKP=dict(at=((0.,9.6,SK(9.6)),PALM[1]),t=dict(at=(0.,9.6,SK(9.6)),tilt=PALM[1],side=(1.,0.,0.,-1.),start=(6,16,10),most=(34.,102.,66.),thumb=(26,34,18,14,16)))
def sumodb(p,s):
    g=(np.asarray(p['armL']['g'],float)+np.asarray(p['armR']['g'],float))/2; T_=g-[0,.10,0]; q=bare(p)
    for k,sx in(('L',1),('R',-1)): q['arm'+k]=dict(g=(sx*.070,T_[1],T_[2]),lat=(0,0,-1.),fd=(-sx*.10,-1,0),e=(sx*.6,-.3,-1),curl=.6,hb=HOOKP['at'])
    return {**q,'kc':tuple(T_-[0,.12,0]),'kR':np.stack([UP_,V3(0,0,1),V3(1,0,0)],1)}
post('dumbbell-sumo-squat',sumodb); weight('dumbbell-sumo-squat',0,G.dumbbell(.32,.070).done()); put('dumbbell-sumo-squat',touch(**HOOKP['t'])); reach('dumbbell-sumo-squat',4,mode='flat',how='pair')
# ---------------- a kettlebell in front of the chest, one hand on each side of the handle
def horns(slugs,K=(0,.125,.268),e=(.32,-1,.05),y=8.6,beta=10.):
    def f(p,s):
        RR,XX=rig.pose(settle(bare(p))); R,X=RR[IX['sp5']],XX[IX['sp5']]; k0=X+R@V3(*K); return {**bare(p),**{'arm'+k:dict(g=tuple(k0+R@V3(sx*.0625,-.048,0)),lat=tuple(R@V3(-sx*.06,-1,.10)),e=tuple(R@V3(sx*e[0],e[1],e[2])),curl=.95) for k,sx in(('L',1),('R',-1))},'kc':tuple(k0),'kR':R}
    for sl in slugs.split(): post(sl,f); weight(sl,0,G.kettlebell().done()); put(sl,bar(y,1.55,beta,we=-8))
horns('kettlebell-goblet-squat')
# ---------------- the end of a landmine bar, one hand above the other
def stacked(slugs,lat=-1,gap=.092,at_=0.,y=8.2,beta=8.,thumb='lock',we=None,e=None):
    P0=V3(0,.03,2.02)
    def f(p,s):
        g=(np.asarray(p['armL']['g'],float)+np.asarray(p['armR']['g'],float))/2; a=nrm(g-P0); q=dict(p)
        for k,o in(('L',at_),('R',at_-gap)): b={x:v for x,v in p['arm'+k].items() if x not in('fd','Rh','we')}; b.update(g=tuple(g+a*o),lat=tuple(a*lat),curl=.95); q['arm'+k]=b
        if e is not None:
            for k,sx in(('L',1),('R',-1)): q['arm'+k]['e']=(sx*e[0],e[1],e[2])
        return q
    post(slugs,f); put(slugs,bar(y,2.4,beta,thumb,we=we))
stacked('landmine-squat',at_=.030,e=(.35,-1,-.05)); stacked('landmine-rotation',at_=.030); stacked('landmine-romanian-deadlift',lat=1,at_=.045,y=9.6,we=0)
# ================================================================ hands on the edge of a bench or a chair: palms on top, fingers over the front edge
EDGE=dict(at=PALM[0],tilt=PALM[1],side=(-2.,0.,1.,3.),start=(12,10,8),most=(86.,62.,45.),thumb=(48,14,-4,8,6))
def edge(slugs,y,z,x=.225,yaw=6,e=(.30,.15,-1)):
    def f(p,s,sd,sx): a=rad(yaw); return dict(g=(sx*x,y,z),lat=(sx*cos(a),0,-sin(a)),fd=(sx*sin(a),0,cos(a)),e=(sx*e[0],e[1],e[2]),curl=.3,hb=PALM)
    post(slugs,both(f)); put(slugs,touch(**EDGE))
edge('bench-dip triceps-dip weighted-bench-dip',.445,.012); edge('chair-dip',.455,.014)
def sideedge(p,s,sd,sx): return dict(g=(sx*.118,.445,-.235),lat=(0,0,-1.) ,fd=(sx*1.,0,.12),e=(sx*.45,.1,-1),curl=.3,hb=PALM)
post('seated-knee-tuck',both(sideedge)); put('seated-knee-tuck',touch(**{**EDGE,'thumb':(40,16,0,8,6)}))
# lying on a bench: the hands hold its edges next to the head, fingers under the pad, thumbs on top
def padgrip(z,e=(.55,1,.35),y=.412): return both(lambda p,s,sd,sx:dict(g=(sx*.140,y,z),lat=(0,0,-1.),fd=(-sx*.12,-1,0),e=(sx*e[0],e[1],e[2]),curl=.6,hb=pt(8.4)))
PADG=touch(at=pt(8.4)[0],tilt=PALM[1],side=(1.,0.,0.,-1.),start=(8,18,12),most=(40.,104.,70.),thumb=(30,40,20,20,20))
post('dragon-flag',padgrip(-.660)); post('bench-leg-raise',padgrip(-.480,e=(.8,1,.1))); put('dragon-flag bench-leg-raise',PADG)
# ================================================================ a dumbbell across the hips: the palms hold its outer plates from the sides, elbows down beside the ribs
def hipdb(p,s,sd,sx):
    RR,XX=rig.pose(settle(bare(p))); R,X=RR[IX['pelvis']],XX[IX['pelvis']]; return dict(g=tuple(X+R@V3(sx*.206,.088+.010,.188)),lat=tuple(R@V3(0,0,-1.)),fd=tuple(R@V3(-sx*.16,-1,.10)),e=tuple(RR[IX['sp5']]@V3(sx*1.,.25,-.55)),curl=.3,hb=pt(8.))
post('dumbbell-glute-bridge dumbbell-hip-thrust',both(hipdb)); put('dumbbell-glute-bridge dumbbell-hip-thrust',touch(at=pt(8.)[0],tilt=PALM[1],side=(-4.,0.,3.,7.),start=(0,6,6),most=(50.,70.,50.),thumb=(58,16,-6,8,10)))
# ================================================================ the free hand on the thigh or the knee, fingers over the inner side
THT=dict(th=(52,18,0,8,10),start=(-4,0,0),most=(60.,60.,40.),hb=pt(7.5),spins=range(-75,76,15),eb=0)      # p on the top of the thigh, two thirds of the way to the knee
hold('concentration-curl cable-kneeling-concentration-extension','R','tkR',(-.137,.640,.125),(.60,-.80,0),e=(.8,.05,-.45),**THT)
hold('meadows-row','R','tkR',(-.135,.655,.125),(.60,-.80,0),e=(.7,-.1,-.6),**THT); hold('single-arm-cable-row','R','tkR',(-.135,.660,.125),(.45,-.90,0),e=(.7,-.1,-.6),**THT); hold('cable-bent-over-rear-delt-raise','R','tkR',(-.140,.620,.125),(.60,-.80,0),e=(.8,-.1,-.4),**THT)
for _k,_x in(('L',1),('R',-1)): hold('chin-tuck shoulder-blade-squeeze',_k,'tk'+_k,(_x*.133,.680,.125),(-_x*.35,-.94,0),e=(.5,-.6,-.7),**THT)
# ---------------- the free hand on the small of the back
# ================================================================ bar on the back: hands a hand's breadth outside the shoulders, elbows under the bar
def narrow(slugs,dx):
    def f(p,s):
        q=dict(p)
        for k in 'LR': a=dict(p['arm'+k]); a['g']=np.asarray(a['g'],float)-[sg(k)*dx,0,0]; q['arm'+k]=a
        return q
    post(slugs,f)
narrow('barbell-full-squat barbell-wide-squat barbell-bench-squat barbell-one-leg-squat barbell-lunge barbell-reverse-lunge barbell-single-leg-split-squat barbell-step-up barbell-calf-raise rocking-calf-raise good-morning smith-good-morning smith-machine-squat smith-hack-squat smith-machine-split-squat smith-machine-bulgarian-split-squat smith-machine-reverse-lunge smith-calf-raise',.048)
# ================================================================ upright rows: hands wide, elbows no higher than the shoulders, the bar to the lower chest
def upright(slugs,x0,x1,top,y1=1.371):
    def f(p,s):
        q=dict(p); y=float(np.asarray(p['armL']['g'],float)[1]); y0=.82; dy=(top-y0)/(y1-y0) if y>y0 else 1.; ny=y0+(y-y0)*dy; k=min(1,max(0,(y-y0)/(y1-y0)))
        for sd in 'LR': a=dict(p['arm'+sd]); g=np.asarray(a['g'],float); a['g']=np.array([sg(sd)*(x0+(x1-x0)*k),ny,g[2]+.012*k]); a['e']=np.array([sg(sd)*1.,.30,-.25]); q['arm'+sd]=a
        if 'bar' in p: b=np.asarray(p['bar'],float); q['bar']=(float(b[0]),float(b[1]+ny-y),float(b[2]+.012*k))
        return q
    post(slugs,f)
upright('upright-row',.285,.285,1.245); upright('smith-upright-row',.295,.295,1.245,1.353); upright('cable-upright-row',.205,.205,1.215); upright('dumbbell-upright-row',.215,.270,1.245); upright('band-upright-row',.150,.250,1.245)

