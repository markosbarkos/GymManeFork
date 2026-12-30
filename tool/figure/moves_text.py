"""what the drawing shows is what the steps in the app say"""
from here import HERE,TMP
from moves_lines import *
from moves_form import _split,clampgrip
from moves_touch import feetby,handsby,_top,_low
import moves_touch as MTO2_, moves_lines as ML_, moves_hold as MHO_, moves_body as MBO_, moves_fine as MFI_, moves_true as MTR_
def mid(X,a): return (X[IX[a+'L']]+X[IX[a+'R']])/2
def armturn(p,t):
    """arms and what they hold turn by t degrees about the line through both shoulders (plus: from hanging down forward and up)"""
    p=dict(p); _,_,X=look(p); C=mid(X,'ua')*[0,1,1]; R=rot((1,0,0),-rad(t))
    for k in 'LR':
        a=dict(p['arm'+k]); a['g']=tuple(C+R@(np.asarray(a['g'],float)-C))
        for n in('lat','fd','e'):
            if a.get(n) is not None: a[n]=tuple(R@np.asarray(a[n],float))
        if a.get('Rh') is not None: a['Rh']=R@np.asarray(a['Rh'],float).reshape(3,3)
        p['arm'+k]=a
    if 'bar' in p: p['bar']=tuple(C+R@(np.asarray(p['bar'],float)-C))
    if 'pn' in p: p['pn']=tuple(R@np.asarray(p['pn'],float))
    return p
nolegs=lambda p:{k:v for k,v in p.items() if k[:3]!='leg'}
# ================================================================ both hands reach for the foot that comes up
def _attoe(p,s,K=[None]):
    """from behind the head to the raised foot, on long arms; the trunk comes up just as far as the fingers need"""
    v=np.sin(2*np.pi*s); w=ease_(abs(v)); u_='toL' if v>0 else 'toR'
    def raised(p,k,w,u_):
        q=dict(p); r0=p['rp'][0]+90; dr=r0*(1-k); q['rp']=(-90+r0*k,*p['rp'][1:]); q['sp']=tuple(np.asarray(p['sp'],float)*[k,1,1])
        for l in('legL','legR'): q[l]=dict(p[l],fk=(p[l]['fk'][0]-dr,*p[l]['fk'][1:]))
        _,RR,X=look({a:b for a,b in q.items() if a[:3]!='arm'}); return q,RR,X,mid(X,'ua'),X[IX[u_]]
    if K[0] is None:
        p1=fin(_AT0(.25)); lo,hi=.4,1.2
        for _ in range(16): k=(lo+hi)/2; _,_,_,S,F=raised(p1,k,1.,'toL'); lo,hi=(lo,k) if np.linalg.norm((F-S)*[0,1,1])<L1_+L2_+.300 else (k,hi)
        K[0]=(lo+hi)/2; print('toe touch: trunk',round(K[0],2))
    q,RR,X,S,F=raised(p,K[0],w,u_); R=RR[IX['sp5']]; d=R.T@nrm((F-S)*[0,1,1]); a=deg(atan2(d[2],-d[1]))
    for k in 'LR': q['arm'+k]=dict(p['arm'+k],fk=(160.+(a-160.)*w,78,0),el=5)
    return q
_AT0=BOOK['alternating-toe-touch'].f
post('alternating-toe-touch',_attoe)
# ================================================================ sitting row with a band: long legs
post('banded-row',lambda p,s:{**nolegs(p),'leg':dict(x=.075,z=.925,yaw=2,toe=74,k=(.03,1,.2))}); reach('banded-row',8)
# ================================================================ arms over the chest, not behind the head
post('barbell-behind-head-triceps-extension',lambda p,s:armturn(p,-15))
# ================================================================ lying W with the elbows near the sides
post('prone-w-raise',lambda p,s:{**p,**{'arm'+k:dict(g=(sg(k)*(.560-.030*s),.050+.195*s,.530-.030*s),lat=(sg(k)*.900,0,-.436),fd=(sg(k)*.436,.04*s,.900),e=(sg(k)*.45,.20+.35*s,-1.),curl=.10,cl=(0,-10*s)) for k in 'LR'}})
# ================================================================ up to shoulder height, up to eye level
upright('cable-upright-row',.285,.285,1.262,1.215); _e=BOOK['cable-upright-row']; _e.gear[0]=(_e.gear[0][0],G.shortbar(.345).done())
post('plate-front-raise',lambda p,s:armturn(p,10*ease_(s))); reach('plate-front-raise',14,mode='flat')
# ================================================================ tuck lever: the back is level, hips and shoulders equally high
def _level(p,s):
    _,_,X=look(p); return turnb(p,X,mid(X,'ua')*[0,1,1],rad(-13))
post('tuck-front-lever',_level); moves_hand.pole('tuck-front-lever',(1,-.2,.05)); reach('tuck-front-lever',3,how='body',mode='flat',axis=(0,1,0))
# ================================================================ downward dog: hands, shoulders and hips in one line, legs long, heels sinking
def dog3(s):
    at_,aa=rad(46),rad(54); Y=.488*sin(at_)+.592*sin(aa)+.034; H_=np.array([0,Y-.004*s,-.20]); h=_CH-0; A=H_[1]-.150; zf=-.20-np.sqrt(h*h-A*A)
    p=dict(pel=tuple(H_),rp=(90+46,0,0),sp=(0,0,0),hd=(14,0,0),leg=dict(x=.10,z=zf,yaw=2,heel=18,k=(.03,.3,1))); S=shoulders(p); return up(p,arm=palm(.21,float(S[2])+.592*cos(aa),6,e=(.7,.3,-.5)))
_CH=ML_._chord(4); renew('downward-dog',dog3)
# ================================================================ hands on the thighs, hands on the hips
for _k,_x in(('L',1),('R',-1)): MBO_.hold('wall-sit',_k,'tk'+_k,(_x*.133,.680,.125),(-_x*.35,-.94,0),e=(.5,-.6,-.7),**MBO_.THT)
MHO_.fisthip('reverse-lunge')
# ================================================================ dumbbells from above the chest out to the sides and round behind the head
def around3(u):
    s=(1-np.cos(2*np.pi*u))/2; P=lie(0); S_=shoulders(P); r=.57; b=lambda x:ease_(min(1.,max(0.,x))); hi=rad(90-88*b(s/.60)); th=rad(78*b((s-.36)/.64)); d=np.array([cos(hi)*cos(th),sin(hi),-cos(hi)*sin(th)]); return up({k:v for k,v in P.items() if k!='arm'},arm=dict(g=(.215+r*d[0],S_[1]+r*d[1],S_[2]+r*d[2]),lat=(sin(th),0,cos(th)),e=(.8,-.9,0),we=0,curl=.95))
ML_._again('dumbbell-around-pullover',around3,*DBL,FB); reach('dumbbell-around-pullover',20,mode='flat'); MTR_.benchend('dumbbell-around-pullover')
_rj=__import__('json').load(open(HERE+'/data/rests.json')); post('dumbbell-around-pullover',lambda p,s,c=_rj['dumbbell-around-pullover']:ML_.MTO_.rested(p,c,c['hands']))
# ================================================================ belt squat: a bar to hold on to stands in front of the platform
_BH=(1.33,.36)
post('belt-squat',lambda p,s:{**p,**{'arm'+k:dict(g=(sg(k)*.235,*_BH),lat=(sg(k)*1.,0,0),e=(sg(k)*.6,-1,-.3),we=0,curl=.95) for k in 'LR'}}); put('belt-squat',bar(8.9,1.6,8.)); reach('belt-squat',10,mode='cap')
BOOK['belt-squat'].gear.append((fixed(),many(rod((-.36,*_BH),(.36,*_BH),.016,G.STEEL,8,.05),*[rod((x,0,_BH[1]),(x,_BH[0]+.02,_BH[1]),.021,G.FRAME,8,.08) for x in(-.36,.36)],*[box((x-.03,0,_BH[1]-.02),(x+.03,.03,_BH[1]+.22),G.FRAME,.12) for x in(-.36,.36)]).done()))
# ================================================================ seated leg curl: the pad across the thighs
BOOK['seated-leg-curl'].gear.append((fixed(),many(rod((-.205,.706,.262),(.205,.706,.262),.045,G.PAD,12,.06),rod((-.232,.706,.262),(.232,.706,.262),.014,G.STEEL,8,.05),*[rod((x,.706,.262),(x,.47,.17),.015,G.FRAME,8,.08) for x in(-.232,.232)]).done()))
# ================================================================ cable crossover: pulleys at chest height, the hands meet in front of the chest
from moves_cable import wires2
_CP=1.36; _e=BOOK['cable-fly']
for _i in(2,3): _h,_g=_e.gear[_i]; _e.gear[_i]=((lambda h:lambda c:(h(c)[0],np.asarray(h(c)[1],float)+V3(0,_CP-1.84,0)))(_h),_g)
def _cfly3(p,s):
    t=rad(6+100*s); _,_,X=look(p); S=mid(X,'ua'); return {**p,**{'arm'+k:dict(g=(sg(k)*(.21+.56*cos(t)),float(S[1])-.06-.05*s,float(S[2])+.56*sin(t)),lat=tuple(mix((-.05,-.75,-.65),(.25,-.90,-.35),s)*V3(sg(k),1,1)),e=(sg(k)*sin(t),-.5,-cos(t)),we=0,curl=.95) for k in 'LR'}}
post('cable-fly',_cfly3); _e.links=wires2((.82,_CP,-.18)); MFI_.stirrup('cable-fly'); MFI_.squareto('cable-fly',lambda sd:(sg(sd)*.82,_CP,-.18)); reach('cable-fly',26,mode='flat')
# ================================================================ v-up: hands and feet meet at the top
_VU0=BOOK['v-up'].f
def vup3(s,X_=[None]):
    def at_(s,x):
        p=fin(_VU0(s)); p['rp']=(p['rp'][0]+x*s,0,0)
        for l in('legL','legR'): p[l]=dict(p[l],fk=(p[l]['fk'][0]+2*x*s,*p[l]['fk'][1:]))
        _,RR,X=look({a:b for a,b in p.items() if a[:3]!='arm'}); return p,RR,mid(X,'ua'),mid(X,'to')
    if X_[0] is None:
        lo,hi=-10.,30.
        for _ in range(16): x=(lo+hi)/2; _,_,S,F=at_(1.,x); lo,hi=(lo,x) if np.linalg.norm((F-S)*[0,1,1])<L1_+L2_+.300 else (x,hi)
        X_[0]=(lo+hi)/2; print('v-up: higher by',round(X_[0],1))
    p,RR,S,F=at_(s,X_[0]); d=RR[IX['sp5']].T@nrm((F-S)*[0,1,1]); a=deg(atan2(d[2],-d[1])); w=ease_(s)
    for k in 'LR': p['arm'+k]=dict(p['arm'+k],fk=(168.+(a-168.)*w,76,0))
    return p
renew('v-up',vup3)
# ================================================================ the long lunge: the back leg is long, its knee off the floor
def _wgships(p,s,tip=10.):
    """the hips tip forward under a flatter back: the shoulders stay where they are"""
    _,RR,X=look(p); Rn=rx(tip)@RR[IX['pelvis']]; q=dict(p,Rp=Rn,sp=_split(Rn.T@RR[IX['sp5']])); _,_,X2=look(q); q['pel']=tuple(np.asarray(q['pel'],float)+X[IX['sp5']]-X2[IX['sp5']]); return q
def _wgsleg(p,s,Z=[None],low=.112):
    """the back knee hangs just above the floor"""
    p=_wgships(p,s); q=lambda p,z:{**p,'legR':dict(p['legR'],z=z,k=(-.05,-1,.2))}
    if Z[0] is None:
        z0=float(p['legR']['z']); P=[_wgships(fin(BOOK['worlds-greatest-stretch'].f0(float(u))),0) for u in np.linspace(0,1,13)[:-1]]; m=lambda z:min(float(look(q(r,z))[2][IX['caR']][1]) for r in P); lo,hi=0.,.30
        for _ in range(12): d=(lo+hi)/2; lo,hi=(d,hi) if m(z0-d)<low else (lo,d)
        Z[0]=z0-(lo+hi)/2; print('long lunge: back foot at',round(Z[0],3),'was',round(z0,3))
    return q(p,Z[0])
_e=BOOK['worlds-greatest-stretch']; _e.f0=_e.f; post('worlds-greatest-stretch',_wgsleg)
# ================================================================ pull-up beside the bar: the elbows open so that both hands lie square on the bar
def comm3(u):
    """the elbow directions belong to the movement from the start, so that every later step sees them"""
    w=(1-np.cos(4*np.pi*u))/2; a=u%1.<.5; p=dict(MTR_.comm2(u)); eR=mix((-.51,0,.86),(-.92,-.20,.33) if a else (-.53,.02,.84),w); eL=mix((.53,.03,.85),(.12,-.48,.84) if a else (.55,-.83,.10),w); p['armL']=dict(p['armL'],e=tuple(eL)); p['armR']=dict(p['armR'],e=tuple(eR)); return p
_kc=BOOK['commando-pull-up'].keys; renew('commando-pull-up',comm3); moves_hand.lat('commando-pull-up',(0,0,1)); reach('commando-pull-up',5,how='body',mode='cap',agg='max'); post('commando-pull-up',lambda p,s:{**p,'pel':(p['pel'][0]*1.38,p['pel'][1],p['pel'][2])})
MTR_.hipsin('commando-pull-up'); MTR_.poise('commando-pull-up',k=.35,low=False); reach('commando-pull-up',145,how='body',axis=(0,1,0),mode='least',agg='min'); reach('commando-pull-up',7,how='body',axis=(0,1,0),agg='max')
# ================================================================ chin-ups: the elbows point forward, so that the palms face the head without a twist
def _chin(p,s):
    e=mix((-.16,-.12,.98),(-.12,-.45,.88),min(1.,s*2)); e=mix(e,(.20,-1,.45),ease_(max(0.,s*2-1))); return {**p,**{'arm'+k:dict(p['arm'+k],e=tuple(V3(*e)*V3(sg(k),1,1))) for k in 'LR'}}
post('chin-up weighted-chin-up',_chin)
reach('archer-pull-up',148,how='body',axis=(0,1,0),mode='least',agg='min')
# ================================================================ free hands turn no further than a wrist and a forearm do
def turnfree(slugs,who='LR',fo=(-84,84,8.),ws=(-22,32,6.)):
    """only a hand on its way through the air is turned, never one that stands or holds"""
    from moves_form import _joints,_clip,_sethand
    def f(p,s):
        q=dict(p); L=[k for k in who if 'J' in p.get('arm'+k,{})]
        if not L: return q
        _,RR,XX=look(p); Rc=RR[IX['sp5']]
        for sd in L:
            sx=sg(sd); U,E,W=XX[IX['ua'+sd]],XX[IX['fa'+sd]],XX[IX['hd'+sd]]; u,w=nrm(E-U),nrm(W-E); Ru,Rh=RR[IX['ua'+sd]],RR[IX['hd'+sd]]; J=lambda R:_joints(Rc,sd,sx,u,w,Ru,R)
            for r,ax,i in((fo,lambda R:w,1),(ws,lambda R:R@rig.fingers.h[sd]['m'],3)):
                j0=J(Rh)[i]; t=_clip(j0,r)-j0
                if abs(t)<1e-3: continue
                x=ax(Rh); d=(J(rot(x,rad(2.))@Rh)[i]-j0+180)%360-180; Rh=rot(x,rad(t if d>0 else -t))@Rh
            q['arm'+sd]=_sethand(p['arm'+sd],Rh,RR,XX,sd,False)
        return q
    post(slugs,f)
turnfree('plank-shoulder-tap push-up-shoulder-tap thread-the-needle plank-arm-reach knee-to-chest-stretch worlds-greatest-stretch'); clampgrip('dumbbell-sumo-squat',fo=(-84,84,8.),ws=(-22,32,6.))
post('worlds-greatest-stretch',lambda p,s:p if 'J' in p['armL'] or 'fd' not in p['armL'] else {**p,'armL':dict(p['armL'],lat=(1.,0,0),fd=(0,-.06,1.))})
# ================================================================ straight arms that go round behind the body: upper arm and forearm share the turn
def _pass(p,s):
    w=70.*ease_(min(1.,s/.42)); return {**p,**{'arm'+k:dict(p['arm'+k],fk=(p['arm'+k]['fk'][0],p['arm'+k]['fk'][1],p['arm'+k]['fk'][2]-w)) for k in 'LR'}}
post('band-pass-through',_pass)
# ================================================================ sitting knee drops: the side the knees fall to stays down, the other hip lifts, and no hip turns in further than it can
def hipsw4(u):
    k=float(np.tanh(2.2*np.sin(2*np.pi*u))/np.tanh(2.2)); a_=abs(k); p=dict(pel=(0,.125+.010*a_,0),rp=(-14,8.*k,14*k),sp=(20,-6.*k,-2*k),hd=(2,0,-7*k))
    for sd,sx in(('L',1),('R',-1)): o=(1+np.tanh(4*k*sx))/2; p['leg'+sd]=dict(x=.30,z=.50,yaw=10+16*sx*k,k=(k*(.58+.77*o)+sx*.12,1-(.38+.34*o)*a_,.30))
    return up(p,arm=palm(.27,-.30,158,e=(.5,.1,-1)))
renew('hip-switch',hipsw4); ML_.rollfeet('hip-switch'); longer('hip-switch',8,(0,0,-1)); moves_hand.pole('hip-switch',(.5,.1,-1))
# ================================================================ figure four: the outer knee opens and sinks, the shin lies easily across the other thigh
def _four(p,s): A,R,Rt=p['legL']['f']; return {**p,'legL':dict(p['legL'],f=(tuple(np.asarray(A,float)+[.030,0,0]),R,Rt),k=(1.4,-.10,-.3))}
post('figure-four-stretch',_four)
# ================================================================ the arm that opens leaves the floor and comes back to it without a step
from moves_smooth import glide
glide('worlds-greatest-stretch','armL',.30,.42); glide('worlds-greatest-stretch','armL',.93,1.06)
# ================================================================ places where a hand, a shin or a foot went into something
_bump=lambda m,w:(lambda s:float(np.exp(-((s-m)/w)**2)))
feetby('kettlebell-swing',lambda sd,s:(.045,0,0)); legcap('kettlebell-swing',3,how='y')
BOOK['toe-touch'].f=(lambda f:lambda s:f(.90*s))(BOOK['toe-touch'].f); handsby('toe-touch',(0,.010,.016),_top(.45)); handsby('seated-forward-fold-stretch',(.014,.016,0),_bump(.74,.14)); handsby('deadlift',(.012,0,0)); feetby('deadlift',lambda sd,s:(-.024,0,0)); handsby('cable-curl',(0,0,.030),_low(.4)); handsby('single-dumbbell-skullcrusher',(0,.014,-.036),_low(.5))
feetby('step-up',lambda sd,s:(0,.030*_bump(.72,.13)(s),-.012*_bump(.72,.13)(s)) if sd=='R' else (0,0,0))
feetby('burpee half-burpee squat-thrust sprawl',lambda sd,s:(-.012,0,0))
BOOK['sit-up'].f=(lambda f:lambda s:f(.86*s))(BOOK['sit-up'].f)
handsby('kettlebell-swing',(0,-.010,.075),_low(.6))
handsby('cable-crunch',(.012,.022,.030)); clampgrip('ring-face-pull',fo=(-84,84,8.),ws=(-18,34,6.))
post('archer-pull-up',lambda p,s:{**p,'pel':(p['pel'][0],p['pel'][1]-.024*float(np.sin(2*np.pi*s)**2)**2,p['pel'][2])})
# ================================================================ knee to the chest: long arms on the floor first, then over the shin instead of through it
def _floorarm(sd): return dict(g=(sg(sd)*.285,.040,.085),lat=(sg(sd)*1.,0,0),fd=(sg(sd)*.05,0,1.),e=(sg(sd)*.6,.1,-1),curl=.06)
def _nearshin(sd,up_,out,most=.555):
    a=MTO2_._FT['knee']['arms'][sd]
    def f(c):
        R,X,Rc,S=c.RR[IX[a['bone']]],c.XX[IX[a['bone']]],c.RR[IX['sp5']],c.XX[IX['ua'+sd]]; g=X+R@(V3(*a['g'])+V3(sg(sd)*out,.02,up_)); d=g-S; r=float(np.linalg.norm(d)); g=S+d*min(1.,most/r)
        return dict(g=tuple(g),Rh=R@np.array(a['Rh']),hb=(tuple(a['hb'][0]),tuple(a['hb'][1])),e=tuple(Rc@V3(*a['e'])),curl=.2)
    return f
for _k in 'LR': glide('knee-to-chest-stretch','arm'+_k,(0,_floorarm(_k)),(.20,_nearshin(_k,.34,.215,.50)),(.44,_nearshin(_k,.24,.13)),(.55,_nearshin(_k,.20,.10)),(.65,_nearshin(_k,.155,.075)),(.73,_nearshin(_k,.075,.035)),.785,soft=(True,False))
handsby('knee-to-chest-stretch',(.016,.030,0),_top(.70),who='R'); handsby('knee-to-chest-stretch',(.026,.010,-.018),_bump(.62,.09),who='L'); handsby('knee-to-chest-stretch',(.030,.010,0),_bump(.12,.10),who='R')
# ================================================================ get-up: seen from the side of the free arm; that arm starts long on the floor, the elbow of the other one points back, the back shin lies across, nothing drops
_GU='kettlebell-turkish-get-up'
def _shift(p,s):
    a=p['armR']
    if 'J' in a or 'g' not in a: return p
    w=float(np.interp(s,(.115,.18,.86,.92),(0,1,1,0))); w=w*w*(3-2*w); return {**p,'armR':dict(a,g=tuple(np.array(a['g'],float)+np.array(_GD)*w))}
_GD=(.022,0,.028); post(_GU,_shift)
from moves_smooth import FA as _FA
glide(_GU,'armR',.352,(.405,_FA(8,10,16)),(.51,_FA(4,9,10)),(.56,_FA(4,9,10)),(.665,_FA(8,10,16)),.718,soft=True,late=1.5)
def _outarm(c):
    S=c.XX[IX['uaR']]; d=nrm(V3(-.80,0,.60)); G_=S+d*.685; return dict(g=(float(G_[0]),.034,float(G_[2])),lat=(-d[2],0,d[0]),fd=tuple(d),e=(-.56,-.3,-.75),curl=.06)
glide(_GU,'armR',.935,(1.,_outarm),1.075)
def _back(p,s):
    if 'J' in p['armL']: return p
    t=float(np.interp(s,(0,.06,.15,.24,.78,.84,.95,1),(-20,-20,-40,-60,-60,-42,-20,-20))); return {**p,'armL':dict(p['armL'],e=(np.cos(np.radians(t)),-.08,np.sin(np.radians(t))),sw=0)}
post(_GU,_back)
def _across(p,s):
    w=float(np.interp(s,(.285,.33,.355,.40,.67,.715,.745,.785),(0,1,1,0,0,1,1,0))); w=w*w*(3-2*w); l=p['legR']; k=np.array(l.get('k',(-.12,-.6,1)),float)
    return {**p,'legR':dict(l,x=l['x']+(-.05-l['x'])*w,yaw=l['yaw']+(20.-l['yaw'])*w,k=tuple(k+(np.array([-.5,-.6,1.])-k)*w))} if w>0 else p
post(_GU,_across)
# while that leg is pulled through below the body the foot stays low and passes under the hips, the knee opens to the side instead of rising to the chest
from scipy.interpolate import PchipInterpolator as _Pc
_SW=np.array([  # moment, x, z, y, heel, toe, yaw, knee direction
    (.245,.28,.80,.020,0.,34.,18.,-.31,.94,.12),(.255,.250,.70,.030,0.,14.,4.,-.62,.77,.06),(.265,.20,.55,.035,6.,0.,-12.,-.86,.49,.02),(.275,.14,.37,.040,16.,0.,-4.,-.90,.42,.07),(.285,.08,.18,.040,34.,0.,28.,-.90,.36,.22),
    (.295,.02,-.03,.035,48.,0.,56.,-.86,.17,.46),(.305,-.02,-.22,.030,57.,0.,48.,-.66,-.12,.73),(.315,-.045,-.38,.015,60.,0.,32.,-.45,-.42,.78),(.330,-.05,-.50,.0,61.5,0.,20.,-.39,-.47,.78)])
_SWf=_Pc(_SW[:,0],_SW[:,1:])
def _through(p,s):
    v=s if .245<=s<=.330 else 1.07-s if .740<=s<=.825 else None
    if v is None: return p
    w=float(np.interp(v,(.245,.270,.310,.330),(0,1,1,0))); w=w*w*(3-2*w); l=p['legR']; q=_SWf(v); m=lambda a,b:float(a+(b-a)*w); k=nrm(np.array(l.get('k',(-.12,-.6,1)),float)); k=nrm(k+(q[6:9]-k)*w)
    return {**p,'legR':dict(l,x=m(l['x'],q[0]),z=m(l['z'],q[1]),y=m(l.get('y',0.),q[2]),heel=m(l.get('heel',0.),q[3]),toe=m(l.get('toe',0.),q[4]),yaw=m(l['yaw'],q[5]),k=tuple(k))}
post(_GU,_through)
def onwards(sl,*k):
    """another tempo that starts and ends at the same later moment"""
    from scipy.interpolate import PchipInterpolator as P_; g=P_([a for a,_ in k],[b for _,b in k]); e=BOOK[sl]; f=e.f; e.f=lambda u:f(float(g(u%1. if u!=1. else 1.))%1.)
onwards(_GU,(0,.010),(.03,.033),(.07,.071),(.12,.12),(.90,.90),(.932,.932),(.950,.9525),(.970,.976),(.985,.995),(1,1.010)); BOOK[_GU].cam=(60,12)
# ================================================================ knee to the other elbow: the hips turn with the knee, the chest stays level
def _hipturn(p,s):
    t=-12.*np.cos(2*np.pi*s); r=p['rp']; b=p['sp']; R=p['Rp'] if 'Rp' in p else ry(r[2])@rx(r[0])@rz(-r[1]); return {**p,'Rp':np.asarray(R,float)@ry(t),'sp':(b[0],b[1],b[2]-t)}
post('cross-body-mountain-climber',_hipturn); reach('cable-upright-row',8,mode='cap')
# ================================================================ jumping into the crouch: the back rounds for the last few degrees that a hip does not have
def lesship(slugs,lim=124.,sm=2.2,k=1.15):
    from limits import measure
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}; N=160; loop=e.mode=='loop'
        def tab(f=f,memo=memo,loop=loop):
            if 'y' not in memo:
                us=np.arange(N)/N if loop else np.linspace(0,1,N); y=[]
                for u in us: RR,XX=rig.pose(settle(fin(f(float(u))))); m=measure(RR,XX); y.append(max(0.,(m['hipL']+m['hipR'])/2-lim))
                y=np.array(y); g=np.exp(-.5*(np.arange(-8,9)/sm)**2); g/=g.sum(); memo['y']=np.convolve(np.r_[y[-8:],y,y[:8]] if loop else np.pad(y,8,mode='edge'),g,'valid')*k
            return memo['y']
        def h(u,f=f,tab=tab,loop=loop):
            p=fin(f(u)); y=tab(); x=(u%1.)*N if loop else u*(N-1); i=int(x); a=x-i; t=float(y[i%N]*(1-a)+y[(i+1)%N if loop else min(N-1,i+1)]*a)
            if t<1e-3: return p
            r=p['rp']; b=p['sp']; R=p['Rp'] if p.get('Rp') is not None else ry(r[2])@rx(r[0])@rz(-r[1]); return {**p,'Rp':np.asarray(R,float)@rx(-t),'sp':(b[0]+t,b[1],b[2])}
        e.f=h
lesship('burpee half-burpee sprawl squat-thrust')
for _s in('burpee','half-burpee','sprawl','squat-thrust'): ML_.planted(_s)
# ================================================================ one-arm snatch: the middle of the bar comes under the shoulder on the way up, so the wrist is not bent sideways
_sx=_Pc((0,.10,.19,.27,.33,.38,.43,.72,.77,.815,.86,.91,.955,1.),(0,.010,.045,.095,.105,.050,0,0,.045,.095,.090,.045,.008,0))
handsby('barbell-one-arm-snatch',(1.,0,0),lambda s:float(_sx(s%1.)),who='L')
# the elbow goes back and up beside the ribs, then swings under the bar; before, it stood far out to the side and the wrist had to bend 80 degrees
_SE=np.array([(.190,.50,.10,-1.),(.250,.42,.12,-1.),(.295,.36,.02,-1.),(.316,.40,-.42,-.82),(.336,.45,-.80,-.40),(.347,.49,-.87,.00),(.357,.52,-.82,.24),(.368,.62,-.66,.42),(.380,.74,-.48,.46),(.392,.90,-.34,.26),(.406,.97,-.24,.0),(.430,1.,-.2,-.1)]); _SEf=_Pc(_SE[:,0],_SE[:,1:])
def _under(p,s):
    if 'J' in p['armL']: return p
    v=s if s<=.55 else float(np.interp(s,(.72,.795,.86,.91,.955,1.),(.43,.36,.29,.19,.115,0.)))
    return {**p,'armL':dict(p['armL'],e=tuple(_SEf(v)),sw=0)} if .190<v<.430 else p
post('barbell-one-arm-snatch',_under)
# ================================================================ where a movement is looked at from: the head and the working hands are always in sight
for _n,_c in __import__('json').load(open(HERE+'/data/cams.json')).items(): BOOK[_n].cam=tuple(_c)
