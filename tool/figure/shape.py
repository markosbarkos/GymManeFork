"""the body the figure is made of: real proportions, joints where joints are, weights for the bones. Writes p2.npz, read by model.py"""
import sys; from here import HERE,TMP
import numpy as np, json
import body as B
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def nrm(v): return v/np.linalg.norm(v)
z=np.load(HERE+'/data/p1.npz'); LIFT=.81837+.022
V0=z['V']*.1; V0[:,1]+=LIFT; T0=z['T'].astype(np.int32); part=z['part']; WT=z['wt'].astype(np.float64); NM=[str(x) for x in z['nm']]; own_k={n:k for k,n in enumerate(NM)}
rig=json.load(open(B.D+'rigs/default.mhskel')); J=lambda n:V0[rig['joints'][n]].mean(0)
head_=lambda b:J(rig['bones'][b]['head'])
# ------------------------------------------------ the head without a face
h=np.load(HERE+'/data/head.npz'); Vh,Th,ex=h['V'],h['T'],h['ex']; n0=len(V0); joints_from=V0.copy()
S=lambda *a:list(a)
bones=[('pelvis',None,'spine05',S('root','pelvis.L','pelvis.R')),
 ('sp1','pelvis','spine05',S('spine05')),('sp2','sp1','spine04',S('spine04')),('sp3','sp2','spine03',S('spine03')),('sp4','sp3','spine02',S('spine02','breast.L','breast.R')),('sp5','sp4','spine01',S('spine01')),
 ('nk1','sp5','neck01',S('neck01','neck02')),('nk2','nk1','neck03',S('neck03')),('head','nk2','head',S('head'))]
for s in 'LR':
    bones+=[('cl'+s,'sp5','clavicle.'+s,S('clavicle.'+s)),('sh'+s,'cl'+s,'upperarm01.'+s,S('shoulder01.'+s,'upperarm01.'+s)),('ua'+s,'sh'+s,'upperarm02.'+s,S('upperarm02.'+s)),
      ('fa'+s,'ua'+s,'lowerarm01.'+s,S('lowerarm01.'+s)),('fb'+s,'fa'+s,'lowerarm02.'+s,S('lowerarm02.'+s)),('hd'+s,'fb'+s,'wrist.'+s,S('wrist.'+s,*[f'metacarpal{k}.{s}' for k in range(1,5)]))]
    for f in range(1,6):
        for k in range(1,4): bones.append((f'f{f}{k}{s}','hd'+s if k==1 else f'f{f}{k-1}{s}',f'finger{f}-{k}.{s}',S(f'finger{f}-{k}.{s}')))
    bones+=[('th'+s,'pelvis','upperleg01.'+s,S('upperleg01.'+s)),('tk'+s,'th'+s,'upperleg02.'+s,S('upperleg02.'+s)),('ca'+s,'tk'+s,'lowerleg01.'+s,S('lowerleg01.'+s)),('cb'+s,'ca'+s,'lowerleg02.'+s,S('lowerleg02.'+s)),
      ('ft'+s,'cb'+s,'foot.'+s,S('foot.'+s)),('to'+s,'ft'+s,'toe3-1.'+s,S(*[f'toe{a}-{b}.{s}' for a in range(1,6) for b in range(1,4) if f'toe{a}-{b}.{s}' in NM]))]
for s in 'LR': bones+=[('sm'+s,'cl'+s,'upperarm01.'+s,[]),('em'+s,'ua'+s,'lowerarm01.'+s,[]),('wm'+s,'fb'+s,'wrist.'+s,[]),('hm'+s,'pelvis','upperleg01.'+s,[]),('km'+s,'tk'+s,'lowerleg01.'+s,[])]     # halfway bones: they turn half as far as the arm or the thigh, so the flesh over the joint keeps its volume
names=[b[0] for b in bones]; idx={n:i for i,n in enumerate(names)}; parent=np.array([-1 if b[1] is None else idx[b[1]] for b in bones]); rest=np.array([head_(b[2]) for b in bones]); NB=len(bones)
own={}
for b in bones:
    for s in b[3]: own[s]=idx[b[0]]
W=np.zeros((n0,NB))
for k,n in enumerate(NM): W[:,own.get(n,idx['head'])]+=WT[:,k]
# points of the filled face
Wx=np.zeros((len(Vh)-n0,NB)); Wx[:,idx['head']]=1; V=np.vstack([Vh]); W=np.vstack([W,Wx]); W/=W.sum(1,keepdims=True)
for sx in(1,-1):      # ears as big as real ones: six and a half centimetres
    k=V[:,0]*sx>.055; o=V[k][:,1:]-np.array([1.7105,.0492]); d=np.hypot(o[:,0]/.030,o[:,1]/.016); V[np.where(k)[0][:,None],[1,2]]+=o*(.21*(1-ss(1.15,2.1,d)))[:,None]
keep=part!='head'; T=np.vstack([T0[keep],Th]); part=np.concatenate([part[keep],np.full(len(Th),'head')])
R=lambda n:rest[idx[n]]
def fin(n): return n[0]=='f' and n[1:3].isdigit()
# ------------------------------------------------ joints where joints are (left side, mirrored afterwards)
def setj(n,p): rest[idx[n]]=np.asarray(p,float)
s0,e0,w0=R('shL').copy(),R('faL').copy(),R('hdL').copy()
setj('shL',(.2105,1.4915,.016)); setj('thL',(.0975,1.004,.002))
# ------------------------------------------------ longer upper arms (the base body has them 4 cm short for its height)
UP=.0375
def longer(P,w,s0,e0):
    u=nrm(e0-s0); L=np.linalg.norm(e0-s0); t=((P-s0)@u)/L; return u*(UP*ss(.02,1.02,t)*w)[:,None]
def armw(side): return np.clip(W[:,[i for i,n in enumerate(names) if n[-1]==side and (n[:2] in('sh','ua','fa','fb','hd') or fin(n))]].sum(1)*1.15,0,1)
M=np.array([-1,1,1.])
def both(fn):
    """applies fn (written for the left side) to both sides"""
    L_=V[:,0]>0; a=fn(V,'L'); b=fn(V*M,'R')*M; global_=np.where(L_[:,None],a,b); return global_
V=both(lambda P,s:P+longer(P,armw(s)*(P[:,0]>0),s0,e0))
far=[n for n in names if n[-1]=='L' and (n[:2] in('fa','fb','hd') or fin(n))]
for n in far: rest[idx[n]]+=nrm(e0-s0)*UP
S_,E_,W_=R('shL'),R('faL'),R('hdL')
# ------------------------------------------------ thicker wrists, forearms, calves and ankles
def swell(P,a,b,curve,mask):
    """makes a limb thicker around the line a-b; curve: (distance along from a in metres, share)"""
    u=nrm(b-a); t=(P-a)@u; c=np.array(curve); k=np.interp(t,c[:,0],c[:,1]); r=(P-a)-np.outer(t,u); return P+r*(k*mask)[:,None]
LF=np.linalg.norm(W_-E_)
def fore(P,s):
    m=np.clip(W[:,[idx[n+s] for n in('fa','fb','hd')]].sum(1),0,1)*(P[:,0]>0); return swell(P,E_,W_,[(-.05,0),(.03,.02),(.07,.035),(.15,.055),(LF-.05,.10),(LF-.01,.115),(LF+.012,.09),(LF+.045,0),(1,0)],m)
V=both(fore)
K_,A_=R('caL'),R('ftL'); LS=np.linalg.norm(A_-K_)
def shin(P,s):
    m=np.clip(W[:,[idx[n+s] for n in('ca','cb','ft')]].sum(1),0,1)*(P[:,0]>0); return swell(P,K_,A_,[(-.02,0),(.05,.02),(.13,.05),(.22,.05),(.32,.08),(LS-.06,.11),(LS,.11),(LS+.03,.05),(LS+.06,0),(1,0)],m)
V=both(shin)
H_=R('thL')
def thigh(P,s):
    m=np.clip(W[:,[idx[n+s] for n in('th','tk')]].sum(1),0,1)*(P[:,0]>0); L=np.linalg.norm(K_-H_); return swell(P,H_,K_,[(.10,0),(.22,.02),(.32,.035),(L-.04,.02),(L+.02,0),(1,0)],m)
V=both(thigh)
# ------------------------------------------------ hands
f=nrm((R('f31L')+R('f41L'))/2-W_); lat=R('f51L')-R('f21L'); lat=nrm(lat-f*(lat@f)); dor=np.cross(lat,f)*-1; dor=dor if dor@np.array([.747,.664,-.016])>0 else -dor
F=np.stack([lat,f,dor],1)            # columns: toward the little finger, toward the fingertips, out of the back of the hand
at=lambda x,y,z_:W_+F@(np.array([x,y,z_])/100)
hand=lambda p:(p-W_)@F*100
old={(k,j):hand(R(f'f{k}{j}L')) for k in range(1,6) for j in(1,2,3)}
hw=W[:,[i for i,n in enumerate(names) if n[-1]=='L' and (fin(n) or n=='hdL')]].sum(1)>.5; q=hand(V); wf={k:W[:,[idx[f'f{k}{j}L'] for j in(1,2,3)]].sum(1) for k in range(1,6)}
def middle(k,p,d,r=.42):
    """middle of the finger where the plane through p, square to d, cuts it"""
    e=q-p; m=(np.abs(e@d)<r)&(wf[k]>.5)&(np.linalg.norm(e,axis=1)<2.3); a=nrm(np.cross(d,[0,0,1.])); b=np.cross(a,d); x,y=e[m]@a,e[m]@b; return p+a*(x.max()+x.min())/2+b*(y.max()+y.min())/2
new={}
KN={2:(-3.70,9.95,-.95),3:(-1.17,10.55,-.60),4:(.90,10.00,-.70),5:(2.98,9.10,-1.05)}     # knuckles: about 5 cm (little finger 3.8) before the middle joints
for k in range(2,6):
    d1=nrm(old[k,2]-old[k,1]); d2=nrm(old[k,3]-old[k,2]); new[k,1]=np.array(KN[k]); new[k,2]=middle(k,old[k,2],nrm(d1+d2)); new[k,3]=middle(k,old[k,3],d2)
new[1,1]=np.array([-2.35,2.35,-1.35]); d1=nrm(old[1,3]-old[1,2]); new[1,2]=old[1,2]+np.array([.25,.15,-.05]); new[1,3]=middle(1,old[1,3],d1)
for (k,j),p in new.items(): setj(f'f{k}{j}L',at(*p))
tips={}
for k in range(1,6): d=nrm(new[k,3]-new[k,2]); m=W[:,idx[f'f{k}3L']]>.8; tips[k]=q[m][(q[m]@d).argmax()]; tips[k]=new[k,3]+d*((tips[k]-new[k,3])@d)
# weights of the hand: every finger bends at its knuckle, smoothly over the width of the joint
def rays(P):
    """for points of the left hand (cm): share of hand, and of the bones of the four fingers"""
    n=len(P); out=np.zeros((n,4,3)); g=np.zeros((n,4)); t1=np.zeros((n,4))
    for a,k in enumerate(range(2,6)):
        o=new[k,1]; d=nrm(new[k,2]-o); t=(P-o)@d; r=P-o-np.outer(t,d); sd=np.abs(r@nrm(np.cross(d,[0,0,1.]))); g[:,a]=np.exp(-(sd/.95)**2); t1[:,a]=t
    return g,t1
g,t1=rays(q); sep=np.stack([wf[k] for k in range(2,6)],1); solo=ss(.25,.75,sep.sum(1)); far_=np.zeros(len(V))
share=g/np.maximum(1e-9,g.sum(1,keepdims=True)); hard=sep/np.maximum(1e-9,sep.sum(1,keepdims=True)); share=share*(1-solo[:,None])+hard*solo[:,None]
palm=q[:,2]<-1.0; w1=ss(-1.05,1.55,t1-np.where(palm,.45,0.)[:,None]); w1=np.maximum(w1,solo[:,None]*ss(.3,1.5,t1))
th_=W[:,[idx[f'f1{j}L'] for j in(1,2,3)]].copy(); handm=hw&(V[:,0]>0)
Wn=W.copy(); fi=[idx[f'f{k}{j}L'] for k in range(1,6) for j in(1,2,3)]; Wn[np.ix_(handm,fi)]=0; Wn[handm,idx['hdL']]=0; rest_other=Wn[handm].sum(1)
tot=1-rest_other; thumb=np.clip(th_[handm].sum(1),0,1)*1.; base=np.maximum(0,tot-thumb)
for a,k in enumerate(range(2,6)):
    d1=nrm(new[k,2]-new[k,1]); d2=nrm(new[k,3]-new[k,2]); P=q[handm]; b1=nrm(d1+d2); u2=(P-new[k,2])@b1; u3=(P-new[k,3])@d2; r=.85 if k<5 else .7; s2=ss(-r,r,u2); s3=ss(-r*.9,r*.9,u3); m=share[handm,a]*w1[handm,a]*base
    Wn[handm,idx[f'f{k}1L']]+=m*(1-s2); Wn[handm,idx[f'f{k}2L']]+=m*s2*(1-s3); Wn[handm,idx[f'f{k}3L']]+=m*s2*s3
P=q[handm]; d1=nrm(new[1,2]-new[1,1]); d2=nrm(new[1,3]-new[1,2]); b1=nrm(d1+d2); s2=ss(-1.05,1.05,(P-new[1,2])@b1); s3=ss(-.95,.95,(P-new[1,3])@d2); t=(P-new[1,1])@d1; s1=ss(-.6,1.9,t)
thumb=thumb*np.maximum(s1,s2); Wn[handm,idx['f11L']]+=thumb*(1-s2); Wn[handm,idx['f12L']]+=thumb*s2*(1-s3); Wn[handm,idx['f13L']]+=thumb*s2*s3
Wn[handm,idx['hdL']]=np.maximum(0,1-Wn[handm].sum(1)); W=Wn
# ------------------------------------------------ exact mirror of joints and weights
mir=np.array([idx[n[:-1]+('R' if n[-1]=='L' else 'L')] if n[-1] in 'LR' and (n[:-1]+('R' if n[-1]=='L' else 'L')) in idx else idx[n] for n in names])
for n in names:
    if n[-1]=='R' and n[:-1]+'L' in idx: rest[idx[n]]=rest[idx[n[:-1]+'L']]*M
    if n[-1] not in 'LR' or n[:-1] in('',): rest[idx[n],0]=0
from scipy.spatial import cKDTree
lt=np.where(V[:,0]>1e-5)[0]; rt=np.where(V[:,0]<-1e-5)[0]; dd,j=cKDTree(V[lt]).query(V[rt]*M); ok=dd<2e-3; print('mirror pairs',ok.sum(),'of',len(rt),'farthest',dd.max().round(4)); W[rt[ok]]=W[lt[j[ok]]][:,mir]
# ------------------------------------------------ halfway bones
def halfway(mid,near,far,where=None):
    a=W[:,[idx[n] for n in near]].sum(1); b=W[:,[idx[n] for n in far]].sum(1); t=b/np.maximum(1e-9,a+b); on=(b>1e-4)&(a>1e-4); k=np.ones(len(V)) if where is None else where; m=np.where(on,2*np.minimum(t,1-t),0.)*k; fa=np.where(on,(1-k*np.minimum(t,1-t)/np.maximum(1e-9,1-t))*1.,1.); fb=np.where(on,(1-k*np.minimum(t,1-t)/np.maximum(1e-9,t))*1.,1.)
    for n in near: W[:,idx[n]]*=fa
    for n in far: W[:,idx[n]]*=fb
    W[:,idx[mid]]+=m*(a+b)
for s in 'LR':
    k=own_k['shoulder01.'+s]; w=np.r_[WT[:,k],np.zeros(len(V)-n0)]; W[:,idx['sh'+s]]-=.55*w; W[:,idx['cl'+s]]+=.55*w
W=np.clip(W,0,None); W/=W.sum(1,keepdims=True); WL=np.stack([W[:,[idx[n+s] for n in ks]].sum(1) for s in 'LR' for ks in(('ca','cb','ft'),('th','tk'),('fa','fb','hd'),('sh','ua'))],1)      # below and above each knee and elbow, before the halfway bones
for s in 'LR':
    for a,b in (('sm','sh'),('em','fa'),('wm','hd'),('hm','th'),('km','ca')): rest[idx[a+s]]=rest[idx[b+s]]
    halfway('wm'+s,['fa'+s,'fb'+s],['hd'+s]); halfway('em'+s,['sh'+s,'ua'+s],['fa'+s,'fb'+s]); halfway('km'+s,['th'+s,'tk'+s],['ca'+s,'cb'+s])
    sx=1 if s=='L' else -1; o=rest[idx['sh'+s]]; top=ss(-.030,.034,(V-o)@nrm(np.array([sx*.62,.78,0])))      # over the joint, not in the armpit: there the skin is pulled straight
    halfway('sm'+s,['cl'+s,'sp5','sp4','sp3','sp2','sp1','nk1','nk2'],['sh'+s,'ua'+s],top); halfway('hm'+s,['pelvis','sp1','sp2'],['th'+s,'tk'+s])
W[W<2e-4]=0; W/=W.sum(1,keepdims=True)
np.savez(HERE+'/data/p2.npz',V=V,T=T,part=part,W=W,names=np.array(names),parent=parent,rest=rest,tips=np.array([at(*tips[k]) for k in range(1,6)]),WL=WL)
print('bones',NB,'points',len(V),'triangles',len(T)); print('upper arm',np.linalg.norm(R('faL')-R('shL')).round(4),'forearm',np.linalg.norm(R('hdL')-R('faL')).round(4)); print({k:new[k].round(2).tolist() for k in new}); print('tips',{k:v.round(2).tolist() for k,v in tips.items()})
for k in range(1,6): print(k,'links',[round(float(np.linalg.norm(new[k,j+1]-new[k,j])),2) for j in(1,2)],round(float(np.linalg.norm(tips[k]-new[k,3])),2))
