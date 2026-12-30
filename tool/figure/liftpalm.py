"""liftpalm.py [slugs] : hands that stand on the floor and lift their heel while they stand (cm, moment): the arm is too short for where the body goes"""
from here import HERE,TMP
import sys; from floor import *; import floor as FL_
_HI={s:np.where(GP=='hand'+s)[0] for s in 'LR'}
if __name__=='__main__':
    L=sys.argv[1:] or open(HERE+'/data/use.txt').read().split(); R_=[]
    for n in L:
        try: d=load(n)
        except Exception as x: print(n,x); continue
        m=d['mode']; U=[0.] if m=='hold' else np.linspace(0,1,49)
        for s in 'LR':
            W=[];Lo=[]
            for u in U:
                RR,XX,_,_=key(d,u); j=IX['hd'+s]; W.append(XX[j]); ix=_HI[s]; P=np.einsum('vb,bij,vj->vi',WW[ix],RR,V[ix])+WW[ix]@(XX-np.einsum('bij,bj->bi',RR,rig.rest)); Lo.append(P[:,1].min())
            W=np.array(W); Lo=np.array(Lo); st=(Lo<.025)&(Lo>-.03)
            if st.sum()<3 and m!='hold': continue
            if m=='hold': 
                if Lo[0]<.025 and W[0,1]>.055: R_.append((W[0,1]*100-3,n,s,0.))
                continue
            lo=W[st,1].min()
            if lo>.045: continue
            z=W[st&(W[:,1]<lo+.006)][:,[0,2]].mean(0); near=st&(np.hypot(*(W[:,[0,2]]-z).T)<.05); up=(W[:,1]-lo)*near; k=int(up.argmax())
            if up[k]>.008: R_.append((up[k]*100,n,s,float(U[k])))
    for a,n,s,u in sorted(R_,reverse=True): print(f'{a:5.1f} cm {n} {s} at {u:.2f}')
