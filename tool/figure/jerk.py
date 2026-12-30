"""finds sudden moves in the motions themselves: jerk.py [limit] [slugs]  -> slug, worst joint, key, how much faster than its neighbours"""
import sys,os,pickle,numpy as np; from here import HERE,TMP
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): from model import names,parent
par=np.array(parent,int); idx={n:i for i,n in enumerate(names)}
def qmul(a,b): w1,x1,y1,z1=np.moveaxis(a,-1,0); w2,x2,y2,z2=np.moveaxis(b,-1,0); return np.stack([w1*w2-x1*x2-y1*y2-z1*z2,w1*x2+x1*w2+y1*z2-z1*y2,w1*y2-x1*z2+y1*w2+z1*x2,w1*z2+x1*y2-y1*x2+z1*w2],-1)
def conj(q): return q*np.array([1,-1,-1,-1])
def rv(q): q=q*np.where(q[...,:1]<0,-1,1); v=q[...,1:]; s=np.linalg.norm(v,axis=-1,keepdims=True); return np.where(s>1e-9,2*np.arctan2(s,q[...,:1])/np.maximum(s,1e-12),2)*v*57.2958
import tempo
BIG=[j for j,x in enumerate(names) if not (x.startswith('f') and x[1:3].isdigit())]
def look(n):
    """largest sudden change of turning speed (deg per second squared): the change that the keys two steps away do not share"""
    d=pickle.load(open(HERE+f'/baked/{n}.pkl','rb')); Q=d['Q'][:,BIG]; loop=d['mode']=='loop'; K=len(Q); sec=tempo.of(n,d['mode'])[0]
    if loop: t=np.arange(K+1)/K*sec; D=rv(qmul(np.roll(Q,-1,0),conj(Q)))
    else: t=np.arccos(1-2*np.linspace(0,1,K))/np.pi*(sec/2 if d['mode']=='rep' else sec); D=rv(qmul(Q[1:],conj(Q[:-1])))
    dt=np.diff(t); w=D/dt[:,None,None]; tm=(t[1:]+t[:-1])/2
    if loop: A=(w-np.roll(w,1,0))/(sec/K); Z=A-(np.roll(A,2,0)+np.roll(A,-2,0))/2; k0=0
    else:
        w=np.concatenate([-w[:1],w,-w[-1:]]); tm=np.r_[-tm[0],tm,2*t[-1]-tm[-1]]; A=np.diff(w,axis=0)/np.diff(tm)[:,None,None]; P=np.concatenate([A[2:0:-1],A,A[-2:-4:-1]]); Z=A-(P[:-4]+P[4:])/2; k0=0
    z=np.linalg.norm(Z,axis=-1); i,j=np.unravel_index(np.argmax(z),z.shape); a=np.linalg.norm(A,axis=-1); s=np.linalg.norm(w,axis=-1); m=np.sort(a.max(1))
    X=d['X'][:,BIG]; return dict(slug=n,mode=d['mode'],K=K,kink=z[i,j],at=i+k0,bone=names[BIG[j]],speed=s.max(),acc=a.max(),mid=m[len(m)//2],top=np.sort(z.max(1))[::-1][:4])
if __name__=='__main__':
    lim=float(sys.argv[1]) if len(sys.argv)>1 else 1500; S=sys.argv[2:] or sorted(x[:-4] for x in os.listdir(HERE+'/baked')); R=[look(n) for n in S]; R.sort(key=lambda r:-r['kink']/(400+r['mid']))
    for r in R:
        q=r['kink']/(400+r['mid'])
        if r['kink']>lim and q>1.2: print(f"{r['slug']:42s} {r['mode']:4s} kink {r['kink']:7.0f} at {r['at']:2d}/{r['K']} {r['bone']:6s} x{q:4.1f} | speed {r['speed']:5.0f} acc {r['acc']:6.0f} usual {r['mid']:6.0f} | {' '.join(f'{x:.0f}' for x in r['top'])}")
    print(len(R),'checked')
