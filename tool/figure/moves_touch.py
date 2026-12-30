"""nothing goes through anything: arms that lie on the own body, weights that pass close to it, backs and feet on what they rest on"""
from here import HERE,TMP
from moves_form import *
import fitstore as _fs, json as _js_
_FT=_fs.load()
FITTED=set()      # arms laid by fitarms.py: the elbow search leaves them alone
def chestarms(slugs,key,who='LR'):
    FITTED.update(slugs.split())
    """arms as fitarms.py laid them, the same in the frame of the chest at every moment"""
    F=_FT[key]['arms']
    def f(p,s):
        q=bare(p) if who=='LR' else {k:v for k,v in p.items() if k!='arm'+who}
        RR,XX=rig.pose(settle(bare(p))); R,X=RR[IX['sp5']],XX[IX['sp5']]
        for sd in who: a=F[sd]; q['arm'+sd]=dict(g=tuple(X+R@V3(*a['g'])),Rh=R@np.array(a['Rh']),hb=(tuple(a['hb'][0]),tuple(a['hb'][1])),e=tuple(R@V3(*a['e'])),sw=a['sw'],cl=tuple(a['cl']),curl=.3)
        return q
    post(slugs,f)
if 'cross' in _FT:
    chestarms('back-extension chair-squat reverse-nordic-curl sit-up','cross'); put('back-extension chair-squat reverse-nordic-curl sit-up',touch(at=pt(9.)[0],tilt=PALM[1],side=(-2.,0.,1.,3.),start=(0,4,4),most=(60.,60.,40.),thumb=(38,18,0,8,12),on='body'))
# ================================================================ a bar on the back lies on the top of the trapezius and moves with the chest; on rails the body stands where the bar runs
ONB=(0,.112,-.048)
def onback(slugs,rail=False):
    H_=dict(w=.455,e=(.34,-1,-.08),ec=1,we=-25,cl=(3,-8))
    for sl in slugs.split():
        def g(p,s,sl=sl):
            b0=np.asarray(p['bar'],float); q={k:v for k,v in bare(p).items() if k not in('bar','barat','hold','barv')}; RR,XX=rig.pose(settle(q)); R,X=RR[IX['sp5']],XX[IX['sp5']]; b=X+R@V3(*ONB)
            if rail: d=float(b0[2]-b[2]); q['pel']=tuple(np.asarray(q['pel'],float)+[0,0,d]); b=b+[0,0,d]
            q['bar']=tuple(b)
            for sd in 'LR':
                sx=sg(sd); a=p.get('arm'+sd,{}); q['arm'+sd]=dict(g=tuple(b+V3(sx*H_['w'],0,0)),lat=(sx*1.,0,0),we=H_['we'],curl=.95,e=(sx*H_['e'][0],H_['e'][1],H_['e'][2]),ec=1,cl=H_['cl'])
            return q
        post(sl,g)
onback('barbell-bench-squat barbell-calf-raise barbell-full-squat barbell-lunge barbell-one-leg-squat barbell-reverse-lunge barbell-single-leg-split-squat barbell-step-up barbell-wide-squat good-morning rocking-calf-raise')
onback('smith-calf-raise smith-good-morning smith-hack-squat smith-machine-reverse-lunge smith-machine-split-squat smith-machine-squat smith-machine-bulgarian-split-squat',True)
# ================================================================ small helpers: feet and hands go aside by so much, as much as ez(s) says
def feetby(slugs,fn,who='LR'):
    """fn(sd,s) -> (out,up,front) in metres"""
    def f(p,s):
        p=dict(p)
        for sd in who:
            v=fn(sd,s); l=dict(p.get('leg'+sd,{})); sx=sg(sd)
            if 'f' in l: A,Rf,Rt=l['f']; l['f']=(tuple(np.asarray(A,float)+V3(sx*v[0],v[1],v[2])),Rf,Rt)
            elif 'fk' not in l and 'J' not in l: l['x']=l.get('x',.115)+v[0]; l['y']=l.get('y',0)+v[1]; l['z']=l.get('z',0)+v[2]
            p['leg'+sd]=l
        return p
    post(slugs,f)
def handsby(slugs,v,ez=lambda s:1.,who='LR'):
    """what the hands hold goes aside with them"""
    def f(p,s):
        w=float(ez(s)); z=np.zeros(3); return aside(p,V3(*v)*w if 'L' in who else z,V3(-v[0],v[1],v[2])*w if 'R' in who else z)
    post(slugs,f)
from stage import aside
# ================================================================ kettlebell twist: the bell stands on top of the hands, so it passes over the thighs
def kbtwist3(p,s):
    RR,XX=rig.pose(settle(bare(p))); R,X=RR[IX['sp5']],XX[IX['sp5']]; k0=X+R@V3(0,twistK(s)[1]-.012,.285); M=R@np.diag([-1.,-1.,1.]); return {**bare(p),**{'arm'+k:dict(g=tuple(k0+R@V3(sx*.0625,.048,0)),lat=tuple(R@V3(-sx*.06,-1,.10)),e=tuple(R@V3(sx*.6,-1,-.05)),curl=.95) for k,sx in(('L',1),('R',-1))},'kc':tuple(k0),'kR':M}
post('kettlebell-russian-twist',kbtwist3)
# ================================================================ bodies that lie or lean on something: far enough forward or up that bone does not go into the pad
e=BOOK['lying-rear-lateral-raise']; e.gear[-1]=(fixed((0,-.012,.455)),e.gear[-1][1])
carry('reverse-hyperextension',(0,.020,-.055),hands=False)
carry('weighted-bench-dip',(0,0,.045),hands=False); feetby('weighted-bench-dip',lambda sd,s:(0,0,.085)); e=BOOK['weighted-bench-dip']; _g=e.gear[1]; e.gear[1]=((lambda h:lambda c:(h(c)[0],np.asarray(h(c)[1],float)+[0,0,.085]))(_g[0]),_g[1])
def lap2(c): H_=(c.bone('tkL')+c.bone('tkR'))/2; K_=(c.bone('caL')+c.bone('caR'))/2; d=nrm(K_-H_); ax=np.array([1.,0,0]); up_=nrm(np.cross(d,ax)); return np.stack([up_,np.cross(up_,ax)*-1,ax],1),H_+(K_-H_)*.97+up_*.124
e=BOOK['weighted-bench-dip']; e.gear=e.gear[:-1]+Ex('_',e.f,((lap2,G.plate(.170,.05)),)).gear
# ================================================================ legs that pass each other
feetby('skater-hop',lambda sd,s:(lambda w:(.045*(1-w),0,-.150*(1-w)))(ease_((np.tanh(3*np.cos(2*np.pi*s)*sg(sd))+1)/2)))
feetby('kettlebell-high-pull kettlebell-snatch kettlebell-clean-and-press kettlebell-swing',lambda sd,s:(.060,0,0))
# ================================================================ one-arm kettlebell lifts start with the arm hanging between the knees, not through the thigh
def near0(s,w=.24): d=min(s%1.,1-s%1.); return (1+np.cos(np.pi*min(1.,d/w)))/2
handsby('kettlebell-high-pull',(-.03,-.05,.17),near0,'L'); handsby('kettlebell-snatch kettlebell-clean-and-press',(-.02,-.080,.33),lambda s:near0(s,.22),'L')
# ================================================================ the chair stands with its back away from the lifter
e=BOOK['elevated-glute-bridge']; e.gear=[((lambda h:lambda c:(np.asarray(h(c)[0],float)@Ry(180),np.asarray(h(c)[1],float)+[0,0,.10]))(e.gear[0][0]),e.gear[0][1])]+e.gear[1:]
# ================================================================ crouches: the knees go up between the arms
def between(slugs,dx,k,up_=.0,back=.0):
    """only while the body is low and the feet are under it"""
    def f(p,s):
        p=dict(p); w=0.
        for sd in 'LR':
            l=dict(p.get('leg'+sd,{}))
            if 'x' not in l or 'fk' in l or 'f' in l: continue
            x=p['pel']; v=ease_(min(1.,max(0.,(.82-x[1])/.27)))*ease_(min(1.,max(0.,(l.get('z',0)-x[2]+.62)/.32))); w=max(w,v); l['x']+=dx*v
            if 'k' in l: q=np.asarray(l['k'],float); l['k']=tuple(q*(1-v)+np.array([sg(sd)*k,.3,1.])*v)
            p['leg'+sd]=l
        x=p['pel']; p['pel']=(x[0],x[1]+up_*w,x[2]-back*w); return p
    post(slugs,f)
between('burpee half-burpee squat-thrust sprawl',-.050,.02,.035,.030)
def palmsout(slugs,dx):
    """hands on the floor stand further apart"""
    post(slugs,lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],g=np.asarray(p['arm'+k]['g'],float)+[sg(k)*dx*ease_(min(1.,max(0.,(.30-np.asarray(p['arm'+k]['g'],float)[1])/.24))),0,0]) for k in 'LR' if 'g' in p.get('arm'+k,{})}})
palmsout('burpee half-burpee squat-thrust sprawl',.030); palmsout('bear-crawl',.050); feetby('bear-crawl',lambda sd,s:(-.015,0,-.030)); post('bear-crawl',lambda p,s:{**p,**{'leg'+sd:dict(p['leg'+sd],k=(sg(sd)*.02,-1,.6)) for sd in 'LR'}})
post('archer-push-up typewriter-push-up',lambda p,s:{**p,'pel':(p['pel'][0]*.78,p['pel'][1]+.012*min(1.,abs(p['pel'][0])/.12),p['pel'][2])})
def h2t2(u):
    from moves_new import walkf
    p=bare(walkf(u,L=.300,lean=0,by=.992,bob=.006,armA=0,el=8,x=.0,lift=.05))
    for sd in'LR': p['leg'+sd]=dict(p['leg'+sd],x=.012,yaw=0)
    return up(p,arm=dict(fk=(62,14,0),el=8,curl=.1))
renew('heel-to-toe-walk',h2t2); feetby('heel-to-toe-walk',lambda sd,s:(.060*max(0,-np.sin(2*np.pi*(s+(0. if sd=='L' else .5))))**1.5,0,0))
def gearby(slugs,i,v):
    """a fixed piece of gear stands elsewhere by v"""
    for sl in slugs.split(): e=BOOK[sl]; h,g=e.gear[i]; e.gear[i]=((lambda h:lambda c:(h(c)[0],np.asarray(h(c)[1],float)+V3(*v)))(h),g)
gearby('hip-thrust dumbbell-hip-thrust',1,(0,-.014,-.024)); gearby('smith-machine-hip-thrust',2,(0,-.014,-.024)); gearby('banded-hip-thrust bench-hip-extension',0,(0,-.014,-.024))
# lunge with the elbow down: the front foot stands a little further out, beside the hand
post('worlds-greatest-stretch',lambda p,s:{**p,'legL':dict(p['legL'],x=p['legL'].get('x',.115)+.105,k=(.42,.4,1.))}); handsby('worlds-greatest-stretch',(-.050,0,0),who='L'); post('worlds-greatest-stretch',lambda p,s:{**p,'pel':(p['pel'][0]-.055,p['pel'][1]+.030,p['pel'][2]-.030)})
# hack squat: the rails run behind the sled, the pads lie on top of the shoulders
e=BOOK['hack-squat']; _hk=lambda s,y:box((s*.20-.055,y,-.04),(s*.20+.055,y+.055,.17),G.PAD,.07)
e.gear=[(fixed(),many(at(box((-.30,-.05,-.18),(.30,0,.22),62,.09),(0,.04,.36)),*[rod((s*.235,.08,.045),(s*.235,1.80,-.705),.022,G.FRAME,8,.1) for s in(-1,1)],*[rod((s*.235,.03,-.705),(s*.235,1.80,-.705),.022,G.FRAME,8,.1) for s in(-1,1)],rod((-.235,1.80,-.705),(.235,1.80,-.705),.022,G.FRAME,8,.08),*[rod((s*.235,.03,-.74),(s*.235,.03,.55),.02,G.FRAME,8,.12) for s in(-1,1)]).done()),
    (HKP,many(box((-.19,-.62,-.055),(.19,.235,0),G.PAD,.09),*[_hk(s,.200) for s in(-1,1)],*[rod((s*.20,.215,.12),(s*.20,.09,.332),.0135,G.STEEL,7,.05) for s in(-1,1)],*[rod((s*.185,.09,.332),(s*.345,.09,.332),.0155,G.STEEL,8,.05) for s in(-1,1)],*[disc((s*.42,-.45,-.09),(1,0,0),.19,.05,G.IRON,26,rings=(.75,.3)) for s in(-1,1)],rod((-.48,-.45,-.09),(.48,-.45,-.09),.02,G.STEEL,8,.07)).done())]
# knee to the elbow: next to it, not through it
def knee_out2(p,sd,v,l):
    sx=1 if sd=='L' else -1; p={**p,'leg'+sd:dict(l,k=(sx*.05,-1,.1))}
    if v<1e-6: return p
    p=openhip(p,sx,15*v); return legto(p,sd,v,(sx*.82,-.44,.36),(-sx*.10,.02,-1.),(sx*.10,-.75,-.62),vs=min(1.,v*1.25)*(2-min(1.,v*1.25)))
def spu3(u):
    from moves_new import spu
    q=dict(spu(u)); w=(1-np.cos(4*np.pi*u))/2; sd,o=('L','R') if u<.5 else ('R','L'); return knee_out2(q,sd,w,q['leg'+o])
renew('spiderman-push-up',spu3); reach('spiderman-push-up',4,how='toes',mode='cap',agg='max')

chestarms('banded-hip-thrust','cross'); put('banded-hip-thrust',touch(at=pt(9.)[0],tilt=PALM[1],side=(-2.,0.,1.,3.),start=(0,4,4),most=(60.,60.,40.),thumb=(38,18,0,8,12),on='body'))
def xcl(p,u):
    k=(1+np.cos(2*np.pi*u))/2; p=dict(p)
    for sd,sx,v in(('L',1,k),('R',-1,1-k)): v=ease_(v); c=ease_(max(0.,(v-.45)/.55)); p['leg'+sd]=dict(p['leg'+sd],x=.105-.125*c,y=p['leg'+sd].get('y',0)-.02*v*(1-v)*4,k=(sx*.14-sx*1.15*c,-1,.5+.35*v))
    return p
post('cross-body-mountain-climber',xcl)

# the long arm sweeps from the floor past the head up to the ceiling and comes back the same way
from moves_smooth import point
glide('worlds-greatest-stretch','armL',.33,(.48,point('L',(.10,.12,1.),curl=.05)),(.64,UPARM('L')),(.76,UPARM('L')),(.90,point('L',(.10,.12,1.),curl=.05)),1.03,soft=True)
# ================================================================ backs, hips and thighs lie on their pads, not in them
carry('decline-dumbbell-press decline-bench-press barbell-decline-wide-grip-press dumbbell-decline-fly barbell-decline-wide-grip-pullover dumbbell-decline-triceps-extension decline-close-grip-skull-press decline-sit-up',(0,.016,.004))
carry('incline-dumbbell-curl incline-hammer-curl',(0,.013,.001)); carry('spider-curl chest-supported-row dumbbell-incline-y-raise',(0,.011,-.008))
carry('leg-curl dumbbell-lying-leg-curl swim-bench',(0,.013,0),hands=False)
carry('machine-row reverse-pec-deck machine-lateral-raise wrist-extension wrist-curl barbell-concentration-curl concentration-curl cable-kneeling-concentration-extension barbell-seated-overhead-triceps-extension seated-dumbbell-press kettlebell-seated-military-press seated-row single-arm-cable-row banded-seated-hip-abduction',(0,.013,0))
# ================================================================ a chair to hold on to: an arm's length away, clear of the standing leg
gearby('standing-leg-kickback standing-side-leg-lift',0,(0,0,.070)); handsby('standing-leg-kickback standing-side-leg-lift',(0,0,.070))
# ================================================================ seats with a foot bar: the feet stand beside it
feetby('preacher-curl dumbbell-preacher-curl dumbbell-hammer-preacher-curl dumbbell-alternate-preacher-curl dumbbell-alternate-hammer-preacher-curl dumbbell-one-arm-preacher-curl cable-preacher-curl machine-biceps-curl machine-triceps-extension',lambda sd,s:(.030,0,0))
# ================================================================ balls of the feet on their block, soles on the belt
feetby('barbell-calf-raise donkey-calf-raise smith-calf-raise standing-calf-raise weighted-donkey-calf-raise single-leg-calf-raise rocking-calf-raise',lambda sd,s:(0,.011,0)); feetby('treadmill-incline-walk',lambda sd,s:(0,.012,0))
# ================================================================ squat with a reach: at the bottom the arms hang between the knees
def sqreach(p,s):
    q=bare(p); _,RR,XX=look(q); w=ease_(min(1.,s/.95)); th=rad(-60+149*w); o=.35*(1-ease_(min(1.,s/.45)))
    for sd in 'LR': sx=sg(sd); S=XX[IX['ua'+sd]]+V3(-sx*.030,.085,-.01)*ease_(max(0.,(w-.35)/.65)); d=nrm(np.array([-sx*.26*o+sx*.02*w,np.sin(th),np.cos(th)])); q['arm'+sd]=dict(g=tuple(S+d*(.600+.068*w)),lat=(sx*(.25*o),-np.cos(th)*0-.0,0) if 0 else tuple(orth(np.array([-sx*.3*(1-w),-np.cos(th),np.sin(th)]),d)),e=(sx*.5,-.3,-.8),curl=.10)
    return q
post('squat-to-overhead-reach',sqreach)

# ================================================================ halo: the way round the head that keeps bell and forearms clear of it (found by a search over the whole circle)
def halo5(u,x=(.230,.259,.018,-.024,.099,.084,-.536,.725,.393,1.282,.231,-.201)):
    P=stand(.15,10); q=bare(P); t=2*np.pi*u; b=(1-np.cos(t))/2; RR,XX=rig.pose(settle(q)); H=XX[IX['head']]+np.array([0,.005,.012]); C=H+np.array([x[0]*np.sin(t),x[3]+x[4]*b+x[5]*np.sin(t)**2,x[1]*np.cos(t)+x[2]]); yw=x[6]*np.sin(t)
    up_=nrm(np.array([0,1.,0])*np.cos(np.pi*b*.86)-np.array([0,0,1.])*np.sin(np.pi*b*.86)+np.array([.0,.25*np.sin(t)**2,0])); ax=orth(np.array([np.cos(yw),0,-np.sin(yw)]),up_)
    for sd,sx in(('L',1),('R',-1)): q['arm'+sd]=dict(g=tuple(C+ax*sx*.0625),lat=tuple(nrm(-up_-ax*sx*.06)),e=(sx*(x[7]+x[8]*b)+x[11]*np.sin(t)*sx,-1+(1+x[9])*b,x[10]+.6*b),we=-6,curl=.95)
    q['kc']=tuple(C-up_*.048); q['kR']=np.stack([ax,-up_,np.cross(ax,-up_)],1); q['hd']=(-3+6*b,-4*np.sin(t),0); return q
BOOK['kettlebell-halo'].f=halo5
# ================================================================ overhead kettlebells: the bell lies on the back of the forearm, not in it
_press2=lambda c,sd:nrm(c.bone('fa'+sd)-c.grip(sd))*.60-c.ax(sd,'m')*.82
for _s,_i,_k in(('kettlebell-two-arm-military-press',0,'L'),('kettlebell-two-arm-military-press',1,'R'),('kettlebell-seated-military-press',0,'L'),('kettlebell-seated-military-press',1,'R'),('kettlebell-one-arm-military-press',0,'L'),('kettlebell-arnold-press',0,'L'),('kettlebell-arnold-press',1,'R'),('kettlebell-push-press',0,'L'),('kettlebell-turkish-get-up',0,'L'),('kettlebell-windmill',0,'R')): gset(_s,_i,bellon(_k,_press2))
# ================================================================ front squats: the bar lies on the front of the raised shoulders, crossed arms hold it there from above
def frontbar(slugs):
    F=_FT['crossbar']; B=eval(F['info'])['bar'] if isinstance(F['info'],str) else F['info']['bar']
    def f(p,s): q={k:v for k,v in bare(p).items() if k not in('bar','barat','hold','barv')}; RR,XX=rig.pose(settle(q)); q['bar']=tuple(XX[IX['sp5']]+RR[IX['sp5']]@V3(*B)); return {**q,**{k:v for k,v in p.items() if k[:3]=='arm'}}
    post(slugs,f); chestarms(slugs,'crossbar'); put(slugs,touch(at=pt(8.6)[0],tilt=PALM[1],side=(-2.,0.,1.,3.),start=(-4,4,4),most=(60.,60.,40.),thumb=(40,20,4,8,12),on='gear body'))
if 'crossbar' in _FT: frontbar('front-squat barbell-bench-front-squat')
# ================================================================ soles together, not one shoe in the other; other feet beside their gear
feetby('frog-pump banded-frog-pump',lambda sd,s:(.0145,0,0)); gearby('copenhagen-plank',-1,(0,-.004,0))
# ================================================================ threading arm and supporting hand pass each other; the arm under the ribs stays clear of them
post('thread-the-needle',lambda p,s:{**p,'armL':dict(p['armL'],g=np.asarray(p['armL']['g'],float)+[0,0,-.030]) if 'g' in p.get('armL',{}) else p['armL']})
handsby('side-plank-rotation',(0,-.050,.020),lambda s:ease_(max(0.,(s-.45)/.55)),'R')
handsby('weighted-shrimp-squat',(.0,.020,.030),lambda s:ease_(max(0.,(s-.5)/.5)))
# ================================================================ sit-up: feet a step further away; the trunk comes up until elbows and thighs would meet
def situp2(s): return dict(pel=(0,.112+.006*s,0),rp=(-90+53*s,0,0),sp=(4+30*np.sin(np.pi*min(1,s*.80)),0,0),hd=(8,0,0),leg=dict(x=.13,z=.565,yaw=6,k=(.1,1,.25)),spw=(.14,.32,.55,.8,1.))
_CR=touch(at=pt(9.)[0],tilt=PALM[1],side=(-2.,0.,1.,3.),start=(0,4,4),most=(60.,60.,40.),thumb=(38,18,0,8,12),on='body')
_FREE=lambda y=9.,**k:dict(flat(.12,az=20.),kind='free',hp=HD.shape((2,0,-2,-4),(12,14,16,18),(16,18,20,22),(6,7,8,8),(30,14,4,10,14)),at=pt(y)[0],tilt=PALM[1],**k)
if 'crosshigh' in _FT:
    renew('sit-up',lambda s:up(situp2(s),arm=dict(fk=(8,0,0),el=8))); chestarms('sit-up chair-squat back-extension','crosshigh'); feetby('back-extension',lambda sd,s:(.024,0,0)); put('sit-up chair-squat back-extension reverse-nordic-curl banded-hip-thrust',_FREE())
# ================================================================ back extension: the pad ends below the crease of the hip, so the trunk can fold over it; the roller lies on the heels
from moves_core import _F as _hf
BOOK['back-extension'].gear=[(fixed(),many(at(box((-.17,-.065,-.25),(.17,0,.020),G.PAD,.07),(0,.913,.086),Rx(-47)),at(box((-.27,-.03,-.18),(.27,0,.17),62,.08),(_hf*[0,1,1]+np.array([0,-.136,.010])),Rx(45)),rod((-.22,_hf[1]+.062,_hf[2]-.096),(.22,_hf[1]+.062,_hf[2]-.096),.040,G.PAD,12,.06),rod((0,.04,.30),(0,.840,.105),.026,G.FRAME,8,.1),rod((0,_hf[1]-.12,_hf[2]+.06),(0,.62,.17),.024,G.FRAME,8,.1),rod((0,.04,_hf[2]-.02),(0,_hf[1]-.12,_hf[2]+.04),.024,G.FRAME,8,.1),box((-.03,0,_hf[2]-.05),(.03,.045,.34),G.FRAME,.12),box((-.24,0,.28),(.24,.045,.34),G.FRAME,.12),box((-.24,0,_hf[2]-.08),(.24,.045,_hf[2]-.02),G.FRAME,.12)).done())]
# ================================================================ hands that hold a part of the body as fitarms.py laid them: fixed to that part, the elbow follows the movement
def bonearms(slugs,key,who=None,since=None):
    """since: (from, to) the moment from which the hand holds on; before it the arm does what it did"""
    FITTED.update(slugs.split())
    F=_FT[key]; A_=F['arms']; K=np.diag([-1.,1.,1.])
    def f(p,s):
        q=dict(p); RR,XX=rig.pose(settle(bare(p) if not any(a['bone'][:2] in('ua','fa','hd') for a in A_.values()) else {k:v for k,v in p.items() if k not in['arm'+a for a in A_]})); Rc=RR[IX['sp5']]
        for sd in(who or ('LR' if F['mirror'] else ''.join(A_))):
            if since is not None and s<since: continue
            m=F['mirror'] and sd=='R'; a=A_['L' if m else sd]; b=a['bone']; b=b[:-1]+'R' if m and b[-1]=='L' else b; R,X=RR[IX[b]],XX[IX[b]]; k=V3(-1,1,1) if m else V3(1,1,1); r=np.array(a['Rh']); hb=(tuple(a['hb'][0]),tuple(a['hb'][1]))
            if m: hL,hR=rig.hold('L',dict(hb=hb)),rig.hold('R',dict(hb=hb)); r=K@r@np.stack([hL['f'],hL['m'],hL['lat']],1)@np.stack([hR['f'],hR['m'],hR['lat']],1).T
            q['arm'+sd]=dict(g=tuple(X+R@(k*V3(*a['g']))),Rh=R@r,hb=hb,e=tuple(Rc@(k*V3(*a['e']))),sw=float(np.interp(s,a['us'],a['sw'])),cl=tuple(a['cl']),curl=.3)
        q.pop('arm',None); return q
    post(slugs,f)
_HOLDON=touch(at=pt(8.)[0],tilt=PALM[1],side=(1.,0.,0.,-1.),start=(0,6,6),most=(86.,96.,60.),thumb=(44,26,2,12,18),on='body')
if 'pray' in _FT: bonearms('deep-squat-hold','pray')
if 'knee' in _FT:
    bonearms('knee-to-chest-stretch','knee',since=.7601); put('knee-to-chest-stretch',touch(at=pt(8.)[0],tilt=PALM[1],side=(1.,0.,0.,-1.),start=(-6,2,2),most=(34.,34.,24.),thumb=(36,18,2,8,12),on='body'))
    def _hover(sd,up_=.17,out=.085):
        a=_FT['knee']['arms'][sd]; return lambda c:(lambda R,X,Rc:dict(g=tuple(X+R@(V3(*a['g'])+V3(sg(sd)*out,.02,up_))),Rh=R@np.array(a['Rh']),hb=(tuple(a['hb'][0]),tuple(a['hb'][1])),e=tuple(Rc@V3(*a['e'])),curl=.2))(c.RR[IX[a['bone']]],c.XX[IX[a['bone']]],c.RR[IX['sp5']])
    for _k in 'LR': glide('knee-to-chest-stretch','arm'+_k,0,(.17,_hover(_k,.36,.215)),(.46,_hover(_k,.20,.13)),(.55,_hover(_k,.175,.10)),(.65,_hover(_k,.135,.075)),(.73,_hover(_k,.055,.035)),.785,soft=(True,False))
if 'four' in _FT:
    bonearms('figure-four-stretch','four'); put('figure-four-stretch',touch(at=pt(8.)[0],tilt=PALM[1],side=(1.,0.,0.,-1.),start=(-4,2,2),most=(40.,40.,28.),thumb=(38,20,2,10,14),on='body')); BOOK['figure-four-stretch'].f=(lambda f:lambda s:f(.74*s))(BOOK['figure-four-stretch'].f)
if 'butterfly' in _FT: bonearms('butterfly-stretch','butterfly'); put('butterfly-stretch',_HOLDON)
# ================================================================ seated stretch of one leg: the sole of the other foot lies against the thigh, not in it
feetby('hamstring-stretch',lambda sd,s:(.042 if sd=='L' else .006,0,0))
# ================================================================ curl-up: the hands lie in the hollow of the back
handsby('curl-up',(.0,-.012,.050))
# ================================================================ straps, towels and rings hang beside the forearm
for _s in('towel-pull-up',):
    e=BOOK[_s]; e.gear=[(h,g) if g.V[:,1].min()>-.4 or np.ptp(g.V[:,0])>.1 else (h,many(box((-.012,-.315,-.045),(.012,.020,.045),58,.06)).done()) for h,g in e.gear]
# ================================================================ steps: the foot goes over the edge before it goes down
def stepdown2(p,s):
    p=dict(p); l=dict(p['legR'])
    if 'z' in l: w=np.sin(np.pi*min(1.,max(0.,s)))**1.3; l['z']=l['z']+.075*w+.025*s; l['y']=l.get('y',0)+.055*np.sin(np.pi*min(1.,s*1.25))**2*(1 if s<.8 else 0); p['legR']=l
    return p
post('step-down',stepdown2)
# ================================================================ rear foot on the bench: laces down on the pad, not in it
feetby('smith-machine-bulgarian-split-squat barbell-single-leg-split-squat bodyweight-bulgarian-split-squat bulgarian-split-squat',lambda sd,s:(0,.014 if sd=='R' else 0.,0))
feetby('machine-glute-kickback',lambda sd,s:(0,.020 if sd=='L' else 0.,0)); feetby('cycling assault-bike outdoor-cycling',lambda sd,s:(0,.012,0))
feetby('hip-abduction-machine hip-adduction-machine',lambda sd,s:(0,0,.020))
# ================================================================ arms that hang in front of the body: the weight stays a hand clear of the belly and the thighs
_top=lambda a=.55:(lambda s:ease_(min(1.,max(0.,(s-1+a)/a)))); _low=lambda a=.55:(lambda s:ease_(min(1.,max(0.,(a-s)/a))))
handsby('kettlebell-romanian-deadlift',(0,0,.026),_low()); handsby('kettlebell-sumo-deadlift',(0,0,.020),_top()); handsby('cable-pull-through',(0,0,.020),_top()); handsby('dumbbell-sumo-squat',(0,.004,.020))
handsby('barbell-close-grip-curl',(.012,0,.016),_low(.7)); handsby('cable-curl',(0,0,.024),_low(.6)); handsby('cable-lying-curl',(0,.024,0),_low(.6)); handsby('cable-lying-close-grip-curl',(.012,.022,0),_top(.7))
# ================================================================ one arm passes the other, the trunk or the weight without touching
handsby('side-plank-rotation',(0,-.012,.032),_top(.6),'R'); post('side-plank-rotation',lambda p,s:{**p,'legR':dict(p['legR'],fk=(0,-1.8,0))})
shift('weighted-shrimp-squat',0,(0,.030,.004),'sp5'); post('copenhagen-plank',lambda p,s:{**p,'legR':dict(p['legR'],fk=(2,2.,0))})
# seated curl with the elbow on the thigh: low enough that the upper arm reaches the inside of the knee; only the forearm moves
def exactarm(p,sd,E0,d,n=5):
    """the elbow lies in the direction of E0 from the shoulder, the forearm runs along d: exactly, wherever the shoulder blade takes the shoulder"""
    p=dict(p); a=dict(p['arm'+sd]); A=rig.arm[sd]; a.pop('w',None); d=nrm(np.asarray(d,float)); E0=np.asarray(E0,float)
    for _ in range(n): X=rig.pose(settle({**p,'arm'+sd:a}))[1]; S=X[IX['ua'+sd]]; u=nrm(E0-S); a['e']=tuple(u); a['g']=tuple(np.asarray(a['g'],float)+S+u*A['l1']+d*A['l2']-X[IX['hd'+sd]])
    p['arm'+sd]=a; return p
def conc3(p,s):
    p=dict(p,rp=(47,0,0),sp=(17,0,0),hd=(-22,0,0)); p['legL']=dict(p['legL'],x=.385,yaw=33); X=rig.pose(settle(bare(p)))[1]; K=X[IX['caL']]; E=X[IX['uaL']]+nrm(K+V3(-.138,-.062,.022)-X[IX['uaL']])*rig.arm['L']['l1']; b=rad(7+101*s); d=nrm(V3(-.46*sin(b),-cos(b),.70*sin(b)))
    la=nrm(mix((-.28,.0,-.96),(-.86,-.20,-.46),ease_(min(1.,s/.75)))); la=nrm(la-d*(la@d)); p['armL']={**{k:v for k,v in p['armL'].items() if k not in('g','w','e','lat')},'lat':tuple(la),'g':tuple(E+d*(rig.arm['L']['l2']+.06))}; return exactarm(p,'L',K+V3(-.138,-.062,.022),d)
post('concentration-curl',conc3)
# ================================================================ rings that carry the body: the straps hang from two fixed points, lean outwards and stay clear of the forearms; the ring gives way to the wrist
tan_=lambda a:float(np.tan(np.radians(a)))
def straps(slugs,out,fwd=0.,tilt=0.):
    for sl in slugs.split():
        e=BOOK[sl]; g=np.mean([np.abs(e.solve(float(u)).grip('L')) if 0 else e.solve(float(u)).grip('L') for u in(0.,.5,1.)],0); rt=max(e.f(u).get('rt',2.5) for u in(0.,.5,1.)); h=rt-g[1]; T_=V3(g[0]+tan_(out)*h,rt,g[2]+tan_(fwd)*h)
        def lean(c,sd,T_=T_):
            sx=sg(sd); g=c.grip(sd); top=T_*[sx,1,1]; u=nrm(top-g); la=orth(c.ax(sd,'lat'),u); n=np.cross(la,u); n=n if n[0]*sx>0 else -n; return g,top,la,u*np.cos(rad(tilt))+n*np.sin(rad(tilt))
        e.gear[:2]=[((lambda sd:lambda c:(lambda g,top,la,u:(np.stack([la,u,np.cross(la,u)],1),g+u*.094))(*lean(c,sd)))(sd),e.gear[i][1]) for i,sd in enumerate('LR')]
        e.links[:2]=[(e.links[i][0],e.links[i][1],(lambda sd:lambda c:(lambda g,top,la,u:[top,g+u*.180])(*lean(c,sd)))(sd)) for i,sd in enumerate('LR')]
straps('ring-support-hold ring-l-sit',12,6,3); straps('ring-dip',11,6,9); straps('ring-push-up',12,13,3); straps('ring-chest-fly',13,5,6); straps('ring-muscle-up',16,10,2); straps('ring-tricep-extension',8,0,0)
# ================================================================ the plate of a landmine bar sits against its collar; the hands have the sleeve for themselves
def lever2(L=2.06,at=1.70,R=.17): return many(rod((0,0,0),(0,0,at-.05),.0165,G.STEEL,8,.05),disc((0,0,at),(0,0,1),R,.042,G.IRON,28,rings=(.8,.34)),rod((0,0,at-.06),(0,0,L),.024,124,9)).done()
for _s,_l,_a in(('landmine-romanian-deadlift',2.00,1.67),('landmine-squat',2.18,1.84),('landmine-rotation',2.08,1.74)): BOOK[_s].gear[0]=(BOOK[_s].gear[0][0],lever2(_l,_a))
# the lifter stands far enough back that the end of the bar comes down between the knees; both hands keep their place on the sleeve and the arms stay long
def onbar(sl,P0,r,want):
    P0=np.array(P0,float); T_=rch(want)
    def f(p,s):
        X=rig.pose(settle(bare(p)))[1]; S_=(X[IX['shL']]+X[IX['shR']])/2; sn=1 if np.asarray(p['armL']['lat'],float)[2]>0 else -1
        def put_(t): d=V3(0,sin(rad(t)),-cos(rad(t))); return {**p,**{'arm'+k:dict({a:b for a,b in p['arm'+k].items() if a not in('fk','el')},g=tuple(P0+d*q),lat=tuple(-d*sn if 0 else d*(1 if np.asarray(p['arm'+k]['lat'],float)@d>0 else -1))) for k,q in zip('LR',r)}}
        a,b=0.,75.
        for _ in range(14):
            m=(a+b)/2; far=max(look(put_(m))[0][k] for k in('armL','armR')); a,b=(m,b) if far>T_ else (a,m)
        return put_(b)
    post(sl,f); stackpivot(sl,tuple(P0))
onbar('landmine-romanian-deadlift',(0,.03,1.95),(1.94,1.848),4)
gset('kettlebell-front-squat',0,bellon('L',_press2))
def kbd3(c):
    g=c.grip('L'); la,m=nrm(c.ax('L','lat')),c.ax('L','m'); d1=nrm(g-c.bone('shL')); d2=nrm(nrm(c.bone('faL')-g)*.58-m*.84); a=nrm(d1-la*(la@d1)); b=nrm(d2-la*(la@d2)); th=np.arctan2(np.cross(a,b)@la,a@b); al=th-2*np.pi*np.sign(th); F=np.array([.2,.25,1.])
    if c.p.get('over'): th=min(th,al) if abs(th)>1.2 else th
    elif abs(th)>1.2 and (rot(la,al/2)@a)@F>(rot(la,th/2)@a)@F: th=al
    d=rot(la,th*min(1,max(0,c.p.get('flip',0))))@a; x=la; return np.stack([x,-d,np.cross(x,-d)],1),g
for _s in 'kettlebell-snatch kettlebell-clean-and-press'.split(): gset(_s,0,kbd3)
# ================================================================ small steps away from what they went into
def lift0(slugs,a):
    """arms overhead go down only until they are in line with the trunk"""
    def f(p,s):
        w=a*ease_(max(0.,1-s/.7)); X=rig.pose(settle(bare(p)))[1]; S_=(X[IX['uaL']]+X[IX['uaR']])/2; R=Rx(w); q=dict(p); to=lambda v:tuple(S_+R@(np.asarray(v,float)-S_))
        for k in('armL','armR'): q[k]={**p[k],**{x:to(p[k][x]) for x in('g','w') if x in p[k]},**{x:tuple(R@np.asarray(p[k][x],float)) for x in('lat','fd') if x in p[k]}}
        for k in('kc','bar'): q.update({k:to(p[k])} if k in p else {})
        if 'kR' in p: q['kR']=R@np.asarray(p['kR'],float)
        return q
    post(slugs,f)
lift0('dumbbell-pullover',15)
carry('machine-row',(0,0,-.022),hands=False); handsby('skater-hop',(.030,0,.010)); gearby('weighted-chin-up',1,(0,0,.026))
post('worlds-greatest-stretch',lambda p,s:{**p,'legL':dict(p['legL'],k=(.62,.4,1.))}); gearby('preacher-curl',1,(0,-.014,.004))
# ================================================================ goblet hold: the upper plate stands against the chest, both hands under it
goblet2('goblet-squat cossack-squat',C=(0,-.012,.274)); goblet2('heel-elevated-goblet-squat',C=(0,.012,.276))
handsby('hamstring-stretch',(0,.004,.0),lambda s:np.sin(np.pi*s)**2); put('hamstring-stretch',touch(on='body',at=PALM[0],tilt=PALM[1],side=(1.,0.,0.,-1.),start=(-4,2,2),most=(34.,38.,24.),thumb=(40,20,2,10,12),still=False))
# ================================================================ landmine squat: a stance wide enough for the elbows between the knees, the hips further back at the bottom
def lmsq(p,s):
    p=dict(p); w=ease_(s); p['pel']=tuple(np.asarray(p['pel'],float)+V3(0,0,-.075*w))
    for k in 'LR': p['leg'+k]=dict(p['leg'+k],x=p['leg'+k].get('x',.17)+.055,yaw=28,k=(sg(k)*(.35+.35*w),.3,1))
    return p
post('landmine-squat',lmsq)
# ================================================================ walking up a wall: the toes stay on the wall, not in it
def onwall(sl,wall,deep=.003,n=11):
    from draw import V as _V,N as _N,WW as _W
    import collide as _C
    f0=BOOK[sl].f; us=np.linspace(0,1,n); ix={k:_C.PV['foot'+k] for k in 'LR'}; D=np.zeros(n)
    for i,u in enumerate(us):
        d=0.
        for _ in range(2):
            p=f0(float(u)); q=settle({**p,'pel':(p['pel'][0],p['pel'][1],p['pel'][2]+d)}); P_=rig.skin(_V,_N,_W,*rig.pose(q))[0]; d+=(wall-deep)-min(float(P_[ix[k]][:,2].min()) for k in 'LR')
        D[i]=d
    from scipy.interpolate import CubicSpline; c=CubicSpline(us,D,bc_type='clamped'); post(sl,lambda p,s:{**p,'pel':(p['pel'][0],p['pel'][1],p['pel'][2]+float(c(min(1.,max(0.,s)))))}); return D
_dw=onwall('wall-walk',-1.142)
# ================================================================ thread the needle: the hand goes under the chest behind the supporting hand
glide('thread-the-needle','armL',0,.5,(.75,dict(g=(-.13,.058,.045),lat=(0,.1,-1.),fd=(-1.,-.06,-.03),e=(.5,-.1,-.9),curl=.06)),1,soft=True)
handsby('skull-crusher cable-lying-triceps-extension decline-close-grip-skull-press',(0,.006,-.016),_low(.45))
feetby('step-down',lambda sd,s:(0,0,.022*ease_(s) if sd=='R' else 0.)); feetby('machine-glute-kickback',lambda sd,s:(0,0,.022 if sd=='R' else 0.)); gearby('dumbbell-seated-one-leg-calf-raise',2,(0,.012,0))
handsby('skierg',(.090,.010,-.010),lambda s:ease_(min(1.,max(0.,(s-.45)/.5))))
# ================================================================ heel taps: the heels stand close enough for a long arm along the side to reach them
def heelt3(u):
    from moves_core import sup,CURLW
    k=np.sin(2*np.pi*u); p=sup(-90,24,9,**CURLW,leg=dict(x=.15,z=.335,yaw=6,k=(.1,1,.25))); p['sp']=(25,18*k,0); XX=rig.pose(settle(bare(p)))[1]
    for sd,sx in(('L',1),('R',-1)): v=ease_(max(0.,k*sx)); S_=XX[IX['sh'+sd]]; T_=mix((sx*.272,.088,.085),(sx*.232,.062,.205),v); p['arm'+sd]=dict(g=tuple(T_),lat=(0,-1,.1),fd=tuple(nrm(np.asarray(T_,float)-S_)),e=(sx*.7,-1,.1),curl=.1)
    return p
renew('heel-tap',heelt3); soft('heel-tap',.02,3)
handsby('typewriter-push-up',(.034,0,-.008)); handsby('barbell-behind-head-triceps-extension',(0,.004,-.062),_low(.6)); handsby('barbell-seated-overhead-triceps-extension',(0,.022,-.018),_low(.6))
# ================================================================ arm across the chest: the other hand comes from below, in front, and closes around the arm above the elbow
def _xheld():
    p=settle(fin(BOOK['cross-body-shoulder-stretch'].f(1.))); RR,XX=rig.pose(p); a=p['armL']; R,X=RR[IX['uaR']],XX[IX['uaR']]; Rc=RR[IX['sp5']]; return dict(g=R.T@(np.asarray(a['g'],float)-X),Rh=R.T@np.asarray(a['Rh'],float),hb=a.get('hb'),e=Rc.T@np.asarray(a['e'],float),sw=a.get('sw',0.),cl=a.get('cl',(0,0)),gc=Rc.T@(np.asarray(a['g'],float)-XX[IX['sp5']]),Rc=Rc.T@np.asarray(a['Rh'],float))
_XH=_xheld()
def _xabs(d): return lambda c:(lambda X,Rc:dict(g=tuple(X+Rc@(_XH['gc']+V3(*d))),Rh=Rc@_XH['Rc'],**({'hb':_XH['hb']} if _XH['hb'] is not None else {}),e=tuple(Rc@_XH['e']),sw=_XH['sw'],curl=.2))(c.XX[IX['sp5']],c.RR[IX['sp5']])
def _xhov(d): return lambda c:(lambda R,X,Rc:dict(g=tuple(X+R@_XH['g']+Rc@V3(*d)),Rh=R@_XH['Rh'],**({'hb':_XH['hb']} if _XH['hb'] is not None else {}),e=tuple(Rc@_XH['e']),sw=_XH['sw'],curl=.2))(c.RR[IX['uaR']],c.XX[IX['uaR']],c.RR[IX['sp5']])
glide('cross-body-shoulder-stretch','armL',0,(.36,_xabs((.12,-.215,.03))),(.58,_xabs((.045,-.145,.085))),(.73,_xhov((.0,-.030,.062))),(.84,_xhov((0,0,.004))),1,soft=True)
# ================================================================ a last round of small steps: the bar only touches the chest, knees and hands lie on the bench, hands beside each other
handsby('smith-machine-bench-press barbell-wide-bench-press',(0,.040,0),_low(.6)); handsby('ring-row',(.024,-.004,.012),_top(.6)); handsby('banded-dead-bug',(.011,0,0)); handsby('seal-jack',(.010,0,0)); handsby('explosive-push-up',(.007,0,0),lambda s:ease_(min(1.,max(0.,(s-.45)/.10)))*ease_(min(1.,max(0.,(.82-s)/.10))))
for _s,_i in(('tricep-kickback',1),('one-arm-dumbbell-row',1),('kettlebell-row',0),('towel-biceps-curl',0)): gearby(_s,_i,(0,-.012,0))
handsby('tricep-kickback one-arm-dumbbell-row kettlebell-row',(0,-.012,0),who='R'); post('tricep-kickback',lambda p,s:{**p,'pel':(p['pel'][0],p['pel'][1],p['pel'][2]+0.)})
def _apart(p,s): l=p.get('legR',{}); return {**p,'legR':dict(l,fk=(l['fk'][0],l['fk'][1]+1.2,l['fk'][2]))} if 'fk' in l else p
post('side-plank side-plank-hip-dip',_apart)
carry('triceps-dip',(0,0,.010),hands=False); handsby('side-lying-leg-raise side-lying-inner-thigh-raise side-lying-hip-abduction clamshell banded-clamshell',(0,.002,.012),who='R')
feetby('lat-pulldown wide-grip-lat-pulldown reverse-grip-lat-pulldown close-grip-lat-pulldown',lambda sd,s:(0,0,-.012)); handsby('dumbbell-sumo-deadlift',(0,0,.012),lambda s:ease_(min(1.,max(0.,(.45-s)/.4)))); handsby('cross-body-hammer-curl',(0,.006,.012))
handsby('ball-curl-leg-raised-alternating',(.018,0,.034))
# deep squat, then reach: the hands touch the floor between the feet, the arms inside the knees
def sqreach2(p,s):
    p=dict(p); w=_low(.62)(s); RR,XX=rig.pose(settle(bare(p))); Rc=RR[IX['sp5']]
    for sd,sx in(('L',1),('R',-1)):
        a=dict(p['arm'+sd]); g=np.asarray(a['g'],float); T_=V3(sx*.045,max(.115,float(XX[IX['uaL']][1])-.60),.285); q=g*(1-w)+T_*w
        d_=nrm(q-XX[IX['ua'+sd]]); a.update(g=tuple(q),e=tuple(nrm(np.asarray(a.get('e',(sx*.6,-.5,-.6)),float)*(1-w)+V3(sx*.05,.15,-.8)*w)),fd=tuple(nrm(d_*(1-w)+V3(0,-1,.22)*w)),lat=tuple(nrm(nrm(nrm(V3(0,-d_[2],d_[1]))+V3(sx*1.15,0,0)*ease_(min(1.,max(0.,(d_[1]+.2)/1.1))))*(1-w)+V3(-sx*.10,-.20,-1)*w))); p['arm'+sd]=a      # palms facing each other, the fingers go where the arm goes
        l=dict(p['leg'+sd]); l['x']=l.get('x',.18)+.060; l['yaw']=l.get('yaw',10)+18; l['k']=tuple(np.asarray(l.get('k',(sx*.2,.3,1)),float)*(1-w)+V3(sx*1.1,.25,1)*w); p['leg'+sd]=l
    return p
post('squat-to-overhead-reach',sqreach2)
# ================================================================ after the first full check of everything: bars that only touch the chest, thighs that lie on the pad, room between hands and legs
handsby('bench-press',(0,.046,.010),_low(.6)); handsby('decline-bench-press barbell-decline-wide-grip-press reverse-grip-bench-press tate-press',(0,.015,0),_low(.6))
def fkby(slugs,d,kn=0.):
    def f(p,s):
        p=dict(p)
        for k in 'LR':
            l=p.get('leg'+k,{})
            if 'fk' in l: p['leg'+k]=dict(l,fk=tuple(np.asarray(l['fk'],float)+V3(*d)),kn=l.get('kn',0.)+kn)
        return p
    post(slugs,f)
fkby('leg-curl dumbbell-lying-leg-curl',(-5.5,0,0)); fkby('swim-bench',(-4.,0,0))
handsby('barbell-close-grip-curl',(.014,0,.010),_low(.7)); handsby('cable-lying-close-grip-curl',(.014,.010,0),_low(.7)); handsby('cable-lying-curl',(0,.012,0),_low(.5)); handsby('cable-curl reverse-curl cable-front-raise reverse-grip-triceps-pushdown',(0,0,.010),_low(.5)); handsby('reverse-grip-triceps-pushdown',(.006,0,.012),_top(.5))
handsby('single-arm-dumbbell-bench-press',(0,.018,0),who='R'); handsby('sumo-deadlift',(-.012,0,.012),_low(.6)); handsby('dumbbell-around-pullover',(.020,.004,0),lambda u:near0(u,.16)); handsby('kettlebell-side-bend',(.016,0,0),who='L')
handsby('pallof-press banded-pallof-press half-kneeling-pallof-press',(0,0,.012),_low(.5)); handsby('kettlebell-romanian-deadlift',(0,0,.012),_low()); handsby('kettlebell-sumo-deadlift',(0,0,.012),_top()); handsby('dumbbell-sumo-squat',(0,0,.010))
feetby('hip-abduction-machine hip-adduction-machine',lambda sd,s:(0,0,.018)); feetby('heel-to-toe-walk',lambda sd,s:(.009,0,0)); feetby('frog-pump banded-frog-pump',lambda sd,s:(.006,0,0))
post('squat-thrust half-burpee sprawl',lambda p,s:{**p,'pel':(p['pel'][0],p['pel'][1]+.016*ease_(min(1.,max(0.,(.80-p['pel'][1])/.25))),p['pel'][2]-.010*ease_(min(1.,max(0.,(.80-p['pel'][1])/.25))))})
gearby('hip-thrust dumbbell-hip-thrust',1,(0,-.010,-.006)); gearby('smith-machine-hip-thrust',2,(0,-.010,-.006)); gearby('banded-hip-thrust',0,(0,-.010,-.006))
# seated beside a low pulley with the legs out in front, so that the forearm can cross the belly
def cinr2(p,s):
    p=dict(p,rp=(-7,0,0),sp=(7,0,0),hd=(-1,0,0)); p.pop('Rp',None)
    for k in 'LR': p['leg'+k]=dict(x=.125,z=1.000,yaw=5,toe=76,k=(sg(k)*.05,1,.12))
    return p
post('cable-internal-rotation',cinr2); handsby('cable-internal-rotation',(0,.068,.036),who='L')
FITTED.update('kettlebell-halo concentration-curl cross-body-shoulder-stretch wall-walk'.split())
# ================================================================ last: backs, hips and chests rest on their pads as resting.py found it (rests.json)
from stage import Ctx as Ctx_
def rested(p,c,hands=True):
    """the body turns about its hips by a and moves along n by t; free weights go with it"""
    if abs(c['a'])>1e-6: _,RR,XX=look(p); p=turnb(p,XX,(XX[IX['thL']]+XX[IX['thR']])/2,c['a'])
    v=np.asarray(c['n'],float)*c['t']; p=dict(p); p['pel']=tuple(np.asarray(p['pel'],float)+v)
    if hands:
        for k in('bar','kc','pc'):
            if k in p: p[k]=tuple(np.asarray(p[k],float)+v)
        for k in('armL','armR'):
            a=p.get(k,{}); p[k]={**a,**{x:np.asarray(a[x],float)+v for x in('g','w') if x in a}}
    return p
import os as _o_
if not _o_.environ.get('NORESTS') and _o_.path.exists(HERE+'/data/rests.json'):
    for _s,_c in _js_.load(open(HERE+'/data/rests.json')).items(): post(_s,(lambda _c:lambda p,s:rested(p,_c,_c['hands']))(_c))
