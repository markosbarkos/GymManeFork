import json,sys,io,base64; sys.path.insert(0,'.')
from draw import png
from PIL import Image
o=json.load(open('o.json')); m=json.load(open('m.json'))
K='mat chair pack band dumb bar bigtable pbench dip bench barbell cable pulldown legpress kettle rope rings box ball vest plate smith legcurl legext rower ez treadmill bike elliptical stairs ski airbike climber swimbench chestpress shoulderpress pecdeck hipmachine calf hack beltsquat kickback backext preacher assist rowmachine lateral curlmachine trimachine revhyper kneechair tbar trapbar ropes gripper bicycle pool'.split()
S=192; C=8; R=-(-len(K)//C); A=Image.new('L',(C*S,R*S),0)
for i,k in enumerate(K):
    if k in('pack','vest','pool'): a=Image.open(k+'.png').resize((S,S),Image.LANCZOS).split()[3]
    else: a=png(o['bench2' if k=='bench' else k],S,ss=5,fat=.0085)[0]
    A.paste(a,(i%C*S,i//C*S))
def enc(a,q=70):
    im=Image.merge('RGBA',[Image.new('L',a.size,255)]*3+[a]); b=io.BytesIO(); im.save(b,'WEBP',quality=q,alpha_quality=72,method=6); return b.getvalue()
out={'things':enc(A)}
for k in('home','outdoors','gym'): a=png(o[k],780,ss=4,fat=.0018,pad=.01)[0]; a=a.crop(a.getbbox()); out[k]=enc(a); print(k,a.size)
a=png(m['man'],1000,ss=4,fat=0,pad=.005)[0]; a=a.crop(a.getbbox()); print('man',a.size); out['man']=enc(a)
for k,v in out.items(): print(k,len(v))
js='/* made by tool/ (things.py, main2.dart, draw.py, pack.py): every thing of "What can you use?" in one picture, the three places, the person. Do not change by hand */\nconst HI={'+','.join(f"{k}:'data:image/webp;base64,{base64.b64encode(v).decode()}'" for k,v in out.items())+'},THINGS=\''+' '.join(K)+"'.split(' ');\n"
open('/opt/sdk/run5/demo/src/areas/home-intro/05-pictures.js','w').write(js); print(len(js)//1024,'KB')
