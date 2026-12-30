"""fitarms.py : finds how arms and hands lie on the own body (crossed arms, a hand on a hip ...): nothing inside anything, the palm on the skin, joints at ease. The answer is in the frame of the chest, so it holds for every moment"""
import sys,os; os.environ.setdefault('NOCLEAR','1'); os.environ.setdefault('NOSWING','1'); from here import HERE,TMP
import collide as CO, arms as AR, hands as HD
from collide import *; from inside import sink,gap
with contextlib.redirect_stdout(io.StringIO()): import moves_end as ME
from stage import BOOK,settle,rig as rg
_AV={sd:np.where(CO.WT['hand'+sd]+CO.WT['fore'+sd]+CO.WT['upper'+sd]>.3)[0] for sd in 'LR'}; _PV={sd:np.where((CO.WT['hand'+sd]+CO.WT['fore'+sd])>.6)[0] for sd in 'LR'}
NOARMS=CO.faces(sum(CO.W_('hand'+s,'fore'+s,'upper'+s) for s in 'LR')); ONLY={sd:np.ascontiguousarray(T[((CO.WT['hand'+sd]+CO.WT['fore'+sd]+CO.WT['upper'+sd])>.35)[T].all(1)],np.int32) for sd in 'LR'}; NOUP={sd:CO.faces(CO.W_('hand'+sd,'fore'+sd,'upper'+sd)) for sd in 'LR'}
_N0=vnormals(V,T)
def palmpatch(sd):
    """skin of the palm (not the fingers): points that look out of it"""
    h=rg.fingers.h[sd]; H=IX['hd'+sd]; k=np.where((WW[:,H]>.55)&(_N0@h['m']>.55))[0]; q=(V[k]-rg.J[H]); y=q@h['f']; return k[(y>.030)&(y<.105)]
PP={sd:palmpatch(sd) for sd in 'LR'}
AV=_AV; PVA=_PV
def part_skin(ix,RR,XX):
    W=WW[ix]; M=np.einsum('vb,bij->vij',W,RR); t=XX-np.einsum('bij,bj->bi',RR,rg.rest); return np.einsum('vij,vj->vi',M,V[ix])+W@t
def rotv(v):
    a=np.linalg.norm(v); return np.eye(3) if a<1e-9 else rot(np.asarray(v)/a,a)
class Fit:
    """x per arm: 3 shift (dm) of the hand, 3 turn (rad), 1 swing of the elbow (rad)"""
    def __init__(s,p,arms,hp=None,on=None,want=None,easy=1.,gear=None,push=None,keep=.15,high=None):
        s.p={k:v for k,v in p.items() if k[:3]!='arm' or k[-1] not in arms and k!='arm'}; s.arms=arms; s.on=on or {k:'any' for k in arms}; s.want=want or {}; s.high=high or {}; s.easy=easy; s.keep=keep; s.hp=hp if hp is not None else HD.shape((2,0,-2,-4),(12,14,16,18),(16,18,20,22),(6,7,8,8),(30,14,4,10,14)); s.gear=gear or []
        q=settle(s.p); RR,XX=rg.pose(q); s.q=q; s.Rc=RR[IX['sp5']]; s.X5=XX[IX['sp5']]; s.P=np.ascontiguousarray(rg.skin(V,N,WW,RR,XX)[0]); s.x0=np.zeros(7*len(arms)); s.oth=[sd for sd in 'LR' if sd not in arms]; s.base=NOARMS if len(arms)==2 else NOUP[arms_first(arms)]
    def arm(s,sd,x):
        b=s.arms[sd]; g=s.X5+s.Rc@(np.asarray(b['g'],float)+x[:3]*.1); Rh=s.Rc@rotv(x[3:6])@b['Rh']; return dict(g=g,Rh=Rh,hb=b['hb'],e=tuple(s.Rc@np.asarray(b['e'],float)),sw=float(np.degrees(x[6]))+b.get('sw',0),cl=b.get('cl',(0,0)),hp=s.hp,curl=.25)
    def build(s,x):
        q=dict(s.q); 
        for i,sd in enumerate(s.arms): q['arm'+sd]=s.arm(sd,x[7*i:7*i+7])
        RR,XX=rg.pose(q); return q,RR,XX
    def cost(s,x,parts=False):
        q,RR,XX=s.build(x); P=s.P.copy(); o={}
        for sd in s.arms: P[_AV[sd]]=part_skin(_AV[sd],RR,XX)
        c=0.; pen=0.; mx=0.
        for i,sd in enumerate(s.arms):
            F=NOUP[sd]; d,_=sink(P[_PV[sd]],P,F); e=np.maximum(0,d-.0015); pen+=(e**2).sum()*4e3+e.max()*60; mx=max(mx,d.max())
            for gv,gt in s.gear: d,_=sink(P[_PV[sd]],gv,gt); e=np.maximum(0,d-.001); pen+=(e**2).sum()*4e3+e.max()*60; mx=max(mx,d.max())
            u=nrm(XX[IX['fa'+sd]]-XX[IX['ua'+sd]]); w=nrm(XX[IX['hd'+sd]]-XX[IX['fa'+sd]]); sx=1 if sd=='L' else -1; j=AR.joints(s.Rc,sd,sx,u,w,RR[IX['ua'+sd]],RR[IX['hd'+sd]]); o['j'+sd]=[round(float(v)) for v in j[:6]]; c+=AR.cost(j)*s.easy+max(0,rg.info['arm'+sd]-.985)*400
            if s.on.get(sd):
                K=P[PP[sd]]; F2=F if s.on[sd]=='any' else ONLY[s.on[sd]] if s.on[sd] in 'LR' else NOARMS; g=gap(K,P,F2,.12)
                for gv,gt in s.gear:
                    if s.on[sd]=='gear': g=np.minimum(g,gap(K,gv,gt,.12))
                g=np.sort(g)[:max(4,int(len(g)*.6))]; o['gap'+sd]=round(float(g.mean()*1000),1); c+=(g.mean()*100)**2*1.5+g.mean()*40
            if sd in s.high: c+=max(0,s.high[sd]-o['j'+sd][5])**2*.02
            if sd in s.want: t,wt=s.want[sd]; k=s.Rc.T@(P[PP[sd]].mean(0)-s.X5); c+=float((((k-np.asarray(t))*100/np.asarray(wt))**2).sum())
            y=x[7*i:7*i+7]; c+=s.keep*float((y[3:6]**2).sum()+(y[6]**2)*.5)
        for gv,gt in s.gear: d,_=sink(gv,P,CO.NOHAND); e=np.maximum(0,d-.007); pen+=(e**2).sum()*2e3+e.max()*90; o['gear in body']=round(float(d.max()*1000)); mx=max(mx,0)
        o['deep']=round(float(mx*1000),1); return (c+pen,o) if parts else c+pen
def arms_first(a): return next(iter(a))
def cma(f,x0,s0,n=160,lam=16,seed=0,tol=1e-4):
    """a small CMA-ES"""
    r=np.random.RandomState(seed); D=len(x0); m=np.array(x0,float); sg_=1.; C=np.diag(np.asarray(s0,float)**2); mu=lam//2; w=np.log(mu+.5)-np.log(np.arange(1,mu+1)); w/=w.sum(); me=1/(w**2).sum(); cc=(4+me/D)/(D+4+2*me/D); cs=(me+2)/(D+me+5); c1=2/((D+1.3)**2+me); cm=min(1-c1,2*(me-2+1/me)/((D+2)**2+me)); ds=1+2*max(0,np.sqrt((me-1)/(D+1))-1)+cs; pc=np.zeros(D); ps=np.zeros(D); E=np.sqrt(D)*(1-1/(4*D)+1/(21*D*D)); best=(f(m),m.copy())
    for g in range(n):
        L,B=np.linalg.eigh((C+C.T)/2); L=np.sqrt(np.maximum(L,1e-20)); Z=r.normal(size=(lam,D)); Y=Z*L@B.T; X=m+sg_*Y; F=np.array([f(x) for x in X]); k=np.argsort(F)
        if F[k[0]]<best[0]: best=(float(F[k[0]]),X[k[0]].copy())
        y=(w[:,None]*Y[k[:mu]]).sum(0); m=m+sg_*y; ps=(1-cs)*ps+np.sqrt(cs*(2-cs)*me)*(B@((B.T@y)/L)); hs=np.linalg.norm(ps)/np.sqrt(1-(1-cs)**(2*(g+1)))<(1.4+2/(D+1))*E; pc=(1-cc)*pc+hs*np.sqrt(cc*(2-cc)*me)*y; C=(1-c1-cm)*C+c1*(np.outer(pc,pc)+(1-hs)*cc*(2-cc)*C)+cm*(w[:,None,None]*np.einsum('ki,kj->kij',Y[k[:mu]],Y[k[:mu]])).sum(0); sg_*=np.exp((cs/ds)*(np.linalg.norm(ps)/E-1))
        if sg_*np.sqrt(np.diag(C)).max()<tol: break
    return best
def fromchest(p,arms,hb):
    """the arms of a pose, told in the frame of the chest"""
    q=settle(p); RR,XX=rg.pose(q); Rc,X5=RR[IX['sp5']],XX[IX['sp5']]; o={}
    for sd in arms:
        a=q['arm'+sd]; h=IX['hd'+sd]; g=XX[h]+RR[h]@(rg.hold(sd,dict(hb=hb))['g']-rg.J[h]); S,E,W=XX[IX['ua'+sd]],XX[IX['fa'+sd]],XX[h]; o[sd]=dict(g=(Rc.T@(g-X5)),Rh=Rc.T@RR[h],hb=hb,e=tuple(Rc.T@nrm(E-(S+W)/2)),cl=a.get('cl',(0,0)))
    return o

class FitOn:
    """arms that hold a part of the body, over several moments. arms: {sd: dict(bone, g, Rh (both in the frame of that bone), e (chest frame), hb)}; x per arm: 3 shift (dm), 3 turn (rad), one elbow swing per moment (rad). mirror=True: the right arm copies the left one"""
    def __init__(s,slug,us,arms,on,mirror=False,hp=None,easy=1.,keep=.10,want=None,f=None,gears=False,rest=False,calm=.05):
        s.calm=calm
        s.slug=slug; s.us=us; s.arms=arms; s.mirror=mirror; s.easy=easy; s.keep=keep; s.want=want or {}; s.hp=hp if hp is not None else HD.shape((2,0,-2,-4),(12,14,16,18),(16,18,20,22),(6,7,8,8),(30,14,4,10,14)); s.M=[]; rg.cur=slug; f=f or BOOK[slug].f
        for u in us: q=settle(ME.bare(ME.fin(f(u)))) if not rest else {k:v for k,v in settle(ME.fin(f(u))).items() if k not in ['arm'+a for a in arms]}; RR,XX=rg.pose(q); s.M.append((q,RR.copy(),XX.copy(),np.ascontiguousarray(rg.skin(V,N,WW,RR,XX)[0])))
        s.n=6+len(us); s.x0=np.zeros(s.n*len(arms)); s.on={sd:np.ascontiguousarray(T[np.isin(VP[T],o.split()).any(1)],np.int32) for sd,o in on.items()}
    def arm(s,i,sd,x,RR,XX,Rc):
        m=sd=='R' and s.mirror; b=s.arms['L' if m else sd]; k=np.array([-1.,1,1]) if m else np.ones(3); K=np.diag(k); bn=b['bone'][:-1]+'R' if m and b['bone'][-1]=='L' else b['bone']; R,X=RR[IX[bn]],XX[IX[bn]]; g=X+R@(k*(np.asarray(b['g'],float)+x[:3]*.1)); r=rotv(x[3:6])@np.asarray(b['Rh'])
        if m: hL,hR=rg.hold('L',dict(hb=b['hb'])),rg.hold('R',dict(hb=b['hb'])); r=K@r@np.stack([hL['f'],hL['m'],hL['lat']],1); r=np.stack([r[:,0],r[:,1],r[:,2]],1)@np.stack([hR['f'],hR['m'],hR['lat']],1).T
        return dict(g=g,Rh=R@r,hb=b['hb'],e=tuple(Rc@(k*np.asarray(b['e'],float))),sw=float(np.degrees(x[6+i])),cl=b.get('cl',(0,0)),hp=s.hp,curl=.25)
    def build(s,i,x):
        q,RR,XX,P=s.M[i]; q=dict(q); Rc=RR[IX['sp5']]; L=list('LR') if s.mirror else list(s.arms)
        for j,sd in enumerate(L): q['arm'+sd]=s.arm(i,sd,x[(0 if s.mirror else j)*s.n:][:s.n],RR,XX,Rc)
        R2,X2=rg.pose(q); P=P.copy()
        for sd in L: P[_AV[sd]]=part_skin(_AV[sd],R2,X2)
        return q,R2,X2,P,L
    def cost(s,x,parts=False):
        c=0.; o=[]
        for i,u in enumerate(s.us):
            q,RR,XX,P,L=s.build(i,x); r=dict(u=u); Rc=RR[IX['sp5']]
            for sd in(L[:1] if s.mirror else L):
                d,_=sink(P[_PV[sd]],P,NOUP[sd]); e=np.maximum(0,d-.0025); c+=(e**2).sum()*3e3+e.max()*60; r['deep'+sd]=round(float(d.max()*1000)); sx=1 if sd=='L' else -1
                a_=nrm(XX[IX['fa'+sd]]-XX[IX['ua'+sd]]); w=nrm(XX[IX['hd'+sd]]-XX[IX['fa'+sd]]); j=AR.joints(Rc,sd,sx,a_,w,RR[IX['ua'+sd]],RR[IX['hd'+sd]]); c+=AR.cost(j)*s.easy+max(0,rg.info['arm'+sd]-.985)*400; r['j'+sd]=[round(float(v)) for v in j[:6]]
                g=np.sort(gap(P[PP[sd]],P,s.on[sd],.12)); g=g[:max(4,int(len(g)*.5))]; r['gap'+sd]=round(float(g.mean()*1000),1); c+=(g.mean()*100)**2*1.5+g.mean()*40
                if sd in s.want: b,t,wt=s.want[sd]; k=RR[IX[b]].T@(P[PP[sd]].mean(0)-XX[IX[b]]); c+=float((((k-np.asarray(t))*100/np.asarray(wt))**2).sum())
            o.append(r)
        for j in range(len(s.x0)//s.n): y=x[j*s.n:][:s.n]; c+=s.keep*len(s.us)*float((y[3:6]**2).sum())+.3*float((np.diff(y[6:])**2).sum())+s.calm*float((y[6:]**2).sum())
        return (c/len(s.us),o) if parts else c/len(s.us)
    def store(s,key,x,info=''):
        import fitstore; d=fitstore.load(); o={}
        for j,sd in enumerate(['L'] if s.mirror else list(s.arms)): b=s.arms[sd]; y=x[j*s.n:][:s.n]; o[sd]=dict(bone=b['bone'],g=(np.asarray(b['g'],float)+y[:3]*.1).round(5).tolist(),Rh=(rotv(y[3:6])@np.asarray(b['Rh'])).round(6).tolist(),hb=[list(map(float,b['hb'][0])),list(map(float,b['hb'][1]))],e=[float(v) for v in b['e']],sw=[round(float(np.degrees(v)),2) for v in y[6:]],us=list(map(float,s.us)),cl=list(map(float,b.get('cl',(0,0)))))
        d[key]=dict(arms=o,mirror=bool(s.mirror),info=str(info)); json_dump(d)
def json_dump(d):
    import json,fitstore; json.dump(d,open(fitstore.F+'.new','w'),indent=0,sort_keys=True); os.replace(fitstore.F+'.new',fitstore.F)
def start(slug,u,sd,bone,point,fingers,out,hb=None,off=.0,e=(.7,-.6,-.2),cl=(0,0),f=None,rest=False):
    """a first guess: the palm on the skin next to `point` (resting body), the fingers along `fingers` (resting body)"""
    import bodyhand as BH; hb=hb or (ME.pt(8.)[0],ME.PALM[1]); f=f or BOOK[slug].f; rg.cur=slug; q=settle(ME.bare(ME.fin(f(u)))) if not rest else settle(ME.fin(f(u))); RR,XX=rg.pose(q); s0=BH.spot(point,None); p,n=BH.posed(s0,RR,XX); R,X=RR[IX[bone]],XX[IX[bone]]; fd=orth(R@np.asarray(fingers,float),n); m=-n; sx=1 if sd=='L' else -1; la=np.cross(fd,m)*sx; hw=rg.hold(sd,dict(hb=hb)); H1=np.stack([fd,np.cross(la,fd)*sx,la],1); H0=np.stack([hw['f'],hw['m'],np.cross(hw['f'],hw['m'])*sx],1); return dict(bone=bone,g=R.T@(p+n*off-X),Rh=R.T@H1@H0.T,hb=hb,e=e,cl=cl)
