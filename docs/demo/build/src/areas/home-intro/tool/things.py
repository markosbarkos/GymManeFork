"""The things of "What can you use?" and the three places, as line drawings of the app's own drawing engine.
Needs the drawing tool of the app (tool/figure: props.py, gear.py), numpy and scipy. Writes scenes.json for things.dart."""
import sys,json; sys.path.insert(0,'/home/user/wt12/demo/tool/figure')
import numpy as np, gear as G
from gear import *
J={}
def put(k,solid,yaw=-34,pitch=14,line=5): s=solid.done(); J[k]=dict(V=np.round(s.V,4).ravel().tolist(),N=np.round(s.N,3).ravel().tolist(),T=s.T.ravel().tolist(),L=[dict(p=np.round(P,4).ravel().tolist(),a=np.round(np.broadcast_to(a,P.shape),3).ravel().tolist(),b=np.round(np.broadcast_to(b,P.shape),3).ravel().tolist(),fine=bool(w<.9)) for P,a,b,w in s.L],yaw=yaw,pitch=pitch,line=line)
def roll(l=.6,r=.11,out=1.0,th=.02):
    """a mat, half rolled out"""
    s=many(box((-l/2,0,-out),(l/2,th,0),PAD,.1)); d=disc((0,r,0),(1,0,0),r,l,PAD,40,rings=(.72,.44,.2)); return s.join(d)
def table(w=1.3,d=.75,h=.74): return many(box((-w/2,h-.07,-d/2),(w/2,h,d/2),PAD,.1),*[box((x*(w/2-.09)-.045,0,z*(d/2-.09)-.045),(x*(w/2-.09)+.045,h-.07,z*(d/2-.09)+.045),FRAME,.12) for x in(-1,1) for z in(-1,1)])
def park(w=1.5):
    s=Solid()
    for i in range(3): s.join(box((-w/2,.43,-.2+i*.15),(w/2,.465,-.08+i*.15),PAD,.1))
    for i in range(3): s.join(box((-w/2,.55+i*.13,-.275-i*.03),(w/2,.65+i*.13,-.24-i*.03),PAD,.1))
    for x in(-1,1): s.join(box((x*.55-.035,0,-.28),(x*.55+.035,.43,-.2),FRAME,.1)); s.join(box((x*.55-.035,0,.14),(x*.55+.035,.43,.22),FRAME,.1)); s.join(box((x*.55-.03,.43,-.345),(x*.55+.03,.94,-.285),FRAME,.1))
    return s
def loop(w=.36,h=.14,r=.017,n=64): return tube(np.array([(w*cos(t)*(1+.12*cos(2*t)),.03+h*.35*sin(2*t)**2,h*1.5*sin(t)) for t in np.linspace(0,2*pi,n+1)]),r,100,8)
def grips():
    s=Solid()
    for x in(-1,1): s.join(rod((x*.018,0,0),(x*.06,-.115,0),.0125,100,10,.03))
    s.join(tube(np.array([(.020*cos(t),.022+.020*sin(t),-.016+.0055*t/pi*1.6) for t in np.linspace(-.35*pi,3.35*pi,70)]),.0032,100,6)); return s
def dumbs(): return many(at(G.dumbbell(.32,.07),(0,.07,0),Ry(18)),at(G.dumbbell(.32,.07),(.05,.07,.24),Ry(-8)))
def strapring(x): return many(at(ring(.105,.016),(x,0,0)),box((x-.018,.10,-.004),(x+.018,.95,.004),FRAME,.2))
def globe(r=.33):
    s=bigball(r)
    for a in(-52,-26,0,26,52):
        y=r*sin(rad(a)); q=r*cos(rad(a)); P=np.array([(q*cos(t),y,q*sin(t)) for t in np.linspace(0,2*pi,61)]); n=P/r; s.L.append((P*1.001,n,n,.6))
    return s
def tree(x=0,z=0,k=1.):
    s=many(rod((x,0,z),(x,1.15*k,z),.085*k,FRAME,10,.1,caps=False,r2=.06*k),rod((x,1.0*k,z),(x+.3*k,1.45*k,z),.04*k,FRAME,8,.1,caps=False))
    for a,b,c,r in((0,1.95,0,.48),(-.42,1.55,.05,.38),(.44,1.62,.05,.40),(.05,1.45,.22,.36)): s.join(ball((x+a*k,b*k,z+c*k),r*k,82,30,20))
    return s
def frame(x0,y0,z,w,h):
    s=many(box((x0,y0,z-.02),(x0+w,y0+h,z+.02),PAD,.1))
    for P in([(x0+w/2,y0,z+.021),(x0+w/2,y0+h,z+.021)],[(x0,y0+h/2,z+.021),(x0+w,y0+h/2,z+.021)]): s.edge(np.linspace(P[0],P[1],12),(0,0,1),(0,0,1))
    return s
def lamp(x,z): return many(disc((x,.015,z),(0,1,0),.15,.03,FRAME,28),rod((x,.03,z),(x,1.22,z),.011,FRAME,8,.1,caps=False),rod((x,1.16,z),(x,1.42,z),.20,PAD,28,.1,r2=.12))
put('mat',roll(),-52,24); put('dumb',dumbs(),-30,26); put('bar',rack(2.0,.62),-36,8); put('bigtable',table(),-34,16); put('pbench',park(),-34,14); put('bench',bench_flat(),-46,16); put('bench2',bench_inc(42),-58,10)
put('barbell',many(rod((-.62,0,0),(.62,0,0),.015,128,10,.05),*[disc((x*.66,0,0),(1,0,0),.215,.045,IRON,32,rings=(.78,.34)) for x in(-1,1)],*[disc((x*.72,0,0),(1,0,0),.17,.04,IRON,32,rings=(.78,.34)) for x in(-1,1)],*[rod((x*.62,0,0),(x*1.0,0,0),.024,124,12) for x in(-1,1)]),-44,18)
put('kettle',kettlebell(.11),-24,10); put('rings',many(strapring(-.24),strapring(.24)),-18,4); put('box',many(box((-.3,0,-.26),(.3,.5,.26),62,.09)),-36,20); put('ball',globe(),-20,24); put('plate',many(at(plate(),(0,0,0)),at(plate(.17,.04),(.10,-.045,.02))),-52,10)
put('ez',many(at(ezbar(.16))),-34,16); put('gripper',grips(),-16,6); put('band',loop(),-20,34); put('tbar',many(lever(1.7,.24),box((-.10,-.05,-.10),(.10,.02,.10),FRAME,.1)),-62,14)
# the three places
put('home',many(at(roll(.50,.10,1.0),(-.42,0,.42),Ry(62)),at(chair(),(.62,0,-.15),Ry(-34)),at(G.dumbbell(.34,.085),(.30,.085,.62),Ry(28)),at(G.dumbbell(.34,.085),(.66,.085,.66),Ry(8)),frame(-.62,.62,-.75,.86,.72),lamp(-1.0,-.35)),-14,13)
put('outdoors',many(at(park(1.25),(.28,0,.25),Ry(-16)),tree(-.72,-.35,.86),at(rack(1.55,.42),(1.28,1.55,-.55),Ry(-28))),-10,10)
put('gym',many(at(many(rod((-.62,0,0),(.62,0,0),.016,128,10,.05),*[disc((x*.80,0,0),(1,0,0),.225,.05,IRON,36,rings=(.78,.34)) for x in(-1,1)],*[disc((x*.87,0,0),(1,0,0),.18,.04,IRON,36,rings=(.78,.34)) for x in(-1,1)],*[rod((x*.62,0,0),(x*1.08,0,0),.025,124,12) for x in(-1,1)]),(0,1.10,-.34)),*[box((x*.56-.03,0,-.45),(x*.56+.03,1.32,-.39),FRAME,.12) for x in(-1,1)],*[box((x*.56-.03,0,-.66),(x*.56+.03,.05,-.1),FRAME,.12) for x in(-1,1)],at(bench_flat(1.25),(0,0,.16)),at(kettlebell(.125),(.95,.29,.42)),at(kettlebell(.10),(1.24,.265,.20)),at(many(*[at(plate(r,.05),(x*.09,0,0)) for x,r in((0,.225),(1,.225),(2,.17))]),(-1.05,.225,.35),Ry(14))),-30,11)
json.dump(J,open(sys.argv[1] if len(sys.argv)>1 else 'scenes.json','w'))
