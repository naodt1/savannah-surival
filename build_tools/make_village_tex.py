"""Pictures for the village: village/thorn.png (four dry acacia branches with their long white thorns), village/mud.png + mud_relief.png (dung and mud plaster, 2 m wide, repeats)
Run: python3 build_tools/make_village_tex.py"""
import numpy as np,os,math
from PIL import Image,ImageDraw,ImageFilter
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter,map_coordinates
V=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','village')
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
# ------------------------------------------------ thorns
T=1536; rng=np.random.default_rng(11)
def tile(kind):
    im=Image.new('RGBA',(T,T),(0,0,0,0)); d=ImageDraw.Draw(im)
    def seg(a,b,w,c):
        d.line([a,b],fill=tuple(int(v*.55) for v in c)+(255,),width=max(int(w),2)); r=w/2; d.ellipse([b[0]-r,b[1]-r,b[0]+r,b[1]+r],fill=tuple(int(v*.55) for v in c)+(255,))
        if w>5: o=w*.17; d.line([(a[0],a[1]-o),(b[0],b[1]-o)],fill=tuple(int(v) for v in c)+(255,),width=max(int(w*.5),1))
    def thorn(p,a,l):
        q=(p[0]+math.cos(a)*l,p[1]+math.sin(a)*l); n=(-math.sin(a)*3.6,math.cos(a)*3.6); k=rng.uniform(.72,1.0); d.polygon([(p[0]+n[0],p[1]+n[1]),(p[0]-n[0],p[1]-n[1]),q],fill=(int(188*k),int(174*k),int(150*k),255))
    def grow(p,a,l,w,depth):
        c=np.array([134,114,94])*rng.uniform(.68,1.15); n=max(int(l/34),2); st=l/n
        for i in range(n):
            f=i/n; a+=rng.normal(0,.13); q=(p[0]+math.cos(a)*st,p[1]+math.sin(a)*st)
            if not(20<q[0]<T-20 and 20<q[1]<T-20): return
            ww=w*(1-.75*f); seg(p,q,ww,c)
            if depth>0 or f>.25:
                for s in (1,-1):
                    if rng.random()<.5: thorn(q,a+s*rng.uniform(.9,1.5),rng.uniform(26,62))
            if depth<3 and rng.random()<(.44 if kind>1 else .42)*(1-.32*depth): grow(q,a+rng.choice([-1,1])*rng.uniform(.45,1.15),l*(1-f)*rng.uniform(.45,.75)+60,ww*.62,depth+1)
            p=q
    if kind==0: grow((60,T*.5),0,T*.90,26,0); grow((90,T*.55),.25,T*.6,14,1)
    if kind==1: grow((60,T*.62),-.12,T*.90,22,0); grow((80,T*.40),.05,T*.75,18,0)
    if kind==2:
        for k in range(3): grow((60+rng.uniform(0,200),T*(.2+.28*k)),rng.normal(0,.25),T*rng.uniform(.6,.85),rng.uniform(16,28),0)
    if kind==3:
        for k in range(6): e=k%2==0; grow((rng.uniform(40,T*.55) if e else rng.uniform(T*.45,T-40),rng.uniform(T*.08,T-30)),rng.normal(0,.45)+(0 if e else math.pi),T*rng.uniform(.4,.7),rng.uniform(12,24),0)
    return im.resize((512,512),Image.LANCZOS)
A=Image.new('RGBA',(1024,1024)); [A.paste(tile(k),((k%2)*512,(k//2)*512)) for k in range(4)]
a=np.asarray(A).astype(np.float32); al=a[...,3:]/255; bl=np.stack([gaussian_filter(a[...,i]*al[...,0],9) for i in range(3)],-1)/(gaussian_filter(al[...,0],9)[...,None]+1e-3); m=ss(0,.02,gaussian_filter(al[...,0],9))[...,None]; bg=bl*m+np.array([84,72,60])*(1-m)
rgb=a[...,:3]*ss(.2,.8,al)+bg*(1-ss(.2,.8,al)); Image.fromarray(np.concatenate([rgb,a[...,3:]],-1).clip(0,255).astype('uint8')).save(f'{V}/thorn.png'); print('thorn cover',[(np.asarray(A)[(k//2)*512:(k//2)*512+512,(k%2)*512:(k%2)*512+512,3]>110).mean().round(2) for k in range(4)])
# ------------------------------------------------ mud
N=1024; r=np.random.default_rng(5); y,x=np.mgrid[0:N,0:N]/N
def noise(f,s=0):
    g=np.random.default_rng(100+s+f).random((f,f)); u=np.stack([y*f,x*f]); i=np.floor(u); t=u-i; t=t*t*(3-2*t); return map_coordinates(g,(i+t),order=1,mode='grid-wrap')-.5
def fbm(f,s=0): return noise(f,s)+.5*noise(f*2,s+1)+.25*noise(f*4,s+2)+.125*noise(f*8,s+3)
def cells(n,s,wx,wy):
    c=np.random.default_rng(s).random((n,2)); q=np.stack([(x+wx)%1,(y+wy)%1],-1).reshape(-1,2); d,i=cKDTree(c,boxsize=1).query(q,k=2,workers=-1); w=c[i[:,0]]-c[i[:,1]]; w-=np.round(w); return ((d[:,1]**2-d[:,0]**2)/(2*np.linalg.norm(w,axis=1)+1e-9)).reshape(N,N),i[:,0].reshape(N,N)
wx,wy=.018*fbm(9,1)+.006*noise(60,8),.018*fbm(9,4)+.006*noise(60,9); e1,i1=cells(120,1,wx,wy); e2,i2=cells(900,2,wx*.7,wy*.7); on=ss(-.12,.22,fbm(5,20)); w1=.0013+.0012*noise(12,3); big=(1-ss(.0,w1+.0010,e1))*(.35+.65*on); small=(1-ss(0,.0010,e2))*ss(.0,.35,fbm(4,30))*.7
crack=np.maximum(big,small); H=.55*fbm(6,40)+.25*fbm(24,44)+.10*noise(180,3); H+=.05*(np.random.default_rng(3).random(120)[i1]-.5)*on
sm=np.sin((y*17+x*2+2.2*fbm(3,50))*2*np.pi)*ss(0,.3,fbm(4,55)); H+=.05*sm*.6                                                     # strokes of the hand
sticks=np.exp(-((((y*8+.10*noise(4,60)*4)%1)-.5)/.16)**2); H+=.10*sticks*ss(-.05,.3,fbm(3,65))                                   # the frame shows through
img=Image.new('L',(N*2,N*2),0); d=ImageDraw.Draw(img); tone=Image.new('L',(N*2,N*2),0); d2=ImageDraw.Draw(tone)
for k in range(3600):                                                                                                         # chopped straw in the plaster
    px,py=r.random(2)*N*2; an=r.normal(0,1.0); l=r.uniform(14,64); q=(math.cos(an)*l,math.sin(an)*l); v=int(r.uniform(90,255))
    for ox in (-N*2,0,N*2):
        for oy in (-N*2,0,N*2):
            if -80<px+ox<N*2+80 and -80<py+oy<N*2+80: d.line([(px+ox,py+oy),(px+ox+q[0],py+oy+q[1])],fill=255,width=3); d2.line([(px+ox,py+oy),(px+ox+q[0],py+oy+q[1])],fill=v,width=3)
st=np.asarray(img.resize((N,N),Image.LANCZOS))/255.; tn=np.asarray(tone.resize((N,N),Image.LANCZOS))/255.; st=st*ss(-.35,.15,fbm(7,70)); H+=.07*st
H2=H-1.0*big-.55*small; base=np.array([.400,.325,.250]); C=base*(1+.42*fbm(4,80)+.22*fbm(16,84)+.16*noise(200,6))[...,None]; warm=ss(-.1,.4,fbm(3,90))[...,None]; C=C*(1-warm*.55)+C*np.array([1.16,.98,.80])*warm*.55; C*=(1+.10*(np.random.default_rng(3).random(120)[i1]-.5)*on)[...,None]
C=C*(1-st[...,None]*.62)+np.array([.70,.585,.395])*(.35+.75*tn[...,None])*st[...,None]*.62; C*=(1-.72*np.clip(crack,0,1))[...,None]
Image.fromarray((C.clip(0,1)*255).astype('uint8')).save(f'{V}/mud.png'); gx=(np.roll(H2,-1,1)-np.roll(H2,1,1)); gy=(np.roll(H2,-1,0)-np.roll(H2,1,0)); k=3.2; n=np.stack([-gx*k,gy*k,np.ones_like(gx)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); Image.fromarray(((n*.5+.5)*255).round().astype('uint8')).save(f'{V}/mud_relief.png')
