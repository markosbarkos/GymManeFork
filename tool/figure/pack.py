"""packs the body, the gear and every movement into three small files: pack.py [out dir]"""
import sys,os,io,contextlib,pickle,hashlib,struct; from here import HERE,TMP
with contextlib.redirect_stdout(io.StringIO()): from stage import *; from model import names,parent
from solve import R_of
import draw, tempo
OUT=sys.argv[1] if len(sys.argv)>1 else HERE+'/../../assets/figure'
par=np.array(parent,int); NB=len(par); J=rig.J; REST=rig.rest; SC=10000.
OFF=np.array([J[i]-J[p] if p>=0 else J[i]*0 for i,p in enumerate(par)])
for sd in 'LR':
    for a,b in (('tk','th'),('cb','ca'),('ua','sh'),('fb','fa')): OFF[IX[a+sd]]=0
    for c,p,b in (('ca','tk','th'),('ft','cb','ca'),('fa','ua','sh'),('hd','fb','fa'),('em','ua','sh'),('wm','fb','fa'),('km','tk','th')): OFF[IX[c+sd]]=J[IX[c+sd]]-J[IX[b+sd]]
def i16(x,s=SC):
    v=np.round(np.asarray(x,float)*s); assert np.abs(v).max(initial=0)<32767,np.abs(v).max()/s; return v.astype('<i2').tobytes()
_h=WW[:,[IX[n] for n in names if n[0]=='f' and n[1:3].isdigit()]].sum(1); _p=WW[:,[IX['hdL'],IX['hdR']]].sum(1); SOFT=np.clip(1-_h*.75-_p*.45,.2,1.); SOFT=np.where(np.char.startswith(np.array(pname)[pid],'ear'),.35,SOFT)
def body():
    b=bytearray(b'GMB1'); nv,nt=len(V),len(T); b+=struct.pack('<HHHH',nv,nt,NB,len(FE)); b+=np.asarray(par,'i1').tobytes(); b+=OFF.astype('<f4').tobytes(); b+=REST.astype('<f4').tobytes(); b+=i16(V,16000.)
    cnt=[];bi=[];bw=[]
    for w in WW: k=np.where(w>1e-4)[0]; x=w[k]/w[k].sum(); q=np.floor(x*65535+.5).astype(int); q[np.argmax(q)]+=65535-q.sum(); cnt.append(len(k)); bi+=k.tolist(); bw+=q.tolist()
    if len(b)%2: b+=b'\0'
    b+=struct.pack('<I',len(bi)); b+=np.array(cnt,'u1').tobytes(); b+=np.array(bi,'u1').tobytes()
    if len(b)%2: b+=b'\0'
    b+=np.array(bw,'<u2').tobytes(); b+=T.astype('<u2').tobytes(); b+=np.round(BON*1000).astype('u1').tobytes(); b+=np.round(SOFT*255).astype('u1').tobytes()
    if len(b)%2: b+=b'\0'
    rig.skin(V,N,WW,np.stack([np.eye(3)]*NB),REST)
    b+=struct.pack('<H',len(rig.fz))
    for m,low,j,a,c,u0,w0 in rig.fz: b+=struct.pack('<HBBBB',len(m),j,a,c,0); b+=np.asarray(u0,'<f4').tobytes(); b+=np.asarray(w0,'<f4').tobytes(); b+=(m.astype('<u2')|(low.astype('<u2')<<15)).astype('<u2').tobytes()
    for f in FE: n=len(f['t']); b+=struct.pack('<BB',n,(1 if f.get('crease') else 0)|(2 if f.get('fine') else 0)); b+=f['t'].astype('<u2').tobytes(); b+=np.round(f['u']*30000).astype('<i2').tobytes(); b+=np.round(np.broadcast_to(np.asarray(f['w'],float),(n,))*8000).astype('<u2').tobytes()
    return bytes(b)
GM={};GL=[]
def meshid(m):
    h=hashlib.md5(np.round(m.V,4).astype(np.float32).tobytes()+m.T.astype(np.int32).tobytes()+np.round(np.concatenate([l[0].ravel() for l in m.L] or [np.zeros(1)]),4).astype(np.float32).tobytes()).hexdigest()
    if h not in GM: GM[h]=len(GL); GL.append(m)
    return GM[h]
def gear():
    b=bytearray(b'GMG1'); b+=struct.pack('<H',len(GL))
    for m in GL:
        b+=struct.pack('<HHH',len(m.V),len(m.T),len(m.L)); b+=i16(m.V); n=m.N/np.maximum(1e-9,np.linalg.norm(m.N,axis=1,keepdims=True)); b+=i16(n,30000.); b+=m.T.astype('<u2').tobytes()
        for P_,a,c,k in m.L:
            per=np.ndim(a)==2 and not (np.allclose(a,a[0]) and np.allclose(c,c[0])); b+=struct.pack('<BB',len(P_),(1 if per else 0)|(2 if k<.9 else 0)); b+=i16(P_)
            A=np.broadcast_to(a,P_.shape) if per else np.broadcast_to(a,P_.shape)[:1]; C=np.broadcast_to(c,P_.shape) if per else np.broadcast_to(c,P_.shape)[:1]; b+=i16(A,30000.); b+=i16(C,30000.)
    return bytes(b)
def qmul(a,b): w1,x1,y1,z1=a.T; w2,x2,y2,z2=b.T; return np.stack([w1*w2-x1*x2-y1*y2-z1*z2,w1*x2+x1*w2+y1*z2-z1*y2,w1*y2-x1*z2+y1*w2+z1*x2,w1*z2+x1*y2-y1*x2+z1*w2],1)
def conj(q): return q*np.array([1,-1,-1,-1])
def tubepts(P_):
    """extra points on every straight piece, the same number all the time"""
    L_=np.linalg.norm(np.diff(P_,axis=1),axis=2).max(0); n=np.maximum(1,np.ceil(L_/.06).astype(int)); out=[P_[:,:1]]
    for i,k in enumerate(n): t=np.arange(1,k+1)/k; out.append(P_[:,i:i+1]+(P_[:,i+1:i+2]-P_[:,i:i+1])*t[None,:,None])
    return np.concatenate(out,1)
ERR=[0,0]; BAKED=os.environ.get('BAKED',HERE+'/baked')
FC=TMP+'/frames_try.pkl' if 'BAKED' in os.environ else TMP+'/frames.pkl' if not os.environ.get('VIEW') else TMP+'/frames_'+os.environ['VIEW'].replace(',','_')+'.pkl'
def frame(n):
    """the frame of the whole movement and the one of its still picture"""
    t=os.path.getmtime(f'{BAKED}/{n}.pkl'); o=KEPT.get(n); d=None
    if o and o[0]==t: a,b=o[1:3]
    else: d=draw.load(n); a,b=draw.box(d)
    md=o[6] if o and o[0]==t else d['mode']; stl=tempo.of(n,md)[1]
    if o and o[0]==t and o[3]==stl: p,q=o[4:6]
    else: d=d or draw.load(n); p,q=draw.box(d,stl)
    return n,(t,a,b,stl,p,q,md)
KEPT=pickle.load(open(FC,'rb')) if os.path.exists(FC) else {}
import lift as LF
SLOW=set('negative-pull-up negative-push-up negative-dip eccentric-pistol-squat nordic-hamstring-curl banded-nordic-curl'.split())      # the way down takes nearly twice as long
SEEN=[]
def spread(C,K,loop):
    """a turn kept at every fourth key, filled in again exactly as the app does it"""
    n=len(C); o=np.zeros((K,4)); ix=lambda i:i%n if loop else min(n-1,max(0,i))
    for i in range(K):
        a,f=i//4,(i%4)/4; f2,f3=f*f,f*f*f; w=(-.5*f+f2-.5*f3,1-2.5*f2+1.5*f3,.5*f+2*f2-1.5*f3,-.5*f2+.5*f3); o[i]=sum(k*C[ix(a+m)] for k,m in zip(w,(-1,0,1,2)))
    return o/np.linalg.norm(o,axis=1,keepdims=True)
FING=[j for j,x in enumerate(rig.n) if x[0]=='f' and x[1:3].isdigit()]
def motion(d):
    b=bytearray(); K=len(d['U']); lo,hi,pl,ph=FR[d['slug']]; md={'rep':0,'loop':1,'hold':2}[d['mode']]; way=LF.lift(d)[0]; md+=4*(0 if way==0 else (3 if d['slug'] in SLOW else 1) if way>0 else (4 if d['slug'] in SLOW else 2)); sec,stl=tempo.of(d['slug'],d['mode']); b+=struct.pack('<BBBB',md,K,len(d['gear']),len(d['wires'])); b+=struct.pack('<13f',*d['cam'],d['size'],lo[0],lo[1],hi[0],hi[1],sec,stl,pl[0],pl[1],ph[0],ph[1])
    Q=d['Q']; L_=np.zeros_like(Q); L_[:,0]=Q[:,0]
    for j in range(1,NB): q=qmul(conj(Q[:,par[j]]),Q[:,j]); s=np.sign(q[:,0]); s[s==0]=1; L_[:,j]=q*s[:,None]
    pc=np.ptp(d['X'][:,0],axis=0).max()<1e-4; rc=np.abs(Q[:,0]-Q[:1,0]).max()<1e-5; at_=len(b)+1; b+=struct.pack('<BB',(1 if pc else 0)|(2 if rc else 0),0); b+=i16(d['X'][:1,0] if pc else d['X'][:,0]); b+=i16(Q[:1,0] if rc else Q[:,0],32000.)
    var=[j for j in range(1,NB) if np.abs(L_[:,j]-L_[:1,j]).max()>2.5e-4]; bits=bytearray((NB+7)>>3)
    for j in var: bits[j>>3]|=1<<(j&7)
    b+=bits
    # fingers bend slowly: every fourth key is enough where nobody could tell
    loop=d['mode']=='loop'; few=set(); 
    if K%4==(0 if loop else 1):
        for j in FING:
            if j in var:
                v=np.round(L_[::4,j,1:]*32000)/32000; C=np.c_[np.sqrt(np.maximum(0,1-(v**2).sum(1))),v]; e=np.degrees(2*np.arccos(np.clip(np.abs((spread(C,K,loop)*L_[:,j]).sum(1)),0,1))).max()
                if e<.8: few.add(j)
    if few:
        b[at_]=1; bits=bytearray((NB+7)>>3)
        for j in few: bits[j>>3]|=1<<(j&7)
        b+=bits
    SEEN.append((len(few),len([j for j in var if j in FING])))
    for j in range(1,NB): b+=i16(L_[::4,j,1:] if j in few else L_[:,j,1:] if j in var else L_[:1,j,1:],32000.)
    for (_,R,t),m in zip(d['gear'],d['mesh']):
        q=np.stack([q_of(x) for x in R])
        for i in range(1,K):
            if (q[i]*q[i-1]).sum()<0: q[i]=-q[i]
        cr=np.abs(q-q[:1]).max()<1e-5; ct=np.ptp(t,axis=0).max()<1e-4; b+=struct.pack('<HBB',meshid(m),(1 if cr else 0)|(2 if ct else 0),0); b+=i16(q[:1] if cr else q,32000.); b+=i16(t[:1] if ct else t)
    for r,P_ in d['wires']:
        if r>.010: P_=tubepts(P_)
        cw=np.ptp(P_,axis=0).max()<1e-4; b+=struct.pack('<HBB',int(round(r*10000)),P_.shape[1],1 if cw else 0); b+=i16(P_[:1] if cw else P_)
    # how far the packed joints are from the solved ones
    if not os.environ.get('CHECK'): return bytes(b)
    X=np.zeros((K,NB,3))
    for i in range(K):
        qs=np.zeros((NB,4)); qs[0]=np.round(Q[i,0]*32000)/32000; qs[0]/=np.linalg.norm(qs[0]); X[i,0]=d['X'][i,0]
        for j in range(1,NB):
            v=np.round(L_[i if j in var else 0,j,1:]*32000)/32000; l=np.r_[np.sqrt(max(0,1-(v**2).sum())),v]; qs[j]=qmul(qs[par[j]][None],l[None])[0]; X[i,j]=X[i,par[j]]+R_of(qs[par[j]])@OFF[j]
        if i%8==0: ERR[0]=max(ERR[0],np.linalg.norm(X[i]-d['X'][i],axis=1).max())
    return bytes(b)
if __name__=='__main__':
    use=os.environ['USE'].split(',') if 'USE' in os.environ else [l.strip() for l in open(HERE+'/data/use.txt')] if os.path.exists(HERE+'/data/use.txt') else sorted(x[:-4] for x in os.listdir(BAKED)); use=sorted(set(use)); M=[]
    from multiprocessing import Pool
    with Pool(2) as p: KEPT.update(p.map(frame,use,chunksize=4))
    pickle.dump(KEPT,open(FC,'wb')); FR={n:(KEPT[n][1],KEPT[n][2],KEPT[n][4],KEPT[n][5]) for n in use}
    for n in use: M.append(motion(draw.load(n)))
    h=bytearray(b'GMM1')+struct.pack('<H',len(use)); p=0; tab=bytearray()
    for n,m in zip(use,M): tab+=struct.pack('<B',len(n))+n.encode()+struct.pack('<I',p); p+=len(m)+(len(m)%2)
    h+=struct.pack('<I',0); base=len(h)+len(tab); base+=base%2; h[6:10]=struct.pack('<I',base); out=h+tab
    if len(out)%2: out+=b'\0'
    for m in M: out+=m+(b'\0' if len(m)%2 else b'')
    B_,G_=body(),gear(); import zlib
    for n,x in (('body',B_),('gear',G_),('moves',bytes(out))): open(f'{OUT}/{n}.bin','wb').write(x); print(n,len(x)//1024,'KB, packed',len(zlib.compress(x,9))//1024,'KB')
    print('finger joints at every fourth key:',sum(a for a,_ in SEEN),'of',sum(b for _,b in SEEN)); print(len(use),'movements',len(GL),'meshes; joint error mm',round(ERR[0]*1000,3))
