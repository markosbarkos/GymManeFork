"""the last look at form: arms and legs that are straight in the real exercise are straight here, hands and feet stand where they belong"""
from moves_touch import *
import inspect, moves_hand
def full(p):
    """like look, but with the shoulder blades and hands exactly as they are drawn"""
    was=rig.lite; rig.lite=False
    try: q=settle(p); RR,XX=rig.pose(q)
    finally: rig.lite=was
    return dict(rig.info),RR,XX
_ns=dict(vars(moves_hand)); _ns['full']=full; _src=inspect.getsource(moves_hand.reach).replace('look(','full('); _t0="r=q['rp']; q['rp']=(r[0]+deg(t/den),*r[1:]) if abs(den)>.03 else r; return q"; assert _t0 in _src; exec(_src.replace(_t0,'return turnb(q,XX,piv,t/den) if abs(den)>.03 else q'),_ns); reach=_ns['reach']
def shifted(q,v,who='LR',held=False):
    """hands (and what both hold) go by v, left-hand numbers"""
    q=dict(q); v=np.asarray(v,float)
    for k in who: a=dict(q['arm'+k]); kk='g' if 'g' in a else 'w'; a[kk]=np.asarray(a[kk],float)+v*V3(sg(k),1,1); q['arm'+k]=a
    if held:
        for k in('bar','kc','pc'):
            if k in q: q[k]=tuple(np.asarray(q[k],float)+v*V3(0,1,1))
    return q
def longer(slugs,el,axis=(0,0,1),who='LR',held=False,N=13,gear=None):
    """the hands stand one fixed step further along axis: the straightest moment gets an elbow of el, and planted hands stay planted"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}; ax=nrm(V3(*axis))
        def step(f=f,memo=memo,ax=ax):
            if 't' not in memo:
                Q=[fin(f(float(u))) for u in np.linspace(0,1,N)]; T=rch(el); m=lambda t:max(full(shifted(q,ax*t,who,held))[0]['arm'+k] for q in Q for k in who)-T; a,b=(0.,.03) if m(0.)<0 else (-.4,0.)
                while b>0 and m(b)<0 and b<.6: a,b=b,b+.03
                for _ in range(13): c=(a+b)/2; a,b=(c,b) if m(c)<0 else (a,c)
                memo['t']=(a+b)/2
            return memo['t']
        e.f=(lambda f,step,ax:lambda s:shifted(fin(f(s)),ax*step(),who,held))(f,step,ax); e.step=step
rig.direct=True      # from here on hand and forearm are solved in one go
# ================================================================ lying on the back with long arms on the floor
SUP='glute-bridge glute-bridge-hold glute-bridge-march banded-glute-bridge single-leg-glute-bridge frog-pump banded-frog-pump long-lever-bridge elevated-glute-bridge pelvic-tilt heel-slides tabletop-toe-taps lying-leg-raise flutter-kick scissor-kicks reverse-crunch lying-knee-raise lying-hamstring-walkout ring-hamstring-curl stability-ball-hamstring-curl'
longer(SUP,10)
# ================================================================ presses and extensions that end with straight arms (the back had come up onto the pad without the hands)
reach('bench-press barbell-wide-bench-press close-grip-bench-press reverse-grip-bench-press decline-bench-press decline-dumbbell-press barbell-decline-wide-grip-press dumbbell-bench-press dumbbell-close-grip-press jm-press tate-press skull-crusher cable-lying-triceps-extension dumbbell-lying-triceps-extension barbell-behind-head-triceps-extension dumbbell-decline-triceps-extension decline-close-grip-skull-press',9)
reach('smith-machine-bench-press smith-close-grip-bench-press',9,axis=(0,1,0)); reach('single-arm-dumbbell-bench-press',9,'L'); reach('single-dumbbell-skullcrusher dumbbell-overhead-tricep-extension',12,how='pair')
reach('dumbbell-fly flat-bench-cable-fly',22,mode='flat'); reach('cable-lying-curl cable-lying-close-grip-curl',8)
reach('bodyweight-tricep-extension',7,how='toes')
# ================================================================ levers and flags: straight arms
reach('full-front-lever straddle-front-lever one-leg-front-lever tuck-front-lever adv-tuck-front-lever',3,how='body',mode='flat',axis=(0,1,0)); reach('tuck-human-flag human-flag-hold',4,how='body',mode='flat',axis=(1,0,0))
# ================================================================ long arms all the way
reach('arm-circles',5,mode='flat'); reach('cable-front-raise',8,mode='flat'); reach('toe-touch',5,mode='flat'); reach('kettlebell-swing',5,how='pair',mode='flat'); reach('skin-the-cat',5,how='body',mode='flat')
reach('ring-row wide-inverted-row ring-face-pull',6,how='toes'); reach('commando-pull-up',7,how='body',axis=(0,1,0),agg='max')
reach('lat-pulldown close-grip-lat-pulldown band-upright-row cable-upright-row',8); reach('smith-upright-row',8,axis=(0,1,0)); reach('preacher-curl',10); reach('meadows-row',8,'L'); reach('rear-delt-fly',20,mode='flat')
reach('cat-cow-stretch wrist-prep',4,how='tilt',mode='flat'); reach('donkey-kick banded-donkey-kick',5,how='tilt',mode='flat')
reach('superman superman-hold prone-i-raise',5,mode='flat')
# ================================================================ walks and bridges on straight arms
def _softmin(v,t=.012): v=np.asarray(v,float); m=v.min(); return float(m-t*np.log(np.exp(-(v-m)/t).sum()))
_WS=10; _WQ=1.16; _WP={'L':[0,1,1,3,3,5,5,7,7,9,9],'R':[0,0,2,2,4,4,6,6,8,8,9]}      # where each hand stands after each of the ten steps, in ninths of the way
def wwalk4(s):
    """both hands stand still at the start and at the end and step in turn in between; the shoulders ride over the hand that carries, on a straight arm"""
    q=ease_(s)*_WS; i=min(_WS-1,int(q)); r=q-i; m=ease_(min(1.,max(0.,(r-.08)/.84))); h=np.sin(np.pi*min(1.,max(0.,(r-.08)/.84)))**2; Sz=.36-_WQ*ease_(s)+.015; Z={}; H=[]
    for sd in 'LR': W_=_WP[sd]; mv=W_[i+1]!=W_[i]; z=.36-_WQ*(W_[i]+(W_[i+1]-W_[i])*m)/9; Z[sd]=(z,.050*h if mv else 0.); H.append(float(.030+np.sqrt(.588**2-min(.30,abs(z-.085-Sz))**2)+(.30*ease_(min(1.,max(0.,(h-.30)/.55))) if mv else 0.)))
    Sy=_softmin(H); wall_=-.98; up_h={sd:ease_(min(1.,max(0.,(Z[sd][1]/.05-.30)/.55)))*.30 for sd in 'LR'}
    def at_(Sy):
        dz=min(1.38,Sz-wall_); u=nrm(np.array([0,-np.sqrt(max(1e-4,1.385**2-dz**2)),dz])); t=deg(atan2(u[2],u[1])); p=lay(dict(rp=(t,0,0),sp=(-3,0,0),hd=(-20,0,0),pel=(0,1,0),leg=dict(fk=(-2,1,0),kn=2,an=14)),(Sy,Sz))
        for sd in 'LR': b=palm(.235,Z[sd][0],18,Z[sd][1],e=(.6,.1,-.9)); p['arm'+sd]=b if sd=='L' else mirror(b)
        return p
    return {**at_(Sy),'hop':tuple(up_h.values())}
def _wwfix(p,s):
    """the hand that carries has a straight arm, never a too short one"""
    u_=p.pop('hop',(0.,0.)); p=dict(p)
    for _ in range(4): i_=look(p)[0]; m_=-_softmin([-(i_['armL']-u_[0]),-(i_['armR']-u_[1])],.008); p['pel']=(p['pel'][0],p['pel'][1]-(m_-.997)*.62,p['pel'][2])
    return p
renew('wall-walk',wwalk4,keys=144); _ww=onwall('wall-walk',-1.142); post('wall-walk',_wwfix)
reach('crab-walk',9,how='tilt',mode='flat',agg='max'); reach('tabletop-bridge',7,how='tilt',mode='flat')
reach('heel-tap',14,mode='flat',each=True)
# ================================================================ planks: forearms flat, the shoulders right above the elbows
def underelbow(slugs,piv='ft',back=.012,at_=0.):
    """the body turns about toes or knees and the forearms move, once for the whole movement"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def fix(f=f,memo=memo):
            if 'a' not in memo:
                q=fin(f(at_)); M=lambda X,j:(X[IX[j+'L']]+X[IX[j+'R']])/2; _,_,X=full(q); P0=M(X,piv)*[0,1,1]; yE=.046; want=yE+L1_*.998
                def turned_(a): _,_,X1=full(q); return turnb(q,X1,P0,a)
                a=0.
                for _ in range(8): _,_,X1=full(turned_(a)); d=want-M(X1,'ua')[1]; a-=d/max(.3,float(M(X1,'ua')[2]-P0[2]))
                _,_,X1=full(turned_(a)); dz=float(M(X1,'ua')[2])+L2_-back-float(M(X1,'hd')[2]); memo['a']=(a,P0,dz)
            return memo['a']
        def g(s,f=f,fix=fix):
            a,P0,dz=fix(); q=fin(f(s)); _,_,X=look(q); q=turnb(q,X,P0,a); return shifted(q,(0,0,dz))
        e.f=g; e.fix=fix
underelbow('plank weighted-plank plank-leg-lift spiderman-plank plank-hip-dips'); underelbow('knee-plank','ca')
handsby('body-saw',(0,0,.105)); 
from gear import disc,rod,box,tube
# ================================================================ bikes: the saddle is as high as a saddle has to be (knee bent by 28 degrees at the lowest pedal), long arms to the bars
CRK=lambda sd:((lambda c:(np.asarray(c.p['Q'+sd]),np.array(c.p['P'+sd]))),box((-.045,-.012,-.045),(.045,.012,.045),58,.05))      # the pedal turns with the foot
_BB=np.array([0,.30,.18]); _BR=.165
def _cranks(u):
    q={}
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)):
        t=2*np.pi*(u+ph); P=_BB+np.array([sx*.105,_BR*np.cos(t),_BR*np.sin(t)]); R=Rx(10-16*np.sin(t+.6)); q['leg'+sd]=dict(f=(tuple(P-R@np.array([0,-.080,.105])+np.array([0,.030,0])),R,R),k=(sx*.06,.6,1)); q['P'+sd]=tuple(P); q['Q'+sd]=R
    return q
def _saddle(kn=28.,seat=72.):
    """where the middle between both hips has to be"""
    a,b=rig.leg['L']['l1'],rig.leg['L']['l2']; D=np.sqrt(a*a+b*b+2*a*b*cos(rad(kn))); v=np.array([0,sin(rad(seat)),-cos(rad(seat))]); A_=[np.asarray(_cranks(u)['leg'+k]['f'][0]) for u in np.linspace(0,1,48,endpoint=False) for k in 'LR']; hx=.098; lo,hi=.5,1.1
    for _ in range(40):
        d=(lo+hi)/2; H=_BB+v*d; m=max(np.linalg.norm(H+V3(np.sign(x[0])*hx,0,0)-x) for x in A_); lo,hi=(d,hi) if m<D else (lo,d)
    return _BB+v*lo
_HIP=_saddle(); _ST=float(_HIP[1])-.072      # top of the saddle
def _rider(lean,sp,hd):
    p=dict(rp=(lean,0,0),sp=(sp,0,0),hd=(hd,0,0)); p['pel']=tuple(_HIP-rx(lean)@np.array([0,-.016,-.006])); return p
def _reachgrip(p,d,x,el,lat,e):
    """a grip in direction d from the shoulders, x from the middle, for an elbow of el"""
    d=nrm(V3(*d)); lo,hi=.45,.72; T=rch(el); _,_,X=full(p); S_=(X[IX['uaL']]+X[IX['uaR']])/2
    for _ in range(22):
        D=(lo+hi)/2; G_=S_+d*D; q=dict(p); 
        for k in 'LR': q['arm'+k]=dict(g=(sg(k)*x,G_[1],G_[2]),lat=tuple(V3(*lat)*V3(sg(k),1,1)),e=tuple(V3(*e)*V3(sg(k),1,1)),we=0,curl=.95)
        r=full(q)[0]['armL']; lo,hi=(D,hi) if r<T else (lo,D)
    return S_+d*lo
_CY=_rider(24,10,-14); _CG=_reachgrip(_CY,(0,-.50,.87),.20,22,(1,0,-.2),(.5,-1,-.2)); _OC=_rider(36,14,-30); _OG=_reachgrip(_OC,(0,-.55,.83),.21,24,(1,0,-.25),(.5,-1,-.2))
def _bikef(P,G_,x,lat):
    def f(u): return {**P,**_cranks(u),**{'arm'+k:dict(g=(sg(k)*x,float(G_[1]),float(G_[2])),lat=tuple(V3(*lat)*V3(sg(k),1,1)),e=(sg(k)*.5,-1,-.2),we=0,curl=.95) for k in 'LR'}}
    return f
from moves_fix import WH
_SP=np.array([0,_ST-.03,float(_HIP[2])-.045]); _ax=lambda t:_BB+(_SP-_BB)*t
_CRW3=[(.013,G.STEEL,(lambda sd,sx:lambda c:[_BB+np.array([sx*.045,0,0]),np.array(c.p['P'+sd])*[0,1,1]+np.array([sx*.045,0,0])])(sd,sx)) for sd,sx in(('L',1),('R',-1))]
_y,_z=float(_CG[1]),float(_CG[2])
_FRB=many(rod(tuple(_BB),tuple(_SP),.022,G.FRAME,8,.08),G.saddle(_ST,z=float(_HIP[2])-.045),rod(tuple(_BB),(0,.09,-.42),.024,G.FRAME,8,.08),rod(tuple(_BB),(0,.10,.66),.024,G.FRAME,8,.08),rod((0,.33,.23),(0,_y-.085,_z-.055),.024,G.FRAME,8,.08),rod((-.26,_y,_z),(.26,_y,_z),.016,G.STEEL,8,.05),rod((0,_y-.10,_z-.062),(0,_y,_z),.018,G.FRAME,7,.05),*[rod((-.26,.03,z),(.26,.03,z),.026,G.FRAME,8,.08) for z in(-.44,.68)],*[rod((0,.03,z),(0,.11,z*.95),.02,G.FRAME,7,.05) for z in(-.44,.68)],disc((0,.32,.53),(1,0,0),.235,.035,62,34,rings=(.84,.25)))
_y2,_z2=float(_OG[1]),float(_OG[2]); _RW,_FW=-.285,.835; _HT=np.array([0,_y2-.075,_z2-.115]); _FK=np.array([0,.34,_FW]); _hb=_HT+(_FK-_HT)*.17
_BIKE=many(WH(_RW),WH(_FW),rod(tuple(_BB),tuple(_SP),.017,G.FRAME,8,.08),rod(tuple(_BB),tuple(_hb),.019,G.FRAME,8,.08),rod(tuple(_ax(.76)),tuple(_HT+(_FK-_HT)*.05),.017,G.FRAME,8,.08),rod(tuple(_BB),(0,.34,_RW),.012,G.FRAME,7,.08),rod(tuple(_ax(.76)),(0,.34,_RW),.012,G.FRAME,7,.08),rod(tuple(_HT),tuple(_FK),.016,G.FRAME,8,.08),G.saddle(_ST,z=float(_HIP[2])-.045,w=.074),rod((-.24,_y2,_z2),(.24,_y2,_z2),.014,G.STEEL,8,.05),rod(tuple(_HT),(0,_y2,_z2),.014,G.FRAME,7,.05),disc((.02,.30,.18),(1,0,0),.085,.012,96,22,rings=(.6,)))
def _again(slug,f,*gear,**k):
    """the movement is built anew; what was tuned for its hands stays"""
    o=BOOK[slug]; e=ex(slug,f,*gear,**{'mode':o.mode,'cam':o.cam,**k}); 
    if getattr(o,'keys',None): e.keys=o.keys
    if getattr(o,'both',0): e.both=o.both
    return e
_again('cycling',_bikef(_CY,_CG,.20,(1,0,-.2)),(fixed(),_FRB),CRK('L'),CRK('R'),links=_CRW3); _again('outdoor-cycling',_bikef(_OC,_OG,.21,(1,0,-.25)),(fixed(),_BIKE),CRK('L'),CRK('R'),links=_CRW3)
print('bike hip',np.round(_HIP,3),'saddle',round(_ST,3),'bars',np.round(_CG,3),np.round(_OG,3))
# ================================================================ air bike and elliptical: levers within reach, one arm nearly long while the other pulls
import moves_true as MT_
_ABP=_rider(12,8,-2); _AH=(.150,.90); _AAMP=.185
def abike3(u):
    p={**_ABP,**_cranks(u)}
    for sd,sx in(('L',1),('R',-1)): th=-sx*_AAMP*np.cos(2*np.pi*u-np.pi/4); g=MT_.turnq(MT_._AO,th,_AH); p['arm'+sd]=dict(g=(sx*.27,g[1],g[0]),lat=(sx*1.,0,0),e=(sx*.5,-1,-.4),we=0,curl=.95); p['T'+sd]=th
    return p
def _al3(sd,sx): return lambda c:[(lambda q:np.array([sx*x,q[1],q[0]]))(MT_.turnq(MT_._AO,c.p['T'+sd],q_)) for x,q_ in((.09,(0,0)),(.14,(.04,.30)),(.17,_AH),(.27+.075,_AH))]
_FRA=many(rod(tuple(_BB),tuple(_SP),.022,G.FRAME,8,.08),G.saddle(_ST,z=float(_HIP[2])-.045,w=.092),rod(tuple(_BB),(0,.09,-.42),.024,G.FRAME,8,.08),rod(tuple(_BB),(0,.10,.62),.024,G.FRAME,8,.08),disc((0,.46,.62),(1,0,0),.34,.05,62,40,rings=(.90,.62,.22)),*[rod((-.26,.03,z),(.26,.03,z),.026,G.FRAME,8,.08) for z in(-.44,.72)],rod((0,.03,-.44),(0,.11,-.42),.02,G.FRAME,7,.05),rod((0,.03,.72),(0,.14,.68),.02,G.FRAME,7,.05))
_again('assault-bike',abike3,(fixed(),_FRA),CRK('L'),CRK('R'),links=_CRW3+[(.0155,G.STEEL,_al3(sd,sx)) for sd,sx in(('L',1),('R',-1))])
MT_._LV[2]=(-.10,.31); MT_._LV[3]=(-.10,.53)
def _elarms(p,s):
    for sd,sx in(('L',1),('R',-1)): g=MT_.lever(p['T'+sd],(-.10,.44)); p['arm'+sd]=dict(p['arm'+sd],g=(sx*.26,float(g[1]),float(g[0])))
    return p
post('elliptical',_elarms)
# ================================================================ stair machine: the lower leg gets long before the next step
from moves_fine import rail
(_ry3,_rz3),_rt3=rail(.36); post('stair-climber',lambda p,s:{**p,'pel':(p['pel'][0],p['pel'][1]+.078,p['pel'][2]+.02),**{'arm'+k:dict(p['arm'+k],g=(sg(k)*.36,_ry3,_rz3),lat=tuple(-_rt3)) for k in 'LR'}})
# ================================================================ standing calf work on straight knees
tallen('standing-calf-raise barbell-calf-raise smith-calf-raise rocking-calf-raise donkey-calf-raise weighted-donkey-calf-raise',5); tallen('single-leg-calf-raise',5,'L'); tallen('heel-to-toe-walk',7); tallen('landmine-squat',9); legcap('tibialis-raise',5,how='y',mode='flat')
def _chord(k): a,b=rig.leg['L']['l1'],rig.leg['L']['l2']; return float(np.sqrt(a*a+b*b+2*a*b*cos(rad(k))))
def pogo3(u):
    """small hops from the ankles: the knees hardly bend"""
    d=min(u%1.,1-u%1.); c=np.cos(np.pi/2*min(1.,d/.20))**2; fl=max(0.,min(1.,(u%1.-.20)/.60)); y=.115*4*fl*(1-fl) if .20<u%1.<.80 else 0.; heel=16+24*(1-c); kn=9+14*c
    A=rig.foot('L',.10,0.,5,heel,0,y)[0]; z=.035; pel=float(A[1])+np.sqrt(_chord(kn)**2-(float(A[2])-z)**2)+.016
    return dict(pel=(0,pel,z),rp=(3,0,0),sp=(0,0,0),hd=(-1,0,0),leg=dict(x=.10,z=0,y=y,yaw=5,heel=heel,k=(.05,.2,1)),arm=dict(fk=(16-6*c,40,0),el=70+8*c,curl=.4))
renew('pogo-hops',pogo3,keys=64)
# ================================================================ leg press: hips and knees only as deep as the lower back stays on the pad; the calf raise moves the platform, not the knees
_lpf=BOOK['leg-press'].f; BOOK['leg-press'].f=lambda s:_lpf(s*.63)
_LPE=BOOK['leg-press-calf-raise']; _LPQ=fin(_LPE.f(0.)); _U45=np.array([0,.70711,.70711]); _N45=np.array([0,.70711,-.70711]); _,_,_LPX=full(_LPQ)
def lpcalf4(s,kn=7.):
    """the balls of the feet push the platform up its rail while the knees stay nearly straight"""
    p=dict(_LPQ); sh=[]
    for sd,sx in(('L',1),('R',-1)):
        A0,R0,Rt=_LPQ['leg'+sd]['f']; A0=np.asarray(A0,float); R0=np.asarray(R0); H=_LPX[IX['th'+sd]]; bo=R0@(rig.J[IX['to'+sd]]-rig.J[IX['ft'+sd]]); Q=rot((1,0,0),rad(44*s)); b=Q@bo; dx=A0[0]-H[0]; D=np.sqrt(_chord(kn)**2-dx*dx); c0=(A0+bo)@_N45
        lo,hi=rad(30),rad(66)
        for _ in range(40):
            m=(lo+hi)/2; A=H+np.array([dx,D*sin(m),D*cos(m)]); lo,hi=(m,hi) if (A+b)@_N45<c0 else (lo,m)
        A=H+np.array([dx,D*sin(lo),D*cos(lo)]); p['leg'+sd]=dict(_LPQ['leg'+sd],f=(tuple(A),Q@R0,Rt)); sh.append(float((A+b-A0-bo)@_U45))
    p['rail']=(sh[0]+sh[1])/2; return p
_LPE.f=lpcalf4; _h1,_g1=_LPE.gear[1]; _LPE.gear[1]=((lambda c,h=_h1:(h(c)[0],np.asarray(h(c)[1],float)+_U45*c.p.get('rail',0.))),_g1)
# ================================================================ tandem walk: the heel comes down right in front of the toes, not on them
def h2t3(u):
    from moves_new import walkf
    p=bare(walkf(u,L=.345,lean=0,by=.992,bob=.006,armA=0,el=8,x=.0,lift=.05))
    for sd in'LR': p['leg'+sd]=dict(p['leg'+sd],x=.012,yaw=0)
    return up(p,arm=dict(fk=(62,14,0),el=8,curl=.1))
renew('heel-to-toe-walk',h2t3); feetby('heel-to-toe-walk',lambda sd,s:(.009+.060*max(0,-np.sin(2*np.pi*(s+(0. if sd=='L' else .5))))**1.5,0,0)); tallen('heel-to-toe-walk',7)
# ================================================================ sitting fold: straight knees, the hands go from the shins to the edges of the feet
def slide2(sl,A,B,eA,eB,hb=PALM,side=(1.,0.,0.,-1.),start=(-4,2,2),most=(80.,90.,56.),th=(48,24,2,10,12),spins=range(-60,61,15)):
    """like slide, from one bone to another"""
    for sd in 'LR':
        m1=np.array([sg(sd),1,1]); r=[BH.place(sl,sd,b+sd,np.array(q,float)*m1,np.array(f0,float)*m1,spins,e,eb=0,hb=hb,side=side,start=start,most=most,us=(u,)) for (b,q,f0),e,u in((A,eA,0.),(B,eB,1.))]
        for x in r: print('slide2',sl,sd,'gap',round(x[0],1),'inside',round(x[3],1),'spin',x[2],'swing',x[1]['sw'])
        def f(p_,s,sd=sd,r=r): was=rig.lite; rig.lite=True; q=rig.pose(settle({a:v for a,v in p_.items() if a[:3]!='arm'})); rig.lite=was; w=ease_(s); return {**p_,'arm'+sd:_blend(BH.armof(sd,*q,r[0][1],eA,0,(0,0)),BH.armof(sd,*q,r[1][1],eB,0,(0,0)),w)}
        post(sl,f); put(sl,**{sd:touch(on='body',at=hb[0],tilt=hb[1],side=side,start=start,most=most,thumb=th,still=False)})
from moves_hold import _blend,BH
def fold4(s): return dict(pel=(0,.118,-.10),rp=(-6+28*s,0,0),sp=(4+41*s,0,0),hd=(8*s,0,0),leg=dict(x=.075,z=.925,yaw=2,toe=74,k=(.03,1,.2)),arm=dict(fk=(20,60,0),el=20,curl=.2))
renew('seated-forward-fold-stretch',fold4); slide2('seated-forward-fold-stretch',('tk',(.150,.610,.085),(-.2,-1,0)),('ft',(.262,.062,.115),(-.05,-1,.15)),(.6,-.7,-.3),(.7,-.3,-.3))
# ================================================================ wrist stretch: the stretched arm is long and points across, so that the other hand reaches its fingers
_WD=nrm(V3(-.45,-.12,.885)); _WH=nrm(_WD*V3(1,0,1))
def wflex3(s):
    P=stand(.13,10); q={k:v for k,v in P.items() if k!='arm'}; a=rad(20+62*ease_(s)); fd=_WH*cos(a)+V3(0,1,0)*sin(a); q['armL']=dict(g=tuple(V3(.21,1.488,.016)+_WD*.66),lat=(float(_WH[2]),0,float(-_WH[0])),fd=tuple(fd),e=(.4,-1,-.2),curl=.05); q['armR']=dict(fk=(30,60,0),el=70,curl=.2); return q
renew('wrist-flexor-stretch',wflex3); reach('wrist-flexor-stretch',5,'L',mode='flat')
from moves_hold import hold
_p=(.601,1.046,.312); hold('wrist-flexor-stretch','R','f31L',_p,(.0,0,1),e=(.8,-.8,.2),eb=0,of='L',us=(0.,.5,1.),hb=pt(9.5),th=(44,26,2,12,18),start=(0,6,6),most=(80.,90.,56.),spins=range(-90,91,15))
# ================================================================ arm across the chest, straight
_XA=[(0.,nrm(V3(.12,-.06,.99))),(1.,nrm(V3(.70,-.12,.70)))]
def crossb3(s):
    P=stand(.13,10); q={k:v for k,v in P.items() if k!='arm'}; d=nrm(_XA[0][1]*(1-s)+_XA[1][1]*s); q['armR']=dict(g=tuple(V3(-.21,1.488,.016)+d*.66),lat=(0,-1,0),e=(-.6,-.35,.6),curl=.12); q['armL']=dict(fk=(22,70,-20),el=62,curl=.25); return q
renew('cross-body-shoulder-stretch',crossb3); reach('cross-body-shoulder-stretch',9,'R',mode='flat')
from moves_form import takes,way
takes('cross-body-shoulder-stretch','L','uaR',(-.422,1.322,.020),way((-.422,1.322,.020),240,'R'),.24,.66,e=(.12,-1,.10),eb=0,of='R',us=(.75,1.),hb=pt(8.),th=(50,26,2,14,18),start=(0,6,6),most=(86.,96.,60.),spins=range(-60,61,15),sws=range(-24,25,8))
import moves_touch as MTO_
MTO_._XH=MTO_._xheld(); glide('cross-body-shoulder-stretch','armL',0,(.36,MTO_._xabs((.11,-.215,.045))),(.56,MTO_._xabs((.055,-.125,.115))),(.72,MTO_._xhov((.01,-.020,.080))),(.86,MTO_._xhov((0,0,.006))),1,soft=True)
# ================================================================ forearms upright on the posts, upper arms level
post('doorway-chest-stretch',lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],g=(sg(k)*.528,1.775,.10),fd=(-sg(k)*.02,1,0)) for k in 'LR'}}); MT_.flatfore('doorway-chest-stretch',.112,.124)
# ================================================================ wall slide: from bent elbows beside the shoulders to long arms overhead
post('wall-slide',lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],g=(sg(k)*(.500-.215*ease_(s)),1.742+.40*s,p['arm'+k]['g'][2]),e=(sg(k)*1.,-.9+.5*s,.05)) for k in 'LR'}}); reach('wall-slide',24,axis=(0,1,0))
post('assisted-pistol-squat',lambda p,s:{**p,'rp':(p['rp'][0]-9*ease_(s),*p['rp'][1:]),**({'Rp':rx(-9*ease_(s))@np.asarray(p['Rp'])} if 'Rp' in p else {}),'legR':dict(p['legR'],fk=(p['legR']['fk'][0]-7*ease_(s),*p['legR']['fk'][1:]))})
# ================================================================ holding on to a post: long arms that carry some of the weight
for _s in('assisted-squat','assisted-pistol-squat'):
    handsby(_s,(0,.060 if _s=='assisted-squat' else -.030,0)); post(_s,lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],e=(sg(k)*1.,-.35,-.3),loose=24) for k in 'LR'}}); longer(_s,14); _st=BOOK[_s].step(); e=BOOK[_s]; _h0,_g0=e.gear[0]; e.gear[0]=((lambda c,h=_h0,t=_st:(h(c)[0],np.asarray(h(c)[1],float)+V3(0,0,t))),_g0); print(_s,'post further by',round(_st,3))
# ================================================================ overhead arms that lock, low arms that hang long
reach('kettlebell-windmill',3,'R',mode='flat'); reach('kettlebell-windmill',7,'L',mode='flat'); handsby('kettlebell-windmill',(.014,0,.004),who='L'); reach('kettlebell-arnold-press',8)
# ================================================================ lying W: upper arms half way down, forearms forward and out
post('prone-w-raise',lambda p,s:{**p,**{'arm'+k:dict(g=(sg(k)*(.600-.035*s),.050+.195*s,.548-.030*s),lat=(sg(k)*.880,0,-.475),fd=(sg(k)*.475,.04*s,.880),e=(sg(k)*.55,.20+.35*s,-.95),curl=.10,cl=(0,-10*s)) for k in 'LR'}})
# ================================================================ front crawl: the arm gets long in front and long again beside the thigh
_CR3=np.array([(.00,.02,-.08,.725,-6),(.11,.03,-.27,.625,-38),(.24,-.01,-.55,.15,-84),(.37,.02,-.48,-.33,-124),(.49,.125,-.14,-.650,-160),(.59,.23,.03,-.50,-146),(.70,.30,.02,-.06,-104),(.81,.23,.03,.33,-52),(.91,.09,-.01,.620,-16)]); MSM_=__import__('moves_smooth'); MSM_._CP=MSM_.around(_CR3[:,0],_CR3[:,1:])
# ================================================================ (the list of the check by eye)
# the chop swings round the body on long arms
reach('cable-woodchop banded-woodchop',36,how='pair',mode='least')
post('landmine-rotation',lambda p,s:(lambda w:{**p,'pel':(p['pel'][0],p['pel'][1],p['pel'][2]-.085*w)})(np.cos(2*np.pi*s)**2))
from moves_form import lmhands; post('landmine-rotation',lmhands)
reach('squat-to-overhead-reach',48,mode='least'); reach('squat-to-overhead-reach',6)
post('seated-leg-curl',lambda p,s:{**p,**{'leg'+k:dict(p['leg'+k],kn=p['leg'+k]['kn']-7*s) for k in 'LR'}})
# seated leg curl: a round joint where the lever turns beside the knee
_e=BOOK['seated-leg-curl']; _e.gear+=Ex('_',_e.f,(((lambda c:(np.eye(3),(c.bone('caL')+c.bone('caR'))/2*V3(0,1,1))),many(*[disc((s*.27,0,0),(1,0,0),.036,.022,62,20) for s in(-1,1)])),)).gear
handsby('incline-dumbbell-curl incline-hammer-curl',(.022,0,0),lambda s:np.sin(np.pi*s)**2)
cam('wall-push-up',-112,9); cam('bodyweight-calf-raise bodyweight-single-leg-calf-raise',-112,8); cam('wall-calf-stretch',-108,9)
post('cable-woodchop banded-woodchop',lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],loose=16) for k in 'LR'}})
# ================================================================ push-ups with wide or turned hands: elbows go back over the hands, not out over the fingers
moves_hand.pole('archer-push-up',(.30,.30,-1));  moves_hand.pole('pseudo-planche-push-up',(.10,.20,-1))
moves_hand.pole('seated-knee-tuck',(.12,.12,-1)); longer('seated-knee-tuck',8,(0,0,-1))
def hipsw3(u):
    """the knee that falls outward goes down to the floor, the other one follows only as far as a hip turns inward"""
    k=float(np.tanh(2.2*np.sin(2*np.pi*u))/np.tanh(2.2)); p=dict(pel=(0,.125,0),rp=(-14,0,34*k),sp=(20,0,-19*k),hd=(2,0,-7*k))
    for sd,sx in(('L',1),('R',-1)): o=(1+np.tanh(4*k*sx))/2; p['leg'+sd]=dict(x=.31,z=.50,yaw=10+16*sx*k,k=(k*(.62+.73*o)+sx*.12,1-(.40+.32*o)*abs(k),.30))
    return up(p,arm=palm(.27,-.30,170,e=(.5,.1,-1)))
renew('hip-switch',hipsw3); from moves_form import rollfeet; rollfeet('hip-switch'); longer('hip-switch',8,(0,0,-1))
handsby('wall-push-up bodyweight-calf-raise bodyweight-single-leg-calf-raise wall-calf-stretch',(0,0,-.008))
# ================================================================ typewriter: the chest slides from hand to hand just above the floor, one arm long, one folded
from moves_push import body_line,solve_th,_az as _AZ
def _nearfeet(p,kn=4.):
    """the hips go back until the longer leg reaches its toes"""
    T=_chord(kn)/_chord(0.)
    for _ in range(3): i=look({k:v for k,v in p.items() if k[:3]!='arm'})[0]; m=max(i['legL'],i['legR']); p={**p,'pel':(p['pel'][0],p['pel'][1],p['pel'][2]-max(0.,m-T)*.913)}
    return p
def typew3(u,h=.212):
    x_=float(np.sin(2*np.pi*u)); p=body_line(solve_th(h)); p['pel']=(.155*x_,p['pel'][1],p['pel'][2]); p['rp']=(p['rp'][0],0,8*x_); p['leg']=dict(p['leg'],x=.15); p=_nearfeet(p)
    for sd,sx in(('L',1),('R',-1)): v=(1+sx*x_)/2; b=palm(.600,_AZ-.02,48,0,e=(.62,.45*v-.1,-.80)); p['arm'+sd]=b if sx>0 else mirror(b)
    return p
renew('typewriter-push-up',typew3,keys=72)
# ================================================================ archer: the body swings down round the long arm until the other one is folded
def archer3(u):
    w=(1-np.cos(4*np.pi*u))/2; sg_=1 if u%1.<.5 else -1; x=.235*w; yw=float(np.degrees(np.arcsin(.30*x/.47)))
    def at_(h):
        p=body_line(solve_th(h)); p['pel']=(.70*x*sg_,p['pel'][1],p['pel'][2]); p['rp']=(p['rp'][0],0,yw*sg_); p['leg']=dict(p['leg'],x=.15); p=_nearfeet(p)
        for sd,sx in(('L',1),('R',-1)): v=w if sx==sg_ else 0.; b=palm(.600,_AZ-.02,58,0,e=(.55,.45*v-.1,-.80)); p['arm'+sd]=b if sx>0 else mirror(b)
        return p
    T_=rch(7); lo,hi=.15,.62
    for _ in range(15): h=(lo+hi)/2; i=look(at_(h))[0]; lo,hi=(h,hi) if max(i['armL'],i['armR'])<T_ else (lo,h)
    return at_(max(lo,.205))
renew('archer-push-up',archer3,keys=96)
# ================================================================ the get-up lies down as slowly as it came up
def retime(sl,*k):
    """the same movement, other tempo: (new moment, old moment)"""
    from scipy.interpolate import PchipInterpolator as P_; g=P_([a for a,_ in k],[b for _,b in k]); e=BOOK[sl]; f=e.f; e.f=lambda u:f(float(g(u%1. if u!=1. else 1.)))
retime('kettlebell-turkish-get-up',(0,0),(.70,.70),(.74,.74),(.785,.785),(.825,.825),(.86,.87),(.875,.89),(.920,.955),(.932,.970),(.985,.989),(1,1))
# ================================================================ burpee family: while the hands stand on the floor the chest stays within reach of them; the arms swing into and out of that place without a jump
def planted(sl,el=5.,ramp=.055,air=.095):
    e=BOOK[sl]; f=e.f; memo={}; T=rch(el); on=lambda p:'g' in p.get('armL',{}) and 'J' not in p['armL'] and float(np.asarray(p['armL']['g'],float)[1])<.075
    us=np.arange(481)/480; O=[on(fin(f(float(u)))) for u in us[:-1]]
    if all(O): win=None
    else:
        i0=next(i for i in range(480) if O[i] and not O[i-1]); i1=next(i for i in range(i0,i0+480) if not O[i%480]); win=(us[i0%480],us[i0%480]+(i1-i0)/480); print(sl,'hands on the floor from',np.round(win,3))
    G_=None if win is None else {k:dict(fin(f((win[0]+win[1])/2%1.))['arm'+k]) for k in 'LR'}
    def need(p):
        q=dict(p); q.update({'arm'+k:v for k,v in (G_ or {k:p['arm'+k] for k in 'LR'}).items()} if G_ is None else {'arm'+k:G_[k] for k in 'LR'}); i,RR,XX=look(q); r0=max(i['armL'],i['armR']); g=smin(r0,T); d=nrm(sum(nrm(XX[IX['hd'+k]]-XX[IX['sh'+k]]) for k in 'LR')*[0,1,1])
        if r0-g<1e-4: return np.zeros(3)
        a,ra,b=0.,r0,(r0-g)*(L1_+L2_)
        for _ in range(8):
            rb=(lambda j:max(j['armL'],j['armR']))(look({**q,'pel':tuple(np.asarray(q['pel'],float)+d*b)})[0])
            if abs(rb-g)<1.5e-4 or abs(rb-ra)<1e-7: break
            a,b,ra=b,min(.12,b+(g-rb)*(b-a)/(rb-ra)),rb
        return d*b
    def g_(u):
        p=fin(f(u))
        if win is None: w=1.
        else: x=(u-win[0]+.25)%1.-.25; w=1. if 0<=x<=win[1]-win[0] else ease_(max(0.,1+x/ramp)) if x<0 else ease_(max(0.,1-(x-(win[1]-win[0]))/ramp))
        return p if w<=0 else {**p,'pel':tuple(np.asarray(p['pel'],float)+need(p)*w)}
    e.f=g_
    if win is not None:
        a,b=win; bothglide(sl,a-air,a+.014); c=b-.014; bothglide(sl,*((c-1.,c-1.+air+.03) if c>=1. else (c,c+air+.03)))
from moves_touch import palmsout; palmsout('burpee half-burpee sprawl squat-thrust',.020)
for _s in('burpee','half-burpee','sprawl','squat-thrust'): planted(_s)
# ================================================================ nothing is asked to reach farther than it can
reach('lying-rear-lateral-raise',9,mode='flat'); reach('single-arm-dumbbell-tricep-extension',6,'L',mode='cap'); reach('kettlebell-lunge-pass-through',5,mode='cap',each=True); reach('machine-row',5,how='tilt',mode='cap')
legcap('step-down',4,how='y',who='R'); legcap('kettlebell-snatch kettlebell-clean-and-press kettlebell-high-pull kettlebell-swing squat-to-overhead-reach barbell-bench-squat dumbbell-bench-squat barbell-bench-front-squat',3,how='y')
def _wgs(p,s):
    """both hands really on the floor beside the front foot"""
    i,RR,XX=look(p); w={k:1. if 'J' in p['arm'+k] else 0. for k in 'LR'}; m=max(i['armR'],i['armL'] if not w['L'] else 0.); g=smin(m,rch(5)); 
    if m-g<1e-4: return p
    d=nrm(XX[IX['hdR']]-XX[IX['shR']])*[0,1,1]; b=(m-g)*(L1_+L2_)
    for _ in range(4): j=look({**p,'pel':tuple(np.asarray(p['pel'],float)+d*b)})[0]; r=max(j['armR'],j['armL'] if not w['L'] else 0.); b+=(r-g)*(L1_+L2_)
    return {**p,'pel':tuple(np.asarray(p['pel'],float)+d*b)}
post('worlds-greatest-stretch',_wgs)
reach('seated-row banded-lat-pulldown barbell-row wide-grip-lat-pulldown barbell-front-raise-and-pullover dumbbell-sumo-squat',4,mode='cap'); reach('swim-bench hamstring-stretch bird-dog',4,mode='cap',each=True); reach('kettlebell-high-pull single-arm-cable-pushdown cable-kneeling-concentration-extension kettlebell-snatch kettlebell-clean-and-press single-arm-dumbbell-shoulder-press kettlebell-one-arm-military-press',4,'L',mode='cap')
reach('inverted-row weighted-inverted-row incline-row',5,how='toes',mode='cap'); reach('ring-dip chest-dip weighted-dip negative-dip',4,how='body',mode='cap',axis=(0,1,0)); reach('assisted-pistol-squat',5,how='tilt',mode='cap',agg='max'); reach('inchworm weighted-bench-dip',4,how='body',mode='cap',agg='max')
