import sys; from here import HERE,TMP
from body import *; from inkpy import *; from look_cfg import EX; from rz import tris
import collections, pyfqmr
V,F,G=human(muscle=1.0,weight=0.40,extra=EX)
B=[f for f,g in zip(F,G) if g=='body']
W=json.load(open(D+'rigs/default_weights.mhw'))['weights']
nm=list(W); wt=np.zeros((len(V),len(nm)),np.float32)
for k,b in enumerate(nm):
    for i,x in W[b]: wt[i,k]=x
wt/=np.maximum(1e-9,wt.sum(1,keepdims=True)); dom=wt.argmax(1)
face_b=('head','jaw','levator','oris','orbicularis','risorius','oculi','temporalis','special','tongue','eye')
def grp(b):
    s=b.split('.')[0]
    if s.startswith(face_b): return 'head'
    if s.startswith(('finger','metacarpal','wrist')): return 'hand'
    if s.startswith(('toe','foot')): return 'foot'
    return 'body'
gd=np.array([grp(b) for b in nm])[dom]
T=tris(B); cnt=collections.Counter()
part=np.array([ 'head' if (gd[t]=='head').all() else 'hand' if (gd[t]=='hand').all() else 'foot' if (gd[t]=='foot').all() else 'body' for t in T])
for p in ('head','hand','foot','body'):
    m=T[part==p]; print(p,'tris',len(m),'verts',len(np.unique(m)))
np.savez(HERE+'/data/p1.npz',V=V,T=T,part=part,wt=wt,nm=np.array(nm))
