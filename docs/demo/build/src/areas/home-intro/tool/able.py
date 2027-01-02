"""How many exercises of the app one can do with which things: reads the list and the needs of the real app, writes 08-able.js. python3 able.py <app> <08-able.js>"""
import re,sys,json
from collections import Counter
app,out=sys.argv[1:3]; s=open(app+'/lib/catalog/exercise_catalog.dart').read(); it=open(app+'/lib/catalog/items.dart').read()
ex=re.findall(r"id: '([^']+)',\s*name: (?:'(?:[^'\\]|\\.)*'|\"[^\"]*\"),\s*primary: '[^']*',(?:\s*secondary: \[[^\]]*\],)?\s*equipment: '([^']+)'",s)
needs=dict(re.findall(r"^  '([^']+)': '([^']*)',$",it.split("_needs = {")[1],re.M)); kit=set(re.findall(r"'([^']+)'",s.split('kNeedsKit = {')[1].split('}')[0]))
own=dict(re.findall(r"'(\w+)': '(\w+)'",it.split('_gearItem = {')[1].split('}')[0]))
n=Counter((g,needs.get(i,own.get(g,'')),int(i in kit)) for i,g in ex)
open(out,'w').write("/* made by tool/able.py from the 606 exercises of the app: [equipment, what it needs, can always be done outdoors, how many] */\nconst ABLE="+json.dumps([[g,w,k,c] for (g,w,k),c in sorted(n.items())],separators=(',',':'))+";\n")
print(len(ex),len(n),Counter(g for _,g in ex))
