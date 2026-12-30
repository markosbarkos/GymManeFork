"""floor.py [slugs] : how far each part of the body is below the floor (cm, moment), from the solved movements; BAKED=folder"""
import sys,os; from here import HERE,TMP
from holds import *
_bn=[x for x in rig.n]; _W=WW.argmax(1); _nm=np.array([_bn[i] for i in _W])
def grp(n):
    k=n[:2]; s=n[-1] if n[-1] in 'LR' and n not in('pelvis',) else ''
    if n[0]=='f' and n[1:3].isdigit() or k in('hd',): return 'hand'+s
    if k in('fa','fb','em','wm'): return 'forearm'+s
    if k in('ua',): return 'upperarm'+s
    if k in('th','tk','hm'): return 'thigh'+s
    if k in('ca','cb'): return 'shin'+s
    if k in('km',): return 'knee'+s
    if k in('ft','to'): return 'shoe'+s
    if k in('sh','cl','sm'): return 'shoulder'+s
    return {'he':'head','nk':'neck'}.get(k,'trunk' if n!='pelvis' else 'hips')
GP=np.array([grp(n) for n in _nm]); GN=sorted(set(GP)); GI={g:np.where(GP==g)[0] for g in GN}
def parts(n,every=None):
    d=load(n); loop=d['mode']=='loop'; K=len(d['U']); us=np.arange(24)/24 if loop else np.linspace(0,1,13) if d['mode']!='hold' else [0.]; o={}
    for u in us:
        RR,XX,G_,W_=key(d,float(u)); P_,_=rig.skin(V,N,WW,RR,XX)
        for g in GN: y=float(P_[GI[g],1].min()); o.setdefault(g,[]).append(y)
    return n,us,{g:np.array(v) for g,v in o.items()}
if __name__=='__main__':
    L=sys.argv[1:] or open(HERE+'/data/use.txt').read().split(); lim=float(os.environ.get('LIM','.008'))
    from multiprocessing import Pool
    with Pool(2) as p: R=p.map(parts,L,chunksize=4)
    Z=[]
    for n,us,o in R:
        q=[(v.min(),g,float(us[int(v.argmin())])) for g,v in o.items() if v.min()<-lim]
        if q: q.sort(); Z.append((q[0][0],n,q))
    Z.sort()
    for w,n,q in Z: print(f'{n:36s}',' '.join(f'{g}:{y*100:.1f}@{u:.2f}' for y,g,u in q))
    print(len(Z),'of',len(L))
