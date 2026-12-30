from moves_push import *
# ---------------------------------------------------------------- lying on a bench
def lie(a=0,h=G.BH,z=.0,feet=(.27,.52),pelz=.20,head=4,**k):
    """on the back, trunk raised a degrees from flat"""
    ca,sa=cos(rad(a)),sin(rad(a)); p=dict(rp=(-90+a,0,0),sp=(-4,0,0),hd=(head,0,0),leg=dict(x=feet[0],z=feet[1],yaw=14,k=(.4,1,.4)))
    if a>0: o=np.array([0,h+.098*ca+.02,.115]) ; p['pel']=(0,o[1]+.02,o[2]-.01)
    else: p['pel']=(0,h+.10,pelz)
    return up(p,**k)
def shoulders(p):
    q=settle({k:v for k,v in p.items() if k[:3]!='arm' and k not in('bar','hold','barat')}); X=rig.pose(q)[1]; return (X[IX['shL']]+X[IX['shR']])/2
def bpress(slug,*g,a=0,w=.36,o=1,e=(.9,-.8,.25),touch=(.0,.055,.0),top=(.0,.60,.0),kind='bar',lat=None,hold=None,we=-12,lift=None,bench=None,cam=(-55,14),decl=0,hx=None,z0=None,**k):
    """press from the chest: positions measured from the shoulders in the trunk's own frame (up = away from the bench)"""
    P=lie(a,**k); S_=shoulders(P); R=Rx(-90+a); T0=S_+R@np.array([0,-touch[2],touch[1]+.125]) ; vert=np.array([0,1.,0])
    b0=S_+np.array([0,0,0])+R@np.array([0,touch[2],touch[1]+.105]); b1=S_+vert*top[1]*1.0+np.array([0,0,top[2]])
    def f(s):
        b=b0+(b1-b0)*s
        if kind=='bar': return up(P,bar=tuple(b),hold=dict(w=w,o=o,e=e,we=we,**({} if lat is None else dict(lat=lat)),**(hold or {})))
        x=w[0]+(w[1]-w[0])*s; return up(P,arm=dict(g=(x,b[1],b[2]),lat=mix(lat[0],lat[1],s) if isinstance(lat[0],tuple) else lat,e=e,we=we,curl=.95))
    return ex(slug,f,*g,cam=cam)
FB=(fixed((0,0,-.30)),G.bench_flat())
RKU=many(*[rod((s*.55,.03,0),(s*.55,1.02,0),.022,G.FRAME,8,.1) for s in(-1,1)],*[box((s*.55-.03,0,-.18),(s*.55+.03,.045,.18),G.FRAME,.12) for s in(-1,1)],*[tube([(s*.55,1.0,0),(s*.55,1.0,.05),(s*.55,1.05,.07)],.014,G.STEEL,7) for s in(-1,1)])
bpress('bench-press',('bar',BB),FB,e=(.9,-.9,.6),touch=(0,.034,-.13)); bpress('barbell-wide-bench-press',('bar',BB),FB,w=.47,e=(1,-.8,.30),touch=(0,.036,-.11)); bpress('close-grip-bench-press',('bar',BB),FB,w=.205,e=(.45,-.8,.9),touch=(0,.031,-.175)); bpress('reverse-grip-bench-press',('bar',BB),FB,w=.30,o=-1,e=(.35,-.8,.9),touch=(0,.031,-.175),we=-10)
SM=lambda z:(fixed((0,0,z)),RAIL()); smz=lambda sl:BOOK[sl].solve(.5).p['bar'][2]
for sl,kw in (('smith-machine-bench-press',dict(e=(.9,-.9,.6),touch=(0,.036,-.11),top=(0,.60,.11))),('smith-close-grip-bench-press',dict(w=.205,e=(.45,-.8,.9),touch=(0,.032,-.15),top=(0,.59,.15)))): bpress(sl,('bar',smithbar()),FB,cam=(-48,12),**kw); BOOK[sl].gear.append((fixed((0,0,smz(sl))),RAIL(.70,1.62).done()))
INC=lambda a:(fixed(),G.bench_inc(a))
bpress('incline-bench-press',('bar',BB),INC(38),a=38,touch=(0,.058,-.065),e=(.9,-1,.2),feet=(.26,.50)); bpress('smith-incline-bench-press',('bar',smithbar()),INC(38),a=38,touch=(0,.059,-.045),top=(0,.60,.135),e=(.9,-1,.2),feet=(.26,.50),cam=(-48,12)); BOOK['smith-incline-bench-press'].gear.append((fixed((0,0,smz('smith-incline-bench-press'))),RAIL(.70,1.62).done()))
# decline: head low, shins over the rollers
def declp(a=-15,**k):
    R=Rx(-90-15); p=dict(pel=(0,.665,.17),rp=(-90+a,0,0),sp=(-2,0,0),hd=(6,0,0),leg=dict(f=None)); L_=Rx(15)
    for sd,sx in(('L',1),('R',-1)): p['leg'+sd]=dict(fk=(34,4,0),kn=84,an=-6)
    del p['leg']; return up(p,**k)
def dec(slug,*g,w=.36,o=1,e=(.9,-.8,.70),kind='bar',lat=None,we=-12,b0=(0,.032,-.155),top=.60,**k):
    P=declp(); S_=shoulders(P); R=Rx(-105); B0=S_+R@np.array([0,b0[2],b0[1]+.105]); B1=S_+np.array([0,top,.06])
    def f(s):
        b=B0+(B1-B0)*s
        if kind=='bar': return up(P,bar=tuple(b),hold=dict(w=w,o=o,e=e,we=we))
        x=w[0]+(w[1]-w[0])*s; return up(P,arm=dict(g=(x,b[1],b[2]),lat=mix(lat[0],lat[1],s) if isinstance(lat[0],tuple) else lat,e=e,we=we,curl=.95))
    return ex(slug,f,*g,(fixed((0,.045,-.02)),G.bench_dec()),cam=(-55,13),**k)
dec('decline-bench-press',('bar',BB)); dec('barbell-decline-wide-grip-press',('bar',BB),w=.47,e=(1,-.8,.65)); dec('decline-dumbbell-press',*DBL,kind='db',w=(.40,.20),lat=((1,0,.35),(1,0,.1)))
DBP=dict(kind='db',lat=((1,0,.45),(1,0,.05)),e=(1,-.9,.55),touch=(0,.03,-.13))
bpress('dumbbell-bench-press',*DBL,FB,w=(.42,.20),**DBP); bpress('incline-dumbbell-press',*DBL,INC(38),a=38,w=(.42,.20),feet=(.26,.50),**{**DBP,'e':(1,-1,.25),'touch':(0,.03,-.07)}); bpress('incline-dumbbell-hammer-press',*DBL,INC(38),a=38,w=(.30,.18),feet=(.26,.50),kind='db',lat=(0,.35,-1) if 0 else (0,-.5,-1),e=(.5,-1,.4),touch=(0,.03,-.08))
def single(slug,src):
    e=BOOK[src]; f0=e.f
    def f(s): p=f0(s); a=dict(p['arm']); del p['arm']; p['armL']=a; p['armR']=dict(wb=('pelvis',(.12,.16,.135),(0,-1,0),(-1,0,0)),e=(1,-.2,-.4),curl=.2); return p
    return ex(slug,f,DBL[0],FB,cam=e.cam)
single('single-arm-dumbbell-bench-press','dumbbell-bench-press')
# flys: long arms, wide arc
def fly(slug,*g,a=0,lo=78,hi=6,el=22,P=None,cam=(-50,16),gear=(),low=.085,**k):
    P=P or lie(a,feet=(.26,.50) if a else (.27,.52)); R=Rx(P['rp'][0]); S_=shoulders(P); X=rig.pose(settle(P))[1]; sx=X[IX['shL']][0]+.02
    def f(s):
        t=lo+(hi-lo)*s; r=.56; upv=np.array([0,cos(rad(a*.55)),-sin(rad(a*.55))]) if 0 else np.array([0,1.,0]); g_=np.array([sx,S_[1],S_[2]])+np.array([1.,0,0])*(r*sin(rad(t)) -.13*s)+upv*(r*cos(rad(t)))+R@np.array([0,-low*(1-s),0]); return up(P,arm=dict(g=tuple(g_),lat=(0,0,-1),e=(1,-.9,-.05),we=0,curl=.95))
    return ex(slug,f,*g,cam=cam,**k)
fly('dumbbell-fly',*DBL,FB); fly('incline-dumbbell-fly',*DBL,INC(38),a=38); fly('dumbbell-decline-fly',*DBL,(fixed((0,.045,-.02)),G.bench_dec()),P=declp())
# floor press, neutral grip
def floorp(s): 
    P=bridge(.112,0); del P['arm']; S_=shoulders(P); y=.395+.305*s; return up(P,arm=dict(g=(.375-.135*s,y,S_[2]+.17*(1-s)+.0*s),lat=(0,0,-1),e=(.6,-1,.5),curl=.95))
ex('neutral-grip-floor-press',floorp,*DBL,cam=(-52,14))
# triceps on the bench
def skull(slug,*g,a=0,w=.13,P=None,kind='bar',one=False,lat=None,behind=.0,cam=(-58,13),e=(.18,.9,-.5),up_=.0,**k):
    P=P or lie(a,feet=(.26,.50) if a else (.27,.52)); S_=shoulders(P); X=rig.pose(settle(P))[1]; ua,fa=rig.arm['L']['l1'],rig.arm['L']['l2']+.075; t=16+behind; E_=S_+np.array([0,cos(rad(t)),-sin(rad(t))])*ua
    def f(s):
        b=118-112*s; d=np.array([0,cos(rad(t+b)),-sin(rad(t+b))]); H_=E_+d*fa
        if kind=='bar': return up(P,bar=tuple(H_),hold=dict(w=w,o=1,e=e,we=-6))
        A_=dict(g=(w,H_[1],H_[2]),lat=lat or (0,-.2,-1) ,e=e,we=0,curl=.95)
        if lat is None:
            u=nrm(np.cross((1,0,0),d)); A_['lat']=tuple(u)
        if one: return up(P,armL=A_,armR=dict(wb=('pelvis',(.12,.16,.135),(0,-1,0),(-1,0,0)),e=(1,-.2,-.4),curl=.2))
        return up(P,arm=A_)
    return ex(slug,f,*g,cam=cam,**k)
EZ=G.ezbar(); skull('skull-crusher',('bar',EZ),FB); skull('decline-close-grip-skull-press',('bar',EZ),(fixed((0,.045,-.02)),G.bench_dec()),P=declp()); skull('dumbbell-skull-crusher',*DBL,FB,kind='db',w=.16); skull('dumbbell-lying-triceps-extension',*DBL,FB,kind='db',w=.17,behind=12)
skull('barbell-incline-triceps-extension',('bar',EZ),(fixed(),G.bench_inc(38,back=.70)),a=38,behind=10)
SDB=lambda c:(lambda d:(np.stack([np.array([1.,0,0]),d,np.cross([1.,0,0],d)],1)@Rz(90)@I3,(c.grip('L')+c.grip('R'))/2+d*.075))(nrm(np.cross(np.array([1.,0,0]),nrm((c.grip('L')+c.grip('R'))/2-(c.bone('faL')+c.bone('faR'))/2)))) 
skull('single-dumbbell-skullcrusher',FB,(SDB,G.dumbbell(.30,.066)),kind='db',w=.045)
def tate(s):
    P=lie(0); S_=shoulders(P); X=rig.pose(settle(P))[1]; b=100-94*s; return up(P,arm=dict(g=(.10+.13*s,S_[1]+.27+.28*s,S_[2]+.0),lat=(0,.0,-1),e=(1,.0,.0),we=0,curl=.95))
ex('tate-press',tate,*DBL,FB,cam=(-38,18))
def jm(s): 
    P=lie(0); S_=shoulders(P); return up(P,bar=(0,S_[1]+.24+.36*s,S_[2]-.05+.05*s),hold=dict(w=.17,o=1,e=(.3,.1,1),we=-4))
ex('jm-press',jm,('bar',BB),FB,cam=(-58,13))
# pullovers
def pullo(slug,*g,P=None,kind='bar',w=.17,cam=(-60,12),lo=150,hi=6,el=16,y0=.0,**k):
    P=P or lie(0); S_=shoulders(P)
    def f(s): t=lo+(hi-lo)*s; d=np.array([0,cos(rad(t*.62 if 0 else t*.70)),-sin(rad(t*.70))]); H_=S_+d*(.60 if s>.0 else .60); return up(P,**(dict(bar=tuple(H_),hold=dict(w=w,o=1,e=(.8,.3,-.8) if 0 else (.9,.5,-.2),we=0)) if kind=='bar' else dict(arm=dict(g=(w,H_[1],H_[2]),lat=(-.2,0,0) if 0 else tuple(nrm(np.cross((1,0,0),d))),e=(.9,.5,-.2),curl=.8))))
    return ex(slug,f,*g,cam=cam,**k)
DBO=lambda c:(lambda d:(np.stack([np.cross(d,[1.,0,0]),-d,np.cross(np.cross(d,[1.,0,0]),-d)],1)@Rz(90),(c.grip('L')+c.grip('R'))/2+d*.09))(nrm((c.grip('L')+c.grip('R'))/2-(c.bone('shL')+c.bone('shR'))/2))
pullo('dumbbell-pullover',(DBO,G.dumbbell(.30,.068)),FB,kind='db',w=.045); pullo('barbell-bent-arm-pullover',('bar',EZ),FB,w=.15); pullo('barbell-decline-wide-grip-pullover',('bar',BB),(fixed((0,.045,-.02)),G.bench_dec()),P=declp(),w=.36,lo=160)
