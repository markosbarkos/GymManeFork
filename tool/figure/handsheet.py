"""handsheet.py prefix cols rows [half] [slug ...] : every closed hand enlarged, one moment each (three screen points of the phone to a pixel)"""
import sys; from here import HERE,TMP
from holds import *; import dview,skia
S=400; k3=6
def places(n,u):
    d=load(n); k,m=scale(d,S); c=view(d); RR,XX,G_,W_=key(d,u); o={}
    for sd in 'LR':
        if CV(d,sd)<.79: continue
        h=ST.IX['hd'+sd]; g=XX[h]+RR[h]@(ST.rig.gpt(sd,1.)-ST.rig.J[h]); p=c.screen(c.view(g[None]))[0,:2]; o[sd]=(S/2+(p-np.asarray(m))*k); 
    return o
def crop(fr,x,y,half,P):
    xy,a,ix=fr; k=P/(2*half); t=ix.reshape(-1,3); c=xy[t]; near=((c[...,0].max(1)>x-half)&(c[...,0].min(1)<x+half)&(c[...,1].max(1)>y-half)&(c[...,1].min(1)<y+half)); t=t[near]; u,inv=np.unique(t,return_inverse=True); sf=skia.Surface(P,P); cv=sf.getCanvas(); cv.clear(0xFF1C1C1C); cv.scale(k,k); cv.translate(half-x,half-y)
    if len(u): pt=[skia.Point(*p) for p in xy[u].tolist()]; cv.drawVertices(skia.Vertices(skia.Vertices.VertexMode.kTriangles_VertexMode,pt,pt,(a[u].astype(np.uint32)<<24|0xffffff).tolist(),inv.ravel().tolist()),skia.Paint(AntiAlias=True),skia.BlendMode.kDst)
    return sf.makeImageSnapshot().toarray(colorType=skia.kBGRA_8888_ColorType)[...,:3]
if __name__=='__main__':
    pre=sys.argv[1]; cols,rows=int(sys.argv[2]),int(sys.argv[3]); half=float(sys.argv[4]) if len(sys.argv)>4 else 20; L=sys.argv[5:] or [l.strip() for l in open(HERE+'/data/use.txt')]; cells=[]; P=120
    for i in range(0,len(L),12):
        part=L[i:i+12]; us=[.35 if load(n)['mode']!='hold' else 0. for n in part]; at=[places(n,u) for n,u in zip(part,us)]; keep=[(n,u,a) for n,u,a in zip(part,us,at) if a]
        if not keep: continue
        F=dview.frames(S,[f'{n}@{u}' for n,u,_ in keep],tmp=TMP+'/hands.bin')
        for (n,u,a),f in zip(keep,F):
            for sd,(x,y) in a.items():
                q=np.ascontiguousarray(crop(f,x,y,half,P)); cv2.putText(q,f'{n[:19]} {sd}',(2,8),0,.26,(102,194,255),1,cv2.LINE_AA); q[-1:]=80; q[:,-1:]=80; cells.append(q)
    n=cols*rows; print(len(cells),'hands')
    for i in range(0,len(cells),n):
        c=cells[i:i+n]
        while len(c)%cols: c.append(np.zeros_like(c[0]))
        cv2.imwrite(f'{pre}{i//n}.png',np.vstack([np.hstack(c[j:j+cols]) for j in range(0,len(c),cols)]))
