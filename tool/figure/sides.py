"""which movements train one side at a time, compared with the list in the app"""
import sys,os,json,re,pickle,numpy as np; from here import HERE,TMP,APP
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): from model import names,parent
ix={n:i for i,n in enumerate(names)}; P=[(ix[n],ix[n[:-1]+'R']) for n in names if n[-1]=='L' and n[:2] in('ha','hd','fa','ua','ca','ft','tk')]
import catalog; C=catalog.rows(); g=open(APP+'/lib/catalog/guide_moves.dart').read(); a=g.index('kOneSide'); one=set(re.findall(r"  '([^']+)',",g[a:g.index('};',a)]))
R={}
def kind(slug):
    if slug in R: return R[slug]
    d=pickle.load(open(HERE+f'/baked/{slug}.pkl','rb')); X=d['X']; K=len(X); L=np.stack([X[:,a] for a,_ in P],1); Q=np.stack([X[:,b] for _,b in P],1)*[-1,1,1]
    e=np.linalg.norm(L-Q,axis=-1).max(1); same=e.max()
    if d['mode']=='loop': alt=np.linalg.norm(L-np.roll(Q,K//2,0),axis=-1).max()
    else: alt=9.
    R[slug]=(d['mode'],same,alt); return R[slug]
for e in C:
    if not e[5]: continue
    m,s,a=kind(e[5]); k='both' if s<.09 else 'turns' if a<.12 else 'ONE'
    if (k=='ONE')!=(e[0] in one): print(f"{e[1]:55s} {e[0]:38s} {m:4s} picture {k:5s} (same {s:.2f} alt {a:.2f}) app {'one side' if e[0] in one else 'both'} | {e[3]} | {e[6][-1][:90]}")
