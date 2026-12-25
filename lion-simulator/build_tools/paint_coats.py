"""Turns the horse texture into a zebra and the deer texture into an impala: every texel is coloured by where it sits on the body.
Also adds the impala's horns to its mesh. Run with python3 after extract_more.py"""
import numpy as np,os
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'out'); PREY=os.path.join(HERE,'..','prey'); np.seterr(all='ignore')
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def posmap(name,R):
    d=np.load(f'{OUT}/{name}_raw.npz'); V,F,uv,M=d['V'],d['F'],d['uv'],d['mat']; F=F[M[F[:,0]]==0]; P=np.zeros((R,R,3),np.float32); hit=np.zeros((R,R),bool)
    for f in F:
        t=uv[f]*[R,-R]+[0,R]; x0,y0=np.floor(t.min(0)-1.5).astype(int); x1,y1=np.ceil(t.max(0)+1.5).astype(int); x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,R-1),min(y1,R-1)
        if x1<x0 or y1<y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); a,b,c=t; D=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(D)<1e-9: continue
        u=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/D; v=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/D; e=1.2/np.sqrt(abs(D)); m=(u>=-e)&(v>=-e)&(u+v<=1+e); inside=(u>=0)&(v>=0)&(u+v<=1)
        m&=inside|~hit[y0:y1+1,x0:x1+1]; q=V[f[0]]+u[...,None]*(V[f[1]]-V[f[0]])+v[...,None]*(V[f[2]]-V[f[0]]); P[y0:y1+1,x0:x1+1][m]=q[m]; hit[y0:y1+1,x0:x1+1]|=m
    return P,hit
rng=np.random.default_rng(4); G=rng.random((24,24,24))
def noise(P,f):
    q=P*f+40; i=np.floor(q).astype(int); t=q-i; t=t*t*(3-2*t); r=0
    for k in range(8):
        o=[(k>>j)&1 for j in range(3)]; w=1
        for j in range(3): w=w*(t[...,j] if o[j] else 1-t[...,j])
        r=r+w*G[(i[...,0]+o[0])%24,(i[...,1]+o[1])%24,(i[...,2]+o[2])%24]
    return r-.5
def stripes(P):
    """signed stripe value (>0 black) for a point on the horse, in its own coordinates (y forward, z up)"""
    x,y,z=P[...,0],P[...,1],P[...,2]; w1=noise(P,3.)*.10+noise(P,8.)*.028
    body=y/.125; th=np.arctan2(-(y+.42),z-1.05); hr=.36; haunch=(-.42-np.clip(th,0,np.pi/2)*hr)/.125
    s=np.where(y<-.42,haunch,body)
    hl=(-.42-np.pi/2*hr)/.125-(1.05-z)/.085; s=np.where((y<-.42)&(z<1.05),hl,s)
    an=(y-.40)*.62+(z-1.50)*.78; neck=.40/.125+an/.115; s=s*(1-ss(-.02,.16,an))+neck*ss(-.02,.16,an)
    leg=.25/.125+(1.0-z)/.075; k=ss(1.08,.92,z)*(y>-.3); s=s*(1-k)+leg*k
    hx=(y-.88)*.69-(z-2.02)*.73; hy=(y-.88)*.73+(z-2.02)*.69; hd=ss(.02,.12,hx*.7+(y-.88)*.5)*(z>1.52)*(y>.6)
    face=(hy+.22*hx)/.047+np.abs(x+.07)/.05; s=s*(1-hd)+face*hd
    v=np.sin(2*np.pi*(s+w1*4.2))+noise(P,5.)*.35
    v=v-1.4*ss(.16,.02,np.abs(x))*ss(1.10,1.0,z)*(z>.93)*(np.abs(y+.2)<.5)       # pale belly
    v=np.where(hd>.5,v-.1,v); muz=ss(.36,.42,hx+hy*.15)*(hd>.5); v=v*(1-muz)+1.2*muz
    return v,z
if __name__=='__main__':
    R=2048
    def base(n): im=np.asarray(Image.open(f'{PREY}/{n}_body.png').convert('RGB').resize((R,R),Image.LANCZOS)).astype(np.float32)/255; return im
    src=os.path.join(OUT,'coat_src')
    os.makedirs(src,exist_ok=True)
    for n in ('zebra','impala'):
        if not os.path.exists(f'{src}/{n}.png'): Image.open(f'{PREY}/{n}_body.png').save(f'{src}/{n}.png')
    load=lambda n:np.asarray(Image.open(f'{src}/{n}.png').convert('RGB').resize((R,R),Image.LANCZOS)).astype(np.float32)/255
    P,hit=posmap('zebra',R); im=load('zebra'); lum=im.mean(-1); lum=np.clip(lum/np.median(lum[hit]),.45,1.25); v,z=stripes(P); b=ss(-.10,.14,v)[...,None]; fine=1+noise(P,60.)[...,None]*.16
    white=np.array([.84,.79,.71]); black=np.array([.085,.07,.062]); c=(white*(1-b)+black*b)*(lum[...,None]**.8)*fine; hoof=ss(.095,.085,z)[...,None]; c=c*(1-hoof)+np.array([.12,.10,.09])*hoof
    c[~hit]=.4; Image.fromarray((np.clip(c,0,1)*255).astype('uint8')).save(f'{PREY}/zebra_body.png'); Image.new('RGB',(8,8),(16,11,9)).save(f'{PREY}/zebra_horn.png')
    P,hit=posmap('impala',R); im=load('impala'); lum=im.mean(-1); x,y,z=P[...,0],P[...,1],P[...,2]; n=noise(P,9.)*.05; g=np.clip(lum/np.median(lum[hit]),.3,1.6)[...,None]
    back=np.array([.66,.45,.28]); flank=np.array([.76,.56,.36]); pale=np.array([.88,.83,.74]); mid=.03-(.12)*ss(.3,-.9,y); dx=np.abs(x-mid); body=(y<.45)&(z>.72)
    line=1.16+.05*np.clip(y,-1,.4)+n; k=ss(line+.055,line-.055,z)[...,None]; c=back*(1-k)+flank*k; bl=.90+n+.06*ss(-.4,-.8,y); leg0=np.maximum(ss(.12,.15,np.abs(y-.02)),ss(.10,.07,dx))*ss(-.74,-.66,y); k=(ss(bl+.012,bl-.012,z)*body*(z>.74)*leg0)[...,None]; c=c*(1-k)+pale*k
    leg=(z<=.74)[...,None]; c=np.where(leg,flank*.96,c); nk=ss(.35,.55,y)[...,None]; c=c*(1-nk)+(np.array([.62,.39,.21])*(1-.0))*nk; th=(ss(.55,.75,y)*ss(1.17,1.12,z))[...,None]; c=c*(1-th)+pale*th
    c=c*(.45+.55*np.clip(g,.55,1.35)); face=ss(.80,.92,y)[...,None]; c=c*(1-face)+np.clip(im*np.array([1.75,1.45,1.15]),0,1)*face
    dark=np.array([.07,.05,.045]); rump=ss(.022,.012,np.abs(np.abs(x+.17)-.085))*ss(-1.0,-1.03,y)*(z>.85)*(z<1.30); tail=ss(.016,.006,np.abs(x+.18))*(y<-1.10)*(z>.95); heel=ss(.24,.22,z)*ss(.13,.15,z)*(y<-1.08); hoof=ss(.075,.065,z); ear=(np.abs(x-.09)>.24)*(z>1.42)*(y>.7)
    k=np.clip(rump+tail+heel+hoof+ear,0,1)[...,None]; w=((y<-1.08)&(z>.95)&(tail<.5))[...,None]*.8; c=c*(1-w)+pale*w; c=c*(1-k)+dark*k; c*=1+noise(P,70.)[...,None]*.14; c[~hit]=.4
    Image.fromarray((np.clip(c,0,1)*255).astype('uint8')).save(f'{PREY}/impala_body.png')
    # lyre horns: up and back, out, then in and forward, ringed
    d=np.load(f'{OUT}/impala_raw.npz'); V,F,uv,M=d['V'],d['F'],d['uv'],d['mat']; keep=M==0; V,uv=V[keep],uv[keep]; F=F[(M[F]==0).all(1)]; Vn,Fn,Un=[V],[F],[uv]; o=len(V)
    for sg in (1,-1):
        C=np.array([[.050,.86,1.42],[.060,.80,1.56],[.125,.70,1.70],[.200,.60,1.86],[.205,.56,2.02],[.165,.58,2.17],[.140,.64,2.30]]); t=np.linspace(0,1,46); a=np.linspace(0,1,7); K=np.array([[np.polyval(np.polyfit(a,C[:,j],5),q) for j in range(3)] for q in t]); K[:,0]=.09+sg*K[:,0]
        T=np.gradient(K,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); S=np.cross(T,[1,0,0]); S/=np.linalg.norm(S,axis=1,keepdims=True); B=np.cross(T,S); r=.031*(1-t)**.75+.003; r=r*(1+.13*np.sign(np.sin(t*np.pi*30))*(t<.72)); n=10; pts=[]; us=[]
        for i in range(46):
            for j in range(n+1): an=2*np.pi*j/n; pts.append(K[i]+(S[i]*np.cos(an)+B[i]*np.sin(an))*r[i]); us.append((j/n,t[i]))
        f=[]
        for i in range(45):
            for j in range(n): q=o+i*(n+1)+j; f+=[(q,q+1,q+n+1),(q+1,q+n+2,q+n+1)]
        Vn.append(np.array(pts)); Un.append(np.array(us)); Fn.append(np.array(f)); o+=len(pts)
    V2=np.concatenate(Vn); np.savez(f'{OUT}/impala_raw.npz',V=V2,F=np.concatenate(Fn),uv=np.concatenate(Un),mat=np.r_[np.zeros(len(V),int),np.ones(len(V2)-len(V),int)])
    y=np.linspace(0,1,256)[:,None]; h=(.16+.10*(np.sin(y*np.pi*30)>0)*(y>.28)+.05*rng.random((256,64)))[...,None]*np.array([1.,.86,.72]); Image.fromarray((np.clip(h,0,1)*255).astype('uint8')).save(f'{PREY}/impala_horn.png'); print('painted')
