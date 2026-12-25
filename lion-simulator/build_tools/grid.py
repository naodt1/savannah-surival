import sys
from PIL import Image,ImageDraw
D=sys.argv[1]
def g(n,w,h,sc,ha,hs,va,h0,v0):   # sc = metres across width; hs = sign of horizontal axis
    im=Image.open(f'{D}/{n}.png').convert('RGB'); d=ImageDraw.Draw(im); px=w/sc
    k=-20
    while k<=20:
        t=k*.1
        x=w/2+hs*(t-h0)*px; y=h/2-(t-v0)*px; c=(255,60,60) if k%5==0 else (120,150,230)
        if 0<=x<w: d.line([(x,0),(x,h)],fill=c); d.text((x+2,2),f'{ha}{t:.1f}',fill=(0,0,0))
        if 0<=y<h: d.line([(0,y),(w,y)],fill=c); d.text((2,y+1),f'{va}{t:.1f}',fill=(0,0,0))
        k+=1
    im.save(f'{D}/{n}_g.png')
g('v_right',1500,660,2.5,'y',1,'z',0,.52); g('v_left',1500,660,2.5,'y',-1,'z',0,.52); g('v_top',1500,780,2.5,'y',1,'x',0,0); g('v_front',1200,1050,1.25,'x',-1,'z',0,.52)
