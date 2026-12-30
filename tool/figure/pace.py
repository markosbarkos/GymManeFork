"""pace.py : the tempo of each drawing next to the seconds the app counts for one rep"""
import re,sys,pickle; from here import HERE,TMP,APP; import tempo
A=APP+'/lib/'
c=open(A+'catalog/exercise_catalog.dart').read(); g=open(A+'catalog/guide_moves.dart').read()
def st(s,k): i=s.index(k); return set(re.findall(r"'([^']+)'",s[i:s.index('};',i)]))
fast=st(g,'kFastMoves'); flow=st(g,'kSlowFlows'); i=g.index('kRepPace'); own={a:float(b) for a,b in re.findall(r"'([^']+)': ([0-9.]+)",g[i:g.index('};',i)])}; slow=st(c,'kSlowReps'); i=c.index('kExerciseModes'); modes=dict(re.findall(r"'([^']+)':\s*'([^']+)'",c[i:c.index('};',i)]))
E=[]
for b in re.split(r'\n  (?:const )?Exercise\(',c)[1:]:
    f=lambda k:(re.search(k+r": '([^']*)'",b) or [None,''])[1]
    E.append((f('id'),f('art'),f('equipment'),f('name')))
print(len(E))
for id_,art,eq,nm in E:
    if not art: continue
    m=pickle.load(open(HERE+f'/baked/{art}.pkl','rb'))['mode']; s=tempo.of(art,m)[0]; md=modes.get(id_,'')
    p=1.56 if id_ in fast or md=='cardio' else 5 if id_ in flow else own[id_] if id_ in own else 6 if id_ in slow else 3 if eq in('Bodyweight','Band') else 4
    if md=='time': kind='time'
    elif md=='cardio' or id_ in fast: kind='move'
    else: kind='reps'
    r=s/p
    flag=''
    if kind=='reps' and min(abs(s/k/p-1) for k in ((1,2) if m=='loop' else (1,)))>=.4: print('TEST',id_,art,m,s,p)
    if m=='rep' and (kind=='reps' and s!=3.0): flag='REP'
    if m=='loop' and kind=='reps' and not (.55<=r<=1.45 or 1.4<=r<=2.35): flag='LOOP'
    if m=='rep' and kind!='reps': flag='REP in '+kind
    if flag: print(f'{flag:12s} {id_:34s} {art:36s} drawing {s:5.2f}  app {p:4.1f}  x{r:4.2f} {kind}')
