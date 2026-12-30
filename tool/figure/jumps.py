"""jumps.py [slugs] : places where the solver leaps from one way of bending an arm or a leg to another (straight from the descriptions, 121 moments each)"""
import sys,os,io,contextlib; from here import HERE,TMP
with contextlib.redirect_stdout(io.StringIO()): from moves_end import *
from multiprocessing import Pool
J=[a+b for a in('ca','fa','hd','ft') for b in 'LR']+['sp5','head']; K=[IX[n] for n in J]; M=241
def one(n):
    e=BOOK[n]
    if e.mode=='hold': c=e.solve(0.); return n,[],max(c.info['armL'],c.info['armR'])
    t=np.arange(M)/(M-1); us=t if e.mode=='loop' else (1-np.cos(np.pi*t))/2; X=[];r=[]
    for u in us: c=e.solve(float(u)); X.append(c.XX[K]*1000); r.append((c.info['armL'],c.info['armR'],c.info['legL'],c.info['legR']))
    X=np.array(X); r=np.array(r); v=np.linalg.norm(np.diff(X,axis=0),axis=2); o=[]
    for j,name in enumerate(J):
        a=v[:,j]; q=np.pad(a,3,mode='edge'); near=np.median(np.stack([q[k:k+len(a)] for k in (0,1,2,4,5,6)]),axis=0); ex=a-near*1.6; i=int(ex.argmax())
        if ex[i]>2.5: o.append((round(float(ex[i]),1),name,round(float(us[i]),3),round(float(near[i]),1)))
    o.sort(reverse=True); return n,o[:3],float(r[:,:2].max())
if __name__=='__main__':
    L=sys.argv[1:] or [l.strip() for l in open(HERE+'/data/use.txt')]; bad=[]
    with Pool(2) as p:
        for n,o,m in p.imap_unordered(one,L,chunksize=4):
            if o: bad.append((o[0][0],n,o,m))
    for a,n,o,m in sorted(bad,reverse=True): print(f'{a:6.1f} mm {n:44s}',*[f'{b} {c} (+{d}, usual {f})' for d,b,c,f in o],f'arm {m:.4f}')
    print(len(L),'checked,',len(bad),'leap')
