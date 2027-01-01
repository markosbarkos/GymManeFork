import json,sys,glob
from PIL import Image
def track(f,key):
    j=json.load(open(f)); return j['step'],[(i,d[key]) for i,d in enumerate(j['D']) if d.get('on') and d.get(key)]
def check(name):
    f=f'lab/{name}.json'; bad=0
    for key in('card',):
        s,T=track(f,key); N=['x','y','width','height','opacity']
        for c in range(5):
            v=[t[1][c] for t in T]; see=[t[1][4]>.02 for t in T]
            d=[v[i+1]-v[i] for i in range(len(v)-1)]; a=[(abs(d[i+1]-d[i]),i+1) for i in range(len(d)-1) if see[i] and see[i+1] and see[i+2]]
            if not a: continue
            m,i=max(a); lim=.12 if c==4 else 2.0*(s/8.33)**2
            flag='JUMP' if m>lim else 'ok'; bad+=m>lim
            print(f'{name:8}{key:5}{N[c]:8} biggest kink {m:6.3f} at {T[i][0]*s:5.0f} ms  biggest step {max(abs(x) for x,q in zip(d,see) if q):6.2f}  {flag}')
    j=json.load(open(f)); s=j['step']; L=[d for d in j['D'] if d['on']]
    for key in('tint','icon'):
        v=[d.get(key,0) for d in L]; d=[v[i+1]-v[i] for i in range(len(v)-1)]; a=max((abs(d[i+1]-d[i]),i) for i in range(len(d)-1)); bad+=a[0]>.12; print(f'{name:8}{key:13} biggest kink {a[0]:6.3f} at {a[1]*s:5.0f} ms',' JUMP' if a[0]>.12 else ' ok')
    for n_,c in (('x',0),('width',2),('height',3)):
        v=[d['card'][c] for d in L if d.get('card')]; ac=[v[i+2]-2*v[i+1]+v[i] for i in range(len(v)-2)]; jk=max((abs(ac[i+1]-ac[i]),i) for i in range(len(ac)-1)); lim=.45*(s/8.33)**3; bad+=jk[0]>lim; print(f'{name:8}jolt in {n_:7} {jk[0]:.2f} at {(jk[1]+1)*s:.0f} ms', 'JOLT' if jk[0]>lim else ' ok')
    S=[d['way'] for d in L if d.get('way')]; import math
    Z=[d['size'] for d in L if d.get('way')]; e=[d['e'] for d in L if d.get('way')]; n=next(i for i,x in enumerate(S) if x[2]>=.985); print(f'{name:8}dot: grows to {max(Z[n:]):.1f} px, smallest {min(Z[n:]):.1f}, ends at {Z[-1]:.2f}; wobble {min(e[n:]):+.2f} to {max(e[n:]):+.2f}, ends at {e[-1]:+.3f}'); ke=max(abs(e[i+2]-2*e[i+1]+e[i]) for i in range(len(e)-2)); print(f'{name:8}wobble biggest kink {ke:.4f}')
    k=next(i for i,x in enumerate(S) if x[2]>=1); top=max(range(k,len(S)),key=lambda i:S[i][2]); X,Y=S[-1][:2]
    come=math.degrees(math.atan2(-(S[k][1]-S[k-6][1]),S[k][0]-S[k-6][0])); past=math.degrees(math.atan2(-(S[top][1]-S[k][1]),S[top][0]-S[k][0]))
    print(f'{name:8}arrives at {k*s:.0f} ms going {come:.0f} degrees up, swings on at {past:.0f} degrees, {math.hypot(S[top][0]-X,S[top][1]-Y):.1f} px too far; right edge at most {max(d["card"][0]+d["card"][2]/2 for d in L if d.get("card")):.0f} of 390 px'); bad+=abs(come-past)>12
    import re; G=[]; A=[]
    for x in sorted(glob.glob(f'lab/{name}/*.png')):
        n=int(x[-7:-4]); d=j['D'][n]
        if not d.get('even') or not d.get('card') or d['card'][4]<.9: continue
        want=tuple(map(int,re.findall(r'\d+',d['body']))); X,Y,w,h=d['card'][:4]; im=Image.open(x).convert('RGB'); b=im.crop((int((X-w/2-20)*2)-4,max(0,int((Y-h/2)*2)-4),int((X+w/2-20)*2)+4,int((Y+h/2)*2)+4)).tobytes()
        seen=sum(1 for i in range(0,len(b),3) if max(b[i:i+3])-min(b[i:i+3])>50)/4; hh=min(w,h); full=max(1,(w-hh)*h+3.1416*hh*hh/4); G.append(seen/full); A.append(n*s)
    bad_=[(round(A[i]),round(G[i],2)) for i in range(len(G)) if not .78<G[i]<(1.9 if L[int(A[i]/s)].get('mixed') else 1.3) and A[i]>150]; print(f'{name:8}shape in the pictures against the numbers: lowest {min(G):.2f}, highest {max(G):.2f}',bad_[:8]); bad+=len(bad_)
    F=sorted(glob.glob(f'lab/{name}/*.png')); P=[Image.open(x).convert('RGB').resize((175,48)) for x in F]; E=[sum(abs(p-q) for p,q in zip(x.tobytes(),y.tobytes()))/1000 for x,y in zip(P,P[1:])]
    K=sorted(((E[i]/max(1,(E[i-1]+E[i+1])/2),i) for i in range(1,len(E)-1) if E[i]>6),reverse=True)[:3]
    print(name,'pictures: change that stands out from its neighbours',[(round(r,2),F[i+1][-7:-4]) for r,i in K]); return bad
for n in sys.argv[1:]: print('problems',check(n)); print()
