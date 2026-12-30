"""patch.py slug ... : puts solved movements (baked/<slug>.pkl) into assets/figure and leaves every other movement exactly as it is
patch.py -remove slug ... : takes movements out"""
import sys,os,io,contextlib,struct
from here import HERE,APP
A=os.environ.get('ASSETS',APP+'/assets/figure')
def pieces(b):
    """the gear file, one piece after the other"""
    assert b[:4]==b'GMG1'; n,=struct.unpack_from('<H',b,4); at=6; out=[]
    for _ in range(n):
        a=at; nv,nt,nl=struct.unpack_from('<HHH',b,at); at+=6+nv*6*2+nt*6
        for _ in range(nl): k,flag=struct.unpack_from('<BB',b,at); at+=2+k*6+2*6*(k if flag&1 else 1)
        out.append(b[a:at])
    assert at==len(b); return out
def movements(b):
    """the file with the movements: {slug: bytes}"""
    assert b[:4]==b'GMM1'; n,base=struct.unpack_from('<HI',b,4); at=10; T=[]
    for _ in range(n): k=b[at]; T.append((b[at+1:at+1+k].decode(),struct.unpack_from('<I',b,at+1+k)[0])); at+=5+k
    ends=[p for _,p in T[1:]]+[len(b)-base]; return {s:b[base+p:base+e] for (s,p),e in zip(T,ends)}
def joined(M):
    tab=bytearray(); body=bytearray()
    for s in sorted(M): m=M[s]; tab+=struct.pack('<B',len(s))+s.encode()+struct.pack('<I',len(body)); body+=m+(b'\0' if len(m)%2 else b'')
    base=10+len(tab); base+=base%2; out=b'GMM1'+struct.pack('<HI',len(M),base)+bytes(tab); return out+b'\0'*(base-len(out))+bytes(body)
if __name__=='__main__':
    G=pieces(open(A+'/gear.bin','rb').read()); M=movements(open(A+'/moves.bin','rb').read()); was=dict(M),len(G); L=sys.argv[1:]
    if L[:1]==['-remove']:
        for s in L[1:]: del M[s]
    else:
        with contextlib.redirect_stdout(io.StringIO()): import pack as PK, draw
        at={g:i for i,g in enumerate(G)}
        def meshid(m):
            PK.GL[:]=[m]; b=PK.gear()[6:]
            if b not in at: at[b]=len(G); G.append(b)
            return at[b]
        PK.meshid=meshid
        for s in L: _,r=PK.frame(s); PK.FR={s:(r[1],r[2],r[4],r[5])}; m=PK.motion(draw.load(s)); M[s]=m+(b'\0' if len(m)%2 else b'')
    for f,b in (('gear',b'GMG1'+struct.pack('<H',len(G))+b''.join(G)),('moves',joined(M))):
        with open(f'{A}/{f}.bin.part','wb') as o: o.write(b)
        os.replace(f'{A}/{f}.bin.part',f'{A}/{f}.bin')
    new=[s for s in M if s not in was[0]]; gone=[s for s in was[0] if s not in M]; other=[s for s in M if s in was[0] and M[s]!=was[0][s]]
    print(len(M),'movements; new:',new,'; changed:',other,'; gone:',gone,'; new pieces of gear:',len(G)-was[1])
