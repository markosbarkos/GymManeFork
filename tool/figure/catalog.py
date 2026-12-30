"""the exercises of the app, read from its own catalogue"""
import re
from here import APP
def load():
    s=open(APP+'/lib/catalog/exercise_catalog.dart').read(); D={}
    for i,b in re.findall(r"Exercise\(\s*id: '([^']+)',(.*?)\n  \),",s,re.S):
        q=r"(?:'((?:[^'\\]|\\.)*)'|\"([^\"]*)\")"; g=lambda k:(lambda m:(m.group(1) or m.group(2) or '') if m else '')(re.search(k+r":\s*"+q,b)); st=[x or y for x,y in re.findall(q,b[b.index('steps: ['):])]
        D[i]=dict(name=g('name'),art=g('art'),eq=g('equipment'),pri=g('primary'),lvl=g('difficulty'),steps=st)
    return D
def rows(): return [(i,x['name'],x['pri'],x['eq'],x['lvl'],x['art'],x['steps']) for i,x in load().items()]
def slugs(): return sorted({x['art'] for x in load().values() if x['art']})
if __name__=='__main__':
    D=load(); print(len(D),'exercises,',len(slugs()),'drawings')
