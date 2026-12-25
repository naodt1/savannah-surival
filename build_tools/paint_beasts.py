"""out/<name>_sculpt.npz + beasts.py -> bone weights, skin colour and relief, horns, eyes, hair: out/<name>_*.bin, out/<name>_rig.json, prey/<name>_*.png
Run: python3 build_tools/paint_beasts.py elephant giraffe rhino   (after sculpt_beasts.py)"""
import numpy as np,os,sys,json,time
from PIL import Image
from scipy.ndimage import map_coordinates,distance_transform_edt
from scipy.spatial import cKDTree
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'out'); PREY=os.path.join(HERE,'..','prey'); sys.path.insert(0,HERE); import beasts
from beasts import A,nrm,ss,curve
R=2048; G=np.random.default_rng(4).random((32,32,32)).astype(np.float32); cv=lambda a:np.stack([a[...,0],a[...,2],-a[...,1]],-1)
def noise(P,f,o=0): q=(P*f+40+o); i=np.floor(q); t=q-i; q=i+t*t*(3-2*t); return map_coordinates(G,q.reshape(-1,3).T,order=1,mode='grid-wrap').reshape(P.shape[:-1])-.5
def fbm(P,f,o=0): return noise(P,f,o)+.5*noise(P,f*2.03,o+7)+.25*noise(P,f*4.1,o+13)
def cells(P,s,seed,k=2):
    """distance to the border of irregular cells about s wide, and which cell"""
    lo,hi=P.min(0)-s*2,P.max(0)+s*2; n=np.ceil((hi-lo)/s).astype(int); g=np.stack(np.meshgrid(*[np.arange(a) for a in n],indexing='ij'),-1).reshape(-1,3); r=np.random.default_rng(seed); C=lo+(g+r.random(g.shape))*s
    d,i=cKDTree(C).query(P,k=2,workers=-1); sep=np.linalg.norm(C[i[:,0]]-C[i[:,1]],axis=1); return (d[:,1]**2-d[:,0]**2)/(2*sep+1e-9),i[:,0]
def build(name):
    t0=time.time(); S=beasts.ALL[name](); d=np.load(f'{OUT}/{name}_sculpt.npz'); V,F,U,lo,h=d['V'],d['F'],d['U'],d['lo'],float(d['h']); D=np.load(f'{OUT}/{name}_field.npy'); J={k:A(*v) for k,v in S['J'].items()}
    def fld(P): return map_coordinates(D,((P-lo)/h).T,order=1,mode='nearest')
    def grad(P,e): return nrm(np.stack([fld(P+A(*(e*(i==j) for i in range(3))))-fld(P-A(*(e*(i==j) for i in range(3)))) for j in range(3)],-1))
    # ---- skeleton
    TR='trunktip' in J; B=[('root',-1,A(0,0,0),A(0,.2,0))]; BI={'root':0}
    def bone(n,p,a,b): BI[n]=len(B); B.append((n,BI[p],a,b))
    bone('pelvis','root',J['pelvis'],J['tail1']); bone('spine1','pelvis',J['pelvis'],J['spine1']); bone('spine2','spine1',J['spine1'],J['chest']); bone('chest','spine2',J['chest'],J['neck1']); bone('neck1','chest',J['neck1'],J['neck2']); bone('neck2','neck1',J['neck2'],J['head']); bone('head','neck2',J['head'],J['nose'])
    for s,g in (('R',1),('L',-1)):
        m=A(g,1,1); bone('ear_'+s,'head',J['ear']*m,J['eartip']*m)
        for ch,par in ((('humerus','forearm','hand','ftoes','ftip'),'chest'),(('femur','tibia','foot','htoes','htip'),'pelvis')):
            for i in range(4): bone(ch[i]+'_'+s,par if i==0 else ch[i-1]+'_'+s,J[ch[i]]*m,J[ch[i+1]]*m)
    for i in range(3): bone('tail%d'%(i+1),'pelvis' if i==0 else 'tail%d'%i,J['tail%d'%(i+1)],J['tail%d'%(i+2)] if i<2 else J['tailtip'])
    if TR:
        for i in range(5): bone('trunk%d'%(i+1),'head' if i==0 else 'trunk%d'%i,J['trunk%d'%(i+1)],J['trunk%d'%(i+2)] if i<4 else J['trunktip'])
    # ---- weights: each form pulls on the skin near it, then the borders are smoothed along the surface
    nb=len(B); best=np.full((len(V),nb),9.); Q=V.copy(); Q[:,0]=np.abs(Q[:,0]); side=np.where(V[:,0]>=0,'R','L'); SIDED={'humerus','forearm','hand','ftoes','femur','tibia','foot','htoes','ear'}; share=np.zeros((len(V),nb)); 
    for f in S['forms']:
        if f.cut: continue
        e=np.maximum(f.f(Q),-.02)
        if isinstance(f.bone,str):
            for sd in 'RL':
                m=side==sd; b=BI[f.bone+'_'+sd] if f.bone in SIDED else BI[f.bone]; best[m,b]=np.minimum(best[m,b],e[m])
        else:
            nm,ys=[BI[q[0]] for q in f.bone],np.array([q[1] for q in f.bone]); w=np.stack([np.interp(V[:,1],ys,np.eye(len(ys))[i]) for i in range(len(ys))],1); w=w*w*(3-2*w)
            for i,b in enumerate(nm): best[:,b]=np.minimum(best[:,b],e+(1-w[:,i])*.12*S['size'])
    tau=.030*S['size']; W=np.exp(-(best-best.min(1,keepdims=True))/tau); W/=W.sum(1,keepdims=True); E=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); dg=np.bincount(E.ravel(),minlength=len(V))[:,None]
    ear=W[:,[BI['ear_R'],BI['ear_L']]].sum(1)
    for _ in range(9): ac=np.zeros_like(W); np.add.at(ac,E[:,0],W[E[:,1]]); np.add.at(ac,E[:,1],W[E[:,0]]); W=.5*W+.5*ac/np.maximum(dg,1)
    W[W<.02]=0; W/=W.sum(1,keepdims=True)
    # ---- vertices split along the UV seams, tangents
    c=np.concatenate([F.reshape(-1,1).astype(float),np.round(U.reshape(-1,2),6)],1); _,fi,iv=np.unique(c,axis=0,return_index=True,return_inverse=True); iv=iv.ravel(); f2=iv.reshape(-1,3); vi=F.reshape(-1)[fi]; uv=U.reshape(-1,2)[fi]; P=V[vi]; N=grad(P,h*1.2); gn=nrm(np.cross(P[f2[:,1]]-P[f2[:,0]],P[f2[:,2]]-P[f2[:,0]])); vn=np.zeros_like(P)
    for k in range(3): np.add.at(vn,f2[:,k],gn)
    bad=(N*nrm(vn)).sum(1)<.3; N[bad]=nrm(vn)[bad]; Pg,Ng=cv(P),cv(N); uvg=uv*[1,-1]+[0,1]      # from here on in the game's axes
    e1,e2=Pg[f2[:,1]]-Pg[f2[:,0]],Pg[f2[:,2]]-Pg[f2[:,0]]; a1,a2=uvg[f2[:,1]]-uvg[f2[:,0]],uvg[f2[:,2]]-uvg[f2[:,0]]; det=a1[:,0]*a2[:,1]-a2[:,0]*a1[:,1]; det=np.where(np.abs(det)<1e-12,1e-12,det); Pu=(e1*a2[:,1:2]-e2*a1[:,1:2])/det[:,None]; Pv=(e2*a1[:,0:1]-e1*a2[:,0:1])/det[:,None]
    T=np.zeros_like(Pg)
    for k in range(3): np.add.at(T,f2[:,k],nrm(Pu))
    T=nrm(T-Ng*(T*Ng).sum(1,keepdims=True)+1e-9)
    # ---- where on the body every texel is
    tri=-np.ones((R,R),np.int32); bc=np.zeros((R,R,3),np.float32); sure=np.zeros((R,R),bool); tx=uvg*R
    for q,f in enumerate(f2):
        t=tx[f]; x0,y0=np.maximum(np.floor(t.min(0)-1.5).astype(int),0); x1,y1=np.minimum(np.ceil(t.max(0)+1.5).astype(int),R-1)
        if x1<x0 or y1<y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); a,b,c_=t; K=(b[0]-a[0])*(c_[1]-a[1])-(c_[0]-a[0])*(b[1]-a[1])
        if abs(K)<1e-9: continue
        u=((X-a[0])*(c_[1]-a[1])-(c_[0]-a[0])*(Y-a[1]))/K; v=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/K; e=1.3/np.sqrt(abs(K)); ins=(u>=0)&(v>=0)&(u+v<=1); m=ins|((u>=-e)&(v>=-e)&(u+v<=1+e)&~sure[y0:y1+1,x0:x1+1]&(tri[y0:y1+1,x0:x1+1]<0))
        tri[y0:y1+1,x0:x1+1][m]=q; bc[y0:y1+1,x0:x1+1][m]=np.stack([1-u-v,u,v],-1)[m]; sure[y0:y1+1,x0:x1+1]|=ins
    hit=tri>=0; ti=tri[hit]; b_=bc[hit]; mix=lambda a:(a[f2[ti]]*b_[...,None]).sum(1); p=mix(P); n=grad(p,h*.9); n_low=nrm(mix(N)); flip=(n*n_low).sum(1)<.2; n[flip]=n_low[flip]; w=mix(W[vi]); on=lambda *k:sum(w[:,BI[a]] for a in k)
    ao=np.ones(len(p))
    for st,k in ((.03,.9),(.08,.8),(.18,.7),(.36,.5)): st*=S['size']; ao-=k*.5*np.clip(1-fld(p+n*st)/st,0,1)*.6
    ao=np.clip(ao,.12,1)**1.15; ao=np.maximum(ao,.72*on('ear_R','ear_L')); legs=on(*[a+'_'+s for a in ('humerus','forearm','hand','ftoes','femur','tibia','foot','htoes') for s in 'RL']); foot=ss(.16*S['size']**.5,.02,p[:,2]); up=n[:,2]; ears=on('ear_R','ear_L'); head=on('head'); z=p[:,2]; ax=np.abs(p[:,0])
    warp=lambda a,f,o:p+a*np.stack([noise(p,f,o),noise(p,f,o+3),noise(p,f,o+5)],-1); H=np.zeros(len(p)); C=None; stain=fbm(p,1.7/S['size'],3); fine=noise(p,90)
    if name=='cattle': import cattle; C,H=cattle.skin(p,n,on,ao,noise,fbm,S['eyes'])
    elif name in ('elephant','rhino'):
        el=name=='elephant'; k=1. if el else .50; q=warp(.05*k,9/k,0); trunk=on(*['trunk%d'%i for i in range(1,6)]) if el else np.zeros(len(p))
        big,_=cells(q,.085*k,1); mid,_=cells(q*A(1,1,1.5),.040*k,2); tiny,_=cells(q*A(1,1,1.2),.017*k,3); ring,_=cells(warp(.02,9,2)*A(.55,.9,3.4),.075*k,5); knee=on('forearm_R','forearm_L','tibia_R','tibia_L','hand_R','hand_L','foot_R','foot_L')
        cr=lambda e,wd:1-ss(0,wd,e); soft=1-.75*ears; body=(1-trunk)*soft
        H-=body*(1-knee*.6)*(.0050*k*cr(big,.008*k)*(.35+ss(-.2,.3,stain))+.0036*k*cr(mid,.0055*k)); H-=.0020*k*cr(tiny,.0035*k)*(1-.3*trunk); H-=(trunk*.0075+np.clip(knee+on('ftoes_R','ftoes_L','htoes_R','htoes_L')*.5,0,1)*.0055*k+ears*.0016)*cr(ring,.016*k); H+=.0012*noise(p,55/k)+.004*k*fbm(p,7/k,11)
        crease=np.clip(-H/(.009*k),0,1)
        base=A(.565,.530,.495) if el else A(.530,.500,.472); C=base*(1+.20*stain+.10*fine)[:,None]; dust=np.clip(ss(.15,.95,up)*.55+foot*.65+ss(-.1,.5,stain)*.22,0,.8)*(1-.6*crease); C=C*(1-dust[:,None])+A(.690,.565,.445)*dust[:,None]*(1+.12*fine[:,None])
        if el:
            pink=ears*ss(.05,.35,fbm(p,14,5))*.35+trunk*ss(.9,.3,z)*ss(.05,.4,fbm(p,20,8))*.35; C=C*(1-pink[:,None])+A(.70,.55,.49)*pink[:,None]
            tear=np.exp(-(((p[:,1]-1.50)/.018)**2+((z-2.20)/.07)**2))*(ax>.22)*(z>2.0)*.55; C*=(1-tear)[:,None]      # the gland behind the eye weeps
            nail=np.zeros(len(p))
            for x,y,rr,an in ((.345,.72,.196,(-62,-31,0,31,62)),(.335,-.84,.176,(-31,0,31,62))):
                for a in an: q0=np.radians(a); cc=A(x+np.sin(q0)*rr*1.05,y+np.cos(q0)*rr*1.05,.052); e=(np.stack([ax,p[:,1],z],1)-cc)/A(.048,.048,.047); nail=np.maximum(nail,ss(1.12,.92,np.sqrt((e**2).sum(1))))
        else:
            nail=np.zeros(len(p))
            for x,y,rr in ((.265,.585,.122),(.260,-.735,.114)):
                for a in (-58,0,58): q0=np.radians(a); cc=A(x+np.sin(q0)*rr*1.0,y+np.cos(q0)*rr*1.02,.045); e=(np.stack([ax,p[:,1],z],1)-cc)/A(.052,.052,.043); nail=np.maximum(nail,ss(1.12,.92,np.sqrt((e**2).sum(1))))
        C=C*(1-nail[:,None]*.8)+A(.60,.54,.46)*nail[:,None]*.8; H*=1-nail; C*=(1-.34*crease*(1-nail))[:,None]; rough=None
        for c0,r0,_ in S['eyes']: e=np.linalg.norm(np.stack([ax,p[:,1],z],1)-A(*c0),axis=1); C*=(1-.5*ss(r0*2.4,r0*1.0,e))[:,None]
    else:
        # patches: big on the body, small on face and legs, pale lines between them
        bod=1-legs; q=warp(.085,6.5,0)+.030*np.stack([noise(p,21,1),noise(p,21,4),noise(p,21,9)],-1); neck=on('neck1','neck2'); e1_,i1=cells(q*A(1.15,1,.86),.225,3); e2_,i2=cells(q*A(1.1,1.,.8),.125,8); e3_,i3=cells(q,.062,6)
        sm=np.clip(ss(1.95,1.45,z)*(legs>.3)+ss(4.05,4.2,z)*.0+neck*ss(3.4,4.0,z)*.8,0,1); tn=np.clip(ss(1.25,.85,z)*(legs>.3)+head*1.0,0,1); e=np.where(tn>.5,e3_,np.where(sm>.5,e2_,e1_)); ii=np.where(tn>.5,i3+70000,np.where(sm>.5,i2+30000,i1)); wd=np.where(tn>.5,.0085,np.where(sm>.5,.0085,.0115)); rg=.004*noise(p,60)
        m=ss(wd-.0025,wd+.0035,e+rg); r=np.random.default_rng(2).random(200000)[ii%200000]; heart=ss(.0,.06,e)
        cream=A(.84,.755,.61)*(1+.10*stain+.06*fine)[:,None]; br=(A(.42,.265,.155)*(1-r[:,None]*.45)+A(.56,.375,.235)*r[:,None]*.45)*(1.16-.30*heart+.10*fine+.12*stain)[:,None]
        fade=np.clip(ss(.95,.45,z)*.85+ss(.55,.95,-up)*ss(1.6,1.9,z)*(z<2.3)*.75+(head>.5)*ss(1.60,1.82,p[:,1])*.75+ears*.8,0,.92); m=m*(1-fade); C=cream*(1-m[:,None])+br*m[:,None]
        muzzle=(head>.5)*ss(1.86,1.99,p[:,1]); C=C*(1-.45*muzzle[:,None])+A(.36,.28,.22)*.45*muzzle[:,None]; hoof=ss(.115,.095,z); C=C*(1-hoof[:,None])+A(.13,.105,.09)*hoof[:,None]; knob=(z>4.515)*(ax<.12)*(p[:,1]<1.52); C=np.where(knob[:,None],A(.07,.05,.04),C)
        for c0,r0,_ in S['eyes']: e=np.linalg.norm(np.stack([ax,p[:,1],z],1)-A(*c0),axis=1); C*=(1-.72*ss(r0*1.75,r0*1.05,e))[:,None]
        H+=.0010*m+.0006*noise(p,120)+.0016*fbm(p,9,3); C=C*(1-.18*ss(.3,1,up)[:,None]*0)
        crease=0
    C=np.clip(C,0,1)*(1 if name=='cattle' else (.42+.58*ao)[:,None]); im=np.full((R,R,3),.4); im[hit]=C; hm=np.zeros((R,R)); hm[hit]=H
    # relief: the slope of the height along the surface, turned into the triangle's own axes
    ok=hit.copy(); gx=np.zeros((R,R)); gy=np.zeros((R,R)); mx=ok[:,2:]&ok[:,:-2]&ok[:,1:-1]; gx[:,1:-1][mx]=((hm[:,2:]-hm[:,:-2])/2)[mx]; my=ok[2:]&ok[:-2]&ok[1:-1]; gy[1:-1][my]=((hm[2:]-hm[:-2])/2)[my]
    du,dv=gx[hit]*R,gy[hit]*R; pu,pv=Pu[ti],Pv[ti]; ng=cv(n); fn=nrm(np.cross(pu,pv)); g1=np.cross(pv,fn); g2=np.cross(fn,pu); ar=(np.cross(pu,pv)*fn).sum(1); sl=(g1*du[:,None]+g2*dv[:,None])/ar[:,None]; sl=np.clip(sl,-1.6,1.6); ng=nrm(ng-sl)
    Nl=(Ng[f2[ti]]*b_[...,None]).sum(1); Tl=(T[f2[ti]]*b_[...,None]).sum(1); Nl,Tl=nrm(Nl),nrm(Tl); Bl=nrm(np.cross(Nl,Tl)); M=np.stack([Tl,Bl,Nl],-1); nt=nrm(np.linalg.solve(M+np.eye(3)*1e-6,ng[...,None])[...,0]); nt[:,2]=np.maximum(nt[:,2],.12); nt=nrm(nt); nm=np.zeros((R,R,3)); nm[...,2]=1; nm[hit]=nt
    gone,(iy,ix)=distance_transform_edt(~hit,return_indices=True); near=gone<14; im=np.where(near[...,None],im[iy,ix],im); nm=np.where(near[...,None],nm[iy,ix],nm)
    Image.fromarray((np.clip(im,0,1)*255).astype('uint8')).save(f'{PREY}/{name}_body.png'); Image.fromarray(((nm*.5+.5)*255).round().astype('uint8')).save(f'{PREY}/{name}_relief.png')
    # ---- horns and eyes: one small picture, horn on the left, eye on the right
    y,x=np.mgrid[0:256,0:256]/255.; rh=np.random.default_rng(1); st=np.repeat(rh.random((1,256)),256,0); I=np.zeros((256,256,3)); hc=(A(.34,.29,.25),A(.20,.17,.15)) if name=='rhino' else (A(.70,.60,.45),A(.90,.84,.70)); I[:]=hc[0]*(1-y[...,None])+hc[1]*y[...,None]
    if name=='cattle': q=ss(.45,.92,y)[...,None]; I[:]=A(.60,.545,.455)*(1-q)+A(.13,.105,.09)*q
    I*=(.86+.28*st)[...,None]*(1-.35*ss(.12,0,y))[...,None]; ex,ey=(x-.875)/.125,(y-.5)/.5; er=np.hypot(ex,ey); I[x>=.75]=A(.035,.022,.016); I[(x>=.75)&(er<.62)]=A(.12,.065,.03) if name!='giraffe' else A(.055,.032,.022); I[(x>=.75)&(er<.30)]=A(.008,.006,.006)
    Image.fromarray((np.clip(I,0,1)*255).astype('uint8')).save(f'{PREY}/{name}_horn.png'); hv,hn,hu,hf,hb=[],[],[],[],[]; o=0
    for (c0,r0),b,two in S['horns']:
        for sg in ((1,-1) if two else (1,)):
            K=c0*A(sg,1,1); t=nrm(np.gradient(K,axis=0)); sd=nrm(np.cross(t,A(1,.05,0))); bt=np.cross(t,sd); m=14; L=len(K)
            for i in range(L):
                for j in range(m+1): a=2*np.pi*j/m; dr=sd[i]*np.cos(a)+bt[i]*np.sin(a); hv.append(K[i]+dr*r0[i]); hn.append(dr); hu.append((j/m*.72+.01,i/(L-1)*.97+.015)); hb.append(BI[b])
            for i in range(L-1):
                for j in range(m): q0=o+i*(m+1)+j; tr=[(q0,q0+1,q0+m+1),(q0+1,q0+m+2,q0+m+1)]; hf+=tr
            o+=L*(m+1)
    nh,nf=len(hv),len(hf)
    for c0,r0,b in S['eyes']:
        for sg in (1,-1):
            c1=A(*c0)*A(sg,1,1); out=nrm(A(sg,.35 if name!='giraffe' else .2,.05)); s1=nrm(np.cross(out,A(0,0,1))); s2=np.cross(s1,out); L,m=9,14
            for i in range(L):
                for j in range(m+1): ph=np.pi*.62*i/(L-1); a=2*np.pi*j/m; dr=out*np.cos(ph)+(s1*np.cos(a)+s2*np.sin(a))*np.sin(ph); hv.append(c1+dr*r0); hn.append(dr); rr=i/(L-1); hu.append((.875+.12*rr*np.cos(a),.5+.48*rr*np.sin(a))); hb.append(BI[b])
            for i in range(L-1):
                for j in range(m): q0=o+i*(m+1)+j; hf+=[(q0,q0+1,q0+m+1),(q0+1,q0+m+2,q0+m+1)]
            o+=L*(m+1)
    hv,hn,hu,hf,hb=map(np.array,(hv,hn,hu,hf,hb)); fn=np.cross(hv[hf[:,1]]-hv[hf[:,0]],hv[hf[:,2]]-hv[hf[:,0]]); w0=(fn*hn[hf[:,0]]).sum(1)<0; hf[w0]=hf[w0][:,::-1]
    def write(part,v,nn,t3,uv_,idx,bi,ww,x4=None):
        with open(f'{OUT}/{name}_{part}.bin','wb') as fh:
            fh.write(np.array([len(v),idx.size],np.int32).tobytes())
            for a in (v,nn,t3,np.ones((len(v),4)),uv_,np.zeros((len(v),4)) if x4 is None else x4): fh.write(np.ascontiguousarray(a,np.float32).tobytes())
            fh.write(np.ascontiguousarray(bi,np.int32).tobytes()); fh.write(np.ascontiguousarray(ww,np.float32).tobytes()); fh.write(np.ascontiguousarray(idx,np.int32).tobytes())
    ow=W[vi]; o4=np.argsort(-ow,1)[:,:4]; w4=np.take_along_axis(ow,o4,1); w4/=w4.sum(1,keepdims=True); write('body',Pg,Ng,T,uvg,f2[:,[0,2,1]],o4,w4,cattle.rest(P) if name=='cattle' else None)
    b4=np.zeros((len(hv),4),int); b4[:,0]=hb; h4=np.zeros((len(hv),4)); h4[:,0]=1; ht=nrm(np.cross(cv(hn),A(.3,.5,.8)))
    if nh: write('horn',cv(hv[:nh]),cv(hn[:nh]),ht[:nh],hu[:nh],hf[:nf][:,[0,2,1]],b4[:nh],h4[:nh])
    write('eye',cv(hv[nh:]),cv(hn[nh:]),ht[nh:],hu[nh:],hf[nf:][:,[0,2,1]]-nh,b4[nh:],h4[nh:])
    # ---- hair
    rng=np.random.default_rng(5); HR=[]; cen=V[F].mean(1); tn_=nrm(np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]])); ar=np.linalg.norm(np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]),axis=1); fw=W[F].mean(1); ha=lambda *k:sum(fw[:,BI[a]] for a in k)
    def grow(mask,num,dirf,L,wd,c0,c1,stiff,fall):
        pr=ar*mask; pr=pr/pr.sum()
        for t in rng.choice(len(F),num,p=pr):
            r=rng.dirichlet((1,1,1)); q=(V[F[t]]*r[:,None]).sum(0); ww=(W[F[t]]*r[:,None]).sum(0); nn=tn_[t]; dd=nrm(dirf(q,nn)+rng.normal(0,.12,3)); l=L*rng.uniform(.65,1.15); sd=nrm(np.cross(dd,nn)+1e-6); sh=rng.uniform(.6,1.35); tl=rng.integers(4); rd=rng.random(); pt=q-nn*.006; o=np.argsort(-ww)[:4]; w1=ww[o]/ww[o].sum()
            for k in range(6):
                f=k/5
                for e in (-1,1): HR.append(np.concatenate([pt+sd*e*wd*(1-.45*f),nrm(nn*.7+np.cross(sd,dd)*.5),dd,np.clip((c0*(1-f)+c1*f)*sh,0,1),[1.],[(tl+.5+e*.46)/4,f],[f,l,rd,stiff],o,w1]))
                dd=nrm(dd+A(0,0,-fall/5)); pt=pt+dd*l/5
    K=A(.045,.038,.036); tz=J['tailtip'][2]; tail=ha('tail3')>.5
    if name=='cattle': cattle.more_horns(write,lambda a:cv(a),BI['head']); grow(tail&(cen[:,2]<tz+.12),130,lambda q,n:A(n[0]*.3,n[1]*.5,-1),.30,.015,K,K*1.4,.4,.15)
    if name=='elephant': grow(tail&(cen[:,2]<tz+.16),150,lambda q,n:A(n[0]*.25,n[1]*.8,-1),.34,.016,K,K,.6,.2)
    if name=='rhino': grow(tail&(cen[:,2]<tz+.12),90,lambda q,n:A(n[0]*.4,n[1]*.6,-1),.13,.010,K,K*1.3,.6,.2); grow((ha('ear_R','ear_L')>.6)&(cen[:,2]>1.57),50,lambda q,n:n*.7+A(0,0,1),.020,.004,K*1.5,K*1.2,.9,0)
    if name=='giraffe':
        grow(tail&(cen[:,2]<tz+.16),260,lambda q,n:A(n[0]*.25,n[1]*.5,-1),.72,.022,K,K*.9,.4,.1)
        up_=nrm(J['head']-J['neck1']); side_=nrm(np.cross(up_,A(1,0,0))); side_=side_ if side_[1]<0 else -side_; grow((ha('neck1','neck2','chest')>.6)&(np.abs(cen[:,0])<.035)&(tn_@side_>.55)&(cen[:,2]>2.95),900,lambda q,n:side_+up_*.35,.105,.015,A(.30,.16,.075),A(.42,.23,.11),.95,.05)
    if HR:
        X=np.array(HR); ns=len(X)//12; ix=np.array([[a,a+1,a+2,a+1,a+3,a+2] for i in range(ns) for a in range(i*12,i*12+10,2)]).ravel()
        with open(f'{OUT}/{name}_hair.bin','wb') as fh:
            fh.write(np.array([len(X),len(ix)],np.int32).tobytes())
            for a in (cv(X[:,:3]),cv(X[:,3:6]),cv(X[:,6:9]),X[:,9:13],X[:,13:15],X[:,15:19]): fh.write(np.ascontiguousarray(a,np.float32).tobytes())
            fh.write(np.ascontiguousarray(X[:,19:23],np.int32).tobytes()); fh.write(np.ascontiguousarray(X[:,23:27],np.float32).tobytes()); fh.write(ix.astype(np.int32).tobytes())
    c3=lambda a:[float(a[0]),float(a[2]),float(-a[1])]; json.dump(dict(bones=[dict(name=b[0],parent=b[1],head=c3(b[2]),tail=c3(b[3])) for b in B]),open(f'{OUT}/{name}_rig.json','w'))
    print('PAINT',name,'verts',len(P),'texels %.0f%%'%(hit.mean()*100),'bones',nb,'odd normals',int(bad.sum()),'%.0f s'%(time.time()-t0))
if __name__=='__main__':
    for a in sys.argv[1:]: build(a)
