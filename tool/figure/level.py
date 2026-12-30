"""level.py [slugs] : how low every part of the body comes, for movements that go below the floor"""
import sys; from here import HERE,TMP
from selfclip import *
names=['handL','handR','foreL','foreR','upperL','upperR','trunk','head','thighL','thighR','shinL','shinR','footL','footR']; IG={k:np.where(GR==k)[0] for k in names}; KN={sd:np.where((GR=='shin'+sd)|(GR=='thigh'+sd))[0] for sd in 'LR'}
def lv(n):
    d=load(n); loop=d['mode']=='loop'; us=np.arange(24)/24 if loop else (np.linspace(0,1,13) if d['mode']!='hold' else [0.]); r=[]
    for u in us:
        RR,XX,_,_=key(d,float(u)); P_,_=rig.skin(V,N,WW,RR,XX); r.append([float(P_[IG[k],1].min()) for k in names])
    return n,np.array(r)
if __name__=='__main__':
    L=sys.argv[1:] or open(HERE+'/data/use.txt').read().split()
    with Pool(2) as p: R=p.map(lv,L,chunksize=4)
    R=[(a.min(),n,a) for n,a in R if a.min()<-.02]; R.sort(key=lambda t:t[0])
    for m,n,a in R:
        g='gear' if load(n)['mesh'] else ''; lo=a.min(0); print(f'{n:40s} {g:4s} '+' '.join(f'{k}:{v*100:.0f}' for k,v in sorted(zip(names,lo),key=lambda t:t[1]) if v<.06))
