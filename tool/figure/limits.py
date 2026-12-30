"""limits.py [slugs] : every joint of every movement against what a healthy body can do. Prints what lies outside; keeps everything in limits.pkl in the folder TMP of here.py"""
import sys; from here import HERE,TMP
from draw import *
from solve_base import minrot,orth
ix=IX; deg_=np.degrees; at=np.arctan2
def ang(R):
    """a turn as (bend forward, bend to the left, turn to the left)"""
    q=q_of(R); q=q if q[0]>0 else -q; a=2*np.arccos(min(1,q[0])); s=np.linalg.norm(q[1:]); v=q[1:]/s*a if s>1e-9 else q[1:]*0; return deg_(v)
_HA=np.array([-180,-150,-120,-90,-60,-30,0,30,45,60,75,90,120,150,180.]); _HG=np.array([26,24,24,26,50,100,126,126,122,110,88,62,42,30,26.])
def hipgive(az): return float(np.interp(az,_HA,_HG))      # how far the thigh lifts, by the way it goes: 0 forward, 90 to the side, 180 back
def measure(RR,XX):
    """all angles of one moment, degrees"""
    o={}; Rp,Rc,Rh=RR[ix['pelvis']],RR[ix['sp5']],RR[ix['head']]; v=ang(Rp.T@Rc); o['back bend'],o['back turn'],o['back side']=v[0],v[1],-v[2]; v=ang(Rc.T@Rh); o['neck bend'],o['neck turn'],o['neck side']=v[0],v[1],-v[2]
    for sd,sx in(('L',1),('R',-1)):
        X=lambda n:XX[ix[n+sd]]; u=nrm(X('fa')-X('ua')); w=nrm(X('hd')-X('fa')); q=rig.arm[sd]; uc=Rc.T@u; th=deg_(np.arccos(np.clip(-uc[1],-1,1))); az=deg_(at(uc[2],uc[0]*sx)); el=deg_(np.arccos(np.clip(u@w,-1,1))); pit=RR[ix['ua'+sd]]@q['Fu'][:,1]; n=RR[ix['ua'+sd]]@q['Fu'][:,2]
        pc=Rc.T@pit; ref=orth(minrot(np.array([0,-1.,0]),uc)@np.array([0,0,1.]),uc) if th<176 else np.array([-sx*1.,0,0]); ro=-deg_(at(np.cross(ref,pc)@uc,ref@pc))*sx      # + outward
        if th>125:      # over the head: counted from the inside, + backward
            m_=orth(np.array([-sx*1.,0,0]),uc); b_=orth(np.array([0,0,-1.]),uc); ro=deg_(at(pc@b_,pc@m_)); o['overhead turn'+sd]=ro
        else: o['arm turn'+sd]=ro
        o['arm up'+sd]=th; o['arm way'+sd]=az; o['elbow'+sd]=el; h=rig.fingers.h[sd]; Rd=RR[ix['hd'+sd]]; m,f,la=Rd@h['m'],Rd@h['f'],Rd@h['lat']; pf=nrm(np.cross(n,w)); lw=orth(la,w) if abs(la@w)<.995 else m; o['forearm'+sd]=deg_(at(lw@(n*sx),lw@-pf)); o['wrist'+sd]=deg_(at(w@m,w@f)); o['wrist side'+sd]=-deg_(np.arcsin(np.clip(w@la,-1,1)))*float(np.clip(1-(abs(o['wrist'+sd])-75)/12,0,1))
        d=nrm(X('ca')-X('tk')); sh=nrm(X('ft')-X('ca')); g=rig.leg[sd]; dp=Rp.T@d; up_=float(deg_(np.arccos(np.clip(-dp[1],-1,1)))); az_=float(deg_(at(dp[0]*sx,dp[2]))); o['hip'+sd]=up_ if abs(az_)<90 else -up_; o['hip past'+sd]=up_-hipgive(az_); o['hip out'+sd]=deg_(np.arcsin(np.clip(dp[0]*sx,-1,1))); k=deg_(np.arccos(np.clip(d@sh,-1,1))); o['knee'+sd]=k
        ax=Rp.T@(RR[ix['tk'+sd]]@g['Ft'][:,2]); rf=orth(np.array([-1.,0,0]),dp) if abs(dp[0])<.97 else ax; o['hip turn'+sd]=-deg_(at(np.cross(rf,ax)@dp,rf@ax))*sx      # the hinge of the knee against the line through both hips, + outward
        t0=g['toe']; s0=g['Fs'][:,0]; Rf=RR[ix['ft'+sd]]; o['ankle down'+sd]=deg_(np.arcsin(np.clip(sh@(Rf@t0),-1,1))-np.arcsin(np.clip(s0@t0,-1,1))); lt=np.array([t0[2],0,-t0[0]]); o['ankle in'+sd]=deg_(np.arcsin(np.clip(sh@(Rf@lt),-1,1))-np.arcsin(np.clip(s0@lt,-1,1)))*sx
    return o
# lowest and highest a healthy trained adult reaches with weight on the joint
LIM={'back bend':(-50,80),'back turn':(-45,45),'back side':(-35,35),'neck bend':(-65,55),'neck turn':(-75,75),'neck side':(-42,42),'arm up':(0,182),'elbow':(-1,150),'forearm':(-100,105),'wrist':(-84,112),'wrist side':(-28,40),'hip past':(-999,5),'knee':(-1,152),'hip turn':(-42,75),'ankle down':(-45,62),'ankle in':(-30,38),'arm turn':(-105,122),'overhead turn':(-75,120)}
def one(n):
    d=load(n); loop=d['mode']=='loop'; us=np.arange(24)/24 if loop else (np.linspace(0,1,13) if d['mode']!='hold' else [0.]); return n,[(float(u),measure(*key(d,float(u))[:2])) for u in us]
if __name__=='__main__':
    L=[x for x in sys.argv[1:] if x[0]!='-'] or [l.strip() for l in open('use.txt')]
    L=[n for n in L if os.path.exists(f'baked/{n}.pkl')]
    with Pool(2) as p: R=dict(p.imap_unordered(one,L,chunksize=6))
    old=pickle.load(open(TMP+'/limits.pkl','rb')) if len(L)<500 and os.path.exists(TMP+'/limits.pkl') else {}; old.update(R); pickle.dump(old,open(TMP+'/limits.pkl','wb')); from collections import defaultdict; B=defaultdict(list)
    for n,r in R.items():
        for k in sorted({k for _,x in r for k in x}):
            b=k[:-1] if k[-1] in 'LR' else k
            if b not in LIM: continue
            lo,hi=LIM[b]; v=[(x[k],u) for u,x in r if k in x]; a=min(v); z=max(v); s=k[-1] if k[-1] in 'LR' else ''
            if a[0]<lo: B[b].append((lo-a[0],n,s,round(a[0]),a[1]))
            if z[0]>hi: B[b].append((z[0]-hi,n,s,round(z[0]),z[1]))
    for b in B:
        q=sorted(B[b],reverse=True); print(f'== {b} {LIM[b]}: {len({x[1] for x in q})} movements'); print('  '+'; '.join(f'{x[1]} {x[2]} {x[3]} @{x[4]:.2f}' for x in q[:int(os.environ.get("SHOW","60"))]))
