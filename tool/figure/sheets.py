"""sheets.py out_prefix S per_row rows [slugs]: every exercise of the app with its name, its equipment and a few moments"""
import sys,json; from here import HERE,TMP
from draw import *
import catalog; C=catalog.rows(); BY={}
for e in C:
    if e[5]: BY.setdefault(e[5],[]).append(e)
def one(a):
    n,S=a; lp=load(n)['mode']=='loop'; us=[0,.25,.5,.75] if lp else [0,.5,1.]; r=[np.ascontiguousarray(i[...,:3]) for i in pic(n,us,S)]; W=np.hstack(r)
    if W.shape[1]<4*S: W=np.hstack([W,np.zeros((S,4*S-W.shape[1],3),np.uint8)+W[0,0]])
    e=BY[n]; t=' / '.join(f"{x[1]} [{x[3]}]" for x in e); cv2.putText(W,t[:int(4*S/5.6)],(3,11),0,.36,(102,194,255) if e[0][3]!='Bodyweight' else (140,255,170),1,cv2.LINE_AA); cv2.putText(W,n,(3,S-4),0,.3,(150,150,150),1,cv2.LINE_AA); return n,W
if __name__=='__main__':
    out,S,row,rows=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]); names=sys.argv[5:] or sorted(BY,key=lambda n:(BY[n][0][3],BY[n][0][2],n))
    with Pool(2) as p: R=p.map(one,[(n,S) for n in names],chunksize=8)
    per=row*rows
    for k in range(0,len(R),per):
        G=[w for _,w in R[k:k+per]]
        while len(G)%row: G.append(np.zeros_like(G[0]))
        cv2.imwrite(f'{out}{k//per}.png',np.vstack([np.hstack(G[i:i+row]) for i in range(0,len(G),row)]))
    print(len(R),(len(R)-1)//per+1,'sheets')
