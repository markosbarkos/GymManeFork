from solve_base import *
import hands as HD
class Rig:
    def __init__(s,names,parent,rest,hand):
        s.n=names; s.i={n:k for k,n in enumerate(names)}; s.rest=rest.copy(); s.parent=parent; s.J=rest.copy()
        s.held_={}; s.tilt_={}; s.hand=hand   # per side: finger dir, palm normal, grip point (rest)
        s.fing={sd:[(f'f{f}{k}{sd}',s.J[s.i[f'f{f}{k}{sd}']]-s.J[s.i['hd'+sd]]) for f in range(1,6) for k in range(1,4)] for sd in 'LR'}
        for sd in 'LR':
            for a,b in (('tk','th'),('cb','ca'),('ua','sh'),('fb','fa')): s.rest[s.i[a+sd]]=s.rest[s.i[b+sd]]
        r=lambda n:s.J[s.i[n]]; s.r=r
        s.leg={}; s.arm={}
        for sd,x in (('L',1),('R',-1)):
            H,K,A,B=r('th'+sd),r('ca'+sd),r('ft'+sd),r('to'+sd); toe=nrm((B-A)*[1,0,1]); d=nrm(K-H); f=orth(toe,d); n=np.cross(d,f); sh=nrm(A-K)
            s.leg[sd]=dict(H=H,K=K,A=A,B=B,l1=np.linalg.norm(K-H),l2=np.linalg.norm(A-K),Ft=cols(d,np.cross(n,d),n),Fs=cols(sh,np.cross(orth(n,sh),sh),orth(n,sh)),toe=toe)
            S,E,W=r('sh'+sd),r('fa'+sd),r('hd'+sd); u=nrm(E-S); w=nrm(W-E); p=orth(w,u); n=np.cross(u,p)
            s.arm[sd]=dict(S=S,E=E,W=W,C=r('cl'+sd),l1=np.linalg.norm(E-S),l2=np.linalg.norm(W-E),u=u,w=w,Fu=cols(u,p,n),Fw=cols(w,np.cross(n,w),n),Fh=frame(hand[sd]['f'],hand[sd]['m']))
    def swung(s,pole,S,W,sw):
        """the way the elbow points, turned by sw degrees about the line from the shoulder to the hand"""
        if not sw: return pole
        e=nrm(W-S); k=orth(pole,e); return k*cos(rad(sw))+np.cross(e,k)*sin(rad(sw))
    def eased(s,la,w,hw,sx,lim):
        """a handle that can turn freely lies so that the wrist bends sideways no more than lim degrees"""
        lo,hi=(-lim,lim) if np.ndim(lim)==0 else lim; b=s.tilt_.get(id(hw),0.); c=la@w; d=-deg(asin(max(-1,min(1,c))))-b; d2=min(hi,max(lo,d)); t=-sin(rad(d2+b)); 
        return la if abs(d2-d)<1e-9 or abs(c)>.9995 else nrm(orth(la,w)*sqrt(max(0.,1-t*t))+w*t)
    def limb(s,sd,sx,a,Rc,Xc):
        """one arm: shoulder, elbow, wrist and the turns of its parts"""
        q=s.arm[sd]; a=s.book.wear(s.cur,sd,a); u=None; hw=s.hold(sd,a); sw=a.get('sw',0.)
        el0,pr0=a.get('cl',(0,0))
        wf=None; hand_=('g' in a) and 'Rh' not in a and 'fd' not in a and 'J' not in a; slow=False
        for it in range(60):
            if it>=5 and (not slow or not hand_ or np.abs(wf-w).max()<2e-6): break
            if u is None: uc=np.array([sx*.3,-.95,0])
            else:
                uq=u
                if sw and('g' in a or 'w' in a) and reach>.85:      # a nearly straight arm that turns about itself leaves the shoulder blade where it is
                    t_=min(1.,max(0.,(.97-reach)/.12)); t_=t_*t_*(3-2*t_); uq=nrm(rot(nrm(W-S),-rad(sw*sx))@u*(1-t_)+u*t_)
                uc=Rc.T@uq
            ang=deg(acos(max(-1,min(1,-uc[1])))); up=max(0,ang-35)*.21*(1 if a.get('auto',1) else 0)+el0; pro=16*uc[2]*sin(rad(min(ang,150)))*(1 if a.get('auto',1) else 0)+pr0
            Rcl=Rc@ry(-sx*pro)@rz(sx*up); S=Xc+Rcl@(q['S']-q['C'])
            if 'J' in a:
                j0,el,j2=a['J']; Ru=Rc@j0; u=Ru@q['u']; pt_=Ru@q['Fu'][:,1]; nn=np.cross(u,pt_); w=rot(nn,rad(el))@u; E=S+u*q['l1']; W=E+w*q['l2']; reach=0
            elif 'w' in a or 'g' in a:
                pole=np.array(a.get('e',(sx*.35,-.8,-.5)),float); pole=Rc@pole if a.get('ec',0) else pole; pole0=pole
                if hand_ and s.direct:      # one answer that never leaps
                    a_=a if not a.get('loose') else dict(a,lat=s.eased(nrm(a['lat']),w if u is not None else nrm(np.array(a['g'],float)-S),hw,sx,a['loose'])); pole=s.swung(pole0,S,np.array(a['g'],float),sw*sx); E,W,w,fw,la,rr_=s.held(sd,sx,S,np.array(a['g'],float),a_,pole,q['l1'],q['l2']); u=nrm(E-S); reach=rr_      # how much of the length from the shoulder to what is held is used up
                    if a.get('we'): fw=rot(la,rad(sx*a['we']))@fw
                    Rhd=cols(fw,np.cross(la,fw)*sx,la)@cols(hw['f'],hw['m'],np.cross(hw['f'],hw['m'])*sx).T
                    ln=nrm(np.array(a['g'],float)-S); k_=orth(pole,ln); p1=ln*(u@k_)-k_*(u@ln); p2=orth(w,u); t=min(1.,max(0.,(np.linalg.norm(np.cross(u,w))-.035)/.14)); t=t*t*(3-2*t) if p1@p2>0 else 0.; pt_=orth(p1*(1-t)+p2*t,u); wf=w; continue
                if 'g' in a:   # what the hand holds: point g, lat = direction from the index to the little finger
                    gp=np.array(a['g'],float)
                    if 'Rh' in a: Rhd=a['Rh']
                    else:
                        la=nrm(a['lat']); wv=(wf if slow else w) if u is not None else nrm(gp-S)
                        if a.get('loose') and 'fd' not in a: la=s.eased(la,wv,hw,sx,a['loose'])
                        fw=orth(a['fd'],la) if 'fd' in a else orth(wv,la)
                        if a.get('turn'): c_,s_=cos(rad(a['turn'])),sin(rad(a['turn'])); la,fw=nrm(la*c_-fw*s_),nrm(fw*c_+la*s_)
                        if a.get('we'): fw=rot(la,rad(sx*a['we']))@fw
                        Rhd=cols(fw,np.cross(la,fw)*sx,la)@cols(hw['f'],hw['m'],np.cross(hw['f'],hw['m'])*sx).T
                    W=gp-Rhd@(hw['g']-q['W'])
                else: W=np.array(a['w'],float)
                pole=s.swung(pole0,S,W,sw*sx); E,W,reach=s.ik(S,W,q['l1'],q['l2'],pole); u=nrm(E-S); w=nrm(W-E); pt_=orth(-pole,u) if reach>.9995 else orth(w,u)
                wf=w if wf is None else nrm(wf*.35+w*.65)
            else:
                ab,pl,ro=a.get('fk',(8,0,0)); el=a.get('el',8); ps=rad(pl); side=np.array([sx*cos(ps),0,sin(ps)]); uc=np.array([0,-1.,0])*cos(rad(ab))+side*sin(rad(ab))
                ref=orth(np.array([0,0,1.]) if abs(uc[2])<.85 else np.array([0,1.,0]) if uc[2]>0 else np.array([0,-1.,0]),uc) if 'pit' not in a else orth(a['pit'],uc)
                if a.get('fp'): D=nrm((sx*.45,-.15,.88)); ref=orth(minrot(D,uc)@minrot(np.array([0,-1.,0]),D)@np.array([0,0,1.]),uc)   # never flips while the arm goes from hanging to overhead through the front
                u=Rc@uc; pt_=rot(u,sx*rad(-ro))@(Rc@ref); nn=np.cross(u,pt_); w=rot(nn,rad(el))@u; E=S+u*q['l1']; W=E+w*q['l2']; reach=0
        if 'pv' in a: pt_=orth(Rc@np.asarray(a['pv'],float),u)      # which way the elbow faces, seen from the chest: a nearly straight arm turns about its own length no faster than it has to (hinge.py)
        n=np.cross(u,pt_); nw=nrm(n-w*(n@w)); Ru=cols(u,pt_,n)@q['Fu'].T; Rw=cols(w,np.cross(nw,w),nw)@q['Fw'].T      # a nearly straight arm may bend a little beside the plane of its elbow
        if 'J' in a: Rhd=Rw@a['J'][2]
        elif 'g' in a: pass
        elif 'lat' in a:
            la=nrm(a['lat']); fw=orth(a['fd'],la) if 'fd' in a else orth(w,la)
            if a.get('we'): fw=rot(la,rad(sx*a['we']))@fw
            Rhd=cols(fw,np.cross(la,fw)*sx,la)@cols(hw['f'],hw['m'],np.cross(hw['f'],hw['m'])*sx).T
        elif 'Rh' in a: Rhd=a['Rh']
        else:
            Rhd=Rw@rot(q['w'],sx*rad(-a.get('pr',0)))@s.wrist(sd,a.get('wf',0),a.get('wd',0))
        return a,S,E,W,Rcl,u,w,Ru,Rw,Rhd,reach
    def held(s,sd,sx,S,G,a,pole,l1,l2):
        """upper arm, forearm and hand in one go when the hand simply follows the forearm: forearm and hand are one stiff piece from the elbow to what is held, so there is one answer and it never leaps"""
        hw=s.hold(sd,a); q=s.arm[sd]; h=hw['g']-q['W']; la=nrm(np.array(a['lat'],float)); n=np.cross(hw['f'],hw['m'])*sx; x,y,z=h@hw['f'],h@hw['m'],h@n
        we=rad(sx*a.get('we',0) or 0)      # the hand bent at the wrist, about the line across the palm; m stands a quarter turn (by sx) from f
        c,s_=cos(we),sin(we); x,y=x*c-sx*y*s_,sx*x*s_+y*c
        b=0.
        for _ in range(12):
            L=l2*cos(b)+x; R_=sqrt(L*L+y*y+(l2*sin(b)+z)**2); v=G-S; d_=np.linalg.norm(v); t_=((l1+R_)*.99985-d_)/.0004; t_=(l1+R_)*.99985-.0004*(np.log1p(np.exp(t_)) if t_<40 else t_); G_=S+v*(t_/d_)      # what lies too far away is taken as far as the arm goes, softly
            E,_g,_r=s.ik(S,G_,l1,R_,pole); D=G_-E; b1=max(-.95,min(.95,(D@la-z)/l2)); b1=float(np.arcsin(b1))
            if abs(b1-b)<1e-7: b=b1; break
            b=b1
        L=l2*cos(b)+x; f=rot(la,-sx*np.arctan2(y,L))@nrm(D-la*(D@la)); w=f*cos(b)+la*sin(b); W=E+w*l2; return E,W,w,f,la,d_/(l1+R_)
    book=None; cur=''; lite=False; direct=False
    def hold(s,sd,a):
        """the frame of what a hand holds or lies on, inside the resting hand: f along the fingers, m out of the palm, lat across, and the point g"""
        at,tl=a['hb'] if 'hb' in a else s.book.place(s.cur,sd,a); key=(sd,*at,*tl); r=s.held_.get(key)
        if r is None:
            h=s.fingers.h[sd]; F=h['F']; b,c,d=(rad(x) for x in tl); n=nrm(np.array([-d and -np.tan(d),-c and -np.tan(c),1.])); x=np.array([cos(b),-sin(b),0.]); x=nrm(x-n*(x@n)); y=np.cross(n,x); r=dict(f=F@y,m=F@n,lat=F@x,g=h['W']+F@(np.asarray(at,float)/100)); s.held_[key]=r; s.tilt_[id(r)]=float(tl[0])
        return r
    def gpt(s,sd,a=None):
        """where the middle of what a hand holds lies in the resting hand"""
        return s.hold(sd,a if isinstance(a,dict) else {} if a is None else dict(curl=a))['g']
    def ik(s,a,b,l1,l2,pole):
        """joint between a and b, pushed toward pole; returns joint pos (b clamped to reach)"""
        v=b-a; d=np.linalg.norm(v); dm=min(max(d,abs(l1-l2)+1e-4),(l1+l2)*.99985); e=nrm(v) if d>1e-9 else np.array([0,-1.,0]); x=(l1*l1-l2*l2+dm*dm)/(2*dm); h=sqrt(max(0,l1*l1-x*x)); k=orth(pole,e); return a+e*x+k*h, a+e*dm, (d if d>dm else dm)/(l1+l2)
    # ------------------------------------------------------------------ pose
    def foot(s,sd,x,z,yaw=0,heel=0,toe=0,y=0,roll=0):
        """planted foot: ankle position + rotations of foot and toes. x,z = where the ankle stands with a flat foot. heel>0 lifts the heel on the ball, toe>0 lifts the toes on the heel"""
        g=s.leg[sd]; A,B=g['A'],g['B']; Y=ry(yaw); a=np.array([x,A[1]+y,z]); off=B-A; heelp=np.array([-g['toe'][0]*.045,-A[1],-g['toe'][2]*.045])
        lat=Y@np.array([g['toe'][2],0,-g['toe'][0]])
        if heel: b=a+Y@off; P=rot(lat,rad(heel)); return b+P@(a-b),P@Y,Y      # the foot bends at the toes, which stay flat on the floor
        if toe: h=a+Y@heelp+np.array([0,np.interp(toe,(0,20,30,40,50,60,70,80,90),(0,0,.0007,.0034,.0061,.0085,.0114,.0149,.0226)),0]); P=rot(lat,rad(-toe)); return h+P@(a-h),P@Y,P@Y      # the round heel rolls
        R=Y@rot(g['toe'],rad(roll if sd=='L' else -roll)) if roll else Y
        return a,R,R
    def pose(s,p):
        i=s.i; R={}; X={}; r=s.r; g=lambda k,d:p.get(k,d)
        pt,rl,yw=g('rp',(0,0,0)); Rp=g('Rp',None); Rp=ry(yw)@rx(pt)@rz(-rl) if Rp is None else Rp
        X['pelvis']=np.array(g('pel',(0,1.02,.008)),float); R['pelvis']=Rp
        fl,sd_,tw=g('sp',(0,0,0)); Rr=ry(tw)@rz(-sd_)@rx(fl); fr=g('spw',(.24,.46,.66,.84,1.)); prev='pelvis'
        for k in range(1,6):
            n=f'sp{k}'; X[n]=X[prev]+R[prev]@(r(n)-r(prev)); R[n]=Rp@powR(Rr,fr[k-1]); prev=n
        lo=g('arch',0)   # extra bend in the middle of the back
        Rc=R['sp5']; hf,hs,ht=g('hd',(0,0,0)); Rh=ry(ht)@rz(-hs)@rx(hf)
        for n,q,par in (('nk1',.35,'sp5'),('nk2',.7,'nk1'),('head',1.,'nk2')): X[n]=X[par]+R[par]@(r(n)-r(par)); R[n]=Rc@powR(Rh,q)
        info={}; TW={}
        for sd,sx in (('L',1),('R',-1)):
            # legs
            q=s.leg[sd]; l=dict(g('leg',{})); l.update(g('leg'+sd,{})); H=X['pelvis']+Rp@(q['H']-r('pelvis'))
            if 'J' in l:
                j0,kn,j2,j3=l['J']; Rt=Rp@j0; d=Rt@q['Ft'][:,0]; n=Rt@q['Ft'][:,2]; K=H+d*q['l1']; sh=rot(n,-rad(kn))@d; A=K+sh*q['l2']; f1=np.cross(n,sh); Rf=cols(sh,f1,n)@q['Fs'].T@j2; Rto=Rf@j3; reach=0
            elif 'fk' in l:
                f,a,t=l['fk']; kn=l.get('kn',0); D=rx(-f)@rz(sx*a)@ry(sx*t)   # flex, out, turn out
                Rt=Rp@D@q['Ft_rest_inv'] if False else None
                base=np.array([0,-1.,0]); fw=np.array([0,0,1.]); d=Rp@(rx(-f)@(rz(sx*a)@base)); f0=Rp@(rx(-f)@(rz(sx*a)@(ry(sx*t)@fw))); f0=orth(f0,d); n=np.cross(d,f0); K=H+d*q['l1']; sh=rot(n,-rad(kn))@d; A=K+sh*q['l2']; f1=np.cross(n,sh)
                an=l.get('an',0); Fr=cols(sh,f1,n)@q['Fs'].T; Rf=l.get('Rf'); Rf=rot(n,rad(an))@Fr if Rf is None else Rf; Rto=Rf@rot((1,0,0),rad(-l.get('tb',0)))
                reach=0
            else:
                A,Rf,Rto=l['f'] if 'f' in l else s.foot(sd,sx*l.get('x',.115),l.get('z',0),sx*l.get('yaw',8),l.get('heel',0),l.get('toe',0),l.get('y',0),l.get('roll',0)); A=np.array(A,float)
                pole=l.get('k'); pole=(Rf@q['toe']+np.array([0,.35,0])+Rp@np.array([0,0,.25])) if pole is None else np.array(pole,float)
                K,A,reach=s.ik(H,A,q['l1'],q['l2'],pole); d=nrm(K-H); sh=nrm(A-K); f0=orth(pole,d) if reach>.9995 else orth(pole,nrm(A-H)); f0=orth(f0,d); n=np.cross(d,f0); f1=np.cross(n,sh)
            Rt=cols(d,np.cross(n,d),n)@q['Ft'].T; Rs=cols(sh,f1,n)@q['Fs'].T
            d0=q['Ft'][:,0]; m=Rp@minrot(Rp.T@Rp@d0,Rp.T@d); tt=twist(m.T@Rt,d0); TW['th'+sd]=(tt,d0,.45); TW['hm'+sd]=(tt,d0,.20); X['hm'+sd]=H; R['hm'+sd]=Rp@powR(minrot(d0,Rp.T@d),.5)@rot(d0,tt*.20); X['km'+sd]=K; R['km'+sd]=Rt@powR(Rt.T@Rs,.5); X['th'+sd]=H; R['th'+sd]=m@rot(d0,tt*.45); X['tk'+sd]=H; R['tk'+sd]=Rt
            s0=q['Fs'][:,0]; tf=twist(Rs.T@Rf,s0); tf=max(-.9,min(.9,tf)); X['ca'+sd]=K; R['ca'+sd]=Rs; X['cb'+sd]=K; R['cb'+sd]=Rs@rot(s0,tf*.45); X['ft'+sd]=A; R['ft'+sd]=Rf; X['to'+sd]=A+Rf@(r('to'+sd)-r('ft'+sd)); R['to'+sd]=Rto
            info['leg'+sd]=reach; info['kn'+sd]=deg(acos(max(-1,min(1,d@sh))))
            # arms
            a=dict(g('arm',{})); a.update(g('arm'+sd,{})); q=s.arm[sd]; Xc=X['sp5']+Rc@(q['C']-r('sp5')); a,S,E,W,Rcl,u,w,Ru,Rw,Rhd,reach=s.limb(sd,sx,a,Rc,Xc)
            u0=q['u']; m=Rcl@minrot(u0,Rcl.T@u); tu=twist(m.T@Ru,u0); w0=q['w']; tw_=twist(Rw.T@Rhd,w0); TW['sh'+sd]=(tu,u0,.4); TW['fa'+sd]=(tw_,w0,.25); TW['fb'+sd]=(tw_,w0,.72); TW['sm'+sd]=(tu,u0,.18)
            X['sm'+sd]=S; R['sm'+sd]=Rcl@powR(minrot(u0,Rcl.T@u),.5)@rot(u0,tu*.18); X['em'+sd]=E; R['em'+sd]=Ru@powR(Ru.T@Rw,.5); Rf1=Rw@rot(w0,tw_); X['wm'+sd]=W; R['wm'+sd]=Rf1@powR(Rf1.T@Rhd,.5)
            X['cl'+sd]=Xc; R['cl'+sd]=Rcl; X['sh'+sd]=S; R['sh'+sd]=m@rot(u0,tu*.4); X['ua'+sd]=S; R['ua'+sd]=Ru; X['fa'+sd]=E; R['fa'+sd]=Rw@rot(w0,tw_*.25); X['fb'+sd]=E; R['fb'+sd]=Rw@rot(w0,tw_*.72); X['hd'+sd]=W; R['hd'+sd]=Rhd
            info['arm'+sd]=reach; info['el'+sd]=deg(acos(max(-1,min(1,u@w)))); info['tw'+sd]=deg(tw_); info['tu'+sd]=deg(tu)
            if s.lite:
                for nme,o in s.fing[sd]: X[nme]=W+Rhd@o; R[nme]=Rhd
                continue
            hp=a['hp'] if 'hp' in a else s.book.shape(s.cur,sd,a)
            for f,Q in s.fingers.turns(sd,np.asarray(hp,float)).items():
                prev='hd'+sd
                for k in range(1,4): nme=f'f{f}{k}{sd}'; X[nme]=X[prev]+R[prev]@(r(nme)-r(prev)); R[nme]=Rhd@Q[k-1]; prev=nme
        s.info=info; s.tw=TW
        B=len(s.n); RR=np.stack([R[n] for n in s.n]); XX=np.stack([X[n] for n in s.n]); return RR,XX
    def wrist(s,sd,flex,dev=0):
        h=s.hand[sd]; k=1 if sd=='L' else -1; return rot(h['lat'],rad(flex)*k)@rot(h['m'],rad(dev)*k)
    def skin(s,V,N,W,RR,XX):
        M=np.einsum('vb,bij->vij',W,RR); t=XX-np.einsum('bij,bj->bi',RR,s.rest); T_=W@t; P=np.einsum('vij,vj->vi',M,V)+T_; n=np.einsum('vij,vj->vi',M,N); P=s.fold(P,W,RR,XX); return P,n/np.maximum(1e-9,np.linalg.norm(n,axis=1,keepdims=True))
    def fold(s,P,W,RR,XX):
        """keeps flesh on its own side of a bent knee or elbow"""
        if not hasattr(s,'fz'):
            s.fz=[]
            for sd in 'LR':
                for lo,up,j,a,b,r in ((('ca','cb'),('th','tk'),'ca','tk','cb',.24),(('fa','fb'),('sh','ua'),'fa','ua','fb',.20)):
                    wl=W[:,[s.i[n+sd] for n in lo]].sum(1); wu=W[:,[s.i[n+sd] for n in up]].sum(1); wm=W[:,s.i[('km' if j=='ca' else 'em')+sd]]; m=np.where((wl+wu+wm>.5)&(np.linalg.norm(V_REST-s.J[s.i[j+sd]],axis=1)<r))[0]; s.fz.append((m,wl[m]>wu[m],s.i[j+sd],s.i[a+sd],s.i[b+sd],s.leg[sd]['Ft'][:,0] if j=='ca' else s.arm[sd]['u'],s.leg[sd]['Fs'][:,0] if j=='ca' else s.arm[sd]['w']))
        P=P.copy()
        for m,low,j,a,b,u0,w0 in s.fz:
            K=XX[j]; d1=-(RR[a]@u0); d2=RR[b]@w0; c=d1@d2; k=np.clip((c+.35)/.6,0,1); k=k*k*(3-2*k)   # starts near 70 degrees of bend
            if k<=0: continue
            f=nrm(d1+d2); pl=nrm(d1-d2); q=P[m]-K; h=q@f; g=np.clip(h/.03,0,1)*k; x=(q@pl)*np.where(low,-1,1); e=.012; y=.5*(x+np.sqrt(x*x+e*e)); P[m]+=pl*(np.where(low,-1,1)*(y-x)*g)[:,None]
        return P
V_REST=None
def make_rig(V=None):
    global V_REST; V_REST=V
    from model import names,parent,rest,idx
    hand={}
    for sd,sx in (('L',1),('R',-1)):
        r=lambda n:rest[idx[n+sd]]; w=r('hd'); f=nrm((r('f31')+r('f41'))/2-w); lat=orth(r('f51')-r('f21'),f); m=np.cross(f,lat)*sx*-1; m=nrm(m)
        ax={}
        for k in range(2,6): d=nrm(r(f'f{k}2')-r(f'f{k}1')); a=np.cross(d,m); ax[k]=nrm(a)
        tx={k:nrm(np.cross(nrm(r('f13')-r('f12')),nrm(m*1.0+ (r('f41')-r('f21'))*8))) for k in (1,2,3)}
        g=(r('f21')+r('f31')+r('f41')+r('f51'))/4+m*.026+f*.006
        hand[sd]=dict(f=f,m=m,lat=lat,ax=ax,tx=tx,g=g,g2=w+f*.110+m*.039+np.cross(f,m)*((g-w)@np.cross(f,m)))
    g=Rig(names,parent,rest,hand); from model import TIPS; import handbook; g.fingers=HD.Hands(names,rest,TIPS); g.book=handbook; return g
