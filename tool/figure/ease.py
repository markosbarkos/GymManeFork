"""ease.py [slugs] : where a wrist or a forearm would have to turn further than it can, the hand takes the handle a little more across the palm (bars) or turns on what it lies on (everything else). Writes ease.pkl, prints what is left"""
import sys,os,io,contextlib,pickle,time as TM; from here import HERE,TMP; os.environ['NOEASE']='1'
with contextlib.redirect_stdout(io.StringIO()): import swing as SW; from swing import *
def value(e,sd,M,loop):
    C,J=table(e,sd,M); v,P=path(C,loop); y=GRID[P] if len(P)>1 else GRID[[P[0]]]; y=smooth(y,loop) if len(y)>2 else y; c=np.array([np.interp(y[i],GRID,C[i]) for i in range(len(M))]); i=int(c.argmax()); return float(c.mean()+c.max()),J[i][int(np.abs(GRID-y[i]).argmin())],float(c.max())
def one(n):
    e=BOOK[n]; rig.cur=n; loop=e.mode=='loop'; N=1 if e.mode=='hold' else 12 if loop else 7; o=[]
    try: U,M=moments(e,N)
    except Exception as x: return [(n,'?',None,0,0,0,repr(x))]
    for sd in 'LR':
        if not all('g' in p['arm'+sd] and 'J' not in p['arm'+sd] and 'Rh' not in p['arm'+sd] for p,*_ in M): continue
        x=HB.spec(n,sd,M[0][0]['arm'+sd]); k=x['kind']; H=HB.H.setdefault(n,{}); was=H.get(sd); v0,j0,c0=value(e,sd,M,loop)
        if c0<1.6 or k=='free': 
            if c0>=1.6: o.append((n,sd,None,c0,c0,j0,j0))
            continue
        par,cand=('beta',(-6,0,8,14,20,26)) if k=='bar' else ('turn',tuple(range(-105,106,15)) if k=='touch' else tuple(range(-45,46,15))); best=(v0,None,j0,c0); now=x.get(par,0) or 0
        for t in cand:
            if t==now: continue
            H[sd]=dict(x,**{par:t})
            try: v,j,c=value(e,sd,M,loop)
            except Exception as z: continue
            v+=((t-now)/(26 if k=='bar' else 90 if k=='touch' else 24 if c0<6 else 60))**2*.6
            if v<best[0]-(.25 if k!='flat' else 1.2): best=(v,t,j,c)
        if was is None: H.pop(sd)
        else: H[sd]=was
        o.append((n,sd,None if best[1] is None else (par,float(best[1]),x),c0,best[3],j0,best[2]))
    return o
if __name__=='__main__':
    L=sys.argv[1:] or [l.strip() for l in open('use.txt')]; t=TM.time(); F=HERE+'/data/ease.pkl'; E_=pickle.load(open(F,'rb')) if os.path.exists(F) else {}
    with Pool(2) as p: R=[x for r in p.imap_unordered(one,L,chunksize=2) for x in r]
    for n in L: E_.pop((n,'L'),None); E_.pop((n,'R'),None)
    for r in R:
        if r[2]: E_[(r[0],r[1])]=r[2]
    pickle.dump(E_,open(F,'wb')); print(len(L),'in',round(TM.time()-t),'s;',sum(1 for r in R if r[2]),'hands eased'); R=[r for r in R if len(r)==7 and not isinstance(r[6],str)]; R.sort(key=lambda r:-r[4]); f=lambda j:'elbow %4.0f fore %4.0f wrist %4.0f side %4.0f arm %4.0f up %4.0f'%tuple(j[:6])
    for n,sd,b,c0,c1,j0,j1 in R[:int(os.environ.get('SHOW','90'))]: print(f"{n:42s}{sd} {('%s %.0f'%b[:2]) if b else '-':10s} {c0:7.1f} -> {c1:7.1f}  {f(j1)}")
