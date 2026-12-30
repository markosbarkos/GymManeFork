"""make.py slug ... : solves movements, puts them into the app's files and draws a picture of each to look at"""
import sys,subprocess,os
from here import HERE,TMP
L=sys.argv[1:]
if not L: raise SystemExit(__doc__)
def run(*a): print('>',*a); subprocess.run([sys.executable,HERE+'/'+a[0],*a[1:]],check=True)
run('bake.py',*L); run('patch.py',*L)
for s in L: run('dview.py',f'{TMP}/{s}.png','400','4',f'{s}@0,.33,.67,1'); print('picture:',f'{TMP}/{s}.png')
