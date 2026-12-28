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
    if nm=='body': X_[:,3]=np.where((~skin&(inh>.5)&(uv[:,0]>=.86))[ids],-1.,np.where(gloss[ids]>.5,2.,mm[ids]))          # -1 = whiskers, 2 = wet, 0..1 = mane mask
    write(nm,V[ids],N[ids],T[ids],COL[ids],W[ids],f_,UV=uv[ids]*[1,-1]+[0,1],X=X_)
sf=F[skin[F[:,0]]]; bvh=BVHTree.FromPolygons([Vector(p) for p in V],[tuple(map(int,q)) for q in sf]); F_all=F; F=sf
tri=V[F]; area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)/2; cen=tri.mean(1)
def scatter(mask,count):
    p=area*mask; p=p/p.sum(); t=rng.choice(len(F),count,p=p); r=rng.random((count,2)); fl=r.sum(1)>1; r[fl]=1-r[fl]
    b=np.stack([1-r.sum(1),r[:,0],r[:,1]],1); g=lambda a:(a[F[t]]*b[:,:,None]).sum(1); return g(V),nrm(g(N)),nrm(g(T)),g(W)
hv,hn,ht,hc,hw,hu,hx_,hf=[],[],[],[],[],[],[],[]; hcount=0
def flush(name):
    global hv,hn,ht,hc,hw,hu,hx_,hf,hcount
    write(name,np.array(hv),np.array(hn),np.array(ht),np.array(hc),np.array(hw),np.array(hf),UV=np.array(hu),X=np.array(hx_)); hv,hn,ht,hc,hw,hu,hx_,hf=[],[],[],[],[],[],[],[]; hcount=0
def strip(root,nr,flow,L,width,cr,ct,w,seg=6,lift=.7,grav=.22,flowk=.25,col_h=.020,jit=.25,tile=None,stiff=0.,pull=0.,wave=0.):
    global hcount
    d=nrm(nr*lift+flow*.7+rng.normal(0,jit,3)*.6); wp=rng.uniform(0,6.3); p=root-nr*.004; sl=L/seg; P=[p]
    for i in range(seg):
        d=nrm(d+flow*flowk+A(0,0,-grav)+rng.normal(0,jit*.22,3)+pull); d=nrm(d+np.cross(d,nr)*wave*math.sin(wp+i*1.15)); q=p+d*sl
        co,no,_,dist=bvh.find_nearest(Vector(q)); co=np.array(co); no=np.array(no); need=col_h*min(1,(i+1)/2.)
        h=(q-co)@no
        if h<need: q=q+no*(need-h)
        q=p+nrm(q-p)*sl; d=nrm(q-p)*.75+d*.25; p=q; P.append(p)
    P=np.array(P); tang=np.gradient(P,axis=0); tang=nrm(tang); tw=rng.normal(0,.30); side0=nrm(np.cross(tang[0],nr)); 
    tile=rng.integers(0,4) if tile is None else tile; ph=rng.random(); b=hcount
    for i in range(seg+1):
        t=i/seg; co,no,_,_=bvh.find_nearest(Vector(P[i])); on=nrm(np.array(no)*.6+nr*.6); s=nrm(np.cross(tang[i],on)+1e-6); up=np.cross(s,tang[i]); a=tw*(.4+t); s=nrm(s*math.cos(a)+up*math.sin(a))
        wd=width*(.75+.5*math.sin(min(1,t*1.15)*math.pi*.62))*(1-.35*t*t)
        for k in (-1,1):
            hv.append(P[i]+s*k*wd*.5); hn.append(nrm(on+s*k*.12)); ht.append(tang[i]); hc.append(np.append(cr*(1-t)+ct*t,0.)); hw.append(w); hu.append(((tile+(k+1)/2)/4,t)); hx_.append((t,L,ph,stiff))
        if i<seg: q=b+2*i; hf.extend([(q,q+1,q+2),(q+1,q+3,q+2)])
    hcount+=2*(seg+1)
# tail tuft (both sexes carry one): the coat darkens and lengthens over the last hand's breadth, then a full brush, thick in the middle, that ends in a point
def tuft():
    te=tails[BI['tail7']]; td=nrm(te-heads[BI['tail6']]); back=(te-cen)@td; near=np.linalg.norm(cen-te,axis=1)
    ax=[heads[BI['tail%d'%i]] for i in (4,5,6,7)]+[te]; seg=[(p,q) for p,q in zip(ax,ax[1:])]
    def along(p):      # way to the tip along the tail, and the direction there
        best=(9,0,td); rest_=sum(np.linalg.norm(q-p_) for p_,q in seg)
        for p_,q in seg:
            l=np.linalg.norm(q-p_); u=np.clip((p-p_)@(q-p_)/l/l,0,1); e=np.linalg.norm(p-p_-(q-p_)*u); best=min(best,(e,rest_-l*u,nrm(q-p_)),key=lambda x:x[0]); rest_-=l
        return best
    far=np.array([along(c)[:2] if n<.40 else (9,9) for c,n in zip(cen,near)]); on=far[:,0]<.06
    for lo,hi,n in ((.075,.21,300),(-.01,.085,620)):
        P_,N_,T_,W_=scatter((on&(far[:,1]>=lo)&(far[:,1]<hi)).astype(float),n)
        for i in range(n):
            _,s_,dr=along(P_[i]); dark=float(sstep(.21,.075,s_)); k=rng.uniform(.80,1.15)*.5; full=lo<0; L_=(.055+.105*rng.random()**1.3) if full else (.035+.060*dark)*rng.uniform(.8,1.2)
            root=A(k*.8,.10+.80*dark if not full else rng.uniform(.80,1.),0); strip(P_[i],N_[i],dr,L_,rng.uniform(.011,.018),root,np.array([k*1.1,min(1.,root[1]+.12),0]),W_[i],7 if full else 4,.60 if full else .14,.04,.34,.004,.10 if full else .06,pull=-N_[i]*(.13 if full else 0.),wave=.05)
    flush('tuft')
if 'tuft' in __import__('sys').argv: hv,hn,ht,hc,hw,hu,hx_,hf=[],[],[],[],[],[],[],[]; hcount=0; rng=np.random.default_rng(11); tuft(); raise SystemExit
mc=mane_mask(cen); rc=mane_reach(cen); earw=(W[:,BI['ear_R']]+W[:,BI['ear_L']])[F].max(1); nx=nrm(heads[BI['head']]-heads[BI['neck1']])
top=sstep(1.06,1.14,cen[:,2]); lips=np.linalg.norm(np.stack([np.abs(cen[:,0]),cen[:,1],cen[:,2]],1)-A(.055,1.055,.885),axis=1)<.062; er=np.abs(heads[BI['ear_L']]); ears=(np.linalg.norm(np.stack([np.abs(cen[:,0]),cen[:,1],cen[:,2]],1)-er,axis=1)<.075)&(cen[:,1]>er[1]+.012); mc=mc*~lips*~ears          # none at the corners of the mouth or in front of the ears
g=[scatter((earw<.05+.40*top)*(mc>.35)*(rc<.03)*(.35+mc)*(1+1.2*((cen-EM)[:,1]>-.24)+1.3*top+2.0*top*(np.abs(cen[:,0])>.055)),8200),scatter((earw<.05)*(mc>.35)*(rc>=.03)*(1.15-.5*rc),2900)]
P_,N_,T_,W_=[np.concatenate(q) for q in zip(*g)]; ZN=mane_zone(P_); RE=mane_reach(P_)
# hair falls in locks: neighbours share a way to lie, a length and a shade, and draw together towards their tips
from mathutils.kdtree import KDTree
LK=P_[rng.choice(len(P_),1050,replace=False)]; kd=KDTree(len(LK)); [kd.insert(Vector(q),i) for i,q in enumerate(LK)]; kd.balance()
LJ=rng.normal(0,1,(len(LK),3)); LL=rng.uniform(.80,1.18,len(LK)); LS=rng.uniform(.93,1.07,len(LK)); LW=rng.uniform(.03,.17,len(LK)); LH=rng.random(len(LK))
for i in range(len(P_)):
    p,nr=P_[i],N_[i]; q=p-FC; r=np.linalg.norm(q); x=abs(p[0]); face=float(sstep(.30,.15,r)); up=q[2]/(r+1e-6); re=RE[i]; lk=kd.find(Vector(p))[1]
    halo=float(sstep(-.10,.40,up)*sstep(.46,.33,r)); crest=halo*float(sstep(.09,.03,x)); beard=float(sstep(-.35,-.75,up)*sstep(.42,.20,r)); chest=float(sstep(.86,.72,p[2])*sstep(.46,.58,p[1])); under=float(sstep(.62,.56,p[2])*sstep(.45,.38,p[1])); low=float(sstep(1.00,.80,p[2]))
    Ln=.235+.070*float(sstep(.16,.36,r))+.060*beard+.075*chest-.100*re-.05*under-.055*face*(1-beard); Ln=Ln*(1-halo)+(.150+.075*float(sstep(.15,.26,r)))*halo
    Ln*=LL[lk]*rng.uniform(.72,1.12)
    side=nrm(-nx*.42+A(0,0,-.95)); back=nrm(-nx*.90+A(np.sign(p[0])*.42*float(sstep(.0,.07,x)),0,-.30))          # down the sides of the neck; along its top it lies back and parts
    ridge=float(sstep(.055+.05*float(sstep(.3,.6,r)),.0,x)*sstep(.2,.7,nr[2])); body=nrm(side*(1-ridge)+back*ridge) if re<.02 or p[2]>.60 else nrm(A(0,-.45,-.80))
    ring=nrm(A(q[0]*1.0,-.26,q[2]*.45-.13)); fan=nrm(A(q[0]*(.72-.50*float(sstep(.06,.12,x))),-.52,-.02+.07*crest-.10*float(sstep(.07,.13,x))))                                # the ruff sweeps back from the cheeks and hangs; over the head it lies back
    f1=max(face*(1-halo),0); flow=nrm(body*(1-f1)*(1-halo)+ring*f1+fan*halo*1.2); flow=nrm(flow-nr*min(0,flow@nr)*.7); flow=nrm(flow+(.10-.04*re)*(LJ[lk]-nr*(LJ[lk]@nr))*(1-.7*halo))
    e=p-LK[lk]; e=e-flow*(e@flow); pull=-e/max(Ln,.05)*.20
    grav=(.30+.10*low)*(1-.55*halo)*(1-.30*face*(up>-.3)); k=LS[lk]*rng.uniform(.96,1.04)*.5; zn=min(1,ZN[i]+.16*halo*float(sstep(.19,.27,r))+.12*(LH[lk]-.5)*float(sstep(.02,.2,ZN[i]))); root=np.array([k*.86,zn,re]); tip=np.array([k*1.07,min(1,zn+.10+.05*halo),re])
    strip(p,nr,flow,Ln,rng.uniform(.015,.027),np.clip(root,0,1),np.clip(tip,0,1),W_[i],seg=7,lift=.50+.16*face*(1-halo)-.10*halo-.25*re,grav=grav,flowk=.20+.10*halo,jit=.10+.05*halo,col_h=(.010+.055*rng.random()**1.6)*(1-.62*re)*(1-.25*crest),pull=pull,wave=LW[lk])
def muscle(P):
    """The same swelling as in coat.gdshader, so the hair rides on the muscles: 0..1"""
    p=np.stack([np.abs(P[:,0]),P[:,2],-P[:,1]],1); ball=lambda c,r:np.exp(-((p-A(*c))**2).sum(1)/(r*r))
    return np.minimum(ball((.13,.80,-.48),.24)+.7*ball((.06,.98,-.72),.17)+ball((.13,.68,.36),.22)+.55*ball((.12,.44,-.50),.13)+.45*ball((.10,.42,.32),.12)+.4*ball((.08,.70,0),.30),1.25)/1.25
mu=muscle(P_)
for i in range(len(P_)):
    for k in range(16): hc[i*16+k][3]=mu[i]
flush('mane')
tuft()
# strand texture: four card variants, tapered strands; r=shade g=root-to-tip id a=coverage
TW,TH=2048,1024; img=np.zeros((TH,TW,4),np.float32); img[...,0]=.5; yy=np.arange(TH)/TH
img[...,1]=.5
for tile in range(4):
    x0=tile*TW//4; w_=TW//4; dense=(120,104,90,70)[tile]; ck=rng.uniform(.15,.85,7)                  # fine hairs that gather in a few wisps; the last card is a thin flyaway
    for s in np.argsort(rng.random(dense)):
        cx=rng.uniform(.10,.90); end=(rng.uniform(.66,1.) if rng.random()<.70 else rng.uniform(.34,.66))*(1-.30*abs(2*cx-1)**2); amp=rng.uniform(-.035,.035); ph=rng.uniform(0,6); wisp=ck[np.argmin(abs(ck-cx))]; clump=cx+(wisp-cx)*rng.uniform(.35,.85)
        sh=rng.uniform(.62,1.)**.8; th=rng.uniform(1.3,3.1); idn=rng.random()
        c=cx+(clump-cx)*yy**1.6+amp*np.sin(yy*6+ph)*yy
        for j in range(TH):
            if yy[j]>end: break
            h=th*(1-(yy[j]/end)**4)+.45; cc=x0+np.clip(c[j],.03,.97)*w_; a=max(x0,int(cc-h)); b=min(x0+w_,int(cc+h)+1)
            prof=1-np.abs((np.arange(a,b)-cc)/(h+.5))**2
            img[j,a:b,0]=np.clip(sh*(.72+.28*prof),0,1); img[j,a:b,1]=idn; img[j,a:b,3]=np.maximum(img[j,a:b,3],np.clip(prof*3,0,1))
img[...,2]=img[...,0]
im=bpy.data.images.new("mane_strands",TW,TH,alpha=True); im.colorspace_settings.name='Non-Color'; im.pixels.foreach_set(img[::-1].ravel()); im.filepath_raw=os.path.join(HERE,"..","lion","mane_strands.png"); im.file_format='PNG'; im.save()

cv=lambda a:[float(a[0]),float(a[2]),float(-a[1])]
json.dump(dict(bones=[dict(name=n,parent=int(d['parent'][i]),head=cv(heads[i]),tail=cv(tails[i])) for i,n in enumerate(names)],eye_mid=cv(EM)),open(os.path.join(OUT,'rig.json'),'w'),indent=1)
log('done')
