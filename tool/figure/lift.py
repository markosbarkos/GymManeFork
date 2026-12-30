"""lift.py [slugs] : which half of a repetition lifts the load (1: from the start to the end position, -1: on the way back, 0: neither), from the work done against gravity, cables, bands and machines"""
import sys,os,pickle,numpy as np; from here import HERE,TMP
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): from stage import IX
import os
B=os.environ.get('BAKED',HERE+'/baked')+'/'
# share of the body weight in each part, by the joint it hangs on
MASS={'pelvis':.14,'sp2':.07,'sp4':.12,'sp5':.12,'head':.08,'thL':.10,'thR':.10,'caL':.045,'caR':.045,'ftL':.015,'ftR':.015,'uaL':.028,'uaR':.028,'faL':.016,'faR':.016,'hdL':.006,'hdR':.006}
NONE=set('''cross-body-shoulder-stretch overhead-triceps-stretch wrist-flexor-stretch neck-side-stretch chin-tuck childs-pose cobra-stretch cat-cow-stretch butterfly-stretch figure-four-stretch hamstring-stretch
seated-forward-fold-stretch toe-touch kneeling-hip-flexor-stretch standing-quad-stretch doorway-chest-stretch wall-calf-stretch knee-to-chest-stretch open-book-stretch thread-the-needle side-plank-rotation shoulder-blade-squeeze pelvic-tilt wrist-prep downward-dog body-saw band-pass-through'''.split())
PUSH=set('leg-press-calf-raise standing-side-leg-lift standing-leg-kickback hip-abduction-machine hip-adduction-machine machine-chest-press incline-chest-press-machine decline-chest-press-machine machine-shoulder-press machine-row machine-biceps-curl machine-triceps-extension machine-lateral-raise pec-deck reverse-pec-deck leg-extension seated-leg-curl leg-curl handgrip self-resisted-curl towel-biceps-curl machine-glute-kickback'.split())
def work(d):
    X=d['X']; W=0.; 
    for j,m in MASS.items(): W+=75*m*9.81*(X[-1,IX[j],1]-X[0,IX[j],1])
    for m,(_,R,t) in zip(d['mesh'],d['gear']):
        c=m.V.mean(0); y=(R@c+t)[:,1]; size=np.ptp(m.V,axis=0); kg=float(np.clip(np.prod(np.maximum(size,.03))*2200,2,60)); W+=kg*9.81*(y[-1]-y[0])
    for r,P in d['wires']:
        L=np.linalg.norm(np.diff(P,axis=1),axis=2).sum(1); W+=(260 if r<.007 else 160)*(L[-1]-L[0])
    return W
def lift(d):
    if d['mode']!='rep' or d['slug'] in NONE: return 0,0.
    W=work(d)
    if d['slug'] in PUSH: return 1,W
    return (0 if abs(W)<6 else 1 if W>0 else -1),W
if __name__=='__main__':
    L=sys.argv[1:] or [l.strip() for l in open(HERE+'/data/use.txt')]; o={1:[],0:[],-1:[]}
    for n in L:
        d=pickle.load(open(f'{B}{n}.pkl','rb'))
        if d['mode']!='rep': continue
        s,W=lift(d); o[s].append((round(W),n))
    for s in o: print(f'== {s}: {len(o[s])}'); print(' '.join(f'{n}({w})' for w,n in sorted(o[s],key=lambda x:abs(x[0]))))
