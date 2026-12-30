"""sunk.py [slugs] : body parts inside the gear, gear inside other gear, and anything below the floor or floating, every movement"""
import sys; from here import HERE,TMP
from holds import *
from selfclip import GR
import ctypes
_w=ctypes.CDLL(HERE+'/c/wind.so').wind; _w.argtypes=[ctypes.c_void_p,ctypes.c_long,ctypes.c_void_p,ctypes.c_long,ctypes.c_void_p]
def inside(P,t):
    if not len(P): return np.zeros(0,bool)
    P=np.ascontiguousarray(P,float); w=np.zeros(len(P)); _w(P.ctypes.data,len(P),t.ctypes.data,len(t),w.ctypes.data); return np.abs(w)>.5
def three(n):
    d=load(n); loop=d['mode']=='loop'; us=np.arange(24)/24 if loop else (np.linspace(0,1,13) if d['mode']!='hold' else [0.]); best={}; low=[]; glow=[]
    M=[dense(m) for m in d['mesh']]; TR=[np.ascontiguousarray(np.asarray(m.V,float)[np.asarray(m.T)].reshape(-1,9)) for m in d['mesh']]; K=[cKDTree(x) for x in M]; B=[(np.asarray(m.V).min(0),np.asarray(m.V).max(0)) for m in d['mesh']]
    for u in us:
        RR,XX,G_,W_=key(d,float(u)); P_,_=rig.skin(V,N,WW,RR,XX); Nn=vnormals(P_,T); low.append(float(P_[:,1].min()))
        for gi,(R,o) in enumerate(G_):
            glow.append(float((M[gi]@R.T+o)[:,1].min()))
            q=(P_-o)@R; m=((q>B[gi][0])&(q<B[gi][1])).all(1); ix=np.where(m)[0]
            if len(ix):
                ix=ix[inside(q[ix],TR[gi])]
                if len(ix):
                    dep=K[gi].query(q[ix])[0]; nl=Nn[ix]@R
                    for g in set(GR[ix]):
                        k=GR[ix]==g; s=dep[k]; x=float(s.max())
                        if x<=.012: continue
                        # how far the part would have to go back along its own surface normal to be free again
                        a=q[ix][k]; v=nrm((nl[k]*s[:,None]).sum(0)); t=0.; e=a
                        while t<.24:
                            e=e[inside(e-v*(t+.01),TR[gi])]
                            if len(e)<4: break
                            t+=.01
                        x=max(t,.0); y=best.get((g,gi),(0,0,0,0))
                        if x>.009: best[(g,gi)]=(x,int((s>.012).sum()),round(float(u),2),y[3]+1) if x>y[0] else (*y[:3],y[3]+1)
            for gj,(R2,o2) in enumerate(G_):
                if gj==gi: continue
                w=M[gj]@R2.T+o2; q=(w-o)@R; m=((q>B[gi][0])&(q<B[gi][1])).all(1)
                if not m.any(): continue
                q=q[m]; q=q[inside(q,TR[gi])]
                if not len(q): continue
                dep=K[gi].query(q)[0]; x=float(dep.max())
                if x>.012: y=best.get((f'piece{gj}',gi),(0,0,0,0)); best[(f'piece{gj}',gi)]=(x,int((dep>.012).sum()),round(float(u),2),y[3]+1) if x>y[0] else (*y[:3],y[3]+1)
    return n,best,(min(low),max(low)),(min(glow) if glow else 0.),len(us)
if __name__=='__main__':
    L=sys.argv[1:] or open(HERE+'/data/use.txt').read().split()
    from multiprocessing import Pool
    with Pool(2) as p: R=p.map(three,L,chunksize=4)
    o=[(v[0],n,a,b,*v[1:],m) for n,r,_,_,m in R for (a,b),v in r.items()]; o.sort(reverse=True)
    for x in o: print(f'{x[0]*100:5.1f} cm {x[1]:40s} {x[2]:8s} in piece {x[3]:2d} {x[4]:4d} points at {x[5]:.2f}, {x[6]} of {x[7]} moments')
    print(); print('below the floor (body):'); [print(f'{lo*100:6.1f} cm {n}') for lo,n in sorted((l[0],n) for n,_,l,_,_ in R) if lo<-.012]
    print('below the floor (gear):'); [print(f'{g*100:6.1f} cm {n}') for g,n in sorted((g,n) for n,_,_,g,_ in R) if g<-.012]
    print('never touching the floor or leaving it, without gear:'); [print(f'{l[0]*100:6.1f} .. {l[1]*100:5.1f} cm {n}') for n,_,l,_,_ in R if not load(n)['mesh'] and l[1]>.015]
