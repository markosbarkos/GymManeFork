"""every movement with all layers; the way the elbows point (made by swing.py) comes last"""
from here import HERE,TMP
from moves_grip import *
import os as _os, pickle as _pk, stage as _st
# ================================================================ the small detours of the hands that keep weights out of the body (table made by clear.py)
_st.OFFS.clear()
if _os.path.exists(HERE+'/data/clear.pkl') and not _os.environ.get('NOCLEAR'): _st.OFFS.update(_pk.load(open(HERE+'/data/clear.pkl','rb')))
# ================================================================ a smith bar only goes up and down: its rails stand where the bar has room all the way
def rails(slugs):
    for sl in slugs.split():
        o=_st.OFFS.get(sl)
        if o is None: continue
        z=float(np.asarray(o)[...,2].max()); _st.OFFS[sl]=np.broadcast_to(np.array([0,0,z]),np.asarray(o).shape).copy(); e=BOOK[sl]; done=0
        for i,(h,g) in enumerate(e.gear):
            lo,hi=g.V.min(0),g.V.max(0)
            if hi[1]>1.4 and hi[0]>.6 and lo[1]<.1: e.gear[i]=((lambda h:lambda c:(lambda r:(r[0],np.asarray(r[1],float)+np.array([0,0,z])))(h(c)))(h),g); done+=1
        assert done==1,(sl,done)
rails('smith-shrug smith-machine-romanian-deadlift smith-upright-row')
# ================================================================ the tapping hand lies on the front of the other shoulder
def tapon(slug,times,to=(.0,.020,.140),M=48):
    e=BOOK[slug]; z=np.zeros(3); o=np.zeros((M,2,3)); st=lambda x:ease_(min(1,max(0,x)))
    for i,(a,b) in enumerate((('L','R'),('R','L'))):
        t0,t1,t2,t3=times[i]
        for k in range(M):
            u=k/M; w=st((u-t0)/(t1-t0))*(1-st((u-t2)/(t3-t2)))
            if w<=0: continue
            c=e.solve(u,(z,z)); R=c.RR[IX['sp5']]; o[k,i]=w*(c.XX[IX['ua'+b]]+R@(np.array(to)*np.array([sg(a),1,1]))-c.grip(a))
    _st.OFFS[slug]=o
if not _os.environ.get('NOCLEAR'): tapon('plank-shoulder-tap',((.09,.21,.29,.41),(.59,.71,.79,.91))); tapon('push-up-shoulder-tap',((.45,.53,.57,.65),(.75,.83,.87,.95)))
def eases():
    if _os.environ.get('NOEASE') or not _os.path.exists(HERE+'/data/ease.pkl'): return
    import handbook as HB
    for (n,sd),(par,v,x) in _pk.load(open(HERE+'/data/ease.pkl','rb')).items():
        c=HB.H.get(n,{}).get(sd) or x
        if c['kind']==x['kind']: HB.H.setdefault(n,{})[sd]=dict(c,**{par:v})
eases()
def swings():
    if not _os.environ.get('NOSWING') and _os.path.exists(HERE+'/data/swing.pkl'): SWING.update(_pk.load(open(HERE+'/data/swing.pkl','rb')))
swings()
# ================================================================ last of all: movements after real people, everything that lies on the floor on the floor (needs the elbow directions from above)
if not _os.environ.get('NOREAL'): from moves_real import *; from moves_own import *
def hinges():
    if not _os.environ.get('NOHINGE') and _os.path.exists(HERE+'/data/hinge.pkl'): from stage import HINGE; HINGE.update(_pk.load(open(HERE+'/data/hinge.pkl','rb')))
hinges()
