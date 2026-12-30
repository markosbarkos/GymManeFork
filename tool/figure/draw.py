"""pictures from the solved movements: draw.py out S cols u,u slugs|file|a:b [dark|light]"""
import sys,os,io,contextlib,pickle; from here import HERE,TMP
with contextlib.redirect_stdout(io.StringIO()): from stage import *
from solve import R_of
import os
from multiprocessing import Pool
B_={}
BAKED=os.environ.get('BAKED',HERE+'/baked')
def load(n):
    if n not in B_:
        d=pickle.load(open(f'{BAKED}/{n}.pkl','rb')); B_[n]=d
        if os.environ.get('VIEW'): d['cam']=tuple(float(x) for x in os.environ['VIEW'].split(',')); d.pop('box',None)      # only to look at a pose from another side
        if len(B_)>40: B_.pop(next(iter(B_)))
    return B_[n]
def key(d,u):
    """pose at u: four-point curve through the keys"""
    K=len(d['U']); loop=d['mode']=='loop'
    if loop: x=(u%1)*K; i=int(np.floor(x)); f=x-i; ix=[(i-1)%K,i%K,(i+1)%K,(i+2)%K]
    else: x=min(1,max(0,u))*(K-1); i=min(K-2,int(np.floor(x))); f=x-i; ix=[max(0,i-1),i,i+1,min(K-1,i+2)]
    w=np.array([-.5*f+f*f-.5*f**3,1-2.5*f*f+1.5*f**3,.5*f+2*f*f-1.5*f**3,-.5*f*f+.5*f**3])
    def mx(A): return np.tensordot(w,A[ix],1)
    q=d['Q'][ix].copy(); 
    for k in (0,2,3): s=np.sign((q[k]*q[1]).sum(1)); s[s==0]=1; q[k]*=s[:,None]
    q=np.tensordot(w,q,1); q/=np.linalg.norm(q,axis=1,keepdims=True); RR=np.stack([R_of(a) for a in q]); X=mx(d['X']); G_=[]
    for _,R,t in d['gear']:
        M=mx(R); a,b=M[:,0],M[:,1]; a=nrm(a); b=nrm(b-a*(a@b)); G_.append((np.stack([a,b,np.cross(a,b)],1),mx(t)))
    return RR,X,G_,[(r,mx(P_)) for r,P_ in d['wires']]
def view(d): return Cam(yaw=d['cam'][0],pitch=d['cam'][1],center=(0,0,0),scale=1,w=0,h=0)
def box(d,at=None):
    """the frame of the whole movement, or of the one moment `at`"""
    if at is None and 'box' in d: return d['box']
    lo=np.full(2,1e9); hi=-lo; c=view(d); K=len(d['U'])
    for u in ([at] if at is not None else np.arange(K)/K if d['mode']=='loop' else np.linspace(0,1,K)):
        RR,X,G_,W_=key(d,u); P_=np.einsum('vb,bij,vj->vi',WW[SUBV],RR,V[SUBV])+WW[SUBV]@(X-np.einsum('bij,bj->bi',RR,rig.rest)); pts=[c.screen(c.view(P_))[:,:2]]
        for m,(R,t) in zip(d['mesh'],G_): pts.append(c.screen(c.view(m.V@R.T+t))[:,:2])
        for r,Q in W_: pts.append(c.screen(c.view(Q))[:,:2])
        a=np.vstack(pts); lo=np.minimum(lo,a.min(0)); hi=np.maximum(hi,a.max(0))
    if at is None: d['box']=(lo,hi)
    return lo,hi
def scale(d,S,pad=.05,cap=.56): lo,hi=box(d); return min((1-2*pad)*S/max(hi-lo),cap*S)*d['size'],(lo+hi)/2
def lines(d,u,S,k,m,W,q=1.,**kw):
    RR,XX,G_,W_=key(d,u); gs=list(d['mesh']); ats=list(G_); wires=[(r,resample3(P_,.03)) for r,P_ in W_ if r<=.010]; thick=[(r,P_) for r,P_ in W_ if r>.010]
    for r,P_ in thick: gs.append(tube(resample3(P_,.05),r,96,6).done()); ats.append((I3,np.zeros(3)))
    cam=Cam(yaw=d['cam'][0],pitch=d['cam'][1],center=(0,0,0),scale=k,w=S,h=S); cam.o=(-m[0]*k,-m[1]*k); P_,_=rig.skin(V,N,WW,RR,XX); Vs=[P_];Ns=[vnormals(P_,T)];F=[]
    for x,(R,t) in zip(gs,ats):
        t=np.asarray(t,float); Vs.append(x.V@R.T+t); Ns.append(x.N@R.T)
        for L_ in x.L: F.append((L_[0]@R.T+t,np.broadcast_to(L_[1],L_[0].shape)@R.T,np.broadcast_to(L_[2],L_[0].shape)@R.T,L_[3]))
    if thick or 'TT' not in d:
        T_=[T];o=len(V)
        for x in gs: T_.append(x.T+o); o+=len(x.V)
        d['TT']=np.vstack(T_).astype(np.int32); d['EE']=edges(d['TT'])
    return pen.trace(dict(V=np.vstack(Vs),T=d['TT'],E=d['EE'],N=np.vstack(Ns),bon=BON),cam,FE,F,W,q,minlen=S*.02,wires=wires,**kw)
def pic(n,us,S,light=False,W=None):
    d=load(n); k,m=scale(d,S); W=W or max(.55,S*.0041); return [arr(pen.paint(lines(d,u,S,k,m,W,q=1. if S<700 else .7,fine=S>=260),S,S,ink=(26,23,19) if light else (255,255,255),bg=0xFFECE8E3 if light else 0xFF1C1C1C)) for u in us]
def cell(a):
    n,ph,S,light=a; d=load(n); u=[x*.6 for x in ph] if d['mode']=='loop' else ph; r=np.ascontiguousarray(np.hstack(pic(n,u,S,light))[...,:3]); cv2.putText(r,n[:int(S*len(ph)/6.2)],(3,10),cv2.FONT_HERSHEY_SIMPLEX,.33,(102,194,255) if not light else (0,90,200),1,cv2.LINE_AA); return r
if __name__=='__main__':
    out,S,cols,ph=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),[float(x) for x in sys.argv[4].split(',')]; names=[x for x in sys.argv[5:] if x not in('light','dark')]; light='light' in sys.argv
    if names and os.path.exists(names[0]): names=open(names[0]).read().split()
    if len(names)==1 and ':' in names[0]: a,b=map(int,names[0].split(':')); names=sorted(x[:-4] for x in os.listdir('baked'))[a:b]
    with Pool(2) as p: c=p.map(cell,[(n,ph,S,light) for n in names],chunksize=2)
    while len(c)%cols: c.append(np.zeros_like(c[0]))
    cv2.imwrite(out,np.vstack([np.hstack(c[i:i+cols]) for i in range(0,len(c),cols)])); print(len(names))
