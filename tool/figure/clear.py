"""clear.py [slugs] : finds, for every movement in clear_list.txt, the smallest smooth detour of the hands that keeps the weight out of the body; writes clear.pkl"""
import sys,os,io,contextlib,pickle; from here import HERE,TMP; os.environ['NOCLEAR']='1'
with contextlib.redirect_stdout(io.StringIO()): from moves_end import *
from scipy.spatial import cKDTree; from multiprocessing import Pool
names_=rig.n; bn=np.array([names_[i] for i in WW.argmax(1)]); A_=rig.arm['L']['l1']+rig.arm['L']['l2']
def group(x): return 'hand' if x[:2]=='hd' or (x[0]=='f' and x[1:3].isdigit()) else 'fore' if x[:2] in('fa','fb','em','wm') else {'sm':'sh','hm':'pe','km':'tk'}.get(x[:2],x[:2])
grp=np.array([group(x) for x in bn]); side=np.array([x[-1] if x[-1] in 'LR' else '' for x in bn])
ARM={sd:np.where(((grp=='hand')|(grp=='fore'))&(side==sd))[0] for sd in 'LR'}; ARM2={sd:np.where(((grp=='hand')|(grp=='fore')|(grp=='ua')|(grp=='sh'))&(side==sd))[0] for sd in 'LR'}; BODY_=np.where(np.isin(grp,['sp','pe','cl','he','nk','th','tk','ca','cb','ft','to']))[0]
def held(e):
    """which hand moves which piece of gear"""
    u=.37; z=np.zeros(3); d=np.array([0,.01,0]); a=e.solve(u,(z,z)); l=e.solve(u,(d,z)); r=e.solve(u,(z,d)); o=[]
    for h,g in e.gear:
        v=g.V[::7]; t=[v@h(c)[0].T+np.asarray(h(c)[1],float) for c in(a,l,r)]; o.append((np.abs(t[1]-t[0]).max()>1e-4,np.abs(t[2]-t[0]).max()>1e-4))
    return o
_DN={}
def dense(g):
    """the piece with points no more than 4 cm apart: a long bar has corners only at its ends"""
    k=id(g)
    if k not in _DN:
        import trimesh; F=np.asarray(g.T if hasattr(g,'T') and np.ndim(g.T)==2 and np.asarray(g.T).shape[1]==3 else g.F)
        _DN[k]=trimesh.remesh.subdivide_to_size(np.asarray(g.V,float),F,max_edge=.04,max_iter=12)[0]
    return _DN[k]
import collide as CO
from inside import sink
HANDW={sd:CO.WT['hand'+sd] for sd in 'LR'}; _OWN={}
def gearfaces(l,r,skip):
    """the body as the held piece meets it: without the hands (and the wrist and end of the forearm next to it)"""
    k=(l,r,tuple(skip))
    if k not in _OWN:
        w=CO.W_('handL','handR')+sum((CO.WT['fore'+sd]*0+WW[:,[i for i,x in enumerate(names_) if x in('fb'+sd,'wm'+sd)]].sum(1)) for sd,b in(('L',l),('R',r)) if b)
        for x in skip: w=w+sum(CO.WT[q] for q in CO.WT if q.startswith(x))
        _OWN[k]=CO.faces(w,.35)
    return _OWN[k]
def out(d,v,tol):
    """one way out for many points: the deep ones count most"""
    x=np.maximum(0,d-tol)**2; w=(v*x[:,None]).sum(0); n=np.linalg.norm(w); return w/n if n>1e-12 else np.zeros(3)
def test(e,u,off,H,tol,skip,way=None,opt={}):
    """deepest point and the push that would free it, for each hand"""
    c=e.solve(u,off); P_,_=rig.skin(V,N,WW,c.RR,c.XX); P_=np.ascontiguousarray(P_); worst=0; push={'L':np.zeros(3),'R':np.zeros(3)}
    def add(sd,d,v,tl,one,free=False):
        m=d.max(initial=0)
        if m<=tl: return
        w=out(d,v,tl)
        if way is not None and not free:
            y=nrm(np.array(way,float)); y=y*(np.array([-1,1,1]) if sd=='R' and not one else 1); w=y/max(.5,abs(float(w@y)))
        w=w*(m-tl)
        if np.linalg.norm(w)>np.linalg.norm(push[sd]): push[sd]=w
    for (h,g),(l,r) in zip(e.gear,H):
        if not(l or r): continue
        R,o=h(c); G_=dense(g)@R.T+np.asarray(o,float); d,v=sink(G_,P_,gearfaces(bool(l),bool(r),skip)); worst=max(worst,d.max(initial=0))
        for sd,b in(('L',l),('R',r)):
            if b: add(sd,d,v,tol,l and r)
    if opt.get('hands',1):
        for sd in 'LR':
            if sd in opt.get('leave',''): continue
            F=CO.ARMF[sd] if opt.get('arms') else NOARM; d,v=sink(P_[CO.ARMP[sd]],P_,F); tl=opt.get('htol',.010 if way is None else .015); worst=max(worst,d.max(initial=0)-(tl-.010)); add(sd,d,v,tl,False,way is not None)
    if any(l and r for l,r in H) or 'bar' in c.p:
        v=(push['L']+push['R'])/2 if np.linalg.norm(push['L'])*np.linalg.norm(push['R'])>0 else push['L']+push['R']; push=dict(L=v,R=v)
    return worst,push,(c.info['armL'],c.info['armR'])
NOARM=CO.faces(sum(CO.W_('hand'+s_,'fore'+s_,'upper'+s_) for s_ in 'LR'))
def blur(o,loop,w):
    k=np.exp(-np.arange(-4,5)**2/(2*w*w)); k/=k.sum(); n=len(o); r=np.zeros_like(o)
    for a,b in zip(range(-4,5),k): i=np.arange(n)+a; i=i%n if loop else np.where(i<0,-i,np.where(i>n-1,2*(n-1)-i,i)); r+=o[i]*b
    return r
def one(a):
    n,opt=a; e=BOOK[n]; loop=e.mode=='loop'; M=26 if loop else 17 if e.mode=='rep' else 1; ax=np.array(opt.get('ax',(1,.6,1) if 'way' not in opt else (1,1,1)),float); tol=opt.get('tol',.012); skip=opt.get('skip',[]); H=held(e); U=np.arange(M)/M if loop else np.linspace(0,1,M) if M>1 else np.zeros(1); o=np.zeros((M,2,3)); log=[]
    for it in range(opt.get('n',14)):
        W=[];add=np.zeros_like(o)
        for i,u in enumerate(U):
            w,p,reach=test(e,float(u),(o[i,0],o[i,1]),H,tol,skip,opt.get('way'),opt); W.append(w); add[i,0]=p['L']*ax; add[i,1]=p['R']*ax
        log.append(max(W))
        if max(W)<tol+.006: break
        if M>1:
            # a push at one moment also pulls its neighbours along, so that the way stays round
            add=np.stack([blur(add[:,k],loop,1.15) for k in(0,1)],1)*1.5
        o+=add*.8
        if M>1: o=np.stack([blur(o[:,k],loop,.5) for k in(0,1)],1)
        if opt.get('same'): o[:]=(o[:,:1]+o[:,1:])/2
    return n,o,log
def options():
    r={}
    for l in open(HERE+'/data/clear_list.txt'):
        l=l.split('#')[0].split()
        if l: r[l[0]]=eval('dict('+','.join(l[1:])+')') if len(l)>1 else {}
    return r
if __name__=='__main__':
    O=options(); L=sys.argv[1:] or list(O); f=HERE+'/data/clear.pkl'; D=pickle.load(open(f,'rb')) if os.path.exists(f) else {}
    D={k:v for k,v in D.items() if k in O}
    with Pool(2) as p:
        for n,o,log in p.imap_unordered(one,[(n,O[n]) for n in L if n in O]): D[n]=o; print(f'{n:44s} {log[0]*100:5.1f} -> {log[-1]*100:4.1f} cm in {len(log):2d} rounds, largest detour {np.linalg.norm(o,axis=2).max()*100:4.1f} cm',flush=True); pickle.dump(D,open(f+'.part','wb'))
    pickle.dump(D,open(f,'wb'))
