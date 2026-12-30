"""the last layer: fists that run with the handle they hold, loads that hang the way loads hang, hands that close on frames, rails, plates and other hands"""
from moves_body import *
import gear as G, os as _os, pickle as _pk
from gear import Rx,Ry,Rz
_done=lambda g:g.done() if isinstance(g.V,list) else g
def gset(slugs,i,h=None,g=None):
    """changes how gear number i is held, or what it is"""
    for sl in slugs.split(): e=BOOK[sl]; a,b=e.gear[i]; e.gear[i]=(a if h is None else h,b if g is None else _done(g))
def gadd(slugs,h,g):
    for sl in slugs.split(): BOOK[sl].gear.append((h if callable(h) else fixed(h) if isinstance(h,tuple) else {'L':inhand('L'),'R':inhand('R'),'bar':onbar,'fix':fixed()}[h],_done(g)))
mid_=lambda c:(c.grip('L')+c.grip('R'))/2
# ================================================================ kettlebells: the handle runs through the fist, the bell hangs or lies square to it
def bellon(sd,way):
    def f(c): la=nrm(c.ax(sd,'lat')); d=orth(way(c,sd),la); return np.stack([la,-d,np.cross(la,-d)],1),c.grip(sd)
    return f
_press=lambda c,sd:nrm(c.bone('fa'+sd)-c.grip(sd))*.72-c.ax(sd,'m')*.72
def _pull(c,sd): g=c.grip(sd); t=ease_(min(1,max(0,(g[1]-.95)/.35))); return nrm(g-c.bone('sh'+sd))*(1-t)+np.array([0,-.62,.78])*t
for _s,_i,_k in(('kettlebell-two-arm-military-press',0,'L'),('kettlebell-two-arm-military-press',1,'R'),('kettlebell-seated-military-press',0,'L'),('kettlebell-seated-military-press',1,'R'),('kettlebell-one-arm-military-press',0,'L'),('kettlebell-arnold-press',0,'L'),('kettlebell-arnold-press',1,'R'),('kettlebell-push-press',0,'L'),('kettlebell-turkish-get-up',0,'L'),('kettlebell-windmill',0,'R')): gset(_s,_i,bellon(_k,_press))
gset('kettlebell-high-pull',0,bellon('L',_pull))
def KB2H(R=.105):
    """a bell with a handle wide enough for both hands"""
    from scipy.interpolate import PchipInterpolator as Pc
    b=G.ball((0,-.180,0),R,G.IRON,20,13); P=np.array([(-.066,-.096,0),(-.094,-.050,0),(-.088,-.014,0),(-.062,0,0),(.062,0,0),(.088,-.014,0),(.094,-.050,0),(.066,-.096,0)]); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; t=np.linspace(0,d[-1],26)
    return many(b,tube(np.stack([Pc(d,P[:,k])(t) for k in range(3)],1),.0160,G.IRON+8,8))
def twoon(slugs,x=.0435,**k):
    """both hands side by side on one bell"""
    def f(p,s):
        q=dict(p); m=(np.asarray(p['armL']['g'],float)+np.asarray(p['armR']['g'],float))/2
        for sd in 'LR': a=dict(p['arm'+sd]); a.pop('Rh',None); a.pop('fd',None); a['g']=np.array([sg(sd)*x,m[1],m[2]]); a['lat']=(sg(sd)*1.,0,0); q['arm'+sd]=a
        return q
    post(slugs,f); put(slugs,bar(9.9,1.6,3.,we=0,**k))
for _s in 'kettlebell-romanian-deadlift kettlebell-sumo-deadlift kettlebell-swing kettlebell-overhead-triceps-extension'.split(): gset(_s,0,None,KB2H())
twoon('kettlebell-romanian-deadlift kettlebell-sumo-deadlift kettlebell-swing'); twoon('kettlebell-overhead-triceps-extension'); put('kettlebell-overhead-triceps-extension',bar(8.8,1.6,4.))
reach('kettlebell-romanian-deadlift kettlebell-sumo-deadlift',4,mode='flat'); reach('kettlebell-swing',10); reach('kettlebell-overhead-triceps-extension',9,p=2.)
# ================================================================ bent bars: the hands lie where the bar slopes, and the fists run with it
def bent(P,x):
    """middle and direction of the piece of a bar that a fist at x covers"""
    P=np.asarray(P,float); X_=np.linspace(P[0,0],P[-1,0],400); Q=np.stack([np.interp(X_,P[:,0],P[:,k]) for k in range(3)],1); q=Q[np.abs(X_-x)<.038]; return q.mean(0),nrm(q[-1]-q[0])
EZC=[(0,-.012,0),(.05,-.012,0),(.115,.012,0),(.20,-.035,0),(.29,0,0),(.365,0,0)]
def ez(slugs,curl):
    """the bends of an EZ bar lie across the forearms, outer side a little toward the palms"""
    c,t=bent(EZC,.245 if curl else .157); o=-1. if curl else 1.
    def f(p,s):
        q=dict(p); q['barr']=(0,0,0); y0=np.asarray(p['armL']['g'],float); z=(y0+np.asarray(p['armR']['g'],float)*[-1,1,1])/2
        for it in range(3):
            _,RR,XX=look(q); w=sum(nrm(XX[IX['hd'+k]]-XX[IX['fa'+k]]) for k in 'LR')*[0,1,1]; m=nrm(np.cross((o,0,0),nrm(w))); y=m if curl else -m; q['barr']=(deg(np.arctan2(y[2],y[1])),0,0); R=Rx(q['barr'][0]); q['bar']=tuple(z*[0,1,1]-R@(c*[0,1,1]))
            for k in 'LR': mm=np.array([sg(k),1,1]); a=dict(q['arm'+k]); a.pop('Rh',None); a['g']=np.asarray(q['bar'],float)+R@(c*mm); a['lat']=R@(t*mm)*o; q['arm'+k]=a
        return q
    post(slugs,f)
ez('preacher-curl spider-curl',True); ez('reverse-curl skull-crusher barbell-behind-head-triceps-extension barbell-bent-arm-pullover barbell-incline-triceps-extension decline-close-grip-skull-press barbell-seated-overhead-triceps-extension',False)
gset('upright-row',0,None,G.straightbar())
def slope(slugs,P,x):
    """a bar with bent ends that stays level: the hands lie at x"""
    c,t=bent(P,x)
    def f(p,s):
        q=dict(p); g=np.asarray(p['armL']['g'],float); b=np.asarray(p['bar'],float); q['bar']=(float(b[0]),float(g[1]-c[1]),float(b[2]))
        for k in 'LR': mm=np.array([sg(k),1,1]); a=dict(q['arm'+k]); o=1 if np.asarray(a['lat'],float)[0]*sg(k)>0 else -1; a.pop('Rh',None); a['g']=np.asarray(q['bar'],float)+c*mm; a['lat']=t*mm*o; q['arm'+k]=a
        return q
    post(slugs,f)
LATC=[(0,0,0),(.44,0,0),(.56,-.09,0)]
slope('lat-pulldown',LATC,.385); slope('wide-grip-lat-pulldown',LATC,.505); reach('lat-pulldown wide-grip-lat-pulldown',7)
VC=[(.004,.086,0),(.134,0,0)]
gset('v-bar-pushdown',[len(g.V) for _,g in BOOK['v-bar-pushdown'].gear].index(148),None,many(*[rod((s*.004,.086,0),(s*.134,0,0),.0165,G.STEEL,8,.03) for s in(-1,1)],rod((0,.080,0),(0,.118,0),.008,G.STEEL,7,.03)))
slope('v-bar-pushdown',VC,.080); reach('v-bar-pushdown',9,p=2.)
# ================================================================ cables, bands, ropes and towels: a cable pulls on two straps that hold a handle, a band or a rope runs through the fist and comes out on one side
FISTW=.043
def along(P,sd,c,s,tail=.056):
    """the piece of a band through a fist: s=1 it comes in at the little finger, -1 at the index finger"""
    la=nrm(c.ax(sd,'lat')); g=c.grip(sd); return [g+la*s*FISTW,g,g-la*s*tail]
def strand(slugs,s,tail=.056):
    """bands, ropes and towels that end in a hand or run through it"""
    for sl in slugs.split():
        e=BOOK[sl]; s_=s if isinstance(s,dict) else {'L':s,'R':s}
        def wrap(fn):
            def f(c):
                P=[np.asarray(p,float) for p in fn(c)]; o=[]
                hit={}
                for sd in 'LR':
                    d=[np.linalg.norm(p-c.grip(sd)) for p in P]; i=int(np.argmin(d))
                    if d[i]<.012: hit[i]=sd
                for i,p in enumerate(P):
                    if i not in hit: o.append(p); continue
                    a=along(P,hit[i],c,s_[hit[i]],tail)
                    if i==0 and len(P)>1: o+=a[::-1]
                    elif i==len(P)-1: o+=a
                    else: o+=a[:2]+[c.grip(hit[i])-nrm(c.ax(hit[i],'lat'))*s_[hit[i]]*FISTW]
                return o
            return f
        e.links=[(r,t_,wrap(fn)) for r,t_,fn in e.links]
def stirrup(slugs,h=.105,who=None):
    """the cable ends in a ring, two straps go from there to both ends of the handle"""
    for sl in slugs.split():
        e=BOOK[sl]; c=e.solve(0.); new=[]; add=[]
        for r,t_,fn in e.links:
            P=np.asarray(fn(c),float); sd=next((k for k in 'LR' if np.linalg.norm(P[-1]-c.grip(k))<.012),None)
            if sd is None: new.append((r,t_,fn)); continue
            apex=lambda c,fn=fn,sd=sd:(lambda P,g:g+nrm(np.asarray(P[-2],float)-g)*h)(fn(c),c.grip(sd))
            new.append((r,t_,lambda c,fn=fn,ap=apex:[*[np.asarray(p,float) for p in fn(c)][:-1],ap(c)])); add.append((.0038,t_,lambda c,sd=sd,ap=apex:[c.grip(sd)+nrm(c.ax(sd,'lat'))*.060,ap(c),c.grip(sd)-nrm(c.ax(sd,'lat'))*.060]))
        e.links=new+add
def squareto(slugs,way):
    """the handle of a cable lies square to the pull"""
    def f(p,s):
        q=dict(p)
        for sd in 'LR':
            a=q['arm'+sd]
            if 'g' in a and 'lat' in a and a.get('curl',0)>.79: q['arm'+sd]=dict(a,lat=orth(np.asarray(a['lat'],float),nrm(np.asarray(way(sd),float)-np.asarray(a['g'],float))))
        return q
    post(slugs,f)
def facing(slugs,m0,m1=None,who='LR',ez=None):
    """the palms look this way (left-hand numbers): the fist lies square to that and to the forearm"""
    def f(p,s):
        t=s if ez is None else ez(s); m=nrm(m0 if m1 is None else mix(m0,m1,t)); q=dict(p)
        for it in range(2):
            _,RR,XX=look(q)
            for sd in who: w=nrm(XX[IX['hd'+sd]]-XX[IX['fa'+sd]]); mm=m*np.array([sg(sd),1,1]); a=dict(q['arm'+sd]); a.pop('fd',None); a.pop('Rh',None); a['lat']=nrm(np.cross(w,mm))*sg(sd); q['arm'+sd]=a
        return q
    post(slugs,f)
def _ends(sl,sd):
    """where the cable that ends in this hand comes from"""
    e=BOOK[sl]; c=e.solve(0.)
    for r,t_,fn in e.links:
        P=np.asarray(fn(c),float)
        if np.linalg.norm(P[-1]-c.grip(sd))<.012: return P[-2]
for _s in 'cable-fly cable-bent-over-rear-delt-raise swim-bench flat-bench-cable-fly incline-cable-fly cable-lateral-raise cable-rear-delt-fly'.split():
    _w={k:_ends(_s,k) for k in 'LR'}; squareto(_s,(lambda w:lambda sd:w[sd] if w[sd] is not None else (0,0,9))(_w))
stirrup('bayesian-cable-curl cable-bent-over-rear-delt-raise cable-fly cable-internal-rotation cable-kneeling-concentration-extension cable-lateral-raise cable-rear-delt-fly flat-bench-cable-fly incline-cable-fly single-arm-cable-curl single-arm-cable-pushdown skierg')
facing('band-pull-apart band-pass-through',(0,-1,0)); facing('banded-overhead-pull-apart',(0,0,1))
strand('band-biceps-curl band-calf-raise band-chest-fly band-reverse-fly banded-dead-bug banded-face-pull face-pull rope-hammer-curl',1); strand('band-pass-through band-pull-apart banded-overhead-pull-apart banded-lat-pulldown banded-row cable-crunch overhead-tricep-extension rope-tricep-pushdown towel-row towel-hamstring-curl band-upright-row',-1)
# ---------------- a jump rope has handles; the rope leaves them at the thumb side
def ropehandles(sl):
    e=BOOK[sl]; r,t_,fn=e.links[0]
    e.links=[(r,t_,lambda c:(lambda P:[c.grip('L')-nrm(c.ax('L','lat'))*.088,*P[1:-1],c.grip('R')-nrm(c.ax('R','lat'))*.088])([np.asarray(p,float) for p in fn(c)]))]
    for sd,sx in(('L',1),('R',-1)): gadd(sl,sd,rod((-sx*.088,0,0),(sx*.052,0,0),.0110,96,8,.03))
ropehandles('jump-rope')
# ================================================================ one handle for both hands: the left hand closes around it, the right hand closes around the left
CLR=touch(at=pt(8.6)[0],tilt=PALM[1],side=(1.,0.,0.,-1.),start=(4,10,6),most=(80.,92.,62.),thumb=(36,34,8,12,16),on='body',still=False)
def clasp(slugs,way,h=.105,up_=None):
    """way: where the pull comes from; the handle stands square to the arms"""
    def f(p,s):
        q=dict(p); q0={k:v for k,v in p.items() if k[:3]!='arm'}; RR,XX=rig.pose(settle(q0)); S_=(XX[IX['shL']]+XX[IX['shR']])/2; c=(np.asarray(p['armL']['g'],float)+np.asarray(p['armR']['g'],float))/2; d=nrm(c-S_); la=orth(np.array([0,-1.,0]) if up_ is None else RR[IX['sp5']]@np.array(up_,float),d); m=nrm(np.cross(la,d)); g=c-m*.018
        q['armL']=dict(g=g,lat=la,fd=d,e=p['armL']['e'],curl=.95); q['armR']=dict(g=g+m*.036,lat=la,fd=d,e=p['armR']['e'],curl=.3,hb=(pt(8.6)[0],PALM[1])); dn=np.array([0,-1.,0]) if up_ is None else RR[IX['sp5']]@np.array(up_,float)
        for _ in range(3):
            _,R2,X2=look(q); wL,wR=(nrm(X2[IX['hd'+k]]-X2[IX['fa'+k]]) for k in 'LR'); fw=nrm(wL+wR); la=orth(dn,fw); m=nrm(np.cross(la,fw)); g=c-m*.018; q['armL']=dict(q['armL'],g=g,lat=la,fd=nrm(orth(wL,la)+fw)); q['armR']=dict(q['armR'],g=g+m*.036,lat=la,fd=nrm(orth(wR,la)*1.4+fw))
        return q
    post(slugs,f); put(slugs,L=bar(8.8,1.5,5.),R=CLR)
    for sl in slugs.split():
        e=BOOK[sl]; band='banded' in sl; n=[i for i,(_,g) in enumerate(e.gear) if len(g.V)==66]
        if not band: gset(sl,n[0],inhand('L'),G.grip1())
        w=np.asarray(way,float); ap=lambda c:c.grip('L')+nrm(w-c.grip('L'))*h; r,t_,_=e.links[0]
        e.links=[(r,t_,lambda c:[w,c.grip('L')+nrm(c.ax('L','lat'))*FISTW*(1 if (w-c.grip('L'))@c.ax('L','lat')>0 else -1) if 0 else w*0+c.grip('L')-nrm(c.ax('L','lat'))*FISTW,c.grip('L'),c.grip('L')+nrm(c.ax('L','lat'))*.056])] if band else [(r,t_,lambda c:[w,ap(c)]),(.0038,t_,lambda c:[c.grip('L')+nrm(c.ax('L','lat'))*.060,ap(c),c.grip('L')-nrm(c.ax('L','lat'))*.060])]
for _s in 'pallof-press cable-pallof-hold half-kneeling-pallof-press banded-pallof-press cable-woodchop banded-woodchop'.split(): clasp(_s,BOOK[_s].links[0][2](BOOK[_s].solve(0.))[0])
reach('pallof-press cable-pallof-hold banded-pallof-press half-kneeling-pallof-press',8,how='pair'); reach('cable-woodchop banded-woodchop',9,how='pair',mode='cap')
# ---------------- a rope held between the legs: it splits in front of the hands, each fist holds one end
def ropepair(sl,s,h=.13):
    e=BOOK[sl]; r,t_,fn=e.links[0]; J=lambda c:(lambda a,m:m+nrm(a-m)*h)(np.asarray(fn(c)[0],float),mid_(c)); e.links=[(r,t_,lambda c:[np.asarray(fn(c)[0],float),J(c)])]+[(.0080,t_,(lambda sd:lambda c:[J(c),*along(None,sd,c,s)])(sd)) for sd in 'LR']; put(sl,bar(9.2,.8,8.,we=0))
ropepair('cable-pull-through',1)
# ================================================================ handles on the machines, made for the hands that hold them
def seathold(slugs,y=.530,z=.025,x=.252,e=(.42,.0,-1)):
    for sl in slugs.split(): gadd(sl,(0,0,0),many(*[rod((s*x,y,z-.085),(s*x,y,z+.085),.0155,G.STEEL,8,.03) for s in(-1,1)],*[rod((s*.20,y-.045,z-.05),(s*x,y,z-.05),.013,G.STEEL,7,.04) for s in(-1,1)]))
    post(slugs,both(lambda p,s,sd,sx:dict(g=(sx*x,y,z),lat=(0,0,-1.),e=(sx*e[0],e[1],e[2]),curl=.95))); put(slugs,bar(8.9,1.55,9.))
seathold('leg-extension seated-leg-curl'); seathold('hip-abduction-machine hip-adduction-machine',y=.520,z=-.125,x=.270)
def slant(p0,t,l,r=.0155,c=G.STEEL): t=nrm(t); return rod(tuple(np.asarray(p0,float)-t*l/2),tuple(np.asarray(p0,float)+t*l/2),r,c,8,.03)
for _s in('leg-press','leg-press-calf-raise'):
    gadd(_s,(0,0,0),many(*[slant((s*.290,.405,-.005),(0,.80,.60),.150) for s in(-1,1)])); post(_s,both(lambda p,s,sd,sx:dict(g=(sx*.290,.405,-.005),lat=(0,-.80,-.60),e=(sx*.5,-.2,-1),curl=.95)))
# standing calf raise: the hands hold the two grips in front of the shoulder pads
_T=nrm((.07,-.195,.27)); gset('standing-calf-raise',[len(g.V) for _,g in BOOK['standing-calf-raise'].gear].index(418),None,many(*[box((s*.21-.07,-.02,-.12),(s*.21+.07,.055,.14),G.PAD,.07) for s in(-1,1)],rod((-.36,.03,-.16),(.36,.03,-.16),.022,G.FRAME,8,.07),*[rod((s*.215,-.005,.12),(s*.288,-.208,.401),.0150,G.STEEL,8,.05) for s in(-1,1)]))
def calfhands(p,s,sd,sx): RR,XX=rig.pose(settle(bare(p))); R,X=RR[IX['sp5']],XX[IX['sp5']]; return dict(g=tuple(X+np.array([0,.215,-.02])+np.array([sx*.2690,-.152,.3235])),lat=tuple(_T*[sx,1,1]),e=(sx*.55,-1,-.10),curl=.95)
post('standing-calf-raise',both(calfhands)); put('standing-calf-raise',bar(8.9,1.5,9.))
# lateral raise machine: the forearms lift the pads, the fists hold a grip at the end of each lever
def mlatarm(p,s,sd,sx): a=dict(p['arm'+sd]); ab=rad(a['fk'][0]); a['lat']=(sx*sin(ab),-cos(ab),0); return a
post('machine-lateral-raise',both(mlatarm)); put('machine-lateral-raise',bar(8.8,1.5,6.))
for _k,_x in(('L',1),('R',-1)):
    gadd('machine-lateral-raise',_k,rod((-.060,0,0),(.060,0,0),.0150,G.STEEL,8,.03))
    BOOK['machine-lateral-raise'].links.append((.0125,G.FRAME,(lambda sd,sx:lambda c:(lambda la,g,f:[g+la*.058,g+la*.058-f*.0+c.ax(sd,'m')*-.062*0+la*.018,(c.bone('fa'+sd)*.45+c.bone('hd'+sd)*.55)+la*.076,(c.bone('fa'+sd)*.80+c.bone('hd'+sd)*.20)+la*.070])(nrm(c.ax(sd,'lat')),c.grip(sd),c.ax(sd,'f')))(_k,_x)))
# ================================================================ poles, posts and rails: the fists run with them
def rodat(sl,sd,u=0.,win=.10):
    """middle line and thickness of the rod nearest to a hand"""
    c=BOOK[sl].solve(u); g,la=c.grip(sd),nrm(c.ax(sd,'lat')); best=None
    for h,m in BOOK[sl].gear:
        R,t=h(c); P=m.V@np.asarray(R).T+np.asarray(t,float); A=P[m.T]; n=np.cross(A[:,1]-A[:,0],A[:,2]-A[:,0]); L=np.linalg.norm(n,axis=1); A,n=A[L>1e-10],n[L>1e-10]/L[L>1e-10][:,None]; w=np.random.RandomState(1).dirichlet((1,1,1),220); S=np.einsum('kj,njd->nkd',w,A).reshape(-1,3); N1=np.repeat(n,220,0); d=np.linalg.norm(S-g,axis=1); k=(d<win)&(np.abs(N1@la)<.9)
        if k.sum()<30: continue
        S,N1=S[k],N1[k]; v,U=np.linalg.eigh((N1[:,:,None]*N1[:,None,:]).mean(0)); ax=U[:,0]*np.sign(U[:,0]@la+1e-9); B=np.stack([U[:,1],U[:,2]],1); q=(S-g)@B; nn=N1@B; s_=np.linalg.lstsq(np.c_[nn,np.ones(len(nn))],(q*nn).sum(1),rcond=None)[0]; o=B@s_[:2]
        if v[0]<.05 and 0<s_[2]<.05 and (best is None or np.linalg.norm(o)<np.linalg.norm(best[0])): best=(o,ax,float(s_[2]))
    return best
def onrod(slugs,who='LR',along=False,gear=None):
    """moves the hands (or the gear) by a constant step so that the rod really runs through the fist"""
    for sl in slugs.split():
        r={k:rodat(sl,k) for k in who}; assert all(v is not None for v in r.values()),sl
        if gear is not None: o=np.mean([v[0] for v in r.values()],0)*[0,1,1]; h=BOOK[sl].gear[gear][0]; gset(sl,gear,lambda c,h=h,o=o:(h(c)[0],np.asarray(h(c)[1],float)-o)); continue
        def f(p,s,r=r):
            q=dict(p)
            for k,v in r.items(): a=dict(q['arm'+k]); a['g']=np.asarray(a['g'],float)+v[0]; a.update({} if not along else {'lat':tuple(v[1])}); q['arm'+k]=a
            return q
        post(sl,f)
onrod('banded-kickback cable-kickback'); put('banded-kickback',bar(8.9,2.3,8.)); put('cable-kickback',bar(8.9,1.8,8.))
_g0=np.asarray(settle(BOOK['incline-row'].f(0.))['armL']['g'],float); post('incline-row',lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],g=_g0*[sg(k),1,1]) for k in 'LR'}}); onrod('incline-row',gear=0)
# reverse hyper: the arms hang down in front of the pad and hold the grips at its front legs
_RHB=many(at(G.padbox(.40,.86),(0,.86,.24)),*[rod((sx*.17,.04,z),(sx*.17,.80,z*.8+.05),.026,G.FRAME,8,.1) for sx in(-1,1) for z in(-.10,.60)],*[box((sx*.17-.03,0,-.22),(sx*.17+.03,.045,.72),G.FRAME,.12) for sx in(-1,1)],*[tube([(sx*.17,.70,.545),(sx*.17,.715,.63),(sx*.18,.72,.690),(sx*.21,.72,.715),(sx*.345,.72,.715)],.0155,G.STEEL,8) for sx in(-1,1)]); gset('reverse-hyperextension',0,None,_RHB)
post('reverse-hyperextension',both(lambda p,s,sd,sx:dict(g=(sx*.280,.72,.715),lat=(sx*1.,0,0),e=(sx*1.,-.35,.10),curl=.95))); put('reverse-hyperextension',bar(9.1,1.55,8.))
def spread(slugs,x):
    """the hands stand this far from the middle"""
    post(slugs,lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],g=np.asarray(p['arm'+k]['g'],float)*[0,1,1]+[sg(k)*x,0,0]) for k in 'LR'}})
spread('t-bar-row',.050); spread('trap-bar-deadlift',.340); gset('trap-bar-deadlift',0,lambda c:(np.eye(3),mid_(c)*[0,1,1])); reach('trap-bar-deadlift',4,mode='flat'); gset('t-bar-row',1,lambda c:(np.eye(3),mid_(c)+np.array([0,-.035,0])))
# stair climber: the hands ride on the rails
from moves_true import _HR
def rail(z): t=np.linspace(0,1,400); Q=_HR(t); i=int(np.argmin(np.abs(Q[:,1]-z)+(Q[:,0]<1.2)*9)); d=Q[min(399,i+6)]-Q[max(0,i-6)]; return Q[i],nrm([0,d[0],d[1]])
(_ry,_rz),_rt=rail(.30); post('stair-climber',lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],g=(sg(k)*.36,_ry,_rz),lat=tuple(-_rt)) for k in 'LR'}}); put('stair-climber',bar(8.6,1.8,8.))
put('battle-ropes',bar(9.2,2.5,8.))
def stackpivot(sl,P0): P0=np.array(P0,float); gset(sl,0,lambda c:(minrot((0,0,1),nrm(mid_(c)-P0)),P0))
# at the top of the landmine deadlift the lifter stands close enough to reach the end of the bar with both arms
_LZ=-.150; post('landmine-romanian-deadlift',lambda p,s:{**p,**{'arm'+k:dict(p['arm'+k],g=np.asarray(p['arm'+k]['g'],float)+[0,0,_LZ]) for k in 'LR'}})
def onball(sl,P0,want):
    """both hands stay at one place of a bar that turns on its pivot, and come as near to the shoulders as straight arms need"""
    P0=np.array(P0,float); q=settle(BOOK[sl].f(0.)); r0=[np.linalg.norm(np.asarray(q['arm'+k]['g'],float)-P0) for k in 'LR']; T_=rch(want)
    def f(p,s):
        q0={k:v for k,v in p.items() if k[:3]!='arm'}; X=rig.pose(settle(q0))[1]; S_=(X[IX['shL']]+X[IX['shR']])/2; m=(np.asarray(p['armL']['g'],float)+np.asarray(p['armR']['g'],float))/2; d0=nrm(m-P0); d1=nrm(S_-P0)
        def put_(t): d=nrm(d0*(1-t)+d1*t); return {**p,**{'arm'+k:dict(p['arm'+k],g=P0+d*r,lat=tuple(d*(1 if np.asarray(p['arm'+k]['lat'],float)@d>0 else -1))) for k,r in zip('LR',r0)}}
        far=lambda t:max(look(put_(t))[0][k] for k in('armL','armR'))
        if far(0.)<=T_: return put_(0.)
        a,b=0.,1.05
        for _ in range(14): c=(a+b)/2; a,b=(c,b) if far(c)>T_ else (a,c)
        return put_(b)
    post(sl,f)
onball('landmine-rotation',(0,.03,2.02),6); onball('landmine-romanian-deadlift',(0,.03,2.02+_LZ),4)
for _s,_z in(('landmine-squat',0),('landmine-rotation',0),('landmine-romanian-deadlift',_LZ)): stackpivot(_s,(0,.03,2.02+_z))
from moves_over import LP0 as _LP0
post('landmine-press',lambda p,s:{**p,'armL':dict(p['armL'],lat=tuple(nrm(_LP0-np.asarray(p['armL']['g'],float))))})
