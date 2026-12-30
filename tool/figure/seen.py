"""seen.py [slugs] : how much of the head, the hands, the feet and the chest can be seen from where a movement is looked at (true depth picture); seen.py scan slugs : the best places to look from"""
import sys; from here import HERE,TMP
from collide import *
from inkpy import L as INK,P as Pp,Fl
SZ=170
PARTS=['head','handL','handR','footL','footR','trunk','foreL','foreR','shinL','shinR','thighL','thighR','upperL','upperR']
def grp(p): return 'trunk' if p in('chest','belly','back','pelvis','hipL','hipR','neck') else p
GV=np.array([grp(p) for p in VP]); GI={p:np.where(GV==p)[0] for p in PARTS}
def frames(d,us):
    F=[]; Ts=[T]; o=len(V)
    for m in d['mesh']: Ts.append(np.asarray(m.T)+o); o+=len(m.V)
    TT=np.ascontiguousarray(np.vstack(Ts),np.int32)
    for u in us:
        RR,XX,G_,W_=key(d,float(u)); P_,_=rig.skin(V,N,WW,RR,XX); Vs=[P_]+[np.asarray(m.V)@R.T+t for m,(R,t) in zip(d['mesh'],G_)]; F.append((np.ascontiguousarray(np.vstack(Vs),np.float32),vnormals(P_,T),XX))
    return TT,F
def look_(TT,F,cam):
    c=Cam(yaw=cam[0],pitch=cam[1],center=(0,0,0),scale=1,w=0,h=0); o=[]; Q=[c.screen(c.view(P_)) for P_,_,_ in F]; lo=np.min([q[:,:2].min(0) for q in Q],0); hi=np.max([q[:,:2].max(0) for q in Q],0); k=(SZ-8)/max(hi-lo); vis=[]
    for q,(P_,N_,XX) in zip(Q,F):
        S=np.ascontiguousarray(np.c_[(q[:,0]-lo[0])*k+4,(q[:,1]-lo[1])*k+4,q[:,2]],np.float32); zb=np.empty((SZ,SZ),np.float32); INK.zbuf(len(S),Pp(S),len(TT),Pp(TT),SZ,SZ,Fl(1.),Pp(zb)); nb=len(V); s=S[:nb]; n=N_@c.R.T
        x=np.clip(s[:,0].astype(int),0,SZ-1); y=np.clip(s[:,1].astype(int),0,SZ-1); ok=(s[:,2]>zb[y,x]-.022); front=n[:,2]>.12; r={}
        for p in PARTS: i=GI[p]; f=front[i]; r[p]=float((ok[i]&f).sum()/max(1,f.sum()))
        vis.append(r)
    J=[IX[a] for a in('hdL','hdR','ftL','ftR','head','caL','caR','faL','faR','pelvis')]; X3=np.array([XX[J] for _,_,XX in F]); m3=np.linalg.norm(X3-X3.mean(0),axis=2); Xs=X3@c.R.T; m2=np.linalg.norm((Xs-Xs.mean(0))[...,:2],axis=2); mot=float(m2.sum()/max(1e-6,m3.sum())) if m3.max()>.02 else 1.
    return vis,mot
def moments(d): return np.arange(8)/8 if d['mode']=='loop' else np.linspace(0,1,5) if d['mode']!='hold' else [0.]
def now(n):
    d=load(n); TT,F=frames(d,moments(d)); v,m=look_(TT,F,d['cam']); return n,tuple(d['cam']),{p:[x[p] for x in v] for p in PARTS},m
def points(v,m,cam,old):
    """one number for a place to look from"""
    a=lambda p,full: float(np.mean([min(1.,x[p]/full) for x in v])); lowest=min(min(1.,x['head']/.45) for x in v)
    return 3.*a('head',.55)+1.5*lowest+1.*(a('handL',.6)+a('handR',.6))+.5*(a('footL',.6)+a('footR',.6))+.8*a('trunk',.6)+.3*sum(a(p,.6) for p in('foreL','foreR','upperL','upperR','shinL','shinR','thighL','thighR'))+2.*m-abs(((cam[0]-old[0]+180)%360)-180)*.004-abs(cam[1]-old[1])*.02
def scan(n):
    d=load(n); us=moments(d); TT,F=frames(d,us); old=tuple(d['cam']); o=[]
    for y in range(-180,180,15):
        for p in(8,16,24,32): v,m=look_(TT,F,(y,p)); o.append((points(v,m,(y,p),old),(y,p),round(float(np.mean([x['head'] for x in v])),2),round(min(x['head'] for x in v),2),round(float(np.mean([x['handL'] for x in v])),2),round(float(np.mean([x['handR'] for x in v])),2),round(m,2)))
    v,m=look_(TT,F,old); q=(points(v,m,old,old),old,round(float(np.mean([x['head'] for x in v])),2),round(min(x['head'] for x in v),2),round(float(np.mean([x['handL'] for x in v])),2),round(float(np.mean([x['handR'] for x in v])),2),round(m,2)); return n,q,sorted(o,reverse=True)
if __name__=='__main__':
    A=sys.argv[1:]
    if A and A[0]=='scan':
        with Pool(2) as p:
            for n,q,o in p.imap(scan,A[1:]): print('%-42s now %.2f %s head %.2f/%.2f hands %.2f %.2f move %.2f'%(n,*q[:1],q[1],*q[2:])); [print('      %.2f %s head %.2f/%.2f hands %.2f %.2f move %.2f'%(x[0],x[1],*x[2:])) for x in o[:7]]
    else:
        with Pool(2) as p: R=p.map(now,A or open('use.txt').read().split(),chunksize=6)
        pickle.dump(R,open(TMP+'/seen.pkl','wb')); R.sort(key=lambda r:np.mean(r[2]['head']))
        for n,c,v,m in R:
            if np.mean(v['head'])<.5 or len(A): print('%-42s %-10s head %s  hands %.2f %.2f move %.2f'%(n,c,' '.join('%2d'%(100*x) for x in v['head']),np.mean(v['handL']),np.mean(v['handR']),m))
