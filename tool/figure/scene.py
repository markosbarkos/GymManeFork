from lines import *; from solve import *; from look import *; from props import *
RG=make_rig(V); BC=np.array([[96,96,97],[60,60,65],[132,132,135]],float)[mat]*AO[:,None]
class Scene:
    """the figure plus its gear; gear = list of finished solids"""
    def __init__(s,gear=()):
        s.g=list(gear); T_=[T];C=[BC];o=len(V)
        for x in s.g: T_.append(x.T+o); C.append(np.repeat(x.C[:,None],3,1)); o+=len(x.V)
        s.T=np.vstack(T_).astype(np.int32); s.C=np.vstack(C); s.E=edges(s.T)
    def model(s,pose,at=()):
        RR,XX=RG.pose(pose); P_,_=RG.skin(V,N,WW,RR,XX); s.RR,s.XX=RR,XX; s.info=dict(RG.info); Vs=[P_];Ns=[vnormals(P_,T)];F=[]
        for x,(R,t) in zip(s.g,at):
            t=np.asarray(t,float); Vs.append(x.V@R.T+t); Ns.append(x.N@R.T)
            for L_ in x.L: F.append((L_[0]@R.T+t,np.broadcast_to(L_[1],L_[0].shape)@R.T,np.broadcast_to(L_[2],L_[0].shape)@R.T,L_[3]))
        return dict(V=np.vstack(Vs),T=s.T,E=s.E,N=np.vstack(Ns),col=s.C),F
    def shot(s,pose,cam,at=(),**k):
        M,F=s.model(pose,at); return draw(M,cam,feats=FE,gear=F,**k)
I3=np.eye(3)
def show(fr,out,w=420,h=560,scale=230,cols=6,width=1.9):
    """fr: list of (scene,pose,at,cam kwargs)"""
    ims=[]
    for sc,p,at,ck in fr:
        c=Cam(**{**dict(scale=scale,w=w,h=h),**ck}); ims.append(arr(sc.shot(p,c,at,width=width)))
    rows=[np.hstack(ims[i:i+cols]+[np.zeros_like(ims[0])]*(cols-len(ims[i:i+cols]))) for i in range(0,len(ims),cols)]; cv2.imwrite(out,np.vstack(rows))
