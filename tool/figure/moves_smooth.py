"""last layer: no sudden flips of an arm, a leg or a hand anywhere, and flowing movements that do not stop at every key pose"""
from moves_hand import *
from scipy.interpolate import PchipInterpolator
from moves_cardio import *
from moves_push import *
from moves_last import *
from moves_hinge import *
from moves_legs import *
from moves_new import *
def rvec(R):
    q=q_of(R); q=-q if q[0]<0 else q; n=np.linalg.norm(q[1:]); return q[1:]*(2*np.arctan2(n,q[0])/n if n>1e-9 else 2)
def rexp(v): n=np.linalg.norm(v); return np.eye(3) if n<1e-9 else rot(v/n,n)
TWC=-20.   # middle of what a real forearm can turn, degrees
def state(e,u,limb):
    """joint angles of one arm or leg at one moment"""
    c=e.solve(u%1. if e.mode=='loop' else min(1.,max(0.,u))); sd=limb[-1]; R=c.RR; T_=dict(rig.tw); q=rig.arm[sd] if limb[:3]=='arm' else rig.leg[sd]
    if limb[:3]=='arm':
        tw,w0,k=T_['fa'+sd]; Rw=R[IX['fa'+sd]]@rot(w0,-tw*k); H_=Rw.T@R[IX['hd'+sd]]; t=deg(tw)*(1 if sd=='L' else -1); t=(t-TWC+180)%360-180+TWC; return dict(R=R[IX['sp5']].T@R[IX['ua'+sd]],a=[c.info['el'+sd],t],S=rot(w0,-tw)@H_,k='arm',w0=w0,sx=1 if sd=='L' else -1)
    Rt=R[IX['tk'+sd]]; Rs=R[IX['ca'+sd]]; Rf=R[IX['ft'+sd]]; return dict(R=R[0].T@Rt,a=[c.info['kn'+sd],0.],S=Rs.T@Rf,Z=Rf.T@R[IX['to'+sd]],k='leg')
def vec(st,b):
    v=[rvec(b['R'].T@st['R']),np.radians(st['a']),rvec(b['S'].T@st['S'])]
    if 'Z' in st: v.append(rvec(b['Z'].T@st['Z']))
    return np.concatenate(v)
def joints(v,b):
    R=b['R']@rexp(v[:3]); S=b['S']@rexp(v[5:8])
    if b['k']=='leg': return (R,deg(v[3]),S,b['Z']@rexp(v[8:11]))
    return (R,deg(v[3]),rot(b['w0'],b['sx']*v[4])@S)
def glide(slugs,limb,*at,soft=None,h=.004,late=None):
    """the limb moves from joint angles to joint angles at the given moments (numbers, or (moment, what the limb does then)), all joined into one smooth curve"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def build(e=e,f=f,memo=memo,sl=sl):
            if memo: return memo
            T_=[];V_=[];b=None; old=Ex(sl,f,(),mode=e.mode)
            for x in at:
                if isinstance(x,tuple) and isinstance(x[1],(int,float)): t,d=x; st=state(old,d,limb)
                elif isinstance(x,tuple):
                    t,d=x
                    if callable(d): c=old.solve(t%1. if e.mode=='loop' else t); d=d(c)
                    g=Ex(sl,lambda u,d=d:{**{k:v for k,v in fin(f(u)).items() if k!=limb},limb:{**{k:v for k,v in fin(f(u)).get(limb,{}).items() if k in('curl','thumb','spread','cl','auto')},**dict(d)}},(),mode=e.mode); st=state(g,t,limb)
                else: t=x; st=state(old,t,limb)
                if b is None: b=st
                T_.append(t); V_.append(vec(st,b))
            n=len(at); D=[None]*n
            for i in (0,n-1):
                if soft is not None and (soft is True or soft[0 if i==0 else 1]) or isinstance(at[i],tuple): D[i]=V_[i]*0; continue
                t=T_[i]; q=t-h if i==0 else t+h
                if e.mode!='loop' and not 0<=q<=1: D[i]=V_[i]*0; continue
                D[i]=(V_[i]-vec(state(old,q,limb),b))/(t-q)
            for i in range(1,n-1): a_,b_=T_[i]-T_[i-1],T_[i+1]-T_[i]; D[i]=((V_[i]-V_[i-1])/a_*b_+(V_[i+1]-V_[i])/b_*a_)/(a_+b_)
            memo.update(T=T_,V=V_,D=D,b=b); return memo
        def g(u,f=f,e=e,build=build):
            t0=at[0][0] if isinstance(at[0],tuple) else at[0]; t1=at[-1][0] if isinstance(at[-1],tuple) else at[-1]; x=t0+(u-t0)%1. if e.mode=='loop' else u
            if not t0<=x<=t1: return f(u)
            p=fin(f(u)); m=build(); i=0
            while i<len(m['T'])-2 and x>m['T'][i+1]: i+=1
            a_,b_=m['T'][i],m['T'][i+1]; k=b_-a_; s=(x-a_)/k; at_=lambda s:(2*s**3-3*s*s+1)*m['V'][i]+(s**3-2*s*s+s)*k*m['D'][i]+(3*s*s-2*s**3)*m['V'][i+1]+(s**3-s*s)*k*m['D'][i+1]; v=at_(s)
            if late and i in (0,len(m['T'])-2): w=at_(s**late if i==0 else 1-(1-s)**late); v=np.r_[v[:4],w[4:]]      # the hand leaves the floor before it turns
            q={a:b for a,b in p.get(limb,{}).items() if a in('curl','thumb','spread','cl','auto')}; q['J']=joints(v,m['b']); p[limb]=q; return p
        e.f=g
def forward(slugs):
    """straight arms that swing up through the front keep one elbow direction"""
    def fn(p,s):
        for k in('armL','armR'): p[k]={**p.get(k,{}),'fp':1}
        return p
    post(slugs,fn)
forward('bodyweight-squat deep-squat pistol-squat eccentric-pistol-squat single-leg-box-squat jump-squat squat-calf-raise skater-squat v-up alternating-toe-touch squat-to-overhead-reach broad-jump tuck-jump nordic-hamstring-curl banded-nordic-curl bodyweight-romanian-deadlift bodyweight-single-leg-deadlift dead-bug')
def _leaves(x,pre=()):
    if isinstance(x,dict):
        for k,v in x.items(): yield from _leaves(v,pre+(k,))
    elif isinstance(x,(tuple,list,np.ndarray)) and not (len(x) and isinstance(x[0],str)):
        for i,v in enumerate(x): yield from _leaves(v,pre+(i,))
    else: yield pre,x
def _put(d,path,v):
    for k in path[:-1]: d=d.setdefault(k,{})
    d[path[-1]]=v
def _close(d):
    if isinstance(d,dict):
        if d and all(isinstance(k,int) for k in d): return tuple(_close(d[i]) for i in range(len(d)))
        return {k:_close(v) for k,v in d.items()}
    return d
def pflow(*k):
    """key poses (moment, pose) joined by one smooth curve; it only stops where two poses in a row are the same or the direction turns; the last joins the first"""
    T_=[a for a,_ in k]; Lv=[dict(_leaves(p)) for _,p in k]; paths=[]; seen=set()
    for l in Lv:
        for q in l:
            if q not in seen: seen.add(q); paths.append(q)
    num=[q for q in paths if all(isinstance(l[q],(int,float,np.floating)) and not isinstance(l[q],bool) for l in Lv if q in l)]; other=[q for q in paths if q not in set(num)]; n=len(k); A=np.zeros((n,len(num)))
    for j,q in enumerate(num):
        have=[i for i in range(n) if q in Lv[i]]
        for i in range(n):
            if i in have: A[i,j]=Lv[i][q]
            elif q[-1] in ZERO: A[i,j]=ZERO[q[-1]]
            else: m=min(have,key=lambda h:min(abs(T_[h]-T_[i]),1-abs(T_[h]-T_[i]))); A[i,j]=Lv[m][q]
    t=np.array(T_); C=PchipInterpolator(np.r_[t-1,t,t+1],np.vstack([A,A,A]),axis=0)
    def f(u):
        u=u%1.; v=C(u); d={}
        for q,x in zip(num,v): _put(d,q,float(x))
        i=max([a for a in range(n) if T_[a]<=u+1e-12] or [n-1])
        for q in other:
            for b in range(n):
                l=Lv[(i-b)%n]
                if q in l: _put(d,q,l[q]); break
        return _close(d)
    return f
def renew(slug,f,keys=None,cam=None):
    """a new motion for a movement that keeps its gear"""
    e=BOOK[slug]; e.f=f
    if keys: e.keys=keys
    if cam: e.cam=cam
    return e
def bothglide(slugs,*at,**k): glide(slugs,'armL',*at,**k); glide(slugs,'armR',*at,**k)
def sw(v,out=7.,ro=0.):
    """arm that swings straight forward (v>0) or back (v<0), a little away from the body"""
    a,b=rad(out),rad(v); d=(sin(a),-cos(a)*cos(b),cos(a)*sin(b)); return (deg(acos(max(-1,min(1,-d[1])))),deg(atan2(d[2],d[0])),ro)
def swing(slugs,b,A,out=8.):
    """running and marching arms pass the body in one smooth swing"""
    def g(p,s):
        for k in('armL','armR'):
            a=dict(p[k]); ab,pl,ro=a['fk']; v=ab-b; v=(v if pl>0 else -v)*(1+b/A); a['fk']=sw(v,out,ro); p[k]=a
        return p
    post(slugs,g)
def ortho(R): a,_,b=np.linalg.svd(np.asarray(R,float)); d=np.sign(np.linalg.det(a@b)); return a@np.diag([1,1,d])@b
def soft(slugs,w=.02,n=5):
    """rounds every corner in time: each moment is the average of the moments just around it"""
    x=np.linspace(-1.6,1.6,2*n+1); k=np.exp(-x*x/2*1.0); k/=k.sum()
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f
        def g(u,f=f,lp=e.mode=='loop'):
            tot=None; c=0; mid=settle(f(u))
            for a,b in zip(x*w,k):
                t=u+a; t=t%1. if lp else -t if t<0 else 2-t if t>1 else t; p=settle(f(t)); c+=b
                for l in('armL','armR','legL','legR'):      # a limb that is planted now is not averaged with moments where it flies, and the other way round
                    if ('J' in p.get(l,{}))!=('J' in mid.get(l,{})): p=dict(p); p[l]=dict(mid.get(l,{}))
                for l in('legL','legR'):
                    if 'f' not in p.get(l,{}) and 'fk' not in p.get(l,{}) and 'J' not in p.get(l,{}): q=dict(p[l]); q['pt']=q.pop('heel',0)-q.pop('toe',0); p[l]=q
                tot=p if tot is None else mix(tot,p,b/c)
            for k_ in('Rp','Rbar'):
                if k_ in tot: tot[k_]=ortho(tot[k_])
            for l in('armL','armR','legL','legR'):
                q=tot.get(l,{})
                if 'Rh' in q: tot[l]=q={**q,'Rh':ortho(q['Rh'])}
                if 'f' in q: a_,b_,c_=q['f']; tot[l]=q={**q,'f':(a_,ortho(b_),ortho(c_))}
                if 'J' in q: j=q['J']; tot[l]=q={**q,'J':(ortho(j[0]),j[1],*[ortho(x_) for x_ in j[2:]])}
            for l in('legL','legR'):
                if 'pt' in tot.get(l,{}): q=dict(tot[l]); v=q.pop('pt'); q['heel']=max(0.,v); q['toe']=max(0.,-v); tot[l]=q
            return tot
        e.f=g
def resample(slug,at,keys=None):
    """same key moments, joined by one smooth curve"""
    e=BOOK[slug]; f=e.f; renew(slug,pflow(*[(t,fin(f(t))) for t in at]),keys)
# ================================================================ walking, running, marching
swing('running outdoor-run',8,46*.95); swing('high-knees',8,48*.95); swing('butt-kicks',8,30*.95); swing('walking',6,22,6); swing('outdoor-walk',6,28,6); swing('treadmill-incline-walk',6,26,6); swing('hiking outdoor-hike',6,22,6); swing('marching',8,30); swing('jumping-lunge',8,40)
def skarm(p,s):
    k=np.cos(2*np.pi*s); sg_=np.tanh(3*k); L_=(sg_+1)/2
    for sd,w in(('L',ease_(L_)),('R',ease_(1-L_))): p['arm'+sd]=dict(fk=sw(62-100*w,16),el=56-16*w,curl=.4)
    return p
post('skater-hop',skarm)
glide('shadow-boxing','armL',0,.25,.5,soft=True); glide('shadow-boxing','armR',.5,.75,1.,soft=True)
soft('pogo-hops fast-feet jump-rope',.05); soft('high-knees butt-kicks marching running outdoor-run walking outdoor-walk treadmill-incline-walk hiking outdoor-hike farmer-carry kettlebell-farmer-carry',.035); soft('jumping-jack seal-jack squat-jack bear-crawl crab-walk lateral-shuffle elliptical stair-climber skater-hop banded-monster-walk banded-lateral-walk heel-to-toe-walk',.03); soft('jumping-lunge walking-lunge dumbbell-walking-lunge squat-side-leg-lift hip-switch bird-dog cross-body-crunch mountain-climber cross-body-mountain-climber spiderman-push-up spiderman-plank',.022)
# ================================================================ bridge march: the thigh lifts from the hip
LFT=dict(fk=(88,3,0),kn=92,an=0); glide('glute-bridge-march','legL',0,(.25,LFT),.5,soft=True); glide('glute-bridge-march','legR',.5,(.75,LFT),1.,soft=True)
# ================================================================ shoulder taps
glide('plank-shoulder-tap','armL',.0,(.21,.25),(.29,.25),.5,soft=True,late=2.); glide('plank-shoulder-tap','armR',.5,(.71,.75),(.79,.75),1.,soft=True,late=2.)
glide('push-up-shoulder-tap','armL',.40,(.53,.55),(.57,.55),.70,soft=True,late=2.); glide('push-up-shoulder-tap','armR',.70,(.83,.85),(.87,.85),1.,soft=True,late=2.)
# ================================================================ opening stretches: the arm sweeps as one long lever
def point(sd,d=(.03,1,0),el=5,**k):
    """a long arm that points at d (left-hand numbers, in the room)"""
    def g(c):
        l=c.rot('sp5').T@nrm(np.array([sg(sd)*d[0],d[1],d[2]])); return dict(fk=(deg(acos(max(-1,min(1,-l[1])))),deg(atan2(l[2],sg(sd)*l[0])),k.get('ro',0)),el=el,fp=1,**{a:b for a,b in k.items() if a!='ro'})
    return g
UPARM=lambda sd,x=.03,**k:point(sd,(x,1,0),curl=.05,**k)
glide('worlds-greatest-stretch','armL',.36,(.64,UPARM('L')),(.76,UPARM('L')),1.,soft=True,late=1.6)
import moves_new as MN_
TPZ=MN_._pz0
def tpu2(u):
    """push up, then turn to the side and reach for the ceiling"""
    h=(u*2)%1; k=1 if u<.5 else -1; w=(1-np.cos(2*np.pi*min(1,h/.42)))/2; t=ease_(min(1,max(0,(h-.44)/.24)))-ease_(min(1,max(0,(h-.76)/.24))); t0,t1=solve_th(.645,x=.16),solve_th(.265,x=.16); p=body_line(t0+(t1-t0)*w,x=.16)
    p['Rp']=Rx(p['rp'][0])@Ry(80*k*t); p['hd']=(-14+8*t,0,0); p['pel']=(k*-.02*t,p['pel'][1]+.02*t,p['pel'][2]); l=p.pop('leg')
    for sd,sx in(('L',1),('R',-1)): fl=palm(.255-.10*t*(sx!=k),TPZ,6,e=(.62,.25,-.8)); fl=fl if sx>0 else mirror(fl); p['arm'+sd]=dict(fk=(90,80,0),el=8,curl=.05) if sx==k and t>1e-4 else dict(fl,e=(sx*.62,.25-.1*t,-.8)); p['leg'+sd]=dict(l,yaw=2,k=(sx*.05,-1,.1))
    return p
BOOK['t-push-up'].f=tpu2; feetin('t-push-up'); reach('t-push-up',5,how='toes',agg='max')
glide('t-push-up','armL',.215,(.345,UPARM('L',.05)),(.375,UPARM('L',.05)),.5,soft=True,late=1.8); glide('t-push-up','armR',.715,(.845,UPARM('R',.05)),(.875,UPARM('R',.05)),1.,soft=True,late=1.8)
# ================================================================ the arm goes from the ceiling to under the body
def underarm(sd,**k): return lambda c:dict(k)
glide('side-plank-rotation','armR',(0,UPARM('R')),.66,1,soft=True); glide('thread-the-needle','armL',(0,UPARM('L')),.55,.78,1,soft=True)
# ================================================================ jumps: the body really flies (gravity), arms swing down through the front
from scipy.interpolate import CubicHermiteSpline
def svarms(p):
    """arm swing given as sv=(angle forward, out to the side)"""
    p=dict(p)
    for k in('arm','armL','armR'):
        if k in p and 'sv' in p[k]: a=dict(p[k]); v,o=a.pop('sv'); a['fk']=sw(v,o,a.pop('sro',0.)); a['fp']=1; p[k]=a
    return p
def flight(slug,T_,u1,u2,keys,y,keysz=None):
    """keys: poses standing on the floor; between u1 and u2 the body is in the air for real time T_*(u2-u1)"""
    h=9.81*(T_*(u2-u1))**2/8; V_=4*h/(u2-u1); base=pflow(*keys); t=[a for a,*_ in y]; Y=[b for _,b,*_ in y]; D=[{'up':V_,'down':-V_}.get(c[0],c[0]) if c else 0. for _,_,*c in y]; C=CubicHermiteSpline(np.r_[t,1.+t[0]],np.r_[Y,Y[0]],np.r_[D,D[0]])
    def f(u):
        u%=1.; p=base(u); a=0.; yy=float(C(u if u>=t[0] else u+1))
        if u1<u<u2: x=(u-u1)/(u2-u1); a=4*h*x*(1-x); ya=float(C(u1)); yb=float(C(u2)); yy=ya+(yb-ya)*x+a
        p['pel']=(p['pel'][0],yy,p['pel'][2])
        for l in('leg','legL','legR'):
            if l in p: p[l]=dict(p[l],y=p[l].get('y',0.)+a)
        return svarms(p)
    return f
def crouchd(y,z,lean,x,yaw,hd,sv,el=14,**k): return up({a:b for a,b in squat_(y,z,lean,x,yaw,hd).items() if a!='arm'},arm=dict(sv=sv,el=el,curl=.2),**k)
def tall(x,yaw,y,heel,sv,el=10,z=.02,**k): return up({a:b for a,b in stand(x,yaw).items() if a!='arm'},pel=(0,y,z),leg=dict(heel=heel),arm=dict(sv=sv,el=el,curl=.15),**k)
_S=crouchd(.62,-.18,36,.17,14,-18,(-46,12)); BOOK['jump-squat'].f=flight('jump-squat',2.3,.36,.57,[(0,_S),(.16,_S),(.36,tall(.17,14,1.085,34,(104,12))),(.465,tall(.16,12,1.09,46,(152,14),6)),(.57,tall(.17,14,1.05,24,(96,12))),(.80,_S)],[(0,.62),(.16,.62),(.36,1.085,'up'),(.57,1.05,'down'),(.80,.62)])
_D=crouchd(.70,-.15,34,.13,8,-18,(-46,12)); BOOK['tuck-jump'].f=flight('tuck-jump',2.3,.34,.565,[(0,_D),(.14,_D),(.34,tall(.12,6,1.085,34,(112,14),20)),(.452,up(tall(.12,5,1.02,18,(50,14),34),rp=(14,0,0),sp=(20,0,0),hd=(-14,0,0),leg=dict(z=.23,y=.71,k=(.05,1,.8)))),(.565,tall(.12,6,1.05,24,(80,14),20)),(.80,_D)],[(0,.70),(.14,.70),(.34,1.085,'up'),(.565,1.05,'down'),(.80,.70)])
_T=up(crouchd(.66,-.16,30,.13,10,-16,(20,8),30),arm=dict(fk=(20,60,0),el=34)); _T['arm'].pop('sv',0); _tt=lambda y,heel,x,yaw,arm:up({a:b for a,b in stand(x,yaw).items() if a!='arm'},pel=(0,y,.02),leg=dict(heel=heel),arm=arm)
BOOK['star-jump'].f=flight('star-jump',2.3,.34,.55,[(0,_T),(.14,_T),(.34,_tt(1.085,34,.13,8,dict(fk=(58,16,0),el=14,curl=.1))),(.445,_tt(1.075,24,.50,14,dict(fk=(142,4,0),el=4,curl=.05))),(.55,_tt(1.05,24,.15,8,dict(fk=(66,14,0),el=12,curl=.1))),(.80,_T)],[(0,.66),(.14,.66),(.34,1.085,'up'),(.55,1.05,'down'),(.80,.66)])
soft('jump-squat tuck-jump star-jump',.012)
# ================================================================ burpee family
def FA(v,o=10,el=10,**k): a,b,_=sw(v,o); return dict(fk=(a,b,0),el=el,fp=1,curl=k.pop('curl',.15),**k)
_fl=palm(.235,HZ,6,e=(.62,.2,-.8))
CR_=dict(pel=(0,.53,-.20),rp=(78,0,0),sp=(14,0,0),hd=(-24,0,0),leg=dict(x=.17,z=.0,yaw=14,heel=22,y=0.,k=(.35,.3,1)),arm=_fl)
def pk2(t,x=.12):
    q=body_line(solve_th(t),x=x); d=HZ-(shy(body_line(solve_th(.645),x=x))[2]-.02); q['pel']=(0,q['pel'][1],q['pel'][2]+d); q['leg']=dict(q['leg'],z=q['leg']['z']+d,k=(.05,-1,.1)); return up(q,arm=_fl)
def topplank(el=5):
    lo,hi=.50,.66
    for _ in range(22):
        m=(lo+hi)/2
        if look(pk2(m))[0]['armL']<rch(el): lo=m
        else: hi=m
    return pk2(lo)
PL_=topplank(); PLd=pk2(.245); PL_['leg']['y']=0.; PLd['leg']['y']=0.; HOP=up(mix(CR_,PL_,.5),leg=dict(y=.07),pel=(0,.575,-.37))
def TA(y=1.02,heel=0,x=.14,z=.012): return dict(pel=(0,y,z),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=x,z=0,yaw=10,y=0.,heel=heel,k=(.2,.2,1)),arm=_fl)
LAND=dict(pel=(0,.80,-.09),rp=(20,0,0),sp=(4,0,0),hd=(-10,0,0),leg=dict(x=.14,z=0,yaw=10,y=0.,heel=0,k=(.2,.25,1)),arm=_fl); ATH=dict(pel=(0,.62,-.17),rp=(34,0,0),sp=(6,0,0),hd=(-18,0,0),leg=dict(x=.15,z=0,yaw=10,y=0.,heel=0,k=(.25,.3,1)),arm=_fl)
renew('burpee',flight('burpee',4.6,.665,.762,[(0,TA()),(.03,TA()),(.135,CR_),(.16,CR_),(.205,HOP),(.25,PL_),(.345,PLd),(.44,PL_),(.485,HOP),(.53,CR_),(.555,CR_),(.665,TA(1.085,34)),(.713,TA(1.09,44)),(.762,TA(1.05,24)),(.86,LAND),(.96,TA())],[(0,1.02),(.03,1.02),(.135,.53),(.16,.53),(.205,.575),(.25,PL_['pel'][1],0),(.345,PLd['pel'][1]),(.44,PL_['pel'][1]),(.485,.575),(.53,.53),(.555,.53),(.665,1.085,'up'),(.762,1.05,'down'),(.86,.80),(.96,1.02)]),96)
renew('half-burpee',pflow((0,TA()),(.06,TA()),(.22,CR_),(.26,CR_),(.33,HOP),(.40,PL_),(.50,PL_),(.57,HOP),(.64,CR_),(.68,CR_),(.86,TA())),72)
renew('squat-thrust',pflow((0,CR_),(.10,CR_),(.22,HOP),(.34,PL_),(.54,PL_),(.66,HOP),(.78,CR_)),72)
SPR=up(PL_,pel=(0,.20,PL_['pel'][2]+.02),rp=(62,0,0),sp=(-14,0,0),hd=(-8,0,0)); SPM=up(mix(HOP,SPR,.6),pel=(0,.43,mix(HOP,SPR,.6)['pel'][2]),leg=dict(z=PL_['leg']['z']*.98,y=.035)); renew('sprawl',pflow((0,ATH),(.05,ATH),(.18,CR_),(.21,CR_),(.28,HOP),(.335,SPM),(.43,SPR),(.52,SPR),(.605,SPM),(.655,HOP),(.725,CR_),(.755,CR_),(.90,ATH)),72)
bothglide('burpee',.55,(.665,FA(104,12)),(.713,FA(154,14,6)),(.762,FA(98,12)),(.86,FA(24,12,20)),(.97,FA(5,8,10)),(1.03,FA(5,8,10)),1.135,late=1.5); bothglide('half-burpee',.675,(.86,FA(5,8,10)),(1.06,FA(5,8,10)),1.22,late=1.5)
bothglide('sprawl',.75,(.90,FA(34,14,70,curl=.3)),(1.05,FA(34,14,70,curl=.3)),1.18,late=1.5)
soft('burpee half-burpee squat-thrust sprawl',.010)
# ================================================================ broad jump: load, fly forward, land, stand, step back
def ladder(x,n):
    """n alternating steps along 0..1, first and last are half steps: (left, right, left lift, right lift)"""
    s=1/((n-1)/2.); p=[0.,0.]; lift=[0.,0.]; t=min(max(x,0),1)*n; i=min(n-1,int(t)); f=t-i
    for j in range(i+1):
        w=j%2; d=s/2 if j in(0,n-1) else s; g=1. if j<i else ease_(f); p[w]+=d*g
        if j==i: lift[w]=np.sin(np.pi*f)
    return p[0],p[1],lift[0],lift[1]
BJT=5.4; BJA,BJB=-.52,.52; BU=(.215,.302)
def bjf():
    A=lambda sv,el:dict(sv=sv,el=el,curl=.2); S0=crouchd(.62,-.18,44,.14,8,-24,(-56,12),10); K1=tall(.13,7,1.035,38,(118,12),10,z=.25,rp=(24,0,0),sp=(4,0,0),hd=(-10,0,0)); AIR=up(tall(.13,6,.94,6,(112,12),12,z=.06),rp=(26,0,0),sp=(10,0,0),leg=dict(z=.26,y=.16,heel=0,k=(.05,.8,1))); LD=crouchd(.60,-.26,42,.14,8,-22,(82,12),10); SQ=crouchd(.54,-.22,40,.14,8,-22,(70,12),12); ST=tall(.13,8,1.008,0,(6,9),10,z=.012)
    base=flight('broad-jump',BJT,*BU,[(0,S0),(.10,S0),(BU[0],K1),((BU[0]+BU[1])/2,AIR),(BU[1],LD),(.35,SQ),(.375,SQ),(.50,ST),(.90,ST)],[(0,.62),(.10,.62),(BU[0],1.035,'up'),(BU[1],.70,'down'),(.35,.54),(.375,.54),(.50,1.008),(.90,1.008)])
    def f(u):
        u%=1.; p=settle(base(u)); a=ease_(min(1,max(0,(u-BU[0]+.06)/(BU[1]-BU[0]+.10)))) ; ft=min(1,max(0,(u-BU[0])/(BU[1]-BU[0]))); ft=ft*ft*(3-2*ft); 
        l,r,yl,yr=ladder((u-.52)/.37,5); m=ease_(min(1,max(0,(u-.52)/.37)))*.5+min(1,max(0,(u-.52)/.37))*.5; D=BJB-BJA
        zb=BJA+D*a-D*m; zl=BJA+D*ft-D*l; zr=BJA+D*ft-D*r; b=1. if .52<u<.89 else 0.
        p['pel']=(p['pel'][0],p['pel'][1]-.012*b*np.sin(np.pi*(u-.52)/.37),p['pel'][2]+zb)
        for sd,z,y in(('L',zl,yl),('R',zr,yr)): p['leg'+sd]=dict(p['leg'+sd],z=p['leg'+sd]['z']+z,y=p['leg'+sd]['y']+.055*y,heel=p['leg'+sd]['heel']+16*y)
        return p
    return f
BOOK['broad-jump'].mode='loop'; renew('broad-jump',bjf(),96); soft('broad-jump',.010)
# ================================================================ inchworm: fold, walk the hands out to a plank, walk them back, stand
_sh=look(PL_)[2]; WG=(_sh[IX['hdL']]-np.array([.235,.034,HZ]))[1:]      # from the middle of the palm to the wrist
def iwpose(m):
    """hands on average at m, legs straight, arms straight; m from .42 (folded) to 1.60 (plank)"""
    v=(m-.42)/1.18; LL=.9035; h=58*ease_(min(1,max(0,(v-.25)/.75))); F_=rig.foot('L',.10,0,5,h,0)[0]*[0,1,1]; be=rad(10+22*np.sin(np.pi*v**.9)-5*v); R_=.5395; S_=np.array([.034+WG[0]+R_*cos(be),m+WG[1]-R_*sin(be)]); cu=1-v
    def P(a,t): return dict(pel=(0,F_[1]+LL*cos(a),F_[2]+LL*sin(a)),rp=(t,0,0),sp=(30*cu,0,0),hd=(8-20*v,0,0),leg=dict(x=.10,z=0,yaw=5,y=0.,heel=h,k=(.05,.2,1)))
    def Y(x): X=rig.pose(settle(up(P(*x),arm=palm(.21,m,6,e=(.55,.2,-.9)))))[1]; return (X[IX['shL']]+X[IX['shR']])[1:]/2
    x=np.array([.05+1.05*v,150-70*v])
    for _ in range(12):
        y0=Y(x); r=S_-y0
        if np.abs(r).max()<2e-4: break
        J=np.stack([(Y(x+[1e-3,0])-y0)/1e-3,(Y(x+[0,.1])-y0)/.1],1); d=np.linalg.solve(J,r); x=x+np.clip(d,[-.12,-14],[.12,14])
    return P(*x)
def inch2(u):
    zA,zB,D=.42,1.60,1.18; A_=dict(pel=(0,1.012,.012),rp=(0,0,0),sp=(0,0,0),hd=(0,0,0),leg=dict(x=.10,z=0,yaw=5,y=0.,heel=0,k=(.05,.2,1))); a,b,c,d,e_,f_=.04,.15,.20,.46,.56,.82
    x=(u-c)/(d-c) if u<(d+e_)/2 else (f_-u)/(f_-e_); x=min(1,max(0,x)); l,r,yl,yr=ladder(x,7); m=(l+r)/2; w=min(1,max(0,x)); w=.5*w+.5*ease_(w); p=iwpose(zA+D*(.35*m+.65*w))
    if u<b or u>f_+.05: s=ease_(min(1,max(0,(u-a)/(b-a)))) if u<.5 else ease_(min(1,max(0,(.98-u)/(.98-f_-.05)))); M=up(mix(A_,p,.5),pel=(0,.965,-.10),rp=(58,0,0),sp=(24,0,0)); p=mix(mix(A_,M,min(1,s*2)),mix(M,p,max(0,s*2-1)),s) if 0 else mix(mix(A_,M,s),mix(M,p,s),s)
    for sd,z,y in(('L',l,yl),('R',r,yr)): q=palm(.19+.03*w,zA+D*z,6,.055*y,e=(.55,.2,-.9)); p['arm'+sd]=q if sd=='L' else mirror(q)
    return p
renew('inchworm',inch2,96); bothglide('inchworm',.875,(.98,FA(4,8,10)),(1.04,FA(4,8,10)),1.145,late=1.6); soft('inchworm',.012)
# ================================================================ Turkish get-up, step by step: elbow, hand, hips high, leg sweeps back to the knee, stand; and down the same way
def getup():
    HX,HZ_=-.50,-.24
    def bell(P,R,xl=.02,zl=0.,lean=False):
        if lean:      # the body leans over until the straight arm reaches the floor
            lo,hi=-80.,P['rp'][1]
            for _ in range(18):
                m=(lo+hi)/2; q=dict(P,rp=(P['rp'][0],m,P['rp'][2]),armR=R)
                if look(q)[0]['armR']>rch(6): hi=m
                else: lo=m
            P=dict(P,rp=(P['rp'][0],lo,P['rp'][2]),hd=(P['hd'][0],P['hd'][1]-.35*(lo-P['rp'][1]),P['hd'][2]))
        S_=rig.pose(settle({k:v for k,v in P.items() if k[:3]!='arm'}))[1][IX['shL']]; return up(P,armL=dict(g=(S_[0]+xl,S_[1]+.60,S_[2]+zl),lat=(1,0,-.15),e=(.6,-.3,.2),we=0,curl=.95),armR=R)
    hand=dict(g=(HX,.034,HZ_),lat=(-1,0,-.15),fd=(-.15,0,1),e=(-.3,.05,-1),curl=.06); LG=dict(x=.17,z=.44,yaw=8,y=0.,heel=0.,k=(.2,1,.35)); RG_=dict(x=.30,z=.88,yaw=20,y=0.,toe=60.,k=(-.2,1,.1))
    a=bell(dict(pel=(0,.112,0),rp=(-90,0,0),sp=(0,0,0),hd=(8,0,0),legL=LG,legR=RG_),dict(g=(-.60,.034,-.28),lat=(-.6,0,-.8),fd=(-.8,0,.6),e=(-.4,.6,.0),curl=.06))
    b=bell(dict(pel=(.0,.125,0),rp=(-48,-16,-14),sp=(22,-6,-16),hd=(6,0,20),legL=LG,legR=RG_),dict(g=(-.52,.034,-.20),lat=(-1,0,-.2),fd=(-.2,0,1),e=(-.4,-.6,-1),curl=.06))
    c=bell(dict(pel=(.0,.14,0),rp=(-22,-12,-14),sp=(10,-6,-14),hd=(4,0,20),legL=LG,legR=RG_),hand)
    c2=bell(dict(pel=(-.05,.33,.0),rp=(-8,-14,-12),sp=(4,-6,-10),hd=(2,4,18),legL=LG,legR=dict(x=.28,z=.80,yaw=18,y=.02,toe=34.,k=(-.3,1,.2))),hand,lean=True)
    c3=bell(dict(pel=(-.03,.53,-.10),rp=(16,-30,-4),sp=(4,-8,-4),hd=(-2,10,14),legL=LG,legR=dict(x=.27,z=.10,yaw=24,y=.12,heel=34.,k=(-.7,.05,1))),hand,lean=True)
    d=bell(dict(pel=(-.03,.555,-.10),rp=(24,-32,0),sp=(4,-8,0),hd=(-4,14,10),legL=dict(LG,k=(.25,.6,1)),legR=dict(x=.17,z=-.50,yaw=2,y=0.,heel=62.,k=(-.12,-.6,1))),hand,lean=True)
    e=bell(dict(pel=(0,.585,.0),rp=(4,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(LG,k=(.15,.4,1)),legR=dict(x=.12,z=-.50,yaw=2,y=0.,heel=62.,k=(-.05,-.6,1))),hand)
    f1=bell(dict(pel=(0,.86,.22),rp=(8,0,0),sp=(2,0,0),hd=(-2,0,0),legL=dict(LG,k=(.15,.4,1)),legR=dict(x=.12,z=-.20,yaw=4,y=.07,heel=48.,k=(-.05,.1,1))),hand)
    f=bell(dict(pel=(0,1.0,.40),rp=(2,0,0),sp=(0,0,0),hd=(0,0,0),legL=dict(x=.15,z=.42,yaw=8,y=0.,heel=0.,k=(.15,.4,1)),legR=dict(x=.13,z=.40,yaw=8,y=0.,heel=0.,k=(-.05,.4,1))),hand)
    return pflow((0,a),(.03,a),(.10,b),(.115,b),(.18,c),(.20,c),(.245,c2),(.285,c3),(.33,d),(.35,d),(.40,e),(.42,e),(.465,f1),(.51,f),(.56,f),(.605,f1),(.65,e),(.67,e),(.72,d),(.74,d),(.785,c3),(.825,c2),(.87,c),(.89,c),(.955,b),(.97,b))
renew('kettlebell-turkish-get-up',getup(),96); reach('kettlebell-turkish-get-up',6,'L',mode='flat'); glide('kettlebell-turkish-get-up','armR',.352,(.405,FA(8,10,16)),(.51,FA(4,9,10)),(.56,FA(4,9,10)),(.665,FA(8,10,16)),.718,soft=True,late=1.5); soft('kettlebell-turkish-get-up',.008)
# ================================================================ front crawl: catch, pull, push, then the elbow leads the arm forward over the water
def limbs(slug,limb,*k):
    """the limb runs through these joint poses once per loop: (moment, spec), smooth and closed"""
    glide(slug,limb,*k,(k[0][0]+1.,k[0][1]))
def ring(slugs,limb,*k):
    """like limbs, but one endless curve: no stop where the loop closes"""
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def build(e=e,f=f,memo=memo,sl=sl):
            if memo: return memo
            st=[state(Ex(sl,lambda u,d=(d(Ex(sl,f,(),mode='loop').solve(t%1.)) if callable(d) else d):{**{a:b for a,b in fin(f(u)).items() if a!=limb},limb:dict(d)},(),mode='loop'),t,limb) for t,d in k]; b=st[0]; V_=[vec(st[0],b)]
            for i in range(1,len(st)+1):      # each step is measured from the pose before it, so a full circle never flips
                x=st[i%len(st)]; V_.append(vec(x,st[i-1]))
            memo.update(st=st,T=[t for t,_ in k]+[k[0][0]+1.],D=V_[1:]); return memo
        def g(u,f=f,build=build):
            p=fin(f(u)); m=build(); T_=m['T']; n=len(T_)-1; x=T_[0]+(u-T_[0])%1.; i=0
            while i<n-1 and x>T_[i+1]: i+=1
            D=m['D']; h=[T_[j+1]-T_[j] for j in range(n)]; vel=lambda j:(D[(j-1)%n]/h[(j-1)%n]*h[j%n]+D[j%n]/h[j%n]*h[(j-1)%n])/(h[(j-1)%n]+h[j%n])
            s=(x-T_[i])/h[i]; v=(3*s*s-2*s**3)*D[i]+(s**3-2*s*s+s)*h[i]*vel(i)+(s**3-s*s)*h[i]*vel(i+1)
            q={a:b for a,b in p.get(limb,{}).items() if a in('curl','thumb','spread','cl','auto')}; q['J']=joints(v,m['st'][i]); p[limb]=q; return p
        e.f=g
def FP(ab,pl,pit,el,**k): return dict(fk=(ab,pl,0),pit=pit,el=el,**k)
def swim2(u):
    roll=30*np.sin(2*np.pi*(u+.03)); p=dict(pel=(0,.60,0),rp=(90,roll,0),sp=(-4,0,0),hd=(-6,0,-.55*roll))
    for sd,ph in(('L',0.),('R',.5)): k=np.sin(3*2*np.pi*(u+ph)); p['leg'+sd]=dict(fk=(-2+10*k,2,0),kn=9-7*k,an=-42)
    p['armL']=dict(curl=.08,thumb=.08); p['armR']=dict(curl=.08,thumb=.08); return p
BOOK['swimming'].f=swim2
from scipy.interpolate import CubicSpline
def around(t,Y): return CubicSpline(np.r_[t,t[0]+1.],np.vstack([Y,Y[:1]]),bc_type='periodic')
# where the hand is seen from its shoulder (out, up, forward), and which way the fingers point (0 forward, -90 down, -180 back)
_CR=np.array([(.00,.03,-.10,.555,-8),(.12,.03,-.27,.455,-42),(.25,-.01,-.485,.06,-86),(.38,.03,-.37,-.33,-128),(.50,.07,-.06,-.49,-160),(.60,.20,.03,-.35,-140),(.70,.29,-.01,-.03,-104),(.81,.21,.02,.29,-54),(.91,.09,-.02,.485,-18)]); _CP=around(_CR[:,0],_CR[:,1:])
def crawl(u):
    p=swim2(u); q=settle({k:v for k,v in p.items() if k[:3]!='arm'}); X=rig.pose(q)[1]
    for sd,sx,ph in(('L',1,0.),('R',-1,.5)): x,y,z,t=_CP((u+ph)%1.); f=np.array([0,sin(rad(t)),cos(rad(t))]); p['arm'+sd]=dict(g=X[IX['sh'+sd]]+np.array([sx*x,y,z]),lat=(sx*1.,0,0),fd=tuple(f),e=(sx*.55,1,.15),curl=.10,thumb=.08)
    return p
BOOK['swimming'].f=crawl
# ================================================================ halo: the bell circles the head, each elbow swings from low in front to high behind
_HP=np.array([(0.,.9,-.7,.25),(.125,1,-.8,-.1),(.25,1,-.65,-.15),(.375,1,-.15,.1),(.5,.95,.45,.4),(.625,.75,.8,.55),(.75,.45,.55,.9),(.875,.55,-.25,.85)]); _HQ=around(_HP[:,0],_HP[:,1:])
HLAT=1.
def halo2(u):
    P=stand(.15,10); q={k:v for k,v in P.items() if k!='arm'}; t=2*np.pi*u; C=np.array([.20*np.sin(t),1.650-.02*np.cos(t),.050+.225*np.cos(t)]); q['sp']=(0,0,0); q['hd']=(0,0,0)
    for sd,sx,ph in(('L',1,u),('R',-1,-u)): e=_HQ(ph%1.); q['arm'+sd]=dict(g=tuple(C+np.array([sx*.055,0,0])),lat=(0,HLAT,0),e=(sx*e[0],e[1],e[2]),we=0,curl=.9)
    q['kc']=tuple(C); return q
BOOK['kettlebell-halo'].f=halo2
# ================================================================ swings, cleans and snatches with one hand: the hand turns over once, close to the body
FREE=dict(fk=sw(10,24)[:2]+(0,),el=20,fp=1,curl=.3)
def topof(P,x=.02,z=.0,el=7):
    """where a hand is when the arm locks out overhead"""
    q=noarm(P); g=np.array([.24,2.1,.03])
    for _ in range(6): S_=look(dict(q,armL=dict(g=tuple(g),lat=(1,0,0),fd=(0,1,0),e=(1,-.2,.1),curl=.95)))[2]; s_=S_[IX['shL']]; w_=S_[IX['hdL']]; T=s_+nrm(np.array([x,1,z]))*rch(el)*(L1_+L2_); g=g+(T-w_)
    return tuple(g)
def one(P,g,th,e,flip=0.,la=(1,0,0),free=None):
    la=nrm(la); f=np.array([0,sin(rad(th)),cos(rad(th))]); return {**noarm(P),'armL':dict(g=tuple(g),lat=tuple(la),fd=tuple(f),e=e,we=0,curl=.95),'armR':free or FREE,'flip':flip}
KM=mix(KS0,KS1,.5); _OV=topof(KS2)
_SW=[(KS0,(.02,.53,-.13),-104,(.4,0,-.6),0.),(KM,(.03,.665,.15),-72,(.42,-.15,-.6),0.),(KS1,(.06,.785,.41),-54,(.45,-.2,-.6),0.)]
def snatch1(): 
    hp=(KS2,(.18,1.22,.33),-14,(.95,.15,-.75),0.); tu=(KS2,(.245,1.60,.37),30,(.95,-.45,-.45),.40); ov=(KS2,_OV,92,(1,-.2,.1),1.)
    return pflow(*[(t,one(*k)) for t,k in ((0,_SW[0]),(.04,_SW[0]),(.13,_SW[1]),(.21,_SW[2]),(.29,hp),(.355,tu),(.43,ov),(.56,ov),(.635,tu),(.70,hp),(.785,_SW[2]),(.87,_SW[1]),(.96,_SW[0]))])
renew('kettlebell-snatch',snatch1(),72); reach('kettlebell-snatch',6,'L',mode='cap'); soft('kettlebell-snatch',.008)
def cleanpress():
    RL=(.2,0,.98); up1=(KS2,(.185,1.12,.31),4,(.5,-.6,-.9),.45,(.8,0,.6)); rk=(KS2,(.150,1.440,.225),64,(.25,-1,-.1),1.,RL); md=(KS2,(.255,1.76,.235),84,(.6,-.7,.1),1.,(.75,0,.66)); ov=(KS2,_OV,92,(1,-.2,.1),1.)
    return pflow(*[(t,one(*k)) for t,k in ((0,_SW[0]),(.03,_SW[0]),(.11,_SW[1]),(.18,_SW[2]),(.25,up1),(.31,rk),(.40,rk),(.47,md),(.53,ov),(.61,ov),(.68,md),(.745,rk),(.78,rk),(.845,up1),(.905,_SW[2]),(.955,_SW[1]))])
renew('kettlebell-clean-and-press',cleanpress(),96); reach('kettlebell-clean-and-press',6,'L',mode='cap'); soft('kettlebell-clean-and-press',.008)
def barsnatch():
    A_=up(squat_(.585,-.215,52,.19,16,-26),hd=(-28,0,0)); M=hinge(.86,-.16,34,.19,16,hd=-16); K=hinge(.74,-.27,52,.19,16,hd=-24); T_=up(stand(.19,14),pel=(0,1.03,.02),leg=dict(heel=18)); D=squat_(.90,-.05,6,.20,16,-2,0); C=squat_(.80,-.10,10,.21,18,-4,0); U=up(stand(.20,14),pel=(0,1.0,.02)); fr=dict(FREE,fk=sw(-24,17)[:2]+(0,),el=20)
    k=[(0,(A_,(0,.225,.09),-82,(.4,0,-1))),(.04,(A_,(0,.225,.09),-82,(.4,0,-1))),(.115,(K,(.01,.42,.135),-83,(.45,.05,-1))),(.19,(M,(.02,.64,.135),-83,(.5,.1,-1))),(.29,(T_,(.06,1.06,.23),-66,(.7,.7,-1))),(.36,(D,(.14,1.46,.335),2,(.55,-.25,-1))),(.43,(C,topof(C,.0),86,(1,-.2,-.1))),(.50,(C,topof(C,.0),86,(1,-.2,-.1))),(.62,(U,topof(U,.0),88,(1,-.2,-.1))),(.72,(U,topof(U,.0),88,(1,-.2,-.1))),(.795,(D,(.14,1.50,.345),4,(.55,-.25,-1))),(.86,(U,(.08,1.03,.25),-66,(.7,.7,-1))),(.91,(M,(.02,.66,.14),-83,(.5,.1,-1))),(.955,(K,(.01,.42,.135),-83,(.45,.05,-1)))]
    return pflow(*[(t,{**one(*x,free=fr),'bar':tuple(x[1])}) for t,x in k])
renew('barbell-one-arm-snatch',barsnatch(),72); reach('barbell-one-arm-snatch',6,'L',mode='cap'); soft('barbell-one-arm-snatch',.008)
# ================================================================ repetitions
forward('front-raise cable-front-raise belt-squat sissy-squat')
def settled(slugs): rig.settled=set(slugs.split())      # the hand follows the forearm all the way (more rounds in the solver)
settled('landmine-romanian-deadlift upright-row cable-upright-row band-upright-row dumbbell-upright-row smith-upright-row cable-woodchop banded-woodchop preacher-curl cable-preacher-curl dumbbell-preacher-curl')
def seq(*k):
    """like pflow for a repetition: key poses at moments 0 to 1, one smooth curve, soft at both ends"""
    T_=[a for a,_ in k]; Lv=[dict(_leaves(p)) for _,p in k]; paths=[]; seen=set()
    for l in Lv:
        for q in l:
            if q not in seen: seen.add(q); paths.append(q)
    num=[q for q in paths if all(isinstance(l[q],(int,float,np.floating)) and not isinstance(l[q],bool) for l in Lv if q in l)]; other=[q for q in paths if q not in set(num)]; n=len(k); A=np.zeros((n,len(num)))
    for j,q in enumerate(num):
        have=[i for i in range(n) if q in Lv[i]]
        for i in range(n): A[i,j]=Lv[i][q] if i in have else ZERO[q[-1]] if q[-1] in ZERO else Lv[min(have,key=lambda h:abs(h-i))][q]
    C=PchipInterpolator(T_,A,axis=0)
    def f(s):
        s=min(1.,max(0.,s)); d={}
        for q,x in zip(num,C(s)): _put(d,q,float(x))
        i=max([a for a in range(n) if T_[a]<=s+1e-12] or [0])
        for q in other:
            l=next((Lv[a] for a in list(range(i,-1,-1))+list(range(i,n)) if q in Lv[a]),None)
            if l: _put(d,q,l[q])
        return _close(d)
    return f
from moves_over import HIPR
def pushpress():
    RL=(.2,0,.98); P0=stand(.15,12); DP=squat_(.905,-.03,3,.15,12,-2,0); UPP=up(stand(.15,12),pel=(0,1.035,.02),leg=dict(heel=20.)); g0=np.array([.150,1.440,.225])
    return seq((0,one(P0,g0,64,(.25,-1,-.1),1.,RL,HIPR)),(.17,one(DP,g0-[0,.107,.015],64,(.25,-1,-.1),1.,RL,HIPR)),(.36,one(UPP,(.205,1.62,.26),78,(.5,-.8,.02),1.,(.5,0,.85),HIPR)),(.60,one(P0,(.255,1.88,.17),88,(.8,-.5,.1),1.,(.85,0,.5),HIPR)),(.86,one(P0,_OV,92,(1,-.2,.1),1.,(1,0,0),HIPR)),(1.,one(P0,_OV,92,(1,-.2,.1),1.,(1,0,0),HIPR)))
soft('rowing chair-squat shrimp-squat weighted-shrimp-squat advanced-shrimp-squat toe-touch step-up barbell-step-up dumbbell-step-up step-down barbell-lunge dumbbell-forward-lunge forward-lunge dumbbell-contralateral-lunge deficit-reverse-lunge barbell-reverse-lunge dumbbell-reverse-lunge kettlebell-reverse-lunge reverse-lunge curtsy-lunge dumbbell-curtsy-lunge rocking-calf-raise hamstring-stretch push-press skierg explosive-push-up ring-row kettlebell-swing feet-elevated-pike-push-up tabletop-bridge kettlebell-windmill smith-upright-row landmine-romanian-deadlift dumbbell-romanian-deadlift ring-ab-rollout machine-triceps-extension cable-incline-triceps-extension sissy-squat reverse-grip-bench-press concentration-curl',.045,3)
renew('kettlebell-push-press',pushpress()); reach('kettlebell-push-press',6,'L',mode='cap')
glide('knee-to-chest-stretch','armL',0,.72,soft=(True,False)); glide('knee-to-chest-stretch','armR',0,.72,soft=(True,False))
# ================================================================ face pulls: elbows high and wide, hands end beside the ears
import moves_pull as MP_
def facehands(slug,g0,g1,l0,l1,f0,f1,e0=(.5,-1,.0),e1=(1,.12,-.42),chest=False):
    e=BOOK[slug]; f=e.f
    def g(s,f=f):
        p=fin(f(s)); _,RR,XX=look(noarm(p)); R=RR[IX['sp5']] if chest else I3; w=s*s*(3-2*s)*.35+s*.65
        for sd in 'LR': sx=sg(sd); m=np.array([sx,1,1]); v=lambda a,b,t:R@(np.array(mix(tuple(a),tuple(b),t))*m); S_=XX[IX['sh'+sd]]; a={} if g0 is None else dict(g=tuple(S_+v(g0,g1,s))); p['arm'+sd]=dict(dict(p['arm'+sd],**a),lat=tuple(nrm(v(l0,l1,w))),fd=tuple(nrm(v(f0,f1,w))),e=tuple(v(e0,e1,w)),curl=.95); p['arm'+sd].pop('we',None)
        return p
    e.f=g
for sl in('face-pull','banded-face-pull'): facehands(sl,(-.13,.12,.590),(.085,.225,.045),(0,-.85,.5),(-.12,-.15,1),(-.12,.45,.85),(-.38,.92,.12))
MP_.irow('ring-face-pull',rings=True,lat=(1,0,-.1),x=.28,e=(1,.35,-.2),th=(20,46),we=0,gap=.175); reach('ring-face-pull',6,how='toes'); facehands('ring-face-pull',None,None,(1,0,0),(1,0,0),(-.05,.62,.78),(-.34,.94,.08),chest=True); soft('face-pull banded-face-pull ring-face-pull',.03,3)
# ================================================================ straight legs where a person stands or lies straight
def legT(el): a_,b_=rig.leg['L']['l1'],rig.leg['L']['l2']; return float(np.sqrt(a_*a_+b_*b_+2*a_*b_*cos(rad(el)))/(a_+b_))
def lifted(p,d):
    p=dict(p); x=p['pel']; p['pel']=(x[0],x[1]+d,x[2])
    for k in('armL','armR'):
        if 'g' in p.get(k,{}): g=p[k]['g']; p[k]=dict(p[k],g=(g[0],g[1]+d,g[2]))
    for k in('bar','kc','pc'):
        if k in p: g=p[k]; p[k]=(g[0],g[1]+d,g[2])
    return p
def tallen(slugs,el=8,who='LR',pw=1.5,N=11):
    """the straightest moment of the legs becomes el degrees, the deepest stays as it is; everything the body carries comes along"""
    T=legT(el)
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def g(s,f=f,memo=memo):
            m=lambda i:max(i['leg'+k] for k in who)
            if 'l' not in memo: r=[m(look(fin(f(float(u))))[0]) for u in np.linspace(0,1,N)]; memo['l']=(min(r),max(r))
            lo,hi=memo['l']; p=fin(f(s)); r0=m(look(p)[0])
            if hi>=T or r0<=0: return p
            G_=r0+(T-hi)*(min(1,max(0,(r0-lo)/max(1e-6,hi-lo)))**pw if hi-lo>.004 else 1); a,ra=0.,r0; b=(G_-r0)*.919
            for _ in range(8):
                rb=m(look(lifted(p,b))[0])
                if abs(rb-G_)<1e-4 or abs(rb-ra)<1e-7: break
                a,b,ra=b,b+(G_-rb)*(b-a)/(rb-ra),rb; b=max(-.02,min(.25,b))
            return lifted(p,b)
        e.f=g
def feetout(slugs,el=4):
    """face up: the heels stand just far enough away for straight legs"""
    T=legT(el)
    for sl in slugs.split():
        e=BOOK[sl]; f=e.f; memo={}
        def mv(p,d): p=settle(p); return {**p,**{'leg'+k:dict(p['leg'+k],z=p['leg'+k]['z']+d) for k in 'LR'}}
        def g(s,f=f,memo=memo,mv=mv):
            if 'd' not in memo:
                lo,hi=0.,.25
                for _ in range(16):
                    c=(lo+hi)/2
                    if max(max(look(mv(f(float(u)),c))[0]['leg'+k] for k in 'LR') for u in np.linspace(0,1,9))<T: lo=c
                    else: hi=c
                memo['d']=lo
            return mv(f(s),memo['d'])
        e.f=g
feetout('inverted-row weighted-inverted-row wide-inverted-row incline-row ring-row ring-face-pull ring-bicep-curl reverse-plank',4)
tallen('heel-elevated-goblet-squat smith-machine-squat smith-hack-squat forward-lunge barbell-lunge reverse-lunge barbell-reverse-lunge deficit-reverse-lunge dumbbell-forward-lunge dumbbell-reverse-lunge kettlebell-reverse-lunge dumbbell-contralateral-lunge curtsy-lunge dumbbell-curtsy-lunge step-up barbell-step-up dumbbell-step-up walking-lunge dumbbell-walking-lunge sumo-deadlift kettlebell-swing bodyweight-single-leg-calf-raise bodyweight-calf-raise kettlebell-high-pull kettlebell-snatch kettlebell-clean-and-press barbell-one-arm-snatch kettlebell-lunge-pass-through chair-squat jumping-jack seal-jack step-jack squat-side-leg-lift marching heel-to-toe-walk standing-knee-to-elbow farmer-carry kettlebell-farmer-carry walking outdoor-walk treadmill-incline-walk skierg kettlebell-push-press push-press',8)
tallen('skater-squat shrimp-squat weighted-shrimp-squat advanced-shrimp-squat',10,'L'); tallen('sissy-squat bulgarian-split-squat barbell-single-leg-split-squat smith-machine-bulgarian-split-squat bodyweight-bulgarian-split-squat high-knees',12,'LR'); tallen('jump-rope pogo-hops',16); tallen('running outdoor-run butt-kicks',20); tallen('hiking outdoor-hike',14); tallen('side-hops',46)
from moves_calf import lpress,press45,LPB,SLED,lpg
BOOK['leg-press'].f=lambda s:lpress(-.125+1.125*s)
def lpcalf2(s):
    p=lpress(-.15); a=-16+44*s
    for sd,sx in(('L',1),('R',-1)): A_,R,_=p['leg'+sd]['f']; A_=np.array(A_); b=A_+R@(rig.J[IX['toL']]-rig.J[IX['ftL']]); Q=rot((1,0,0),rad(a)); R2=Q@R; p['leg'+sd]=dict(f=(tuple(b+Q@(A_-b)),R2,R),k=(sx*.15,1,.2))
    return p
BOOK['leg-press-calf-raise'].f=lpcalf2; BOOK['leg-press-calf-raise'].gear[1]=(fixed(tuple(press45(-.15)[0]+np.array([0,.13,.0]))),BOOK['leg-press-calf-raise'].gear[1][1])
tallen('bodyweight-squat deep-squat narrow-stance-squat squat front-squat barbell-bench-squat barbell-bench-front-squat overhead-squat zercher-squat barbell-hack-squat goblet-squat kettlebell-goblet-squat dumbbell-squat dumbbell-bench-squat kettlebell-front-squat landmine-squat banded-squat smith-machine-reverse-lunge lateral-lunge dumbbell-lateral-lunge assisted-squat weighted-sissy-squat deadlift rack-pull romanian-deadlift dumbbell-romanian-deadlift kettlebell-romanian-deadlift bodyweight-romanian-deadlift landmine-romanian-deadlift smith-machine-romanian-deadlift trap-bar-deadlift good-morning smith-good-morning cable-pull-through smith-reverse-calf-raise rocking-calf-raise overhead-press standing-dumbbell-press single-arm-dumbbell-shoulder-press kettlebell-two-arm-military-press kettlebell-one-arm-military-press kettlebell-arnold-press lateral-raise front-raise plate-front-raise upright-row dumbbell-upright-row smith-upright-row band-upright-row dumbbell-shrug shrug smith-shrug bicep-curl hammer-curl dumbbell-reverse-curl ez-bar-curl barbell-close-grip-curl wide-grip-barbell-curl reverse-curl drag-curl zottman-curl cross-body-hammer-curl band-biceps-curl cable-curl rope-hammer-curl single-arm-cable-curl tricep-pushdown reverse-grip-triceps-pushdown v-bar-pushdown rope-tricep-pushdown single-arm-cable-pushdown dumbbell-overhead-tricep-extension single-arm-dumbbell-tricep-extension cable-fly cable-front-raise cable-lateral-raise cable-rear-delt-fly cable-shrug cable-upright-row straight-arm-pulldown face-pull banded-face-pull band-pull-apart banded-overhead-pull-apart band-chest-fly band-reverse-fly handgrip dumbbell-side-bend kettlebell-halo arm-circles cross-body-shoulder-stretch kettlebell-shrug kettlebell-overhead-triceps-extension kettlebell-side-bend barbell-curl barbell-wide-military-press barbell-full-squat bodyweight-good-morning tibialis-raise wall-slide shoulder-rolls overhead-triceps-stretch standing-side-stretch wrist-flexor-stretch',10)
feetin('push-up negative-push-up wide-push-up diamond-push-up decline-push-up incline-push-up weighted-push-up explosive-push-up scapular-push-up pseudo-planche-push-up wall-push-up plank weighted-plank planche-lean high-plank plank-to-push-up plank-hip-dips body-saw staggered-push-up bodyweight-tricep-extension ring-chest-fly',5)
def heelslide2(u):
    k=np.sin(2*np.pi*u); p=MN_.sup(-90,2,4); p.pop('leg')
    for sd,sx,v in(('L',1,ease_(max(0,k))),('R',-1,ease_(max(0,-k)))): p['leg'+sd]=dict(x=.13,z=.44+.555*v,y=0.,toe=68*v,heel=0.,yaw=5,k=(sx*.08,1,.2))
    return MN_.ghold(p)
BOOK['heel-slides'].f=heelslide2
from moves_skill import hbridge
def hwalk2(u):
    """hips stay up, the heels walk out in small steps and back"""
    v=min(1,max(0,(u-.04)/.40)) if u<.5 else 1-min(1,max(0,(u-.56)/.40)); l,r,yl,yr=ladder(v,5); m=(l+r)/2*.4+v*.6; p=hbridge(.5,0,24-13*m); p.pop('leg')
    for sd,sx,q,y in(('L',1,l,yl),('R',-1,r,yr)): p['leg'+sd]=dict(x=.11,z=.46+.498*q,y=.035*y,yaw=4,toe=24,heel=0.,k=(sx*.05,1,.2))
    return p
renew('lying-hamstring-walkout',hwalk2,72); soft('lying-hamstring-walkout',.012); soft('heel-slides',.02)
def rdip2(s,top=6,bot=62): p=dict(MP_.rdip(s)); p['leg']=dict(p['leg'],kn=top+(bot-top)*s); return p
BOOK['ring-dip'].f=rdip2; reach('ring-dip',6,how='body'); BOOK['ring-support-hold'].f=lambda s:rdip2(.012*s,5,5); reach('ring-support-hold',4,how='body',mode='flat')
reach('face-pull banded-face-pull',9); reach('kettlebell-swing',10)
# ================================================================ last corners: one flowing pull, soft hand turns
def highpull():
    p1=(KS2,(.15,1.09,.365),-34,(.90,-.05,-.75),0.); hp=(KS2,(.205,1.365,.265),-4,(1,.32,-.45),0.)
    return pflow(*[(t,one(*k)) for t,k in ((0,_SW[0]),(.05,_SW[0]),(.165,_SW[1]),(.275,_SW[2]),(.355,p1),(.455,hp),(.545,hp),(.645,p1),(.725,_SW[2]),(.835,_SW[1]),(.95,_SW[0]))])
renew('kettlebell-high-pull',highpull(),72); reach('kettlebell-high-pull',6,'L',mode='cap'); tallen('kettlebell-high-pull',9); soft('kettlebell-high-pull',.012)
soft('ball-seated-curl ball-curl-leg-raised-alternating zottman-curl landmine-rotation hip-switch',.03); soft('kettlebell-lunge-pass-through',.025)
# ================================================================ ring face pull: the rings hang where straight arms reach them, so nothing has to be corrected on the way
MP_.irow('ring-face-pull',rings=True,lat=(1,0,-.1),x=.28,e=(1,.35,-.2),th=(20,46),we=0,gap=.175)
def ringup(slug,dy):
    f=BOOK[slug].f
    def g(s):
        p=fin(f(s)); p['rt']=p['rt']+dy
        for k in('armL','armR'): a=p[k]; g_=a['g']; p[k]=dict(a,g=(g_[0],g_[1]+dy,g_[2]))
        return p
    BOOK[slug].f=g
def ringfit(slug,el):
    lo,hi=-.10,.10; f=BOOK[slug].f
    for _ in range(14):
        m=(lo+hi)/2; BOOK[slug].f=f; ringup(slug,m); r=look(fin(BOOK[slug].f(0.)))[0]['armL']
        if r<rch(el): lo=m
        else: hi=m
ringfit('ring-face-pull',6); feetout('ring-face-pull',4); facehands('ring-face-pull',None,None,(1,0,0),(1,0,0),(-.05,.62,.78),(-.34,.94,.08),chest=True); soft('ring-face-pull',.03,3)
soft('pogo-hops jump-rope hiking outdoor-hike running outdoor-run butt-kicks high-knees marching farmer-carry kettlebell-farmer-carry treadmill-incline-walk walking outdoor-walk jumping-jack seal-jack jumping-lunge skater-hop side-hops',.02,3)
soft('step-up barbell-step-up dumbbell-step-up kettlebell-swing wall-walk knee-to-chest-stretch chair-squat',.025,3)
