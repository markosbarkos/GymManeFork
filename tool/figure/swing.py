"""swing.py [slugs] : for every arm that reaches for something, the way the elbow should point so that shoulder, forearm and wrist stay inside what a healthy arm does. Writes swing.pkl (degrees around the line from shoulder to hand, over the movement) and prints what is left"""
import sys,os,io,contextlib,pickle,time as TM; from here import HERE,TMP; os.environ['NOSWING']='1'
with contextlib.redirect_stdout(io.StringIO()): from moves_end import *
from multiprocessing import Pool
import handbook as HB
from arms import *; from arms import D_
GRID=np.arange(-132,133,8.)
import collide as CO, stage as _st; from inside import sink,gap
from clear import held
_T1=np.array([.45,.60,.75,.90]); _R1=np.array([.047,.046,.045,.044]); _T2=np.array([.04,.20,.36,.52,.68,.84]); _R2=np.array([.044,.044,.041,.036,.031,.027])
def bump(Sf,Q):
    """arms as round bars (rows: shoulder, elbow, wrist): how much they go into the surfaces"""
    S,E,W=Q[:,0],Q[:,1],Q[:,2]; A=np.concatenate([S[:,None]+(E-S)[:,None]*_T1[None,:,None],E[:,None]+(W-E)[:,None]*_T2[None,:,None]],1); r=np.r_[_R1,_R2]; K,M_=A.shape[:2]; P=A.reshape(-1,3); x=np.zeros(K*M_)
    for V_,T_ in Sf: d=gap(P,V_,T_,.075); i,_=sink(P,V_,T_); q=np.where(i>0,i,-d); x=np.maximum(x,np.tile(r,K)+q)
    x=np.maximum(0,x.reshape(K,M_)*100-1.0); return np.minimum(60.,(x**2*1.4).sum(1))
# elbows that rest on the floor, a pad or a thigh stay where they are
REST=set('plank body-saw plank-hip-dips weighted-plank knee-plank dolphin-push-up spiderman-plank plank-to-push-up plank-leg-lift plank-arm-reach preacher-curl dumbbell-preacher-curl dumbbell-hammer-preacher-curl dumbbell-alternate-preacher-curl dumbbell-alternate-hammer-preacher-curl dumbbell-one-arm-preacher-curl cable-preacher-curl machine-biceps-curl concentration-curl barbell-concentration-curl cable-kneeling-concentration-extension wrist-curl wrist-extension donkey-calf-raise weighted-donkey-calf-raise machine-triceps-extension cobra-stretch'.split())|{(n,'L') for n in 'side-plank side-plank-hip-dip side-plank-leg-lift side-plank-rotation knee-side-plank copenhagen-plank'.split()}
def rests(n,sd): return n in REST or (n,sd) in REST
def moments(e,n):
    U=np.arange(n)/n if e.mode=='loop' else np.linspace(0,1,n); r=[]
    try: HE=held(e)
    except Exception: HE=[(1,1)]*len(e.gear)
    for u in U:
        rig.cur=e.slug; p=settle(e.f(float(u))); o=OFFS.get(e.slug); 
        if o is not None: p=aside(p,*offat(o,u,e.mode=='loop'))
        RR,XX=rig.pose(p); c=_st.Ctx(p,RR,XX); c.info=dict(rig.info); P_=np.ascontiguousarray(rig.skin(V,N,WW,RR,XX)[0]); G_=[]
        for (h,g),(a,b) in zip(e.gear,HE):
            if a or b: continue
            R,o=h(c); G_.append((np.asarray(g.V,float)@np.asarray(R,float).T+np.asarray(o,float),np.ascontiguousarray(np.asarray(g.T),np.int32)))
        r.append((p,RR[IX['sp5']].copy(),XX[IX['sp5']].copy(),{k:XX[IX['cl'+k]].copy() for k in 'LR'},XX.copy(),P_,G_))
    return U,r
def path(C,loop,lam=.010):
    """the smoothest cheap way through the table of costs (moments x angles)"""
    N,K=C.shape; tr=lam*((GRID[:,None]-GRID[None])/8)**2*4
    def run(s):
        A=C[0]+(0 if s is None else np.where(np.arange(K)==s,0,1e6)); B=[]
        for i in range(1,N): t=A[:,None]+tr; b=t.argmin(0); A=t[b,np.arange(K)]+C[i]; B.append(b)
        if s is not None: A=A+tr[:,s]
        k=int(A.argmin()); v=float(A[k]); P=[k]
        for b in B[::-1]: k=int(b[k]); P.append(k)
        return v,P[::-1]
    if not loop: return run(None)
    v,P=run(None); return min((run(s) for s in {P[0],P[-1],P[len(P)//2],int(C[0].argmin())}),key=lambda x:x[0])
def smooth(y,loop,n=2):
    y=np.asarray(y,float)
    for _ in range(n): z=np.r_[y[-1],y,y[0]] if loop else np.r_[2*y[0]-y[1],y,2*y[-1]-y[-2]]; y=(z[:-2]+2*z[1:-1]+z[2:])/4
    return y
def table(e,sd,M,more={}):
    sx=1 if sd=='L' else -1; C=np.zeros((len(M),len(GRID))); J=[]; still=rests(e.slug,sd)
    for i,(p,Rc,X5,Xc,_,P_,G_) in enumerate(M):
        QA=[]
        a=dict(p['arm'+sd],**more); flat='fd' in a and a.get('curl',.25)<.2; row=[]; E0=rig.limb(sd,sx,a,Rc,Xc[sd])[2] if still else None
        for k,g in enumerate(GRID):
            _a,S,E,W,Rcl,u,w,Ru,Rw,Rhd,re=rig.limb(sd,sx,dict(a,sw=a.get('sw',0.)+float(g)),Rc,Xc[sd]); j=joints(Rc,sd,sx,u,w,Ru,Rhd); row.append(j); QA.append((S,E,W)); C[i,k]=cost(j,flat)+beside(Rc,X5,E,W,sx)+.35*(g/40)**2+((np.linalg.norm(E-E0)*100/1.6)**2 if still else 0.)
        C[i]+=bump([(P_,CO.ARMF[sd])]+(G_ if not still else []),np.array(QA)); J.append(row)
    return C,J
def one(n):
    if n in FITTED: return n,{},[]
    e=BOOK[n]; rig.cur=n; loop=e.mode=='loop'; N=1 if e.mode=='hold' else 24 if loop else 17; res={}; rep_=[]
    try: U,M=moments(e,N)
    except Exception as x: return n,None,repr(x)
    for sd in 'LR':
        if not all(('g' in p['arm'+sd] or 'w' in p['arm'+sd]) and 'J' not in p['arm'+sd] for p,*_ in M): continue
        C,J=table(e,sd,M); z=len(GRID)//2; now=C[:,z]
        v,P=path(C,loop); y=GRID[P] if len(P)>1 else GRID[[P[0]]]; y=smooth(y,loop) if len(y)>2 else y; new=np.array([np.interp(y[i],GRID,C[i]) for i in range(len(M))])
        if np.abs(y).max()>40 and not (np.ptp(y)<=25 and new.max()<3.):      # an elbow only goes far from its place when that one place is good all the way; otherwise it stays near
            v,P=path(C+1e3*(np.abs(GRID)>33)[None],loop); y=GRID[P] if len(P)>1 else GRID[[P[0]]]; y=smooth(y,loop) if len(y)>2 else y; new=np.array([np.interp(y[i],GRID,C[i]) for i in range(len(M))])
        rep_.append((sd,float(now.max()),float(new.max()),float(np.abs(y).max()),J[int(new.argmax())][int(np.abs(GRID-y[int(new.argmax())]).argmin())]))
        if now.max()>1.0 and new.max()<now.max()*.8 or now.max()>.35 and new.max()<now.max()*.5 or new.max()<now.max()-1.: res[sd]=y
    return n,res,rep_
if __name__=='__main__':
    L=sys.argv[1:] or [l.strip() for l in open('use.txt')]; t=TM.time(); F=HERE+'/data/swing.pkl'; S_=pickle.load(open(F,'rb')) if os.path.exists(F) else {}
    with Pool(2) as p: R=p.map(one,L,chunksize=2)
    for n,res,_ in R: 
        S_.pop(n,None)
        if res: S_[n]=res
    pickle.dump(S_,open(F,'wb')); pickle.dump({n:r for n,_,r in R},open(TMP+'/swing_rep.pkl','wb')); print(len(L),'in',round(TM.time()-t),'s; elbows moved in',sum(1 for r in R if r[1]),'errors',[r[0::2] for r in R if r[1] is None][:5])
    o=[(b,a,n,sd,m,j) for n,_,r in R if isinstance(r,list) for sd,a,b,m,j in r]; o.sort(key=lambda x:-x[0])
    for b,a,n,sd,m,j in o[:int(os.environ.get('SHOW','40'))]: print(f'{n:44s}{sd} before {a:7.1f} after {b:7.1f} swing {m:4.0f}  elbow {j[0]:4.0f} forearm {j[1]:4.0f} wrist {j[2]:4.0f} side {j[3]:4.0f} arm turn {j[4]:4.0f} up {j[5]:4.0f}')
