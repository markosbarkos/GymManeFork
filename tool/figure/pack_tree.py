"""which joint hangs on which, and how far apart they are (shared by pack.py and bake.py)"""
import sys; from here import HERE,TMP
import numpy as np, io, contextlib
with contextlib.redirect_stdout(io.StringIO()): from stage import *; from model import names,parent
par=np.array(parent,int); J=rig.J
OFF=np.array([J[i]-J[p] if p>=0 else J[i]*0 for i,p in enumerate(par)])
for sd in 'LR':
    for a,b in (('tk','th'),('cb','ca'),('ua','sh'),('fb','fa')): OFF[IX[a+sd]]=0
    for c,p,b in (('ca','tk','th'),('ft','cb','ca'),('fa','ua','sh'),('hd','fb','fa'),('em','ua','sh'),('wm','fb','fa'),('km','tk','th')): par[IX[c+sd]]=IX[p+sd]; OFF[IX[c+sd]]=J[IX[c+sd]]-J[IX[b+sd]]
