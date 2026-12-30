"""simple solids for the gym gear: every one is V (metres), T, sharp edges (lines) and a tone"""
import numpy as np
from solve import nrm,orth,rot,minrot
def _grid(nu,nv,f,closeu=False,closev=False):
    V=[];T=[]
    for i in range(nu+(0 if closeu else 1)):
        for j in range(nv+(0 if closev else 1)): V.append(f(i/nu,j/nv))
    mu=nu if closeu else nu+1; mv=nv if closev else nv+1
    for i in range(nu):
        for j in range(nv):
            a=(i%mu)*mv+(j%mv); b=((i+1)%mu)*mv+(j%mv); c=(i%mu)*mv+((j+1)%mv); d=((i+1)%mu)*mv+((j+1)%mv); T+=[(a,b,c),(b,d,c)]
    return np.array(V,float),np.array(T,np.int32)
class Solid:
    """V,T,N smooth per group; L: list of (points idx polylines, n1, n2)"""
    def __init__(s): s.V=[];s.N=[];s.T=[];s.C=[];s.L=[];s.n=0
    def add(s,V,T,N,tone):
        V=np.asarray(V,float); s.V.append(V); s.N.append(np.asarray(N,float)); s.T.append(np.asarray(T,np.int32)+s.n); s.C.append(np.full(len(V),float(tone))); s.n+=len(V)
    def edge(s,P,n1,n2,a=1.): s.L.append((np.asarray(P,float),np.asarray(n1,float),np.asarray(n2,float),a))
    def join(s,o,R=np.eye(3),t=(0,0,0)):
        t=np.asarray(t,float)
        for V,N,T,C in zip(o.V,o.N,o.T,o.C): s.V.append(V@R.T+t); s.N.append(N@R.T); s.T.append(T+s.n); s.C.append(C)
        s.n+=o.n
        for P,a,b,k in o.L: s.L.append((P@R.T+t,a@R.T,b@R.T,k))
        return s
    def done(s):
        s.V=np.vstack(s.V); s.N=np.vstack(s.N); s.T=np.vstack(s.T); s.C=np.concatenate(s.C); return s
def flat(V,T):
    n=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); n/=np.maximum(1e-12,np.linalg.norm(n,axis=1,keepdims=True)); return V[T].reshape(-1,3),np.arange(len(T)*3).reshape(-1,3),np.repeat(n,3,0)
def box(lo,hi,tone=74,cell=.07,skip=()):
    """box with its own edges; skip: faces to leave out ('-y' …)"""
    lo,hi=np.array(lo,float),np.array(hi,float); s=Solid(); ax='xyz'
    for k in range(3):
        for sg in (-1,1):
            if ('-' if sg<0 else '+')+ax[k] in skip: continue
            u,v=(k+1)%3,(k+2)%3; n=np.zeros(3); n[k]=sg; nu=max(1,int(np.ceil((hi[u]-lo[u])/cell))); nv=max(1,int(np.ceil((hi[v]-lo[v])/cell)))
            def f(a,b):
                p=np.zeros(3); p[k]=hi[k] if sg>0 else lo[k]; p[u]=lo[u]+(hi[u]-lo[u])*(a if sg>0 else 1-a); p[v]=lo[v]+(hi[v]-lo[v])*b; return p
            V,T=_grid(nu,nv,f); s.add(V,T,np.tile(n,(len(V),1)),tone)
    for k in range(3):
        u,v=(k+1)%3,(k+2)%3; m=max(2,int(np.ceil((hi[k]-lo[k])/.05))+1)
        for su in (0,1):
            for sv in (0,1):
                P=np.zeros((m,3)); P[:,k]=np.linspace(lo[k],hi[k],m); P[:,u]=(lo,hi)[su][u]; P[:,v]=(lo,hi)[sv][v]; n1=np.zeros(3); n2=np.zeros(3); n1[u]=2*su-1; n2[v]=2*sv-1; s.edge(P,n1,n2)
    return s
def rod(a,b,r,tone=100,n=10,cell=.05,caps=True,r2=None):
    """round bar from a to b"""
    a,b=np.array(a,float),np.array(b,float); r2=r if r2 is None else r2; d=nrm(b-a); u=orth((.31,.9,.29) if abs(d[1])<.8 else (1,.1,.2),d); w=np.cross(d,u); L=np.linalg.norm(b-a); m=max(1,int(np.ceil(L/cell))); s=Solid()
    c=lambda t:np.cos(2*np.pi*t)*u+np.sin(2*np.pi*t)*w
    V,T=_grid(m,n,lambda i,j:a+d*L*i+c(j)*(r+(r2-r)*i),closev=True); N=np.array([c(j/n) for _ in range(m+1) for j in range(n)]); T=T[:,::-1] if np.dot(np.cross(V[T[0,1]]-V[T[0,0]],V[T[0,2]]-V[T[0,0]]),N[T[0,0]])<0 else T; s.add(V,T,N,tone)
    if caps:
        k=max(12,n)
        for p,nn,rr in ((a,-d,r),(b,d,r2)):
            ring=np.array([p+c(j/n)*rr for j in range(n)]); V=np.vstack([ring,p]); T=np.array([(j,(j+1)%n,n) for j in range(n)]); 
            if np.dot(np.cross(V[T[0,1]]-V[T[0,0]],V[T[0,2]]-V[T[0,0]]),nn)<0: T=T[:,::-1]
            s.add(V,T,np.tile(nn,(len(V),1)),tone)
            P=np.array([p+c(j/24)*rr for j in range(25)]); s.L.append((P,np.tile(nn,(25,1)),np.array([c(j/24) for j in range(25)]),1.))
    return s
def disc(p,d,r,h,tone=84,n=28,hole=.0,rings=()):
    """plate: centre p, axis d, radius r, thickness h, with raised rim lines"""
    p=np.array(p,float); d=nrm(d); s=Solid(); u=orth((.31,.9,.29) if abs(d[1])<.8 else (1,.1,.2),d); w=np.cross(d,u); c=lambda t:np.cos(2*np.pi*t)*u+np.sin(2*np.pi*t)*w; a,b=p-d*h/2,p+d*h/2
    V,T=_grid(1,n,lambda i,j:a+d*h*i+c(j)*r,closev=True); N=np.array([c(j/n) for _ in range(2) for j in range(n)]); s.add(V,T if np.dot(np.cross(V[T[0,1]]-V[T[0,0]],V[T[0,2]]-V[T[0,0]]),N[T[0,0]])>0 else T[:,::-1],N,tone)
    rad_=[r*k for k in (1,.72,.42,.16)]
    for q,nn in ((a,-d),(b,d)):
        V,T=_grid(3,n,lambda i,j:q+c(j)*rad_[int(round(i*3))],closev=True); V=np.vstack([V,q]); T=np.vstack([T,[(3*n+j,3*n+(j+1)%n,len(V)-1) for j in range(n)]])
        g=np.einsum('ij,j->i',np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]),nn); T=np.where((g<0)[:,None],T[:,::-1],T); s.add(V,T,np.tile(nn,(len(V),1)),tone)
        P=np.array([q+c(j/40)*r for j in range(41)]); s.L.append((P,np.tile(nn,(41,1)),np.array([c(j/40) for j in range(41)]),1.))
        for f in rings: P=np.array([q+c(j/32)*r*f for j in range(33)]); s.L.append((P,np.tile(nn,(33,1)),np.tile(nn,(33,1)),.6))
    return s
def ball(p,r,tone=80,n=18,m=12):
    p=np.array(p,float); V,T=_grid(m,n,lambda i,j:p+r*np.array([np.sin(np.pi*i)*np.cos(2*np.pi*j),np.cos(np.pi*i),np.sin(np.pi*i)*np.sin(2*np.pi*j)]),closev=True); N=(V-p)/r
    T=np.where(T<n,0,np.where(T>=m*n,m*n,T))
    g=np.einsum('ij,ij->i',np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]),N[T].mean(1)); T=np.where((g<0)[:,None],T[:,::-1],T); a=np.linalg.norm(np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]),axis=1); s=Solid(); s.add(V,T[a>1e-9],N,tone); return s
def tube(P,r,tone=100,n=7):
    """bent round bar through points"""
    P=np.asarray(P,float); m=len(P); s=Solid(); d=np.gradient(P,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); u=orth((.31,.9,.29) if abs(d[0][1])<.8 else (1,.1,.2),d[0]); V=[];N=[]
    for i in range(m):
        if i: u=orth(minrot(d[i-1],d[i])@u,d[i])
        w=np.cross(d[i],u)
        for j in range(n): c=np.cos(2*np.pi*j/n)*u+np.sin(2*np.pi*j/n)*w; V.append(P[i]+c*r); N.append(c)
    T=[]
    for i in range(m-1):
        for j in range(n): a,b,c,e=i*n+j,(i+1)*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n; T+=[(a,b,c),(b,e,c)]
    V,N,T=np.array(V),np.array(N),np.array(T); g=np.einsum('ij,ij->i',np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]),N[T].mean(1)); T=np.where((g<0)[:,None],T[:,::-1],T); s.add(V,T,N,tone)
    return s
def many(*a):
    s=Solid()
    for o in a: s.join(o)
    return s
# ---------------------------------------------------------------- gear (all along x, centred)
def barbell(R=.215,small=None,L=1.02):
    g=.62; s=many(rod((-g-.008,0,0),(g+.008,0,0),.0145,128,8,.05))
    for x in (-1,1):
        s.join(rod((x*g,0,0),(x*(g+.022),0,0),.026,120,10))
        s.join(disc((x*(g+.022+.022),0,0),(1,0,0),R,.042,70,30,rings=(.80,.34)))
        if small: s.join(disc((x*(g+.022+.044+.016),0,0),(1,0,0),small,.032,78,24,rings=(.4,)))
        s.join(rod((x*(g+.07),0,0),(x*L,0,0),.0235,124,10))
    return s
def dumbbell(L=.30,R=.062):
    s=many(rod((-L/2+.066,0,0),(L/2-.066,0,0),.0150,126,8,.04))
    for x in (-1,1):
        h=disc((x*(L/2-.040),0,0),(1,0,0),R,.05,72,24,rings=(.42,)); h.L=[l for l in h.L if l[3]>.9 or l[1][0][0]*x>0]; s.join(h)
    return s
