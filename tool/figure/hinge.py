"""hinge.py [slugs] : a nearly straight arm has no clear bend, so the way its elbow faces can leap. Finds the smallest turn about the arm's own length that makes it calm, writes hinge.pkl (which way the elbow faces, seen from the chest, over the movement)"""
import sys,os,io,contextlib,pickle; from here import HERE,TMP; os.environ['NOHINGE']='1'
with contextlib.redirect_stdout(io.StringIO()): from moves_end import *
import stage as ST, tempo
def track(sl,n):
    """for both arms: the angle of the elbow's hinge about the upper arm, against a frame that only follows the arm, and how far the elbow is bent"""
    e=BOOK[sl]; lp=e.mode=='loop'; ph=np.arange(n)/n if lp else np.arange(n)/(n-1); U=ph if lp else (1-np.cos(np.pi*ph))/2; rows={'L':[],'R':[]}
    for u in U:
        rig.cur=sl; c=e.solve(float(u)); Rc=c.RR[IX['sp5']]
        for sd in 'LR': rows[sd].append((Rc.T@nrm(c.bone('fa'+sd)-c.bone('ua'+sd)),Rc.T@nrm(c.bone('hd'+sd)-c.bone('fa'+sd)),Rc.T@(c.RR[IX['ua'+sd]]@rig.arm[sd]['Fu'][:,1])))
    sec=tempo.of(sl,e.mode)[0]; dt=sec/n if lp else sec/2/(n-1); o={}
    for sd in 'LR':
        sx=1 if sd=='L' else -1; th=[];bd=[];ref=None;up=None
        for a,w,pt in rows[sd]+(rows[sd][:1] if lp else []):
            a=nrm(a)
            if ref is None: ref=nrm(np.array([0.,0,1.])-a*a[2]) if abs(a[2])<.8 else nrm(np.array([0,1.,0])-a*a[1])
            else: k=np.cross(up,a); s_=np.linalg.norm(k); M=rot(k/s_,np.arctan2(s_,up@a)) if s_>1e-9 else np.eye(3); ref=nrm((M@ref)-a*((M@ref)@a))
            up=a; th.append(np.degrees(np.arctan2(np.cross(ref,pt)@a,ref@pt))*sx); bd.append(float(np.degrees(np.arccos(np.clip(a@w,-1,1)))))
        o[sd]=(np.degrees(np.unwrap(np.radians(th))),np.array(bd),rows[sd])
    return U,o,dt,lp
def calm(th,bd,dt,lp,tau=.075,lo=9.,hi=26.,eps=.0015):
    """what to add so that the angle runs smoothly where the elbow is nearly straight and stays as it is where it is bent"""
    n=len(th)-1 if lp else len(th); t=th[:n].copy(); hol=th[-1]-th[0] if lp else 0.; w=np.clip((bd[:n]-lo)/(hi-lo),0,1); w=eps+(w*w*(3-2*w)); D=np.zeros((n,n)); b=np.zeros(n)
    for i in range(n):      # second difference in time; a loop goes round, a repetition turns back at both ends
        for j,k in((i-1,1.),(i,-2.),(i+1,1.)):
            if lp: D[i,j%n]+=k; b[i]+=k*(hol if j>=n else -hol if j<0 else 0.)
            else: j=-j if j<0 else 2*(n-1)-j if j>n-1 else j; D[i,j]+=k
    D/=dt*dt; b/=dt*dt; lam=tau**4; x=np.linalg.solve(np.diag(w)+lam*D.T@D,-lam*D.T@(D@t+b)); return x
def fastest(th,dt,lp): return float(np.abs(np.diff(th)).max()/dt)
def one(sl,n=121):
    o={}; r=[]; U,A_,dt,lp=track(sl,n)
    for sd in 'LR':
        th,bd,rw=A_[sd]; v=fastest(th,dt,lp); sx=1 if sd=='L' else -1
        if v<150: continue
        x=calm(th,bd,dt,lp); y=th[:len(x)]+x; v2=fastest(np.r_[y,y[0]+th[-1]-th[0]] if lp else y,dt,lp); k=int(np.argmax(np.abs(x))); r.append((sl,sd,round(v),round(v2),round(float(np.abs(x).max()),1),round(float(bd[k]),1)))
        if v2>v*.85: continue
        P=np.array([nrm(rot(nrm(rw[i][0]),np.radians(sx*x[i]))@orth(rw[i][2],nrm(rw[i][0]))) for i in range(len(x))]); grid=np.arange(96)/96 if lp else np.linspace(0,1,65); U_=np.r_[U,1.] if lp else U; P=np.concatenate([P,P[:1]]) if lp else P; o[sd]=np.stack([np.interp(grid,U_,P[:,k]) for k in range(3)],1)
    return sl,o,r
if __name__=='__main__':
    from multiprocessing import Pool
    S=sys.argv[1:] or open('use.txt').read().split(); O={}
    S=[s for s in S if BOOK[s].mode!='hold']
    with Pool(2) as P:
        for sl,o,r in P.imap_unordered(one,S,chunksize=4):
            for q in r: print('%-42s %s  %5d -> %5d deg/s, turned by up to %5.1f where the elbow is bent %5.1f'%q,flush=True)
            if o: O[sl]=o
    f=HERE+'/data/hinge.pkl'; A=pickle.load(open(f,'rb')) if sys.argv[1:] and os.path.exists(f) else {}
    for s in S: A.pop(s,None)
    A.update(O); pickle.dump(A,open(f,'wb')); print(len(O),'arms made calm;',len(A),'in all')
