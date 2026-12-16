exec(open('/home/claude/photos/cut.py').read().split("save('american-type-grape'")[0])
import onnxruntime as ort
S1=ort.InferenceSession('isnet-general-use.onnx',providers=['CPUExecutionProvider']); S2=ort.InferenceSession('u2net.onnx',providers=['CPUExecutionProvider'])
def isn(c):
    x=cv2.resize(c,(1024,1024)).astype(np.float32)/255-.5; y=S1.run(None,{S1.get_inputs()[0].name:x.transpose(2,0,1)[None].astype(np.float32)})[0][0,0]; y=(y-y.min())/(y.max()-y.min()); return cv2.resize(y,c.shape[1::-1])
def u2(c):
    x=cv2.resize(c,(320,320)).astype(np.float32); x=(x/x.max()-[.485,.456,.406])/[.229,.224,.225]; y=S2.run(None,{S2.get_inputs()[0].name:x.transpose(2,0,1)[None].astype(np.float32)})[0][0,0]; y=(y-y.min())/(y.max()-y.min()); return cv2.resize(y,c.shape[1::-1])
B={'american-type-grape':(5,5,270,245),'artichoke':(860,525,1120,762),'octopus':(5,525,270,762),'rice-cakes':(572,525,836,762),'cuttlefish':(860,265,1120,505),'smoked-salmon':(5,265,270,505),'serrano-ham':(290,5,695,245),'pate':(290,525,556,762)}

def put(k,a,lo=.35,hi=.75):
    a=np.clip((a-lo)/(hi-lo),0,1); n,p,st,_=cv2.connectedComponentsWithStats((a>.5).astype(np.uint8)); big=st[1:,4].max()
    ok=np.isin(p,[i for i in range(1,n) if st[i,4]>big*.02]).astype(np.uint8); ok=cv2.dilate(ok,np.ones((7,7),np.uint8)); a=a*ok
    c=crop(B[k]); s=(a>.97).astype(np.float32); w=cv2.GaussianBlur(s,(0,0),3)+1e-6; inner=np.dstack([cv2.GaussianBlur(c[...,j]*s,(0,0),3)/w for j in range(3)])
    e=(a<.97)&(w>.02); c=c.copy(); c[e]=inner[e].clip(0,255)
    sticker(np.dstack([c,(a*255).astype(np.uint8)])).save(f'cut/{k}.webp',quality=92,method=6)
for k in B:
    a=(u2 if k=='cuttlefish' else isn)(crop(B[k]))
    if k=='pate':
        b=B[k]; P=[(446,555),(470,555),(556,680),(556,762),(535,690),(516,676),(500,660),(455,600)]
        cv2.fillPoly(a,[np.array([((x-b[0])*K,(y-b[1])*K) for x,y in P],np.int32)],0)
    put(k,a)
