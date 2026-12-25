"""Grows the mane / tail tuft as skinned hair cards, builds the fur comb field and writes the meshes for Godot.
Run: Blender -b -P build_tools/groom.py     (after rig_lioness.py)"""
import bpy,numpy as np,math,os,json,time
from mathutils import Vector
from mathutils.bvhtree import BVHTree
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'out'); t0=time.time(); rng=np.random.default_rng(7)
def log(*a): print('[groom %4.1fs]'%(time.time()-t0),*a,flush=True)
A=lambda *v:np.array(v,float)
def nrm(v): v=np.asarray(v,float); return v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
def sstep(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): t=np.asarray(t)[...,None]; return a*(1-t)+b*t
d=np.load(os.path.join(OUT,'lioness_rigged.npz')); V=d['V'];F=d['F'];uv=d['uv'];W=d['W'];wid=d['wid'];isl=d['isl'];skin=d['skin'];EM=d['EMc'];ex=float(d['ex'])
names=[str(n) for n in d['names']]; BI={n:i for i,n in enumerate(names)}; heads=d['heads']; tails=d['tails']; B=names
fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); wn=np.zeros((wid.max()+1,3))
for k in range(3): np.add.at(wn,wid[F[:,k]],fn)
N=nrm(wn)[wid]
im=bpy.data.images.load(os.path.join(HERE,'..','lion','lioness_albedo.png')); tw,th=im.size; px=np.zeros(tw*th*4,np.float32); im.pixels.foreach_get(px); px=px.reshape(th,tw,4)
C=px[np.clip((uv[:,1]%1*th).astype(int),0,th-1),np.clip((uv[:,0]%1*tw).astype(int),0,tw-1),:3]; lum=C.mean(1)
hl=V-EM; hx=np.abs(hl[:,0]); f=hl[:,1]; u=hl[:,2]; inh=W[:,BI['head']]+W[:,BI['jaw']]
FC=EM+A(0,-.05,-.07)                 # the middle of the face: the mane is coloured by its distance from here
Z_=[.50,.62,.78,.92,1.02]; CORE=[.50,.51,.54,.46,.32]; FULL=[-.02,.12,.24,.15,.00]      # how far back a small and the largest mane reach, by height
def mane_reach(P):
    """0 on every mane, up to 1 on the shoulders, back and belly that only the largest manes cover"""
    a=np.interp(P[:,2],Z_,CORE); b=np.interp(P[:,2],Z_,FULL); w=.13*np.sin(P[:,2]*23+4*np.sin(P[:,0]*14))+.09*np.sin(P[:,2]*51+P[:,0]*37+1); e=(a+.01-P[:,1])/(a-b); return np.clip(e+w*sstep(.05,.5,e),0,1)
def mane_mask(P):
    q=P-EM; f=q[:,1]; u=q[:,2]; y=P[:,1]; z=P[:,2]
    front=-.165+.055*sstep(.03,-.06,u)+.050*sstep(-.10,-.19,u)+.062*sstep(.075,.105,u)
    a=sstep(front+.012,front-.012,f); b=sstep(np.interp(z,Z_,FULL)-.03,np.interp(z,Z_,FULL)+.05,y)
    leg=np.maximum(sstep(.53,.62,z-.9*np.clip(np.abs(P[:,0])-.085,0,1)),sstep(.40,.35,y)*sstep(.44,.47,z)); return a*b*leg
def mane_zone(P):
    """0 beside the face .. 1 far from it; the comb between the ears and the chest darken sooner"""
    q=P-FC; r=np.linalg.norm(q,axis=1); crest=sstep(.045,.015,np.abs(P[:,0]))*sstep(.12,.17,q[:,2]); return np.clip((r-.10)/.50+.20*crest,0,1)
def mane_attr(P): return np.stack([np.full(len(P),.5),mane_zone(P),mane_reach(P)],1)
M_BLACK=A(.5,1.,0.)
BD=nrm(tails-heads)
for n,i in BI.items():
    if n in('pelvis','spine1','spine2'): BD[i]=nrm(A(0,-1,-.22))
    if n in('chest','neck1','neck2'): BD[i]=nrm(A(0,-.8,-.6))
    if n.startswith('scap'): BD[i]=nrm(A(0,-.6,-.8))
    if n.startswith(('humerus','femur')): BD[i]=nrm(A(0,-.55,-.85))
    if n.startswith('tibia'): BD[i]=nrm(A(0,-.6,-.6))
    if n.startswith(('ftoes','htoes')): BD[i]=nrm(A(0,.8,-.4))
hw_=inh[:,None]; T=(W@BD)*(1-hw_)+nrm(V-EM-A(0,.17,-.13))*hw_
for s_ in 'RL': k=W[:,[BI['ear_'+s_]]]; T=T*(1-k)+A(0,0,1)*k
T=nrm(T-N*(T*N).sum(1,keepdims=True)+1e-6)
# fur length: short on face and paws, none on nose, lips, eyelids, mouth, pads
L=np.full(len(V),.62); L*=np.where(V[:,2]<.40,.6,1.)*np.where(V[:,2]<.11,.6,1.); L=L*(1-inh)+inh*(.34-.20*sstep(-.10,.06,f)); L*=1+.35*sstep(-.2,-.8,N[:,2])*(V[:,2]>.45)
pink=(C[:,2]>C[:,1]*1.02); tail=V[:,1]<-.62; bare=((lum<.17)|pink)&~tail&((inh>.5)|(V[:,2]<.05)); L=np.where((inh>.5)&(V[:,2]<.872)&(V[:,1]>1.10),1.25,L); L=np.where((inh>.5)&(V[:,2]<.88)&(V[:,1]>1.03)&(V[:,1]<=1.10),.85,L); L=np.where(bare,0,L)      # a longer tuft under the chin
for sg in (1,-1): L*=sstep(.024,.036,np.linalg.norm(hl-A(sg*ex,0,0),axis=1))
Ls=np.full(wid.max()+1,9.); np.minimum.at(Ls,wid,L); L=np.minimum(L,Ls[wid]); mm=mane_mask(V)*(1-np.clip(3*(W[:,BI['ear_R']]+W[:,BI['ear_L']]),0,1))
gloss=np.where(skin&bare&(inh>.5),1.,0.); gloss=np.where(~skin&(inh>.5)&(uv[:,0]<.86),1.,gloss)
def write(name,V,N,T,C,W,F,UV=None,X=None):
    """C rgba, X: 4 custom floats; keeps the four strongest bones"""
    k=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,k,1); w/=w.sum(1,keepdims=True)
    cv=lambda a:np.stack([a[:,0],a[:,2],-a[:,1]],1)
    UV=np.zeros((len(V),2)) if UV is None else UV; X=np.zeros((len(V),4)) if X is None else X
    F=np.asarray(F)[:,[0,2,1]]
    with open(os.path.join(OUT,name+".bin"),"wb") as fh:
        fh.write(np.array([len(V),len(F)*3],np.int32).tobytes())
        for a in (cv(V),cv(N),cv(T),C,UV,X): fh.write(np.ascontiguousarray(a,np.float32).tobytes())
        fh.write(np.ascontiguousarray(k,np.int32).tobytes()); fh.write(np.ascontiguousarray(w,np.float32).tobytes())
        fh.write(np.ascontiguousarray(F,np.int32).tobytes())
    log("wrote",name,len(V),"v",len(F),"t")

def sub(k):
    t=k[F].all(1); ids=np.unique(F[t]); m=-np.ones(len(V),int); m[ids]=np.arange(len(ids)); return ids,m[F[t]]
eye=(W[:,BI['eye_R']]+W[:,BI['eye_L']])>.5
X=np.concatenate([V[:,[0]],V[:,[2]],-V[:,[1]],gloss[:,None]],1); COL=np.concatenate([mane_attr(V),L[:,None]],1)
# colour: g = zone, b = reach (the shaders paint the mane from these), a = fur length
for nm,k in (('body',~eye),('fur',skin&(L>=0)),('eyes',eye)):
    ids,f_=sub(k); 
    if nm=='fur': f_=f_[(L[ids][f_].max(1)>.02)]
    X_=X[ids].copy()
    if nm=='fur': X_[:,3]=mm[ids]
    if nm=='body': X_[:,3]=np.where(gloss[ids]>.5,2.,mm[ids])          # 2 = wet, 0..1 = mane mask
    write(nm,V[ids],N[ids],T[ids],COL[ids],W[ids],f_,UV=uv[ids]*[1,-1]+[0,1],X=X_)
sf=F[skin[F[:,0]]]; bvh=BVHTree.FromPolygons([Vector(p) for p in V],[tuple(map(int,q)) for q in sf]); F_all=F; F=sf
tri=V[F]; area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)/2; cen=tri.mean(1)
def scatter(mask,count):
    p=area*mask; p=p/p.sum(); t=rng.choice(len(F),count,p=p); r=rng.random((count,2)); fl=r.sum(1)>1; r[fl]=1-r[fl]
    b=np.stack([1-r.sum(1),r[:,0],r[:,1]],1); g=lambda a:(a[F[t]]*b[:,:,None]).sum(1); return g(V),nrm(g(N)),nrm(g(T)),g(W)
hv,hn,ht,hc,hw,hu,hx_,hf=[],[],[],[],[],[],[],[]; hcount=0
def strip(root,nr,flow,L,width,cr,ct,w,seg=6,lift=.7,grav=.22,flowk=.25,col_h=.020,jit=.25,tile=None,stiff=0.):
    global hcount
    d=nrm(nr*lift+flow*.7+rng.normal(0,jit,3)*.6); p=root-nr*.004; sl=L/seg; P=[p]
    for i in range(seg):
        d=nrm(d+flow*flowk+A(0,0,-grav)+rng.normal(0,jit*.22,3)); q=p+d*sl
        co,no,_,dist=bvh.find_nearest(Vector(q)); co=np.array(co); no=np.array(no); need=col_h*min(1,(i+1)/2.)
        h=(q-co)@no
        if h<need: q=q+no*(need-h)
        q=p+nrm(q-p)*sl; d=nrm(q-p)*.75+d*.25; p=q; P.append(p)
    P=np.array(P); tang=np.gradient(P,axis=0); tang=nrm(tang); tw=rng.normal(0,.45); side0=nrm(np.cross(tang[0],nr)); 
    tile=rng.integers(0,4) if tile is None else tile; ph=rng.random(); b=hcount
    for i in range(seg+1):
        t=i/seg; co,no,_,_=bvh.find_nearest(Vector(P[i])); on=nrm(np.array(no)*.6+nr*.6); s=nrm(np.cross(tang[i],on)+1e-6); up=np.cross(s,tang[i]); a=tw*(.4+t); s=nrm(s*math.cos(a)+up*math.sin(a))
        wd=width*(.75+.5*math.sin(min(1,t*1.15)*math.pi*.62))*(1-.35*t*t)
        for k in (-1,1):
            hv.append(P[i]+s*k*wd*.5); hn.append(nrm(on+s*k*.35)); ht.append(tang[i]); hc.append(np.append(cr*(1-t)+ct*t,1.)); hw.append(w); hu.append(((tile+(k+1)/2)/4,t)); hx_.append((t,L,ph,stiff))
        if i<seg: q=b+2*i; hf.extend([(q,q+1,q+2),(q+1,q+3,q+2)])
    hcount+=2*(seg+1)
mc=mane_mask(cen); rc=mane_reach(cen); earw=(W[:,BI['ear_R']]+W[:,BI['ear_L']])[F].max(1); nx=nrm(heads[BI['head']]-heads[BI['neck1']])
top=sstep(1.06,1.14,cen[:,2])
g=[scatter((earw<.05+.40*top)*(mc>.35)*(rc<.03)*(.35+mc)*(1+1.5*((cen-EM)[:,1]>-.24)+1.6*top+2.2*top*(np.abs(cen[:,0])>.055)),9000),scatter((earw<.05)*(mc>.35)*(rc>=.03)*(1.15-.5*rc),3400)]
P_,N_,T_,W_=[np.concatenate(q) for q in zip(*g)]; ZN=mane_zone(P_); RE=mane_reach(P_)
for i in range(len(P_)):
    p,nr=P_[i],N_[i]; q=p-FC; r=np.linalg.norm(q); x=abs(p[0]); face=float(sstep(.31,.16,r)); up=q[2]/(r+1e-6); re=RE[i]
    halo=float(sstep(-.15,.35,up)*sstep(.46,.33,r)); crest=halo*float(sstep(.09,.03,x)); beard=float(sstep(-.35,-.75,up)*sstep(.42,.20,r)); chest=float(sstep(.84,.72,p[2])*sstep(.42,.52,p[1])); under=float(sstep(.62,.56,p[2])*sstep(.45,.38,p[1]))
    Ln=.170+.080*float(sstep(.14,.34,r))+.06*beard+.035*chest-.065*re-.03*under; Ln=(Ln+.040*face)*(1-halo)+(.125+.075*float(sstep(.15,.24,r)))*halo
    Ln*=rng.uniform(.62,1.22)*(1-.25*float(sstep(.58,.40,p[1]))*(p[2]>.80))
    body=nrm(-nx*.75+A(0,0,-.55)) if re<.02 or p[2]>.60 else nrm(A(0,-.45,-.80))
    away=nrm(A(q[0]*1.15,0,q[2])); ring=nrm(away*.80+A(0,-.62,0)); fan=nrm(nrm(A(q[0]*.62,0,max(q[2],.03)+.075))*(.72+.30*float(sstep(.17,.25,r)))+A(0,-.72,0))          # a ruff around the face; over the head it lies back in a fan and hides the roots of the ears
    f1=max(face*(1-halo),0); flow=nrm(body*(1-f1)*(1-halo)+ring*f1+fan*halo*1.2); flow=nrm(flow-nr*min(0,flow@nr)*.6)
    grav=(.20+.10*(p[2]<.85))*(1-.62*halo)*(1-.52*face*(up>-.3)); k=rng.uniform(.86,1.15)*.5; zn=min(1,ZN[i]+.30*halo*float(sstep(.19,.27,r))); root=np.array([k*.82,zn,re]); tip=np.array([k*1.10,min(1,zn+.05+.10*halo),re])
    strip(p,nr,flow,Ln,rng.uniform(.015,.027),np.clip(root,0,1),np.clip(tip,0,1),W_[i],seg=6,lift=.66+.30*face*(1-halo)-.34*halo-.35*re,grav=grav,flowk=.27+.08*halo,jit=.30+.14*halo,col_h=(.016+.050*rng.random()**1.5)*(1-.65*re)*(1-.35*crest))
def flush(name):
    global hv,hn,ht,hc,hw,hu,hx_,hf,hcount
    write(name,np.array(hv),np.array(hn),np.array(ht),np.array(hc),np.array(hw),np.array(hf),UV=np.array(hu),X=np.array(hx_)); hv,hn,ht,hc,hw,hu,hx_,hf=[],[],[],[],[],[],[],[]; hcount=0
flush('mane')
# tail tuft (both sexes carry one)
te=tails[BI['tail7']]; m=(np.linalg.norm(cen-te,axis=1)<.13).astype(float); P_,N_,T_,W_=scatter(m,240); td=nrm(te-heads[BI['tail6']])
for i in range(240): c=M_BLACK*A(rng.uniform(.6,1.4),1,1); strip(P_[i],N_[i],td,rng.uniform(.05,.10),.020,c*A(.7,1,1),c,W_[i],5,.35,.10,.4,.004,.2)
flush('tuft')
# strand texture: four card variants, tapered strands; r=shade g=root-to-tip id a=coverage
TW,TH=2048,1024; img=np.zeros((TH,TW,4),np.float32); img[...,0]=.5; yy=np.arange(TH)/TH
for tile in range(4):
    x0=tile*TW//4; w_=TW//4
    for s in np.argsort(rng.random(46)):
        cx=rng.uniform(.12,.88); end=(rng.uniform(.62,1.) if rng.random()<.75 else rng.uniform(.35,.6))*(1-.38*abs(2*cx-1)**1.5); amp=rng.uniform(-.07,.07); ph=rng.uniform(0,6); clump=.5+(cx-.5)*rng.uniform(.55,.95)
        sh=rng.uniform(.45,1.); th=rng.uniform(2.6,7.5)
        c=cx+(clump-cx)*yy**1.4+amp*np.sin(yy*5+ph)*yy
        for j in range(TH):
            if yy[j]>end: break
            h=th*(1-(yy[j]/end)**3)+.5; cc=x0+np.clip(c[j],.03,.97)*w_; a=max(x0,int(cc-h)); b=min(x0+w_,int(cc+h)+1)
            prof=1-np.abs((np.arange(a,b)-cc)/(h+.5))**2
            img[j,a:b,0]=np.clip(sh*(.65+.35*prof),0,1); img[j,a:b,3]=np.maximum(img[j,a:b,3],np.clip(prof*3,0,1))
img[...,1]=img[...,0]; img[...,2]=img[...,0]
im=bpy.data.images.new("mane_strands",TW,TH,alpha=True); im.colorspace_settings.name='Non-Color'; im.pixels.foreach_set(img[::-1].ravel()); im.filepath_raw=os.path.join(HERE,"..","lion","mane_strands.png"); im.file_format='PNG'; im.save()

cv=lambda a:[float(a[0]),float(a[2]),float(-a[1])]
json.dump(dict(bones=[dict(name=n,parent=int(d['parent'][i]),head=cv(heads[i]),tail=cv(tails[i])) for i,n in enumerate(names)],eye_mid=cv(EM)),open(os.path.join(OUT,'rig.json'),'w'),indent=1)
log('done')
