"""react.py [slugs] : fingers that answer to the load. Works on the solved movements (baked/*.pkl): reads the shape of each hand at every key, finds out how hard the fingers have to hold there
(which way the load pulls in the hand, how far it is from elbow and shoulder), and lets them tighten, ease, press into the floor or relax in the air. bake.py calls react(d) as its last step"""
import sys,os,io,contextlib,pickle; from here import HERE,TMP
from stage import *
from solve import R_of
import hands as HD, handbook as HB, tempo as TM
from math import radians as rad, degrees as deg
def ease1(a,b,x): t=np.clip((np.asarray(x,float)-a)/(b-a),0,1); return t*t*(3-2*t)
FB=(2,3,4,5)
GRIPS=HERE+'/data/hands.pkl'
def grips():
    """what every hand does. All movements have to be loaded for that, so it is kept in a file until something changes"""
    import glob
    new=max(os.path.getmtime(f) for f in glob.glob(HERE+'/moves_*.py')+[HERE+'/handbook.py',HERE+'/grasps.py'])
    if not os.path.exists(GRIPS) or os.path.getmtime(GRIPS)<new:
        with contextlib.redirect_stdout(io.StringIO()): import moves_end
        pickle.dump(HB.H,open(GRIPS+'.part','wb')); os.replace(GRIPS+'.part',GRIPS)
    HB.H.update(pickle.load(open(GRIPS,'rb')))
def read_hp(sd,RR):
    """the 21 numbers of a hand from the solved turns: (K,joints,3,3) -> (K,21)"""
    h=rig.fingers.h[sd]; f,lat,m=h['f'],h['lat'],h['m']; Rh=RR[:,IX['hd'+sd]]; out=np.zeros((len(RR),21)); C=lambda k,j:np.einsum('kba,kbc->kac',Rh,RR[:,IX[f'f{k}{j+1}{sd}']])@h['fr'][k][j]
    for i,k in enumerate(FB):
        A=[C(k,j) for j in range(3)]; ax=A[0][:,:,1]; d0=np.cross(m,ax); d0/=np.linalg.norm(d0,axis=1,keepdims=True); al=np.arctan2(d0@lat,d0@f); t=[np.arctan2(A[j][:,:,0]@m,(A[j][:,:,0]*d0).sum(1)) for j in range(3)]; t=np.stack(t,1); t=np.where(t<-1.2,t+2*np.pi,t); out[:,4*i]=np.degrees(al); out[:,4*i+1]=np.degrees(t[:,0]); out[:,4*i+2]=np.degrees(t[:,1]-t[:,0]); out[:,4*i+3]=np.degrees(t[:,2]-t[:,1])
    A=[C(1,j) for j in range(3)]; t1=A[0][:,:,0]; ax=A[0][:,:,1]; e=np.cross(ax,t1); el=np.arcsin(np.clip(t1@m,-1,1)); az=np.arctan2(-(t1@lat),t1@f); v=lat-.18*m; e0=v-t1*(t1@v)[:,None]; e0/=np.linalg.norm(e0,axis=1,keepdims=True); q=np.cross(t1,e0); q=np.where((q@m)[:,None]<0,q,-q); ro=np.arctan2((e*q).sum(1),(e*e0).sum(1)); b=[np.arctan2((A[j][:,:,0]*e).sum(1),(A[j][:,:,0]*t1).sum(1)) for j in(1,2)]
    out[:,16]=np.degrees(az); out[:,17]=np.degrees(el); out[:,18]=np.degrees(ro); out[:,19]=np.degrees(b[0]); out[:,20]=np.degrees(b[1]-b[0]); return out
def smooth(A,m,loop):
    A=np.asarray(A,float)
    for _ in range(m):
        if loop: B=np.concatenate([A[-2:],A,A[:2]])
        elif len(A)<4: return A
        else: B=np.concatenate([A[2:0:-1],A,A[-2:-4:-1]])
        A=(B[:-4]+4*B[1:-3]+6*B[2:-2]+4*B[3:-1]+B[4:])/16
    return A
MACH=set('machine-chest-press incline-chest-press-machine decline-chest-press-machine machine-shoulder-press machine-row machine-biceps-curl machine-triceps-extension machine-lateral-raise pec-deck reverse-pec-deck assault-bike elliptical vertical-climber skierg swim-bench'.split())
STEADY=set('leg-extension seated-leg-curl leg-curl leg-press leg-press-calf-raise hip-abduction-machine hip-adduction-machine hack-squat standing-calf-raise seated-calf-raise machine-glute-kickback reverse-hyperextension donkey-calf-raise weighted-donkey-calf-raise standing-leg-kickback standing-side-leg-lift cable-standing-hip-abduction cable-standing-hip-adduction cycling outdoor-cycling stair-climber barbell-glute-bridge hip-thrust smith-machine-hip-thrust'.split())
# how the closed hand eases when little is asked of it (degrees): sideways, knuckle, middle joint, end joint for index, middle, ring, little; thumb: away in the plane, away in front, turned in, knuckle, end joint
OPEN=np.array([-1.,3.,10.,9., 0.,3.,11.,9., 1.,5.,16.,12., 3.,8.,20.,14.,  4.,0.,0.,-6.,-12.])
# pressing into a floor: the middle joints rise, the fingertips stay down
CLAW=np.array([-1.8,-6.5,18.,-9., 0.,-7.,19.,-9., 1.2,-6.5,18.,-9., 3.5,-6.,17.,-9.,  4.,0.,0.,6.,-10.])
# a fist that is not clenched
EASY=np.array([0.,7.,11.,10., 0.,6.,10.,10., 0.,7.,12.,11., 0.,9.,14.,12.,  -5.,-4.,0.,4.,6.])
def gearof(d,g):
    """the piece a hand holds: index, and whether it stands still, goes with the hand, or neither"""
    best=(.075,None)
    for i,(m,(_,R,t)) in enumerate(zip(d['mesh'],d['gear'])):
        k=len(g)//2; P=m.V@R[k].T+t[k]; q=np.linalg.norm(P-g[k],axis=1).min()
        if len(m.V)<400 and q>.02:      # long bars have few points
            A,B=P[m.T[:,0]],P[m.T[:,1]]; w=np.linspace(0,1,9)[:,None,None]; q=min(q,np.linalg.norm(A+(B-A)*w-g[k],axis=2).min())
        if q<best[0]: best=(q,i)
    if best[1] is None: return None,'none'
    _,R,t=d['gear'][best[1]]; still=np.ptp(t,axis=0).max()<.006 and np.abs(R-R[:1]).max()<.02; rel=np.einsum('kba,kb->ka',R,g-t); return best[1],'still' if still else 'goes' if np.ptp(rel,axis=0).max()<.03 else 'slides'
def pull(d,slug,sd,g):
    """which way the load pulls on the hand at every key (unit vectors), and how much it matters"""
    K=len(g); up=np.tile([0,1.,0],(K,1)); i,how=gearof(d,g); best=None
    for r,P in d['wires']:
        for end,nxt in((0,1),(-1,-2)):
            q=np.linalg.norm(P[:,end]-g,axis=1).max()
            if q<.24 and (best is None or q<best[0]):
                L=np.linalg.norm(np.diff(P[0],axis=0),axis=1); far=P[:,-1 if end==0 else 0] if L.sum()<.5 else P[:,min(len(L),max(1,int(len(L)*.3))) if end==0 else -1-min(len(L),max(1,int(len(L)*.3)))]; best=(q,far-P[:,end])
    if best is not None: v=best[1]; return v/np.maximum(1e-6,np.linalg.norm(v,axis=1,keepdims=True)),1.
    if slug in STEADY: return -up,.25
    if slug in MACH:
        v=np.gradient(g,axis=0) if d['mode']=='loop' else np.tile(g[-1]-g[0],(K,1)); return -v/np.maximum(1e-3,np.linalg.norm(v,axis=1,keepdims=True)),.8
    if how=='still' or i is None and np.ptp(g,axis=0).max()<.006: return up,1.
    return -up,1.
def tension(d,slug,sd,X,g,Rh):
    """how hard the fingers hold at every key, 0 to 1"""
    F,w=pull(d,slug,sd,g); h=rig.fingers.h[sd]; f=Rh@h['f']; m=Rh@h['m']; a=(F*f).sum(1); b=(F*m).sum(1); D=np.clip(.10+.85*np.maximum(0,a)+.55*np.maximum(0,b),0,1)
    E_,S_,W_=X[:,IX['fa'+sd]],X[:,IX['sh'+sd]],X[:,IX['hd'+sd]]; el=np.linalg.norm(np.cross(W_-E_,F),axis=1)/.27; sh=np.linalg.norm(np.cross(W_-S_,F),axis=1)/.58; bent=np.clip(1.5*(1-np.linalg.norm(W_-S_,axis=1)/(rig.arm[sd]['l1']+rig.arm[sd]['l2'])),0,1); far=np.clip(np.linalg.norm((g-X[:,0])[:,[0,2]],axis=1)/.5,0,1)*np.abs(F[:,1]); T_=np.clip(.72*D+.26*np.maximum(el*.9,sh)+.18*bent+.12*far,0,1)*w+.30*(1-w); return T_
def lifted(g,sd,Rh,loop):
    """how far a flat hand is off what it lies on"""
    m=Rh@rig.fingers.h[sd]['m']; y=g[:,1]; low=y<y.min()+.004; k=np.where(low)[0][0]
    if abs(m[k][1])>.6: return y-y.min()
    d=np.linalg.norm(np.diff(g,axis=0),axis=1); i=np.argmin(np.convolve(np.r_[d,d[:1]] if loop else np.r_[d,d[-1:]],np.ones(3),'same')); return np.abs((g-g[i])@m[i])
def clock(slug,mode,K):
    """when every key is shown, in seconds, and how long a loop takes (0: it goes there and back)"""
    T=TM.of(slug,mode)[0]
    if mode in('loop','hold'): return np.arange(K)/K*T,T
    return T/2*np.arccos(np.clip(1-2*np.linspace(0,1,K),-1,1))/np.pi,0.
def calm(w,t,T,sec):
    """goes up from 0 to 1 in `sec` seconds at the fastest, and is on time wherever it has to be 0"""
    d=np.abs(t[:,None]-t[None]); d=np.minimum(d,T-d) if T else d; return (w[None]+d/sec).min(1).clip(0,1)
def widen(v,least,lo=0.,hi=1.):
    """a change that is there but hardly to be seen is made big enough to be seen"""
    r=np.ptp(v)
    if r<.02: return v
    if r<least: v=v.mean()+(v-v.mean())*least/r
    return v-max(0,v.max()-hi)+max(0,lo-v.min())
def grade(t):
    """a grip that carries a lot stays closed all the time, an easy one may open and close"""
    m=float(t.mean()); return np.clip(widen(t,float(np.clip(.75*(1.05-m),.22,.45)),float(np.clip(1.6*m-.65,.05,.7)),1.),0,1)
def react(d,names=None):
    """changes the fingers of a solved movement in place; the shapes before it are kept in d['hp0']"""
    slug=d['slug']; rig.cur=slug; loop=d['mode']=='loop'; hold=d['mode']=='hold'; Q,X=d['Q'],d['X']; K=len(Q); RR=np.stack([[R_of(q) for q in Q[i]] for i in range(K)]); d.setdefault('hp0',{}); d['tense']={}
    for h,sd in enumerate('LR'):
        hp=d['hp0'].get(sd)
        if hp is None: hp=d['hp0'][sd]=read_hp(sd,RR)
        cu=np.asarray(d['curl'],float)[:,h]; a=dict(curl=float(np.median(cu[:,0])),thumb=float(np.median(cu[:,1]))); x=HB.H.get(slug,{}).get(sd); 
        if x is None: x=HB.BAR if a['curl']>=.79 else None
        own=x.get('own') if x else None
        if own in(1,'held'): continue      # a grip that was made for this movement
        kind=x['kind'] if x else 'flat' if np.abs(hp[:,[2,6,10]]).max()<9 else 'free'
        j=IX['hd'+sd]; Rh=RR[:,j]; at=x.get('at') if x and x['kind']=='touch' else None
        try: gp=rig.gpt(sd,dict(a)) if kind!='flat' else rig.fingers.h[sd]['W']+rig.fingers.h[sd]['F']@np.array([0,.095,.03])
        except Exception: gp=rig.gpt(sd,.95)
        g=X[:,j]+Rh@(gp-rig.J[j]); u=np.arange(K)/K if loop else np.linspace(0,1,K); new=hp.copy()
        if own=='fist':
            E_=X[:,IX['fa'+sd]]; bend=np.linalg.norm(X[:,j]-X[:,IX['sh'+sd]],axis=1); t=smooth(widen(ease1(.42,.56,bend),.0),1 if K>12 else 0,loop); t=np.clip(t,0,1); new=hp-EASY*(1-t)[:,None]; d['tense'][sd]=t
        elif kind=='bar' and cu[:,0].max()>=.79:
            t=smooth(tension(d,slug,sd,X,g,Rh),2 if K>12 else 0,loop)
            if hold: t=t+.10*np.sin(2*np.pi*u)*(0 if K<4 else 1)
            t=grade(t); k=1-ease1(.0,1.,t); shut=ease1(.60,.79,np.interp(np.linspace(0,1,K),np.linspace(0,1,len(cu)),cu[:,0])); o=np.tile(OPEN,(K,1)); 
            if x and x.get('thumb')=='hook': o[:,16:]*=.25
            new=hp-o*(k*shut)[:,None]; d['tense'][sd]=t
        elif kind=='flat':
            up_=lifted(g,sd,Rh,loop); w=ease1(.012,.075,up_); tk,TT=clock(slug,d['mode'],K); sec=float(np.clip(.06*(TT or 2*tk[-1]),.18,.45)); firm=calm(1-w,tk,TT,sec*.5); w=calm(w,tk,TT,sec); w=w*w*(3-2*w); F=np.tile([0,1.,0],(K,1)); E_,S_,W_=X[:,IX['fa'+sd]],X[:,IX['sh'+sd]],X[:,j]; m=Rh@rig.fingers.h[sd]['m']; F=np.where(np.abs(m[:,1:2])>.5,F,-m)
            el=np.linalg.norm(np.cross(W_-E_,F),axis=1)/.27; sh=np.linalg.norm(np.cross(W_-S_,F),axis=1)/.58; t=smooth(np.clip(.25+.9*np.maximum(el*.8,sh),0,1),2 if K>12 else 0,loop)
            if hold: t=t+.22*np.sin(2*np.pi*u)
            t=np.clip(widen(t,.55,.0,1.),0,1)*firm; rel=HD.curled(.22,.24); new=hp+CLAW*(t*.85)[:,None]; new=new*(1-w[:,None])+rel*w[:,None]; d['tense'][sd]=t
        elif kind=='free':
            wy=X[:,j]-X[:,IX['fa'+sd]]; wy=wy[:,1]/np.maximum(1e-6,np.linalg.norm(wy,axis=1)); E_=X[:,IX['fa'+sd]]; uu=E_-X[:,IX['sh'+sd]]; bend=np.degrees(np.arccos(np.clip((uu*(X[:,j]-E_)).sum(1)/np.maximum(1e-6,np.linalg.norm(uu,axis=1)*np.linalg.norm(X[:,j]-E_,axis=1)),-1,1)))
            t=smooth(.5-.38*wy+.30*np.clip(bend/110,0,1)-.15,2 if K>12 else 0,loop)
            if hold: t=t+.12*np.sin(2*np.pi*u)
            t=np.clip(widen(t,.35,.0,1.),0,1); c=a['curl']; amp=.13 if c<.55 else .10; dc=(t-.5)*2*amp; lo=max(0.,c); 
            base=HD.curled(min(1,max(0,c)),min(1,max(0,a['thumb']))); new=hp+np.stack([HD.curled(min(1,max(0,c+v)),min(1,max(0,a['thumb']+v*.8)))-base for v in dc]); d['tense'][sd]=t
        elif kind=='touch':
            t=smooth(tension(d,slug,sd,X,g,Rh),2 if K>12 else 0,loop); t=np.clip(widen(t,.4,.1,1.),0,1); on=x.get('on','gear'); amp=.45 if on=='gear' else .0; new=hp-OPEN*((1-t)*amp)[:,None]; d['tense'][sd]=t
        new=np.clip(new,np.minimum(HD.LOW,hp.min(0)),np.maximum(HD.HIGH,hp.max(0)))
        for i in range(K):
            Rhd=RR[i,j]
            for f,q in rig.fingers.turns(sd,new[i]).items():
                prev=j
                for k in range(1,4): n=IX[f'f{f}{k}{sd}']; X[i,n]=X[i,prev]+RR[i,prev]@(rig.J[n]-rig.J[prev]); RR[i,n]=Rhd@q[k-1]; Q[i,n]=q_of(RR[i,n]); prev=n
    for i in range(1,K): s=np.sign((Q[i]*Q[i-1]).sum(1)); s[s==0]=1; Q[i]*=s[:,None]
    return d
B=HERE+'/baked/'
def one(n):
    d=pickle.load(open(f'{B}{n}.pkl','rb')); react(d); tmp=f'{B}{n}.part'; pickle.dump(d,open(tmp,'wb')); os.replace(tmp,f'{B}{n}.pkl'); return n,{k:(round(float(v.min()),2),round(float(v.max()),2)) for k,v in d['tense'].items()}
if __name__=='__main__':
    grips(); L=sys.argv[1:] or [l.strip() for l in open(HERE+'/data/use.txt')]; from multiprocessing import Pool
    with Pool(2) as p: R=p.map(one,L,chunksize=4)
    for n,t in R[:40]: print(n,t)
    print(len(R),'movements')
