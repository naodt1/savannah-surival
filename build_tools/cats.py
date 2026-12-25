"""The lioness reshaped into a leopard and a cheetah, with their own coats: out/<name>_body.bin, out/<name>_rig.json, prey/<name>_body.png
Run: python3 build_tools/cats.py [--look]   (after rig_lioness.py)"""
import numpy as np,os,sys,json
from PIL import Image
from scipy.spatial import cKDTree
from scipy.ndimage import distance_transform_edt
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'out'); PREY=os.path.join(HERE,'..','prey'); sys.path.insert(0,HERE)
from beasts import A,nrm,ss
import paint_beasts as pb; from paint_beasts import noise,fbm,cv
R=2048; d=np.load(f'{OUT}/lioness_rigged.npz',allow_pickle=True); V0,F,uv,W0,wid,skin=d['V'],d['F'],d['uv'],d['W'],d['wid'],d['skin']; names=[str(n) for n in d['names']]; par=d['parent']; H,T=d['heads'],d['tails']
into=lambda n:'head' if n[:3] in ('jaw','eye','lid') else 'chest' if n[:3]=='sca' else n
# along the bone, across it: (length, thickness)
CAT=dict(
 leopard=dict(scale=.735,k=dict(pelvis=(1.,1.06),spine1=(1.04,1.04),spine2=(1.04,1.05),chest=(1.,1.08),neck1=(.92,1.06),neck2=(.88,1.02),head=(.88,.92),ear=(.76,.82),scapula=(.95,1.),humerus=(.92,1.08),forearm=(.86,1.08),hand=(.86,1.04),ftoes=(.98,1.),femur=(.94,1.06),tibia=(.90,1.05),foot=(.86,1.04),htoes=(.98,1.),tail=(1.16,1.35)),muzzle=.94,waist=0.),
 cheetah=dict(scale=.86,k=dict(pelvis=(1.,.80),spine1=(1.06,.80),spine2=(1.04,.84),chest=(.98,.86),neck1=(.98,.74),neck2=(.95,.72),head=(.64,.70),ear=(.60,.72),scapula=(1.05,.85),humerus=(1.06,.74),forearm=(1.12,.70),hand=(1.08,.70),ftoes=(.86,.78),femur=(1.05,.80),tibia=(1.12,.72),foot=(1.12,.72),htoes=(.86,.78),tail=(1.05,1.12)),muzzle=.66,waist=.055))
def frame(a): y=nrm(a); x=nrm(A(1,0,0)-y*y[0]); return np.stack([x,y,np.cross(x,y)],1)
def posmap(P):
    tri=-np.ones((R,R),np.int32); bc=np.zeros((R,R,3),np.float32); sure=np.zeros((R,R),bool)
    for q,f in enumerate(F):
        t=uv[f]*[R,-R]+[0,R]; x0,y0=np.maximum(np.floor(t.min(0)-1.5).astype(int),0); x1,y1=np.minimum(np.ceil(t.max(0)+1.5).astype(int),R-1)
        if x1<x0 or y1<y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); a,b,c=t; D=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(D)<1e-9: continue
        u=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/D; v=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/D; e=1.3/np.sqrt(abs(D)); ins=(u>=0)&(v>=0)&(u+v<=1); m=ins|((u>=-e)&(v>=-e)&(u+v<=1+e)&~sure[y0:y1+1,x0:x1+1]&(tri[y0:y1+1,x0:x1+1]<0)); tri[y0:y1+1,x0:x1+1][m]=q; bc[y0:y1+1,x0:x1+1][m]=np.stack([1-u-v,u,v],-1)[m]; sure[y0:y1+1,x0:x1+1]|=ins
    return tri,bc
def seeds(P,N,gap,size,seed):
    """points spread evenly over the skin, gap(p) apart"""
    rng=np.random.default_rng(seed); tr=F[skin[F].all(1)]; ar=np.linalg.norm(np.cross(P[tr[:,1]]-P[tr[:,0]],P[tr[:,2]]-P[tr[:,0]]),axis=1); t=rng.choice(len(tr),60000,p=ar/ar.sum()); r=rng.dirichlet((1,1,1),60000); p=(P[tr[t]]*r[...,None]).sum(1); n=nrm((N[tr[t]]*r[...,None]).sum(1)); g=gap(p); keep=[]; grid={}
    s=g.max()
    for i in range(len(p)):
        c=tuple(np.floor(p[i]/s).astype(int)); ok=True
        for dx in (-1,0,1):
            for dy in (-1,0,1):
                for dz in (-1,0,1):
                    for j in grid.get((c[0]+dx,c[1]+dy,c[2]+dz),()):
                        if n[i]@n[j]>0 and np.linalg.norm(p[i]-p[j])<g[i]: ok=False; break
                    if not ok: break
                if not ok: break
            if not ok: break
        if ok: grid.setdefault(c,[]).append(i); keep.append(i)
    return p[keep],n[keep]
tri,bc=posmap(V0); hit=tri>=0; ti=tri[hit]; b_=bc[hit]; src=np.asarray(Image.open(os.path.join(HERE,'..','lion','lioness_albedo.png')).convert('RGB').resize((R,R),Image.LANCZOS)).astype(np.float32)/255
for name,S in CAT.items():
    key=lambda n:n.rstrip('0123456789') if n.startswith('tail') else n.split('_')[0]; nh=np.zeros_like(H); M=[]
    for i,n in enumerate(names):
        ka,kr=S['k'].get(key(n),S['k']['head'] if into(n)=='head' else (1.,1.)); fr=frame(T[i]-H[i]); M.append(fr@np.diag([kr,ka,kr])@fr.T)
        if into(n)=='head' and n!='head': M[i]=M[names.index('head')]
        if par[i]>=0: nh[i]=nh[par[i]]+M[par[i]]@(H[i]-H[par[i]])
    O=np.zeros_like(V0)
    V1=V0.copy(); hw=W0[:,[i for i,n in enumerate(names) if into(n)=='head']].sum(1); k0=H[names.index('head')]; fwd=V1[:,1]-(k0[1]+.10); V1[:,1]-=hw*np.maximum(fwd,0)*(1-S['muzzle'])
    for i in range(len(names)): O+=W0[:,[i]]*((V1-H[i])@M[i].T+nh[i])
    if S['waist']: O[:,2]+=S['waist']*np.exp(-((O[:,1]+.10)/.17)**2)*ss(.78,.50,O[:,2])*(np.abs(O[:,0])<.2)*ss(.30,.40,O[:,2])
    nt=np.array([nh[i]+M[i]@(T[i]-H[i]) for i in range(len(names))]); fi,hi=names.index('ftoes_R'),names.index('htoes_R'); lf=O[(O[:,1]>nh[hi][1]+.35)&(O[:,2]<nh[fi][2]+.05)][:,2].min(); lh=O[(O[:,1]<nh[hi][1]+.3)&(O[:,1]>nh[hi][1]-.1)&(O[:,2]<nh[hi][2]+.05)][:,2].min()
    lev=lambda y:lh+(lf-lh)*np.clip((y-nh[hi][1])/(nh[fi][1]-nh[hi][1]),0,1); s=S['scale']
    for a in (O,nh,nt): a[:,2]-=lev(a[:,1]); a*=s
    nh[0]=0
    fn=np.cross(O[F[:,1]]-O[F[:,0]],O[F[:,2]]-O[F[:,0]]); wn=np.zeros((wid.max()+1,3))
    for k in range(3): np.add.at(wn,wid[F[:,k]],fn)
    N=nrm(wn)[wid]
    # ---- coat
    mix=lambda a:(a[F[ti]]*b_[...,None]).sum(1); p=mix(O); n=nrm(mix(N)); r=mix(V0); wt=mix(W0); part=lambda *q:sum(wt[:,i] for i,m in enumerate(names) if key(m) in q); sk=skin[F[ti]].all(1); im=src.copy(); o=src[hit]; lum=o@A(.3,.6,.1); med=np.median(lum[sk]); g=np.clip(lum/med,.35,1.5)[:,None]
    legs=part('forearm','hand','ftoes','tibia','foot','htoes'); head=np.clip(sum(wt[:,i] for i,m in enumerate(names) if into(m)=='head'),0,1); tail=part('tail'); face=ss(k0[1]+.10,k0[1]+.24,r[:,1])*head; low=ss(.35,-.75,n[:,2])*ss(.15,.02,np.abs(p[:,0])-.02*(1-tail))*(1-.65*tail); st=fbm(p,5,1); fine=noise(p*A(1,.45,1),150); warp=p+.012*np.stack([noise(p,16,1),noise(p,16,4),noise(p,16,8)],-1); zz=p[:,2]
    belly=np.clip(low*(1-head)*1.1+(1-ss(.02,.09,np.abs(p[:,0])))*ss(.2,-.4,n[:,2])*.6,0,1); inner=legs*ss(-.1,-.7,n[:,0]*np.sign(p[:,0])); back=ss(.2,.95,n[:,2])
    # soft white under the chin, inside the legs and along the belly
    chin=head*ss(k0[2]-.015,k0[2]-.10,r[:,2])*ss(k0[1]-.06,k0[1]+.05,r[:,1])
    if name=='leopard':
        base=A(.82,.665,.455)*(1-back[:,None])+A(.735,.550,.340)*back[:,None]; base=base*(1+.10*st+.14*fine)[:,None]; pale=np.clip(belly+inner*.8+chin+.5*legs*ss(.25,.05,zz),0,1); base=base*(1-pale[:,None])+A(.87,.81,.71)*(1+.10*fine[:,None])*pale[:,None]
        big=lambda q:np.where((q[:,2]>.34)&(q[:,1]>nh[1][1]-.17)&(q[:,1]<nh[names.index('neck1')][1]+.02),.051,np.where(q[:,1]>nh[names.index('head')][1]+.02,.0165,np.where(q[:,1]<nh[1][1]-.17,.044,.031))); C,cn=seeds(O,N,big,0,3); G_=big(C); D,I=cKDTree(C).query(warp,k=3,workers=-1); same=(n[:,None]*cn[I]).sum(-1)>.05; D=np.where(same,D,9); j=D.argmin(1); q=np.arange(len(p)); dd,ii=D[q,j],I[q,j]; gg=G_[ii]; rg=np.random.default_rng(7).random((len(C),3))[ii]
        a1=nrm(np.cross(cn,A(.2,.9,.1)))[ii]; a2=np.cross(cn[ii],a1); v=warp-C[ii]; an=np.arctan2((v*a2).sum(1),(v*a1).sum(1)); rad=.0205*(.82+.40*rg[:,0])*(1+.10*np.sin(an*2+rg[:,1]*6)); ring=ss(.0078,.0046,np.abs(dd-rad))*ss(-.85,-.55,np.sin(an*(3+(rg[:,2]>.5))+rg[:,1]*20)+.35*np.sin(an*2+rg[:,0]*9)); mid=ss(rad-.004,rad-.012,dd); solid=ss(.36,.27,dd/gg*(1+.25*noise(p,45)))*(.75+.25*rg[:,0]); ros=gg>.046; m=np.where(ros,ring,solid); tint=np.where(ros,mid,0)*.30
        C_=base*(1-tint[:,None]*A(.35,.60,.85)); m=np.clip(m*(1-.9*chin)*(1-.55*face),0,1); dark=A(.055,.040,.032)
        bands=(tail>.5)*ss(.10,.35,np.sin(p[:,1]*0+np.linalg.norm(p-nh[names.index('tail1')],axis=1)*70))*ss(.55,.75,np.linalg.norm(p-nh[names.index('tail1')],axis=1)/np.linalg.norm(nt[-1]-nh[names.index('tail1')])); m=np.maximum(m,bands*.9)
    else:
        base=A(.835,.690,.490)*(1-back[:,None])+A(.785,.620,.410)*back[:,None]; base=base*(1+.08*st+.12*fine)[:,None]; pale=np.clip(belly*1.1+inner*.7+chin*1.1,0,1); base=base*(1-pale[:,None])+A(.88,.83,.74)*(1+.08*fine[:,None])*pale[:,None]
        big=lambda q:np.where(q[:,1]>nh[names.index('head')][1]+.02,.019,np.where(q[:,2]<.38,.032,.040)); C,cn=seeds(O,N,big,0,3); G_=big(C); D,I=cKDTree(C).query(warp*.6+p*.4,k=3,workers=-1); D=np.where((n[:,None]*cn[I]).sum(-1)>.05,D,9); j=D.argmin(1); q=np.arange(len(p)); dd,ii=D[q,j],I[q,j]; gg=G_[ii]; rg=np.random.default_rng(7).random(len(C))[ii]; m=ss(.39,.31,dd/gg*(1+.16*noise(p,40)))*(.80+.2*rg)*(1-.95*belly)*(1-chin)*(1-.92*face); tl=np.linalg.norm(p-nh[names.index('tail1')],axis=1)/np.linalg.norm(nt[-1]-nh[names.index('tail1')]); bands=(tail>.5)*ss(.60,.68,tl)*ss(-.15,.15,np.sin(tl*44)); m=np.maximum(m*(1-(tail>.5)*ss(.58,.66,tl)),bands); tip=(tail>.5)*ss(.965,.985,tl); m*=1-tip; base=base*(1-tip[:,None])+A(.92,.89,.83)*tip[:,None]; C_=base; dark=A(.050,.036,.030)
        # the dark tear from the inner corner of the eye down to the mouth
        ex,ey,ez=.052,1.150,1.030; t=np.clip((ez-r[:,2])/.145,0,1); lx=ex*(1-.0*t)+(-.012+.004*t)*np.sin(t*np.pi); ly=np.interp(t,[0,.5,1],[1.170,1.195,1.165]); tear=ss(.0080*(1+.35*t),.0048*(1+.35*t),np.abs(np.abs(r[:,0])-lx))*(r[:,2]<ez+.004)*(r[:,2]>ez-.145)*(r[:,1]>1.09)*head; m=np.maximum(m,tear*.95)
    C_=C_*(1-m[:,None])+dark*(1+.3*fine[:,None])*m[:,None]; C_*=g**.55
    keep=(face*.55)[:,None]*(lum<med*.62)[:,None]; warm=np.clip(o*A(1.35,1.18,.95),0,1); C_=C_*(1-keep)+warm*keep      # nose, lips and lids stay as they are
    ear=part('ear')*(n[:,1]<-.1); C_=C_*(1-.85*ear[:,None])+(A(.05,.04,.035) if name=='leopard' else A(.10,.075,.06))*.85*ear[:,None]; spot=part('ear')*(n[:,1]<-.1)*ss(.030*s,.018*s,np.linalg.norm(p-(nh[names.index('ear_R')]+nt[names.index('ear_R')]*0+A(.012,-.01,.045)*s)*np.stack([np.sign(p[:,0])]*1+[np.ones(len(p))]*2,1),axis=1)); C_=C_*(1-spot[:,None])+A(.88,.82,.72)*spot[:,None]
    im[hit]=np.where(sk[:,None],np.clip(C_,0,1),o); gone,(iy,ix)=distance_transform_edt(~hit,return_indices=True); im=np.where((gone<12)[...,None],im[iy,ix],im); Image.fromarray((np.clip(im,0,1)*255).astype('uint8')).save(f'{PREY}/{name}_body.png')
    # ---- the same bone names as the hoofed animals
    nn=[]; [nn.append(into(x)) for x in names if into(x) not in nn]; ni={x:i for i,x in enumerate(nn)}; W=np.zeros((len(O),len(nn)))
    for i,x in enumerate(names): W[:,ni[into(x)]]+=W0[:,i]
    o4=np.argsort(-W,1)[:,:4]; w4=np.take_along_axis(W,o4,1); w4/=w4.sum(1,keepdims=True); idx=F[:,[0,2,1]]
    with open(f'{OUT}/{name}_body.bin','wb') as fh:
        fh.write(np.array([len(O),idx.size],np.int32).tobytes()); t3=nrm(np.cross(N,A(.3,.5,.8)))
        for a in (cv(O),cv(N),cv(t3),np.ones((len(O),4)),uv*[1,-1]+[0,1],np.zeros((len(O),4))): fh.write(np.ascontiguousarray(a,np.float32).tobytes())
        fh.write(np.ascontiguousarray(o4,np.int32).tobytes()); fh.write(np.ascontiguousarray(w4,np.float32).tobytes()); fh.write(np.ascontiguousarray(idx,np.int32).tobytes())
    first={x:names.index(x) for x in nn}; c3=lambda a:[float(a[0]),float(a[2]),float(-a[1])]
    def up(i):
        q=par[i]
        return -1 if q<0 else ni[into(names[q])]
    json.dump(dict(bones=[dict(name=x,parent=int(up(first[x])),head=c3(nh[first[x]]),tail=c3(nt[first[x]])) for x in nn]),open(f'{OUT}/{name}_rig.json','w')); np.savez(f'{OUT}/{name}_shape.npz',V=O,F=F,uv=uv); print('CAT',name,'bounds',O.min(0).round(2),O.max(0).round(2),'spots',len(C),'bones',len(nn),'withers',nh[names.index('chest')].round(2))
