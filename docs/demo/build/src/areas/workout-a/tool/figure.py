"""Makes ../00-figure-made.js again: the drawing engine of the app as JavaScript, with the moves of the demo.
1. an empty Dart package "fig": lib/ = figure_data.dart and figure_engine.dart of the app (lib/figure), bin/main.dart = figure.dart
2. dart compile js -O4 --no-source-maps -o fig.js bin/main.dart
3. python3 figure.py there: writes all.b64 (body, things and moves, smaller and zipped)
4. 00-figure-made.js = const FIGDATA = '<all.b64>'; const figStart = () => { <fig.js> };"""
# only the moves of the demo and the things they need, gzip + base64
import struct,json,gzip,base64,sys
A='/home/user/wt12/demo/assets/figure/'; M=open(A+'moves.bin','rb').read(); G=open(A+'gear.bin','rb').read(); B=open(A+'body.bin','rb').read()
art={x['id']:x['art'] for x in json.load(open('/opt/sdk/run5/moves-all.json')) if x['has']}
ids=[x[0] for x in json.load(open('/opt/sdk/run5/demo/src/data/moves.json'))]+['6YUfHPL','72BC5Za','bodyweight-single-leg-deadlift']
missing=[i for i in ids if i not in art]; print('no drawing',missing); ids=[i for i in dict.fromkeys(ids) if i in art]
J=struct.unpack_from('<HHHH',B,4)[2]; n,base=struct.unpack_from('<HI',M,4); p=10; S={}
for _ in range(n):
    l=M[p]; nm=M[p+1:p+1+l].decode(); p+=1+l; S[nm]=base+struct.unpack_from('<I',M,p)[0]; p+=4
ends=sorted(S.values())+[len(M)]
gn=struct.unpack_from('<H',G,4)[0]; gp=6; GS=[]
for _ in range(gn):
    s=gp; nv,nt,nl=struct.unpack_from('<HHH',G,gp); gp+=6+nv*12+nt*6
    for k in range(nl):
        np,kd=G[gp],G[gp+1]; gp+=2+np*6+(np if kd&1 else 1)*12
    GS.append((s,gp))
import numpy as np_
def rnd(b,step):
    a=np_.frombuffer(bytes(b),'<i2').astype(int); return (np_.round(a/step)*step).clip(-32768,32767).astype('<i2').tobytes()
use={}; out={}
for i in ids:
    s=S[art[i]]; e=ends[ends.index(s)+1]; d=bytearray(M[s:e]); kind,keys,np,nw=d[0],d[1],d[2],d[3]; at=4+52; fl,sp=d[at],d[at+1]; at+=2
    at+=(1 if fl&1 else keys)*6+(1 if fl&2 else keys)*8; nb=(J+7)>>3; bits=d[at:at+nb]; at+=nb; few=None
    if sp: few=d[at:at+nb]; at+=nb
    loop=kind&3==1; some=keys//4 if loop else (keys-1)//4+1
    for j in range(1,J):
        thin=few is not None and few[j>>3]>>(j&7)&1; w=6*(some if thin else keys if bits[j>>3]>>(j&7)&1 else 1); d[at:at+w]=rnd(d[at:at+w],12); at+=w
    for _ in range(np):
        g,fx=struct.unpack_from('<HB',d,at); g2=use.setdefault(g,len(use)); struct.pack_into('<H',d,at,g2); at+=4+(1 if fx&1 else keys)*8+(1 if fx&2 else keys)*6
    for _ in range(nw):
        nn,one=d[at+2],d[at+3]; at+=4+(1 if one else keys)*nn*6
    assert at<=len(d)<=at+3,(i,at,len(d)); out[i]=bytes(d)
import numpy as np_
def rnd(b,step):
    a=np_.frombuffer(bytes(b),'<i2').astype(int); return (np_.round(a/step)*step).clip(-32768,32767).astype('<i2').tobytes()
def soft(s,e):
    d=bytearray(G[s:e]); nv,nt,nl=struct.unpack_from('<HHH',d,0); a=6
    d[a:a+nv*6]=rnd(d[a:a+nv*6],8); a+=nv*6; d[a:a+nv*6]=rnd(d[a:a+nv*6],500); a+=nv*6+nt*6
    for k in range(nl):
        q,kd=d[a],d[a+1]; a+=2; d[a:a+q*6]=rnd(d[a:a+q*6],4); a+=q*6; w=(q if kd&1 else 1)*12; d[a:a+w]=rnd(d[a:a+w],500); a+=w
    return bytes(d)
g=G[:4]+struct.pack('<H',len(use))+b''.join(soft(*GS[x]) for x in use)
head=b''; off=0; body=b''
for i,d in out.items(): head+=bytes([len(i)])+i.encode()+struct.pack('<I',off); off+=len(d); body+=d
m=M[:4]+struct.pack('<HI',len(out),10+len(head))+head+body
al=struct.pack('<III',len(B),len(g),len(m))+B+g+m; z=gzip.compress(al,9); print(len(out),'moves',len(use),'things',len(B),len(g),len(m),'zip',len(z)); open('all.bin','wb').write(al); open('all.b64','w').write(base64.b64encode(z).decode())
