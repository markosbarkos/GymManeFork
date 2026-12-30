from model import *
import trimesh, math
def sub(T):
    u=np.unique(T); m=-np.ones(T.max()+1,int); m[u]=range(len(u)); return u,m[T].astype(np.int32)
parts=[]  # dict V,T,W,mat
def add(name,V,T,W,mat): parts.append(dict(name=name,V=np.asarray(V,float),T=np.asarray(T,np.int32),W=np.asarray(W,float),mat=mat))
def near(V,Vs,Ws,k=4):
    d,j=cKDTree(Vs).query(V,k=k); w=1/(d+1e-5)**2; w/=w.sum(1,keepdims=True); return (Ws[j]*w[...,None]).sum(1)
def clip(V,A,T,n,d,keep):
    """split triangles by plane n.x=d; returns V,A,T of the side where (n.x-d)*keep>=0"""
    s=(V@n-d)*keep; V=V.tolist(); A=A.tolist(); s=list(s); cut={}
    def mid(i,j):
        k=(min(i,j),max(i,j))
        if k not in cut:
            t=s[i]/(s[i]-s[j]); cut[k]=len(V); V.append([a+(b-a)*t for a,b in zip(V[i],V[j])]); A.append([a+(b-a)*t for a,b in zip(A[i],A[j])]); s.append(0.0)
        return cut[k]
    out=[]
    for t in T.tolist():
        p=[]
        for a in range(3):
            i,j=t[a],t[(a+1)%3]
            if s[i]>=0: p.append(i)
            if (s[i]>0 and s[j]<0) or (s[i]<0 and s[j]>0): p.append(mid(i,j))
        for a in range(1,len(p)-1): out.append((p[0],p[a],p[a+1]))
    V,A,T=np.array(V),np.array(A),np.array(out,np.int32)
    T=T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])]
    u,T=sub(T); return V[u],A[u],T
def lap(V,T,n,lam,mask=None):
    e=np.unique(np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1),axis=0); V=V.copy(); N=len(V)
    deg=np.bincount(e.ravel(),minlength=N)
    m=np.ones(N) if mask is None else mask
    for _ in range(n):
        s=np.zeros_like(V); np.add.at(s,e[:,0],V[e[:,1]]); np.add.at(s,e[:,1],V[e[:,0]]); V+=lam*m[:,None]*(s/np.maximum(1,deg)[:,None]-V)
    return V
def loops(T):
    e=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]); key={}
    for a,b in e.tolist(): key[(a,b)]=1
    nx={b:a for a,b in key if (b,a) not in key}   # walk so new faces keep facing out
    out=[]; seen=set()
    for s0 in list(nx):
        if s0 in seen: continue
        l=[s0]; seen.add(s0); c=nx[s0]
        while c not in seen and c in nx: l.append(c); seen.add(c); c=nx[c]
        out.append(l)
    return out
def extrude(V,A,T,loop,move,wfn=None):
    """adds a ring moved by move(p); keeps winding"""
    V=np.asarray(V); o=len(V); n=len(loop); N=np.array([move(p) for p in V[loop]]); A2=A[loop] if wfn is None else np.array([wfn(a) for a in A[loop]])
    t=[]
    for k in range(n):
        a,b=loop[k],loop[(k+1)%n]; c,d=o+k,o+(k+1)%n; t+=[(a,b,d),(a,d,c)]
    return np.vstack([V,N]),np.vstack([A,A2]),np.vstack([T,np.array(t,np.int32)])
# ---------------- body (torso, arms, legs)
BT=T0[(part=='body')|((part=='foot')&(V0[T0][:,:,1].min(1)>.045))]; u,bt=sub(BT); bv,bw=V0[u],W[u]
# keep a bit of the hand/foot side so parts overlap
# ---------------- hands
def hand(s):
    sx=1 if s=='L' else -1
    m=(part=='hand')&(V0[T0].mean(1)[:,0]*sx>0); u,t=sub(T0[m]); v,w=V0[u],W[u]
    q=pyfqmr.Simplify(); q.setMesh(v,t); q.simplify_mesh(target_count=HT,aggressiveness=4,preserve_border=True,verbose=False); a,b,_=q.getMesh(); return a,b,near(a,v,w)
HT=1750
hv,ht,hw=hand('L'); add('handL',hv,ht,hw,0)
mir=np.array([idx[n[:-1]+('R' if n[-1]=='L' else 'L')] if n[-1] in 'LR' and (n[:-1]+('R' if n[-1]=='L' else 'L')) in idx else idx[n] for n in names])
add('handR',hv*[-1,1,1],ht[:,::-1],hw[:,mir],0)
# ---------------- head: the real one without a face, joined to the neck
def headpart(n=1150):
    u,t=sub(T0[part=='head']); v,w=V0[u],W[u]; q=pyfqmr.Simplify(); q.setMesh(v,t); q.simplify_mesh(target_count=n,aggressiveness=4,preserve_border=True,verbose=False); a,b,_=q.getMesh(); return a,b,near(a,v,w)
hv2,ht2,hw2=headpart(); add('head',hv2,ht2,hw2,0)
# ---------------- shoes
def shoe(s):
    st=[(-.0630,.012,.058,.016),(-.0590,.0235,.080,.007),(-.0480,.0320,.100,.002),(-.0260,.0365,.112,0),(.002,.0378,.122,0),(.028,.0385,.122,0),(.052,.0400,.104,0),(.080,.0435,.0790,0),(.112,.0470,.0610,0),(.142,.0490,.0525,0),(.170,.0478,.0475,.0005),(.197,.0425,.0430,.002),(.218,.0330,.0380,.005),(.231,.0200,.0315,.009),(.2365,.0070,.0245,.013)]
    A=rest[idx['ft'+'L']]*[1,0,1]; d=rest[idx['toL']]-rest[idx['ftL']]; d[1]=0; d/=np.linalg.norm(d); side=np.array([d[2],0,-d[0]]); n=16; v=[];W_=[]
    for (u,w,h,b) in st:
        bend=.006*np.sin(np.clip((u+.05)/.28,0,1)*np.pi) # slight inward curve
        for k in range(n):
            a=2*np.pi*(k+.5)/n; ca,sa=np.cos(a),np.sin(a); ex=2/3.4 if sa<0 else 2/2.3
            x=w*np.sign(ca)*abs(ca)**ex; yc=b+(h-b)*.36; y=yc+((yc-b)*np.sign(sa)*abs(sa)**(2/4.) if sa<0 else (h-yc)*abs(sa)**(2/1.9))
            v.append(A+d*u+side*(x-bend)+[0,y,0]); f=np.clip((u-.118)/.045,0,1); f=f*f*(3-2*f); q=np.zeros(len(names)); q[idx['toL']]=f; q[idx['ftL']]=1-f; W_.append(q)
    v=np.array(v); W_=np.array(W_); t=[]; m=len(st)
    for j in range(m-1):
        for k in range(n):
            p,q=j*n+k,j*n+(k+1)%n; r,sn=p+n,q+n; t+=[(p,q,r),(q,sn,r)]
    for base,flip in ((0,False),((m-1)*n,True)):
        c=len(v); v=np.vstack([v,v[base:base+n].mean(0)]); W_=np.vstack([W_,W_[base]])
        for k in range(n): t.append((c,base+k,base+(k+1)%n)[::-1 if not flip else 1])
    t=np.array(t,np.int32)
    if ((v-v.mean(0))*vnormals(v,t)).sum()<0: t=t[:,::-1]
    pn=np.array([-.50*d[0],1,-.50*d[2]]); pn/=np.linalg.norm(pn); v,W_,t=clip(v,W_,t,pn,pn@(A+[0,.092,0]),-1); W_/=W_.sum(1,keepdims=True)
    if s=='R': v=v*[-1,1,1]; t=t[:,::-1]; W_=W_[:,mir]
    return v,t,W_
for s in 'LR':
    v,t,w=shoe(s); add('shoe'+s,v,t,w,2)
# ---------------- shorts and skin
WAIST=1.055
def cutbody():
    A=bw; out=[]
    n=np.array([0,1.,-.10]); n/=np.linalg.norm(n); d=n@np.array([0,WAIST,0])
    up=clip(bv,A,bt,n,d-.03,1); out.append(('torso',up,0))
    low=clip(bv,A,bt,n,d,-1)
    # legs below hem, plus skin inside the shorts legs
    for s,sx in (('L',1),('R',-1)):
        hip,kn=rest[idx['th'+s]],rest[idx['ca'+s]]; ax=(kn-hip)/np.linalg.norm(kn-hip); h=hip+ax*HEM
        side=low[2][(low[0][low[2]].mean(1)[:,0]*sx>0)]
        uu,tt=sub(side); leg=clip(low[0][uu],low[1][uu],tt,ax,ax@h-.075,1); out.append(('leg'+s,leg,0))
    return low,out
HEM=.255
low,outp=cutbody()
def tuck(v,t,depth,far):
    """push skin inward where it lies under the shorts; depth(p) in 0..1"""
    N=vnormals(v,t); f=depth(v); return v-N*(far*np.clip(f,0,1))[:,None]
for n_,(v,a,t),m in outp:
    a=a/a.sum(1,keepdims=True)
    if n_=='torso':
        # soften nipples and navel
        c=np.exp(-((np.abs(v[:,0])-.098)**2+(v[:,1]-1.36)**2)/.022**2)*(v[:,2]>0)+np.exp(-((v[:,0])**2+(v[:,1]-1.14)**2)/.03**2)*(v[:,2]>0)
        v=lap(v,t,8,.6,np.clip(c,0,1))
        nn=np.array([0,1.,-.10]); nn/=np.linalg.norm(nn); d0=nn@np.array([0,WAIST,0]); v=tuck(v,t,lambda p:(d0+.004-p@nn)/.012,.010)
    else:
        s=n_[-1]; hip,kn=rest[idx['th'+s]],rest[idx['ca'+s]]; ax=(kn-hip)/np.linalg.norm(kn-hip)
        v,a,t=clip(v,a,t,np.array([0,.94,-.34])/np.linalg.norm([.94,.34]),np.array([0,.94,-.34])@np.array([0,.078,.017])/np.linalg.norm([.94,.34]),1); a=a/a.sum(1,keepdims=True)
        L_=[l for l in loops(t) if v[l][:,1].mean()<.2]; L_=sorted(L_,key=len)[-1:]; assert len(L_)==1; c=v[L_[0]].mean(0); ftw=np.zeros(len(names)); ftw[idx['ft'+s]]=1
        v,a,t=extrude(v,a,t,L_[0],lambda p:[c[0]+(p[0]-c[0])*.90,p[1]-.022,c[2]+(p[2]-c[2])*.88],lambda w:.45*w+.55*ftw)
        v=tuck(v,t,lambda p:(HEM+.002-(p-hip)@ax)/.02,.012)
    add(n_,v,t,a/a.sum(1,keepdims=True),m)
def shorts():
    v,a,t=low
    c=v[t].mean(1)
    for s,sx in (('L',1),('R',-1)):
        hip,kn=rest[idx['th'+s]],rest[idx['ca'+s]]; ax=(kn-hip)/np.linalg.norm(kn-hip); h=hip+ax*HEM
        side=(v[t].mean(1)[:,0]*sx>0); keep=clip(v,a,t[side],ax,ax@h,-1); rest_t=t[~side]
        # rebuild
        v2,a2,t2=keep; o=len(v2); uu,tt=sub(rest_t); v=np.vstack([v2,v[uu]]); a=np.vstack([a2,a[uu]]); t=np.vstack([t2,tt+o])
    # weld
    key=np.round(v,6); _,f,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); v,a,t=v[f],a[f],inv.reshape(-1)[t]
    t=t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])].astype(np.int32)
    # border stays, inside smooth
    e=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); ue,cn=np.unique(e,axis=0,return_counts=True); bd=np.zeros(len(v),bool); bd[ue[cn==1].ravel()]=True
    y=v[:,1]; crotch=np.exp(-(v[:,0]/.05)**2)*np.clip((1.0-y)/.06,0,1)
    v0=v.copy()
    v=lap(v,t,14,.5,np.where(bd,0,.55+.45*crotch))
    N=vnormals(v,t)
    f=np.zeros(len(v))
    for s,sx in (('L',1),('R',-1)):
        hip,kn=rest[idx['th'+s]],rest[idx['ca'+s]]; ax=(kn-hip)/np.linalg.norm(kn-hip); m=v[:,0]*sx>=0; f[m]=np.clip(((v[m]-hip)@ax)/HEM,-.3,1)
    off=.0055+.011*np.clip(f,0,1)**1.3
    v=v+N*off[:,None]
    nn=np.array([0,1.,-.10]); nn/=np.linalg.norm(nn); up=np.clip(1-(nn@np.array([0,WAIST,0])-v0@nn)/.05,0,1); up=up*up*(3-2*up); N0=vnormals(v0,t); v=v*(1-up[:,None])+(v0+N0*.0045)*up[:,None]
    a=a/a.sum(1,keepdims=True); return v,t,a,bd
sv,stt,sa,sbd=shorts(); add('shorts',sv,stt,sa,1)

def weld(ps):
    V=np.vstack([p['V'] for p in ps]); W_=np.vstack([p['W'] for p in ps]); T=[];o=0
    for p in ps: T.append(p['T']+o); o+=len(p['V'])
    T=np.vstack(T); tr=cKDTree(V); m=np.arange(len(V))
    for a,b in sorted(tr.query_pairs(2e-5)): m[b]=min(m[b],m[a])
    for k in range(len(m)): m[k]=m[m[k]]
    T=m[T]; T=T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])]; u,T=sub(T); return dict(name='torso',V=V[u],T=T,W=W_[u],mat=0)
P_={p['name']:p for p in parts}; nb=[len(P_[k]['V']) for k in('torso','handL','handR','head')]; t0=weld([P_['torso'],P_['handL'],P_['handR'],P_['head']]); parts=[t0]+[p for p in parts if p['name'] not in('torso','handL','handR','head')]
off={}; o=0
for p in parts: off[p['name']]=o; o+=len(p['V'])
V=np.vstack([p['V'] for p in parts]); T=np.vstack([p['T']+off[p['name']] for p in parts]).astype(np.int32); WW=np.vstack([p['W'] for p in parts]); mat=np.concatenate([np.full(len(p['V']),p['mat']) for p in parts]); pid=np.concatenate([np.full(len(p['V']),k) for k,p in enumerate(parts)]); pname=[p['name'] for p in parts]
_hd=(pid==0)&(cKDTree(hv2).query(V)[0]<3e-4); _er=_hd&(np.abs(V[:,0])>.0735)&(V[:,1]>1.665)&(V[:,1]<1.77)&(V[:,2]<.066); pname+=['head','earL','earR']; pid[_hd]=pname.index('head'); pid[_er&(V[:,0]>0)]=pname.index('earL'); pid[_er&(V[:,0]<0)]=pname.index('earR')
N=vnormals(V,T)
