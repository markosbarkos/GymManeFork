import numpy as np, json, os
D=__import__('os').environ.get('MAKEHUMAN','makehuman')+'/makehuman/data/'
def load_obj(p):
    V=[]; F=[]; G=[]; g=None
    for l in open(p):
        if l.startswith('v '): V.append([float(x) for x in l.split()[1:4]])
        elif l.startswith('g '): g=l.split()[1]
        elif l.startswith('f '):
            F.append([int(x.split('/')[0])-1 for x in l.split()[1:]]); G.append(g)
    return np.array(V),F,G
def target(V,name,w=1.0):
    p=D+'targets/'+name+'.target'
    a=np.array([[float(x) for x in l.split()] for l in open(p) if l.strip() and not l.startswith('#')])
    if a.size: V[a[:,0].astype(int)]+=w*a[:,1:4]
def human(muscle=0.85,weight=0.45,height=0.55,ideal=0.8,extra=()):
    V,F,G=load_obj(D+'3dobjs/base.obj'); V0=V.copy()
    target(V,'macrodetails/caucasian-male-young',1.0)
    # muscle, weight in 0..1 with 0.5 = average
    mm={'min':max(0,1-2*muscle),'max':max(0,2*muscle-1)}; mm['average']=1-mm['min']-mm['max']
    ww={'min':max(0,1-2*weight),'max':max(0,2*weight-1)}; ww['average']=1-ww['min']-ww['max']
    for m,a in mm.items():
        for w,b in ww.items():
            if a*b>0:
                target(V,f'macrodetails/universal-male-young-{m}muscle-{w}weight',a*b)
                h='max' if height>.5 else 'min'; hv=abs(2*height-1)
                p=f'macrodetails/height/male-young-{m}muscle-{w}weight-{h}height'
                if hv>0 and os.path.exists(D+'targets/'+p+'.target'): target(V,p,a*b*hv)
                p=f'macrodetails/proportions/male-young-{m}muscle-{w}weight-idealproportions'
                if ideal>0 and os.path.exists(D+'targets/'+p+'.target'): target(V,p,a*b*ideal)
    for n,w in extra: target(V,n,w)
    return V,F,G
if __name__=='__main__':
    V,F,G=human()
    body=[f for f,g in zip(F,G) if g=='body']
    ids=sorted({i for f in body for i in f}); print('body verts',len(ids),'faces',len(body), 'quads',sum(len(f)==4 for f in body))
    b=V[ids]; print('size',b.min(0),b.max(0),(b.max(0)-b.min(0)))
    print(os.listdir(D+'targets/macrodetails/proportions')[:4])
