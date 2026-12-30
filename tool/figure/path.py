"""path.py slug joints u0 u1 n : the solved path of joints, with speed per step (mm)"""
import sys; from here import HERE,TMP
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()):
    from draw import *
    import bake as B
s,js,u0,u1,n=sys.argv[1],sys.argv[2].split(','),float(sys.argv[3]),float(sys.argv[4]),int(sys.argv[5]); e=B.BOOK[s]; I=[rig.n.index(j) for j in js]; P=[]
U=np.linspace(u0,u1,n)
for u in U: P.append(e.solve(float(u%1)).XX[I])
P=np.array(P)*1000; V=np.diff(P,axis=0)
print('u     ',*[f'{j:>26s}' for j in js])
for k in range(n-1): print(f'{U[k]:.4f}',*[f'{P[k,i,0]:6.0f}{P[k,i,1]:6.0f}{P[k,i,2]:6.0f} {np.linalg.norm(V[k,i]):6.1f}' for i in range(len(js))])
