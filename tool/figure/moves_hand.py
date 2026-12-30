"""last pass over every movement: hands turned the way real hands turn, arms really straight where they should be"""
from moves_new import *
L1_,L2_=rig.arm['L']['l1'],rig.arm['L']['l2']
def rch(el): return float(np.sqrt(L1_*L1_+L2_*L2_+2*L1_*L2_*cos(rad(el)))/(L1_+L2_))
def fin(p):
    p=settle(p)
    for k in('barat','hold','cup','barv'): p.pop(k,None)
    return p
DONE_={}
def post(slugs,fn):
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; e.f=(lambda f:lambda s:fn(fin(f(s)),s))(f)
def look(p):
    was=rig.lite; rig.lite=True
    try: q=settle(p); RR,XX=rig.pose(q)
    finally: rig.lite=was
    return dict(rig.info),RR,XX
def sg(sd): return 1 if sd=='L' else -1
# ---------------------------------------------------------------- which way the palm turns: 0 palm down/back, 90 palms facing each other, 180 palm up
def palmlat(f,phi,sx,out=0.):
    f=nrm(np.array([f[0]*.35,f[1],f[2]])); n=np.array([0,-f[2],f[1]]); v=cos(rad(phi))*np.array([sx,0,0])+sin(rad(phi))*n; return nrm(orth(v,f)+0*n)
def grip(slugs,a,b=None,who='LR',ez=None,fn=None):
    b=a if b is None else b
    def g(p,s):
        t=s if ez is None else ez(s); ph=a+(b-a)*t if fn is None else fn(s)
        for it in range(2):
            _,RR,XX=look(p)
            for sd in who: f=nrm(XX[IX['hd'+sd]]-XX[IX['fa'+sd]]); q=dict(p['arm'+sd]); q.pop('fd',None); q.pop('Rh',None); q['lat']=palmlat(f,ph if not isinstance(ph,dict) else ph[sd],sg(sd)); p['arm'+sd]=q
        return p
    post(slugs,g)
def lat(slugs,v,w=None,fd=None,fd1=None,who='LR',ez=None):
    """fixed or turning direction from the index to the little finger, left-hand numbers"""
    def g(p,s):
        t=s if ez is None else ez(s); m=nrm(v if w is None else mix(v,w,t))
        for sd in who:
            q=dict(p['arm'+sd]); q.pop('Rh',None); q['lat']=m*np.array([sg(sd),1,1]); 
            if fd is not None: q['fd']=nrm(fd if fd1 is None else mix(fd,fd1,t))*np.array([sg(sd),1,1])
            p['arm'+sd]=q
        return p
    post(slugs,g)
def pole(slugs,a,b=None,who='LR',ez=None):
    def g(p,s):
        t=s if ez is None else ez(s); m=np.array(a if b is None else mix(a,b,t),float)
        for sd in who: p['arm'+sd]=dict(p['arm'+sd],e=m*np.array([sg(sd),1,1]))
        return p
    post(slugs,g)
def arm(slugs,sd,d): post(slugs,lambda p,s:{**p,'arm'+sd:dict(d(p,s) if callable(d) else d)})
# ---------------------------------------------------------------- straight where it should be straight
def smin(r,T,w=.005): x=(T-r)/w; return T-w*(np.log1p(np.exp(x)) if x<40 else x)
def turnb(q,XX,piv,dl):
    """the whole body turns about a line from left to right through piv"""
    q=dict(q); R=q.get('Rp'); 
    if R is None: a,b,c=q.get('rp',(0,0,0)); R=ry(c)@rx(a)@rz(-b)
    M=rot((1,0,0),dl); q['Rp']=M@np.asarray(R); q['pel']=tuple(np.array(piv)+M@(np.array(q['pel'],float)-piv)); return q
def reach(slugs,el,who='LR',how='hand',mode='remap',p=1.4,agg=None,each=False,N=17,axis=None):
    """how: hand (the hands and what they hold move), pair (both hands together), body, toes, knee, tilt
       mode: remap (the straightest moment becomes el), flat (el all the time), cap (never straighter than el)"""
    T=rch(el)
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; ag=agg or ('max' if how=='pair' else 'mean'); memo={}
        def limits(f=f,ag=ag,memo=memo):
            if 'l' not in memo:
                if mode!='remap': memo['l']=[(0,1)]*2; return memo['l']
                rs=[]
                for u in np.linspace(0,1,N): i,_,_=look(fin(f(u))); rs.append((i['armL'],i['armR']))
                rs=np.array(rs); cols=['LR'.index(k) for k in who]; A_=rs[:,cols].mean(1) if ag=='mean' else rs[:,cols].max(1)
                memo['l']=[(rs[:,c].min(),rs[:,c].max()) for c in (0,1)] if each else [(A_.min(),A_.max())]*2
            return memo['l']
        def shift(q,D,t,XX):
            q=dict(q)
            if how in('toes','knee'):
                j='ft' if how=='toes' else 'ca'; piv=(XX[IX[j+'L']]+XX[IX[j+'R']])/2*[0,1,1]; S_=(XX[IX['shL']]+XX[IX['shR']])/2*[0,1,1]; d=sum(D[k] for k in who)/len(who); den=np.cross((1,0,0),S_-piv)@(-d); return turnb(q,XX,piv,t/den) if abs(den)>.05 else q
            if how=='tilt':
                S_=(XX[IX['shL']]+XX[IX['shR']])/2*[0,1,1]; piv=np.array(q['pel'],float)*[0,1,1]; d=sum(D[k] for k in who)/len(who); den=np.cross((1,0,0),S_-piv)@(-d); r=q['rp']; q['rp']=(r[0]+deg(t/den),*r[1:]) if abs(den)>.03 else r; return q
            if how=='body':
                d=sum(D[k] for k in who)/len(who)
                if axis is not None: ax=np.array(axis,float); d=ax*(1 if d@ax>0 else -1)
                elif len(who)>1: d=d*[0,1,1]
                q['pel']=tuple(np.array(q['pel'],float)-d*t); return q
            if how=='pair':
                d=nrm(sum(D[k] for k in who)); 
                if 'bar' in q: q['bar']=tuple(np.array(q['bar'],float)+d*t)
                if 'kc' in q: q['kc']=tuple(np.array(q['kc'],float)+d*t)
                for k in who: q['arm'+k]=dict(q['arm'+k],g=np.array(q['arm'+k]['g'],float)+d*t)
                return q
            if 'bar' in q and len(who)>1 and not each:
                d=sum(D.values())/2*[0,1,1]; q['bar']=tuple(np.array(q['bar'],float)+d*t)
                for k in who: q['arm'+k]=dict(q['arm'+k],g=np.array(q['arm'+k]['g'],float)+d*t)
                return q
            for k in who:
                a=dict(q['arm'+k]); kk='g' if 'g' in a else 'w'; tt=t[k] if isinstance(t,dict) else t; dd=D[k]
                if axis is not None: ax=np.array(axis,float); dd=ax*(1 if dd@ax>0 else -1)
                a[kk]=np.array(a[kk],float)+dd*tt; q['arm'+k]=a
            return q
        def g(s,f=f,limits=limits,shift=shift,ag=ag):
            lim=limits(); q=fin(f(s)); i,RR,XX=look(q); D={k:nrm(XX[IX['hd'+k]]-XX[IX['sh'+k]]) for k in who}
            def goal(r,c):
                lo,hi=lim[c]
                if mode=='flat': return T
                if mode=='cap': return smin(r,T)
                if mode=='least': return -smin(-r,-T)
                return r+(T-hi)*(min(1,max(0,(r-lo)/max(1e-6,hi-lo)))**p if hi-lo>.004 else 1)
            def find(m,r0,G_,mk,t0):
                if abs(G_-r0)<1e-4: return 0.
                a,ra=0.,r0; b=t0
                for _ in range(12):
                    rb=m(look(mk(b))[0])
                    if abs(rb-G_)<1.5e-4 or abs(rb-ra)<1e-7: break
                    a,b,ra=b,b+(G_-rb)*(b-a)/(rb-ra),rb; b=max(-.8,min(.4,b))
                return b
            if each:
                t={k:0. for k in who}
                for k in who: r0=i['arm'+k]; G_=goal(r0,'LR'.index(k)); t[k]=find(lambda j:j['arm'+k],r0,G_,lambda b:shift(q,D,{**{x:0. for x in who},k:b},XX),(G_-r0)*(L1_+L2_))
                return shift(q,D,t,XX)
            m=(lambda i:float(np.mean([i['arm'+k] for k in who]))) if ag=='mean' else (lambda i:float(max(i['arm'+k] for k in who))) if ag!='min' else (lambda i:float(min(i['arm'+k] for k in who))); r0=m(i); G_=goal(r0,0); return shift(q,D,find(m,r0,G_,lambda b:shift(q,D,b,XX),(G_-r0)*(L1_+L2_)),XX)
        e.f=g
def legcap(slugs,el=5,how='leg',mode='cap',who='LR'):
    """lowers the hips a little wherever a foot could not be reached"""
    a_,b_=rig.leg['L']['l1'],rig.leg['L']['l2']; T=float(np.sqrt(a_*a_+b_*b_+2*a_*b_*cos(rad(el)))/(a_+b_))
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f
        def g(s,f=f):
            p=f(s); i,RR,XX=look(p); m=lambda i:max(i['leg'+k] for k in who); r0=m(i); G_=smin(r0,T) if mode=='cap' else T
            if abs(G_-r0)<1e-4: return p
            k=max(who,key=lambda k:i['leg'+k]); d=nrm(XX[IX['ft'+k]]-XX[IX['th'+k]])*[0,1,1] if how=='leg' else np.array([0,0,1.]) if how=='z' else np.array([0,-1.,0]); mk=lambda b:{**p,'pel':tuple(np.array(p['pel'],float)+d*b),**({'sz':p['sz']+b} if 'sz' in p else {})}; a,ra=0.,r0; b=(r0-G_)*(a_+b_)
            for _ in range(6):
                rb=m(look(mk(b))[0])
                if abs(rb-G_)<1.5e-4 or abs(rb-ra)<1e-7: break
                a,b,ra=b,b+(G_-rb)*(b-a)/(rb-ra),rb; b=max(-.05,min(.3,b))
            return mk(b)
        e.f=g
# ================================================================ feet first: nothing is out of reach
SGM0,SGM1=BOOK['smith-good-morning'].f(0),BOOK['smith-good-morning'].f(1); BOOK['smith-good-morning'].f=rep(up(SGM0,leg=dict(z=-.10)),up(SGM1,leg=dict(z=-.10),rp=(50,0,0),pel=(0,.95,-.40)))
def rab(s):
    """on the knees, long arms, the rings swing out in front"""
    th=60-40*s; d=np.array([0,sin(rad(th)),cos(rad(th))]); K_=np.array([0,.058,-.50]); p=dict(pel=tuple(K_+d*.462),rp=(90-th,0,0),sp=(4,0,0),hd=(-12-6*s,0,0),leg=dict(fk=(0,2,0),kn=th+2.5,an=-52)); S_=shoulders(p); t=rad(-62+66*s); return up(p,arm=dict(g=(.17-.02*s,S_[1]+.60*sin(t),S_[2]+.60*cos(t)),lat=(1,0,-.1),e=(.4,-1,-.2),we=0,curl=.95),rt=1.95,rz=.36,rx=.20)
BOOK['ring-ab-rollout'].f=rab
legcap('barbell-wide-squat dumbbell-sumo-squat dumbbell-sumo-deadlift belt-squat bodyweight-cossack-squat cossack-squat step-down smith-good-morning hack-squat sumo-squat squat-calf-raise kettlebell-windmill kettlebell-sumo-deadlift hamstring-stretch elliptical doorway-chest-stretch',how='y')
legcap('ring-chest-fly wall-calf-stretch one-arm-push-up archer-push-up typewriter-push-up plank-jack'); legcap('rowing',how='z')
def feetin(slugs,el=4):
    """the feet stand just close enough for straight legs"""
    a_,b_=rig.leg['L']['l1'],rig.leg['L']['l2']; T=float(np.sqrt(a_*a_+b_*b_+2*a_*b_*cos(rad(el)))/(a_+b_))
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f
        def mv(p,d):
            p=settle(p); 
            for k in 'LR': p['leg'+k]=dict(p['leg'+k],z=p['leg'+k]['z']+d)
            return p
        def lazy(s,f=f,mv=mv,memo={}):
            if f not in memo:
                r=lambda d:max(max(look(mv(f(u),d))[0]['leg'+k] for k in 'LR') for u in np.linspace(0,1,13)); lo,hi=-.02,.30
                for _ in range(16):
                    m=(lo+hi)/2
                    if r(m)>T: lo=m
                    else: hi=m
                memo[f]=hi
            return mv(f(s),memo[f])
        e.f=lazy
feetin('t-push-up')
def SAWZ(L_,memo={}):
    if L_ not in memo:
        a,b=-1.4,-.4; S_=np.array([0,.052+.300,.42])
        for _ in range(40):
            m=(a+b)/2
            if np.linalg.norm(S_-rig.foot('L',0,m,2,72,0,0)[0]*[0,1,1])>L_: a=m
            else: b=m
        memo[L_]=a
    return memo[L_]
def saw2(s):
    """the elbows stay, the shoulders rock over them, the feet roll on the toes"""
    ph=rad(17*(2*s-1)); E_=np.array([0,.052,.42]); S_=E_+np.array([0,cos(ph),sin(ph)])*.300; L_=BL+SHO; lo,hi=40.,112.; zt=SAWZ(L_); dist=lambda h:np.linalg.norm(S_-rig.foot('L',0,zt,2,h,0,0)[0]*[0,1,1])
    for _ in range(30):
        m=(lo+hi)/2
        if dist(m)>L_: lo=m
        else: hi=m
    A_=rig.foot('L',0,zt,2,hi,0,0)[0]*[0,1,1]; d=nrm(S_-A_); p=dict(pel=tuple(A_+d*BL),rp=(90-deg(atan2(d[1],d[2])),0,0),sp=(0,0,0),hd=(-12,0,0),leg=dict(x=.075,z=zt,yaw=2,heel=hi,k=(.05,-1,.1))); return up(p,arm=dict(g=(.17,.038,E_[2]+.285),lat=(1,0,0),fd=(-.12,0,1),e=(.12,-1,-.35),curl=.06,thumb=.05))
BOOK['body-saw'].f=saw2
def k2c2(s):
    """from lying flat: one knee comes up, the hands take the shin and draw it in"""
    v=ease_(s); p=sup(-90,2+3*v,4); p.pop('leg'); p['legR']=dict(fk=(2,3,0),kn=3,an=-15); p['legL']=dict(fk=(3+127*v,1,0),kn=4+118*np.sin(rad(90*min(1,v*1.25))),an=-14); q=settle(p); X=rig.pose(q)[1]; K_,F=X[IX['caL']],X[IX['ftL']]; d=nrm(F-K_); f_=nrm(np.cross(d,(1,0,0))); f_=f_ if f_@(K_-X[IX['thL']])>0 else -f_; g1=K_+(F-K_)*.17+f_*.072; w=ease_(min(1,max(0,(s-.12)/.55)))
    for sd,sx,o in(('L',1,.055),('R',-1,.055)): g0=np.array([sx*.30,.055,-.02]); g=g0+(np.array([K_[0]+sx*o,g1[1],g1[2]+(.0 if sx>0 else .02)])-g0)*w+np.array([0,.10*np.sin(np.pi*w),0]); p['arm'+sd]=dict(g=tuple(g),lat=tuple(nrm(np.array([sx*1.,0,0])*(1-w)+d*w)),fd=tuple(nrm(np.array([0,0,1.])*(1-w)+np.array([-sx*1.,-.25,0])*w)),e=(sx*(.8),-.5+.2*w,-.4),curl=.08+.40*w)
    return p
BOOK['knee-to-chest-stretch'].f=k2c2
def fig42(s):
    p=sup(-90,2,4); p.pop('leg'); p['legR']=dict(fk=(82+26*s,-2,0),kn=94-4*s,an=-10); X=rig.pose(settle(p))[1]; K_=X[IX['caR']]; H_=X[IX['thR']]; M=K_+(H_-K_)*.14; A_g=M+np.array([.025,.085,.02]); R=Rx(-40)@Ry(66); p['legL']=dict(f=(tuple(A_g),R,R),k=(1.4,.35,.35)); return up(p,arm=dict(g=(.05,.3,.1),lat=(0,-1,0),fd=(-1,0,0),e=(.8,-.5,-.1)))
BOOK['figure-four-stretch'].f=fig42
for sl in('mountain-climber','cross-body-mountain-climber'): post(sl,lambda p,s:{**p,**{'leg'+k:dict(p['leg'+k],z=p['leg'+k]['z']+.014) for k in 'LR'}})
# ================================================================ hands
HEADH['arm'].update(wb=('head',(.086,-.004,-.058),(0,1,.05),(-.62,.10,-.78)),e=(1,.12,-.10),curl=.22,thumb=.10)
_bh=dict(wb=('head',(.086,-.004,-.058),(0,1,.05),(-.62,.10,-.78)),e=(1,.12,-.10),curl=.22,thumb=.10)
arm('dumbbell-side-bend kettlebell-side-bend','R',lambda p,s:settle({**{k:v for k,v in p.items() if k[:3]!='arm'},'armR':dict(_bh)})['armR'])
def hangside(p,s):
    """the weight hangs straight down beside the leg while the body bends"""
    q={k:v for k,v in p.items() if k!='armL'}; q['armL']=dict(fk=(6,4,0),el=4); _,RR,XX=look(q); S_=XX[IX['shL']]; return dict(g=(max(.285,S_[0]+.055),S_[1]-.607,S_[2]+.02),lat=(0,0,-1),e=(.5,-.2,-1),we=0,curl=.95)
arm('dumbbell-side-bend kettlebell-side-bend','L',hangside); reach('dumbbell-side-bend kettlebell-side-bend',5,'L',mode='flat')
# palms toward each other or turning, while the hands point up
lat('banded-squat',(-.8,0,.6)); lat('band-calf-raise',(-.8,0,.6))
grip('incline-dumbbell-hammer-press neutral-grip-floor-press dumbbell-close-grip-press',90); lat('neutral-grip-pull-up commando-pull-up close-grip-lat-pulldown',(0,0,1)); 
grip('kettlebell-two-arm-military-press kettlebell-seated-military-press',75,8); grip('kettlebell-one-arm-military-press kettlebell-push-press',75,8,'L'); grip('single-arm-dumbbell-shoulder-press',55,8,'L')
grip('arnold-press',fn=lambda s:178*(1-ease_(min(1,s*1.3)))+4,a=0); grip('kettlebell-arnold-press',0,who='L',fn=lambda s:170*(1-ease_(min(1,s*1.3)))+6)
lat('landmine-press',(-.05,-.62,.78),who='L'); lat('landmine-romanian-deadlift',(0,.42,-.90))
lat('tate-press',(-.6,.8,0),fd=None); post('tate-press',lambda p,s:{**p,**{'arm'+k:dict({a:b for a,b in p['arm'+k].items() if a!='fd'},lat=np.array([sg(k)*cos(rad(118*(1-s))),sin(rad(118*(1-s))),0]),fd=np.array([-sg(k)*sin(rad(118*(1-s))),cos(rad(118*(1-s))),0])) for k in 'LR'}})
lat('towel-pull-up',(0,-.72,.70),fd=(0,.70,.72))
def ringturn(a,b): return dict(v=(cos(rad(a)),0,sin(rad(a))),w=None)
def ringlat(slug,a,b):
    def g(p,s):
        t=rad(a+(b-a)*ease_(s)); 
        for sd in 'LR': p['arm'+sd]=dict(p['arm'+sd],lat=np.array([sg(sd)*cos(t),0,sin(t)]))
        return p
    post(slug,g)
ringlat('ring-pull-up',4,82); ringlat('ring-chin-up',82,172)
grip('ring-muscle-up',90); grip('towel-hamstring-curl',90); grip('tricep-kickback',90,who='L')
lat('dumbbell-seated-one-leg-calf-raise',(0,0,-1),who='L') if 0 else None
# ---- the free hand on the thigh, palm down
def thigh(off,e,fd=(-.1,-1,.1)): return lambda p,s:settle({**{k:v for k,v in p.items() if k[:3]!='arm'},'armR':dict(wb=('tkR',off,(1,0,0),fd),e=e,eb=0,curl=.25)})['armR']
arm('concentration-curl','R',thigh((.02,-.30,.10),(.7,.1,-.5))); arm('single-arm-cable-row','R',thigh((.02,-.24,.10),(.6,-.1,-.6))); arm('meadows-row','R',thigh((.06,-.20,.115),(.6,-.1,-.6)))
# ---- front squat: arms crossed over the bar, elbows high
def crossed(p,s):
    b=np.array(p['bar'],float); q={k:v for k,v in p.items() if k[:3]!='arm'}
    for sd in 'LR': sx=sg(sd); q['arm'+sd]=dict(g=b+np.array([-sx*.115,.040 if sd=='L' else .036,.012]),lat=np.array([-sx*.28,0,1.]),fd=np.array([-sx*1.,-.10,-.28]),e=np.array([sx*.30,.10 if sd=='L' else -.02,1.]),curl=.45,thumb=.2,cl=(4,10))
    return q
post('front-squat barbell-bench-front-squat',crossed)
# ---- push-ups and planks
def floorhands(slugs,x,dz=0.,yaw=6,e=(.62,.25,-.8),who='LR'):
    def g(p,s):
        for sd in who: a=dict(p['arm'+sd]); z=a['g'][2]+dz; h=a['g'][1]-.034; b=palm(abs(a['g'][0]) if x is None else x,z,yaw,h,e=e); p['arm'+sd]={**(b if sd=='L' else mirror(b)),**({'cl':a['cl']} if 'cl' in a else {})}
        return p
    post(slugs,g)
floorhands('diamond-push-up',.062,.0,-26,(1,.0,-.18)); floorhands('one-arm-push-up',None,.0,20,(1,.1,-.45),'L')
def tapfix(p,s):
    for sd in 'LR':
        a=dict(p['arm'+sd]); sx=sg(sd); y=a['g'][1]; v=min(1,max(0,(y-.034)/.34)); a['e']=np.array([sx*(.5+.5*v),.1-.75*v,-1+.75*v]); p['arm'+sd]=a
    return p
post('plank-shoulder-tap push-up-shoulder-tap',tapfix)
for sl,dx in(('archer-push-up',.05),('typewriter-push-up',.05),('archer-pull-up',.024)): post(sl,(lambda dx:lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],g=np.array(p['arm'+k]['g'],float)-np.array([sg(k)*dx,0,0])) for k in 'LR'}})(dx))
# ---- handstands: fingers point away from the belly, elbows bend back over them
def hsf(p,s):
    for sd in 'LR': sx=sg(sd); a=dict(p['arm'+sd]); g=np.array(a['g'],float); a.update(g=np.array([sx*.235,g[1],.055]),lat=np.array([sx*1.,0,-.12]),fd=np.array([sx*.12,0,1.]),e=np.array([sx*.75,.1,-.70])); p['arm'+sd]=a
    return p
post('freestanding-handstand handstand-push-up wall-handstand-hold wall-handstand-push-up',hsf)
# ---- triceps on the bench: elbows point to the ceiling and the feet
pole('skull-crusher decline-close-grip-skull-press dumbbell-skull-crusher dumbbell-lying-triceps-extension single-dumbbell-skullcrusher cable-lying-triceps-extension dumbbell-decline-triceps-extension barbell-behind-head-triceps-extension',(.16,1,.25),(.16,.25,1))
pole('barbell-incline-triceps-extension cable-incline-triceps-extension',(.16,1,.5),(.16,.1,1))
# ---- rows with the handle standing up
VBU=many(tube([(-.055,.055,0),(-.055,-.055,0),(0,0,.12),(-.055,.055,0)],.0036,G.STEEL,7),tube([(.055,.055,0),(.055,-.055,0),(0,0,.12),(.055,.055,0)],.0036,G.STEEL,7)); e_=BOOK['seated-row']; e_.gear[1]=(onbar,VBU.done()); lat('seated-row',(0,-1,.12)); 
grip('single-arm-cable-row',88,70,'L')
# ---- curls
grip('zottman-curl',0,fn=lambda u:180*(1-(ease_(min(1,max(0,(u-.40)/.20)))-ease_(min(1,max(0,(u-.88)/.12))))) if u>.05 else 180)
grip('concentration-curl',150,172,'L'); pole('concentration-curl',(.55,-.5,-.55),(.25,-.9,.1),'L')
pole('spider-curl barbell-concentration-curl',(.25,-.5,-1),(.2,-1,-.3)); pole('ez-bar-curl barbell-close-grip-curl wide-grip-barbell-curl barbell-curl cable-curl',(.25,-.6,-1),(.22,-1,-.45)); pole('reverse-grip-triceps-pushdown',(.25,-1,-.4),(.3,-.5,-1))
pole('face-pull banded-face-pull',(.35,-1,.0),(1,.20,-.35)); pole('ring-face-pull',(.35,-1,.0),(1,.1,-.4))
# ---- lying, side and all fours
def flagarm(p,s):
    for sd in 'LR':
        a=dict(p['arm'+sd]); top=a['g'][1]>1.2; a['lat']=np.array([0,1.,0]) if top else np.array([0,-1.,0]); a['e']=np.array([-.1,.3 if top else -.3,-1.]); p['arm'+sd]=a
    return p
post('human-flag-hold tuck-human-flag',flagarm)
def under(p,s):
    """the lower arm lies straight under the head"""
    q={k:v for k,v in p.items() if k!='armL'}; q['armL']=dict(fk=(160,0,0),el=6); _,RR,XX=look(q); S_=XX[IX['shL']]; return dict(g=(S_[0]+.60,.070,S_[2]+.02),lat=(0,.10,1),fd=(1,0,0),e=(.1,.5,1),curl=.12)
arm('side-lying-leg-raise side-lying-hip-abduction clamshell banded-clamshell side-lying-inner-thigh-raise','L',under)
floorhands('crab-walk',.25,.0,12,(.5,.2,-1)); floorhands('reverse-plank',.22,.0,6,(.4,.1,-1)); floorhands('tabletop-bridge',.23,.0,6,(.4,.1,-1))
grip('battle-ropes',90); 
def cpgrip(u):
    k=[(0,8),(.18,14),(.32,80),(.45,80),(.60,8),(.68,8),(.80,80),(.90,14),(1.,8)]
    for (a,x),(b,y) in zip(k,k[1:]):
        if u<=b: return x+(y-x)*ease_((u-a)/(b-a))
    return 8
grip('kettlebell-clean-and-press',0,who='L',fn=cpgrip); grip('kettlebell-high-pull',6,who='L')
lat('deep-squat-hold',(0,-.10,1),fd=(-.05,1,-.10)); lat('overhead-triceps-stretch',(0,-.1,1),fd=(1,-.10,0),who='R') if 0 else post('overhead-triceps-stretch',lambda p,s:{**p,'armR':dict(p['armR'],lat=np.array([0,-.15,1.]),fd=np.array([1,-.10,0]))})
def f4(p,s):
    _,RR,XX=look({k:v for k,v in p.items() if k[:3]!='arm'}); H_,K_=XX[IX['thR']],XX[IX['caR']]; d=nrm(K_-H_); back=nrm(np.cross((1,0,0),d)); back=back if back[2]>0 or back[1]<0 else -back; T_=H_+(K_-H_)*.42+back*.085; q={k:v for k,v in p.items() if k[:3]!='arm'}
    for sd in 'LR': sx=sg(sd); q['arm'+sd]=dict(g=(T_[0]+sx*.045,T_[1],T_[2]),lat=tuple(-d),fd=(-sx*1.,0,.1),e=(sx*.9,-.5,-.2),curl=.35)
    return q
post('figure-four-stretch',f4)
# ================================================================ straight arms
PR='bench-press barbell-wide-bench-press close-grip-bench-press reverse-grip-bench-press smith-machine-bench-press smith-close-grip-bench-press incline-bench-press smith-incline-bench-press decline-bench-press barbell-decline-wide-grip-press decline-dumbbell-press dumbbell-bench-press incline-dumbbell-press incline-dumbbell-hammer-press neutral-grip-floor-press jm-press overhead-press barbell-seated-overhead-press standing-dumbbell-press seated-dumbbell-press push-press arnold-press kettlebell-two-arm-military-press kettlebell-seated-military-press dumbbell-close-grip-press barbell-wide-military-press smith-shoulder-press machine-chest-press incline-chest-press-machine decline-chest-press-machine tate-press'
reach(PR,13); reach('machine-shoulder-press',16); reach('single-arm-dumbbell-bench-press single-arm-dumbbell-shoulder-press kettlebell-one-arm-military-press kettlebell-arnold-press kettlebell-push-press landmine-press barbell-one-arm-snatch kettlebell-snatch kettlebell-clean-and-press',11,'L')
reach('skull-crusher decline-close-grip-skull-press dumbbell-skull-crusher dumbbell-lying-triceps-extension barbell-incline-triceps-extension single-dumbbell-skullcrusher tricep-pushdown reverse-grip-triceps-pushdown v-bar-pushdown rope-tricep-pushdown overhead-tricep-extension dumbbell-overhead-tricep-extension barbell-seated-overhead-triceps-extension barbell-behind-head-triceps-extension cable-incline-triceps-extension cable-lying-triceps-extension kettlebell-overhead-triceps-extension dumbbell-decline-triceps-extension machine-triceps-extension',9,p=2.)
reach('single-arm-cable-pushdown single-arm-dumbbell-tricep-extension tricep-kickback cable-kneeling-concentration-extension',9,'L',p=2.)
reach('dumbbell-fly incline-dumbbell-fly dumbbell-decline-fly flat-bench-cable-fly incline-cable-fly cable-fly band-chest-fly dumbbell-around-pullover cable-rear-delt-fly',26,mode='flat'); reach('lying-rear-lateral-raise reverse-pec-deck cable-lateral-raise',20,mode='flat'); reach('cable-bent-over-rear-delt-raise',20,'L',mode='flat'); reach('band-reverse-fly',14,mode='flat')
reach('dumbbell-pullover barbell-decline-wide-grip-pullover',22,mode='flat'); reach('barbell-front-raise-and-pullover straight-arm-pulldown plate-front-raise',14,mode='flat')
reach('machine-row barbell-row dumbbell-bent-over-row barbell-rear-delt-row smith-rear-delt-row chest-supported-row t-bar-row lat-pulldown wide-grip-lat-pulldown reverse-grip-lat-pulldown close-grip-lat-pulldown banded-lat-pulldown seated-row cable-rear-delt-row face-pull banded-face-pull rowing',7); reach('one-arm-dumbbell-row kettlebell-row meadows-row single-arm-cable-row',7,'L'); reach('pendlay-row',7,how='tilt'); reach('skierg',20)
reach('ez-bar-curl barbell-close-grip-curl wide-grip-barbell-curl reverse-curl incline-dumbbell-curl incline-hammer-curl barbell-concentration-curl spider-curl cable-curl cable-lying-curl cable-lying-close-grip-curl cable-preacher-curl barbell-curl preacher-curl dumbbell-preacher-curl dumbbell-hammer-preacher-curl',13); reach('drag-curl machine-biceps-curl',16); reach('dumbbell-one-arm-preacher-curl concentration-curl',13,'L')
reach('pallof-press cable-pallof-hold banded-pallof-press half-kneeling-pallof-press kettlebell-swing upright-row dumbbell-upright-row smith-upright-row band-upright-row cable-upright-row assisted-squat',8); reach('prone-t-raise prone-y-raise ab-wheel barbell-rollout ring-ab-rollout band-pull-apart banded-overhead-pull-apart banded-dead-bug dumbbell-incline-y-raise arm-circles seal-jack',7,mode='flat'); reach('reverse-snow-angel',12,mode='flat');
reach('overhead-squat barbell-hack-squat dumbbell-sumo-squat dumbbell-sumo-deadlift deadlift rack-pull sumo-deadlift romanian-deadlift dumbbell-romanian-deadlift kettlebell-romanian-deadlift landmine-romanian-deadlift smith-machine-romanian-deadlift trap-bar-deadlift single-leg-romanian-deadlift cable-pull-through shrug smith-shrug cable-shrug kettlebell-sumo-deadlift',4,mode='flat'); reach('kettlebell-single-leg-deadlift',4,'R',mode='flat'); reach('advanced-shrimp-squat assisted-pistol-squat knee-to-chest-stretch figure-four-stretch toe-touch',5,mode='cap',each=True); reach('kettlebell-turkish-get-up',5,'R',how='body',mode='cap'); reach('kettlebell-turkish-get-up',6,'L',mode='flat'); reach('hamstring-stretch dumbbell-glute-bridge dumbbell-hip-thrust banded-seated-hip-abduction',5,mode='cap'); reach('shrimp-squat weighted-shrimp-squat standing-quad-stretch wrist-flexor-stretch side-plank-rotation',5,'R',mode='cap'); reach('kettlebell-windmill cross-body-shoulder-stretch',5,'L',mode='cap'); reach('kettlebell-lunge-pass-through',5,mode='cap',each=True)
reach('cable-woodchop banded-woodchop landmine-rotation',9,how='pair',mode='cap'); reach('shadow-boxing',11,each=True,p=2.); reach('plank-arm-reach swim-bench',9,each=True); reach('childs-pose',12,axis=(0,0,1)); reach('cross-body-shoulder-stretch',10,'L',mode='flat')
# the body moves, the hands stay
reach('pull-up negative-pull-up chin-up neutral-grip-pull-up weighted-pull-up weighted-chin-up high-pull-up l-sit-pull-up assisted-pull-up assisted-chin-up ring-pull-up ring-chin-up towel-pull-up commando-pull-up bar-muscle-up band-muscle-up ring-muscle-up',5,how='body'); reach('archer-pull-up',5,how='body',mode='cap',agg='max'); reach('dead-hang active-hang scapular-pull-up arch-hang hanging-knee-raise hanging-leg-raise',4,how='body',mode='flat')
reach('chest-dip negative-dip weighted-dip assisted-dip ring-dip handstand-push-up wall-handstand-push-up floor-dip bench-dip weighted-bench-dip chair-dip',6,how='body'); reach('scapula-dips parallel-bar-support-hold ring-support-hold ring-l-sit l-sit-hold freestanding-handstand wall-handstand-hold tuck-planche adv-tuck-planche straddle-planche full-planche reverse-plank downward-dog',4,how='body',mode='flat'); reach('human-flag-hold tuck-human-flag',5,how='body',mode='flat',axis=(1,0,0)); reach('ring-chest-fly',22,how='toes',mode='flat')
reach('inverted-row weighted-inverted-row wide-inverted-row incline-row ring-row ring-face-pull ring-bicep-curl doorway-row towel-row',6,how='toes'); reach('ring-tricep-extension ring-push-up',7,how='body')
reach('push-up negative-push-up wide-push-up diamond-push-up decline-push-up incline-push-up weighted-push-up pseudo-planche-push-up single-leg-push-up',6,how='toes'); reach('one-arm-push-up',6,'L',how='toes'); reach('knee-push-up',6,how='knee'); reach('spiderman-push-up staggered-push-up push-up-shoulder-tap t-push-up plank-to-push-up',5,how='toes',agg='max'); reach('explosive-push-up archer-push-up typewriter-push-up',5,how='toes',mode='cap',agg='max'); reach('plank-shoulder-tap plank-jack high-plank mountain-climber cross-body-mountain-climber planche-lean scapular-push-up',5,how='toes',mode='flat',agg='max')
reach('burpee half-burpee squat-thrust inchworm bear-crawl crab-walk hip-switch tabletop-bridge cat-cow-stretch',5,how='body',mode='cap',agg='max')
for sl in 'bird-dog donkey-kick fire-hydrant banded-donkey-kick banded-fire-hydrant'.split():
    e_=BOOK[sl]; q_=quadp(); BOOK['_q']=Ex('_q',lambda s:quadp()); reach('_q',4,how='tilt',mode='flat'); a_=BOOK['_q'].f(0); dt_=a_['rp'][0]-quadp()['rp'][0]; del BOOK['_q']; e_.f=(lambda f,d:lambda s:(lambda p:{**p,**{k:dict(p[k],fk=(p[k]['fk'][0]+d,*p[k]['fk'][1:])) for k in('leg','legL','legR') if 'fk' in p.get(k,{})},'rp':(p['rp'][0]+d,*p['rp'][1:])})(f(s)))(e_.f,dt_)
reach('bear-plank',5,how='tilt',mode='flat')
feetin('pike-push-up feet-elevated-pike-push-up ring-tricep-extension ring-push-up downward-dog')
# ---- the band runs in front of the legs, the plate rests on the back
BOOK['band-upright-row'].links=[(.0075,96,lambda c:[(.150,.030,.200),c.grip('L')+np.array([0,-.02,.012])]),(.0075,96,lambda c:[(-.150,.030,.200),c.grip('R')+np.array([0,-.02,.012])])]
PLB=lambda c:(c.rot('sp4')@Ry(90),c.bone('sp4',(0,.0,-.106)))
for sl in('weighted-push-up','weighted-plank'): BOOK[sl].gear[0]=(PLB,BOOK[sl].gear[0][1])
HAZ,HHZ=-.80,.46
def hindu2(u):
    """hips high, dive down between the hands, chest up on long arms, and back"""
    ah=palm(.235,HHZ,8,e=(.6,.15,-.8)); foot_=lambda h:dict(x=.09,z=HAZ,yaw=2,heel=h,k=(.05,-1,.3)); LL=.9035; ank=lambda h:rig.foot('L',.09,HAZ,2,h,0,0)[0]
    def pose(y,t0,sp,hd,h): A=ank(h); hy=y+.018; return up(dict(pel=(0,y,A[2]+np.sqrt(max(.01,LL**2-(hy-A[1])**2))),rp=(t0,0,0),sp=(sp,0,0),hd=(hd,0,0),leg=foot_(h)),arm=ah)
    A=ank(38); S_=np.array([0,.615,HHZ-.10]); d=S_-A*[0,1,1]; L_=np.linalg.norm(d); a=(LL**2-.475**2+L_*L_)/(2*L_); h=np.sqrt(max(0,LL**2-a*a)); e=d/L_; n=np.array([0,e[2],-e[1]]); H_=A*[0,1,1]+e*a+n*h; t=S_-H_; A_=up(dict(pel=tuple(H_),rp=(deg(atan2(t[2],t[1])),0,0),sp=(0,0,0),hd=(-4,0,0),leg=foot_(38)),arm=ah); D=pose(.36,100,-4,-16,64); C=pose(.215,50,-34,-10,80); return flow((0,A_),(.30,D),(.56,C),(.70,C))(u)
BOOK['hindu-push-up'].f=hindu2; legcap('hindu-push-up',5,how='leg'); reach('hindu-push-up',5,how='hand',mode='cap',each=True)
# ---- one dumbbell on the side away from the front leg
_f=BOOK['dumbbell-forward-lunge'].solve(1.); _front='L' if _f.XX[IX['ftL']][2]>_f.XX[IX['ftR']][2] else 'R'; _o='R' if _front=='L' else 'L'
var('dumbbell-contralateral-lunge','dumbbell-forward-lunge',(lambda f:lambda s:(lambda p:{**p,'arm'+_front:dict(fk=(16,30,0),el=14,curl=.3)})(settle(f(s))))(BOOK['dumbbell-forward-lunge'].f),[DBL[0 if _o=='L' else 1]],drop='all')
# ---- calf raises on the floor, hands lightly on the wall
def fcr(s,one=False):
    h=36*s; A=rig.foot('L',.10,0,5,h,0,0)[0]; p=dict(pel=(.05 if one else 0,A[1]+.9035,A[2]-.012),rp=(3,0,0),sp=(0,0,0),hd=(-2,0,0)); l=dict(x=.075 if one else .10,z=0,yaw=5,heel=h,k=(.05,.2,1)); 
    if one: p['legL']=l; p['legR']=dict(fk=(16,3,0),kn=78,an=-20)
    else: p['leg']=l
    return up(p,arm=dict(g=(.19,1.28+.105*s,.508),lat=(1,0,0),fd=(0,1,.0),e=(.6,-1,-.25),curl=.06,thumb=.05))
WCR=(fixed(),G.wall(.542,.86,1.75)); ex('bodyweight-calf-raise',fcr,WCR,cam=(-62,7)); ex('bodyweight-single-leg-calf-raise',lambda s:fcr(s,True),WCR,cam=(-62,7))
BOOK['dumbbell-contralateral-lunge'].cam=(46,8)
