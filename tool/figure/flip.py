"""flip.py slug [L|R] [arm|leg] : what the arm or leg does key by key"""
import sys,io,contextlib; from here import HERE,TMP
with contextlib.redirect_stdout(io.StringIO()): from moves_true import *
def show(slug,sd='L',what='arm',keys=None):
    e=BOOK[slug]; loop=e.mode=='loop'; K=getattr(e,'keys',48) if loop else 33; U=np.arange(K)/K if loop else np.linspace(0,1,K); print(slug,e.mode,sd,what)
    for i,u in enumerate(U):
        if keys and i not in keys: continue
        c=e.solve(float(u)); I=c.info; X=c.XX; R=c.RR
        if what=='arm':
            uu=nrm(X[IX['fa'+sd]]-X[IX['sh'+sd]]); Rc=R[IX['sp5']]; l=Rc.T@uu; fd=c.ax(sd,'f'); lat=c.ax(sd,'lat'); w=nrm(X[IX['hd'+sd]]-X[IX['fa'+sd]]); a=c.p.get('arm'+sd,{})
            print(f"{i:2d} el {I['el'+sd]:5.0f} tu {I['tu'+sd]:5.0f} tw {I['tw'+sd]:5.0f} reach {I['arm'+sd]:.3f} | upper arm in chest {l.round(2)} | hand {X[IX['hd'+sd]].round(3)} fingers {fd.round(2)} lat {lat.round(2)} f.w {fd@w:.2f} | e {np.round(a.get('e',(0,0,0)),2)} {'fk '+str(np.round(a['fk'],0)) if 'fk' in a and 'g' not in a and 'w' not in a else ''}")
        else:
            uu=nrm(X[IX['ca'+sd]]-X[IX['th'+sd]]); Rc=R[IX['pelvis']]; l=Rc.T@uu; a=c.p.get('leg'+sd,{})
            print(f"{i:2d} knee {I['kn'+sd]:5.0f} reach {I['leg'+sd]:.3f} | thigh in pelvis {l.round(2)} | ankle {X[IX['ft'+sd]].round(3)} foot z {(R[IX['ft'+sd]]@np.array([0,0,1.])).round(2)} foot y {(R[IX['ft'+sd]]@np.array([0,1.,0])).round(2)} | k {np.round(a['k'],2) if a.get('k') is not None else None} {'fk '+str(np.round(a['fk'],0)) if 'fk' in a else ''}")
if __name__=='__main__':
    s,sd,w=sys.argv[1],(sys.argv[2] if len(sys.argv)>2 else 'L'),(sys.argv[3] if len(sys.argv)>3 else 'arm'); k=[int(x) for x in sys.argv[4].split(',')] if len(sys.argv)>4 else None
    if k and len(k)==2: k=list(range(k[0],k[1]+1))
    show(s,sd,w,k)
