"""keeps what fitarms.py found (fits.json): the place, the turn and the elbow of each arm, in the frame of the chest"""
from here import HERE,TMP
import json,os,numpy as np
F=HERE+'/data/fits.json'
def load(): return json.load(open(F)) if os.path.exists(F) else {}
def save(key,arms,x,rotv,info=None):
    d=load(); o={}
    for i,sd in enumerate(arms):
        b=arms[sd]; y=np.asarray(x[7*i:7*i+7]); o[sd]=dict(g=(np.asarray(b['g'],float)+y[:3]*.1).round(5).tolist(),Rh=(rotv(y[3:6])@np.asarray(b['Rh'])).round(6).tolist(),hb=[list(map(float,b['hb'][0])),list(map(float,b['hb'][1]))],e=np.asarray(b['e'],float).round(5).tolist(),sw=round(float(np.degrees(y[6])+b.get('sw',0)),3),cl=list(map(float,b.get('cl',(0,0)))))
    d[key]=dict(arms=o,info=str(info) if info else ''); json.dump(d,open(F+'.new','w'),indent=0,sort_keys=True); os.replace(F+'.new',F)
