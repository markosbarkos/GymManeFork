import sys; sys.path.insert(0,'/home/claude/gymmanefork/scripts')
import cv2,numpy as np
from PIL import Image
from food_sticker import sticker
im=np.array(Image.open('/home/claude/photos/sheet.png').convert('RGB'))
K=3
def crop(b): x0,y0,x1,y1=b; return cv2.resize(im[y0:y1,x0:x1],None,fx=K,fy=K,interpolation=cv2.INTER_LANCZOS4)
def save(n,c,m):
    m=cv2.GaussianBlur((m>0).astype(np.uint8)*255,(5,5),0); sticker(np.dstack([c,m])).save(f'/home/claude/photos/cut/{n}.webp',quality=90,method=6)
def tone(b,t,dark=70,hole=0,tex=0,close=5):
    c=crop(b); lab=cv2.cvtColor(c,cv2.COLOR_RGB2LAB).astype(np.float32); bg=np.median(lab[:20].reshape(-1,3),0)
    ab=np.linalg.norm(lab[...,1:]-bg[1:],axis=2); m=(ab>t)|(lab[...,0]<dark)
    if tex:
        g=lab[...,0]; m|=cv2.GaussianBlur((g-cv2.GaussianBlur(g,(0,0),5))**2,(0,0),4)>tex
    m=m.astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,cv2.getStructuringElement(2,(close,close))); m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((5,5),np.uint8))
    n,p,s,_=cv2.connectedComponentsWithStats(m); big=s[1:,4].max(); m=np.isin(p,[i for i in range(1,n) if s[i,4]>big*.03]).astype(np.uint8)
    n,p,s,_=cv2.connectedComponentsWithStats(1-m)
    for i in range(1,n):
        if s[i,4]<(hole or 1e9) and s[i,0]>0 and s[i,1]>0 and s[i,0]+s[i,2]<m.shape[1] and s[i,1]+s[i,3]<m.shape[0]: m[p==i]=1
    return c,m
save('american-type-grape',*tone((5,5,270,245),9,close=9))
save('artichoke',*tone((860,525,1120,762),9))
save('smoked-salmon',*tone((5,265,270,505),12))
save('serrano-ham',*tone((290,5,695,245),8,close=15))
save('octopus',*tone((5,525,270,762),7,dark=90,tex=9,close=13))
save('rice-cakes',*tone((572,525,836,762),6,tex=14,close=13))
save('cuttlefish',*tone((860,265,1120,505),5,dark=110,tex=5,close=11))
def disc(b,cx,cy,r):
    c=crop(b); m=np.zeros(c.shape[:2],np.uint8); cv2.circle(m,(int((cx-b[0])*K),int((cy-b[1])*K)),int(r*K),1,-1); return c,m
save('sardines-in-oil',*disc((290,262,556,508),423,384,108))
save('jamon-iberico',*disc((870,5,1095,245),978,122,99))
b=(290,522,556,765); c,m=disc(b,384.5,613,64)
P=[(412,697),(420,680),(432,668),(448,650),(465,637),(480,634),(492,645),(490,668),(510,680),(514,690),(498,715),(470,738),(452,742),(440,735),(440,716),(415,712)]
cv2.fillPoly(m,[np.array([((x-b[0])*K,(y-b[1])*K) for x,y in P],np.int32)],1); save('pate',c,m)
b=(1140,525,1403,762); c=crop(b); m=np.zeros(c.shape[:2],np.uint8)
def rr(x0,y0,x1,y1,r):
    a=[int((v-o)*K) for v,o in((x0,b[0]),(y0,b[1]),(x1,b[0]),(y1,b[1]))]; r=int(r*K)
    cv2.rectangle(m,(a[0]+r,a[1]),(a[2]-r,a[3]),1,-1); cv2.rectangle(m,(a[0],a[1]+r),(a[2],a[3]-r),1,-1)
    for x in(a[0]+r,a[2]-r):
        for y in(a[1]+r,a[3]-r): cv2.circle(m,(x,y),r,1,-1)
rr(1210,554,1335,580,4); rr(1204,577,1341,735,15); save('creatine',c,m)
