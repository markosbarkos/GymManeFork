"""linkcheck.py [slugs] : cables, bands, ropes and towels that end in a hand: the angle between the fist's axis and the pull (90 = square to it), at the start, the middle and the end"""
import sys,io,contextlib; ARGS__=sys.argv[1:]; from here import HERE,TMP
with contextlib.redirect_stdout(io.StringIO()): from moves_end import *
import handbook as HB
def ends(c,fn):
    P=np.asarray(fn(c),float); o=[]
    for sd in 'LR':
        d=np.linalg.norm(P-c.grip(sd),axis=1); i=int(d.argmin())
        if d[i]<.012: o.append((sd,i,len(P),P))
    return o
if __name__=='__main__':
    for n in ARGS__ or [l.strip() for l in open(HERE+'/data/use.txt')]:
        e=BOOK[n]
        if not e.links: continue
        R={}
        for u in((0,.25,.5,.75) if e.mode=='loop' else (0,.5,1.) if e.mode=='rep' else (0,)):
            c=e.solve(u)
            for j,(r,t_,fn) in enumerate(e.links):
                for sd,i,m,P in ends(c,fn):
                    la=nrm(c.ax(sd,'lat')); g=c.grip(sd); k=[]
                    for q in(i-1,i+1):
                        if 0<=q<m and np.linalg.norm(P[q]-g)>.004: k.append(round(float(np.degrees(np.arccos(np.clip(nrm(P[q]-g)@la,-1,1))))))
                    R.setdefault((j,sd,round(r*100,2),i,m),[]).append(k)
        for (j,sd,r,i,m),v in R.items():
            sp=HB.spec(n,sd,dict(curl=.95)); print(f"{n:42s} link {j} r {r} {sd} point {i}/{m} fist r {sp.get('r')} angles {v}")
