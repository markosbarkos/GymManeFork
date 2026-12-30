"""grips that change while the movement goes on: a false grip on rings, a bar that rolls out to the fingertips, fists that stay fists"""
from here import HERE,TMP
from moves_text import *
import grasps as GS, hands as HD, handbook as HB
from scipy.interpolate import PchipInterpolator as _Pc
from moves_form import _clip
_HF=rig.fingers
def fitthumb(f,pad,ip,c,ax,r,**k):
    t,_=HD.thumb_to(_HF,f,np.asarray(pad,float),None if ip is None else np.asarray(ip,float),None if r is None else (np.asarray(c,float),ax,r),**k); return t
_KEEP=HERE+'/data/grips2.pkl'
def once(key,f):
    """worked out one time and kept"""
    import pickle,os
    d=pickle.load(open(_KEEP,'rb')) if os.path.exists(_KEEP) else {}
    if key not in d: d[key]=f(); tmp=_KEEP+str(os.getpid()); pickle.dump(d,open(tmp,'wb')); os.replace(tmp,_KEEP)
    return d[key]
# ================================================================ the false grip: the ring lies over the wrist, the hand hangs over it and stays there, only the forearm turns
def _false():
    y,z,b=3.8,3.6,32.; ax=GS.side(b); c=np.array([0,y,z]); f=[5,76,74,27, 0,75,84,30, -4,82,97,35, -7,86,92,35]; at=lambda x,ph,R:c+ax*x+R*np.array([0,-sin(rad(ph)),cos(rad(ph))]); C=HD.cm(_HF,_HF.points('L',np.r_[f,25,50,40,30,30])[2]); q=C[1]*.35+C[2]*.65; t=fitthumb(f,q+np.array([.2,.9,1.55]),q+np.array([-2.4,.3,1.3]),c,ax,1.65); return dict(at=(0.,y,z),tilt=(b,0.,0.),hp=tuple(float(v) for v in np.r_[f,t]))
FALSE=once('false2',_false)
def falsegrip(sl,K,WE):
    """like turnover, with the hand over the ring: WE = how far the wrist is bent at each moment"""
    K=np.array(K,float); P_=[_Pc(K[:,0],K[:,i]) for i in(1,2,3)]; E_=np.array([(0,.8,-.9,-.05),(.34,.62,-.95,-.35),(.50,.42,-.50,-1.),(.64,.30,-.10,-1.),(1,.42,.15,-1.)]); Q_=[_Pc(E_[:,0],E_[:,i]) for i in(1,2,3)]; W_=_Pc(*np.array(WE,float).T)
    def f(p,s):
        up_,fr,le=(float(x(s)) for x in P_); q=dict(p); q.pop('Rp',None); q['rp']=(le,0,0); q['sp']=(-3,0,0); q['hd']=(-le*.45,0,0); e=[float(x(s)) for x in Q_]; ph=rad(58-134*float(ease_(np.clip((s-.16)/.72,0,1))))
        for k in 'LR':
            c={x:v for x,v in p['arm'+k].items() if x not in('fd','Rh')}; c['e']=(sg(k)*e[0],e[1],e[2]); c['lat']=(sg(k)*cos(ph),0,sin(ph)); c['we']=float(W_(s)); q['arm'+k]=c
        return shoulderto(q,up_,fr)
    post(sl,f)
HB.H['ring-muscle-up']={k:free(hp=FALSE['hp'],at=FALSE['at'],tilt=FALSE['tilt'],own=1) for k in 'LR'}
falsegrip('ring-muscle-up',[(0,57.8,1,4),(.17,37,18,-10),(.34,8,20,-19),(.48,-9,18,-20),(.60,-20,11,-6),(.72,-28,-1,14),(.86,-45,-2,14),(1,-58.4,2,4)],[(0,70),(.17,66),(.34,54),(.48,34),(.60,14),(.72,-4),(.86,-14),(1,-16)])
# ================================================================ wrist curl: the bar rolls out to the fingertips and is gathered in again before the wrist bends
_WY=np.array([9.6,10.5,11.5,12.5,13.4,14.2]); _WZ=np.array([3.05,2.95,2.80,2.70,2.65,2.70])
def _roll():
    out=[]; ax=GS.side(3.)
    for y,z in zip(_WY,_WZ):
        c=np.array([0,y,z]); f=GS.close(_HF,c,1.45,ax,most=(88.,100.,58.),shut=False,sd=(3.,0.,-2.,-5.)); w=np.clip((y-9.6)/3.,0,1); C=HD.cm(_HF,_HF.points('L',np.r_[f,25,50,40,30,30])[2]); at=lambda x,ph,R:c+ax*x+R*np.array([0,-sin(rad(ph)),cos(rad(ph))])
        t=fitthumb(f,at(-3.6,20,1.45+1.15),at(-4.8,40,1.45+1.5),c,ax,1.45) if w<1 else None; op=np.array([38.,24.,2.,10.,12.]); out.append(np.r_[f,op if t is None else np.asarray(t)*(1-w)+op*w])
    return np.array(out)
_WH=once('roll3',_roll)
def wrcurl(p,s):
    """first the fingers take the bar in, then the wrist lifts it"""
    p=dict(p); RR,XX=rig.pose(settle({k:v for k,v in p.items() if k[:3]!='arm'})); K_=XX[IX['caL']]; H_=XX[IX['thL']]; d=nrm(K_-H_); W=K_+d*.055+np.array([0,.085,0])
    r=1-ease_(min(1.,s/.42)); lift=ease_(max(0.,(s-.16)/.84)); a=rad(-50+98*lift+4*(1-r)*(1-lift)); y=float(np.interp(r,np.linspace(0,1,6),_WY)); z=float(_Pc(_WY,_WZ)(y)); hp=np.array([float(_Pc(_WY,_WH[:,k])(y)) for k in range(21)]); fd=np.array([0,sin(a),cos(a)]); n=np.array([0,cos(a),-sin(a)]); g=W+fd*y/100+n*z/100
    for k in 'LR': b={x:v for x,v in p['arm'+k].items() if x not in('Rh','w')}; b.update(g=(sg(k)*W[0],g[1],g[2]),fd=tuple(fd),lat=(-sg(k)*1. if 0 else p['arm'+k]['lat']),hb=((0.,y,z),(3.,0.,0.)),hp=hp,we=0); p['arm'+k]=b
    p['bar']=(0,g[1],g[2]); return p
HB.H['wrist-curl']={k:free(own=1) for k in 'LR'}
post('wrist-curl',wrcurl)
# ================================================================ fists: closed to the end, the thumb over the first two fingers, the wrist straight behind them
def _fist():
    f=[2,82,102,60, 0,85,104,60, -3,85,103,60, -6,82,100,58]; C={k:HD.cm(_HF,_HF.points('L',np.r_[f,25,50,40,30,30])[k]) for k in(2,3)}; m2=(C[2][1]+C[2][2])/2; m3=(C[3][1]+C[3][2])/2; t=fitthumb(f,m3*.5+m2*.5+np.array([0,-.1,1.62]),None,None,None,None,start=(30,55,35,35,35),keep=.002); return tuple(float(v) for v in np.r_[f,t])
FIST=once('fist3',_fist)
def straightfist(slugs,who='LR',hp=FIST,beat=None):
    """the knuckles stand in line with the forearm all the time; only the wrist changes, elbow and forearm stay"""
    def f(p,s):
        q=dict(p); _,RR,XX=look(p)
        for sd in who:
            h=IX['hd'+sd]; W,E,S=XX[h],XX[IX['fa'+sd]],XX[IX['ua'+sd]]; w=nrm(W-E); Rh=RR[h]; Rh=minrot(nrm(Rh@_HF.h[sd]['f']),w)@Rh; a={k:v for k,v in p.get('arm'+sd,{}).items() if k in('cl','auto')}; q['arm'+sd]=dict(a,w=tuple(W),Rh=Rh,e=tuple(-(RR[IX['ua'+sd]]@rig.arm[sd]['Fu'][:,1])),hp=np.array(hp),curl=.95,thumb=.8)
        return q
    post(slugs,f)
    for sl in slugs.split(): HB.H.setdefault(sl,{}).update({sd:free(hp=hp,own='fist') for sd in who})
straightfist('shadow-boxing')
# one fist, the other hand around it
_B9=GS.get('bar',9.,1.5,8.,'lock')
for _s in 'banded-lateral-walk bodyweight-cossack-squat russian-twist squat-side-leg-lift bodyweight-bulgarian-split-squat curtsy-lunge lateral-lunge self-resisted-curl sumo-squat'.split(): HB.H.setdefault(_s,{})['L']=free(hp=FIST,at=_B9['at'],tilt=_B9['tilt'],own='held')
# ================================================================ wrists and ankles never go past what a joint gives: the hand stays where it holds, the arm behind it gives way
def _wr(RR,XX,sd):
    h=_HF.h[sd]; Rd=RR[IX['hd'+sd]]; w=nrm(XX[IX['hd'+sd]]-XX[IX['fa'+sd]]); return deg(np.arctan2(w@(Rd@h['m']),w@(Rd@h['f']))),-deg(np.arcsin(np.clip(w@(Rd@h['lat']),-1,1)))
def clampwrist(slugs,who='LR',bend=(-80,108,4.),side=(-26,38,3.)):
    def f(p,s):
        q=dict(p)
        for _ in range(3):
            _,RR,XX=look(q); go=False
            for sd in who:
                a=q.get('arm'+sd,{}); h=IX['hd'+sd]; b0,s0=_wr(RR,XX,sd); tb,ts=_clip(b0,bend)-b0,_clip(s0,side)-s0
                if abs(tb)<.03 and abs(ts)<.03: continue
                go=True; Rh=RR[h]; Z=XX.copy(); g=_HF.h[sd]
                for t,ax,i in((tb,g['lat'],0),(ts,g['m'],1)):
                    x=Rh@ax; R2=RR.copy(); R2[h]=rot(x,rad(1.))@Rh; d=_wr(R2,XX,sd)[i]; R2[h]=Rh; d-=_wr(R2,XX,sd)[i]; Rh=rot(x,rad(t if d>0 else -t))@Rh
                    RR=RR.copy(); RR[h]=Rh
                W=XX[h]; R0=look(q)[1][h]; pit=RR[IX['ua'+sd]]@rig.arm[sd]['Fu'][:,1]; o=rig.gpt(sd,a)-rig.J[h]; G_=W+R0@o; k={x:v for x,v in a.items() if x in('curl','thumb','spread','cl','auto','hb','hp','loose')}; q['arm'+sd]=dict(k,w=tuple(G_-Rh@o),Rh=Rh,e=tuple(-pit))
            if not go: break
        return q
    post(slugs,f)
def clampankle(slugs,who='LR',rng=(-23,34,5.)):
    """the sole turns with the leg instead of the ankle; the shoe keeps its height over the floor"""
    def ain(RR,XX,sd):
        g=rig.leg[sd]; t0=g['toe']; s0=g['Fs'][:,0]; Rf=RR[IX['ft'+sd]]; sh=nrm(XX[IX['ft'+sd]]-XX[IX['ca'+sd]]); lt=np.array([t0[2],0,-t0[0]]); return deg(np.arcsin(np.clip(sh@(Rf@lt),-1,1))-np.arcsin(np.clip(s0@lt,-1,1)))*sg(sd)
    def f(p,s):
        q=dict(p)
        for sd in who:
            _,RR,XX=look(q); v=ain(RR,XX,sd); t=_clip(v,rng)-v
            if abs(t)<.05: continue
            i=IX['ft'+sd]; x=RR[i]@rig.leg[sd]['toe']; R2=RR.copy(); R2[i]=rot(x,rad(1.))@RR[i]; d=ain(R2,XX,sd)-v; Q=rot(x,rad(t if d>0 else -t)); A=XX[i]; H=XX[IX['th'+sd]]; kn=XX[IX['ca'+sd]]-(H+A)/2; low=lowshoe(RR,XX,sd); T_=(tuple(A),Q@RR[i],Q@RR[IX['to'+sd]]); q['leg'+sd]=dict(f=T_,k=tuple(nrm(kn)))
            _,RR,XX=look(q); q['leg'+sd]=dict(q['leg'+sd],f=((A[0],A[1]+low-lowshoe(RR,XX,sd),A[2]),T_[1],T_[2]))
        return q
    post(slugs,f)
clampwrist('archer-pull-up banded-woodchop cable-woodchop kettlebell-clean-and-press weighted-sissy-squat plank-arm-reach barbell-one-arm-snatch kettlebell-turkish-get-up'); clampankle('kettlebell-turkish-get-up','R')
HB.LOOSE.update({('landmine-romanian-deadlift','L'):(-27.,37.),('landmine-romanian-deadlift','R'):(-27.,35.),('ring-row','L'):(-27.,38.),('ring-row','R'):(-27.,38.),('v-bar-pushdown','L'):(-27.,39.),('v-bar-pushdown','R'):(-27.,39.)})
wider('wide-grip-barbell-curl',-.022)
for _s,_k in (('side-plank-rotation',.89),('worlds-greatest-stretch',.93),('open-book-stretch',.97)): post(_s,(lambda k:lambda p,s:{**p,'sp':(p['sp'][0],p['sp'][1],p['sp'][2]*k)})(_k))
post('cross-body-shoulder-stretch',lambda p,s:{**p,'armR':dict(p['armR'],sw=p['armR'].get('sw',0)-8.)})
# ================================================================ hand gripper: held up beside the body where both handles can be seen; the fingers draw the outer one in
def hgrip3(s):
    q=noarm(stand(.13,10)); X=rig.pose(settle(q))[1]; S_=X[IX['shL']]; return up(q,armL=dict(g=(S_[0]+.17,S_[1]-.13,S_[2]+.33),lat=(.12,-1,.22),fd=(.32,.22,1),e=(.45,-1,-.45),curl=.4),armR=dict(fk=(8,0,0),el=10,curl=.25),gs=s)
BOOK['handgrip'].f=hgrip3; cam('handgrip',26,6)
