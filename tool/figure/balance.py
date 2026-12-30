"""balance.py [slugs] : is the middle of the body's weight over (or under) what carries it? feet on the floor, or the hands when nothing else touches. Only for movements without weights"""
import sys; from here import HERE,TMP
from draw import *; from scipy.spatial import ConvexHull, cKDTree
nm=rig.n; ix={n:i for i,n in enumerate(nm)}
SEG=[('hd_','head',.081),('sp1','sp5',.355),('pe','sp1',.142)]
def mass(XX):
    X=lambda n:XX[ix[n]]; o=[]
    top=X('head')+(X('head')-X('nk'))*.9 if 'nk' in ix else X('head'); o.append((X('head')*.5+top*.5,.081)); hip=(X('thL')+X('thR'))/2; sh=(X('uaL')+X('uaR'))/2; o.append((sh*.5+hip*.5+0*sh,.497))
    for s in 'LR':
        o+=[(X('ua'+s)*.564+X('fa'+s)*.436,.028),(X('fa'+s)*.57+X('hd'+s)*.43,.016),(X('hd'+s),.006),(X('th'+s)*.567+X('ca'+s)*.433,.100),(X('ca'+s)*.567+X('ft'+s)*.433,.0465),(X('ft'+s)+np.array([0,-.05,0]),.0145)]
    return sum(p*m for p,m in o)/sum(m for _,m in o)
top=WW.argmax(1); bn=np.array([nm[i] for i in top]); foot=np.array([x[:2] in('ft','to') for x in bn]); hand=np.array([x[:2] in('hd',) or (x[0]=='f' and x[1:3].isdigit()) for x in bn])
def one(n):
    d=load(n); loop=d['mode']=='loop'; us=np.arange(24)/24 if loop else (np.linspace(0,1,9) if d['mode']!='hold' else [0.]); r=[]
    for u in us:
        RR,XX,G_,W_=key(d,float(u)); P_,_=rig.skin(V,N,WW,RR,XX); c=mass(XX); low=P_[:,1]<.015; f=low&foot; o=low&~foot&~hand; h=low&hand; g=[(XX[ix['hd'+s]]) for s in 'LR']
        S=P_[low][:,[0,2]]
        if low.sum()<8: r.append((float(u),'hands',c-(g[0]+g[1])/2,0.)); continue
        try: H=ConvexHull(S); q=np.array([c[0],c[2]]); out=float((H.equations[:,:2]@q+H.equations[:,2]).max())
        except Exception: continue
        r.append((float(u),('feet' if f.any() else '')+(' hands' if h.any() else '')+(' body' if o.any() else ''),c,out))
    return n,len(d['mesh']),r
if __name__=='__main__':
    L=sys.argv[1:] or [l.strip() for l in open('use.txt')]
    with Pool(2) as p: R=p.map(one,L,chunksize=6)
    for n,m,r in R:
        if not r: continue
        a=[x for x in r if x[1]=='hands']; b=[x for x in r if x[1]!='hands']
        if a: w=max(a,key=lambda x:abs(x[2][2])); print(f'H {abs(w[2][2])*100:5.1f} cm {n:42s} u {w[0]:.2f} weight ahead of the hands by {w[2][2]*100:6.1f} cm, to the side {w[2][0]*100:5.1f}, gear {m}')
        if b: w=max(b,key=lambda x:x[3]); print(f'F {w[3]*100:5.1f} cm {n:42s} u {w[0]:.2f} {w[1]}, gear {m}')
