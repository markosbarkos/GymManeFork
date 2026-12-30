"""resting.py [slugs] : lying and sitting movements: finds how far the body has to move out of its pad (or down onto it) and turn about the hips so that back, hips and chest press into it by less than a centimetre. Writes rests.json, which moves_touch.py reads"""
import sys,json,os; from here import HERE,TMP; ITEMS=sys.argv[1:]; os.environ['NORESTS']='1'
from planes import *
with contextlib.redirect_stdout(io.StringIO()): import moves_end as ME
from stage import BOOK as BK,settle as st_,rig as rg
F=HERE+'/data/rests.json'
#   what the trunk does: lie = hips and chest on one face, sit = only the hips
def lists():
    r={}
    for l in open(HERE+'/rests.txt'):
        l=l.split('#')[0].split()
        if len(l)>1: r.update({n:l[0] for n in l[1:]})
    return r
def measure(sl,kind,corr,us):
    """heights of hips and chest over the face they share, at some moments"""
    e=BK[sl]; rg.cur=sl; H=[];C=[];nn=None
    for u in us:
        p=ME.fin(e.f(u)); p=ME.rested(p,corr,kind[-1]!='M'); q=st_(p); RR,XX=rg.pose(q); c=ME.Ctx_(q,RR,XX); c.info=dict(rg.info); P_,_=rg.skin(V,N,WW,RR,XX); Nn=vnormals(P_,T); best=None
        for h,g in e.gear:
            R,o=h(c); R=np.asarray(R,float); o=np.asarray(o,float)
            for pl in fo(g):
                if (R@pl[1])[1]<.45 or np.prod(pl[5]-pl[4])<.03: continue
                x=heights(P_,pl,R,o,Nn=Nn,deep=.10); hp=min((x[k][0] for k in('hipL','hipR','hips') if k in x),default=None); ch=min((x[k][0] for k in(('chest',) if kind[:3]=='lie' else ()) if k in x),default=None)
                if hp is None and ch is None: continue
                sc=(abs(hp) if hp is not None else .05)+(0 if kind[:3]!='lie' else abs(ch) if ch is not None else .05)
                if best is None or sc<best[0]: best=(sc,hp,ch,R@pl[1])
        if best: H.append(best[1]); C.append(best[2]); nn=best[3]
    f=lambda x:min((y for y in x if y is not None),default=None); return f(H),f(C),nn
def one(a):
    sl,kind=a; e=BK[sl]; us=(0.,.25,.5,.75) if e.mode=='loop' else (0.,) if e.mode=='hold' else (0.,.5,1.); corr=dict(n=[0,1,0],t=0.,a=0.); tgt=-.008; log=[]
    for it in range(6):
        h,c,n=measure(sl,kind,corr,us); log.append((None if h is None else round(h*1000),None if c is None else round(c*1000)))
        if n is None: return sl,None,log
        corr['n']=[float(x) for x in n]
        if kind[:3]=='sit' or c is None: d=tgt-h; corr['t']+=d
        elif h is None: d=tgt-c; corr['t']+=d
        else: corr['t']+=tgt-h; corr['a']+=float(np.arctan2((tgt-c)-(tgt-h),.43))*corr.get('sg',1.)
        if it==1 and kind[:3]=='lie' and h is not None and c is not None and log[0][1] is not None and abs((log[1][1]-log[1][0])-0)>abs(log[0][1]-log[0][0])+3: corr['sg']=-corr.get('sg',1.); corr['a']=0.
        if max(abs(tgt-(h if h is not None else tgt)),abs(tgt-(c if c is not None else tgt)))<.0012: break
    return sl,corr,log
if __name__=='__main__':
    L_=lists(); D=json.load(open(F)) if os.path.exists(F) else {}; J=[(n,k) for n,k in L_.items() if not ITEMS or n in ITEMS]
    with Pool(2) as p:
        for sl,c,log in p.imap_unordered(one,J):
            if c: c['hands']=L_[sl][-1]!='M'
            if c and (abs(c['t'])>.0015 or abs(c['a'])>.004): D[sl]={k:(round(v,5) if not isinstance(v,list) else [round(x,5) for x in v]) if k!='hands' else v for k,v in c.items() if k!='sg'}
            else: D.pop(sl,None)
            print(f"{sl:46s}{L_[sl]:5s} {'moved %+.1f cm, turned %+.1f deg'%(c['t']*100,np.degrees(c['a'])) if c else 'no face found'}  (hips, chest mm) {log}",flush=True)
    D={k:v for k,v in D.items() if k in L_}; json.dump(D,open(F+'.new','w'),indent=0,sort_keys=True); os.replace(F+'.new',F)
