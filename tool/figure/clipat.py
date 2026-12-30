"""clipat.py slug ... : how deep and where, moment by moment, with the table of today"""
import sys; from here import HERE,TMP
import clear as C, pickle, numpy as np
from clear import *
D=pickle.load(open(HERE+'/data/clear.pkl','rb'))
for n in sys.argv[1:]:
    e=BOOK[n]; H=held(e); loop=e.mode=='loop'; print(n)
    for u in (np.arange(24)/24 if loop else np.linspace(0,1,17)):
        off=offat(D[n],float(u),loop) if n in D else (np.zeros(3),np.zeros(3)); c=e.solve(float(u),off); P_,_=rig.skin(V,N,WW,c.RR,c.XX); Nn=vnormals(P_,T); s=''
        for gi,((h,g),(l,r)) in enumerate(zip(e.gear,H)):
            if not(l or r): continue
            m=(grp!='hand')&(grp!='fore'); ix=np.where(m)[0]; t=cKDTree(P_[ix]); R,o=h(c); G_=g.V@R.T+np.asarray(o,float); q,i=t.query(G_,distance_upper_bound=.14); ok=np.isfinite(q)
            if not ok.any(): continue
            j=ix[i[ok]]; w=P_[j]-G_[ok]; dep=(w*Nn[j]).sum(1); lat=np.sqrt(np.maximum(0,q[ok]**2-dep**2)); dep=np.where(lat<.05,dep,0); k=dep.argmax()
            if dep[k]>.012: s+=f' g{gi} {dep[k]*100:.1f}cm {bn[j[k]]} at {np.round(G_[ok][k],2)} out {np.round(Nn[j[k]],1)}'
        print(f'  {u:.2f} L{np.round(off[0]*100,1)} R{np.round(off[1]*100,1)} reach {c.info["armL"]:.3f} {c.info["armR"]:.3f}{s}')
