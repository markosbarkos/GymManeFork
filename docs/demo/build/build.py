#!/usr/bin/env python3
"""Puts the demo together: python3 build.py  ->  out/index.html, out/img/
src/base   the demo as the owner approved it (bell, pop-ups, sheet, Home, course, profile, bar)
src/kit    the parts every new page is made of
src/areas  one folder for each part of the app, each in its own scope
src/data   icons (Phosphor)          sounds/  the owner's sounds          img/  drawings and pictures"""
import base64,glob,json,os,re,shutil,sys
H=os.path.dirname(os.path.abspath(__file__)); R=lambda p:open(os.path.join(H,p),encoding='utf-8').read(); G=lambda p:sorted(glob.glob(os.path.join(H,p),recursive=True))
rel=lambda p:os.path.relpath(p,H)
css=''.join(R(rel(p)) for p in G('src/base/*.css')+G('src/kit/*.css')+G('src/areas/*/*.css'))
base=G('src/base/*.js'); last=[p for p in base if os.path.basename(p)>='90']; first=[p for p in base if p not in last]
js=''.join(R(rel(p)) for p in first)+''.join(R(rel(p))+'\n' for p in G('src/kit/*.js'))
only=[a[5:].split(',') for a in sys.argv if a.startswith('only=')]; only=only[0] if only else None
for d in G('src/areas/*/'):
    if only and os.path.basename(d.rstrip('/')) not in only: continue
    parts=G(rel(d)+'/*.js')
    if parts: js+=f'/* ---- {os.path.basename(d.rstrip("/"))} ---- */\n{{\n'+''.join(R(rel(p)).rstrip()+'\n' for p in parts)+'}\n'
js+=''.join(R(rel(p)) for p in last)
icons=json.loads(R('src/data/icons.json')); more=os.path.join(H,'src/data/icons-more.json')
if os.path.exists(more): icons.update(json.load(open(more)))
snd={os.path.basename(p)[:-4]:base64.b64encode(open(p,'rb').read()).decode() for p in G('sounds/*.mp3')}
for k in ('moves','foods','dishes','body'): js=js.replace('@'+k.upper()+'@',R('src/data/'+k+'.json').replace('\n',''))
js=js.replace('@ICONS@',json.dumps(icons,separators=(',',':'))).replace('@SOUNDS@',json.dumps(snd))
body=R('src/base/body.html'); pages=''.join(R(rel(p)) for p in G('src/areas/*/*.html'))
if pages: body=body.replace('<div id="pick" class="join">',pages+'<div id="pick" class="join">',1)
t=R('src/base/head.html')+css+body+'<script>\n{\n'+js+R('src/base/tail.html')
args=[a for a in sys.argv[1:] if '=' not in a]; out=os.path.join(H,args[0] if args else 'out'); os.makedirs(out,exist_ok=True); open(os.path.join(out,'index.html'),'w',encoding='utf-8').write(t); ln=os.path.join(out,'img')
if not os.path.exists(ln): os.symlink(os.path.join(H,'..','img'),ln)
used=set(re.findall(r"""(?:\bic\(|\bi: ?|dot\(\{ ?i: ?)['"]([A-Za-z0-9-]+)['"]""",js)); miss=sorted(u for u in used if u not in icons and len(u)>1)
ids=re.findall(r"(?<![\w.])(?:page|door)\('([\w-]+)'",js); twice=sorted({i for i in ids if ids.count(i)>1}); doors=set(re.findall(r"(?:(?<![\w.])go\(|\bgo: ?|swapTo\()'([\w-]+)'",js))-set(ids)-{'home','exercises','health','food','course','profile'}
if twice: print('TWICE:',twice)
if doors: print('doors without a room:',' '.join(sorted(doors)))
print(len(ids),'pages and doors |',len(t)//1024,'KB','| icons not there:',miss if miss else 'none')
