"""pictures made by the Dart engine: dview.py out S cols slug@u,u ... [light]"""
from here import HERE,TMP
import sys,subprocess,struct,numpy as np,skia,cv2
import os
A=os.environ.get('ASSETS',HERE+'/../../assets/figure')
def frames(S,items,assets=A,tmp=TMP+'/frames.bin'):
    r=subprocess.run([os.environ.get('FIGRUN',HERE+'/view/render'),assets,str(S),tmp,*items],capture_output=True,text=True)
    if r.returncode: raise SystemExit(r.stderr[-1500:])
    b=open(tmp,'rb').read(); at=0; out=[]
    while at<len(b):
        n,c=struct.unpack_from('<II',b,at); at+=8; xy=np.frombuffer(b,'<f4',n*2,at).reshape(-1,2); at+=n*8; a=np.frombuffer(b,'u1',n,at); at+=n; ix=np.frombuffer(b,'<u2',c,at); at+=c*2; out.append((xy,a,ix))
    return out
def render(fr,S,ink=(255,255,255),bg=0xFF1C1C1C,scale=1):
    xy,a,ix=fr; sf=skia.Surface(int(S*scale),int(S*scale)); c=sf.getCanvas(); c.clear(bg); c.scale(scale,scale)
    if len(xy):
        ci=(a.astype(np.uint32)<<24|(ink[0]<<16|ink[1]<<8|ink[2])).tolist(); pt=[skia.Point(*p) for p in xy.tolist()]; c.drawVertices(skia.Vertices(skia.Vertices.VertexMode.kTriangles_VertexMode,pt,pt,ci,ix.tolist()),skia.Paint(AntiAlias=True),skia.BlendMode.kDst)
    return sf.makeImageSnapshot().toarray(colorType=skia.kBGRA_8888_ColorType)[...,:3]
if __name__=='__main__':
    out,S,cols=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); it=[x for x in sys.argv[4:] if x!='light']; light='light' in sys.argv
    F=frames(S,it); R=[render(f,S,(26,23,19) if light else (255,255,255),0xFFECE8E3 if light else 0xFF1C1C1C) for f in F]; k=0
    for x in it:
        for _ in x.split('@')[1].split(','): R[k]=np.ascontiguousarray(R[k]); k+=1
    while len(R)%cols: R.append(np.zeros_like(R[0]))
    cv2.imwrite(out,np.vstack([np.hstack(R[i:i+cols]) for i in range(0,len(R),cols)]))
