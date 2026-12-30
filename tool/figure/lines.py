from build import *
tw=pid[T[:,0]]; tn=np.array(pname)[tw]
armb=[k for k,n in enumerate(names) if n[:2] in('ua','fa','fb','hd','em','wm') or (n[0]=='f' and n[1] in '12345')]; armw=WW[:,armb].sum(1)+WW[:,[idx['shL'],idx['shR'],idx['smL'],idx['smR']]].sum(1)*.55
def tset(k):
    if k=='torso': return np.where((tn=='torso')&(armw[T].mean(1)<.5))[0]
    if k=='arm': return np.where((tn=='torso')&(armw[T].mean(1)>=.22))[0]
    if k=='leg': return np.where(np.char.startswith(tn,'leg'))[0]
    if k=='shorts': return np.where(tn=='shorts')[0]
    if k=='shoe': return np.where(np.char.startswith(tn,'shoe'))[0]
    if k=='head': return np.where(tn=='head')[0]
SETS={}
def cast(kind,O,Dn,out=False):
    """first hit of rays on that part: (tri,(u,v)) or None"""
    if kind not in SETS: ts=tset(kind); SETS[kind]=(ts,V[T[ts,0]],V[T[ts,1]]-V[T[ts,0]],V[T[ts,2]]-V[T[ts,0]])
    ts,A,E1,E2=SETS[kind]; res=[]
    for o,d in zip(O,Dn):
        p=np.cross(np.broadcast_to(d,E2.shape),E2); det=(E1*p).sum(1); inv=np.where(np.abs(det)>1e-12,1/np.where(det==0,1,det),0); s=o-A; u=(s*p).sum(1)*inv; q=np.cross(s,E1); v=(q@d)*inv; t=(E2*q).sum(1)*inv
        ok=(np.abs(det)>1e-12)&(u>=-1e-6)&(v>=-1e-6)&(u+v<=1+1e-6)&(t>1e-4)&((det<0) if out else (det>0))   # det>0: seen from outside
        if not ok.any(): res.append(None); continue
        k=np.where(ok)[0][t[ok].argmin()]; res.append((ts[k],u[k],v[k]))
    return res
def spline(P,step):
    """centripetal-ish smooth curve through points"""
    P=np.asarray(P,float); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; n=max(2,int(np.ceil(d[-1]/step))+1); s=np.linspace(0,d[-1],n)
    if len(P)<3: return np.stack([np.interp(s,d,P[:,k]) for k in range(P.shape[1])],1)
    from scipy.interpolate import PchipInterpolator,CubicSpline
    return CubicSpline(d,P,bc_type='natural')(s)
FE=[]
from solve import make_rig as _mk
_G=_mk(V)
def put(h,n,a,taper,w,tag):
    keep=[x for x in h if x]
    if len(keep)<n: print('miss',tag,sum(x is None for x in h),'of',n)
    if len(keep)<2: return
    m=len(keep); t=np.linspace(0,1,m); s_=np.ones(m); L_=.34
    if taper in('b','s'): s_=np.minimum(s_,.30+.70*np.clip(t/L_,0,1)**.7)
    if taper in('b','e'): s_=np.minimum(s_,.30+.70*np.clip((1-t)/L_,0,1)**.7)
    FE.append(dict(t=T[[x[0] for x in keep]],u=np.array([[x[1],x[2]] for x in keep]),a=1.,w=w*s_))
def line(view,kind,pts,a=1.,both=True,step=.012,taper='b',w=1.):
    P=spline(np.array(pts)/100,step); n=len(P)
    for sx in ((1,-1) if both else (1,)):
        if view=='F': O=np.c_[P[:,0]*sx,P[:,1],np.full(n,3.)]; Dn=np.tile([0,0,-1.],(n,1))
        if view=='B': O=np.c_[P[:,0]*sx,P[:,1],np.full(n,-3.)]; Dn=np.tile([0,0,1.],(n,1))
        if view=='S': O=np.c_[np.full(n,3.*sx),P[:,1],P[:,0]]; Dn=np.tile([-1.*sx,0,0],(n,1))
        if view=='T': O=np.c_[P[:,0]*sx,np.full(n,3.),P[:,1]]; Dn=np.tile([0,-1.,0],(n,1))
        put(cast(kind,O,Dn),n,a,taper,w,(view,kind,pts[0]))
def limb(which,pts,taper='b',w=1.,kind=None,step=.012,both=True):
    """stroke on a limb: (how far along 0..1, angle: 0 front, 90 outside, 180 back)"""
    q=_G.leg['L'] if which in('thigh','shin') else _G.arm['L']; A_,F_,L_={'thigh':(q.get('H'),q.get('Ft'),q['l1']),'shin':(q.get('K'),q.get('Fs'),q['l2']),'upper':(q.get('S'),q.get('Fu'),q['l1']),'fore':(q.get('E'),q.get('Fw'),q['l2'])}[which]
    P=np.array(pts,float); r=.06; Q=spline(np.c_[P[:,0]*L_,np.radians(P[:,1])*r],step); n=len(Q); u=Q[:,0]; f=Q[:,1]/r; d=F_[:,1]*np.cos(f)[:,None]-F_[:,2]*np.sin(f)[:,None]; C=A_+F_[:,0]*u[:,None]; kd=kind or ('leg' if which in('thigh','shin') else 'arm')
    for sx in ((1,-1) if both else (1,)): put(cast(kd,C*[sx,1,1],d*[sx,1,1],True),n,1.,taper,w,(which,pts[0]))
def ring(kind,n,d,a=1.,sel=None,w=1.):
    ts=tset(kind); s=V@np.asarray(n,float)-d; seg={}; pt={}
    for k in ts:
        t=T[k]; c=[]
        for e in range(3):
            i,j=t[e],t[(e+1)%3]
            if (s[i]>0)!=(s[j]>0): c.append((min(i,j),max(i,j)))
        if len(c)==2:
            for x in c: seg.setdefault(x,[]).append(c[1] if x==c[0] else c[0]); pt[x]=k
    seen=set()
    for s0 in seg:
        if s0 in seen: continue
        ch=[s0]; seen.add(s0); cur=s0
        while True:
            nx=[x for x in seg[cur] if x not in seen]
            if not nx: break
            cur=nx[0]; seen.add(cur); ch.append(cur)
        closed=ch[0] in seg[ch[-1]]; tt=[];uu=[]
        for (i,j) in ch+([ch[0]] if closed else []):
            f=s[i]/(s[i]-s[j]); tt.append((i,j,j)); uu.append((f,0.))
        f=dict(t=np.array(tt),u=np.array(uu),a=a,w=np.full(len(tt),w))
        if sel is None or sel((V[f['t'][:,0]]).mean(0)): FE.append(f)
def border(part,a=1.,sel=None,w=1.):
    k=pname.index(part); o=off[part]
    for l in loops(parts[k]['T']):
        if sel is None or sel(parts[k]['V'][l].mean(0)): q=np.array(l+[l[0]])+o; FE.append(dict(t=np.stack([q,q,q],1),u=np.zeros((len(q),2)),a=a,w=np.full(len(q),w),crease=True))
from shape_ear import EAR
B_=2.0   # bold compared with a detail stroke
# ------------ neck and chest
line('F','torso',[(5.0,160.6),(4.2,158.0),(3.0,155.2),(1.7,152.4)]); line('F','torso',[(6.0,157.6),(6.9,155.8),(8.6,154.4)]); line('F','torso',[(1.9,157.8),(1.8,156.2),(1.3,154.6)],w=.8)
line('F','torso',[(1.2,151.9),(5.0,151.9),(9.0,152.7),(13.0,153.7),(17.4,154.6)]); line('F','torso',[(8.6,150.6),(12.2,151.0),(15.6,151.9)],w=.8)
line('F','torso',[(0,150.4),(0,146),(0,141),(0,135.9)],both=False)
line('F','torso',[(.2,135.6),(3.2,133.2),(7,131.6),(11,131.6),(15,133.3),(18.3,136.6),(20.6,140.4),(22.0,143.6)],w=1.15,taper='e'); line('F','torso',[(12.0,146.6),(15.6,145.6),(19.6,145.9)],w=.8); line('F','torso',[(8.6,136.2),(11.6,136.2),(14.6,137.6)],w=.7)
line('F','arm',[(17.2,154.6),(19.4,151.8),(21.4,148.2),(22.9,144.4)],w=1.1)
# ------------ belly: closed blocks like the original
line('F','torso',[(0,133.4),(0,128),(0,121),(0,115.0)],both=False); line('F','torso',[(0,112.6),(0,110.8)],both=False,w=1.1); line('F','torso',[(0,109.6),(0,106.6)],both=False,w=.8)
line('F','torso',[(7.6,131.2),(8.8,129.4),(9.1,127.6),(8.4,126.9)],taper='s'); line('F','torso',[(8.4,126.9),(9.3,125.4),(9.4,122.8),(8.7,121.4)],taper='n'); line('F','torso',[(8.7,121.4),(9.4,119.8),(9.3,117.4),(8.5,116.0)],taper='n'); line('F','torso',[(8.5,116.0),(8.9,113.6),(8.2,110.2),(7.0,107.2)],taper='e')
for y,x1 in ((126.9,8.4),(121.4,8.7),(116.0,8.5)): line('F','torso',[(.2,y+.5),(2.2,y-.5),(5.2,y-.7),(x1,y)],taper='n',w=.95)
line('F','torso',[(11.4,132.2),(14.0,131.6),(16.9,129.4)]); line('F','torso',[(10.2,129.4),(13.0,128.4),(15.8,125.8)]); line('F','torso',[(10.0,126.0),(12.4,124.8),(14.6,122.4)],w=.95); line('F','torso',[(10.0,122.6),(11.9,121.4),(13.4,119.4)],w=.9)
line('F','torso',[(15.4,115.0),(13.4,110.8),(10.2,106.6)]); line('F','torso',[(11.4,118.4),(11.6,114.4),(10.4,110.6)],w=.85)
line('S','torso',[(3.2,135.0),(.4,129.6),(-1.2,124.4),(-1.8,118.0)]); line('S','torso',[(-3.4,142.4),(-4.2,136.6),(-3.2,130.0)],w=.95); line('S','torso',[(2.2,117.0),(.4,112.0),(-.8,107.4)],w=.85)
# ------------ shoulder and arm (0 front, 90 outside, 180 back)
line('F','arm',[(23.2,152.6),(25.4,149.8),(26.8,146.2)],w=.85); line('F','arm',[(23.4,145.0),(27.2,142.8),(30.4,141.0),(34.4,139.4)])
limb('upper',[(.08,86),(.22,86),(.36,76),(.48,62),(.55,50)]); limb('upper',[(.10,124),(.26,116),(.40,102),(.55,76)]); limb('upper',[(.06,156),(.22,148),(.38,130)],w=.85)
limb('upper',[(.50,48),(.64,58),(.80,66),(.97,62)]); limb('upper',[(.40,-50),(.58,-62),(.76,-68),(.95,-56)],w=.95); limb('upper',[(.58,6),(.72,14),(.86,10)],w=.7)
limb('upper',[(.42,108),(.58,122),(.74,128),(.88,134)]); limb('upper',[(.38,178),(.56,174),(.74,164),(.87,152)]); limb('upper',[(.46,-124),(.66,-136),(.87,-148)],w=.95); limb('upper',[(.80,140),(.88,152),(.90,170)],w=.85)
limb('fore',[(.02,42),(.16,35),(.32,30),(.52,20),(.76,6)]); limb('fore',[(.08,-34),(.24,-39),(.44,-34),(.66,-20)],w=.95); limb('fore',[(.02,-18),(.075,2),(.05,24)],w=.85)
limb('fore',[(.05,96),(.24,105),(.44,109),(.68,104)],w=.95); limb('fore',[(.10,150),(.34,157),(.56,154),(.78,144)],w=.95); limb('fore',[(.14,-110),(.38,-122),(.64,-130)],w=.85); limb('fore',[(.90,66),(.94,92),(.93,116)],w=.7)
# ------------ back
line('B','torso',[(0,148.4),(0,140),(0,130),(0,120),(0,113),(0,106.8)],both=False,w=1.05); line('B','torso',[(1.7,154.2),(1.0,151.8),(1.9,149.4)],w=.9); line('B','torso',[(3.2,158.8),(1.4,158.1),(0,158.0),(-1.4,158.1),(-3.2,158.8)],both=False,w=.9)
line('B','torso',[(4.6,155.6),(7.6,152.8),(12.0,151.4)],w=.9); line('B','torso',[(7.8,149.4),(5.9,144.8),(6.2,140.0),(9.0,135.8)],w=1.05); line('B','torso',[(1.0,130.6),(2.6,135.4),(4.6,140.0)],w=.95)
line('B','torso',[(8.6,144.0),(13.0,143.2),(17.8,145.2)],w=.95); line('B','torso',[(9.2,140.2),(13.8,137.8),(18.2,138.6),(21.4,140.8)],w=1.05); line('B','torso',[(10.0,147.2),(14.0,147.5),(18.2,149.4)],w=.85)
line('B','arm',[(18.8,149.4),(21.8,147.7),(25.4,145.2)]); line('B','arm',[(20.0,144.4),(23.6,143.4),(27.8,141.2)],w=.95)
line('B','torso',[(15.6,133.4),(12.8,127.6),(9.2,122.8)]); line('B','torso',[(14.4,124.6),(13.6,121.4),(12.4,118.8)],w=.85); line('B','torso',[(11.6,121.6),(7.4,117.2),(2.6,114.2)]); line('B','torso',[(3.4,129.6),(3.0,123.4),(3.3,117.4)],w=.85); line('B','torso',[(9.8,113.4),(8.2,109.6),(5.8,106.6)],w=.9); line('B','torso',[(13.6,113.4),(12.6,108.8)],w=.8)
# ------------ ear
_ts=np.where(np.char.startswith(tn,'ear')|(tn=='head'))[0]; SETS['ear']=(_ts,V[T[_ts,0]],V[T[_ts,1]]-V[T[_ts,0]],V[T[_ts,2]]-V[T[_ts,0]])
def earat(q,r): a=np.radians(q); y=EAR[0]+EAR[2]*r*np.sin(a); return y,EAR[1]-EAR[3]*r*np.cos(a)-.135*EAR[2]*r*np.sin(a)
def rim(q,back=.06):
    """how far out the edge of the ear is in this direction"""
    R=np.arange(.6,1.36,.02); h=cast('ear',np.array([[.3,*earat(q,r)] for r in R]),np.tile([-1.,0,0],(len(R),1))); x=np.array([(V[T[k[0]]]*np.array([1-k[1]-k[2],k[1],k[2]])[:,None]).sum(0)[0] if k else 0 for k in h]); on=np.where(x>x[-6:].mean()+.0055)[0]; return (R[on[-1]]-back) if len(on) else .80
def ear(qs,rs,sc,taper,edge=False):
    P=spline(np.array([earat(q,r) for q,r in zip(qs,rs)]),.004); n=len(P)
    for sx in(1,-1):
        put(cast('ear',np.c_[np.full(n,3.*sx),P],np.tile([-1.*sx,0,0],(n,1))),n,1.,taper,sc,'ear')
        if edge: FE[-1]['crease']=True
_q=np.arange(150,-131,-20.); ear(_q,[rim(q,.03) for q in _q],1.6,'n',True); _q=np.arange(120,-71,-19.); ear(_q,[rim(q)*.56 for q in _q],1.0,'b')
# ------------ legs
limb('thigh',[(.58,26),(.72,34),(.84,39),(.94,28)]); limb('thigh',[(.58,-38),(.74,-46),(.87,-47),(.97,-32)]); limb('thigh',[(.60,2),(.72,-3),(.83,-6)],w=.8)
limb('thigh',[(.58,96),(.74,98),(.92,100)],w=.95); limb('thigh',[(.58,152),(.76,148),(.96,134)]); limb('thigh',[(.58,-152),(.76,-148),(.96,-134)]); limb('thigh',[(.955,150),(.995,180),(.955,210)],w=.85)
limb('shin',[(-.075,-34),(-.115,-10),(-.105,18),(-.045,36)],w=.95); limb('shin',[(-.05,-36),(.04,-25),(.066,0),(.04,25),(-.04,37)]); limb('shin',[(.09,-12),(.135,-6)],w=.8); limb('shin',[(.085,16),(.125,16)],w=.75)
limb('shin',[(.10,16),(.28,10),(.46,4),(.66,-2),(.86,-5)]); limb('shin',[(.07,42),(.24,53),(.44,52),(.66,38)]); limb('shin',[(.07,-52),(.24,-73),(.42,-75),(.58,-58)]); limb('shin',[(.12,96),(.32,102),(.52,98)],w=.9)
limb('shin',[(.03,180),(.18,180),(.36,179)],w=.95); limb('shin',[(.26,104),(.40,130),(.455,154),(.37,175)]); limb('shin',[(.28,-104),(.43,-132),(.485,-156),(.38,-176)]); limb('shin',[(.60,148),(.76,157),(.92,166)],w=.85); limb('shin',[(.60,-148),(.76,-157),(.92,-166)],w=.85)
# ------------ shorts
nn=np.array([0,1.,-.10]); nn/=np.linalg.norm(nn); BAND=.034; ring('shorts',nn,nn@np.array([0,WAIST-BAND,0]),w=1.)
border('shorts',w=B_*.80); RIB0=len(FE)
for q in range(0,360,9):
    a=np.radians(q); d=np.array([np.sin(a),0,np.cos(a)]); P=[]
    for f in (.16,.5,.84): y=WAIST-BAND*f; P.append([0,y,.0])
    P=np.array(P); P[:,1]+=.10*(d[2]*.12); put(cast('shorts',P,np.tile(d,(3,1)),True),3,1.,'n',.70,'rib')
RIB1=len(FE)
for f in FE[RIB0:RIB1]: f['fine']=1
for q in (70,82,94): limb('thigh',[(-.085,q),(.10,q),(.30,q),(.50,q),(.555,q)],taper='n',w=.85,kind='shorts')
line('F','shorts',[(0,101.4),(0,97.4),(0,93.4)],both=False,w=.95,taper='e'); line('B','shorts',[(0,101.2),(0,95),(0,89.2)],both=False,w=.95,taper='e')
for x,y0,y1 in ((4.0,100.4,97.4),(7.6,100.6,98.4),(11.2,100.4,97.0)): line('F','shorts',[(x,y0),(x+.3,(y0+y1)/2),(x+.4,y1)],w=.75); line('B','shorts',[(x,y0-.2),(x+.3,(y0+y1)/2),(x+.4,y1)],w=.75)
line('F','shorts',[(1.6,91.4),(4.6,92.8),(8.4,93.2)],w=.9); line('F','shorts',[(2.4,88.6),(5.2,88.8),(7.8,87.8)],w=.85); line('F','shorts',[(3.4,96.0),(6.4,95.4)],w=.75); line('F','shorts',[(5.0,84.6),(7.4,82.4)],w=.75)
line('B','shorts',[(2.4,88.4),(6.0,87.0),(10.4,87.6)],w=.95); line('B','shorts',[(4.0,84.4),(7.6,82.4),(11.0,82.6)],w=.8); line('B','shorts',[(12.6,91.6),(9.4,90.0)],w=.8)
# ------------ shoes
for s in 'LR': border('shoe'+s,w=B_*.80)
ring('shoe',[0,1,0],.0230,w=1.)
fx=rest[idx['toL']]-rest[idx['ftL']]; fx[1]=0; fx/=np.linalg.norm(fx); sd=np.array([fx[2],0,-fx[0]]); A_=rest[idx['ftL']]
def top(pts,**k): line('T','shoe',[((A_+fx*u+sd*v)[0]*100,(A_+fx*u+sd*v)[2]*100) for u,v in pts],step=.009,**k)
for u in (.052,.070,.088,.106): top([(u-.003,-.0185),(u+.002,0),(u-.003,.0185)],w=.85)
top([(.036,-.024),(.072,-.0235),(.108,-.021),(.122,-.010),(.125,0),(.122,.010),(.108,.021),(.072,.0235),(.036,.024)],taper='n',w=.9)
top([(.146,-.044),(.170,-.026),(.180,0),(.170,.026),(.146,.044)],w=.9)
def flank(pts,**k):
    for sg in(1,-1):
        P=spline(np.array(pts),.010); O=A_*[1,0,1]+fx*P[:,:1]+np.array([0,1,0])*P[:,1:2]+sd*.3*sg; 
        for sx in(1,-1): put(cast('shoe',O*[sx,1,1],np.tile(-sd*sg*[sx,1,1],(len(P),1))),len(P),1.,k.get('taper','b'),k.get('w',.9),('flank',pts[0]))
flank([(-.034,.025),(-.020,.040),(-.022,.066)]); flank([(.020,.078),(.040,.050),(.062,.026)]); flank([(.062,.026),(.092,.030),(.112,.046)],w=.85); flank([(.150,.026),(.166,.034),(.176,.044)],w=.85)
# darker where muscles meet
pts=np.vstack([(V[f['t']]*np.c_[1-f['u'].sum(1),f['u']][...,None]).sum(1) for f in FE if not f.get('crease')]); dd,_=cKDTree(pts).query(V); AO=1-.20*np.exp(-(dd/.017)**2); AO[mat==2]=1
if __name__=='__main__':
    from look import *
    print('verts',len(V),'tris',len(T),'lines',len(FE),'points',sum(len(f['t']) for f in FE))
    col=np.array([[96,96,97],[60,60,65],[132,132,135]],float)[mat]*AO[:,None]; M=dict(V=V,T=T,E=edges(T),N=N,col=col)
    ims=[arr(draw(M,Cam(yaw=y,pitch=6,center=(0,.92,0),scale=520,w=640,h=1020),feats=FE,width=2.4)) for y in (0,-40,-90,180)]
    cv2.imwrite('m2.png',np.hstack(ims))
