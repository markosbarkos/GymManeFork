"""the head of the base body without a face: eyes, mouth and nose smoothed away, jaw, chin, skull and ears kept. Writes head.npz (vertices of the whole base body plus the filled spots, triangles of the head, weights of the new points)"""
import sys; from here import HERE,TMP
import numpy as np, ctypes
import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components
from inkpy import vnormals
def loops(T):
    e=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]); key={(a,b) for a,b in e.tolist()}; nx={}; out=[]
    for a,b in key:
        if (b,a) not in key: nx.setdefault(b,[]).append(a)
    while nx:
        s0=next(iter(nx)); l=[s0]; cur=nx[s0].pop()
        if not nx[s0]: del nx[s0]
        while cur!=s0:
            l.append(cur)
            if cur not in nx: break
            n=nx[cur].pop()
            if not nx[cur]: del nx[cur]
            cur=n
        out.append(l)
    return out
def seen(V,T,n=260,sc=1500,res=520):
    """share of directions from which each triangle can be seen"""
    R_=ctypes.CDLL(HERE+'/c/idras.so'); p=lambda a:a.ctypes.data_as(ctypes.c_void_p)
    c=(V[T].reshape(-1,3).max(0)+V[T].reshape(-1,3).min(0))/2; cnt=np.zeros(len(T)); g=np.pi*(3-np.sqrt(5)); T_=np.ascontiguousarray(T,np.int32)
    for i in range(n):
        y=1-2*(i+.5)/n; r=np.sqrt(1-y*y); d=np.array([np.cos(g*i)*r,y,np.sin(g*i)*r]); a=np.cross(d,[.3,.9,.2]); a/=np.linalg.norm(a); R=np.stack([a,np.cross(d,a),d]); P=(V-c)@R.T; S=np.ascontiguousarray(np.c_[P[:,0]*sc+res/2,-P[:,1]*sc+res/2,P[:,2]],np.float32)
        zb=np.empty((res,res),np.float32); I=np.empty((res,res),np.int32); R_.ids(p(S),len(T),p(T_),res,res,p(zb),p(I)); k=np.unique(I[I>=0]); q=np.cross(P[T[k,1]]-P[T[k,0]],P[T[k,2]]-P[T[k,0]]); cnt[k[q[:,2]>0]]+=1
    return cnt/n
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def blank(V,T,isHead,near):
    """V: all points; T: triangles; returns V with extra points, triangles of the head, for every extra point the old points it stands for"""
    Th=T[isHead]; s=seen(V,np.vstack([Th,T[near&~isHead]]))[:len(Th)]; c=V[Th].mean(1); ear=(np.abs(c[:,0])>.064)&(c[:,1]>1.66)&(c[:,1]<1.77)&(c[:,2]<.075); T1=Th[(s>=.08)|ear]
    n=T1.max()+1; e=np.concatenate([T1[:,[0,1]],T1[:,[1,2]]]); _,l=connected_components(sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)),False); k=l[T1[:,0]]; u,m=np.unique(k,return_counts=True); T1=T1[k==u[m.argmax()]]
    # eyes, mouth and the underside of the nose are cut out and closed again with even triangles
    c=V[T1].mean(1); X,Y,Z=c.T; cut=(Z>.09)&((((np.abs(X)-.0335)/.0235)**2+((Y-1.7285)/.0135)**2<1)|((X/.0335)**2+((Y-1.6575)/.0125)**2<1)|((X/.0225)**2+((Y-1.6870)/.0140)**2<1)); T1=T1[~cut]
    e=np.concatenate([T1[:,[0,1]],T1[:,[1,2]]]); _,l=connected_components(sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)),False); k=l[T1[:,0]]; u,m=np.unique(k,return_counts=True); T1=T1[k==u[m.argmax()]]
    from scipy.spatial import Delaunay; from matplotlib.path import Path
    V=V.copy(); extra=[]; add=[]
    for lp in loops(T1):
        p=V[lp]
        if np.ptp(p[:,1])>.06: continue      # the neck stays open
        P=Path(p[:,:2]); g=np.array([(x,y) for x in np.arange(-.07,.071,.0085) for y in np.arange(1.62,1.80,.0085)]); g=g[P.contains_points(g)]; g=g[(np.linalg.norm(g[:,None]-p[None,:,:2],axis=2).min(1)>.0045)] if len(g) else g
        ids=list(lp)
        if len(lp)<9:
            for i in range(1,len(lp)-1): add.append([lp[0],lp[i],lp[i+1]])
            continue
        for q in g: w=1/(np.linalg.norm(p[:,:2]-q,axis=1)+1e-4)**2; w/=w.sum(); ids.append(len(V)); V=np.vstack([V,[q[0],q[1],p[:,2]@w]]); extra.append(lp)
        Q=V[ids][:,:2]; D=Delaunay(Q).simplices; D=D[P.contains_points(Q[D].mean(1))]
        for t in D: d1,d2=Q[t[1]]-Q[t[0]],Q[t[2]]-Q[t[0]]; t=t if d1[0]*d2[1]-d1[1]*d2[0]>0 else t[::-1]; add.append([ids[i] for i in t])
    T1=np.vstack([T1,np.array(add,np.int32)])
    us,inv=np.unique(T1,return_inverse=True); t=inv.reshape(-1,3); v=V[us]
    ed=np.unique(np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1),axis=0); N=len(v); L=sp.coo_matrix((np.ones(2*len(ed)),(np.r_[ed[:,0],ed[:,1]],np.r_[ed[:,1],ed[:,0]])),(N,N)).tocsr(); L=sp.diags(1/np.maximum(1,np.asarray(L.sum(1)).ravel()))@L
    v0=v.copy(); e3=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); ue,cn=np.unique(e3,axis=0,return_counts=True); rim=np.zeros(N,bool); rim[ue[cn==1].ravel()]=True; rim&=(v[:,1]<1.70)&(v[:,2]<.112)
    x,y,z=np.abs(v[:,0]),v[:,1],v[:,2]
    from scipy.spatial import cKDTree
    # face: one smooth surface from the brow to the chin, seen from the middle of the head; hollows (eyes, beside the nose) are filled, the nose does not count
    C=np.array([0,1.722,.022]); d=v-C; r=np.linalg.norm(d,axis=1); u=d/r[:,None]; ears=(x>.0715)&(y>1.668)&(y<1.768)&(z<.062)
    src=np.where((y>1.600)&~ears&~((x<.0235)&(y>1.664)&(y<1.742)&(z>.120))&~((x<.032)&(y>1.640)&(y<1.674)&(z>.135))&~((x>.014)&(x<.056)&(y>1.711)&(y<1.749)&(z>.095)))[0]; k=ss(1.616,1.634,y)*(1-ss(1.775,1.81,y))*ss(.030,.060,z); de=cKDTree(v[ears]).query(v)[0]; k*=ss(.0015,.012,de); k[ears]=0
    rs=r.copy(); s1=np.radians(7.5)
    for i in np.where(k>0)[0]: c_=u[src]@u[i]; g=np.exp((c_-1)/(s1*s1)); rs[i]=(r[src]*g).sum()/g.sum()
    v=C+u*(r*(1-k)+rs*k)[:,None]
    # the line of the profile: forehead, brow, straight down to the chin
    py=np.array([1.600,1.614,1.630,1.660,1.700,1.735,1.765,1.795,1.815]); pz=np.array([.112,.1345,.1415,.1425,.1430,.1410,.1350,.1200,.100]); from scipy.interpolate import PchipInterpolator as Pc
    tgt=Pc(py,pz); mid_=np.where((np.abs(v[:,0])<.012)&(v[:,2]>.06)&(v[:,1]>1.60))[0]; ys=np.linspace(1.605,1.81,42); zc=np.array([np.average(v[mid_,2],weights=np.exp(-((v[mid_,1]-q)/.005)**2)+1e-9) for q in ys]); f_=np.interp(v[:,1],ys,tgt(ys)-zc)*ss(1.603,1.616,v[:,1])*(1-ss(1.78,1.805,v[:,1])); v[:,2]+=f_*np.exp(-(v[:,0]/.046)**2)*ss(.05,.10,v[:,2])
    # skull: rounder on top and at the back
    C=np.array([0,1.748,.030]); d=v-C; r=np.linalg.norm(d,axis=1); u=d/r[:,None]; k=ss(1.745,1.785,v[:,1]); up=np.where(v[:,1]>1.70)[0]; rs=r.copy()
    for i in np.where(k>0)[0]: c_=u[up]@u[i]; g=np.exp((c_-1)/(2*(np.radians(17)**2)/2)); g/=g.sum(); rs[i]=(r[up]*g).sum()
    v=C+u*(r*(1-k)+(rs*1.012)*k)[:,None]
    m2=np.where(rim,0,.35*(1-ss(.064,.070,x)*(y>1.66)*(y<1.775))); 
    for _ in range(6): v=v+m2[:,None]*(L@v-v)
    x,y,z=np.abs(v[:,0]),v[:,1],v[:,2]; m3=ss(.050,.060,x)*(1-ss(.0755,.0785,x))*ss(.030,.042,z)*(1-ss(.085,.100,z))*ss(1.655,1.675,y)*(1-ss(1.755,1.785,y)); m3[rim]=0
    for _ in range(8): v=v+.5*m3[:,None]*(L@v-v)
    v[rim]=v0[rim]
    V[us]=v
    for _ in range(3):      # tiny holes that are left
        add=[]
        for lp in loops(T1):
            if np.ptp(V[lp][:,1])<.03 and len(lp)<60:
                for i in range(1,len(lp)-1): add.append([lp[0],lp[i],lp[i+1]])
        if add: T1=np.vstack([T1,np.array(add,np.int32)])
    k={}
    for a,b in np.concatenate([T1[:,[0,1]],T1[:,[1,2]],T1[:,[2,0]]]).tolist(): k[(a,b)]=k.get((a,b),0)+1
    print('edges used twice the same way',sum(n>1 for n in k.values()),'open loops',[len(l) for l in loops(T1)]); return V,T1,extra
if __name__=='__main__':
    z=np.load(HERE+'/data/p1.npz'); V=z['V']*.1; V[:,1]+=.81837+.022; T=z['T'].astype(np.int32); h=z['part']=='head'; near=V[T].mean(1)[:,1]>1.45
    V2,T1,ex=blank(V,T,h,near); np.savez(HERE+'/data/head.npz',V=V2,T=T1,ex=np.array([np.pad(np.array(l),(0,200-len(l)),constant_values=-1) for l in ex],np.int32)); print(len(V2)-len(V),'filled',len(T1),'triangles')
