"""rest.py [slugs] : bodies that hover a little over what should carry them, and feet that slide while they stand"""
import sys; from here import HERE,TMP
from holds import *
from selfclip import GR
SEAT=np.isin(GR,['trunk','thighL','thighR','upperL','upperR']); PART={k:np.where(GR==k)[0] for k in('trunk','thighL','thighR','footL','footR','handL','handR','foreL','foreR','shinL','shinR')}
def tops(d,G_):
    """upward faces of the gear"""
    A=[]
    for m,(R,o) in zip(d['mesh'],G_):
        v=np.asarray(m.V,float)@R.T+o; t=v[np.asarray(m.T)]; n=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); l=np.linalg.norm(n,axis=1)+1e-12; k=np.abs(n[:,1]/l)>.6; A.append(t[k])
    return np.concatenate(A) if A else np.zeros((0,3,3))
def under(P,T_):
    """smallest free height straight down from the points to the faces"""
    if not len(T_): return np.inf
    lo=T_[:,:,[0,2]].min((0,1)); hi=T_[:,:,[0,2]].max((0,1)); q=P[((P[:,[0,2]]>lo)&(P[:,[0,2]]<hi)).all(1)]
    if not len(q): return np.inf
    best=np.inf
    for a in range(0,len(T_),400):
        t=T_[a:a+400]; x0,z0=t[:,0,0],t[:,0,2]; e1=t[:,1]-t[:,0]; e2=t[:,2]-t[:,0]; D=e1[:,0]*e2[:,2]-e1[:,2]*e2[:,0]; D=np.where(np.abs(D)<1e-12,1e-12,D)
        px=q[:,None,0]-x0; pz=q[:,None,2]-z0; b=(px*e2[:,2]-pz*e2[:,0])/D; c=(e1[:,0]*pz-e1[:,2]*px)/D; m=(b>=-1e-6)&(c>=-1e-6)&(b+c<=1+1e-6); y=t[:,0,1]+b*e1[:,1]+c*e2[:,1]; g=np.where(m,q[:,None,1]-y,np.inf); g=np.where(g>-.05,g,np.inf); best=min(best,float(g.min()))
    return best
def four(n):
    d=load(n); loop=d['mode']=='loop'; us=np.arange(16)/16 if loop else (np.linspace(0,1,9) if d['mode']!='hold' else [0.]); r=[]; ft={'L':[],'R':[]}
    for u in us:
        RR,XX,G_,W_=key(d,float(u)); P_,_=rig.skin(V,N,WW,RR,XX); T_=tops(d,G_); r.append([min(under(P_[PART['trunk']],T_),under(P_[PART['thighL']],T_),under(P_[PART['thighR']],T_)),float(P_[:,1].min()),float(min(P_[PART['footL'],1].min(),P_[PART['footR'],1].min()))])
        for sd in 'LR': f=P_[PART['foot'+sd]]; ft[sd].append((float(f[:,1].min()),f))
    sk={}
    for sd in 'LR':
        ys=np.array([a for a,_ in ft[sd]]); worst=0
        for i in range(len(us)):
            j=(i+1)%len(us)
            if (i==len(us)-1 and not loop) or i==j: continue
            a,b=ft[sd][i][1],ft[sd][j][1]; k=(a[:,1]<.006)&(b[:,1]<.006)
            if k.sum()>5: worst=max(worst,float(np.median(np.linalg.norm((a-b)[k][:,[0,2]],axis=1))))
        sk[sd]=worst
    return n,np.array(r),sk
if __name__=='__main__':
    L=sys.argv[1:] or open(HERE+'/data/use.txt').read().split()
    from multiprocessing import Pool
    with Pool(2) as p: R=p.map(four,L,chunksize=4)
    print('trunk or thighs a little over the gear:')
    for x,n,a,k in sorted(((float(r[:,0].min()),n,float(r[:,0].max()),r[:,2].min()) for n,r,_ in R),key=lambda t:t[0]):
        if .008<x<.14: print(f'{n:44s} {x*100:5.1f} .. {a*100:5.1f} cm   feet {k*100:.1f}')
    print('nothing near the floor and no gear below:')
    for n,r,_ in R:
        if r[:,1].min()>.02 and r[:,0].min()>.03: print(f'{n:44s} lowest {r[:,1].min()*100:.1f} .. {r[:,1].max()*100:.1f} cm, to gear {r[:,0].min()*100:.1f}')
    print('feet that slide while they are on the floor:')
    for x,n,s in sorted(((max(s.values()),n,s) for n,_,s in R),reverse=True):
        if x>.012: print(f'{n:44s} L {s["L"]*100:4.1f}  R {s["R"]*100:4.1f} cm from one look to the next')
