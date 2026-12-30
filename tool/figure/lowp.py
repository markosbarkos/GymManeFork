"""lowp.py slug [mod] : lowest point of feet, legs, arms and body at every key, in cm"""
import sys,io,contextlib; from here import HERE,TMP
with contextlib.redirect_stdout(io.StringIO()): exec(f"from {sys.argv[2] if len(sys.argv)>2 else 'moves_smooth'} import *")
e=BOOK[sys.argv[1]]; K=getattr(e,'keys',48) if e.mode=='loop' else 33; o=[]
for i in range(K):
    c=e.solve(i/K if e.mode=='loop' else i/(K-1)); P_,_=rig.skin(V,N,WW,c.RR,c.XX); y=P_[:,1]*100; l=BODY['legs']&~BODY['feet']; a=BODY['arms']; L_=P_[:,0]>c.XX[0][0]
    side=np.array([1 if n[-1]=='L' else -1 if n[-1]=='R' else 0 for n in rig.n]); own=side[np.argmax(WW,1)]
    o.append(f"{i:2d} footL {y[BODY['feet']&(own>0)].min():5.1f} footR {y[BODY['feet']&(own<0)].min():5.1f} legL {y[l&(own>0)].min():5.1f} legR {y[l&(own<0)].min():5.1f} armL {y[a&(own>0)].min():5.1f} armR {y[a&(own<0)].min():5.1f} body {y[~l&~a&~BODY['feet']].min():5.1f}")
print('\n'.join(o))
