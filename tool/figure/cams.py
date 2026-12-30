"""cams.py out S slug u1,u2 yaw:pitch yaw:pitch ... : one movement seen from several cameras"""
import sys; from here import HERE,TMP
import draw as DW
from draw import *
out,S,n,us=sys.argv[1],int(sys.argv[2]),sys.argv[3],[float(x) for x in sys.argv[4].split(',')]; rows=[]
d0=load(n)
for c in sys.argv[5:]:
    a,b=map(float,c.split(':')); d=dict(d0,cam=(a,b)); DW.load=lambda _n,d=d:d; globals()['load']=DW.load
    r=[np.ascontiguousarray(im[...,:3]) for im in DW.pic(n,us,S)]; cv2.putText(r[0],c,(4,14),0,.45,(102,194,255),1,cv2.LINE_AA); rows.append(np.vstack(r))
cv2.imwrite(out,np.hstack(rows))
