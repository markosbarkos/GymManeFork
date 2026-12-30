"""selfclip.py [slugs] : arms and legs that go into another part of the body"""
import sys; from here import HERE,TMP
from clip import *
def g(x):
    s=x[-1] if x[-1] in 'LR' else ''; k=x[:-1] if s else x
    if k=='hd' or (k[0]=='f' and k[1:].isdigit()): return 'hand'+s
    return {'fa':'fore'+s,'fb':'fore'+s,'em':'fore'+s,'wm':'hand'+s,'sm':'upper'+s,'hm':'thigh'+s,'km':'shin'+s,'ua':'upper'+s,'sh':'upper'+s,'th':'thigh'+s,'tk':'thigh'+s,'ca':'shin'+s,'cb':'shin'+s,'ft':'foot'+s,'to':'foot'+s,'head':'head','nk1':'head','nk2':'head'}.get(k,'trunk')
GR=np.array([g(x) for x in bn]); PAIR=[]
for s,o in(('L','R'),('R','L')):
    PAIR+=[(a+s,b) for a in('hand','fore') for b in('trunk','head','thighL','thighR','shinL','shinR','upper'+o,'fore'+o)]+[('foot'+s,b) for b in('trunk','thigh'+s,'shin'+o,'thigh'+o)]+[('shin'+s,b) for b in('shin'+o,'thigh'+o,'trunk')]+[('upper'+s,b) for b in('head','thighL','thighR')]
PAIR+=[('thighL','thighR')]; IXS={k:np.where(GR==k)[0] for k in set(GR)}
def two(n):
    d=load(n); loop=d['mode']=='loop'; us=np.arange(32)/32 if loop else (np.linspace(0,1,17) if d['mode']!='hold' else [0.]); best={}
    for u in us:
        RR,XX,_,_=key(d,float(u)); P_,_=rig.skin(V,N,WW,RR,XX); Nn=vnormals(P_,T); tr={}
        for a,b in PAIR:
            A,B=IXS[a],IXS[b]
            if b not in tr: tr[b]=(cKDTree(P_[B]),P_[B].min(0)-.02,P_[B].max(0)+.02)
            t,lo,hi=tr[b]; m=((P_[A]>lo)&(P_[A]<hi)).all(1)
            if not m.any(): continue
            q,i=t.query(P_[A][m],distance_upper_bound=.10); ok=np.isfinite(q)
            if not ok.any(): continue
            j=B[i[ok]]; w=P_[j]-P_[A][m][ok]; dep=(w*Nn[j]).sum(1); lat=np.sqrt(np.maximum(0,q[ok]**2-dep**2)); dep=np.where(lat<.035,dep,0); x=dep.max()
            if x>.02: c=int((dep>.02).sum()); y=best.get((a,b),(0,)); best[(a,b)]=(float(x),c,round(float(u),2),(y[3] if len(y)>3 else 0)+1) if x>y[0] else (*y[:3],y[3]+1)
    return n,best
if __name__=='__main__':
    L=sys.argv[1:] or open(HERE+'/data/use.txt').read().split()
    with Pool(2) as p: R=p.map(two,L,chunksize=4)
    o=[(v[0],n,a,b,*v[1:]) for n,r in R for (a,b),v in r.items()]; o.sort(reverse=True)
    for x in o: print(f'{x[0]*100:5.1f} cm {x[1]:40s} {x[2]:7s} in {x[3]:7s} {x[4]:3d} points at {x[5]:.2f}, {x[6]} moments')
