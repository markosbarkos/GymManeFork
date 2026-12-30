"""collide.py [slugs] : what really is inside what, for every movement at many moments: arms and legs in the body, gear in the body, the body in gear (true inside test); mm"""
import sys; from here import HERE,TMP
from draw import *; from inside import sink; import trimesh
def part(x):
    s=x[-1] if x[-1] in 'LR' and x!='head' else ''; k=x[:-1] if s else x
    if k=='hd' or (k[0]=='f' and k[1:].isdigit()): return 'hand'+s
    return {'fa':'fore'+s,'fb':'fore'+s,'em':'fore'+s,'wm':'hand'+s,'ua':'upper'+s,'sh':'upper'+s,'sm':'upper'+s,'th':'thigh'+s,'tk':'thigh'+s,'hm':'hip'+s,'km':'shin'+s,'ca':'shin'+s,'cb':'shin'+s,'ft':'foot'+s,'to':'foot'+s,'head':'head','nk1':'neck','nk2':'neck','pelvis':'hips'}.get(k,'chest' if k in('sp4','sp5','cl') else 'belly')
PT=np.array([part(x) for x in rig.n]); VP=PT[WW.argmax(1)]; WT={p:WW[:,PT==p].sum(1) for p in set(PT)}
def W_(*ps): return sum(WT[p] for p in ps)
def faces(w,lim=.35): return np.ascontiguousarray(T[(w<lim)[T].all(1)],np.int32)
ARMF={s:faces(W_('hand'+s,'fore'+s,'upper'+s)) for s in 'LR'}; LEGF={s:faces(W_('thigh'+s,'shin'+s,'foot'+s,'hip'+s)) for s in 'LR'}; SHINF={s:faces(W_('shin'+s,'foot'+s)) for s in 'LR'}; NOHAND=faces(W_('handL','handR'),.5); TRUNKF={s:faces(W_('hand'+s,'fore'+s,'upper'+s)+W_('chest')*0) for s in 'LR'}
PV={p:np.where(VP==p)[0] for p in set(PT)}; ARMP={s:np.concatenate([PV['hand'+s],PV['fore'+s]]) for s in 'LR'}; LEGP={s:np.concatenate([PV['shin'+s],PV['foot'+s]]) for s in 'LR'}; BODP=np.concatenate([v for k,v in PV.items() if k[:4]!='hand'])
THIN={s:np.where((WT['shin'+s]>.93)|(WT['foot'+s]>.5))[0] for s in 'LR'}
_DN={}
def dense(m):
    k=id(m)
    if k not in _DN:
        P,F=trimesh.remesh.subdivide_to_size(np.asarray(m.V,float),np.asarray(m.T),max_edge=.03,max_iter=14); _DN[k]=(m,np.asarray(P))      # the piece is kept too: a freed one would give its number to another
    return _DN[k][1]
def near_name(P_,x): return VP[int(((P_-x)**2).sum(1).argmin())]
def pose_hits(P_,gear,lim=.004):
    """gear: list of (V,T,dense points) already in place. -> list of (depth, a, b, point, way out)"""
    P_=np.ascontiguousarray(P_,float); o=[]
    def add(ix,F,kind,sel=None):
        d,v,t_=sink(P_[ix],P_,F,True)
        k=np.where(d>lim)[0]
        for a in set(VP[ix[k]]):
            q=k[VP[ix[k]]==a]; j=q[int(d[q].argmax())]; o.append((float(d[j]),a,VP[F[t_[j],0]],P_[ix[j]],v[j]))
    for s in 'LR': add(ARMP[s],ARMF[s],'arm'); add(THIN[s],LEGF[s],'leg'); add(PV['foot'+s],SHINF[s],'leg')
    for gi,(gv,gt,gp) in enumerate(gear):
        d,v,t_=sink(gp,P_,NOHAND,True)
        if d.max(initial=0)>lim: j=int(d.argmax()); o.append((float(d[j]),f'gear{gi}',VP[NOHAND[t_[j],0]],gp[j],v[j]))
        lo,hi=gv.min(0)-.001,gv.max(0)+.001; k=np.where(((P_>lo)&(P_<hi)).all(1))[0]
        if len(k):
            d,v=sink(P_[k],gv,gt)
            for hand in(0,1):
                m=np.array([(VP[i][:4]=='hand')==bool(hand) for i in k]); 
                if m.any() and d[m].max()>lim: j=np.where(m)[0][int(d[m].argmax())]; o.append((float(d[j]),VP[k[j]],f'gear{gi}',P_[k[j]],v[j]))
    o.sort(key=lambda x:-x[0]); return o
def two(n,us=None):
    d=load(n); loop=d['mode']=='loop'; us=us if us is not None else np.arange(16)/16 if loop else (np.linspace(0,1,9) if d['mode']!='hold' else [0.]); r=[]
    for u in us:
        RR,XX,G_,_=key(d,float(u)); P_,_=rig.skin(V,N,WW,RR,XX); g=[]
        for m,(R,t) in zip(d['mesh'],G_): g.append((np.asarray(m.V)@R.T+t,np.asarray(m.T),dense(m)@R.T+t))
        r.append((round(float(u),3),pose_hits(P_,g)))
    return n,r
LIM={'hand':8,'fore':16,'gear':14,'other':18}
def worst(r):
    b={}
    for u,h in r:
        for d,a,c,p,v in h:
            k=(a,c); 
            if k not in b or d>b[k][0]: b[k]=(d,u,p,v)
    return b
if __name__=='__main__':
    import time; t0=time.time(); L=[a for a in sys.argv[1:] if a[0]!='-'] or open(HERE+'/data/use.txt').read().split(); lim=float(next((a[2:] for a in sys.argv if a[:2]=='-l'),15))
    with Pool(2) as p: R=dict(p.imap_unordered(two,L,chunksize=4))
    pickle.dump(R,open(TMP+'/collide.pkl','wb')); o=[]
    for n,r in R.items():
        for (a,c),(d,u,p,v) in worst(r).items():
            if d*1000>lim: o.append((d,n,a,c,u,v))
    o.sort(key=lambda x:-x[0]); print(len(L),'movements in',round(time.time()-t0),'s;',len(o),'pairs deeper than',lim,'mm in',len({x[1] for x in o}),'movements')
    for d,n,a,c,u,v in o: print(f'{d*1000:5.0f} mm {n:42s} {a:7s} in {c:7s} at {u:.2f}  way out ({v[0]*100:+.1f},{v[1]*100:+.1f},{v[2]*100:+.1f})')
