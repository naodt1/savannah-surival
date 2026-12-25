"""Rigs the frozen lioness: joints placed inside her crouch -> heat weights -> un-posed to a neutral symmetric stance.
Run: Blender -b -P build_tools/rig_lioness.py     (after extract_lioness.py)
Axes: +Y forward, +X her right, +Z up, metres."""
import bpy,numpy as np,math,os,json,sys,time
from mathutils import Vector
from mathutils.kdtree import KDTree
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'out'); t0=time.time()
def log(*a): print('[rig %4.1fs]'%(time.time()-t0),*a,flush=True)
A=lambda *v:np.array(v,float)
def nrm(v): v=np.asarray(v,float); return v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
def sstep(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
d=np.load(os.path.join(OUT,'lioness_raw.npz')); V=d['V'];F=d['F'];uv=d['uv'];wid=d['wid'];isl=d['isl']
SKIN=np.bincount(isl).argmax(); skin=isl==SKIN
def snap(p,dr,rad=.10,h=.018):
    """centre of the limb's cross-section through p"""
    p=A(*p); dr=nrm(dr)
    for _ in range(4):
        q=V[skin]-p; a=q@dr; q=q[(np.abs(a)<h)]; q=q-np.outer(q@dr,dr); q=q[np.linalg.norm(q,axis=1)<rad]
        if len(q)<5: break
        s=nrm(np.cross(dr,A(0,0,1) if abs(dr[2])<.9 else A(0,1,0))); u=np.cross(s,dr); p=p+s*(np.ptp(q@s)/2+(q@s).min())+u*(np.ptp(q@u)/2+(q@u).min())
    return p
# ---- posed joints (read off the calibrated grid renders)
P=dict(pelvis=A(-.28,-.33,.885),spine1=A(-.16,-.08,.86),chest=A(-.09,.17,.80),neck1=A(-.07,.50,.76),neck2=A(-.08,.66,.80),head=A(-.135,.80,.845))
eR=V[(isl==isl[np.where((V[:,0]>-.24)&(V[:,0]<-.199)&(np.abs(V[:,2]-.867)<.02)&(V[:,1]>1.066)&~skin)[0][0]])]
cen=lambda lo,hi:(lambda q:(q.min(0)+q.max(0))/2)(V[(~skin)&np.all((V>=np.array(lo)-1e-3)&(V<=np.array(hi)+1e-3),1)])
eyeR=cen((-.236,1.067,.847),(-.199,1.101,.887)); eyeL=cen((-.369,.959,.842),(-.334,.993,.882))
HXp=nrm((eyeR-eyeL)*A(1,1,1)); HYp=nrm(np.cross(A(0,0,1),HXp)); HZp=np.cross(HXp,HYp); EM=(eyeR+eyeL)/2; P['head']=P['head']+HXp*((EM-P['head'])@HXp)   # pivot on the face's mid-plane
R_=dict(scap=A(.005,.44,.82),shoulder=A(.09,.62,.52),elbow=A(.20,.50,.325),wrist=snap((.385,.78,.125),(.18,.28,-.18)),fball=A(.455,.895,.045),ftoe=A(.52,.975,.03),
        hip=A(-.205,-.43,.79),knee=A(-.075,-.345,.485),hock=A(-.185,-.575,.295),hball=A(-.085,-.445,.05),htoe=A(-.03,-.365,.03))
L_=dict(scap=A(-.165,.44,.82),shoulder=A(-.205,.62,.52),elbow=A(-.25,.50,.325),wrist=snap((-.13,.79,.145),(.13,.28,-.18)),fball=A(-.105,.935,.045),ftoe=A(-.12,1.03,.03),
        hip=A(-.395,-.37,.79),knee=A(-.425,-.175,.49),hock=A(-.525,-.41,.30),hball=A(-.495,-.235,.05),htoe=A(-.485,-.155,.03))
tl=[(-.345,-.545,.835),(-.385,-.70,.73),(-.43,-.85,.627),(-.46,-.98,.572),(-.495,-1.095,.59),(-.52,-1.17,.67),(-.535,-1.185,.78),(-.54,-1.155,.905)]
tl=[A(*p) for p in tl]; TP=[tl[0]]+[snap(tl[i],tl[i+1]-tl[i-1],.06,.012) for i in range(1,7)]+[tl[7]]
log('wrists',R_['wrist'].round(3),L_['wrist'].round(3)); 
ln=lambda a,b:np.linalg.norm(a-b)
for a,b in (('scap','shoulder'),('shoulder','elbow'),('elbow','wrist'),('wrist','fball'),('hip','knee'),('knee','hock'),('hock','hball')): log(a,b,'R %.3f L %.3f'%(ln(R_[a],R_[b]),ln(L_[a],L_[b])))
mean=lambda a,b:(ln(R_[a],R_[b])+ln(L_[a],L_[b]))/2
# ---- neutral stance
def ik(a,c,la,lb,fwd):
    v=c-a; D=min(np.linalg.norm(v),(la+lb)*.999); u=nrm(v); x=(la*la-lb*lb+D*D)/(2*D); h=math.sqrt(max(la*la-x*x,0)); s=np.cross(A(1,0,0),u); s=s if s[1]*fwd>0 else -s; return a+u*x+s*h
C=dict(pelvis=A(0,-.33,.885)); sp=['pelvis','spine1','chest','neck1','neck2','head']; el=dict(spine1=0,chest=0,neck1=1,neck2=24,head=26)
for a,b in zip(sp,sp[1:]): e=math.radians(el[b]); C[b]=C[a]+A(0,math.cos(e),math.sin(e))*ln(P[a],P[b])
c={}; hipoff=C['pelvis']+A(.10,-.075,-.095); c['hip']=hipoff
c['hball']=A(.105,hipoff[1]-.015,.05); c['htoe']=c['hball']+A(0,.09,-.02); c['hock']=c['hball']+nrm(A(.0,-.085,.29))*mean('hock','hball'); c['knee']=ik(c['hip'],c['hock'],mean('hip','knee'),mean('knee','hock'),1)
c['scap']=C['neck1']+A(.085,-.06,.055); c['shoulder']=C['neck1']+A(.125,.115,-.235)
c['fball']=A(.115,c['shoulder'][1]-.055,.045); c['ftoe']=c['fball']+A(0,.09,-.015); c['wrist']=c['fball']+nrm(A(0,-.045,.15))*mean('wrist','fball'); c['elbow']=ik(c['shoulder'],c['wrist'],mean('shoulder','elbow'),mean('elbow','wrist'),-1)
tz=[A(0,-.555,.845)]; ang=[-38,-55,-66,-72,-68,-52,-30]
for i,a in enumerate(ang): a=math.radians(a); tz.append(tz[-1]+A(0,-math.cos(a),math.sin(a))*ln(TP[i],TP[i+1]))
log('canon',{k:v.round(3).tolist() for k,v in c.items()})
# ---- bones: name,parent,posed head/tail,posed side axis,canon head/tail   (side = lion's right)
B=[]
def bone(n,p,ph,pt,ps,ch,ct,cs=A(1,0,0),heat=True): B.append(dict(n=n,p=p,ph=ph,pt=pt,ps=ps,ch=ch,ct=ct,cs=cs,heat=heat))
up=A(0,0,1); side=lambda f:nrm(np.cross(f,up))
bone('root',None,A(0,0,0),A(0,.2,0),A(1,0,0),A(0,0,0),A(0,.2,0),heat=False)
bone('pelvis','root',P['pelvis'],TP[0],-side(TP[0]-P['pelvis']),C['pelvis'],tz[0])
bone('spine1','pelvis',P['pelvis'],P['spine1'],side(P['spine1']-P['pelvis']),C['pelvis'],C['spine1'])
bone('spine2','spine1',P['spine1'],P['chest'],side(P['chest']-P['spine1']),C['spine1'],C['chest'])
bone('chest','spine2',P['chest'],P['neck1'],side(P['neck1']-P['chest']),C['chest'],C['neck1'])
bone('neck1','chest',P['neck1'],P['neck2'],nrm(side(P['neck2']-P['neck1'])),C['neck1'],C['neck2'])
bone('neck2','neck1',P['neck2'],P['head'],nrm(side(P['head']-P['neck2'])*.7+HXp*.5),C['neck2'],C['head'])
def hp(x,y,z): return EM+HXp*x+HYp*y+HZp*z                                   # head frame is centred between the eyes
em=(EM-P['head']); EMc=C['head']+A(0,em@HYp,em@HZp)
def hc(x,y,z): return EMc+A(x,y,z)
bone('head','neck2',P['head'],P['head']+HYp*.2,HXp,C['head'],C['head']+A(0,.2,0))
JAWH=(-.115,-.118)                                                             # hinge (forward, up) in the head frame
bone('jaw','head',hp(0,*JAWH),hp(0,JAWH[0]+.15,JAWH[1]),HXp,hc(0,*JAWH),hc(0,JAWH[0]+.15,JAWH[1]),heat=False)
ex=np.linalg.norm(eyeR-eyeL)/2
for s,sg,Q in (('R',1,R_),('L',-1,L_)):
    m=A(sg,1,1); q={k:v*m for k,v in c.items()}
    bone('ear_'+s,'head',hp(sg*.115,-.12,.095),hp(sg*.13,-.12,.17),HXp,hc(sg*.115,-.12,.095),hc(sg*.13,-.12,.17),heat=False)
    bone('eye_'+s,'head',hp(sg*ex,0,0),hp(sg*ex,.02,0),HXp,hc(sg*ex,0,0),hc(sg*ex,.02,0),heat=False)
    bone('lid_'+s,'head',hp(sg*ex,0,0),hp(sg*ex,.02,0),HXp,hc(sg*ex,0,0),hc(sg*ex,.02,0),heat=False)
    fp=-nrm(np.cross(Q['shoulder']-Q['elbow'],Q['wrist']-Q['elbow'])); fc=-nrm(np.cross(q['shoulder']-q['elbow'],q['wrist']-q['elbow'])); 
    fp=fp if fp[0]>0 else -fp; fc=A(1,0,0)
    hh=nrm(np.cross(Q['hip']-Q['knee'],Q['hock']-Q['knee'])); hh=hh if hh[0]>0 else -hh
    pw=nrm(np.cross(Q['ftoe']-Q['fball'],up)); hw=nrm(np.cross(Q['htoe']-Q['hball'],up))
    bone('scapula_'+s,'chest',Q['scap'],Q['shoulder'],A(1,0,0),q['scap'],q['shoulder'])
    bone('humerus_'+s,'scapula_'+s,Q['shoulder'],Q['elbow'],nrm(fp+A(.6,0,0)),q['shoulder'],q['elbow'])
    bone('forearm_'+s,'humerus_'+s,Q['elbow'],Q['wrist'],nrm(fp*.5+pw),q['elbow'],q['wrist'])
    bone('hand_'+s,'forearm_'+s,Q['wrist'],Q['fball'],pw,q['wrist'],q['fball']); bone('ftoes_'+s,'hand_'+s,Q['fball'],Q['ftoe'],pw,q['fball'],q['ftoe'])
    bone('femur_'+s,'pelvis',Q['hip'],Q['knee'],nrm(hh+side(P['spine1']-P['pelvis'])*.4),q['hip'],q['knee']); bone('tibia_'+s,'femur_'+s,Q['knee'],Q['hock'],hh,q['knee'],q['hock'])
    bone('foot_'+s,'tibia_'+s,Q['hock'],Q['hball'],hw,q['hock'],q['hball']); bone('htoes_'+s,'foot_'+s,Q['hball'],Q['htoe'],hw,q['hball'],q['htoe'])
for i in range(7): dv=TP[i+1]-TP[i]; bone('tail%d'%(i+1),'pelvis' if i==0 else 'tail%d'%i,TP[i],TP[i+1],nrm(np.cross(up,A(dv[0],dv[1],0)) if i<4 else np.cross(up,TP[4]-TP[0])),tz[i],tz[i+1])
BI={b['n']:i for i,b in enumerate(B)}

# ---- heat weights on a closed voxel proxy of the crouched skin
bpy.ops.wm.read_factory_settings(use_empty=True); col=bpy.context.scene.collection
w_,first=np.unique(wid,return_index=True); used=np.unique(wid[F[skin[F[:,0]]]]); rem=-np.ones(wid.max()+1,int); rem[used]=np.arange(len(used))
me=bpy.data.meshes.new('p'); me.from_pydata(V[first[used]].tolist(),[],[f for f in rem[wid[F[skin[F[:,0]]]]].tolist() if len(set(f))==3]); prox=bpy.data.objects.new('p',me); col.objects.link(prox)
arm=bpy.data.armatures.new('a'); rig=bpy.data.objects.new('a',arm); col.objects.link(rig); bpy.context.view_layer.objects.active=rig; bpy.ops.object.mode_set(mode='EDIT')
for b in B:
    e=arm.edit_bones.new(b['n']); e.head=b['ph']; e.tail=b['pt']; e.use_deform=b['heat']
    if b['p']: e.parent=arm.edit_bones[b['p']]
bpy.ops.object.mode_set(mode='OBJECT')
rm=prox.modifiers.new('r','REMESH'); rm.mode='VOXEL'; rm.voxel_size=.009; bpy.context.view_layer.objects.active=prox; bpy.ops.object.modifier_apply(modifier='r')
bpy.ops.object.select_all(action='DESELECT'); prox.select_set(True); rig.select_set(True); bpy.context.view_layer.objects.active=rig; bpy.ops.object.parent_set(type='ARMATURE_AUTO')
pv=np.array([v.co[:] for v in prox.data.vertices]); PW=np.zeros((len(pv),len(B))); gm={g.index:BI[g.name] for g in prox.vertex_groups if g.name in BI}
for v in prox.data.vertices:
    for g in v.groups:
        if g.group in gm: PW[v.index,gm[g.group]]=g.weight
log('proxy',len(pv),'unweighted',(PW.sum(1)<1e-3).sum())
ed=np.array([e.vertices[:] for e in prox.data.edges]); dg=np.bincount(ed.ravel(),minlength=len(pv))[:,None]
for _ in range(14):
    ac=np.zeros_like(PW); np.add.at(ac,ed[:,0],PW[ed[:,1]]); np.add.at(ac,ed[:,1],PW[ed[:,0]]); PW=.5*PW+.5*ac/np.maximum(dg,1)
kd=KDTree(len(pv)); [kd.insert(p,i) for i,p in enumerate(pv)]; kd.balance()
W=np.zeros((len(V),len(B)))
for i,p in enumerate(V):
    for co,j,dd in kd.find_n(p,4): W[i]+=PW[j]/(dd+.002)
W/=W.sum(1,keepdims=True)+1e-9
hl=(V-EM)@np.stack([HXp,HYp,HZp],1); hx=np.abs(hl[:,0]); f=hl[:,1]; u=hl[:,2]; near=np.linalg.norm(hl,axis=1)<.33
hd=sstep(-.20,-.08,f+.25*u)*near; hd=np.where(~skin&near&(V[:,1]>.9)&(V[:,2]>.6),1.,hd); W*=1-hd[:,None]; W[:,BI['head']]+=hd
for s,sg in (('R',1),('L',-1)):
    e=sstep(.075,.115,u)*sstep(.07,.09,hl[:,0]*sg)*(f<-.03)*near; W*=1-e[:,None]; W[:,BI['ear_'+s]]+=e
# claws follow the toe they sit in, rigidly
for i in range(isl.max()+1):
    k=isl==i
    if i!=SKIN and V[k][:,2].max()<.13: W[k]=W[k].mean(0)
# the sternum belongs to the ribcage, not to the elbows next to it
xc=np.interp(V[:,1],[-.33,-.08,.17,.5,.66],[-.28,-.16,-.09,-.07,-.08]); lat=np.abs(V[:,0]-xc)
tors=sstep(.0,.12,V[:,1])*sstep(.66,.40,V[:,1])*sstep(.30,.34,V[:,2]); k=tors*sstep(.20,.08,lat)*skin
for s_ in 'RL':
    for n_ in ('humerus_','forearm_'): t_=W[:,BI[n_+s_]]*k*(.95 if n_=='forearm_' else .8); W[:,BI[n_+s_]]-=t_; W[:,BI['chest']]+=t_
    t_=W[:,BI['femur_'+s_]]*sstep(-.22,-.10,V[:,1])*.6*sstep(.16,.10,lat); W[:,BI['femur_'+s_]]-=t_; W[:,BI['spine1']]+=t_
skw=np.zeros((wid.max()+1,len(B))); skw[wid]=W; se=wid[F[skin[F[:,0]]]]; se=np.unique(np.sort(np.concatenate([se[:,[0,1]],se[:,[1,2]],se[:,[2,0]]]),axis=1),axis=0); se=se[se[:,0]!=se[:,1]]; sd=np.bincount(se.ravel(),minlength=len(skw))[:,None]
for _ in range(5):
    ac=np.zeros_like(skw); np.add.at(ac,se[:,0],skw[se[:,1]]); np.add.at(ac,se[:,1],skw[se[:,0]]); skw=np.where(sd>0,.5*skw+.5*ac/np.maximum(sd,1),skw)
sm=(skin&(hd<.01)&(V[:,2]>.22))[:,None]; W=np.where(sm,skw[wid],W)
# tail: weights follow arc length so that it bends as a smooth hose
tp=np.array(TP); sl=np.linalg.norm(np.diff(tp,axis=0),axis=1); cs=np.r_[0,np.cumsum(sl)]; best=np.full(len(V),9.); arc=np.zeros(len(V))
for i in range(7):
    q=V-tp[i]; dv=(tp[i+1]-tp[i])/sl[i]; t=np.clip(q@dv,0,sl[i]); dd=np.linalg.norm(q-np.outer(t,dv),axis=1); m_=dd<best; best[m_]=dd[m_]; arc[m_]=cs[i]+t[m_]
tw=np.zeros((len(V),7)); mid=(cs[1:]+cs[:-1])/2
for i in range(7): e_=np.eye(7)[i]; tw[:,i]=np.interp(arc,mid,e_)
tk=sstep(-.60,-.68,V[:,1])*(best<.09)*(V[:,2]>.5); ti=[BI['tail%d'%(i+1)] for i in range(7)]; W*=1-tk[:,None]; W[:,ti]+=tw*tk[:,None]
# jaw: compare walking distance over the skin to the chin and to the muzzle, so the lips separate cleanly
import heapq
hw=np.zeros((wid.max()+1,3)); hw[wid]=hl; hsk=np.zeros(wid.max()+1,bool); hsk[wid[skin]]=True
nb=[[] for _ in range(len(hw))]
for t_ in wid[F[skin[F[:,0]]]]:
    for a_,b_ in ((0,1),(1,2),(2,0)): nb[t_[a_]].append(t_[b_]); nb[t_[b_]].append(t_[a_])
def geo(seed):
    D=np.full(len(hw),9.); D[seed]=0; h=[(0.,int(i)) for i in seed]
    while h:
        d_,i=heapq.heappop(h)
        if d_>D[i] or d_>.3: continue
        for j in nb[i]:
            e=d_+np.linalg.norm(hw[i]-hw[j])
            if e<D[j]: D[j]=e; heapq.heappush(h,(e,j))
    return D
hn=np.zeros_like(hw); fn=np.cross(hl[F[:,1]]-hl[F[:,0]],hl[F[:,2]]-hl[F[:,0]])
for k_ in range(3): np.add.at(hn,wid[F[:,k_]],fn)
hn=nrm(hn); cx=np.abs(hw[:,0]); inhead=hsk&(np.linalg.norm(hw,axis=1)<.33)
ch=np.where(inhead&(cx<.045)&(hw[:,1]>.0)&(hn[:,2]<-.6)&(hw[:,2]<np.percentile(hw[inhead&(hw[:,1]>0)&(cx<.03),2],6)))[0]
mz=np.where(inhead&(hw[:,1]>.0)&(hw[:,2]>-.150)&(hw[:,2]<-.06))[0]
Dc,Dm=geo(ch),geo(mz); log('chin seeds',len(ch),'muzzle',len(mz),'chin u',hw[ch,2].mean().round(3))
g_=(Dm-Dc)[wid]; fwd_=sstep(-.10,.0,f); ang=np.arctan2(-(u-JAWH[1]),f-JAWH[0])
jw=np.where(f>-.015,sstep(-.012,.012,g_),sstep(math.radians(28),math.radians(52),ang)*fwd_*sstep(-.035,.02,g_+.02))*near*skin
W*=1-jw[:,None]; W[:,BI['jaw']]+=jw
nj=[]
for i in range(isl.max()+1):
    k=isl==i; n_=k.sum(); q=hl[k]
    if i==SKIN or not (q[:,2].max()<-.10 and np.linalg.norm(q.mean(0))<.33): continue
    if n_ in (36,60):                                                                 # a tooth: lower teeth narrow towards the top
        lo_,hi_=np.percentile(q[:,2],[25,75]); wl=np.ptp(q[q[:,2]<=lo_][:,:2],axis=0).sum(); wh=np.ptp(q[q[:,2]>=hi_][:,:2],axis=0).sum(); low=wl>wh
    elif n_==297: low=True
    elif n_ in (40,44): low=False                                              # whiskers
    else: sk_=np.where(skin&near)[0]; j_=np.argsort(np.linalg.norm(hl[sk_]-q.mean(0),axis=1))[:6]; low=jw[sk_[j_]].mean()>.5
    if low: W[k]=0; W[k,BI['jaw']]=1; nj.append((i,n_))
log('jaw islands',nj)
# eyes and upper lids
for s_,sg in (('R',1),('L',-1)):
    e=hl-A(sg*ex,0,0); r=np.linalg.norm(e,axis=1); ball=(~skin)&(r<.026); W[ball]=0; W[ball,BI['eye_'+s_]]=1
    l=skin*sstep(.036,.021,r)*sstep(-.002,.006,e[:,2])*sstep(-.02,.0,e[:,1]+.012); W*=1-l[:,None]; W[:,BI['lid_'+s_]]+=l
W/=W.sum(1,keepdims=True)

# ---- un-pose
def frame(h,t,s): y=nrm(t-h); x=nrm(s-y*(s@y)); return np.stack([x,y,np.cross(x,y)],1)
def unpose(V,W):
    O=np.zeros_like(V)
    for i,b in enumerate(B):
        Fp=frame(b['ph'],b['pt'],b['ps']); Fc=frame(b['ch'],b['ct'],b['cs']); k=ln(b['ch'],b['ct'])/ln(b['ph'],b['pt']); M=Fc@np.diag([1,k,1])@Fp.T
        O+=W[:,[i]]*((V-b['ph'])@M.T+b['ch'])
    return O
VC=unpose(V,W)
tuck=np.exp(-((VC[:,1]+.02)/.20)**2)*sstep(.62,.46,VC[:,2])*(np.abs(VC[:,0])<.24)*skin; VC[:,2]+=.030*tuck    # lean belly line
np.savez(os.path.join(OUT,'lioness_rigged.npz'),V=VC,F=F,uv=uv,W=W,wid=wid,isl=isl,skin=skin,hl=hl,EMc=EMc,
  names=[b['n'] for b in B],parent=[BI[b['p']] if b['p'] else -1 for b in B],heads=np.array([b['ch'] for b in B]),tails=np.array([b['ct'] for b in B]),jaw=np.array(JAWH),ex=ex)
log('neutral stance: bounds',VC.min(0).round(3),VC.max(0).round(3))
if '--preview' in sys.argv:
    sys.path.insert(0,HERE); import preview; preview.run(VC,F,uv,OUT,HERE,EMc)
    def rot(V,b,a): i=BI[b]; h=B[i]['ch']; c_,s_=math.cos(a),math.sin(a); M=np.array([[1,0,0],[0,c_,-s_],[0,s_,c_]]); return V+W[:,[i]]*((V-h)@M.T+h-V)
    VR=rot(rot(rot(VC,'jaw',-math.radians(32)),'lid_R',-math.radians(50)),'lid_L',-math.radians(50)); preview.run(VR,F,uv,OUT,HERE,EMc-A(0,0,.08),'r')
