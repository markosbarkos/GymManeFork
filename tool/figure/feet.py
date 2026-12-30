"""feet.py [slugs] : how far every ankle bends (0 standing, positive toes pulled up toward the shin, negative pointed)"""
import sys; from here import HERE,TMP
from draw import *; import stage as ST
IX_=ST.IX
def bend(RR,XX,sd):
    sh=nrm(XX[IX_['ft'+sd]]-XX[IX_['ca'+sd]]); s0=rig.leg[sd]['Fs'][:,0]; Rs=RR[IX_['ca'+sd]]; f=RR[IX_['ft'+sd]]@np.array([0,0,1.]); n=Rs@np.array([1.,0,0]); f0=Rs@np.array([0,0,1.]); f_=nrm(f-n*(f@n)); f0=nrm(f0-n*(f0@n)); return float(np.degrees(np.arctan2(np.cross(f0,f_)@n,f0@f_)))*-1
def four(n):
    d=load(n); loop=d['mode']=='loop'; us=np.arange(24)/24 if loop else (np.linspace(0,1,9) if d['mode']!='hold' else [0.]); r=[]
    for u in us:
        RR,XX,_,_=key(d,float(u))
        for sd in 'LR': r.append((bend(RR,XX,sd),sd,round(float(u),2)))
    return n,max(r),min(r)
if __name__=='__main__':
    L=sys.argv[1:] or open(HERE+'/data/use.txt').read().split()
    from multiprocessing import Pool
    with Pool(2) as p: R=p.map(four,L,chunksize=8)
    print('pulled up most:'); [print(f'{a[0]:6.0f} {b[0]:6.0f} {n:44s} {a[1]} at {a[2]}') for n,a,b in sorted(R,key=lambda t:-t[1][0]) if a[0]>22]
    print('pointed most:'); [print(f'{b[0]:6.0f} {a[0]:6.0f} {n:44s} {b[1]} at {b[2]}') for n,a,b in sorted(R,key=lambda t:t[2][0]) if b[0]<-45]
