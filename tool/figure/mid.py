"""mid.py [slugs] : how far the drawing between two key moments is from the movement as it was made (mm), for every loop; shows where a loop needs more key moments"""
import sys; from here import HERE,TMP
import io,contextlib,time
with contextlib.redirect_stdout(io.StringIO()):
    from draw import *
    import bake as B, tempo
from multiprocessing import Pool
def one(n):
    d=load(n); e=B.BOOK[n]
    if d['mode']!='loop' or getattr(e,'both',0): return None
    K=len(d['U']); best=[]
    try:
        dq=np.abs((np.asarray(d['Q'])*np.roll(np.asarray(d['Q']),-1,0)).sum(-1)); dx=np.linalg.norm(np.roll(d['X'],-1,0)-d['X'],axis=-1).max(1); a=np.degrees(2*np.arccos(np.clip(dq,0,1))).max(1); w=np.argsort(-(a+dx*120))[:14]
        for k in w:
            u=(k+.5)/K; X=key(d,float(u))[1]; c=e.solve(float(u)); r=np.linalg.norm(X-c.XX,axis=1)*1000; r[[i for i,m in enumerate(rig.n) if m[0]=='f' and m[1:3].isdigit()]]=0; j=int(r.argmax()); best.append((round(float(r[j]),1),rig.n[j],int(k)))
    except Exception as x: return (n,[(999.,repr(x),0)],K)
    best.sort(reverse=True); return n,best[:3],K
if __name__=='__main__':
    t=time.time(); L=sys.argv[1:] or [l.strip() for l in open(HERE+'/data/use.txt')]
    with Pool(2) as p: R=[r for r in p.imap_unordered(one,L,chunksize=2) if r]
    R.sort(key=lambda r:-r[1][0][0])
    for n,b,K in R[:int(os.environ.get('SHOW','60'))]: print(f'{b[0][0]:6.1f} mm {"calm" if n in B.CALM else "    "} {n:42s} keys {K:3d} {tempo.of(n,"loop")[0]:5.2f} s ',b)
    print(len(R),'loops',round(time.time()-t),'s')
