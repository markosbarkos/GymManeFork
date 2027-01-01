import json,sys
from PIL import Image,ImageDraw,ImageFont,ImageFilter
def png(o,S=240,ss=4,pad=.03,fat=.011):
    xy,ix=o['xy'],o['ix']
    if not ix: return None
    used=set(ix); xs=[xy[2*i] for i in used]; ys=[xy[2*i+1] for i in used]; x0,x1,y0,y1=min(xs),max(xs),min(ys),max(ys); k=S*ss*(1-2*pad)/max(x1-x0,y1-y0); ox=(S*ss-(x1-x0)*k)/2-x0*k; oy=(S*ss-(y1-y0)*k)/2-y0*k
    im=Image.new('L',(S*ss,S*ss),0); d=ImageDraw.Draw(im)
    for i in range(0,len(ix),3): d.polygon([(xy[2*j]*k+ox,xy[2*j+1]*k+oy) for j in ix[i:i+3]],fill=255,outline=255)
    f=ImageFilter.MaxFilter
    g=int(round(S*ss*fat)); g+=1-g%2
    if g>1: im=im.filter(f(g))
    return im.resize((S,S),Image.LANCZOS),k
if __name__=='__main__':
    o=json.load(open('o.json')); C=8; n=len(o); W=Image.new('RGB',(C*170,-(-n//C)*185),(28,28,28)); d=ImageDraw.Draw(W)
    for i,(k,v) in enumerate(o.items()):
        r=png(v,160,fat=.004 if k in('home','gym','outdoors') else .011); x,y=i%C*170,i//C*185
        if r: W.paste(Image.new('RGB',(160,160),(255,255,255)),(x+5,y+5),r[0])
        d.text((x+8,y+168),k+('' if r else ' EMPTY'),fill=(150,200,160))
    W.save('sheet.png')
