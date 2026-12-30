"""names of the solved movements whose gear is not the gear of today: stale.py"""
import sys,os,io,contextlib,pickle,hashlib; from here import HERE,TMP
with contextlib.redirect_stdout(io.StringIO()): from moves_true import *
def h(m): return hashlib.md5(np.round(np.asarray(m.V),5).tobytes()+np.asarray(m.T).astype(int).tobytes()+b''.join(np.round(np.asarray(l[0]),5).tobytes()+np.round(np.broadcast_to(l[1],np.shape(l[0])),4).tobytes()+np.round(np.broadcast_to(l[2],np.shape(l[0])),4).tobytes()+str(l[3]).encode() for l in m.L)).hexdigest()
for n in open(HERE+'/data/use.txt').read().split():
    d=pickle.load(open(HERE+f'/baked/{n}.pkl','rb')); e=BOOK[n]
    if [h(g) for _,g in e.gear]!=[h(g) for g in d['mesh']]: print(n)
