from props import *
from math import radians as rad,cos,sin,pi
I3=np.eye(3)
def Rx(a): c,s=cos(rad(a)),sin(rad(a)); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def Ry(a): c,s=cos(rad(a)),sin(rad(a)); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def Rz(a): c,s=cos(rad(a)),sin(rad(a)); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def at(o,t=(0,0,0),R=I3): return Solid().join(o,R,t)
PAD,FRAME,STEEL,IRON=88,66,122,72
def padbox(w,l,th=.065,cell=.075): return box((-w/2,-th,-l/2),(w/2,0,l/2),PAD,cell)      # top at y=0, centred
def slab(Q,y0,y1,tone=PAD):
    """a flat piece with the outline Q (x,z points, going round), from y0 up to y1"""
    Q=np.asarray(Q,float); n=len(Q); s=Solid(); c=Q.mean(0); ar=.5*sum(Q[i][0]*Q[(i+1)%n][1]-Q[(i+1)%n][0]*Q[i][1] for i in range(n)); Q=Q if ar<0 else Q[::-1]; e=np.roll(Q,-1,0)-Q; m=np.stack([-e[:,1],e[:,0]],1); m/=np.maximum(1e-9,np.linalg.norm(m,axis=1,keepdims=True)); m=m*np.sign(((Q-c)*m).sum(1).mean()); vn=m+np.roll(m,1,0); vn/=np.linalg.norm(vn,axis=1,keepdims=True); N3=np.stack([vn[:,0],vn[:,0]*0,vn[:,1]],1)
    for y,k in((y1,1.),(y0,-1.)):
        V=np.vstack([np.stack([Q[:,0],np.full(n,y),Q[:,1]],1),[[c[0],y,c[1]]]]); T=np.array([(i,(i+1)%n,n) for i in range(n)]); g=np.cross(V[T[0,1]]-V[T[0,0]],V[T[0,2]]-V[T[0,0]])[1]; T=T if g*k>0 else T[:,::-1]; s.add(V,T,np.tile([0,k,0],(n+1,1)),tone); P=np.vstack([V[:n],V[:1]]); s.L.append((P,np.tile([0.,k,0],(n+1,1)),np.vstack([N3,N3[:1]]),1.))
    V=np.vstack([np.stack([Q[:,0],np.full(n,y0),Q[:,1]],1),np.stack([Q[:,0],np.full(n,y1),Q[:,1]],1)]); T=np.array([t for i in range(n) for t in((i,(i+1)%n,n+i),((i+1)%n,n+(i+1)%n,n+i))]); g=np.cross(V[T[0,1]]-V[T[0,0]],V[T[0,2]]-V[T[0,0]])@N3[0]; s.add(V,T if g>0 else T[:,::-1],np.vstack([N3,N3]),tone); return s
def saddle(y,z=-.17,w=.082,h=.032):
    """a bicycle saddle, wide at the back and narrow between the thighs; its top at y"""
    half=[(0,-.135),(.040,-.133),(.066,-.122),(.078,-.100),(1.,-.075),(.92,-.045),(.70,-.015),(.45,.015),(.30,.050),(.235,.090),(.21,.130),(.13,.148),(0,.153)]; R_=[(x*w if x>.2 and i>3 else x,dz) for i,(x,dz) in enumerate(half)]; R_[11]=(.012,.148); Q=[(x,z+d) for x,d in R_]+[(-x,z+d) for x,d in R_[-2:0:-1]]; return slab(Q,y-h,y)
def leg4(x,z0,z1,h,t=.022): return many(*[rod((sx*x,0,z),(sx*x*.8,h,z*.9+(z0+z1)*.05),t*.6,FRAME,7,.12) for sx in(-1,1) for z in(z0,z1)])
# ---- benches, tops at .445
BH=.445
def feet(z,w=.13): return box((-w,0,z-.03),(w,.045,z+.03),FRAME,.13)
def post(z,h,z2=None,x=0): return rod((x,.04,z),(x,h,z if z2 is None else z2),.024,FRAME,8,.09,caps=False)
def bench_flat(l=1.24): return many(at(padbox(.28,l),(0,BH,0)),feet(-l*.38),feet(l*.38),post(-l*.38,BH-.06),post(l*.38,BH-.06))
def bench_inc(a,back=.82,seat=.36,sa=8):
    """hinge at z=0; back goes up toward -z"""
    b=at(padbox(.28,back),(0,0,-back/2)); s=at(padbox(.30,seat),(0,0,seat/2+.01)); h=BH
    return many(at(b,(0,h,0),Rx(a)),at(s,(0,h,0),Rx(-sa)),feet(-.55),feet(.36),post(-.52,h+sin(rad(a))*back*.55-.06,-cos(rad(a))*back*.55),post(.34,h-.05,.18),box((-.03,.0,-.55),(.03,.045,.36),FRAME,.13))
def bench_dec(a=15,l=1.18):
    """head end (-z) low, knees over rollers at +z"""
    c=at(padbox(.28,l),(0,0,0)); h=.50; R=Rx(-a); e=R@np.array([0,0,l/2])+[0,h,0]
    return many(at(c,(0,h,0),R),feet(-.46),feet(.48),post(-.46,h-.06-sin(rad(a))*.46),post(.48,h-.06+sin(rad(a))*.46),rod((0,h+.06,.50),(0,.86,.60),.02,FRAME,7),rod((-.25,.722,.590),(.25,.722,.590),.042,PAD,10),rod((0,.86,.60),(0,.885,.90),.018,FRAME,7),rod((-.25,.885,.895),(.25,.885,.895),.042,PAD,10))
def preacher(a=52,h=.98,z=.36,seat=True):
    """arm pad leaning away from the lifter; lifter sits at z=0 facing +z"""
    p=at(padbox(.56,.34),(0,h,z),Rx(a)); s=[at(padbox(.32,.30),(0,.46,-.02)),post(-.02,.40),feet(-.02,.16)] if seat else []
    return many(p,rod((0,.04,z+.10),(0,h-.09,z+.02),.026,FRAME,8,.1),feet(z+.10,.2),box((-.03,0,-.02),(.03,.045,z+.10),FRAME,.13),*s)
def chair():
    s=many(box((-.21,.42,-.21),(.21,.455,.21),PAD,.08)); 
    for x in(-1,1):
        s.join(rod((x*.19,0,.19),(x*.185,.42,.185),.014,FRAME,7,.12)); s.join(rod((x*.19,0,-.21),(x*.19,.90,-.23),.014,FRAME,7,.1))
    s.join(box((-.20,.66,-.245),(.20,.88,-.222),PAD,.08)); return s
def crate(w=.50,h=.45,d=.40): return box((-w/2,0,-d/2),(w/2,h,d/2),62,.09)
def step(w=.62,h=.14,d=.34): return box((-w/2,0,-d/2),(w/2,h,d/2),62,.09)
def wall(z,w=1.2,h=2.1,side=-1): return box((-w/2,0,z-.03),(w/2,h,z+.03),46,.12,skip=())
def pullbar(w=.8,r=.016): return rod((-w,0,0),(w,0,0),r,STEEL,8,.045)
def rack(y=2.28,w=.66,z=0): return many(pullbar(w+.06),*[rod((x*w,-y,0),(x*w,.02,0),.024,FRAME,8,.1) for x in(-1,1)],*[box((x*w-.03,-y,-.32),(x*w+.03,-y+.045,.32),FRAME,.13) for x in(-1,1)])
def dipbars(y=1.28,x=.27,l=.62): return many(*[tube([(s*x,0,-l/2),(s*x,0,l/2)],.018,STEEL,8) if 0 else rod((s*x,y,-l/2),(s*x,y,l/2),.018,STEEL,8,.045) for s in(-1,1)],*[rod((s*x,0.03,z),(s*x,y,z),.018,FRAME,7,.09,caps=False) for s in(-1,1) for z in(-l/2+.02,l/2-.02)],*[box((s*x-.03,0,-l/2-.05),(s*x+.03,.035,l/2+.05),FRAME,.13) for s in(-1,1)])
def paral(h=.12,x=.24,l=.34): return many(*[rod((s*x,h,-l/2),(s*x,h,l/2),.018,STEEL,8,.045) for s in(-1,1)],*[rod((s*x,.01,z),(s*x,h,z),.014,FRAME,7,.06) for s in(-1,1) for z in(-l/2+.03,l/2-.03)],*[rod((s*x-.09,.012,z),(s*x+.09,.012,z),.012,FRAME,6,.06) for s in(-1,1) for z in(-l/2+.03,l/2-.03)])
def ring(R=.094,r=.0165,n=22): return tube([(0,R*sin(2*pi*k/n)-R,R*cos(2*pi*k/n)) for k in range(n+1)] if 0 else [(R*cos(2*pi*k/n),R*sin(2*pi*k/n),0) for k in range(n+1)],r,118,6)
# ---- weights in the hand
def ezbar(R=.17):
    p=[(-.365,0,0),(-.34,0,0),(-.29,0,0),(-.20,-.035,0),(-.115,.012,0),(-.05,-.012,0),(0,-.012,0),(.05,-.012,0),(.115,.012,0),(.20,-.035,0),(.29,0,0),(.34,0,0),(.365,0,0)]
    P=np.array(p); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; t=np.linspace(0,d[-1],46); Q=np.stack([np.interp(t,d,P[:,k]) for k in range(3)],1); s=many(tube(Q,.0145,128,8))
    for x in(-1,1): s.join(disc((x*.40,0,0),(1,0,0),R,.036,IRON,28,rings=(.78,.34))); s.join(rod((x*.36,0,0),(x*.62,0,0),.023,124,10))
    return s
def straightbar(R=.17,L=.62): return many(rod((-.405,0,0),(.405,0,0),.0145,128,8,.045),*[disc((x*.44,0,0),(1,0,0),R,.036,IRON,28,rings=(.78,.34)) for x in(-1,1)],*[rod((x*.40,0,0),(x*L,0,0),.023,124,10) for x in(-1,1)])
def kettlebell(R=.098):
    """handle centre at 0, bell below"""
    b=ball((0,-.165,0),R,IRON,20,13); h=[(-.052,-.085,0),(-.066,-.045,0),(-.060,-.012,0),(-.030,0,0),(.030,0,0),(.060,-.012,0),(.066,-.045,0),(.052,-.085,0)]
    P=np.array(h); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; t=np.linspace(0,d[-1],22); from scipy.interpolate import PchipInterpolator as Pc
    return many(b,tube(np.stack([Pc(d,P[:,k])(t) for k in range(3)],1),.0155,IRON+8,8))
def plate(R=.215,h=.042): return disc((0,0,0),(1,0,0),R,h,IRON,32,rings=(.80,.34))
def trapbar(R=.215):
    s=many(*[tube(np.array([(x*.95,0,0),(x*.62,0,0),(x*.36,0,.34),(0,0,.34)]) if 0 else np.linspace((x*.60,0,0),(x*.34,0,z*.36),9),.0155,STEEL,7) for x in(-1,1) for z in(-1,1)],*[rod((-.34,0,z*.36),(.34,0,z*.36),.0155,STEEL,7) for z in(-1,1)],*[rod((x*.34,.0,-.36),(x*.34,.0,.36),.0155,STEEL,7) for x in(-1,1)])
    for x in(-1,1): s.join(rod((x*.60,0,0),(x*1.0,0,0),.022,124,9)); s.join(disc((x*.70,0,0),(1,0,0),R,.042,IRON,30,rings=(.8,.34)))
    return s
def lever(L=2.05,R=.19):
    """landmine bar: pivot at 0, runs along +z, plate near the end"""
    return many(rod((0,0,0),(0,0,L-.295),.0165,STEEL,8,.05),disc((0,0,L-.24),(0,0,1),R,.042,IRON,28,rings=(.8,.34)),rod((0,0,L-.30),(0,0,L),.024,124,9))
def handleV(): return many(rod((-.115,0,0),(0,.075,0),.016,STEEL,8,.03),rod((.115,0,0),(0,.075,0),.016,STEEL,8,.03))
def grip1(): return rod((-.065,0,0),(.065,0,0),.0165,96,8,.03)
def latbar(w=.50):
    P=np.array([(-w-.06,-.09,0),(-w+.06,0,0),(w-.06,0,0),(w+.06,-.09,0)]); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; t=np.linspace(0,d[-1],30); return tube(np.stack([np.interp(t,d,P[:,k]) for k in range(3)],1),.0145,STEEL,8)
def shortbar(w=.24): return rod((-w,0,0),(w,0,0),.0145,STEEL,8,.04)
def pulley(): return disc((0,0,0),(1,0,0),.050,.030,96,20,rings=(.38,))
def stack(w,y=.10,n=8,step=.058,d=.021):
    """weight stack between two posts: one line between the plates, from post to post. What hides the things behind it is a sheet that only counts from the front, so it never covers the posts"""
    s=Solid(); h=y+n*step; a=w-.045
    for z in(-1,1):
        V=np.array([(-a,y,-z*d),(a,y,-z*d),(a,h,-z*d),(-a,h,-z*d)],float); T=np.array([(0,1,2),(0,2,3)]) if z>0 else np.array([(0,2,1),(0,3,2)]); s.add(V,T,np.tile((0.,0.,z),(4,1)),IRON)
        for k in range(n+1): s.edge(np.linspace((-w,y+k*step,-z*.012),(w,y+k*step,-z*.012),5),(0,0,z),(0,0,z) if 0<k<n else (0,0,0))
    return s
def column(h=2.18,w=.20,d=.10): return many(*[rod((x*w,.03,0),(x*w,h,0),.019,FRAME,8,.1) for x in(-1,1)],box((-w-.03,h,-d),(w+.03,h+.05,d),FRAME,.12),box((-w-.05,0,-.22),(w+.05,.045,.22),FRAME,.13),stack(w))
def wheel(r=.10,w=.045): return many(disc((0,0,0),(1,0,0),r,w,IRON,24,rings=(.55,)),rod((-.17,0,0),(.17,0,0),.014,STEEL,8,.03))
def bigball(r=.33): return ball((0,0,0),r,82,30,20)
def gripper(): return many(rod((0,-.06,0),(0,.06,0),.013,96,8,.03))
