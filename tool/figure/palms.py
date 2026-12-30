"""palms.py [slugs] : where every open hand is against the floor, the gear and the rest of the body: how far the nearest point of the hand is off (+ in the air, - inside), in millimetres; and how much of the palm and the fingertips really touch"""
import sys; from here import HERE,TMP
from draw import *
with contextlib.redirect_stdout(io.StringIO()): import moves_end as ME
import handbook as HB
from scipy.spatial import cKDTree
HI={sd:np.where(WW[:,[i for i,x in enumerate(rig.n) if x=='hd'+sd or x[0]=='f' and x[1:3].isdigit() and x[-1]==sd]].sum(1)>.6)[0] for sd in 'LR'}
ARMV={sd:WW[:,[i for i,x in enumerate(rig.n) if x[-1]==sd and (x[:2] in('fa','fb','hd','em','wm','ua','sh','sm') or x[0]=='f' and x[1:3].isdigit())]].sum(1) for sd in 'LR'}
BODT={sd:T[(ARMV[sd]<.3)[T].all(1)] for sd in 'LR'}
def near(P,Ps,Ns):
    """signed distance from the points P to a cloud with normals"""
    t=cKDTree(Ps); d,i=t.query(P); s=((P-Ps[i])*Ns[i]).sum(1); return np.where(d<.03,s,np.sign(s)*d)
_RAY=np.array([.3713906763541037,.7427813527082074,.5570860145311556])
def within(P,A):
    """really inside a closed surface: signed crossings of one ray"""
    if not len(P) or not len(A): return np.zeros(len(P),bool)
    e1,e2=A[:,1]-A[:,0],A[:,2]-A[:,0]; h=np.cross(_RAY,e2); a=(e1*h).sum(1); k=np.abs(a)>1e-13; A,e1,e2,h,a=A[k],e1[k],e2[k],h[k],a[k]; o=np.zeros(len(P))
    for i,p in enumerate(P): s_=p-A[:,0]; u=(s_*h).sum(1)/a; q=np.cross(s_,e1); v=(q@_RAY)/a; t=(e2*q).sum(1)/a; m=(u>=0)&(v>=0)&(u+v<=1)&(t>1e-9); o[i]=-np.sign(a[m]).sum()
    return o>.5
def true_(b,P,A):
    """negative distances only where the point is really inside"""
    k=np.where(b<-5)[0]
    if len(k): ins=within(P[k],A); b=b.copy(); b[k[~ins]]=np.abs(b[k[~ins]])
    return b
def cloud(m,R,t,c,win=.22):
    V_=m.V@R.T+t; A=V_[m.T]; lo,hi=A.min(1),A.max(1); k=((hi>c-win)&(lo<c+win)).all(1); A=A[k]
    if not len(A): return None
    n=np.cross(A[:,1]-A[:,0],A[:,2]-A[:,0]); L=np.linalg.norm(n,axis=1); k=L>1e-10; A,n,L=A[k],n[k]/L[k][:,None],L[k]; q=np.clip((L/2/2.5e-5).astype(int),6,1500); O=[];N1=[]; r=np.random.RandomState(0)
    for a,b,k in zip(A,n,q): w=r.dirichlet((1,1,1),k); O.append(w@a); N1.append(np.repeat(b[None],k,0))
    O,N1=np.vstack(O),np.vstack(N1); k=(np.abs(O-c)<win).all(1); return O[k],N1[k]
def one(n):
    d=load(n); loop=d['mode']=='loop'; us=np.arange(8)/8 if loop else (0,.5,1.) if d['mode']!='hold' else (0,); o=[]
    for u in us:
        RR,XX,G_,W_=key(d,float(u)); P_,_=rig.skin(V,N,WW,RR,XX); nb=vnormals(P_,T)
        for h,sd in enumerate('LR'):
            x=HB.H.get(n,{}).get(sd); i=int(round(u*(len(d['curl'])-1))); c=float(d['curl'][min(len(d['curl'])-1,i),h,0]); kind=x['kind'] if x else ('flat' if c<=.13 else 'free')
            H_=P_[HI[sd]]; cen=H_.mean(0); r={'floor':float(H_[:,1].min()*1000)}; best=[]
            for m,(R,t) in zip(d['mesh'],G_):
                q=cloud(m,R,t,cen)
                if q is not None and len(q[0]): best.append(true_(near(H_,*q)*1000,H_,(m.V@R.T+t)[m.T]))
            g=float(min(b.min() for b in best)) if best else 999.; other=np.where(ARMV[sd]<.3)[0]; k=np.linalg.norm(P_[other]-cen,axis=1)<.25; b_=true_(near(H_,P_[other][k],nb[other][k])*1000,H_,P_[BODT[sd]]) if k.sum()>30 else np.full(len(H_),999.)
            a_=[H_[:,1]*1000]+[b for b in best]+[b_]; a_=min(a_,key=lambda x:x.min()); w_=rig.n[int(WW[HI[sd][int(a_.argmin())]].argmax())]; dep=[(rig.n[j],round(float(a_[WW[HI[sd]].argmax(1)==j].min()))) for j in sorted(set(WW[HI[sd]].argmax(1))) if a_[WW[HI[sd]].argmax(1)==j].min()<-6]; o.append((n,sd,round(float(u),2),kind,round(r['floor'],1),round(g,1),round(float(b_.min()),1),dep))
    return o
if __name__=='__main__':
    L=sys.argv[1:] or [l.strip() for l in open('use.txt')]
    with Pool(2) as p: R=[x for r in p.imap_unordered(one,L,chunksize=6) for x in r]
    pickle.dump(R,open(TMP+'/palms.pkl','wb')); from collections import defaultdict; B=defaultdict(list)
    for r in R: B[(r[0],r[1],r[3])].append(r[2:3]+r[4:])
    F=[];I=[]
    for (n,sd,k),v in sorted(B.items()):
        lo=min(min(a[1:4]) for a in v); touch_=[min(a[1:4],key=abs) for a in v]
        if lo<-9: a=min(v,key=lambda a:min(a[1:4])); I.append((lo,n,sd,k,a))
        if k in('flat','touch') and min(abs(t) if t<0 else t for t in touch_)>8: F.append((min(touch_),n,sd,k,v[0]))
    I.sort(); F.sort(reverse=True)
    print('INSIDE something (u, floor, gear, body in mm):',len(I)); [print(f'  {n:40s}{sd} {k:6s}',a) for _,n,sd,k,a in I]
    print('open hands that touch nothing:',len(F)); [print(f'  {n:40s}{sd} {k:6s}',a[:4]) for _,n,sd,k,a in F]
