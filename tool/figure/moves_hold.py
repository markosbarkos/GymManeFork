"""hands that hold, press or rest: on the own body, on frames, benches, plates, walls and the floor"""
from moves_fine import *
from moves_arm import SUP as SUP_
from comfort import flesh
import arms as AR
# ================================================================ hands that hold nothing: long when the arm reaches, loosely closed when it swings, soft when it hangs
LONG=HD.shape((-1,1,5,2),(0,2,6,2),(1,3,7,3),(3,4,8,3),(20,12,4,6,5)) if 0 else None
import hands as HD
AHEAD=HD.shape((-3,5,8,4),(0,6,9,4),(3,7,10,5),(7,8,11,5),(30,14,2,8,9)); LONG=HD.shape((-1,0,4,2),(0,1,5,2),(1,2,6,3),(3,3,7,3),(20,12,4,6,5)); WALK=HD.shape((-2,24,36,14),(0,30,44,18),(2,34,48,20),(5,36,48,20),(34,32,12,14,20)); SOFT=HD.shape((-7,5,16,8),(0,9,18,8),(6,11,20,9),(13,9,22,10),(48,16,0,8,10)); RUNF=np.array(HD.curled(.70,.62)); JUMP=HD.shape((-4,10,18,8),(0,13,22,9),(3,15,24,10),(8,16,24,10),(38,20,4,10,12))
def hands_(hp,both='',L='',R=''):
    if both: put(both,free(hp))
    if L: put(L,L=free(hp))
    if R: put(R,R=free(hp))
hands_(AHEAD,'banded-squat bodyweight-squat deep-squat beginner-shrimp-squat eccentric-pistol-squat pistol-squat single-leg-box-squat narrow-stance-squat squat-hold squat-pulse squat-to-overhead-reach skater-squat sissy-squat squat-calf-raise boat-hold hip-airplane prone-t-raise prone-y-raise',L='shrimp-squat')
hands_(LONG,'dead-bug alternating-toe-touch hollow-body-hold hollow-rock v-up swimmers prone-i-raise standing-side-stretch')
hands_(JUMP,'jumping-jack step-jack star-jump tuck-jump jump-squat broad-jump')
hands_(RUNF,'butt-kicks fast-feet high-knees jumping-lunge lateral-shuffle outdoor-run running skater-hop side-hops pogo-hops squat-jack marching belt-squat')
hands_(WALK,'outdoor-walk walking treadmill-incline-walk outdoor-hike shoulder-rolls tibialis-raise single-leg-wall-sit wall-sit bodyweight-romanian-deadlift bodyweight-single-leg-deadlift',L='kettlebell-single-leg-deadlift cable-standing-hip-adduction dumbbell-contralateral-lunge neck-side-stretch',R='barbell-one-arm-snatch kettlebell-clean-and-press kettlebell-front-squat kettlebell-high-pull kettlebell-snatch handgrip kettlebell-turkish-get-up single-arm-dumbbell-bench-press')
hands_(SOFT,'heel-to-toe-walk')
# ================================================================ the left fist in the right palm, in front of the chest
def fistinpalm(slugs,K=(0,-.070,.262),e=(.75,-1,.0)):
    fL=nrm((-.80,.22,.42)); laL=orth(np.array([-.10,-1.,-.10]),fL); mL=np.cross(laL,fL); fR=nrm((.78,.30,.42)); mR=-fL; mR=orth(mR,fR); laR=np.cross(mR,fR)*1.
    def f(p,s):
        RR,XX=rig.pose(settle(bare(p))); R,X=RR[IX['sp5']],XX[IX['sp5']]; k0=X+R@V3(*K); wR=k0+R@(fL*.052+mL*.006)
        return {**bare(p),'armL':dict(g=tuple(k0),lat=tuple(R@laL),fd=tuple(R@fL),e=tuple(R@V3(*e)),curl=.95),'armR':dict(g=tuple(wR),lat=tuple(R@laR),fd=tuple(R@fR),e=tuple(R@(V3(*e)*[-1,1,1])),curl=.3,hb=(pt(8.0)[0],PALM[1]))}
    post(slugs,f); put(slugs,L=free(np.array(HD.curled(.86,.80)),at=(0.,8.6,2.6)),R=touch(at=pt(8.0)[0],tilt=PALM[1],side=(-3.,0.,3.,7.),start=(0,6,4),most=(75.,90.,60.),thumb=(48,20,0,8,14),on='body',still=True))
fistinpalm('curtsy-lunge lateral-lunge sumo-squat bodyweight-cossack-squat squat-side-leg-lift reverse-lunge bodyweight-bulgarian-split-squat')

# ================================================================ fists on the waist: nothing in the way of a raised thigh, the wrists straight
def fisthip(slugs,who='LR',fa=8,fd=40,psi=20):
    f0=nrm(np.array([-cos(rad(fa))*cos(rad(fd)),-sin(rad(fd)),sin(rad(fa))*cos(rad(fd))])); l0=orth(np.array([0,-1.,0]),f0); la0=l0*cos(rad(psi))+np.cross(f0,l0)*sin(rad(psi)); HB_=((0.,12.6,2.6),(0.,0.,0.))
    def f(p,s):
        q=dict(p); was=rig.lite; rig.lite=True; RR,XX=rig.pose(settle(bare(p))); rig.lite=was; R=RR[IX['pelvis']]
        for sd in who: m=np.array([sg(sd),1,1]); c,n=BH.posed(BH.spot(np.array([.15,1.10,-.005])*m),RR,XX); q['arm'+sd]=dict(g=tuple(c),lat=tuple(R@(la0*m)),fd=tuple(R@(f0*m)),e=tuple(RR[IX['sp5']]@(V3(1,.05,-.45)*m)),sw=-6.,hb=HB_,curl=.6)
        return q
    post(slugs,f); put(slugs,**{k:free(np.array(HD.curled(.84,.78)),at=HB_[0],tilt=HB_[1]) for k in who})
fisthip('forward-lunge walking-lunge bodyweight-split-squat step-up')
hold('kneeling-hip-flexor-stretch','LR','tkL',(.105,.640,.085),(0,-1,.0),e=(.5,-.5,-.6),eb=0) if 0 else None
fisthip('banded-monster-walk'); fisthip('ball-side-bend',who='R'); fistinpalm('banded-lateral-walk')
# ================================================================ the back of the hand on the small of the back
def behindback(slugs,sd,p=(.035,1.130,-.110),y=6.5):
    sx=sg(sd); m1=np.array([sx,1,1]); HB_=((0.,y,-1.35),(0.,0.,0.)); sp_=BH.spot(np.array(p)*m1); n0=sp_[3]
    for sl in slugs.split():
        e=BOOK[sl]; best=None
        for al in range(0,181,10):
            f0=orth(np.array([-sx*sin(rad(al)),cos(rad(al)),0.]),n0)
            for sw in range(-60,61,10):
                c=0.
                for u in(0.,.5,1.):
                    q=settle(bare(settle(e.f(u)))); RR,XX=rig.pose(q); P,n=BH.posed(sp_,RR,XX); f=orth(RR[IX['sp2']]@f0,n); la=np.cross(f,n)*sx; a=dict(g=tuple(P+n*.002),lat=tuple(la),fd=tuple(f),e=tuple(RR[IX['sp5']]@V3(sx*1.,-.1,-.6)),sw=float(sw),hb=HB_,curl=.25); _a,S,E,W,Rcl,u_,w,Ru,Rw,Rhd,re=rig.limb(sd,sx,a,RR[IX['sp5']],XX[IX['cl'+sd]]); j=AR.joints(RR[IX['sp5']],sd,sx,u_,w,Ru,Rhd); c+=AR.cost(j)+max(0,re-.98)*400
                if best is None or c<best[0]: best=(c,al,sw,f0,tuple(round(x) for x in j[:6]))
        if best[0]>3: print('uneasy',sl,sd,'behind the back',best[:3],best[4])
        def f(p_,s,b=best): RR,XX=rig.pose(settle(bare(p_))); P,n=BH.posed(sp_,RR,XX); f=orth(RR[IX['sp2']]@b[3],n); return {**p_,'arm'+sd:dict(g=tuple(P+n*.002),lat=tuple(np.cross(f,n)*sx),fd=tuple(f),e=tuple(RR[IX['sp5']]@V3(sx*1.,-.1,-.6)),sw=float(b[2]),hb=HB_,curl=.25)}
        post(sl,f); put(sl,**{sd:free(WALK,at=HB_[0],tilt=HB_[1])})
behindback('one-arm-push-up','R')
# ================================================================ one hold that slides into another, or a hand that comes and takes hold
def _blend(a,b,w):
    """between two arms given by the hand: place, turn, elbow"""
    ha,hb_=a['Rh'],b['Rh']; o=dict(b); o['g']=tuple(np.asarray(a['g'],float)*(1-w)+np.asarray(b['g'],float)*w); o['Rh']=ha@powR(ha.T@hb_,w); o['e']=tuple(nrm(a['e'])*(1-w)+nrm(b['e'])*w); o['sw']=a.get('sw',0.)*(1-w)+b.get('sw',0.)*w; return o
def slide(slugs,who,bone,pA,pB,fA,fB,eA=(.6,-.6,-.4),eB=None,eb=1,hb=PALM,spins=range(-60,61,15),th=(48,24,2,10,12),side=(1.,0.,0.,-1.),start=(-4,2,2),most=(80.,90.,56.),ez=None,keep=(0.,1.),**k):
    """the hand lies on pA at the start and on pB at the end (left-hand numbers)"""
    eB=eA if eB is None else eB
    for sl in slugs.split():
        for sd in who:
            m1=np.array([sg(sd),1,1]); b=bone+sd if bone in('tk','ca','ft','cb') else bone; r=[BH.place(sl,sd,b,np.array(p,float)*m1,np.array(f0,float)*m1,spins,e,eb=eb,hb=hb,side=side,start=start,most=most,us=(u,),**k) for p,f0,e,u in((pA,fA,eA,keep[0]),(pB,fB,eB,keep[1]))]
            for x in r:
                if x[0]-x[3]*1.3>1.2 or x[3]>2.6: print('uneasy',sl,sd,round(x[0],1),'inside',round(x[3],1),'spin',x[2],'swing',x[1]['sw'],[tuple(round(y) for y in j) for j in x[4]])
            def f(p_,s,sd=sd,r=r): was=rig.lite; rig.lite=True; q=rig.pose(settle({a:v for a,v in p_.items() if a[:3]!='arm'})); rig.lite=was; w=ease_(s) if ez is None else ez(s); return {**p_,'arm'+sd:_blend(BH.armof(sd,*q,r[0][1],eA,eb,(0,0)),BH.armof(sd,*q,r[1][1],eB,eb,(0,0)),w)}
            post(sl,f); put(sl,**{sd:touch(on='body',at=hb[0],tilt=hb[1],side=side,start=start,most=most,thumb=th,still=False)})
# ---------------- one foot held behind the body
INST=dict(hb=pt(8.),th=(44,30,2,14,20),start=(0,6,6),most=(84.,96.,60.),spins=range(-45,46,15))
def quadlegs(p,s): return {**p,'legR':dict(p['legR'],fk=(1-11*s,3,0),kn=143+6*s,an=-34)}
post('standing-quad-stretch',quadlegs)
def shrimplegs(p,s): f,a,t=p['legR']['fk']; return {**p,'legR':dict(p['legR'],fk=(-12+26*ease_(s),3,0),kn=150,an=-34)}
post('shrimp-squat weighted-shrimp-squat advanced-shrimp-squat',shrimplegs); hold('standing-quad-stretch shrimp-squat weighted-shrimp-squat advanced-shrimp-squat','R','ftR',(-.237,.069,.052),(.175,.866,.47),e=(.40,-.1,-1),eb=0,**INST)
hold('advanced-shrimp-squat','L','ftR',(-.206,.056,-.048),(-.49,.866,.07),e=(.40,-.1,-1),eb=0,**INST)
# ---------------- wall hands stand on the wall
post('standing-quad-stretch leg-swings-stretch',lambda p,s:{**p,'armL':dict(g=(.621,1.300,.085),lat=(0,0,-1.),fd=(0,1.,0),e=(.30,-1,-.15),curl=.06)})
# ---------------- seated stretches: the hands start on the legs and slide to the feet
reach('standing-quad-stretch shrimp-squat weighted-shrimp-squat',6,'R',how='body',mode='cap') if 0 else None
slide('butterfly-stretch','LR','ft',(.222,.090,.110),(.222,.090,.110),(-1,0,.2),(-1,0,.2),eA=(.8,-.3,-.4),eb=0,hb=pt(8.),spins=range(-90,91,15),th=(44,30,2,14,20),start=(0,6,6))
slide('seated-forward-fold-stretch','LR','ca',(.165,.505,.100),(.205,.150,.085),(-.2,-1,0),(-.2,-1,.2),eA=(.6,-.7,-.3),eb=0,spins=range(-60,61,15))

# ---------------- one knee comes to the chest: the hands take the shin and draw it in
def takes(slugs,who,bone,p,fdir,s0,s1,e=(.6,-.6,-.4),eb=1,hb=PALM,th=(48,24,2,10,12),side=(1.,0.,0.,-1.),start=(-4,2,2),most=(80.,90.,56.),spins=range(-60,61,15),us=(1.,),rest=WALK,of=None,on='body',**k):
    """from s0 to s1 the hand leaves what it did before and takes hold; p, fdir: true sides"""
    for sl in slugs.split():
        for sd in who:
            r=BH.place(sl,sd,bone,p,fdir,spins,e,eb=eb,hb=hb,side=side,start=start,most=most,us=us,of=of,**k)
            if r[0]-r[3]*1.3>1.2 or r[3]>2.6: print('uneasy',sl,sd,round(r[0],1),'inside',round(r[3],1),'spin',r[2],'swing',r[1]['sw'],[tuple(round(y) for y in j) for j in r[4]])
            def f(p_,s,sd=sd,r=r[1]):
                w=ease_(min(1,max(0,(s-s0)/(s1-s0)))); 
                q={a:v for a,v in p_.items() if a!='arm'+sd and (of is not None or a[:3]!='arm')}; was=rig.lite; rig.lite=True; RR,XX=rig.pose(settle(q)); a1=BH.armof(sd,RR,XX,r,e,eb,(0,0))
                if w>=1: rig.lite=was; return {**p_,'arm'+sd:a1}
                R0,X0=rig.pose(settle(p_)); rig.lite=was; h=IX['hd'+sd]; hw=rig.hold(sd,dict(hb=hb)); S,E,W=X0[IX['ua'+sd]],X0[IX['fb'+sd]],X0[h]; a0=dict(g=tuple(W+R0[h]@(hw['g']-rig.J[h])),Rh=R0[h],hb=hb,e=tuple(nrm(E-(S+W)/2)),sw=0.,cl=(0,0),curl=.25); return {**p_,'arm'+sd:_blend(a0,a1,w)}
            post(sl,f); put(sl,**{sd:dict(touch(on=on,at=hb[0],tilt=hb[1],side=side,start=start,most=most,thumb=th,still=False),open=(s0,s1),rest=np.array(rest))})

takes('knee-to-chest-stretch','L','caL',(.182,.478,.070),(-1,-.15,.2),.36,.72,e=(.8,-.3,-.4),eb=0,us=(.72,1.)); takes('knee-to-chest-stretch','R','caL',(.138,.430,.085),(1,-.15,.2),.40,.76,e=(.8,-.3,-.4),eb=0,us=(.76,1.))
hold('figure-four-stretch','R','tkR',(-.190,.740,-.020),(.35,-.80,-.45),e=(.8,-.4,-.3),eb=0); hold('figure-four-stretch','L','tkR',(-.035,.790,.000),(.10,-.80,-.55),e=(.8,-.4,-.3),eb=0)
def way(p,al,of=None): n=BH.spot(p,of)[3]; f0=orth(np.array([0,-1.,0]) if abs(n[1])<.8 else np.array([0,0,1.]),n); return tuple(f0*cos(rad(al))+np.cross(n,f0)*sin(rad(al)))
# ================================================================ one arm holds the other
ARMH=dict(hb=pt(8.),th=(50,26,2,14,18),start=(0,6,6),most=(86.,96.,60.),spins=range(-45,46,15))
_p=(-.422,1.322,.020); hold('cross-body-shoulder-stretch','L','uaR',_p,way(_p,240,'R'),e=(.7,-1,.1),eb=0,of='R',us=(.5,1.),**ARMH)
_p=(.455,1.225,.010); hold('overhead-triceps-stretch','R','faL',_p,way(_p,210,'L'),e=(.8,.3,.0),eb=0,of='L',**ARMH)
_p=(.062,1.800,.030); hold('neck-side-stretch','R','head',_p,(.45,-.85,.0),e=(1,.25,.12),eb=0,hb=pt(11.),th=(24,14,0,8,10),start=(-4,2,2),most=(50.,50.,40.),spins=range(-60,61,15),sws=range(-36,37,12))

post('self-resisted-curl',lambda p,s:{**p,'armL':dict(fk=(8,30,-28),el=62+60*s,lat=SUP_,we=0,curl=.95)})
_p=(.549,1.128,.176); hold('self-resisted-curl','R','fbL',_p,way(_p,90,'L'),e=(.75,-.9,.15),eb=0,of='L',us=(0.,.5,1.),hb=pt(8.),th=(44,26,2,12,18),start=(0,6,6),most=(80.,90.,56.),spins=range(-90,91,15))
put('self-resisted-curl',L=free(np.array(HD.curled(.80,.74))))
post('wrist-flexor-stretch',lambda p,s:{**p,'armL':dict(p['armL'],g=np.asarray(p['armL']['g'],float)*[0,1,1]+[.005,-.02,0],e=(.4,-1,-.2))})
_p=(.601,1.046,.312); hold('wrist-flexor-stretch','R','f31L',_p,(.0,0,1),e=(.8,-.8,.2),eb=0,of='L',us=(0.,.5,1.),hb=pt(9.5),th=(44,26,2,12,18),start=(0,6,6),most=(80.,90.,56.),spins=range(-90,91,15))
hands_(LONG,L='wrist-flexor-stretch cross-body-shoulder-stretch'.split()[0]); put('cross-body-shoulder-stretch',R=free(WALK))
# ================================================================ front squats: arms crossed over the bar, a hand on top of it at the other shoulder, elbows up
def frontrack(p,s):
    b=np.array(p['bar'],float); q=bare(p); RR,XX=rig.pose(settle(q)); R=RR[IX['sp5']]
    for sd,up_ in(('L',0.),('R',.022)):
        sx=sg(sd); f=nrm(R@V3(-sx*.93,.10,-.36)); m=nrm(R@V3(0,-.90,-.44)); m=orth(m,f); la=np.cross(f,m)*sx; q['arm'+sd]=dict(g=tuple(b+R@V3(-sx*.165,.026+up_*.3,.016)),lat=tuple(la),fd=tuple(f),e=tuple(R@V3(sx*.30,-.42+up_*11,1.)),curl=.3,hb=pt(8.6),cl=(2,12))
    return q
post('front-squat barbell-bench-front-squat',frontrack); put('front-squat barbell-bench-front-squat',touch(at=pt(8.6)[0],tilt=PALM[1],side=(-2.,0.,1.,3.),start=(-4,4,4),most=(60.,60.,40.),thumb=(40,20,4,8,12),on='gear body'))
# ================================================================ twists: the hands stay in front of the breastbone and turn with the trunk
def twistK(u): k=np.sin(2*np.pi*u); return (.0,-.150-.030*abs(k),.300)
def rtwist(p,s):
    q=fistarms(p,twistK(s),(.62,-1,-.05)); return q
def fistarms(p,K,e):
    fL=nrm((-.80,.22,.42)); laL=orth(np.array([-.10,-1.,-.10]),fL); mL=np.cross(laL,fL); fR=nrm((.78,.30,.42)); mR=orth(-fL,fR); laR=np.cross(mR,fR); RR,XX=rig.pose(settle(bare(p))); R,X=RR[IX['sp5']],XX[IX['sp5']]; k0=X+R@V3(*K); wR=k0+R@(fL*.052+mL*.006)
    return {**bare(p),'armL':dict(g=tuple(k0),lat=tuple(R@laL),fd=tuple(R@fL),e=tuple(R@V3(*e)),curl=.95),'armR':dict(g=tuple(wR),lat=tuple(R@laR),fd=tuple(R@fR),e=tuple(R@(V3(*e)*[-1,1,1])),curl=.3,hb=(pt(8.0)[0],PALM[1]))}
fistinpalm('russian-twist'); post('russian-twist',rtwist)
def platearms(p,s):
    """the plate stands between the palms, thumbs up, elbows down"""
    RR,XX=rig.pose(settle(bare(p))); R,X=RR[IX['sp5']],XX[IX['sp5']]; C=X+R@V3(0,twistK(s)[1]+.02,.330); q=bare(p)
    for sd in 'LR': sx=sg(sd); f=nrm(R@V3(-sx*.10,.10,1.)); m=orth(R@V3(-sx*1.,0,0),f); q['arm'+sd]=dict(g=tuple(C+R@V3(sx*.132,0,0)),lat=tuple(np.cross(f,m)*sx),fd=tuple(f),e=tuple(R@V3(sx*.55,-1,-.10)),curl=.3,hb=pt(9.2))
    return {**q,'pc':tuple(C)}
post('weighted-russian-twist',platearms); RIM=touch(at=pt(9.2)[0],tilt=PALM[1],side=(1.,0.,0.,-1.),start=(4,10,8),most=(66.,92.,60.),thumb=(46,40,6,12,18),still=True); put('weighted-russian-twist',RIM)
def kbtwist(p,s):
    RR,XX=rig.pose(settle(bare(p))); R,X=RR[IX['sp5']],XX[IX['sp5']]; k0=X+R@V3(0,twistK(s)[1]+.095,.300); return {**bare(p),**{'arm'+k:dict(g=tuple(k0+R@V3(sx*.0625,-.048,0)),lat=tuple(R@V3(-sx*.06,-1,.10)),e=tuple(R@V3(sx*.5,-1,-.05)),curl=.95) for k,sx in(('L',1),('R',-1))},'kc':tuple(k0),'kR':R}
post('kettlebell-russian-twist',kbtwist); weight('kettlebell-russian-twist',0,G.kettlebell(.088).done()); put('kettlebell-russian-twist',bar(8.6,1.55,10.,we=-8))

# ================================================================ arms crossed on the chest, forearms one above the other
def crossarms(slugs,yL=-.010,yR=.030,x=.150):
    """each hand lies on the front of the other upper arm; the right forearm in front"""
    def f(p,s):
        RR,XX=rig.pose(settle(bare(p))); R,X=RR[IX['sp5']],XX[IX['sp5']]; q=bare(p)
        for sd,y,z,ey in(('L',yL,.150,-1.),('R',yR,.196,-.72)): sx=sg(sd); f_=nrm(R@V3(-sx*.90,.34,-.20)); m=orth(R@V3(sx*.12,.10,-1.),f_); q['arm'+sd]=dict(g=tuple(X+R@V3(-sx*x,y,z)),lat=tuple(np.cross(f_,m)*sx),fd=tuple(f_),e=tuple(R@V3(sx*.55,ey,.42)),curl=.3,hb=pt(9.))
        return q
    post(slugs,f); put(slugs,touch(at=pt(9.)[0],tilt=PALM[1],side=(-2.,0.,1.,3.),start=(0,4,4),most=(60.,60.,40.),thumb=(38,18,0,8,12),on='body'))
crossarms('back-extension chair-squat reverse-nordic-curl sit-up')
# ================================================================ hands on things
# the edge of a chair back: palm on top, fingers over the far side
CHT=touch(at=pt(8.6)[0],tilt=PALM[1],side=(1.,0.,0.,-1.),start=(20,28,16),most=(80.,86.,56.),thumb=(30,58,14,16,20))
post('standing-leg-kickback standing-side-leg-lift',both(lambda p,s,sd,sx:dict(g=(sx*.150,.900,.198),lat=(sx*1.,0,0),fd=(0,-.10,1.),e=(sx*.55,-.6,-.7),curl=.3,hb=pt(8.6)))); put('standing-leg-kickback standing-side-leg-lift',CHT)
# door posts: palm on the outer face, fingers round the far edge
post('doorway-row',lambda p,s:{**p,**{'arm'+k:dict(g=(sg(k)*.500,float(np.asarray(p['arm'+k]['g'],float)[1]),.592),lat=(0,-1.,0),fd=(sg(k)*.10,0,1.),e=(sg(k)*.8,-.7,-.3),curl=.3,hb=pt(7.4)) for k in 'LR'}}); put('doorway-row',touch(at=pt(7.4)[0],tilt=PALM[1],side=(1.,0.,0.,-1.),start=(-2,2,2),most=(70.,100.,60.),thumb=(36,44,10,14,18)))
reach('doorway-row',6,how='toes')
# a plate held at its rim
post('plate-front-raise',lambda p,s:(lambda n,c:{**p,**{'arm'+k:dict(g=c+np.array([sg(k)*.190,0,0]),lat=tuple(orth(np.asarray(p['arm'+k]['lat'],float),nrm(-n))),fd=tuple(-n),e=(sg(k)*.6,-1,-.1),curl=.3,hb=pt(9.0)) for k in 'LR'}})(np.array(p['pn'],float),(np.asarray(p['armL']['g'],float)+np.asarray(p['armR']['g'],float))/2)); put('plate-front-raise',RIM); reach('plate-front-raise',6,mode='cap')
# lying leg curl: the hands hold the sides of the bench beside the head
post('dumbbell-lying-leg-curl',both(lambda p,s,sd,sx:dict(g=(sx*.140,.414,.640),lat=(-sx*.10,-.15,-1.),fd=(-sx*.45,-1,.10),e=(sx*1.,.75,-.20),curl=.6,hb=pt(8.4)))); put('dumbbell-lying-leg-curl',PADG)

# ================================================================ kettlebell halo: the bell is held by its horns and goes round the head, close to it, elbows down in front and up behind
def halo4(u):
    P=stand(.15,10); q=bare(P); t=2*np.pi*u; b=(1-np.cos(t))/2; RR,XX=rig.pose(settle(q)); H=XX[IX['head']]+np.array([0,.005,.012])      # b: 0 in front, 1 behind
    C=H+np.array([.205*np.sin(t),-.055-.075*b+.055*np.sin(t)**2,.235*np.cos(t)-.010*b]); d=nrm(np.array([np.sin(t)*.9,0,np.cos(t)])); up_=nrm(np.array([0,1.,0])*np.cos(np.pi*b*.86)-np.array([0,0,1.])*np.sin(np.pi*b*.86)*1.+np.array([.0,.25*np.sin(t)**2,0])); ax=orth(np.array([1.,0,0]),up_)      # up_: from the hands to the bell
    for sd,sx in(('L',1),('R',-1)): q['arm'+sd]=dict(g=tuple(C+ax*sx*.0625),lat=tuple(nrm(-up_-ax*sx*.06)),e=(sx*(.45+.35*b),-1+1.9*b,.35+.25*b),we=-6,curl=.95)
    q['kc']=tuple(C-up_*.048); q['kR']=np.stack([ax,-up_,np.cross(ax,-up_)],1); q['hd']=(-3+6*b,-4*np.sin(t),0); return q
def halogear(sl): e=BOOK[sl]; e.f=halo4; weight(sl,0,G.kettlebell(.082).done()); put(sl,bar(8.6,1.55,10.))
halogear('kettlebell-halo')
# ================================================================ kettlebell under the thigh: the free hand opens, comes to the handle and closes before the other one lets go
def openhand(sl):
    for k in 'LR': put(sl,**{k:dict(bar(9.4,1.6,6.,we=0))})
openhand('kettlebell-lunge-pass-through')
# ================================================================ arms spread on the floor, palms down
def tee(slugs,y=.034,x=.80):
    def f(p,s):
        q=bare(p); _,XX=rig.pose(settle(q)); q.update({'arm'+k:dict(g=(sg(k)*x,y,float(XX[IX['ua'+k]][2])+.05),lat=(0,0,-1.),fd=(sg(k)*1.,0,.03),e=(sg(k)*.2,1,-.5),curl=.06) for k in 'LR'}); return q
    post(slugs,f); put(slugs,flat(.45,48.)); reach(slugs,5,mode='flat')
tee('lying-knee-rolls windshield-wipers')
# ================================================================ hands on the floor: which way the fingers point, how far they spread
def yaw(slugs,deg_):
    c,s_=cos(rad(deg_)),sin(rad(deg_))
    def f(p,s):
        q=dict(p)
        for k in 'LR':
            a=q['arm'+k]
            if 'fd' in a and 'g' in a and abs(np.asarray(a['fd'],float)[1])<.2: q['arm'+k]=dict(a,fd=(sg(k)*s_,0,c),lat=(sg(k)*c,0,-s_))
        return q
    post(slugs,f)
yaw('full-planche straddle-planche adv-tuck-planche tuck-planche planche-lean',120); yaw('pseudo-planche-push-up',115); yaw('frog-stand',24); yaw('push-up negative-push-up decline-push-up incline-push-up weighted-push-up explosive-push-up scapular-push-up single-leg-push-up spiderman-push-up knee-push-up high-plank plank-jack plank-leg-lift bear-plank',14); yaw('wide-push-up',32); yaw('archer-push-up typewriter-push-up',48); yaw('diamond-push-up',-18); yaw('hindu-push-up pike-push-up',12); yaw('handstand-push-up freestanding-handstand wall-handstand-hold wall-handstand-push-up wall-walk',18); yaw('crab-walk tabletop-bridge',50); yaw('reverse-plank',28); yaw('tabletop-toe-taps',50)
F_=lambda sp,az:flat(sp,az)
put('push-up negative-push-up decline-push-up weighted-push-up scapular-push-up knee-push-up single-leg-push-up spiderman-push-up hip-switch',F_(.60,54.)); put('wide-push-up archer-push-up typewriter-push-up',F_(.80,60.)); put('diamond-push-up',F_(.12,78.)); put('explosive-push-up staggered-push-up incline-push-up hindu-push-up',F_(.70,58.)); put('one-arm-push-up',L=F_(1.0,64.))
put('full-planche straddle-planche adv-tuck-planche tuck-planche planche-lean pseudo-planche-push-up',F_(.95,64.)); put('frog-stand freestanding-handstand handstand-push-up wall-handstand-hold wall-handstand-push-up',F_(1.0,66.)); put('pike-push-up feet-elevated-pike-push-up downward-dog wall-walk inchworm',F_(.85,60.))
put('high-plank plank-jack plank-leg-lift bear-plank bear-crawl mountain-climber cross-body-mountain-climber burpee half-burpee sprawl squat-thrust',F_(.50,52.)); put('bird-dog cat-cow-stretch donkey-kick fire-hydrant banded-donkey-kick banded-fire-hydrant thread-the-needle wrist-prep',F_(.35,46.)); put('crab-walk tabletop-bridge tabletop-toe-taps reverse-plank floor-dip',F_(.55,56.)); put('cobra-stretch childs-pose',F_(.45,44.))
put('glute-bridge glute-bridge-hold glute-bridge-march banded-glute-bridge elevated-glute-bridge long-lever-bridge single-leg-glute-bridge lying-hamstring-walkout stability-ball-hamstring-curl ring-hamstring-curl pelvic-tilt heel-slides',F_(.10,34.)); put('lying-leg-raise lying-knee-raise reverse-crunch flutter-kick scissor-kicks',F_(.05,30.)); put('frog-pump banded-frog-pump',F_(.25,40.))
put('plank body-saw plank-hip-dips weighted-plank knee-plank dolphin-push-up spiderman-plank plank-to-push-up bodyweight-tricep-extension',F_(.20,38.)); put('side-plank side-plank-hip-dip side-plank-leg-lift knee-side-plank copenhagen-plank',L=F_(.40,48.)) if 0 else None
put('wall-push-up wall-calf-stretch wall-slide doorway-chest-stretch',F_(.45,50.))
