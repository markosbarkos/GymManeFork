"""the shape of the movements themselves: nothing out of reach, no joint past what a body can do, loads and feet where they belong"""
from moves_hold import *
# ================================================================ Meadows row: the bar lies across, its end in the near hand, the elbow goes out
_MP=np.array([2.075,.03,.150]); _MR=1.955
def meadow2(p,s):
    y=.352+.540*s; x=_MP[0]-np.sqrt(_MR**2-(y-_MP[1])**2); return {**p,'armL':dict(g=(x,y,_MP[2]),lat=tuple(nrm(_MP-np.array([x,y,_MP[2]]))),e=(1.,.55,-.35),curl=.95,cl=(0,6-12*s))}
post('meadows-row',meadow2); gset('meadows-row',0,lambda c:(minrot((0,0,1),nrm(c.grip('L')-_MP)),_MP),G.lever(2.05,.18)); put('meadows-row',L=bar(9.3,2.4,8.,we=0)); cam('meadows-row',-24,12)
# ================================================================ nothing out of reach
reach('bench-dip weighted-bench-dip chair-dip',6,how='body',mode='cap'); reach('full-planche straddle-planche adv-tuck-planche tuck-planche',3,how='body',mode='cap'); reach('burpee half-burpee squat-thrust sprawl explosive-push-up seated-knee-tuck',4,how='body',mode='cap',agg='max'); reach('chin-up weighted-chin-up assisted-chin-up ring-tricep-extension',3,how='body',mode='cap'); reach('kettlebell-turkish-get-up',5,'R',how='body',mode='cap')
legcap('cable-pull-through squat-side-leg-lift',6,how='y'); reach('cable-pull-through',4,mode='flat')
post('lying-rear-lateral-raise',lambda p,s:{**p,**{'leg'+k:dict(p['leg'+k],z=p['leg'+k]['z']+.075) for k in 'LR'}})
def nearsled(sl,d):
    v=np.array([0,-d*.7071,-d*.7071]); post(sl,lambda p,s:{**p,**{'leg'+k:dict(p['leg'+k],f=(tuple(np.asarray(p['leg'+k]['f'][0],float)+v),*p['leg'+k]['f'][1:])) for k in 'LR'}}); h=BOOK[sl].gear[1][0]; gset(sl,1,lambda c,h=h:(h(c)[0],np.asarray(h(c)[1],float)+v))
nearsled('leg-press-calf-raise',.066); nearsled('leg-press',.016)
post('star-jump',lambda p,s:{**p,**{'leg'+k:dict(p['leg'+k],x=.13+(p['leg'+k]['x']-.13)*.58) if 'x' in p.get('leg'+k,{}) else p.get('leg'+k,{}) for k in 'LR'}})

reach('incline-row',6,how='toes'); reach('kettlebell-turkish-get-up',6,'L',mode='flat')

# the hands were turned about their palms: the straight arms, the feet and the balance once more
reach('full-planche straddle-planche adv-tuck-planche tuck-planche handstand-push-up wall-handstand-push-up',4,how='body',mode='flat') if 0 else None
reach('handstand-push-up wall-handstand-push-up floor-dip',6,how='body'); reach('freestanding-handstand wall-handstand-hold tuck-planche adv-tuck-planche straddle-planche full-planche reverse-plank',4,how='body',mode='flat')
reach('push-up negative-push-up wide-push-up diamond-push-up decline-push-up incline-push-up weighted-push-up pseudo-planche-push-up single-leg-push-up',6,how='toes'); reach('knee-push-up',6,how='knee'); reach('spiderman-push-up',5,how='toes',agg='max'); reach('archer-push-up typewriter-push-up',5,how='toes',mode='cap',agg='max'); reach('plank-jack high-plank planche-lean scapular-push-up',5,how='toes',mode='flat',agg='max'); reach('crab-walk tabletop-bridge',5,how='body',mode='cap',agg='max')
from moves_hand import feetin; from moves_true import poise
feetin('push-up negative-push-up wide-push-up diamond-push-up decline-push-up incline-push-up weighted-push-up scapular-push-up pseudo-planche-push-up planche-lean high-plank',5); poise('full-planche straddle-planche adv-tuck-planche tuck-planche',to=.0)
# ================================================================ deep hips: past what the hip joint gives, the pelvis rolls under and the lower back rounds, as in real life
def _split(M): return float(np.degrees(np.arctan2(-M[1,2],M[1,1]))),-float(np.degrees(np.arcsin(np.clip(M[1,0],-1,1)))),float(np.degrees(np.arctan2(-M[2,0],M[0,0])))
_HA=np.array([-180,-150,-120,-90,-60,-30,0,30,45,60,75,90,120,150,180.]); _HG=np.array([26,24,24,26,50,100,126,126,122,110,88,62,42,30,26.])      # how far a thigh lifts, by the way it goes: 0 forward, 90 to the side, 180 back
def hipflex(RR,XX):
    Rp=RR[IX['pelvis']]; o=[]
    for sd,sx in(('L',1),('R',-1)): d=Rp.T@nrm(XX[IX['ca'+sd]]-XX[IX['th'+sd]]); up_=float(np.degrees(np.arccos(np.clip(-d[1],-1,1)))); az=float(np.degrees(np.arctan2(d[0]*sx,d[2]))); o.append(up_+126.-float(np.interp(az,_HA,_HG)))      # how much of what this direction allows is used up, 126 = all
    return o
def tuck(slugs,lim=120.,w=8.,hands=True,most=45.):
    """keeps the hips, the chest and the legs where they are"""
    def f(p,s):
        _,RR,XX=look(p); x=max(hipflex(RR,XX))-lim; e=float(smin((x+np.sqrt(x*x+w*w))/2,most,5.))
        if e<.05: return p
        Rp,Rc=RR[IX['pelvis']],RR[IX['sp5']]; C=(XX[IX['thL']]+XX[IX['thR']])/2; Jm=(rig.leg['L']['H']+rig.leg['R']['H'])/2-rig.J[IX['pelvis']]; Rn=Rp@rx(-e); q=dict(p); q['Rp']=Rn; q['pel']=tuple(C-Rn@Jm); q['sp']=_split(Rn.T@Rc)
        for k in 'LR':      # a free leg keeps its direction in the room
            l=p.get('leg'+k,p.get('leg',{}))
            if 'fk' in l: q['leg'+k]=dict(l,fk=(l['fk'][0]-e,l['fk'][1],l['fk'][2]))
        if hands:
            _,R2,X2=look(q); d=X2[IX['sp5']]-XX[IX['sp5']]
            for k in 'LR':
                if 'g' in q.get('arm'+k,{}): q['arm'+k]=dict(q['arm'+k],g=np.asarray(q['arm'+k]['g'],float)+d)
            for k in('bar','kc','pc'):
                if k in q: q[k]=tuple(np.asarray(q[k],float)+d)
        return q
    post(slugs,f)
post('worlds-greatest-stretch',lambda p,s:{**p,'legL':dict(p['legL'],z=p['legL']['z']+.10)})
tuck('burpee half-burpee squat-thrust sprawl worlds-greatest-stretch',hands=False,lim=127,most=52); tuck('bear-crawl rowing outdoor-cycling cycling seated-row single-arm-cable-row weighted-bench-dip bench-dip chair-dip banded-row tabletop-bridge inchworm cross-body-mountain-climber mountain-climber hip-switch cable-internal-rotation',hands=False,lim=121,most=52)
post('barbell-full-squat',lambda p,s:{**p,'pel':(p['pel'][0],p['pel'][1]+.030*s,p['pel'][2])}); tuck('deep-squat deep-squat-hold cossack-squat bodyweight-cossack-squat pistol-squat eccentric-pistol-squat barbell-full-squat sit-up cross-body-crunch squat-to-overhead-reach tuck-jump shrimp-squat beginner-shrimp-squat advanced-shrimp-squat weighted-shrimp-squat narrow-stance-squat broad-jump squat-pulse banded-squat skater-squat barbell-one-leg-squat single-leg-box-squat assisted-pistol-squat landmine-squat bodyweight-squat barbell-bench-squat overhead-squat',hands=True,lim=121); tuck('deadlift barbell-one-arm-snatch kettlebell-snatch kettlebell-high-pull kettlebell-clean-and-press trap-bar-deadlift',hands=True,lim=127)
tuck('seated-forward-fold-stretch hamstring-stretch knee-to-chest-stretch figure-four-stretch towel-biceps-curl kettlebell-turkish-get-up',hands=False,lim=121)
# ================================================================ legs inside their joints
from moves_smooth import renew
_L1=rig.leg['L']['l1']; _HX=rig.leg['L']['H'][0]
def child2(s):
    """from all fours the seat goes back onto the heels, the back rounds over the thighs"""
    a=rad(2+58*s); xk=.115+.110*s; c=np.sqrt(1-((xk-_HX)/_L1)**2); yk=.066; H=np.array([0,yk+_L1*c*cos(a),-.275-_L1*c*sin(a)]); rp=84-6*s; p=dict(pel=tuple(H+np.array([0,.012,.012])),rp=(rp,0,0),sp=(26*s,0,0),hd=(-6+4*s,0,0)); R=Rx(162)
    for sd,sx in(('L',1),('R',-1)):
        A=np.array([sx*(.09+.03*s),.085+.014*s,-.735]); h=np.array([sx*_HX,H[1],H[2]]); k=np.array([sx*xk,yk,-.275]); p['leg'+sd]=dict(f=(tuple(A),R,R),k=tuple(k-(A+h)/2))
    return up(p,arm=palm(.20,.36,4,e=(.5,.3,-.7)))
renew('childs-pose',child2); reach('childs-pose',12,axis=(0,0,1)); soles('childs-pose',lo=-56); put('childs-pose',F_(.45,44.)); tuck('childs-pose',hands=False,lim=121,most=52)
_SHOE={sd:np.where((WW[:,[IX[n] for n in rig.n if n[-1]==sd and n[:2] in('ft','tb','to')]].sum(1)>.6))[0] for sd in 'LR'}
def lowshoe(RR,XX,sd): i=_SHOE[sd]; W=WW[i]; return float((np.einsum('vb,bj,vj->v',W,RR[:,1],V[i])+W@(XX[:,1]-np.einsum('bj,bj->b',RR[:,1],rig.rest))).min())
def ankin(RR,XX,sd):
    g=rig.leg[sd]; t0=g['toe']; lt=np.array([t0[2],0,-t0[0]]); sh=nrm(XX[IX['ft'+sd]]-XX[IX['ca'+sd]]); return float(np.degrees(np.arcsin(np.clip(sh@(RR[IX['ft'+sd]]@lt),-1,1))-np.arcsin(np.clip(g['Fs'][:,0]@lt,-1,1))))*(1 if sd=='L' else -1)
def rollfeet(slugs,who='LR',lo=-26.,hi=30.,w=5.):
    """a foot rolls on its edge when the shin leans further than the ankle gives"""
    ov=lambda x:(x+np.sqrt(x*x+w*w))/2 if x>-30 else 0.
    def f(p,s):
        p=dict(p); _,RR,XX=look(p); lows={sd:max(0.,lowshoe(RR,XX,sd)) for sd in who}
        for it in range(3):
            for sd in who:
                v=ankin(RR,XX,sd); ex=ov(v-hi)-ov(lo-v) if it==0 else (v-hi if v>hi+.5 else v-lo if v<lo-.5 else 0.)
                if abs(ex)<.15: continue
                Rf,Rt,A=RR[IX['ft'+sd]],RR[IX['tb'+sd]] if 'tb'+sd in IX else RR[IX['ft'+sd]],XX[IX['ft'+sd]].copy(); ax=Rf@rig.leg[sd]['toe']; ax=nrm(np.array([ax[0],0,ax[2]])); Q=rot(ax,rad(ex)*(1 if sd=='L' else -1)); r2=RR.copy(); r2[IX['ft'+sd]]=Q@Rf
                if abs(ankin(r2,XX,sd)-v)>abs(ex)*.2 and (ankin(r2,XX,sd)-v)*ex>0: Q=Q.T
                l=p.get('leg'+sd,p.get('leg',{})); B=A+np.array([0,-.05,0])
                p['leg'+sd]={k:x for k,x in l.items() if k in('k','kn')}|dict(f=(tuple(B+Q@(A-B)),Q@Rf,Q@Rt))
            _,RR,XX=look(p)
            for sd in who:
                if 'f' in p.get('leg'+sd,{}): l=p['leg'+sd]; A,R_,T_=l['f']; p['leg'+sd]=dict(l,f=((A[0],A[1]+lows[sd]-lowshoe(RR,XX,sd),A[2]),R_,T_))
            _,RR,XX=look(p)
        return p
    post(slugs,f)
def hipsw2(u):
    """both knees fall to one side, then the other; the pelvis turns with them, the feet roll on their edges"""
    k=float(np.tanh(2.2*np.sin(2*np.pi*u))/np.tanh(2.2)); p=dict(pel=(0,.125,0),rp=(-14,0,30*k),sp=(20,0,-17*k),hd=(2,0,-6*k))
    for sd,sx in(('L',1),('R',-1)): p['leg'+sd]=dict(x=.31,z=.50,yaw=10+16*sx*k,k=(k*1.35+sx*.12,1-.72*abs(k),.30))
    return up(p,arm=palm(.27,-.30,170,e=(.5,.1,-1)))
renew('hip-switch',hipsw2); rollfeet('hip-switch')
def cossack2(sl,y=.462):
    f0=BOOK[sl].f
    def f(u):
        p=dict(f0(u)); c=float(np.cos(2*np.pi*u)); t=c*c; o=np.array([p['pel'][0],p['pel'][1],p['pel'][2]],float); n=np.array([.36*c,.80-(.80-y)*t,p['pel'][2]]); r,q=p['rp'],p['sp']; p['pel']=tuple(n); p['rp']=(r[0],-11*np.sign(c)*t,r[2]); p['sp']=(q[0],q[1]+9*np.sign(c)*t,q[2])
        for sd in 'LR':
            p['leg'+sd]=dict(p['leg'+sd],x=p['leg'+sd]['x']*.578/.62)
            if 'g' in p.get('arm'+sd,{}): p['arm'+sd]=dict(p['arm'+sd],g=np.asarray(p['arm'+sd]['g'],float)+n-o)
        return p
    BOOK[sl].f=f; BOOK[sl].H.clear() if hasattr(BOOK[sl],'H') and hasattr(BOOK[sl].H,'clear') else None
for _s in('bodyweight-cossack-squat','cossack-squat'): cossack2(_s); legcap(_s,5,how='y'); rollfeet(_s)
# knee to the elbow: the pelvis opens a little, the thigh comes forward and out under the side of the body
def _slerp(a,b,t): a,b=nrm(np.asarray(a,float)),nrm(np.asarray(b,float)); return powR(minrot(a,b),float(t))@a
def legto(p,sd,v,dth,dsh,toe,lift=.03,vs=None):
    """the leg leaves the floor and takes its thigh and its shin to these directions of the room"""
    if v<1e-6: return p
    _,RR,XX=look(p); g=rig.leg[sd]; H,K0,A0=XX[IX['th'+sd]],XX[IX['ca'+sd]],XX[IX['ft'+sd]]; vs=v if vs is None else vs; d=_slerp(K0-H,dth,v); s_=_slerp(A0-K0,dsh,vs); K=H+g['l1']*d; A=K+g['l2']*s_+np.array([0,lift*np.sin(np.pi*v),0])
    s1=nrm(np.asarray(dsh,float)); t1=nrm(np.asarray(toe,float)); u1=nrm(-s1-(-s1@t1)*t1); t0=g['toe']; F0=np.stack([t0,(0,1,0),np.cross(t0,(0,1,0))],1); F1=np.stack([t1,u1,np.cross(t1,u1)],1); Rn=F1@F0.T; Rf,Rt=RR[IX['ft'+sd]],RR[IX['to'+sd]]
    return {**p,'leg'+sd:dict(f=(tuple(A),powR(Rn@Rf.T,float(vs))@Rf,powR(Rn@Rt.T,float(vs))@Rt),k=tuple(K-(H+A)/2))}
def openhip(p,sx,a):
    r=p['rp']; R=ry(r[2])@rx(r[0])@rz(-r[1]); q=p.get('sp',(0,0,0)); C=np.asarray(p['pel'],float); return {**p,'Rp':R@ry(sx*a),'sp':(q[0],q[1],q[2]-sx*a)}
def knee_out(p,sd,v,l):
    sx=1 if sd=='L' else -1; p={**p,'leg'+sd:dict(l,k=(sx*.05,-1,.1))}
    if v<1e-6: return p
    p=openhip(p,sx,15*v); return legto(p,sd,v,(sx*.74,-.44,.50),(-sx*.10,.02,-1.),(sx*.10,-.75,-.62),vs=min(1.,v*1.25)*(2-min(1.,v*1.25)))
def spider2(u):
    from moves_new import fplank
    k=np.sin(2*np.pi*u); p=dict(fplank(0)); l=p.pop('leg'); a,b=ease_(max(0,k)),ease_(max(0,-k)); p['legL']=dict(l,k=(.05,-1,.1)); p['legR']=dict(l,k=(-.05,-1,.1)); return knee_out(p,'L',a,l) if a>b else knee_out(p,'R',b,l)
def spu2(u):
    from moves_new import spu
    q=dict(spu(u)); w=(1-np.cos(4*np.pi*u))/2; sd,o=('L','R') if u<.5 else ('R','L'); return knee_out(q,sd,w,q['leg'+o])
renew('spiderman-plank',spider2); renew('spiderman-push-up',spu2); put('spiderman-push-up',F_(.50,52.))
def skater2(p,s):
    """lands on one leg, the other crosses behind it, the far arm reaches down to the standing knee"""
    k=np.cos(2*np.pi*s); L_=(np.tanh(3*k)+1)/2; p=dict(p)
    for sd,w in(('L',ease_(L_)),('R',ease_(1-L_))):
        p['arm'+sd]=dict(fk=sw(76-116*w,-20+44*w),el=20+16*w,curl=.4); l=p['leg'+sd]; p['leg'+sd]=dict(l,x=l['x']-.17*(1-w),k=(l['k'][0],.0,1.)) if 'x' in l else l
    r=p['rp']; p['rp']=(r[0]+6,r[1],r[2]); return p
post('skater-hop',skater2)
rollfeet('curtsy-lunge dumbbell-curtsy-lunge',who='R'); rollfeet('lateral-lunge dumbbell-lateral-lunge squat-side-leg-lift skater-hop butterfly-stretch',lo=-28,hi=30)
# ---- a little less at the far end
def _dragon(s):
    a=53*(1-s); p=dict(rp=(-90-a,0,0),sp=(0,0,0),hd=(9+a*.84,0,0),pel=(0,.1,0),leg=dict(fk=(0,1,0),kn=2,an=-38)); return lay(p,(G.BH+.158,-.36))
def _dragon2(s): q=_dragon(s); return {**q,**{k:v for k,v in _DF(s).items() if k[:3]=='arm'}}
_DF=BOOK['dragon-flag'].f; from moves_core import lay
renew('dragon-flag',lambda s:up(_dragon(s),arm=dict(g=(.150,G.BH+.06,-.60),lat=(0,1,.2),e=(.8,.7,.3),we=0,curl=.9))); post('dragon-flag',padgrip(-.660)); put('dragon-flag',PADG)
post('cobra-stretch',lambda p,s:{**p,'rp':(88-13*s,0,0),'sp':(-(28+22*s),0,0),'hd':(-12-4*s,0,0)}); reach('cobra-stretch',8,mode='cap')
def _less(sl,k,to='rp'): post(sl,lambda p,s:{**p,'sp':(p['sp'][0]*(1-k),*p['sp'][1:]),'rp':(p['rp'][0]+p['sp'][0]*k,*p['rp'][1:])})
_less('cable-crunch',.12)
post('barbell-hack-squat',lambda p,s:{**p,'pel':(p['pel'][0],p['pel'][1]+.055*s,p['pel'][2]-.02*s),**{k:dict(p[k],g=np.asarray(p[k]['g'],float)+[0,.045*s,-.018*s]) for k in('armL','armR') if 'g' in p.get(k,{})},'bar':(p['bar'][0],p['bar'][1]+.045*s,p['bar'][2]-.018*s),'rp':(p['rp'][0]+3*s,*p['rp'][1:])} if 'bar' in p else p); reach('barbell-hack-squat',4,mode='flat')
soles('hamstring-stretch',lo=-22,hi=30,who='L')
slide('hamstring-stretch','L','caR',(-.125,.480,.085),(-.172,.150,.075),(-.2,-1,0),(-.2,-1,.2),eA=(.6,-.7,-.3),eb=0,spins=range(-60,61,15)); slide('hamstring-stretch','R','caR',(.195,.480,.080),(.232,.150,.068),(-.2,-1,0),(-.2,-1,.2),eA=(.6,-.7,-.3),eb=0,spins=range(-60,61,15))
# ================================================================ where the hands end on the chest, and how straight the arms get at the other end
def aim(slugs,at,goal,who='LR',pw=1.):
    """goal (cm, seen from the shoulder in the frame of the chest): out, up, in front; None = as it is. at: 0 or 1, the end of the movement that is set right; the other end stays"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; rig.cur=sl; q=fin(f(at)); _,RR,XX=look(q); Rc=RR[IX['sp5']]; dl={}
        for sd in who:
            m=np.array([sg(sd),1,1]); v=(Rc.T@(XX[IX['hd'+sd]]-XX[IX['ua'+sd]]))*100*m; d=np.array([0. if g is None else g-x for g,x in zip(goal,v)]); dl[sd]=Rc@(d*m)/100
        def g(s,f=f,dl=dl):
            p=dict(fin(f(s))); w=(s if at==1 else 1-s)**pw
            if 'bar' in p and len(who)>1: p['bar']=tuple(np.asarray(p['bar'],float)+(dl['L']+dl['R'])/2*[0,1,1]*w)
            for sd in who:
                a=p.get('arm'+sd,{})
                if 'g' in a: p['arm'+sd]=dict(a,g=np.asarray(a['g'],float)+dl[sd]*w)
            return p
        e.f=g
def ahead(slugs,dz):
    """the whole body further from the feet end: the hands end lower on the chest. Then the arms are straight again at the start"""
    def f(p,s):
        p=dict(p); p['pel']=tuple(np.asarray(p['pel'],float)+[0,0,dz])
        for k in('leg','legL','legR'):
            if k in p and 'z' in p[k]: p[k]=dict(p[k],z=p[k]['z']+dz)
            elif k in p and 'f' in p[k]: l=p[k]; p[k]=dict(l,f=(tuple(np.asarray(l['f'][0],float)+[0,0,dz]),*l['f'][1:]))
        return p
    post(slugs,f)
from moves_hand import turnb,rch
def _dz(p,dz):
    p=dict(p); p['pel']=tuple(np.asarray(p['pel'],float)+[0,0,dz])
    for k in('leg','legL','legR'):
        if k in p and 'z' in p[k]: p[k]=dict(p[k],z=p[k]['z']+dz)
        elif k in p and 'f' in p[k]: l=p[k]; p[k]=dict(l,f=(tuple(np.asarray(l['f'][0],float)+[0,0,dz]),*l['f'][1:]))
    return p
def bodyline(slugs,up_,front,el=6,at=1,sd='L',pivot='ft',ez=lambda s:s,tell=False):
    """rows and push-ups with a straight body: at `at` the hand ends `up_` cm from the shoulder along the trunk and `front` cm in front of it, at the other end the arm is as straight as el. The body slides along the floor and turns about its toes"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; rig.cur=sl
        def pose(s,dz,th,f=f):
            p=_dz(fin(f(s)),dz); _,RR,XX=look(p); piv=(XX[IX[pivot+'L']]+XX[IX[pivot+'R']])/2*[0,1,1]; return turnb(p,XX,piv,th)
        def res(x):
            i,RR,XX=look(pose(at,*x)); v=RR[IX['sp5']].T@(XX[IX['hd'+sd]]-XX[IX['ua'+sd]])*100; return np.array([(0 if up_ is None else v[1]-up_),v[2]-front]),i
        x=np.zeros(2)
        for _ in range(9):
            r,_i=res(x); 
            if up_ is None: h=1e-3; J1=(res(x+[0,h])[0][1]-r[1])/h; x=x-np.array([0,np.clip(r[1]/J1,-.3,.3)]); continue
            J=np.stack([(res(x+d)[0]-r)/1e-3 for d in np.eye(2)*1e-3],1); x=x-np.clip(np.linalg.solve(J,r),-.3,.3)
        T_=rch(el); m=lambda th:look(pose(1-at,x[0],th))[0]['arm'+sd]; a,b=0.,.02; ra=m(a)
        for _ in range(12):
            rb=m(b)
            if abs(rb-T_)<2e-4 or abs(rb-ra)<1e-7: break
            a,b,ra=b,float(np.clip(b+(T_-rb)*(b-a)/(rb-ra),b-.3,b+.3)),rb
        if tell: print(sl,'slide',round(x[0],3),'turn',round(deg(x[1]),1),'other end',round(deg(b),1),'left',np.round(res(x)[0],2),round(m(b)-T_,4))
        e.f=lambda s,pose=pose,x=x,b=b:pose(s,x[0],b+(x[1]-b)*(ez(s) if at==1 else 1-ez(s)))
bodyline('ring-row',-19,6,tell=True); bodyline('inverted-row weighted-inverted-row',-17,6,tell=True); bodyline('wide-inverted-row',-12,8,tell=True); bodyline('incline-row',-15,6,tell=True)
bodyline('incline-push-up',-21,17,tell=True); bodyline('decline-push-up',-12,22,tell=True); bodyline('ring-push-up',-21,12,tell=True)
reach('seated-dumbbell-curl incline-dumbbell-curl incline-hammer-curl',12); reach('ball-seated-curl ball-curl-leg-raised ball-curl-leg-raised-alternating',26); reach('push-press',12); reach('kettlebell-push-press landmine-press',11,'L'); reach('kettlebell-arnold-press',9,mode='cap',each=True); reach('banded-row',9)
reach('one-arm-dumbbell-row kettlebell-row',14,'R',how='tilt'); reach('feet-elevated-pike-push-up pike-push-up',9,how='toes')
bodyline('ring-bicep-curl',None,19.5,el=6)
# ---- archer moves: the long arm really gets long
def _shiftx(p,k): p=dict(p); p['pel']=(p['pel'][0]*k,*p['pel'][1:]); return p
post('archer-push-up typewriter-push-up',lambda p,s:_shiftx(p,1.21))
def topup(sl,el=8):
    e=BOOK[sl]; f=e.f; rig.cur=sl
    def pose(u,th): p=fin(f(u)); _,RR,XX=look(p); piv=(XX[IX['ftL']]+XX[IX['ftR']])/2*[0,1,1]; return turnb(p,XX,piv,th)
    a,b=0.,-.02; ra=look(pose(0.,a))[0]['armL']; T_=rch(el)
    for _ in range(12):
        rb=look(pose(0.,b))[0]['armL']
        if abs(rb-T_)<2e-4 or abs(rb-ra)<1e-7: break
        a,b,ra=b,float(np.clip(b+(T_-rb)*(b-a)/(rb-ra),-.3,.3)),rb
    e.f=lambda u:pose(u,b*(1+np.cos(4*np.pi*u))/2)
topup('archer-push-up')
def wider(sl,dx):
    post(sl,lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],g=np.asarray(p['arm'+k]['g'],float)+[sg(k)*dx,0,0]) for k in 'LR'}})
wider('archer-pull-up',.040)
LEAST=dict(mode='least',agg='min'); reach('commando-pull-up archer-pull-up towel-pull-up l-sit-pull-up neutral-grip-pull-up chin-up weighted-chin-up ring-chin-up assisted-chin-up pull-up weighted-pull-up negative-pull-up high-pull-up assisted-pull-up ring-pull-up',145,how='body',axis=(0,1,0),**LEAST)
reach('bar-muscle-up band-muscle-up ring-muscle-up',142,how='body',axis=(0,0,1),**LEAST); reach('donkey-calf-raise weighted-donkey-calf-raise',140,how='body',axis=(0,0,1),**LEAST)
reach('prone-hip-extension dumbbell-lying-leg-curl',140,axis=(0,0,1),**LEAST); reach('kettlebell-high-pull',140,'L',**LEAST)
reach('barbell-seated-overhead-press overhead-press push-press kettlebell-two-arm-military-press kettlebell-seated-military-press arnold-press seated-dumbbell-press standing-dumbbell-press smith-shoulder-press machine-shoulder-press kettlebell-arnold-press smith-close-grip-bench-press close-grip-bench-press',145,**LEAST); reach('single-arm-dumbbell-shoulder-press kettlebell-one-arm-military-press landmine-press kettlebell-clean-and-press kettlebell-push-press',144,'L',**LEAST)
reach('kettlebell-high-pull',9,'L')
# ---- pulled all the way in: elbows a little behind the back
aim('seated-row',1,(None,-24,15)); aim('single-arm-cable-row',1,(None,-20,14),'L'); aim('machine-row',1,(None,-9,12)); aim('t-bar-row',1,(None,-21,17)); aim('reverse-grip-lat-pulldown',1,(None,-6,20)); aim('close-grip-lat-pulldown',1,(None,-1,23)); aim('wide-grip-lat-pulldown',1,(None,-3,19)); aim('lat-pulldown',1,(None,-6,18)); aim('banded-lat-pulldown',1,(None,-2,15))
def _stag2(p,s):
    """the shoulder over the hand in front lifts a little, so both arms are long at the top"""
    a=10-4*s; R=p['Rp'] if p.get('Rp') is not None else ry(p['rp'][2])@rx(p['rp'][0])@rz(-p['rp'][1]); q=p.get('sp',(0,0,0)); return {**p,'Rp':np.asarray(R)@ry(a*.4),'sp':(q[0],q[1],q[2]+a*.6),'armL':dict(p['armL'],g=np.asarray(p['armL']['g'],float)-[0,0,.050])}
post('staggered-push-up',_stag2); reach('staggered-push-up',10,'L',how='toes')
reach('wall-push-up',8,how='toes')
# ================================================================ the end of a landmine bar in both hands: one fist on the sleeve, the other hand over it; the trunk turns with it
import moves_true as MT
from moves_fine import CLR
MT.LA_=15.6; renew('landmine-rotation',MT.lrot2)
def lmhands(p,s,P0=np.array([0,.03,2.02])):
    """one fist on the sleeve, square to it; the other hand lies over that fist the way its own forearm comes"""
    q=dict(p); q0={k:v for k,v in p.items() if k[:3]!='arm'}; RR,XX=rig.pose(settle(q0)); S_=(XX[IX['shL']]+XX[IX['shR']])/2; c=(np.asarray(p['armL']['g'],float)+np.asarray(p['armR']['g'],float))/2; la=-nrm(c-P0); d=orth(nrm(c-S_),la); m=nrm(np.cross(la,d)); g=c-m*.018; dL=dR=d
    lL=la
    for _ in range(4):
        q['armL']=dict(g=tuple(g),lat=tuple(lL),fd=tuple(orth(dL,lL)),e=(.6,-1,-.1),curl=.95); q['armR']=dict(g=tuple(g+m*.036),lat=tuple(nrm(np.cross(dR,m))),fd=tuple(dR),e=(-.6,-1,-.1),curl=.3,hb=(pt(8.6)[0],PALM[1]))
        _,R2,X2=look(q); wl=nrm(X2[IX['hdL']]-X2[IX['faL']]); ex=float(np.degrees(np.arccos(np.clip(la@wl,-1,1))))-90; ax_=np.cross(la,wl); lL=rot(nrm(ax_),rad(float(np.clip(ex,-30,30))))@la if np.linalg.norm(ax_)>.05 else la; dL=nrm(wl); w=nrm(X2[IX['hdR']]-X2[IX['faR']]); t=orth(w,m) if abs(w@m)<.95 else d; an=float(np.arctan2(np.cross(d,t)@m,d@t)); an=float(np.clip(an*.75,-rad(65),rad(65))); dR=rot(m,an)@d
    return q
post('landmine-rotation',lmhands); put('landmine-rotation',L=bar(8.6,2.4,6.),R=CLR)
# ================================================================ stretches: hands that belong there
def openb2(s):
    from moves_new import openb
    p=openb(s); v=ease_(s); p['Rp']=p['Rp']@ry(-13*v); p['sp']=(0,-14*(1-v),-46*v); return p
def threadn2(s):
    """on hands and knees: the arm opens to the ceiling, then slides under the chest along the floor until the back of the shoulder rests there"""
    from moves_core import quadp; from moves_new import QZ
    v=ease_(s); w=ease_(max(0.,(s-.30)/.70)); p=quadp(); a=p.pop('arm'); p['rp']=(84+17*w,0,0); p['sp']=(2+20*w,-4*w,40-84*v); p['hd']=(-4+8*w,-14*w,14*(1-v)); q=settle(noarm(p)); RR,XX=rig.pose(q); SL=XX[IX['shL']]
    SL=rig.pose(settle(noarm(p)))[1][IX['shL']]; p['armL']=dict(g=(SL[0]-.655,.045,SL[2]-.03),lat=(0,.15,-1.),fd=(-1.,-.02,-.04),e=(.2,-.3,-1.),curl=.06); a=mirror(a); g_=np.asarray(a['g'],float); p['armR']=dict(a,g=(g_[0]-.045,g_[1],g_[2]+.115),e=(-1.,.25,-.25)); return p
from moves_smooth import UPARM,glide
from moves_new import QZ
renew('thread-the-needle',threadn2); glide('thread-the-needle','armL',(0,UPARM('L')),(.50,dict(g=(.13,.20,QZ+.02),lat=(0,.1,-1),fd=(-.45,-1.,.1),e=(.6,-.1,-.6),curl=.06)),1,soft=True)
renew('open-book-stretch',openb2); reach('open-book-stretch',7,'L',mode='flat')
hold('banded-hip-thrust','LR','pelvis',(.150,1.040,.085),(-.75,-.65,.1),e=(1.,.05,-.35),eb=1,spins=range(-60,61,15))
hold('kneeling-hip-flexor-stretch','L','tkL',(.125,.640,.095),(-.25,-1,0),e=(.7,-.5,-.6),eb=0,spins=range(-60,61,15)); fisthip('kneeling-hip-flexor-stretch',who='R')
hold('dumbbell-seated-one-leg-calf-raise','R','tkR',(-.125,.640,.095),(.25,-1,0),e=(.7,-.5,-.6),eb=0,spins=range(-60,61,15))
# ================================================================ hand gripper: a coil at the top, one handle in the palm, the other under the fingers
import handbook as HB
from handbook import touch
_TOP=np.array([-.064,.008,.013])
def _hand(c): return inhand('L')(c)
def _lever(c):
    R,t=_hand(c); g=.039-.023*c.p['gs']; d=np.array([.124,.006,.0085+g-_TOP[2]-.004]); a=float(np.arctan2(d[2],d[0])); return R@ry(-deg(a)),t+R@(_TOP+[0,0,.004])
_coil=many(*[tube([tuple(_TOP+np.array([np.cos(q)*.0105,z_,np.sin(q)*.0105])) for q in np.linspace(0,2*np.pi,15)],.0030,G.STEEL,6) for z_ in(-.0045,.0045)])
e=BOOK['handgrip']; e.links=[]; e.gear=[]; gadd('handgrip',_hand,many(_coil,rod(tuple(_TOP+[.004,0,-.006]),(.060,.004,.0088),.0088,96,10,.10))); gadd('handgrip',_lever,rod((.004,0,.002),(.126,0,0),.0088,96,10,.10))
post('handgrip',lambda p,s:{**p,'armL':{k:v for k,v in p['armL'].items() if k!='curl'}|dict(curl=.4)}); put('handgrip',L=touch(at=pt(8.2)[0],tilt=(0.,-2.,-3.),side=(1.,0.,0.,-1.),start=(24,30,18),most=(70.,100.,70.),thumb=(34,30,14,18,16),still=False)); cam('handgrip',52,8)
# ================================================================ handles that turn with the arm
def squarelat(slugs,toward,e=None,who='LR',n=4,k=1.):
    """the handle turns until it stands square to the forearm, its little-finger side (k=1) or its thumb side (k=-1) toward the pull"""
    def f(p,s):
        q=dict(p)
        for sd in who:
            a=dict(q['arm'+sd]); a.pop('fd',None); a.pop('Rh',None)
            if e is not None: a['e']=tuple(rig.pose(settle({x:v for x,v in p.items() if x[:3]!='arm'}))[0][IX['sp5']]@(np.array(e,float)*[sg(sd),1,1]))
            q['arm'+sd]=a
        for _ in range(n):
            _,RR,XX=look(q)
            for sd in who: w=nrm(XX[IX['hd'+sd]]-XX[IX['fa'+sd]]); a=q['arm'+sd]; g=np.asarray(a['g'],float); d=np.asarray(toward(q,s,sd,g),float)-g; q['arm'+sd]=dict(a,lat=tuple(orth(nrm(d)*k,w)))
        return q
    post(slugs,f)
squarelat('cable-crunch',lambda q,s,sd,g:(0,1.80,.68),e=(.42,-.30,1.),k=-1.)
# ================================================================ kettlebell behind the head: the fists hold the rounded corners of the handle, the bell stays behind them
_KBD=nrm(np.array([0,-.30,-.95]))
def _kbohx(p,s):
    q=dict(p); m=(np.asarray(p['armL']['g'],float)+np.asarray(p['armR']['g'],float))/2
    for sd in 'LR': a={k:v for k,v in p['arm'+sd].items() if k not in('Rh','fd')}; a['g']=np.array([sg(sd)*.079,m[1],m[2]])+_KBD*.010; a['lat']=tuple(nrm(np.array([sg(sd)*.76,0,0])+_KBD*.65)); q['arm'+sd]=a
    return q
post('kettlebell-overhead-triceps-extension',_kbohx); gset('kettlebell-overhead-triceps-extension',0,lambda c:(np.stack([np.array([1.,0,0]),-_KBD,np.cross([1.,0,0],-_KBD)],1),mid_(c)*[0,1,1]-_KBD*.010)); reach('kettlebell-overhead-triceps-extension',9,p=2.)
# ================================================================ free hands stay within what wrist and forearm give
from arms import joints as _joints
FRE_=dict(fo=(-66,72,9.),wr=(-42,58,8.),ws=(-13,20,5.))
def _clip(x,r):
    lo,hi,w=r; m=lambda a:(a+np.sqrt(a*a+w*w))/2; return x-m(x-hi)+m(lo-x)
def _sethand(a,Rh,RR,XX,sd,free):
    """the same arm with its hand turned to Rh"""
    if 'J' in a: j0,el,j2=a['J']; return dict(a,J=(j0,el,j2@RR[IX['hd'+sd]].T@Rh))
    if 'g' not in a and 'w' not in a: return {k:v for k,v in a.items() if k not in('lat','fd','we','pr','wf','wd')}|dict(Rh=Rh)
    if free: return {k:v for k,v in a.items() if k in('e','sw','cl','curl','thumb','auto')}|dict(w=tuple(XX[IX['hd'+sd]]),Rh=Rh)
    return {k:v for k,v in a.items() if k not in('lat','fd','we')}|dict(Rh=Rh)
def clampfree(slugs,who='LR'):
    def f(p,s):
        _,RR,XX=look(p); q=dict(p); Rc=RR[IX['sp5']]
        for sd in who:
            a=p.get('arm'+sd,{})
            if not a: continue
            sx=sg(sd); U,E,W=XX[IX['ua'+sd]],XX[IX['fa'+sd]],XX[IX['hd'+sd]]; u,w=nrm(E-U),nrm(W-E); Ru,Rh=RR[IX['ua'+sd]],RR[IX['hd'+sd]]; J=lambda R:_joints(Rc,sd,sx,u,w,Ru,R)
            for k,ax,i in(('fo',lambda R:w,1),('wr',lambda R:R@rig.fingers.h[sd]['lat'],2),('ws',lambda R:R@rig.fingers.h[sd]['m'],3)):
                j0=J(Rh)[i]; t=_clip(j0,FRE_[k])-j0
                if abs(t)<.05: continue
                x=ax(Rh); d=J(rot(x,rad(2.))@Rh)[i]-j0; d=(d+180)%360-180; Rh=rot(x,rad(t if d>0 else -t))@Rh
            q['arm'+sd]=_sethand(a,Rh,RR,XX,sd,True)
        return q
    post(slugs,f)
clampfree('swimming reverse-snow-angel'); clampfree('side-plank-rotation','R')
def clampgrip(slugs,who='LR',fo=(-76,82,8.),ws=(-16,28,6.)):
    """a dumbbell, a rope or a strap turns with the hand: forearm and wrist stay within what they give"""
    def f(p,s):
        _,RR,XX=look(p); q=dict(p); Rc=RR[IX['sp5']]
        for sd in who:
            a=p.get('arm'+sd,{})
            if not a: continue
            sx=sg(sd); U,E,W=XX[IX['ua'+sd]],XX[IX['fa'+sd]],XX[IX['hd'+sd]]; u,w=nrm(E-U),nrm(W-E); Ru,Rh=RR[IX['ua'+sd]],RR[IX['hd'+sd]]; J=lambda R:_joints(Rc,sd,sx,u,w,Ru,R)
            for r,ax,i in((fo,lambda R:w,1),(ws,lambda R:R@rig.fingers.h[sd]['m'],3)):
                j0=J(Rh)[i]; t=_clip(j0,r)-j0
                if abs(t)<.05: continue
                x=ax(Rh); d=J(rot(x,rad(2.))@Rh)[i]-j0; d=(d+180)%360-180; Rh=rot(x,rad(t if d>0 else -t))@Rh
            q['arm'+sd]=_sethand(a,Rh,RR,XX,sd,False)
        return q
    post(slugs,f)
clampgrip('cable-crunch dumbbell-around-pullover'); clampgrip('dumbbell-seated-one-leg-calf-raise','L')
def _asis(sd,sw): return lambda c:{**{k:v for k,v in c.p['arm'+sd].items()},'sw':sw}
glide('side-plank-rotation','armR',(0,UPARM('R')),(.48,_asis('R',25.)),(1,_asis('R',-40.)),soft=True)
post('cross-body-shoulder-stretch',lambda p,s:{**p,'armL':dict(fk=(22,70,-20),el=62,curl=.25)}); takes('cross-body-shoulder-stretch','L','uaR',(-.422,1.322,.020),way((-.422,1.322,.020),240,'R'),.22,.62,e=(.7,-1,.1),eb=0,of='R',us=(.75,1.),hb=pt(8.),th=(50,26,2,14,18),start=(0,6,6),most=(86.,96.,60.),spins=range(-45,46,15))
post('bench-hip-extension',padgrip(-.64,e=(.9,.9,.1),y=.412)); put('bench-hip-extension',PADG)
for _k in 'LR': HB.H['archer-pull-up'][_k]=dict(HB.H['archer-pull-up'][_k],loose=(-28.,30.))
# ================================================================ bent-over fly: the arms hang straight down first
def rdf2(s):
    from moves_over import BENT
    P=dict(BENT); P.pop('arm',None); S_=shoulders(P); Q=rig.pose(settle(P))[0][IX['sp5']]; fr=Q[:,2]; t=rad(5+78*s); dn=nrm(np.array([0,-1.,0])*(1-s)+fr*s); g=S_+np.array([.195,0,0])+np.array([1.,0,0])*.640*sin(t)+dn*.640*cos(t); return up(P,arm=dict(g=tuple(g),lat=(.1,0,-1),e=(.7,.7,-.1),we=0,curl=.95))
renew('rear-delt-fly',rdf2)
# ================================================================ arms over the head: the elbow pits face each other or forward, never away
def clampover(slugs,rng=(-52,66,9.),who='LR'):
    def f(p,s):
        q=dict(p); _,RR,XX=look(p); Rc=RR[IX['sp5']]
        for sd in who:
            a=p.get('arm'+sd,{})
            if 'fk' not in a or 'J' in a or 'g' in a: continue
            sx=sg(sd); J=lambda R_,X_:_joints(R_[IX['sp5']],sd,sx,nrm(X_[IX['fa'+sd]]-X_[IX['ua'+sd]]),nrm(X_[IX['hd'+sd]]-X_[IX['fa'+sd]]),R_[IX['ua'+sd]],R_[IX['hd'+sd]]); j=J(RR,XX); w=float(np.clip((j[5]-95)/35,0,1)); w=w*w*(3-2*w)
            if w<=0: continue
            x=j[4]; x=(x+180)%360-180; t=(_clip(x,rng)-x)*w
            if abs(t)<.1: continue
            fk=tuple(a['fk'])+(0,)*(3-len(a['fk'])); q2=dict(q); q2['arm'+sd]=dict(a,fk=(fk[0],fk[1],fk[2]+4.)); _,R2,X2=look(q2); d=(J(R2,X2)[4]-j[4]+180)%360-180; q['arm'+sd]=dict(a,fk=(fk[0],fk[1],fk[2]+(t if d>0 else -t)))
        return q
    post(slugs,f)
clampover('prone-i-raise swimmers standing-side-stretch jumping-jack step-jack hollow-rock hollow-body-hold star-jump v-up jump-squat dead-bug alternating-toe-touch')
# ================================================================ T push-up: the feet roll with the body
def turnfeet(sl,ang):
    def f(p,s):
        a=ang(s)
        if abs(a)<.05: return p
        p=dict(p); _,RR,XX=look(p); H=(XX[IX['thL']]+XX[IX['thR']])/2; F_=(XX[IX['ftL']]+XX[IX['ftR']])/2; ax=nrm(H-F_); Q=rot(ax,rad(a)); lows={k:(lambda l0:l0+(max(0.,l0)-l0)*ease_(min(1.,abs(a)/12.)))(lowshoe(RR,XX,k)) for k in 'LR'}
        for sd in 'LR': B=XX[IX['to'+sd]]; A=XX[IX['ft'+sd]]; kn=XX[IX['ca'+sd]]-(XX[IX['th'+sd]]+A)/2; p['leg'+sd]=dict(f=(tuple(B+Q@(A-B)),Q@RR[IX['ft'+sd]],Q@RR[IX['to'+sd]]),k=tuple(Q@nrm(kn)))
        for _ in range(2):
            _,RR,XX=look(p)
            for sd in 'LR': l=p['leg'+sd]; A,R_,T_=l['f']; p['leg'+sd]=dict(l,f=((A[0],A[1]+lows[sd]-lowshoe(RR,XX,sd),A[2]),R_,T_))
        return p
    post(sl,f)
def _tang(u): h=(u*2)%1; k=1 if u<.5 else -1; t=ease_(min(1,max(0,(h-.44)/.24)))-ease_(min(1,max(0,(h-.76)/.24))); return 62.*k*t
def _tup(p,u):
    """the arm that carries is long while the other one points to the ceiling"""
    t=abs(_tang(u))/62.
    if t<1e-3: return p
    sd='R' if u<.5 else 'L'; i,RR,XX=look(p); piv=(XX[IX['ftL']]+XX[IX['ftR']])/2*[0,1,1]; r0=i['arm'+sd]; G_=r0+(max(r0,rch(7))-r0)*t; a,b,ra=0.,-.03,r0
    for _ in range(12):
        rb=look(turnb(p,XX,piv,b))[0]['arm'+sd]
        if abs(rb-G_)<2e-4 or abs(rb-ra)<1e-7: break
        a,b,ra=b,float(np.clip(b+(G_-rb)*(b-a)/(rb-ra),-.35,.35)),rb
    return turnb(p,XX,piv,b)
post('t-push-up',_tup); turnfeet('t-push-up',_tang)
# ================================================================ Pendlay row: the back stays where it is, only the arms move; the bar comes to the lower ribs
def steady(sl,s0=0.):
    e=BOOK[sl]; f=e.f; memo={}
    def g(s):
        if not memo: memo.update({k:v for k,v in fin(f(s0)).items() if k[:3]!='arm' and k not in('bar','barr','Rbar')})
        return {**fin(f(s)),**memo}
    e.f=g
steady('pendlay-row'); aim('pendlay-row',1,(None,-19,8)); aim('barbell-row',1,(None,-23,8))
clampfree('shadow-boxing')
clampgrip('band-pass-through bicep-curl stork-stance-curl band-biceps-curl single-arm-cable-curl seated-dumbbell-curl incline-dumbbell-curl dumbbell-squat rear-delt-fly self-resisted-curl',fo=(-80,86,8.)); clampgrip('kettlebell-front-squat','L',fo=(-80,86,8.))
post('self-resisted-curl',lambda p,s:{**p,'armL':dict(p['armL'],lat=tuple(nrm(mix((-.55,-.80,.1),p['armL'].get('lat',(-1,0,0)),ease_(min(1.,s*1.6))))))} if 'lat' in p['armL'] else p)
tuck('butterfly-stretch',hands=False,lim=106); tuck('cross-body-mountain-climber',hands=False,lim=116)
reach('rowing',4,mode='cap')
from moves_fine import stackpivot,onrod
gset('landmine-rotation',0,lambda c:(minrot((0,0,1),nrm(c.grip('L')-np.array([0,.03,2.02]))),np.array([0,.03,2.02])))
onrod('incline-row',gear=0)
# rings turn with the hands: palms toward each other in the hang, forward over the top, toward the body in the support
from scipy.interpolate import PchipInterpolator as _Pc
def shoulderto(q,up_,fr):
    """moves the body until the wrists are this far up and in front of the shoulders (cm) while the hands stay where they hold"""
    for _ in range(40):
        _,RR,XX=look(q); Rc=RR[IX['sp5']]; v=np.mean([(Rc.T@(XX[IX['hd'+k]]-XX[IX['ua'+k]]))[1:] for k in 'LR'],0); d=np.array([up_,fr])/100-v
        o=np.mean([np.asarray(q['arm'+k]['g'],float)-XX[IX['hd'+k]]-RR[IX['hd'+k]]@(rig.gpt(k,q['arm'+k])-rig.J[IX['hd'+k]]) for k in 'LR'],0); t=np.array([0,o[1],o[2]])-Rc@np.array([0,d[0],d[1]]); q['pel']=tuple(np.asarray(q['pel'],float)+t)
        if np.abs(t).max()<5e-5: break
    return q
def turnover(sl,K,ring):
    """K: moment, how far the hand is up the chest and in front of it (cm, from the shoulder), lean of the trunk. Pull high, shoulders over the hands, press to long arms"""
    K=np.array(K,float); P_=[_Pc(K[:,0],K[:,i]) for i in(1,2,3)]; E_=np.array([(0,.8,-.9,-.05),(.34,.62,-.95,-.35),(.50,.42,-.50,-1.),(.64,.30,-.10,-1.),(1,.42,.15,-1.)]); Q_=[_Pc(E_[:,0],E_[:,i]) for i in(1,2,3)]
    def f(p,s):
        up_,fr,le=(float(x(s)) for x in P_); q=dict(p); q.pop('Rp',None); q['rp']=(le,0,0); q['sp']=(-3,0,0); q['hd']=(-le*.45,0,0); e=[float(x(s)) for x in Q_]; ph=rad(58-134*float(ease_(np.clip((s-.16)/.72,0,1))))
        for k in 'LR':
            c={x:v for x,v in p['arm'+k].items() if x not in('fd','Rh')}; c['e']=(sg(k)*e[0],e[1],e[2])
            if ring: c['lat']=(sg(k)*cos(ph),0,sin(ph)); c['we']=0
            q['arm'+k]=c
        return shoulderto(q,up_,fr)
    post(sl,f)
turnover('ring-muscle-up',[(0,58.4,1,4),(.17,37,18,-10),(.34,8,20,-19),(.48,-9,18,-20),(.60,-20,11,-6),(.72,-28,-1,14),(.86,-45,-2,14),(1,-58.4,2,4)],True)
for _s in('bar-muscle-up','band-muscle-up'): turnover(_s,[(0,58.4,1,4),(.17,37,18,-10),(.34,8,21,-19),(.48,-8,19,-20),(.62,-19,14,-4),(.74,-28,12,18),(.87,-45,12,16),(1,-57.6,9,7)],False)
def ringturn(sd):
    sx=1 if sd=='L' else -1
    def f(c): g=c.grip(sd); u=nrm(np.array([sx*c.p.get('rx',.30),c.p.get('rt',2.5),c.p.get('rz',0.)])-g); la=orth(c.ax(sd,'lat'),u); return np.stack([la,u,np.cross(la,u)],1),g+u*.088
    return f
for _i,_k in enumerate('LR'): gset('ring-muscle-up',_i,ringturn(_k))
# ================================================================ prone I raise: thumbs up, the hands lift off the floor
def pri2(s):
    from moves_new import prone
    p=prone(8+8*s,2,-8); X=rig.pose(settle(noarm(p)))[1]; return up(p,**{'arm'+k:dict(g=(X[IX['sh'+k]][0]*.98,.050+.185*s,X[IX["sh"+k]][2]+.652),lat=(0,-1.,.05),fd=(-sg(k)*.02,.02+.10*s,1.),e=(sg(k)*1.,.25,-.2),curl=.05) for k in 'LR'})
renew('prone-i-raise',pri2); reach('prone-i-raise',6,mode='cap'); clampfree('prone-i-raise')
_HANDV={sd:np.where(WW[:,[i for i,x in enumerate(rig.n) if x=='hd'+sd or x[0]=='f' and x[1:3].isdigit() and x[-1]==sd]].sum(1)>.6)[0] for sd in 'LR'}
def lowhand(RR,XX,sd): i=_HANDV[sd]; W=WW[i]; return float((np.einsum('vb,bj,vj->v',W,RR[:,1],V[i])+W@(XX[:,1]-np.einsum('bj,bj->b',RR[:,1],rig.rest))).min())
def overfloor(slugs,who='LR',gap=.003,w=.006,ydrop=None):
    """a hand never goes below the floor"""
    def f(p,s):
        _,RR,XX=look(p); q=dict(p)
        for sd in who:
            x=gap-lowhand(RR,XX,sd); t=(x+np.sqrt(x*x+w*w))/2
            if t<2e-4 or x<-.05: continue
            a=p.get('arm'+sd,{}); S,E,W=XX[IX['ua'+sd]],XX[IX['fa'+sd]],XX[IX['hd'+sd]]; q['arm'+sd]={k:v for k,v in a.items() if k in('curl','thumb','cl','auto')}|dict(w=tuple(W+np.array([0,t,0])),Rh=RR[IX['hd'+sd]],e=tuple(nrm(E-(S+W)/2+1e-6)))
        return q
    post(slugs,f)
# ================================================================ bridges and thrusts end with straight hips
def hipsup(slugs,want=5.,at=1,ez=lambda w:w):
    """the trunk turns about the shoulders until thigh and trunk are in line"""
    def flex(RR,XX): Rp=RR[IX['pelvis']]; return float(np.mean([np.degrees(np.arctan2(d[2],-d[1])) for d in(Rp.T@nrm(XX[IX['ca'+k]]-XX[IX['th'+k]]) for k in 'LR')]))
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; rig.cur=sl
        def pose(s,a,f=f): p=fin(f(s)); _,RR,XX=look(p); return turnb(p,XX,(XX[IX['shL']]+XX[IX['shR']])/2*[0,1,1],a)
        def val(a): _,RR,XX=look(pose(at,a)); return flex(RR,XX)
        a,b=0.,.05; ra=val(a)
        if ra<=want: continue
        for _ in range(12):
            rb=val(b)
            if abs(rb-want)<.05 or abs(rb-ra)<1e-6: break
            a,b,ra=b,float(np.clip(b+(want-rb)*(b-a)/(rb-ra),-.6,.6)),rb
        e.f=lambda s,pose=pose,b=b:pose(s,b*ez(s if at==1 else 1-s))
hipsup('hip-thrust dumbbell-hip-thrust smith-machine-hip-thrust banded-hip-thrust stability-ball-hamstring-curl ring-hamstring-curl tabletop-bridge bench-hip-extension',4.)
post('elevated-glute-bridge',lambda p,s:{**p,**{k:dict(p[k],z=p[k]['z']+.10) for k in('leg','legL','legR') if 'z' in p.get(k,{})}}); hipsup('elevated-glute-bridge',6.)
# ================================================================ last of all: nobody reaches further than arms and legs go
reach('knee-to-chest-stretch',4,mode='cap',each=True); reach('kettlebell-row one-arm-dumbbell-row single-arm-cable-row',6,'L',mode='cap'); reach('worlds-greatest-stretch',4,'R',mode='cap'); reach('kettlebell-turkish-get-up',4,'L',mode='cap')
reach('bear-crawl cross-body-mountain-climber burpee',4,how='body',mode='cap',agg='max'); reach('spiderman-push-up',4,how='toes',mode='cap',agg='max'); reach('one-arm-push-up',5,'L',how='toes')
legcap('donkey-calf-raise weighted-donkey-calf-raise star-jump archer-push-up typewriter-push-up t-push-up lying-rear-lateral-raise inchworm',4,how='y')
reach('full-planche straddle-planche adv-tuck-planche tuck-planche',3,how='body',mode='cap',agg='max'); reach('lying-knee-rolls windshield-wipers hip-switch',5,mode='cap',each=True); reach('archer-pull-up chin-up weighted-chin-up assisted-chin-up',4,how='body',mode='cap',agg='max')
overfloor('plank-arm-reach knee-to-chest-stretch lying-knee-rolls windshield-wipers prone-y-raise prone-t-raise swimmers'); put('plank-shoulder-tap push-up-shoulder-tap t-push-up',F_(.50,52.))
