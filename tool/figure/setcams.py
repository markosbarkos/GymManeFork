"""setcams.py [slugs] : where a movement is looked at from (data/cams.json: turn, tilt), written into movements that are solved already"""
from here import HERE,TMP
import json,pickle,os,sys
C=json.load(open(HERE+'/data/cams.json')); n_=0
for n in sys.argv[1:] or C:
    f=HERE+f'/baked/{n}.pkl'
    if n not in C or not os.path.exists(f): continue
    d=pickle.load(open(f,'rb')); c=tuple(C[n])
    if tuple(d['cam'])!=c: d['cam']=c; d.pop('box',None); pickle.dump(d,open(f,'wb')); n_+=1
print(n_,'changed')
