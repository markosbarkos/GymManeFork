"""sided.py : does the drawing show one side, both together, or both in turn? and does the app count it the same way?"""
import re,sys,pickle,numpy as np; from here import HERE,TMP,APP
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): import bake as B
A=APP+'/lib/'
c=open(A+'catalog/exercise_catalog.dart').read(); g=open(A+'catalog/guide_moves.dart').read(); i=g.index('kOneSide'); one=set(re.findall(r"'([^']+)'",g[i:g.index('};',i)])); i=c.index('kExerciseModes'); modes=dict(re.findall(r"'([^']+)':\s*'([^']+)'",c[i:c.index('};',i)]))
i=g.index('kFastMoves'); fast=set(re.findall(r"'([^']+)'",g[i:g.index('};',i)]))
BODY=[i for i,n in enumerate(B.rig.n) if not(n[0]=='f' and n[1:3].isdigit())]
def kind(slug):
    d=pickle.load(open(f'baked/{slug}.pkl','rb')); X=np.asarray(d['X'],float)[:,BODY]; Y=np.asarray(d['X'],float)[:,B.SWAP]*np.array([-1,1,1]); Y=Y[:,BODY]; f=lambda a,b:float(np.linalg.norm((a-a[:,:1]*[1,0,0])-(b-b[:,:1]*[1,0,0]),axis=-1).max())
    same=f(X,Y); n=len(X); turn=f(X,np.roll(Y,-(n//2),0)) if d['mode']=='loop' else 9.
    return ('both' if same<.12 else 'in turn' if turn<.12 else 'one side'),round(same,2),round(turn,2),d['mode']
K={}
for b in re.split(r'\n  (?:const )?Exercise\(',c)[1:]:
    f=lambda k:(re.search(k+r": '((?:[^'\\]|\\.)*)'",b) or [None,''])[1]
    a=f('art')
    if not a: continue
    if a not in K: K[a]=kind(a)
    k,s,t,m=K[a]; o=f('id') in one; md=modes.get(f('id'),'')
    if (k=='one side')!=o and md!='cardio': print(f'{"drawn "+k:16s} {"app: each side" if o else "app: together":16s} {m:5s} {s:5.2f} {t:5.2f} {f("id"):34s} {a:40s} {f("name")} {md} {"fast" if f("id") in fast else ""}')
