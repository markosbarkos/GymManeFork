from scene import *; import gear as G; from gear import Rx,Ry,Rz,I3,at,many; from muscles import MW,MUS
rig=RG; HN=rig.hand; IX=rig.i
ZERO=dict(heel=0.,toe=0.,y=0.,roll=0.,we=0.,wf=0.,wd=0.,pr=0.,tb=0.,an=0.)
def mix(a,b,s):
    if isinstance(a,dict):
        r={}
        for k in list(a)+[k for k in b if k not in a]:
            x,y=a.get(k,ZERO.get(k)),b.get(k,ZERO.get(k)); r[k]=y if x is None else x if y is None else mix(x,y,s)
        return r
    if isinstance(a,(tuple,list,np.ndarray)) and not isinstance(a[0],str): return tuple(mix(x,y,s) for x,y in zip(a,b))
    if isinstance(a,(int,float,np.floating)) and not isinstance(a,bool): return a+(b-a)*s
    return a
def up(a,**k):
    """copy with changes, nested dicts merged"""
    a=dict(a)
    for n,v in k.items(): a[n]={**a[n],**v} if isinstance(v,dict) and isinstance(a.get(n),dict) else v
    return a
VEC=('g','w','e','lat','k','pit','fd')
def mirror(d): return {k:((-v[0],v[1],v[2]) if k in VEC and v is not None else v) for k,v in d.items()}
def settle(p):
    """fills in both arms and legs from the shared left-side description, the bar and the hold"""
    was=rig.lite; rig.lite=True
    try: return settle_(p)
    finally: rig.lite=was
def settle_(p):
    p=dict(p); Rb=I3
    if 'barat' in p:
        n,o=p['barat']; q={k:v for k,v in p.items() if k not in('barat','hold','arm','armL','armR')}; q=settle(q); RR,XX=rig.pose(q); p['bar']=tuple(XX[IX[n]]+RR[IX[n]]@np.array(o,float)); 
        if p.get('barv'): p['bar']=(p['bar'][0],p['bar'][1],p['barv'][0])
    if 'cup' in p:   # both hands on one weight in front of the chest, given in the chest's own frame
        w,h,fz,o=p['cup']; q=settle({k:v for k,v in p.items() if k not in('cup','arm','armL','armR')}); RR,XX=rig.pose(q); R=RR[IX['sp5']]; X=XX[IX['sp5']]; p.pop('arm',None)
        for sd,sx in (('L',1),('R',-1)): p['arm'+sd]=dict(g=X+R@np.array([sx*w,h,fz]),lat=R@np.array([sx*o[0],o[1],o[2]]),e=R@np.array([sx*p.get('ce',(.35,-1,.15))[0],p.get('ce',(.35,-1,.15))[1],p.get('ce',(.35,-1,.15))[2]]),curl=p.get('cc',.45),we=p.get('cwe',-20),thumb=p.get('cth',.1))
    if 'bar' in p:
        r=p.get('barr',(0,0,0)); Rb=Ry(r[1])@Rx(r[0])@Rz(r[2])
        if 'hold' in p:
            h=p['hold']; b=np.array(p['bar'],float)
            for sd,sx in (('L',1),('R',-1)):
                if sd in h.get('off',''): continue
                a=dict(g=b+Rb@np.array([sx*h['w'],h.get('dy',0),h.get('dz',0)]),lat=Rb@np.array([sx*h.get('o',1),0,0]),we=h.get('we',0),curl=h.get('curl',.95),e=(sx*h['e'][0],h['e'][1],h['e'][2]),cl=h.get('cl',(0,0)),**({'ec':1} if h.get('ec') else {}))
                if 'lat' in h: a['lat']=Rb@np.array([sx*h['lat'][0],h['lat'][1],h['lat'][2]])
                p['arm'+sd]={**a,**p.get('arm'+sd,{})}
    for lim in ('arm','armL','armR'):   # hand resting on the body: wb=(bone, offset, index-to-little direction, finger direction), left-side numbers
        if lim in p and 'wb' in p[lim]:
            q=settle({k:v for k,v in p.items() if k not in('arm','armL','armR','bar','hold','barat','cup')}); RR,XX=rig.pose(q); a=dict(p[lim]); n,o,la,fd=a.pop('wb'); 
            for sd,sx in (('L',1),('R',-1)):
                if lim!='arm' and lim[-1]!=sd: continue
                m=np.array([sx,1,1]); nn=n if n[-1] not in 'LR' or n in('head','pelvis') else n[:-1]+sd; R=RR[IX[nn]]; X=XX[IX[nn]]; la_=nrm(R@(np.array(la,float)*m)); fw=orth(R@(np.array(fd,float)*m),la_); hw=rig.hold(sd,a); H1=np.stack([fw,np.cross(la_,fw)*sx,la_],1); H0=np.stack([hw['f'],hw['m'],np.cross(hw['f'],hw['m'])*sx],1)
                b_={k:v for k,v in a.items()}; b_['g']=X+R@(np.array(o,float)*m); b_['Rh']=H1@H0.T; e_=np.array(b_.get('e',(.5,-.5,-.5)),float)*m; b_['e']=R@e_ if b_.pop('eb',1) else e_; p['arm'+sd]={**b_,**({} if lim!='arm' else p.get('arm'+sd,{}))}
            if lim=='arm': del p['arm']
    p['Rbar']=Rb
    for lim in ('arm','leg'):
        if lim in p: L_=dict(p[lim]); p[lim+'L']={**L_,**p.get(lim+'L',{})}; p[lim+'R']={**mirror(L_),**p.get(lim+'R',{})}; del p[lim]
    return p
class Ctx:
    def __init__(s,p,RR,XX): s.p,s.RR,s.XX=p,RR,XX
    def grip(s,sd):
        h=IX['hd'+sd]; R=s.RR[h]; return s.XX[h]+R@(rig.gpt(sd,s.p.get('arm'+sd,{}))-rig.J[h])
    def ax(s,sd,k): return s.RR[IX['hd'+sd]]@rig.hold(sd,s.p.get('arm'+sd,{}))[k]
    def bone(s,n,o=(0,0,0)): return s.XX[IX[n]]+s.RR[IX[n]]@np.asarray(o,float)
    def rot(s,n): return s.RR[IX[n]]
def inhand(sd,off=(0,0,0),spin=0):
    """gear whose x axis lies along the grip"""
    def f(c):
        la,f_=c.ax(sd,'lat'),c.ax(sd,'f'); x=la*(1 if sd=='L' else -1); y=nrm(f_-x*(f_@x)); R=np.stack([x,y,np.cross(x,y)],1); R=R@Rx(spin) if spin else R; return R,c.grip(sd)+R@np.asarray(off,float)
    return f
def hang(sd):
    """a weight that hangs straight down from the fist, its handle in line with the fist"""
    def f(c): la=c.ax(sd,'lat')*(1 if sd=='L' else -1); x=nrm(np.array([la[0],0.,la[2]])); return np.stack([x,np.array([0,1.,0]),np.cross(x,(0,1.,0))],1),c.grip(sd)
    return f
def onbar(c): return c.p['Rbar'],np.array(c.p['bar'],float)
def fixed(t=(0,0,0),R=I3): t=np.asarray(t,float); return lambda c:(R,t)
class Ex:
    def __init__(s,slug,f,gear=(),mode='rep',cam=(-35,7),links=(),turn=.5,size=1.,lift=0.):
        s.slug,s.f,s.mode,s.cam,s.links,s.turn,s.size=slug,f,mode,cam,list(links),turn,size; s.gear=[(h if callable(h) else fixed(*h) if isinstance(h,tuple) else {'fix':fixed(),'bar':onbar,'L':inhand('L'),'R':inhand('R'),'hangL':hang('L'),'hangR':hang('R')}[h],g.done() if isinstance(g.V,list) else g) for h,g in gear]
    def solve(s,u,off=None):
        rig.cur=s.slug; p=settle(s.f(u)); o=OFFS.get(s.slug) if off is None else off
        if o is not None: p=aside(p,*(off if off is not None else offat(o,u,s.mode=='loop')))
        w_=SWING.get(s.slug)
        if w_:
            for sd,y in w_.items(): a=p.get('arm'+sd,{}); p['arm'+sd]=dict(a,sw=a.get('sw',0.)+swat(y,u,s.mode=='loop'))
        h_=HINGE.get(s.slug)
        if h_:
            for sd,y in h_.items(): p['arm'+sd]=dict(p.get('arm'+sd,{}),pv=vecat(y,u,s.mode=='loop'))
        RR,XX=rig.pose(p); c=Ctx(p,RR,XX); c.info=dict(rig.info); return c
def offat(o,u,loop):
    """the small detour of both hands at u, from the table made by clear.py"""
    n=len(o); x=(u%1)*n if loop else min(1,max(0,u))*(n-1); i=int(np.floor(x)) if loop else min(n-2,int(np.floor(x))); f=x-i; ix=[(i+k)%n for k in(-1,0,1,2)] if loop else [max(0,i-1),i,i+1,min(n-1,i+2)]
    w=(-.5*f+f*f-.5*f**3,1-2.5*f*f+1.5*f**3,.5*f+2*f*f-1.5*f**3,-.5*f*f+.5*f**3); v=sum(a*o[k] for a,k in zip(w,ix)); return v[0],v[1]
def aside(p,oL,oR):
    """moves what the hands hold by oL and oR (metres), never farther from the shoulder than before; arms given by angles are turned into arms given by the hand first"""
    if max(np.abs(oL).max(),np.abs(oR).max())<1e-5: return p
    p=dict(p); RR,XX=rig.pose(p); mv=[]; pair=(np.abs(np.asarray(oL,float)-np.asarray(oR,float)).max()<.004 and min(np.abs(oL).max(),np.abs(oR).max())>=1e-5) or 'kc' in p or 'pc' in p
    if pair: oL=oR=(np.asarray(oL,float)+np.asarray(oR,float))/2
    for sd,o in(('L',np.asarray(oL,float)),('R',np.asarray(oR,float))):
        a=dict(p.get('arm'+sd,{})); h=IX['hd'+sd]; S,E,W=XX[IX['ua'+sd]],XX[IX['fb'+sd]],XX[h]
        if 'g' not in a: k={x:a[x] for x in('curl','thumb','spread','cl','auto') if x in a}; a=dict(k,g=W+RR[h]@(rig.gpt(sd,a)-rig.J[h]),Rh=RR[h],e=E-(S+W)/2)
        g=np.asarray(a['g'],float); v=g+o-S; d=np.linalg.norm(v); L0=np.linalg.norm(g-S); m=max(L0,.607); k_=min(1.,max(0.,(L0-.575)/.03)); v=v*(min(1,m/d) if d>L0 else 1+k_*k_*(3-2*k_)*(L0/d-1)); a['g']=S+v; mv.append(S+v-g)      # a straight arm stays straight
        if np.abs(o).max()>=1e-5: p['arm'+sd]=a
    d=(mv[0]+mv[1])/2
    if pair:
        for sd,m in zip('LR',mv): p['arm'+sd]={**p['arm'+sd],'g':np.asarray(p['arm'+sd]['g'],float)-m+d} if 'g' in p.get('arm'+sd,{}) else p['arm'+sd]
        mv=[d,d]
    for k in('kc','pc'):
        if k in p: p[k]=tuple(np.asarray(p[k],float)+d)
    if 'bar' in p:
        p['bar']=tuple(np.asarray(p['bar'],float)+d)
        for sd,m in zip('LR',mv): p['arm'+sd]={**p['arm'+sd],'g':np.asarray(p['arm'+sd]['g'],float)-m+d} if 'g' in p.get('arm'+sd,{}) else p['arm'+sd]
    return p
def swat(y,u,loop):
    """how far the elbow swings at u, from the table made by swing.py"""
    n=len(y)
    if n==1: return float(y[0])
    x=(u%1)*n if loop else min(1,max(0,u))*(n-1); i=int(np.floor(x)) if loop else min(n-2,int(np.floor(x))); f=x-i; a,b,c,d=(y[(i+k)%n] if loop else y[min(n-1,max(0,i+k))] for k in(-1,0,1,2)); a=2*b-c if not loop and i==0 else a; d=2*c-b if not loop and i==n-2 else d
    return float(b+f*(.5*(c-a)+f*(a-2.5*b+2*c-.5*d+f*(-.5*a+1.5*b-1.5*c+.5*d))))
def vecat(y,u,loop):
    """a direction at u, from the table made by hinge.py"""
    n=len(y); x=(u%1)*n if loop else min(1,max(0,u))*(n-1); i=int(np.floor(x)) if loop else min(n-2,int(np.floor(x))); f=x-i; a,b,c,d=(y[(i+k)%n] if loop else y[min(n-1,max(0,i+k))] for k in(-1,0,1,2)); a=2*b-c if not loop and i==0 else a; d=2*c-b if not loop and i==n-2 else d
    return b+f*(.5*(c-a)+f*(a-2.5*b+2*c-.5*d+f*(-.5*a+1.5*b-1.5*c+.5*d)))
OFFS={}; SWING={}; HINGE={}
BOOK={}
def palm(x,z,yaw=0,y=0.,e=(.5,.1,-1),curl=.06,**k):
    """left hand flat on a surface at height y, fingers pointing to yaw (0 = +z, 90 = +x)"""
    c,s_=np.cos(np.radians(yaw)),np.sin(np.radians(yaw)); return dict(g=(x,y+.034,z),lat=(c,0,-s_),fd=(s_,.0,c),e=e,curl=curl,thumb=.05,**k)
def ex(slug,f,*gear,**k): BOOK[slug]=Ex(slug,f,gear,**k); return BOOK[slug]
def rep(A,B,M=None):
    """from A to B; M: pose passed in the middle"""
    if M is None: return lambda s:mix(A,B,s)
    return lambda s:mix(mix(A,M,min(1,s*2)),mix(M,B,max(0,s*2-1)),ease_(s))
def ease_(s): return s*s*(3-2*s)
def flow(*k):
    """key poses (time, pose) joined with soft starts and stops; last joins the first"""
    k=list(k); T_=[a for a,_ in k]+[1.+k[0][0]]; Q=[b for _,b in k]+[k[0][1]]
    def f(u):
        u=(u-T_[0])%1.+T_[0]
        for i in range(len(k)):
            if u<=T_[i+1]+1e-9: return mix(Q[i],Q[i+1],ease_(min(1,max(0,(u-T_[i])/max(1e-6,T_[i+1]-T_[i])))))
        return Q[-1]
    return f
SUBV=np.arange(0,len(V),3)
def low(p,skip=()):
    """lowest point of the body in this pose"""
    q=settle(p); RR,XX=rig.pose(q); P_,_=rig.skin(V,N,WW,RR,XX); m=np.ones(len(V),bool)
    for k in skip: m&=~BODY[k]
    return P_[m,1].min()
_pn=np.array(pname)[pid]; BON=np.where(np.char.startswith(_pn,'head'),.020,np.where(np.char.startswith(_pn,'ear'),.008,np.where(np.char.startswith(_pn,'shoe'),.006,0.))).astype(np.float32); _hs=WW[:,[i for i,x in enumerate(rig.n) if x[:2]=='hd' or x[0]=='f' and x[1:3].isdigit()]].sum(1); BON=np.maximum(BON,.013*np.clip((_hs-.3)/.5,0,1)).astype(np.float32); BODY=dict(feet=np.char.startswith(_pn,'shoe'),legs=np.char.startswith(_pn,'leg')|np.char.startswith(_pn,'shoe'),arms=(armw>.3)&(_pn=='torso'),head=np.char.startswith(_pn,'head')|np.char.startswith(_pn,'ear'))
def gnd(p,h=0.,skip=('arms',)):
    """moves the body up or down so that it just touches height h"""
    p=dict(p); y=low(p,skip); x=p['pel']; p['pel']=(x[0],x[1]+h-y,x[2]); return p
# ------------------------------------------------------------ pictures
def bounds(e,n=9):
    lo=np.full(2,1e9); hi=-lo; c=Cam(yaw=e.cam[0],pitch=e.cam[1],center=(0,0,0),scale=1,w=0,h=0)
    for u in np.linspace(0,1,n):
        q=e.solve(u); P_,_=rig.skin(V[SUBV],N[SUBV],WW[SUBV],q.RR,q.XX) if 0 else (np.einsum('vb,bij,vj->vi',WW[SUBV],q.RR,V[SUBV])+WW[SUBV]@(q.XX-np.einsum('bij,bj->bi',q.RR,rig.rest)),0); s=c.screen(c.view(P_))[:,:2]; pts=[s]
        for h,g in e.gear: R,t=h(q); pts.append(c.screen(c.view(g.V@R.T+t))[:,:2])
        for r,tn,fn in e.links: pts.append(c.screen(c.view(np.asarray(fn(q))))[:,:2])
        a=np.vstack(pts); lo=np.minimum(lo,a.min(0)); hi=np.maximum(hi,a.max(0))
    return lo,hi
def frame(e,S,pad=.05,cap=.56):
    """scale and centre so the whole movement fits a square of S pixels; cap: figure never bigger than this (box = 1/cap metres)"""
    lo,hi=bounds(e); k=min((1-2*pad)*S/max(hi-lo),cap*S)*e.size; return k,(lo+hi)/2
import pen
def lines_of(e,u,S,k,m,W,q=1.,**kw):
    """every visible line of one moment of a movement"""
    c=e.solve(u); gs=[g for _,g in e.gear]; ats=[h(c) for h,_ in e.gear]
    wires=[(r,resample3(np.asarray(fn(c),float),.03)) for r,tn,fn in e.links if r<=.010]
    for r,tn,fn in [l for l in e.links if l[0]>.010]: gs.append(tube(resample3(np.asarray(fn(c),float),.05),r,tn,6).done()); ats.append((I3,np.zeros(3)))
    cam=Cam(yaw=e.cam[0],pitch=e.cam[1],center=(0,0,0),scale=k,w=S,h=S); cam.o=(-m[0]*k,-m[1]*k); P_,_=rig.skin(V,N,WW,c.RR,c.XX); Vs=[P_];Ns=[vnormals(P_,T)];F=[]
    for x,(R,t) in zip(gs,ats):
        t=np.asarray(t,float); Vs.append(x.V@R.T+t); Ns.append(x.N@R.T)
        for L_ in x.L: F.append((L_[0]@R.T+t,np.broadcast_to(L_[1],L_[0].shape)@R.T,np.broadcast_to(L_[2],L_[0].shape)@R.T,L_[3]))
    key=tuple(id(g) for g in gs) if not [1 for l in e.links if l[0]>.010] else None
    if key is None or key!=getattr(e,'tk',0): T_=[T];o=len(V); 
    if key is None or key!=getattr(e,'tk',0):
        for x in gs: T_.append(x.T+o); o+=len(x.V)
        e.TT=np.vstack(T_).astype(np.int32); e.EE=edges(e.TT); e.tk=key
    return pen.trace(dict(V=np.vstack(Vs),T=e.TT,E=e.EE,N=np.vstack(Ns),bon=BON),cam,FE,F,W,q,minlen=S*.02,wires=wires,**kw)
def picture(e,us,S=300,light=False,width=None,prim=(),sec=()):
    k,m=frame(e,S); W=width or S*.0041+.12
    return [arr(pen.paint(lines_of(e,u,S,k,m,W,q=1. if S<700 else .7,fine=S>=260),S,S,ink=(26,23,19) if light else (255,255,255),bg=0xFFECE8E3 if light else 0xFF1C1C1C)) for u in us]
def resample3(P_,step):
    d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P_,axis=0),axis=1))]; n=max(2,int(np.ceil(d[-1]/step))+1); t=np.linspace(0,d[-1],n); return np.stack([np.interp(t,d,P_[:,k]) for k in range(3)],1)
def tones(sc,prim,sec,light=False):
    w=np.zeros(len(V))
    for k in prim: w=np.maximum(w,MW[:,MUS.index(k)])
    for k in sec: w=np.maximum(w,.40*MW[:,MUS.index(k)])
    c=sc.C.copy(); n=len(V)
    if light: c=232-np.where(c<66,86,np.where(c>125,26,0))-np.where(np.arange(len(c))[:,None]>=n,(110-c)*.55,0); b=c[:n]*(.75+.25*(AO[:,None])); c[:n]=b*(1-w[:,None])+(b*.60)*w[:,None]; return c
    b=c[:n]; c[:n]=b+(168*(b/96)**.35-b)*w[:,None]; return c
def sheet(slugs,out,S=300,us=(0,.5,1),cols=2,light=False):
    f=cv2.FONT_HERSHEY_SIMPLEX; cells=[]
    for x in slugs:
        e=BOOK[x]; u=LOOPU[:len(us)] if e.mode=='loop' else us; pr,se=MUSC.get(x,((),())); r=np.hstack(picture(e,u,S,light,prim=pr,sec=se)); cv2.putText(r,x,(8,16),f,.45,(102,194,255) if not light else (0,90,200),1,cv2.LINE_AA)
        i=e.solve(u[-1]).info; i0=e.solve(u[0]).info; t=' '.join(f"{k}{v:.2f}" for k,v in {**{k+'*':v for k,v in i.items() if k[:3] in('leg','arm') and v>1},**{k+'0*':v for k,v in i0.items() if k[:3] in('leg','arm') and v>1}}.items())
        if t: cv2.putText(r,t,(8,S-6),f,.4,(80,80,255),1,cv2.LINE_AA)
        cells.append(r)
    while len(cells)%cols: cells.append(np.zeros_like(cells[0]))
    cv2.imwrite(out,np.vstack([np.hstack(cells[i:i+cols]) for i in range(0,len(cells),cols)]))
MUSC={}; LOOPU=(0,.3,.65)
