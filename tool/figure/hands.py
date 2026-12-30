"""the hand: how its joints turn, what shapes it takes, how it closes around things.
A hand shape is 21 numbers in degrees: for index, middle, ring and little finger (sideways, knuckle, middle joint, end joint), then for the thumb (away in the plane of the palm, away in front of the palm, turned in, knuckle, end joint).
sideways: + toward the little finger. All bends are 0 for a straight finger in line with the back of the hand."""
import numpy as np
from math import radians as rad, degrees as deg, cos, sin, pi, sqrt
from solve_base import nrm, orth, rot, frame, cols
FN=('index','middle','ring','little')
# what a healthy hand can do (degrees): sideways, knuckle, middle joint, end joint; thumb
LOW =np.array([-22,-25,0,-8, -14,-25,0,-8, -14,-25,0,-8, -12,-30,0,-8,  -5,-5,-25,-12,-22],float)
HIGH=np.array([14,92,106,74, 14,92,106,74, 18,95,108,74, 30,98,104,74,  72,72,75,62,82],float)
class Hands:
    def __init__(s,names,rest,tips):
        s.h={}; ix={n:i for i,n in enumerate(names)}
        for sd,sx in (('L',1),('R',-1)):
            r=lambda n:rest[ix[n+sd]]; W=r('hd'); f=nrm((r('f31')+r('f41'))/2-W); lat=orth(r('f51')-r('f21'),f); m=nrm(np.cross(lat,f)*sx)      # m: out of the palm
            if sd=='L' and m@np.array([-.747,-.664,.016])<0: raise Exception('palm')
            P={k:[r(f'f{k}{j}') for j in(1,2,3)]+[tips[k-1]*np.array([sx,1,1])] for k in range(1,6)}; fr={}
            for k in range(2,6):
                d=[nrm(P[k][j+1]-P[k][j]) for j in range(3)]; a=nrm(np.cross(d[0],d[1])+np.cross(d[1],d[2])); a0=np.cross(nrm(orth(d[0],m)),m); a=nrm(a*.6+a0*.4) if a@a0>0 else a0; fr[k]=[np.stack([x,orth(a,x),np.cross(x,orth(a,x))],1) for x in d]
            d=[nrm(P[1][j+1]-P[1][j]) for j in range(3)]; fr[1]=[]
            for x in d: e=orth(lat-.18*m,x); a=np.cross(x,e); fr[1].append(np.stack([x,a,np.cross(x,a)],1))
            s.h[sd]=dict(sx=sx,W=W,f=f,lat=lat,m=m,F=np.stack([lat,f,m],1),P=P,fr=fr,L={k:[np.linalg.norm(P[k][j+1]-P[k][j]) for j in range(3)] for k in P})
    def dirs(s,sd,hp):
        """directions of the three bones of every finger, and their bending axes, in the space of the resting hand"""
        h=s.h[sd]; f,lat,m=h['f'],h['lat'],h['m']; o={}
        for i,k in enumerate(range(2,6)):
            al,b1,b2,b3=hp[4*i:4*i+4]; d0=f*cos(rad(al))+lat*sin(rad(al)); ax=np.cross(d0,m); t=0.; D=[]
            for b in(b1,b2,b3): t+=rad(b); D.append(d0*cos(t)+m*sin(t))
            o[k]=(D,ax)
        az,el,ro,b2,b3=hp[16:21]; t1=cos(rad(el))*(cos(rad(az))*f-sin(rad(az))*lat)+sin(rad(el))*m; e=orth(lat-.18*m,t1); q=np.cross(t1,e); q=q if q@m<0 else -q; e=e*cos(rad(ro))+q*sin(rad(ro)); ax=np.cross(t1,e); D=[t1]; t=0.
        for b in(b2,b3): t+=rad(b); D.append(t1*cos(t)+e*sin(t))
        o[1]=(D,ax); return o
    def turns(s,sd,hp):
        """for every finger bone the turn from the resting hand (3x3), to be put after the turn of the hand"""
        h=s.h[sd]; o={}
        for k,(D,ax) in s.dirs(sd,hp).items(): o[k]=[cols(d,ax,np.cross(d,ax))@h['fr'][k][j].T for j,d in enumerate(D)]
        return o
    def points(s,sd,hp):
        """joints and tip of every finger, in the space of the resting hand"""
        h=s.h[sd]; o={}
        for k,(D,ax) in s.dirs(sd,hp).items():
            p=[h['P'][k][0]]
            for j in range(3): p.append(p[-1]+D[j]*h['L'][k][j])
            o[k]=np.array(p)
        return o
def shape(index=(0,0,0,0),middle=(0,0,0,0),ring=(0,0,0,0),little=(0,0,0,0),thumb=(45,18,0,0,0)): return tuple(float(x) for g in(index,middle,ring,little,thumb) for x in g)
RELAX=shape((-3,18,30,12),(0,24,38,16),(3,28,42,18),(7,30,42,18),(38,30,8,12,18))
STRAIGHT=shape((-3,0,3,2),(0,0,3,2),(3,0,3,2),(7,0,3,2),(42,12,0,4,4))
SPREAD=shape((-12,0,2,1),(-1,0,2,1),(9,0,2,1),(20,0,2,1),(58,6,-8,0,0))
FIST=shape((4,84,98,52),(0,88,100,54),(-3,92,102,54),(-7,94,100,56),(22,46,34,38,48))
def curled(c,t=None,sp=0.):
    """0 straight, .25 a hand at rest, 1 a fist; t the same for the thumb; sp spreads the fingers"""
    t=c if t is None else t; K=(0.,.25,1.); S=np.array([STRAIGHT,RELAX,FIST]); o=np.array([np.interp(c if i<16 else t,K,S[:,i]) for i in range(21)]); o[[0,4,8,12]]+=np.array([-9,-1,8,16])*sp; return o
# ------------------------------------------------------------ closing around a bar. All in the frame of the hand, cm: x toward the little finger, y toward the fingertips, z out of the palm
FLESH={2:(1.00,.95,.78),3:(1.02,.95,.78),4:(.97,.90,.74),5:(.82,.76,.66),1:(1.20,1.02,.86)}      # from the middle of the bone to the skin on the palm side
def _frame(s,sd='L'): h=s.h[sd]; return h['F'],h['W']
def cm(s,p,sd='L'): F,W=_frame(s,sd); return (np.asarray(p)-W)@F*100
def seg(p,q,c):
    """nearest distance from c to the piece p-q"""
    d=q-p; t=np.clip(((c-p)@d)/max(1e-9,d@d),0,1); return np.linalg.norm(p+d*t-c)
def around(s,c,r,ax=(1.,0,0),side=(3.5,1.,-1.5,-4.),most=(88.,100.,66.),first=(20.,8.,6.),soft=.10,thick=1.):
    """bends of the four fingers around a round bar through c (cm) with radius r: knuckle, middle joint and end joint close one after the other until the finger lies on the bar"""
    out=[]; ax=np.asarray(ax,float)/np.linalg.norm(ax); f,lat,m=np.array([0,1.,0]),np.array([1.,0,0]),np.array([0,0,1.])
    for i,k in enumerate(range(2,6)):
        L=[x*100 for x in s.h['L']['L'][k]]; p=cm(s,s.h['L']['P'][k][0]); al=side[i]; d0=f*cos(rad(al))+lat*sin(rad(al)); t=0.; b=[]
        def far(a,b_):      # distance between the bar (a line) and a piece of the finger, by sampling
            q=a+(b_-a)*np.linspace(.12,1.,14)[:,None]; w=q-c; w=w-np.outer(w@ax,ax); return np.linalg.norm(w,axis=1).min()
        for j in range(3):
            h=(FLESH[k][j]-soft)*thick; best=None; lo=first[j]
            hit=lambda x:far(p,p+(d0*cos(rad(t+x))+m*sin(rad(t+x)))*L[j])<r+h
            if hit(lo): 
                while lo>-20 and hit(lo): lo-=1
                x=lo
            else:
                x=lo
                while x<most[j] and not hit(x+1.): x+=1.
            b.append(x); t+=x; p=p+(d0*cos(rad(t))+m*sin(rad(t)))*L[j]
        out+=[al,*b]
    return out
def capsules(s,hp,skip=()):
    """every bone of the fingers as (a, b, radius) in cm"""
    P=s.points('L',np.asarray(hp,float)); return [(cm(s,P[k][j]),cm(s,P[k][j+1]),FLESH[k][j]) for k in P if k not in skip for j in range(3)]
def between(a,b,c,d):
    """shortest distance between the pieces a-b and c-d"""
    ax,ay,az=a.tolist(); bx,by,bz=b.tolist(); cx,cy,cz=c.tolist(); dx,dy,dz=d.tolist(); ux,uy,uz=bx-ax,by-ay,bz-az; vx,vy,vz=dx-cx,dy-cy,dz-cz; wx,wy,wz=ax-cx,ay-cy,az-cz
    A=ux*ux+uy*uy+uz*uz; B=ux*vx+uy*vy+uz*vz; C=vx*vx+vy*vy+vz*vz; D=ux*wx+uy*wy+uz*wz; E=vx*wx+vy*wy+vz*wz; den=A*C-B*B; sc=0. if den<1e-9 else min(1.,max(0.,(B*E-C*D)/den)); tc=min(1.,max(0.,(B*sc+E)/max(1e-9,C))); sc=min(1.,max(0.,(B*tc-D)/max(1e-9,A)))
    x,y,z=wx+ux*sc-vx*tc,wy+uy*sc-vy*tc,wz+uz*sc-vz*tc; return sqrt(x*x+y*y+z*z)
def thumb_to(s,fing,pad,ip=None,bar=None,start=(25,50,40,30,30),tip=.55,keep=.010,wip=.45):
    """turns of the thumb so that its pad lies at `pad` (and its end joint near `ip`); it goes neither through the bar (c, ax, r) nor through the fingers"""
    from scipy.optimize import minimize
    caps=capsules(s,list(fing)+list(start),skip=(1,)); lo,hi=LOW[16:],HIGH[16:]; pad=np.asarray(pad,float); x0=np.array(start,float)
    def E(x):
        y=np.clip(x,lo,hi); P=cm(s,s.points('L',np.r_[fing,y])[1]); q=P[2]+(P[3]-P[2])*tip; e=((q-pad)**2).sum()+.4*((x-y)**2).sum()+keep*((y-x0)**2/np.array([60,60,40,50,60.])).sum()+(0 if ip is None else wip*((P[2]-ip)**2).sum())
        for j in range(3):
            if bar is not None:
                c,ax,r=bar; ax=np.asarray(ax,float)/np.linalg.norm(ax); w=P[j]+(P[j+1]-P[j])*np.linspace(0,1,9)[:,None]-c; w=w-np.outer(w@ax,ax); e+=6*max(0,r+FLESH[1][j]*.92-np.linalg.norm(w,axis=1).min())**2
            if j: 
                for a,b,h in caps: e+=5*max(0,h+FLESH[1][j]*.86-between(P[j],P[j+1],a,b))**2
        return e
    best=None
    for st in (x0,np.array([10,60,55,35,30.]),np.array([45,35,20,20,40.]),np.array([0,55,60,10,20.])):
        o=minimize(E,st,method='Nelder-Mead',options=dict(maxiter=3000,xatol=.05,fatol=1e-4)); best=o if best is None or o.fun<best.fun else best
    return np.clip(best.x,lo,hi),float(best.fun)
