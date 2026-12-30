from lines import *; from solve import make_rig,nrm,orth
MUS=['chest','back','shoulders','biceps','triceps','forearm','abdomen','obliques','quads','hamstrings','glutes','calves','trapezius','lowerback']
_R=make_rig(V)
def ss(a,b,x): x=np.clip((x-a)/(b-a),0,1); return x*x*(3-2*x)
def band(x,a,b,e): return ss(a-e,a+e,x)*(1-ss(b-e,b+e,x))
MW=np.zeros((len(V),14)); m=lambda k:MUS.index(k)
part_=np.array(pname)[pid]; tor=part_=='torso'; X,Y,Z=np.abs(V[:,0]),V[:,1],V[:,2]; nx,ny,nz=N[:,0]*np.sign(V[:,0]),N[:,1],N[:,2]
aw=np.clip(armw,0,1)
for sd,sx in (('L',1),('R',-1)):
    q=_R.arm[sd]; side=(V[:,0]*sx>0)&tor; P=V-q['S']; u=(P@q['Fu'][:,0])/q['l1']; pp=P@q['Fu'][:,1]; nn_=P@q['Fu'][:,2]; phi=np.degrees(np.abs(np.arctan2(nn_,pp)))
    up=WW[:,[idx['sh'+sd],idx['ua'+sd]]].sum(1); fo=WW[:,[idx['fa'+sd],idx['fb'+sd]]].sum(1); arm=ss(.35,.65,up+fo)
    dl=np.array([.235*sx,1.452,-.004]); d=np.linalg.norm((V-dl)*[1.0,.80,1.0],axis=1); delt=(1-ss(.074,.092,d))*ss(-.55,-.15,ny+.35*nx)*ss(.160,.186,X)
    MW[side,m('shoulders')]=delt[side]
    MW[side,m('biceps')]=(arm*(1-ss(70,95,phi))*band(u,.40,1.0,.07)*(1-delt))[side]
    MW[side,m('triceps')]=(arm*ss(85,108,phi)*band(u,.32,.97,.08)*(1-delt))[side]
    MW[side,m('forearm')]=(ss(.45,.8,fo+0*u))[side]
bx=np.array([0,3.5,7,11,15,18.3,20.6,22.0,24])/100; by=np.array([135.6,133.0,131.6,131.6,133.3,136.6,140.4,143.6,148])/100; low_=np.interp(X,bx,by)
f=tor*(1-ss(.35,.7,aw)); de=MW[:,m('shoulders')]
MW[:,m('chest')]=f*ss(-.004,.006,Y-low_)*(1-ss(1.505,1.53,Y))*ss(.0,.18,nz)*(1-de)*(1-ss(.215,.235,X))
MW[:,m('abdomen')]=f*band(Y,1.0,1.318,.008)*(1-ss(.088,.102,X))*ss(.15,.35,nz)*(1-MW[:,m('chest')])
MW[:,m('obliques')]=f*band(Y,1.0,1.305,.012)*ss(.090,.104,X)*ss(-.35,-.05,nz)*(1-MW[:,m('chest')])
tl=1.29+1.12*X; back=(1-ss(-.12,.08,nz)); trap=np.maximum(back*ss(-.008,.012,Y-tl),ss(1.505,1.525,Y)*ss(.0,.3,ny-.15-nz*1.1)*(1-ss(.13,.17,X)))
MW[:,m('trapezius')]=f*trap*(1-de)*(1-ss(1.60,1.63,Y)*0)*(1-ss(.17,.21,X))
lb=back*band(Y,1.0,1.185,.012)*(1-ss(.075,.095,X)); MW[:,m('lowerback')]=f*lb
MW[:,m('back')]=f*(1-ss(-.05,.12,nz))*band(Y,1.15,1.47,.014)*(1-MW[:,m('trapezius')])*(1-MW[:,m('lowerback')])*(1-de)
leg=np.char.startswith(part_,'leg')|(part_=='shorts')
for sd,sx in (('L',1),('R',-1)):
    q=_R.leg[sd]; side=(V[:,0]*sx>=0)&leg; P=V-q['H']; u=(P@q['Ft'][:,0])/q['l1']; c=np.degrees(np.abs(np.arctan2(P@q['Ft'][:,2],P@q['Ft'][:,1]-.004))); th=WW[:,[idx['th'+sd],idx['tk'+sd],idx['pelvis']]].sum(1); ca=WW[:,[idx['ca'+sd],idx['cb'+sd]]].sum(1)
    gl=(1-ss(.02,.12,u*1.0-.21))*ss(82,105,c)*(1-ss(1.02,1.04,Y)); MW[side,m('glutes')]=gl[side]
    MW[side,m('quads')]=(ss(.4,.7,th)*(1-ss(80,100,c))*band(u,.10,.93,.06))[side]; MW[side,m('hamstrings')]=(ss(.4,.7,th)*ss(88,108,c)*band(u,.16,.97,.05)*(1-gl))[side]
    y=(V-q['K'])@q['Fs'][:,0]/q['l2']; c2=np.degrees(np.abs(np.arctan2((V-q['K'])@q['Fs'][:,2],(V-q['K'])@q['Fs'][:,1]))); MW[side,m('calves')]=(ss(.45,.75,ca)*ss(55,82,c2)*band(y,.06,.62,.05))[side]
MW[MW<.02]=0; MW=np.clip(MW,0,1)
o=np.argsort(-MW,1); 
for r in range(len(V)): MW[r,o[r,2:]]=0
s_=MW.sum(1); MW[s_>1]/=s_[s_>1][:,None]
if __name__=='__main__':
    from look import *; import colorsys
    pal=np.array([[int(255*c) for c in colorsys.hsv_to_rgb((k*.381)%1,.75,.75)] for k in range(14)])
    base=np.array([[96,96,97],[60,60,65],[132,132,135]],float)[mat]*AO[:,None]; col=base*(1-MW.sum(1))[:,None]+MW@pal; M=dict(V=V,T=T,E=edges(T),N=N,col=col)
    cv2.imwrite('mus.png',np.hstack([arr(draw(M,Cam(yaw=y,pitch=6,center=(0,.92,0),scale=520,w=600,h=1020),feats=FE,width=2.0)) for y in (0,-40,-90,180)]))
