"""the hands of every exercise: what each hand does, where the bar lies in the palm, how the thumb goes, how the wrist bends"""
import numpy as np
import hands as HD, grasps as GS
FREE=((0.,10.5,3.4),(0.,0.,0.))
H={}
def put(slugs,both=None,L=None,R=None):
    """what the hands of these exercises do; a later line changes only what it names"""
    for s in slugs.split():
        d=H.setdefault(s,{})
        for sd,x in(('L',L or both),('R',R or both)):
            if x is not None: d[sd]=x
def bar(y=9.,r=1.5,beta=8.,thumb='lock',we=None,**k): return dict(kind='bar',y=y,r=r,beta=beta,thumb=thumb,we=we,**k)
def flat(sp=.6,az=52.,we=None,**k): return dict(kind='flat',sp=sp,az=az,we=we,**k)
def touch(at=(0.,7.5,2.10),tilt=(0.,-6.4,-4.6),side=(1.5,0.,0.,-1.),start=(0,0,0),most=(88.,100.,60.),thumb=(40,35,10,12,14),on='gear',reach=None,easy=False,still=True,we=None,**k):
    """a hand that closes on what is really there: the weight, the bench, the own body. at/tilt: where and how the surface lies in the palm"""
    return dict(kind='touch',at=tuple(at),tilt=tuple(tilt),side=side,start=start,most=most,thumb=thumb,on=on,reach=reach,easy=easy,still=still,we=we,**k)
def free(hp=None,at=None,tilt=(0,0,0),we=None,**k): return dict(kind='free',hp=hp,at=at,tilt=tilt,we=we,**k)
BAR=bar(); FLAT=flat(); OPEN=free()
# ================================================================ bars that hang from the fingers: the bar lies at the root of the fingers, the wrist is straight
HOOK=bar(9.9,1.45,6.); HANG=bar(9.9,1.6,6.)
put('deadlift sumo-deadlift barbell-hack-squat',bar(9.9,1.45,6.,'hook',we=0)); put('romanian-deadlift rack-pull smith-machine-romanian-deadlift',bar(9.9,1.45,6.,we=0)); put('shrug smith-shrug cable-shrug',bar(9.8,1.45,6.,we=0)); put('trap-bar-deadlift',bar(9.8,1.55,6.,we=0))
put('dead-hang scapular-pull-up active-hang arch-hang hanging-knee-raise hanging-leg-raise',bar(10.1,1.6,5.,we=0)); put('pull-up weighted-pull-up negative-pull-up assisted-pull-up l-sit-pull-up archer-pull-up',bar(9.8,1.6,7.,we=0)); put('high-pull-up',bar(9.0,1.6,9.,'over',we=0)); put('bar-muscle-up band-muscle-up',bar(8.6,1.6,10.,'over'))
put('chin-up weighted-chin-up assisted-chin-up',bar(9.7,1.6,8.,we=0)); put('neutral-grip-pull-up commando-pull-up',bar(9.7,1.6,9.,we=0)); put('towel-pull-up',bar(9.4,1.35,10.)); put('ring-pull-up ring-chin-up',bar(9.7,1.65,8.,we=0))
put('full-front-lever straddle-front-lever one-leg-front-lever adv-tuck-front-lever tuck-front-lever',bar(9.7,1.6,7.,'over',we=0)); put('full-back-lever straddle-back-lever adv-tuck-back-lever tuck-back-lever skin-the-cat',bar(9.8,1.65,7.,we=0)); put('human-flag-hold tuck-human-flag',bar(8.8,2.35,8.))
put('dumbbell-romanian-deadlift single-leg-romanian-deadlift dumbbell-sumo-deadlift dumbbell-shrug',bar(9.8,1.5,6.,we=0)); put('kettlebell-farmer-carry kettlebell-shrug kettlebell-reverse-lunge kettlebell-romanian-deadlift kettlebell-sumo-deadlift',bar(9.9,1.6,5.,we=0)); put('kettlebell-single-leg-deadlift',R=bar(9.9,1.6,5.,we=0)); put('kettlebell-side-bend',L=bar(9.9,1.6,5.,we=0)); put('dumbbell-side-bend',L=bar(9.8,1.5,6.,we=0)); put('ball-side-bend',L=bar(9.8,1.5,6.,we=0))
put('kettlebell-swing',bar(10.2,1.6,4.,'over',we=0))
# dumbbells that hang at the sides while the legs work
put('dumbbell-squat dumbbell-bench-squat dumbbell-forward-lunge dumbbell-reverse-lunge dumbbell-curtsy-lunge dumbbell-lateral-lunge deficit-reverse-lunge front-foot-elevated-split-squat split-squat dumbbell-step-up',bar(9.6,1.5,8.,we=0)); put('dumbbell-contralateral-lunge',R=bar(9.6,1.5,8.,we=0)); put('single-leg-calf-raise',L=bar(9.6,1.5,8.,we=0),R=bar(9.0,1.75,9.)); put('dumbbell-seated-one-leg-calf-raise',L=bar(9.2,1.5,9.)); put('band-calf-raise',bar(9.2,.8,9.))
# ================================================================ rows and pulls: hooked fingers, straight wrist
put('barbell-row pendlay-row barbell-rear-delt-row smith-rear-delt-row',bar(9.6,1.45,7.,we=0)); put('dumbbell-bent-over-row chest-supported-row',bar(9.5,1.5,9.,we=0)); put('one-arm-dumbbell-row',L=bar(9.5,1.5,9.,we=0)); put('kettlebell-row',L=bar(9.6,1.6,8.,we=0)); put('meadows-row',L=bar(9.2,2.4,8.)); put('t-bar-row',bar(9.4,1.6,8.))
put('inverted-row wide-inverted-row weighted-inverted-row',bar(9.7,1.6,7.,we=0)); put('ring-row',bar(9.5,1.65,8.,we=0)); put('incline-row',bar(9.5,1.5,8.,we=0)); put('machine-row',bar(9.3,1.5,9.,we=0)); put('seated-row',bar(9.4,1.6,9.,we=0)); put('single-arm-cable-row',L=bar(9.4,1.5,9.,we=0)); put('banded-row',bar(9.4,.8,9.,we=0)); put('towel-row',bar(9.3,.9,10.)); put('cable-rear-delt-row',bar(9.5,1.45,7.,we=0)); put('rowing',bar(9.8,1.5,6.,'over',we=0))
put('lat-pulldown wide-grip-lat-pulldown',bar(9.7,1.5,7.,'over',we=0)); put('reverse-grip-lat-pulldown',bar(9.6,1.45,8.,we=0)); put('close-grip-lat-pulldown',bar(9.5,1.6,9.,we=0)); put('banded-lat-pulldown',bar(9.4,.8,9.,we=0)); put('straight-arm-pulldown',bar(8.8,1.45,7.,'over',we=0))
put('face-pull banded-face-pull',bar(9.2,.8,10.)); put('ring-face-pull',bar(9.3,1.65,8.)); put('upright-row',bar(9.4,1.45,7.)); put('smith-upright-row cable-upright-row',bar(9.4,1.45,7.)); put('dumbbell-upright-row',bar(9.4,1.5,7.)); put('band-upright-row',bar(9.3,.8,8.)); put('kettlebell-high-pull',L=bar(9.7,1.6,7.))
put('band-pull-apart banded-overhead-pull-apart band-pass-through',bar(9.0,.8,8.)); put('band-reverse-fly',bar(9.1,.8,9.,we=0)); put('cable-rear-delt-fly',bar(9.2,1.5,9.,we=0)); put('cable-bent-over-rear-delt-raise',L=bar(9.2,1.5,9.,we=0)); put('reverse-pec-deck',bar(9.0,1.5,9.)); put('rear-delt-fly lying-rear-lateral-raise',bar(9.1,1.5,9.,we=0))
# ================================================================ raises: the handle in the middle of the palm
put('lateral-raise front-raise',bar(9.0,1.5,9.,we=0)); put('dumbbell-incline-y-raise',bar(8.8,1.5,12.,'along',we=0)); put('cable-lateral-raise',bar(9.2,1.5,9.,we=0)); put('machine-lateral-raise',bar(8.8,1.5,9.)); put('cable-front-raise',bar(9.0,1.45,7.,we=0)); put('arm-circles',bar(8.9,1.5,9.,we=0)); put('barbell-front-raise-and-pullover',bar(8.8,1.45,8.,we=0))
# ================================================================ presses: the bar low in the palm over the bones of the forearm, the wrist a little bent back
PR=dict(we=-20)
put('bench-press barbell-wide-bench-press decline-bench-press incline-bench-press barbell-decline-wide-grip-press smith-machine-bench-press smith-incline-bench-press',bar(7.7,1.45,12.,**PR)); put('close-grip-bench-press smith-close-grip-bench-press',bar(7.7,1.45,9.,we=-16)); put('reverse-grip-bench-press',bar(7.8,1.45,11.,we=-16)); put('jm-press',bar(8.0,1.45,9.,'over',we=-12))
put('barbell-seated-overhead-press barbell-wide-military-press push-press smith-shoulder-press',bar(7.7,1.45,11.,we=-20)); put('overhead-squat',bar(7.7,1.45,12.,we=-22)); put('barbell-one-arm-snatch',L=bar(7.8,1.45,10.,'hook'))
put('dumbbell-bench-press decline-dumbbell-press incline-dumbbell-press',bar(7.8,1.5,11.,we=-16)); put('single-arm-dumbbell-bench-press',L=bar(7.8,1.5,11.,we=-16)); put('incline-dumbbell-hammer-press neutral-grip-floor-press dumbbell-close-grip-press',bar(7.8,1.5,12.,we=-14)); put('standing-dumbbell-press seated-dumbbell-press arnold-press',bar(7.8,1.5,11.,we=-14)); put('single-arm-dumbbell-shoulder-press',L=bar(7.8,1.5,11.,we=-14))
put('machine-chest-press incline-chest-press-machine decline-chest-press-machine',bar(7.7,1.5,10.,we=-16)); put('machine-shoulder-press',bar(7.7,1.5,10.,we=-16)); put('landmine-press',L=bar(7.8,2.4,8.))
KP=bar(7.6,1.6,20.,we=0,turn=12.)
put('kettlebell-two-arm-military-press kettlebell-seated-military-press kettlebell-arnold-press',KP); put('kettlebell-one-arm-military-press kettlebell-push-press kettlebell-turkish-get-up',L=KP); put('kettlebell-clean-and-press kettlebell-snatch',L=bar(7.8,1.6,16.)); put('kettlebell-windmill',R=KP); put('kettlebell-front-squat',L=KP)
put('dumbbell-fly dumbbell-decline-fly incline-dumbbell-fly',bar(8.0,1.5,11.,we=-6)); put('cable-fly flat-bench-cable-fly incline-cable-fly',bar(8.4,1.5,10.,we=0)); put('band-chest-fly',bar(8.6,.8,9.,we=0)); put('pec-deck',bar(8.6,1.5,9.)); put('ring-chest-fly',bar(8.0,1.65,10.))
# ================================================================ dips and support on bars: the heel of the hand on top of the bar
DP=bar(7.1,1.75,11.,we=-24)
put('chest-dip weighted-dip negative-dip assisted-dip scapula-dips parallel-bar-support-hold l-sit-hold',DP); put('ring-dip ring-support-hold ring-l-sit ring-push-up ring-muscle-up',bar(7.3,1.65,11.,we=-18)); put('ring-ab-rollout ring-tricep-extension',bar(7.8,1.65,9.,we=-8)); put('barbell-rollout',bar(7.9,1.45,8.,we=-10))
# ================================================================ curls: the handle in the middle of the palm, the wrist straight
put('barbell-curl wide-grip-barbell-curl barbell-close-grip-curl cable-curl drag-curl barbell-concentration-curl cable-lying-curl cable-lying-close-grip-curl cable-preacher-curl machine-biceps-curl preacher-curl spider-curl',bar(8.8,1.45,8.)); put('reverse-curl',bar(9.0,1.45,7.,'over'))
put('bicep-curl seated-dumbbell-curl incline-dumbbell-curl ball-seated-curl ball-curl-leg-raised ball-curl-leg-raised-alternating stork-stance-curl dumbbell-preacher-curl dumbbell-alternate-preacher-curl zottman-curl',bar(8.7,1.5,9.)); put('concentration-curl',L=bar(8.7,1.5,9.)); put('dumbbell-reverse-curl',bar(9.0,1.5,8.,'over'))
put('hammer-curl incline-hammer-curl cross-body-hammer-curl dumbbell-alternate-hammer-preacher-curl',bar(8.8,1.5,12.)); put('band-biceps-curl',bar(8.8,.8,9.)); put('rope-hammer-curl',bar(8.9,.8,12.)); put('single-arm-cable-curl bayesian-cable-curl',L=bar(8.8,1.5,9.)); put('ring-bicep-curl',bar(9.0,1.65,8.)); put('towel-biceps-curl',bar(9.0,1.2,9.))
# ================================================================ triceps
put('tricep-pushdown',bar(8.1,1.45,8.,'over',we=-6)); put('reverse-grip-triceps-pushdown',bar(8.8,1.45,8.,we=0)); put('v-bar-pushdown',bar(8.1,1.6,9.,'over',we=-6)); put('rope-tricep-pushdown',bar(8.8,.8,12.)); put('single-arm-cable-pushdown',L=bar(8.3,1.5,9.,we=-6)); put('cable-kneeling-concentration-extension',L=bar(8.4,1.5,9.)); put('machine-triceps-extension',bar(8.3,1.45,9.)); put('cable-kickback',bar(8.8,1.5,9.)); put('tricep-kickback',L=bar(8.7,1.5,9.,we=0))
put('skull-crusher decline-close-grip-skull-press barbell-behind-head-triceps-extension barbell-incline-triceps-extension cable-lying-triceps-extension cable-incline-triceps-extension',bar(8.3,1.45,8.)); put('barbell-seated-overhead-triceps-extension',bar(8.5,1.45,8.)); put('dumbbell-lying-triceps-extension dumbbell-decline-triceps-extension',bar(8.5,1.5,10.)); put('single-arm-dumbbell-tricep-extension',L=bar(8.6,1.5,10.)); put('tate-press',bar(8.4,1.5,9.)); put('overhead-tricep-extension',bar(8.8,.8,12.)); put('kettlebell-overhead-triceps-extension',bar(8.8,1.6,9.))
put('barbell-bent-arm-pullover barbell-decline-wide-grip-pullover',bar(8.6,1.45,8.)); put('dumbbell-around-pullover',bar(8.5,1.5,9.))
# ================================================================ bar on the back: the hands only steady it
BK=dict(we=-22)
put('barbell-full-squat barbell-wide-squat barbell-bench-squat barbell-one-leg-squat',bar(8.6,1.45,8.,**BK)); put('barbell-lunge barbell-reverse-lunge barbell-single-leg-split-squat barbell-step-up barbell-calf-raise rocking-calf-raise',bar(8.6,1.45,8.,**BK)); put('good-morning smith-good-morning',bar(8.8,1.45,8.,'over',**BK)); put('smith-machine-squat smith-hack-squat smith-machine-split-squat smith-machine-bulgarian-split-squat smith-machine-reverse-lunge smith-calf-raise',bar(8.6,1.45,8.,**BK))
put('barbell-glute-bridge hip-thrust smith-machine-hip-thrust',bar(8.6,1.45,7.,we=-10))
# ================================================================ handles that only steady the body
put('leg-extension seated-leg-curl leg-curl leg-press leg-press-calf-raise hip-abduction-machine hip-adduction-machine hack-squat standing-calf-raise seated-calf-raise machine-glute-kickback reverse-hyperextension donkey-calf-raise weighted-donkey-calf-raise',bar(9.0,1.55,9.)); put('captains-chair-knee-raise',bar(8.6,1.6,9.)); put('assisted-squat assisted-pistol-squat',bar(9.0,2.0,9.)); put('standing-leg-kickback standing-side-leg-lift',bar(9.0,1.6,8.)); put('cable-standing-hip-abduction',L=bar(9.0,1.8,8.))
put('assault-bike elliptical vertical-climber',bar(8.8,1.6,9.)); put('stair-climber',bar(8.6,1.8,8.)); put('cycling',bar(8.4,1.6,9.)); put('outdoor-cycling',bar(8.0,1.45,12.)); put('skierg',bar(8.8,1.5,9.)); put('swim-bench',bar(8.8,1.5,8.)); put('battle-ropes',bar(9.0,1.9,8.)); put('jump-rope',bar(8.8,1.0,14.,'along'))
put('pallof-press cable-pallof-hold half-kneeling-pallof-press banded-pallof-press cable-woodchop banded-woodchop',bar(8.8,1.5,8.)); put('cable-internal-rotation',L=bar(9.0,1.5,8.)); put('landmine-romanian-deadlift',bar(9.6,2.0,7.)); put('wrist-curl',bar(9.9,1.45,5.)); put('wrist-extension',bar(9.0,1.45,6.)); put('banded-dead-bug',bar(9.0,.8,8.)); put('towel-hamstring-curl towel-twist',bar(9.0,1.2,8.)); put('cable-crunch',bar(9.0,.8,10.))
_C={}; LOOSE={}
def spec(slug,sd,a):
    d=H.get(slug)
    if d and sd in d: return d[sd]
    c=a.get('curl',.25)
    return BAR if c>=.79 else FLAT if 'fd' in a and c<=.13 else OPEN
def solved(x):
    i=id(x); r=_C.get(i)
    if r is None or r[0] is not x:
        k=x['kind']; g=None
        if k=='bar': g=GS.get('bar',x['y'],x['r'],x['beta'],x['thumb'],**{n:x[n] for n in('most','dz','z') if n in x})
        elif k=='flat': g=GS.get('flat',x['sp'],x['az'])
        r=_C[i]=(x,g)
    return r[1]
def place(slug,sd,a):
    x=spec(slug,sd,a); g=solved(x)
    if g is not None: return g['at'],g['tilt']
    if 'hb' in a: return a['hb']
    return (x['at'] or FREE[0]),tuple(float(v) for v in x['tilt'])
def wear(slug,sd,a):
    x=spec(slug,sd,a); w=x.get('we'); t=x.get('turn'); l=x.get('loose') or LOOSE.get((slug,sd))
    if 'Rh' in a or not('g' in a or 'lat' in a) or w is None and not t and not l: return a
    a=dict(a)
    if w is not None: a['we']=w
    if t: a['turn']=t
    if l: a['loose']=l
    return a
def shape(slug,sd,a):
    """the 21 numbers of the hand"""
    x=spec(slug,sd,a); g=solved(x); c=a.get('curl',.25)
    if x['kind']=='flat': return np.array(g['hp'])
    if x['kind']=='touch': return np.array([v for i in range(4) for v in (x['side'][i],*(x['start'][i] if np.ndim(x['start'][0]) else x['start']))]+list(x['thumb']),float)
    o=HD.curled(min(c,.6),min(a.get('thumb',c),.6),a.get('spread',0))
    if x['kind']=='bar':
        k=min(1.,max(0.,(c-.60)/.19)); k=k*k*(3-2*k); return o+(np.array(g['hp'])-o)*k
    return np.array(x['hp'],float) if x['hp'] is not None else HD.curled(c,a.get('thumb',c),a.get('spread',0))
