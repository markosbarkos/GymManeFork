"""solves every movement once and keeps the result: python3 bake.py [slugs..]; two processes"""
import sys,os,io,contextlib,pickle,time; from here import HERE,TMP
with contextlib.redirect_stdout(io.StringIO()): from moves_end import *; from solve import R_of
from multiprocessing import Pool
N_=N; NB=len(rig.n); OUT=HERE+'/baked'; os.makedirs(OUT,exist_ok=True)
def even(P_,M):
    P_=np.asarray(P_,float); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P_,axis=0),axis=1))]; 
    if len(P_)==M: return P_
    t=np.linspace(0,d[-1],M); return np.stack([np.interp(t,d,P_[:,k]) for k in range(3)],1)
def near(TT,TW,RR,i):
    """the shared twist never jumps by a full turn from one key to the next"""
    for k,(t,ax,f) in TW.items():
        j=k[-1]; key=('sh' if k[:2] in('sh','sm') else 'th' if k[:2] in('th','hm') else 'fo')+j; T_=TT.setdefault(key,{})
        if i in T_: n=T_[i]
        else: n=0 if i-1 not in T_ else T_[i-1]+int(np.round((T_['t']-t)/(2*np.pi))); 
        if i not in T_: T_[i]=n if i-1 not in T_ else int(np.round((T_['t']-t)/(2*np.pi))); T_['t']=t+2*np.pi*T_[i]
        n=T_[i]
        if n: from_=IX[k]; RR[from_]=RR[from_]@rot(ax,2*np.pi*n*f)
BIG=[i for i,x in enumerate(rig.n) if not(x[0]=='f' and x[1:3].isdigit())]; PREC=45
def even_time(Q,K,lam=.8):
    """where along the solved grid each key lies, so that the joints turn at an even pace and elbows and knees do not snap when they get straight"""
    N=len(Q); x=np.linspace(0,1,N); u=(1-np.cos(np.pi*x))/2; q=Q[:,BIG]; d=2*np.arccos(np.clip(np.abs((q[1:]*q[:-1]).sum(-1)),0,1)); d=np.sort(d,axis=1)[:,-6:].mean(1)      # the few fastest bones
    if d.sum()<.15: return np.interp(np.linspace(0,1,K),u,x)
    du=np.diff(u); v=d/du; m=np.median(v)*6+1e-6; d=np.minimum(v,m)*du; A=np.r_[0,np.cumsum(d)]; A/=A[-1]; w=(1-lam)*u+lam*A; w=np.convolve(np.r_[2*w[0]-w[2:0:-1],w,2*w[-1]-w[-2:-4:-1]],np.array([1,4,6,4,1])/16,'valid'); w=(w-w[0])/(w[-1]-w[0]); return np.interp(np.linspace(0,1,K),w,x)
def pick(A,x,turn=False):
    """four-point curve through the solved grid"""
    N=len(A); y=np.clip(x,0,1)*(N-1); i=np.minimum(N-2,np.floor(y).astype(int)); f=(y-i).reshape((-1,)+(1,)*(A.ndim-1)); ix=[np.maximum(0,i-1),i,i+1,np.minimum(N-1,i+2)]; w=[-.5*f+f*f-.5*f**3,1-2.5*f*f+1.5*f**3,.5*f+2*f*f-1.5*f**3,-.5*f*f+.5*f**3]; P=[A[j] for j in ix]
    P[0]=np.where((i==0).reshape(f.shape),2*P[1]-P[2],P[0]) if not turn else P[0]; P[3]=np.where((i==N-2).reshape(f.shape),2*P[2]-P[1],P[3]) if not turn else P[3]; r=sum(a*b for a,b in zip(w,P))
    return r/np.linalg.norm(r,axis=-1,keepdims=True) if turn else r
_nm=[('L' if x[-1]=='R' else 'R').join([x[:-1],'']) if x[-1] in 'LR' and x[:-1]+('R' if x[-1]=='L' else 'L') in IX else x for x in rig.n]; SWAP=np.array([IX[x] for x in _nm]); MQ=np.array([1.,1,-1,-1]); MX=np.array([-1.,1,1]); MM=np.diag(MX)
def lerpq(a,b,w):
    s=np.sign((a*b).sum(-1,keepdims=True)); s[s==0]=1; r=a*(1-w)+b*s*w; return r/np.linalg.norm(r,axis=-1,keepdims=True)
def turned(Q,X,G_,U,meshes,K2=72):
    """two repetitions in one loop: first as it is, then the mirror image, joined where both are the same"""
    K=len(Q); u=np.arange(K2)/K2; s=(1-np.cos(4*np.pi*u))/2; Qm=Q[:,SWAP]*MQ; Xm=X[:,SWAP]*MX; w=np.maximum(0,1-np.linspace(0,1,K)/.14)[:,None,None]**2*.5
    gap=np.linalg.norm(X[0]-Xm[0],axis=1).max(); assert gap<.09,('not the same left and right at the start',round(float(gap),3))
    Q1,Q2=lerpq(Q,Qm,w),lerpq(Qm,Q,w); X1,X2=X*(1-w)+Xm*w,Xm*(1-w)+X*w; h=K2//2; q=np.concatenate([pick(Q1,s[:h],True),pick(Q2,s[h:],True)]); x=np.concatenate([pick(X1,s[:h]),pick(X2,s[h:])])
    for i in range(1,K2): g=np.sign((q[i]*q[i-1]).sum(1)); g[g==0]=1; q[i]*=g[:,None]
    out=[]
    for i,(R,t) in enumerate(G_):
        if np.ptp(t,axis=0).max()<1e-6 and np.ptp(R,axis=0).max()<1e-6: out.append((np.repeat(R[:1],K2,0),np.repeat(t[:1],K2,0))); continue
        j=min((k for k in range(len(G_)) if len(meshes[k].V)==len(meshes[i].V)),key=lambda k:np.linalg.norm(G_[k][1][0]*MX-t[0])); Rm=MM@G_[j][0]@MM; tm=G_[j][1]*MX
        a=np.stack([q_of(r) for r in R]); b=np.stack([q_of(r) for r in Rm]); 
        for v in (a,b):
            for k in range(1,K): v[k]*=1 if (v[k]*v[k-1]).sum()>=0 else -1
        ww=w[:,:,0]; a1,b1=lerpq(a,b,ww),lerpq(b,a,ww); t1,t2=t*(1-ww)+tm*ww,tm*(1-ww)+t*ww; b1=b1*(1 if (b1[0]*a1[0]).sum()>=0 else -1); qq=np.concatenate([pick(a1,s[:h],True),pick(b1,s[h:],True)]); out.append((np.stack([R_of(z) for z in qq]),np.concatenate([pick(t1,s[:h]),pick(t2,s[h:])])))
    return q,x,out,u
import touch as TC, handbook as HB, hands as HD, react as FR
_ARM={sd:np.array([x[-1]==sd and (x[:2] in('fa','fb','hd','em','wm') or x[0]=='f' and x[1:3].isdigit()) for x in rig.n]) for sd in 'LR'}; _OTH={sd:np.where(WW[:,_ARM[sd]].sum(1)<.35)[0] for sd in 'LR'}; _TB={sd:T[(WW[:,_ARM[sd]].sum(1)<.35)[T].all(1)] for sd in 'LR'}
FLOOR_=(np.array([[-9,0,-9],[9,0,-9],[-9,0,9],[9,0,9]],float),np.array([[0,2,1],[1,2,3]]))
def close(e,U,RS,X,G_,W_):
    """hands that hold something other than a round bar close on what is really there"""
    N=len(RS)
    for h,sd in enumerate('LR'):
        d=HB.H.get(e.slug,{}).get(sd)
        if not d or d['kind']!='touch': continue
        sx=1 if sd=='L' else -1; f=rig.fingers.h[sd]; j=IX['hd'+sd]; at=[0] if e.mode=='hold' else [N-1] if d.get('open') else sorted({int(round(x)) for x in np.linspace(0,N-1,1 if d.get('one') else 4 if d['still'] else 9)}); out=[]
        for i in at:
            F_=RS[i][j]@f['F']; wr=X[i,j]; far=lambda P:(P-wr)@F_*100; Q=[]; sn=np.sign(np.linalg.det(F_)); sp=lambda P,T_:(lambda o:TC.with_n(o[0],o[1]*sn))(TC.spread(P,T_))      # the right hand works as the mirror image of the left one: x to the little finger on both
            if 'gear' in d['on']:
                for g,z in zip(e.gear,G_): Q.append(sp(far(g[1].V@z[0][i].T+z[1][i]),g[1].T))
                for w in W_:
                    if w: P_=w[2][i]; Q.append(TC.with_n(far(P_))) if w[0]<.012 else None
            if 'body' in d['on']: P_,_=rig.skin(V,N_,WW,RS[i],X[i]); Q.append(sp(far(P_),_TB[sd]))
            if 'floor' in d['on']: gx=np.stack(np.meshgrid(np.linspace(-.3,.3,61),np.linspace(-.3,.3,61)),-1).reshape(-1,2); P_=np.c_[wr[0]+gx[:,0],np.zeros(len(gx)),wr[2]+gx[:,1]]; Q.append(TC.with_n(far(P_),np.tile(np.array([0,1.,0])@F_,(len(P_),1))))
            Q=np.vstack(Q) if Q else np.zeros((0,6)); keep=Q[:,2]>-3.5; Q=Q[keep]; st=d['start'] if np.ndim(d['start'][0]) else (d['start'],)*4; fi=TC.fingers(rig.fingers,Q,d['side'],st,d['most']); th,m=TC.thumb(rig.fingers,Q,fi,d['thumb'],reach=d['reach'],free=d['easy']); out.append(np.r_[fi,th])
        out=np.array(out); 
        if d.get('open'): a,b=d['open']; w=np.clip((np.asarray(U,float)-(a+(b-a)*.45))/((b-a)*.75),0,1); w=(w*w*(3-2*w))[:,None]; hp=d['rest']*(1-w)+out[0]*w
        elif d['still']: hp=np.tile(np.median(out,0),(N,1))
        else: hp=np.stack([np.interp(np.arange(N),at,out[:,k]) for k in range(21)],1); hp=binom(hp,6)
        for i in range(N): wearhand(sd,RS[i],X[i],hp[i])
def wearhand(sd,RR,XX,hp):
    """puts a hand shape into a solved moment"""
    j='hd'+sd; Rhd=RR[IX[j]]
    for f,Q in rig.fingers.turns(sd,hp).items():
        prev=j
        for k in range(1,4): n=f'f{f}{k}{sd}'; XX[IX[n]]=XX[IX[prev]]+RR[IX[prev]]@(rig.J[IX[n]]-rig.J[IX[prev]]); RR[IX[n]]=Rhd@Q[k-1]; prev=n
# movements where a joint hesitated halfway: how often the solved moments (34 thousandths of a second apart) are averaged with their neighbours
CALM={}
for _k,_n in ((7,'ring-tricep-extension cable-woodchop banded-woodchop cable-kickback'),(5,'barbell-seated-overhead-triceps-extension single-arm-dumbbell-tricep-extension kettlebell-swing self-resisted-curl barbell-rollout side-plank-rotation knee-to-chest-stretch'),(3,'cable-lying-close-grip-curl cable-pull-through assisted-pistol-squat thread-the-needle hindu-push-up childs-pose triceps-dip barbell-hack-squat skierg deadlift incline-row ring-row dumbbell-upright-row cable-upright-row lying-rear-lateral-raise doorway-row cross-body-shoulder-stretch toe-touch')):
    for _s in _n.split(): CALM[_s]=_k
def binom(A,m):
    A=np.asarray(A,float)
    for _ in range(m): B=np.concatenate([2*A[:1]-A[2:0:-1],A,2*A[-1:]-A[-2:-4:-1]]); A=(B[:-4]+4*B[1:-3]+6*B[2:-2]+4*B[3:-1]+B[4:])/16
    return A
_KID=[None]*len(rig.n)
def kin(Q,X):
    """the places of all joints again from the turns and the place of the hips, bones as long as before"""
    from pack_tree import par,OFF
    Y=X.copy()
    for i in range(len(Q)):
        R=[R_of(q) for q in Q[i]]
        for j in range(1,NB): Y[i,j]=Y[i,par[j]]+R[par[j]]@OFF[j]
    return Y
def calm(e,m,Q,X,G_,W_):
    """averages the turns of the joints, then puts the hips where the hands or feet that stood still stay still"""
    Q1=binom(Q,m); Q1/=np.linalg.norm(Q1,axis=-1,keepdims=True); X1=X.copy(); X1[:,0]=binom(X[:,0],m); X1=kin(Q1,X1)
    still=[IX[n] for n in('ftL','ftR','hdL','hdR') if np.ptp(X[:,IX[n]],axis=0).max()<.004]
    if still: X1+=(X[:,still]-X1[:,still]).mean(1)[:,None]
    G1=[]
    for R,t in G_:
        q=np.stack([q_of(a) for a in R])
        for i in range(1,len(q)): q[i]*=1 if (q[i]*q[i-1]).sum()>=0 else -1
        a=binom(q,m); a/=np.linalg.norm(a,axis=-1,keepdims=True); t1=binom(t,m)
        # what a hand carries goes with that hand
        for h in('hdL','hdR'):
            j=IX[h]; rel=np.stack([R_of(Q[i,j]).T@(t[i]-X[i,j]) for i in range(len(t))])
            if np.ptp(t,axis=0).max()>.02 and np.ptp(rel,axis=0).max()<.012: t1=np.stack([X1[i,j]+R_of(Q1[i,j])@rel[i] for i in range(len(t))]); break
        G1.append([np.stack([R_of(v) for v in a]),t1])
    return Q1,X1,G1,[(r,binom(p,m)) for r,p in W_]
def bake(n):
    e=BOOK[n]; loop=e.mode=='loop'; rep_=e.mode=='rep'; K=getattr(e,'keys',48) if loop else 9 if e.mode=='hold' else 33; N=PREC if rep_ else K; U=np.arange(K)/K if loop else (1-np.cos(np.pi*np.linspace(0,1,N)))/2 if rep_ else np.linspace(0,1,K); Q=np.zeros((N,NB,4)); X=np.zeros((N,NB,3)); G_=[[np.zeros((N,3,3)),np.zeros((N,3))] for _ in e.gear]; W_=[None]*len(e.links); TT={}; RS=[]; CU=[]
    mode=e.mode
    try:
        for i,u in enumerate(U):
            c=e.solve(float(u)); TW=dict(rig.tw); near(TT,TW,c.RR,i); RS.append(np.array(c.RR)); X[i]=c.XX; CU.append([(float(a.get('curl',.25)),float(a.get('thumb',a.get('curl',.25)))) for a in (c.p.get('armL',{}),c.p.get('armR',{}))])
            for g,(h,_) in zip(G_,e.gear): R,t=h(c); g[0][i]=R; g[1][i]=t
            for j,(r,tn,fn) in enumerate(e.links):
                P_=np.asarray(fn(c),float); 
                if W_[j] is None: W_[j]=(r,len(P_),[])
                W_[j][2].append(P_)
        close(e,U,RS,X,G_,W_); Q[:]=[[q_of(R) for R in RR] for RR in RS]
        for i in range(1,N): s=np.sign((Q[i]*Q[i-1]).sum(1)); s[s==0]=1; Q[i]*=s[:,None]
        W_=[(r,np.stack([even(p,m) for p in ps])) for r,m,ps in W_]
        if e.slug in CALM and rep_ and os.environ.get('CALM'): Q,X,G_,W_=calm(e,CALM[e.slug],Q,X,G_,W_)
        if rep_:
            x=even_time(Q,K); Q=pick(Q,x,True); X=pick(X,x); W_=[(r,pick(p,x)) for r,p in W_]; Z=[]
            for R,t in G_:
                q=np.stack([q_of(a) for a in R])
                for i in range(1,N): q[i]*=1 if (q[i]*q[i-1]).sum()>=0 else -1
                Z.append((np.stack([R_of(a) for a in pick(q,x,True)]),pick(t,x)))
            G_=Z; U=(1-np.cos(np.pi*x))/2
            if getattr(e,'both',0): Q,X,G_,U=turned(Q,X,G_,U,[g for _,g in e.gear]); assert not W_; mode='loop'
        d=dict(slug=n,mode=mode,cam=e.cam,size=e.size,U=U,Q=Q,X=X,gear=[(id(g[1]),*a) for g,a in zip(e.gear,G_)],mesh=[g for _,g in e.gear],wires=W_,curl=np.array(CU)); FR.react(d); pickle.dump(d,open(f'{OUT}/{n}.pkl','wb')); return None
    except Exception as x: return (n,repr(x))
if __name__=='__main__':
    names=sys.argv[1:] or [k for k in BOOK if k[0]!='_']; t=time.time()
    with Pool(2) as p: r=[x for x in p.imap_unordered(bake,names,chunksize=4) if x]
    print(len(names),'baked in',round(time.time()-t),'s; errors',r)
