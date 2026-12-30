"""even.py: movements that should be the same left and right but are not (mm)"""
import sys,io,contextlib; from here import HERE,TMP
with contextlib.redirect_stdout(io.StringIO()): from bake import *
from model import names
ix={n:i for i,n in enumerate(names)}; P=[n[:-1] for n in names if n[-1]=='L' and not(n[0]=='f' and n[1].isdigit())]; A=[ix[n+'L'] for n in P]; B=[ix[n+'R'] for n in P]
def one(n):
    e=BOOK[n]; r=[]
    for u in (0.,.35,.7,1.) if e.mode!='loop' else (0.,.13,.4,.8): X=e.solve(u%1. if e.mode=='loop' else u).XX; r.append(np.linalg.norm(X[A]-X[B]*[-1,1,1],axis=1))
    r=np.array(r); i,j=np.unravel_index(r.argmax(),r.shape); return n,r.max()*1000,P[j]
if __name__=='__main__':
    use=[l.strip() for l in open(HERE+'/data/use.txt')]
    with Pool(2) as p: R=p.map(one,use,chunksize=8)
    R.sort(key=lambda r:-r[1]); print(len([r for r in R if r[1]<1]),'exactly even;',len([r for r in R if r[1]>150]),'one-sided or turning'); print([(n,round(m),j) for n,m,j in R if 1<=m<=150])
