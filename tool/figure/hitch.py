"""hitch.py [slugs] : a joint that slows down and speeds up again within a quarter of a second (metres per second lost, at the app's own tempo)"""
import sys; from here import HERE,TMP
from draw import *; import tempo
nm=rig.n; ix={n:i for i,n in enumerate(nm)}; J=[n for n in nm if n[:2] in('ca','fa','hd','ft','he','th','ua','sp','pe')]; K=[ix[n] for n in J]
def one(n):
    d=load(n)
    if d['mode']=='hold': return n,[],0
    sec=tempo.of(n,d['mode'])[0]; loop=d['mode']=='loop'; f=120; N=int(round(sec*f)) if loop else int(round(sec*f/2))+1; t=np.arange(N)/f
    us=t/sec if loop else (1-np.cos(2*np.pi*t/sec))/2; X=np.array([key(d,float(min(1,u)))[1][K] for u in us])
    if loop: X=np.vstack([X,X[:40]])
    V_=np.linalg.norm(np.diff(X,axis=0),axis=2)*f; g=np.array([1,2,3,2,1])/9; w=30; o=[]
    for j,name in enumerate(J):
        v=np.convolve(np.pad(V_[:,j],2,mode='edge'),g,'valid'); m=len(v); best=(0,0)
        L=np.array([v[max(0,i-w):i+1].max() for i in range(m)]); R=np.array([v[i:i+w+1].max() for i in range(m)]); dip=np.minimum(L,R)-v; dip[:2]=0; dip[-2:]=0; D=np.diff(X[:,j],axis=0)
        for i in np.argsort(-dip)[:60]:      # turning round is no hitch: only where it goes on in the same direction
            i=int(i); a=i-int(v[max(0,i-w):i+1][::-1].argmax()); b=i+int(v[i:i+w+1].argmax()); c=D[a]@D[b]/(np.linalg.norm(D[a])*np.linalg.norm(D[b])+1e-12)
            if c>.35: break
        else: continue
        # only dips whose two shoulders lie closer than a quarter of a second
        a=i-int(v[max(0,i-w):i+1][::-1].argmax()); b=i+int(v[i:i+w+1].argmax())
        o.append((round(float(dip[i]),3),name,round(float(us[min(i,len(us)-1)]),3),round(float(v[a]),2),round(float(v[i]),2),round(float(v[b]),2)))
    o.sort(reverse=True); return n,o[:2],sec
if __name__=='__main__':
    L=sys.argv[1:] or [l.strip() for l in open('use.txt')]
    with Pool(2) as p: R=[r for r in p.map(one,L,chunksize=4) if r[1]]
    R.sort(key=lambda r:-r[1][0][0])
    for n,o,sec in R[:int(os.environ.get('SHOW','110'))]: print(f'{o[0][0]:6.2f} {n:44s} {sec:5.2f} s ',*[f'{b} {c} ({x}>{y}>{z})' for a,b,c,x,y,z in o])
