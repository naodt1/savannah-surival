"""Rigs zebra, impala, warthog and hyena (same method as rig_prey.py, but every joint is given in 3D so splayed and turned poses work): joints -> heat weights -> small un-pose to a symmetric stance -> out/<name>_*.bin + <name>_rig.json
Run: Blender -b -P build_tools/rig_more.py [-- --preview]   (after extract_more.py and paint_coats.py)"""
import bpy,numpy as np,math,os,json,sys
from mathutils.kdtree import KDTree
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'out'); A=lambda *v:np.array(v,float)
def nrm(v): v=np.asarray(v,float); return v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
def sstep(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
ln=lambda a,b:np.linalg.norm(a-b)
# every joint in the mesh's own coordinates (x right, y forward, z up); yaw = how far the body is turned in the pack's pose
SPEC=dict(
 zebra=dict(scale=.79,yaw=0,fh=.20,sw=.13,hw=.12,spine=[(0,-.74,1.50),(0,-.35,1.50),(0,.03,1.47),(-.02,.34,1.47),(-.05,.63,1.76),(-.07,.88,2.02)],nose=(-.08,1.22,1.66),
  fR=[(.15,.42,1.28),(.14,.14,1.0),(.09,.16,.57),(.10,.12,.20),(.11,.24,.04)],fL=[(-.20,.46,1.28),(-.21,.22,1.0),(-.18,.25,.57),(-.17,.25,.20),(-.18,.37,.04)],
  hR=[(.13,-.80,1.35),(.22,-.66,1.08),(.21,-1.0,.64),(.25,-.91,.20),(.27,-.79,.04)],hL=[(-.15,-.90,1.35),(-.21,-.74,1.08),(-.16,-1.12,.64),(-.20,-1.13,.20),(-.21,-1.02,.04)],
  tail=[(.02,-1.08,1.56),(.04,-1.17,1.53),(.045,-1.22,1.47),(.045,-1.25,1.40)],earR=[(0,.93,2.12),(0,.97,2.22)],earL=[(-.14,.93,2.12),(-.14,.97,2.22)],er=.14),
 impala=dict(scale=.60,yaw=8.5,fh=.15,sw=.11,hw=.10,spine=[(-.16,-.78,1.28),(-.10,-.38,1.30),(-.02,.02,1.30),(.03,.34,1.24),(.06,.58,1.27),(.09,.78,1.32)],nose=(.11,1.13,1.08),
  fR=[(.12,.22,1.12),(.12,.0,.84),(.09,.0,.52),(.07,.01,.15),(.09,.12,.03)],fL=[(-.16,.26,1.12),(-.16,.04,.84),(-.15,.04,.52),(-.13,.04,.15),(-.13,.15,.03)],
  hR=[(-.08,-.85,1.15),(0,-.72,.88),(-.06,-1.06,.58),(-.08,-1.07,.15),(-.06,-.95,.03)],hL=[(-.27,-.82,1.15),(-.31,-.70,.88),(-.28,-1.04,.58),(-.27,-1.04,.15),(-.27,-.93,.03)],
  tail=[(-.17,-1.05,1.36),(-.18,-1.12,1.27),(-.18,-1.15,1.15),(-.18,-1.15,1.0)],earR=[(.20,.82,1.38),(.37,.83,1.47)],earL=[(-.02,.84,1.38),(-.20,.90,1.47)],er=.24,neckup=[(.34,1.27),(.50,1.45),(.61,1.64)],nosec=(.93,1.42)),
 warthog=dict(scale=.68,yaw=0,fh=.11,sw=.11,hw=.10,spine=[(.02,-.60,.85),(.02,-.30,.84),(0,.02,.85),(0,.25,.85),(-.01,.42,.90),(-.01,.56,.94)],nose=(-.02,.98,.75),
  fR=[(.11,.27,.68),(.10,.12,.50),(.055,.18,.29),(.05,.19,.11),(.05,.27,.03)],fL=[(-.12,.12,.68),(-.11,-.04,.50),(-.07,.01,.29),(-.05,.01,.11),(-.05,.09,.03)],
  hR=[(.10,-.60,.72),(.13,-.51,.54),(.09,-.72,.32),(.07,-.66,.11),(.08,-.58,.03)],hL=[(-.07,-.68,.72),(-.07,-.62,.54),(-.02,-.95,.33),(-.01,-.97,.11),(-.01,-.91,.03)],
  tail=[(.04,-.84,.92),(.05,-.90,.80),(.05,-.905,.62),(.05,-.91,.46)],earR=[(.13,.58,1.09),(.2,.6,1.22)],earL=[(-.14,.58,1.09),(-.21,.6,1.22)],er=.15),
 hyena=dict(scale=.90,yaw=-35,fh=.06,sw=.13,hw=.11,spine=[(-.28,-.45,.68),(-.13,-.22,.72),(.03,.02,.74),(.15,.22,.78),(.18,.42,.82),(.17,.58,.86)],nose=(.09,.84,.73),
  fR=[(.24,.13,.66),(.22,.02,.48),(.375,.16,.19),(.42,.19,.06),(.47,.27,.02)],fL=[(-.02,.26,.66),(-.08,.13,.47),(.055,.37,.19),(.10,.47,.06),(.12,.55,.02)],
  hR=[(-.20,-.50,.62),(-.09,-.47,.42),(-.31,-.75,.25),(-.26,-.72,.06),(-.22,-.63,.02)],hL=[(-.36,-.42,.62),(-.37,-.25,.38),(-.50,-.55,.22),(-.49,-.43,.06),(-.46,-.34,.02)],
  tail=[(-.34,-.60,.66),(-.41,-.70,.66),(-.47,-.78,.70),(-.51,-.84,.79)],earR=[(.24,.62,.92),(.30,.68,1.04)],earL=[(.05,.58,.92),(0,.56,1.04)],er=.17,stance=.10))
def ik(a,c,la,lb,s):
    v=c-a; D=min(np.linalg.norm(v),(la+lb)*.999); u=nrm(v); x=(la*la-lb*lb+D*D)/(2*D); h=math.sqrt(max(la*la-x*x,0)); p=np.cross(A(1,0,0),u); p=p if p[1]*s>0 else -p; return a+u*x+p*h
for name,S in SPEC.items():
    d=np.load(os.path.join(OUT,name+'_raw.npz')); V=d['V'];F=d['F'];uv=d['uv'];mat=d['mat']; body=mat==0
    an=math.radians(S['yaw']); ca,sa=math.cos(an),math.sin(an); raw=V.copy(); Z=A(*S['spine'][2])*A(1,1,0)
    def turn(p): p=np.asarray(p,float)-Z; return np.stack([p[...,0]*ca+p[...,1]*sa,-p[...,0]*sa+p[...,1]*ca,p[...,2]],-1)
    V=turn(V); n=['pelvis','spine1','chest','neck1','neck2','head']; P={k:turn(p) for k,p in zip(n,S['spine'])}; NO=turn(S['nose']); C={}; y=P['pelvis'][1]; q=P['pelvis']; mid=(P['pelvis'][0]+P['chest'][0])/2
    for k in n: y+=math.hypot(P[k][0]-q[0],P[k][1]-q[1]); q=P[k]; C[k]=A(0,y,q[2])
    NC=C['head']+A(0,math.hypot(NO[0]-P['head'][0],NO[1]-P['head'][1]),NO[2]-P['head'][2])
    if 'neckup' in S:
        for k,p in zip(n[3:],S['neckup']): C[k]=A(0,p[0]-Z[1],p[1])
        NC=A(0,S['nosec'][0]-Z[1],S['nosec'][1])
    legs={s:([turn(p) for p in S['f'+s]],[turn(p) for p in S['h'+s]]) for s in 'RL'}; m=lambda w,i:(ln(legs['R'][w][i],legs['R'][w][i+1])+ln(legs['L'][w][i],legs['L'][w][i+1]))/2
    av=lambda w,i:(legs['R'][w][i]+legs['L'][w][i])/2; sh=av(0,0); el=av(0,1); fh=S['fh']; tf=lambda w:abs(legs['R'][w][4][1]-legs['R'][w][3][1])*.5+abs(legs['L'][w][4][1]-legs['L'][w][3][1])*.5; sw,hw=S['sw'],S['hw']
    c1=A(sw*.95,el[1],el[2]); c2=c1+nrm(A(-.02,.03,-1))*m(0,1); c3=c2+nrm(A(0,-.03,-1))*m(0,2); cf=[A(sw,sh[1],sh[2]),c1,c2,c3,c3+A(0,tf(0),-fh+.03)]
    hip=A(hw,av(1,0)[1],av(1,0)[2]); fet=A(hw*1.02,hip[1]-S.get('stance',.14),c3[2]); hock=fet+nrm(A(0,-.05,1))*m(1,2); ch=[hip,ik(hip,hock,m(1,0),m(1,1),1),hock,fet,fet+A(0,tf(1),-fh+.03)]
    B=[]
    def bone(n,p,ph,pt,ch_,ct,heat=True): B.append(dict(n=n,p=p,ph=A(*ph),pt=A(*pt),ch=A(*ch_),ct=A(*ct),heat=heat))
    T=[turn(p) for p in S['tail']]; Tc=[]; y=C['pelvis'][1]; q=P['pelvis']
    for t in T: y-=math.hypot(t[0]-q[0],t[1]-q[1]); q=t; Tc.append(A(0,y,t[2]))
    bone('root',None,(0,0,0),(0,.2,0),(0,0,0),(0,.2,0),False); bone('pelvis','root',P['pelvis'],T[0],C['pelvis'],Tc[0]); bone('spine1','pelvis',P['pelvis'],P['spine1'],C['pelvis'],C['spine1'])
    bone('spine2','spine1',P['spine1'],P['chest'],C['spine1'],C['chest']); bone('chest','spine2',P['chest'],P['neck1'],C['chest'],C['neck1']); bone('neck1','chest',P['neck1'],P['neck2'],C['neck1'],C['neck2']); bone('neck2','neck1',P['neck2'],P['head'],C['neck2'],C['head'])
    bone('head','neck2',P['head'],NO,C['head'],NC)
    for s,sg in (('R',1),('L',-1)):
        e,t_=[turn(p) for p in S['ear'+s]]; bone('ear_'+s,'head',e,t_,e,t_,False)
        for w,(pre,par,cc) in enumerate((((('humerus_','forearm_','hand_','ftoes_')),'chest',cf),((('femur_','tibia_','foot_','htoes_')),'pelvis',ch))):
            q=[c*A(sg,1,1) for c in cc]
            for i in range(4): bone(pre[i]+s,par if i==0 else pre[i-1]+s,legs[s][w][i],legs[s][w][i+1],q[i],q[i+1])
    for i in range(3): bone('tail%d'%(i+1),'pelvis' if i==0 else 'tail%d'%i,T[i],T[i+1],Tc[i],Tc[i+1])
    BI={b['n']:i for i,b in enumerate(B)}
    bpy.ops.wm.read_factory_settings(use_empty=True); col=bpy.context.scene.collection
    _,wid=np.unique(np.round(V/2e-5).astype(np.int64),axis=0,return_inverse=True); wid=wid.ravel(); _,first=np.unique(wid,return_index=True); bf=wid[F[body[F[:,0]]]]
    me=bpy.data.meshes.new('p'); me.from_pydata(V[first].tolist(),[],[t for t in bf.tolist() if len(set(t))==3]); import bmesh; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.holes_fill(bm,edges=[e for e in bm.edges if e.is_boundary],sides=0); bmesh.ops.triangulate(bm,faces=bm.faces[:]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]); bm.to_mesh(me); bm.free(); prox=bpy.data.objects.new('p',me); col.objects.link(prox)
    arm=bpy.data.armatures.new('a'); rig=bpy.data.objects.new('a',arm); col.objects.link(rig); bpy.context.view_layer.objects.active=rig; bpy.ops.object.mode_set(mode='EDIT')
    for b in B:
        e=arm.edit_bones.new(b['n']); e.head=b['ph']; e.tail=b['pt']; e.use_deform=b['heat']
        if b['p']: e.parent=arm.edit_bones[b['p']]
    bpy.ops.object.mode_set(mode='OBJECT'); rm=prox.modifiers.new('r','REMESH'); rm.mode='VOXEL'; rm.voxel_size=S.get('vox',.014); bpy.context.view_layer.objects.active=prox; bpy.ops.object.modifier_apply(modifier='r')
    bm=bmesh.new(); bm.from_mesh(prox.data); bm.verts.ensure_lookup_table(); seen=set(); best=[]      # keep the outer skin only
    for v0 in bm.verts:
        if v0.index in seen: continue
        st=[v0]; seen.add(v0.index); comp=[]
        while st:
            v=st.pop(); comp.append(v)
            for e in v.link_edges:
                o_=e.other_vert(v)
                if o_.index not in seen: seen.add(o_.index); st.append(o_)
        if len(comp)>len(best): best=comp
    ks=set(best); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v not in ks],context='VERTS'); bm.to_mesh(prox.data); bm.free()
    bpy.ops.object.select_all(action='DESELECT'); prox.select_set(True); rig.select_set(True); bpy.context.view_layer.objects.active=rig; bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    pv=np.array([v.co[:] for v in prox.data.vertices]); PW=np.zeros((len(pv),len(B))); gm={g.index:BI[g.name] for g in prox.vertex_groups if g.name in BI}
    for v in prox.data.vertices:
        for g in v.groups:
            if g.group in gm: PW[v.index,gm[g.group]]=g.weight
    un=(PW.sum(1)<1e-3).sum(); ed=np.array([e.vertices[:] for e in prox.data.edges]); dg=np.bincount(ed.ravel(),minlength=len(pv))[:,None]
    for _ in range(10):
        ac=np.zeros_like(PW); np.add.at(ac,ed[:,0],PW[ed[:,1]]); np.add.at(ac,ed[:,1],PW[ed[:,0]]); PW=.5*PW+.5*ac/np.maximum(dg,1)
    kd=KDTree(len(pv)); [kd.insert(p,i) for i,p in enumerate(pv)]; kd.balance(); W=np.zeros((len(V),len(B)))
    for i,p in enumerate(V):
        for co,j,dd in kd.find_n(p,4): W[i]+=PW[j]/(dd+.002)
    W/=W.sum(1,keepdims=True)+1e-9
    # skull, horns and ears are rigid; hooves follow the last bone
    dn=nrm(NO-P['head']); df=nrm((NO-P['head'])*A(1,1,0)); q=V-P['head']; hd=sstep(-.05,.07,(q@dn)*.7+(q@df)*.5)*(np.linalg.norm(q,axis=1)<.8)*(V[:,2]>P['head'][2]-.62*ln(NO,P['head'])-.18); hd=np.where(mat==1,1.,hd); ew={}
    for s in 'RL': e,t_=[turn(p) for p in S['ear'+s]]; q=V-e; ew[s]=body*(np.linalg.norm(q,axis=1)<S['er'])*sstep(0,.05,q@nrm(t_-e)); hd=np.maximum(hd,ew[s]>0)
    W*=1-hd[:,None]; W[:,BI['head']]+=hd
    for s in 'RL': W*=1-ew[s][:,None]; W[:,BI['ear_'+s]]+=ew[s]
    W/=W.sum(1,keepdims=True)
    def fr(h,t): y=nrm(t-h); x=nrm(A(1,0,0)-y*y[0]); return np.stack([x,y,np.cross(x,y)],1)
    hb=B[BI['head']]; k=ln(hb['ch'],hb['ct'])/ln(hb['ph'],hb['pt']); HM=fr(hb['ch'],hb['ct'])@fr(hb['ph'],hb['pt']).T; hb['ct']=hb['ch']+HM@(hb['pt']-hb['ph'])
    for s in 'RL':
        b=B[BI['ear_'+s]]; b['ch']=HM@(b['ph']-hb['ph'])+hb['ch']; b['ct']=HM@(b['pt']-hb['ph'])+hb['ch']
    O=np.zeros_like(V)
    for i,b in enumerate(B): k=ln(b['ch'],b['ct'])/ln(b['ph'],b['pt']); M=HM if b['n'][:3] in ('hea','ear') else fr(b['ch'],b['ct'])@np.diag([1,k,1])@fr(b['ph'],b['pt']).T; O+=W[:,[i]]*((V-b['ph'])@M.T+b['ch'])
    sc=S['scale']; O*=sc; lift=[O[body&(O[:,1]*sg>0)&(O[:,2]<(c3[2]+.02)*sc)][:,2].min() for sg in (1,-1)]
    yf,yh=cf[3][1]*sc,ch[3][1]*sc; lev=lambda y:lift[1]+(lift[0]-lift[1])*np.clip((y-yh)/(yf-yh),0,1); O[:,2]-=lev(O[:,1])
    fn=np.cross(O[F[:,1]]-O[F[:,0]],O[F[:,2]]-O[F[:,0]]); wn=np.zeros((wid.max()+1,3))
    for k in range(3): np.add.at(wn,wid[F[:,k]],fn)
    N=nrm(wn)[wid]; cv=lambda a:np.stack([a[:,0],a[:,2],-a[:,1]],1); T3=nrm(np.cross(N,A(.3,.5,.8)))
    for part,k in (('body',0),('horn',1)):
        if not (mat==k).any(): continue
        f=F[mat[F[:,0]]==k]; ids=np.unique(f); r=-np.ones(len(V),int); r[ids]=np.arange(len(ids)); f=r[f][:,[0,2,1]]; w=W[ids]; o=np.argsort(-w,1)[:,:4]; ww=np.take_along_axis(w,o,1); ww/=ww.sum(1,keepdims=True)
        with open(os.path.join(OUT,f'{name}_{part}.bin'),'wb') as fh:
            fh.write(np.array([len(ids),f.size],np.int32).tobytes())
            for a in (cv(O[ids]),cv(N[ids]),cv(T3[ids]),np.ones((len(ids),4)),uv[ids]*[1,-1]+[0,1],np.zeros((len(ids),4))): fh.write(np.ascontiguousarray(a,np.float32).tobytes())
            fh.write(np.ascontiguousarray(o,np.int32).tobytes()); fh.write(np.ascontiguousarray(ww,np.float32).tobytes()); fh.write(np.ascontiguousarray(f,np.int32).tobytes())
    # hair cards: neck mane, beard, tail tuft
    rng=np.random.default_rng(5); H=[]; tri=F[mat[F[:,0]]==0]; cen=O[tri].mean(1); tn=nrm(np.cross(O[tri[:,1]]-O[tri[:,0]],O[tri[:,2]]-O[tri[:,0]])); ar=np.linalg.norm(np.cross(O[tri[:,1]]-O[tri[:,0]],O[tri[:,2]]-O[tri[:,0]]),axis=1)
    def grow(mask,n,dirf,L,wd,c0,c1,stiff,fall):
        pr=ar*mask; pr=pr/pr.sum()
        for t in rng.choice(len(tri),n,p=pr):
            r=rng.dirichlet((1,1,1)); q=(O[tri[t]]*r[:,None]).sum(0); w=(W[tri[t]]*r[:,None]).sum(0); nn=tn[t]; dd=nrm(dirf(q,nn)+rng.normal(0,.12,3)); l=L*rng.uniform(.65,1.15); sd=nrm(np.cross(dd,nn)+1e-6); sh=rng.uniform(.6,1.35); tl=rng.integers(4); rd=rng.random(); pt=q-nn*.006; o=np.argsort(-w)[:4]; ww=w[o]/w[o].sum()
            for k in range(6):
                f=k/5; 
                for e in (-1,1): H.append(np.concatenate([pt+sd*e*wd*(1-.45*f),nrm(nn*.7+np.cross(sd,dd)*.5),dd,np.clip((c0*(1-f)+c1*f)*sh,0,1),[1.],[(tl+.5+e*.46)/4,f],[f,l,rd,stiff],o,ww]))
                dd=nrm(dd+A(0,0,-fall/5)); pt=pt+dd*l/5

    rc=raw[tri].mean(1); rn=nrm(np.cross(raw[tri[:,1]]-raw[tri[:,0]],raw[tri[:,2]]-raw[tri[:,0]])); K=A(.055,.05,.048)
    if name=='zebra':
        an_=(rc[:,1]-.40)*.62+(rc[:,2]-1.50)*.78; neck=.40/.125+an_/.115; blk=np.sin(2*np.pi*neck)>0; crest=(np.abs(rc[:,0]+.02+.05*np.clip(rc[:,1],0,1))<.035)&(rn[:,2]>.25)&(rc[:,1]>.12)&(rc[:,1]<.95)&(rc[:,2]>1.7)
        up=lambda q,n:A(rng.normal(0,.06),-.25,1)
        for mk,c_ in ((crest&blk,K),(crest&~blk,A(.74,.68,.6))): grow(mk,420,up,.115,.016,c_,c_*.75,.9,.05)
        grow(rc[:,1]<-1.15,240,lambda q,n:A(n[0]*.2,-.35,-1),.50,.016,A(.3,.27,.24),K*.8,.35,.5)
    if name=='impala': grow((rc[:,1]<-1.12)&(rc[:,2]<1.08),70,lambda q,n:A(n[0]*.3,-.2,-1),.09,.010,A(.8,.75,.68),A(.85,.8,.74),.4,.2)
    if name=='warthog':
        sp_m=(np.abs(rc[:,0])<.05)&(rn[:,2]>.35)&(rc[:,2]>.95)
        grow(sp_m&(rc[:,1]>-.1)&(rc[:,1]<.55),520,lambda q,n:A(np.sign(q[0]+rng.normal(0,.03))*.7,-.8,.75),.19,.012,A(.10,.07,.05),A(.26,.18,.12),.4,1.6); grow(sp_m&(rc[:,1]>-.6)&(rc[:,1]<=-.1),160,lambda q,n:A(np.sign(q[0]+rng.normal(0,.03))*.7,-1,.4),.10,.010,A(.10,.07,.05),A(.24,.17,.12),.4,1.2)
        grow((rc[:,2]<.52)&(rc[:,1]<-.88)&(rc[:,2]>.42)&(rc[:,0]>.035),80,lambda q,n:A(n[0]*.3,n[1]*.3,-1),.11,.008,K,K*1.3,.4,.2)
    if name=='hyena':
        ax=turn(rc); grow((np.abs(ax[:,0]-np.interp(ax[:,1],[0,.25,.45],[0,P['neck1'][0],P['neck2'][0]]))<.05)&(rn[:,2]>.45)&(ax[:,1]>-.10)&(ax[:,1]<.45)&(rc[:,2]>.85),420,lambda q,n:A(rng.normal(0,.25),-.8,.75),.085,.011,A(.24,.16,.09),A(.44,.31,.18),.5,.6)
        tl_=(rc[:,1]<-.66)&(rc[:,0]<-.36)&(rc[:,2]>.58); grow(tl_&(rc[:,2]<.72),110,lambda q,n:n*.5+A(0,-1,-.2),.10,.011,A(.4,.29,.18),K,.5,.5); grow(tl_&(rc[:,2]>=.70),150,lambda q,n:n*.45+A(0,-1,.1),.12,.012,K,K*.8,.5,.6)
    H=np.array(H); ns=len(H)//12; ix=np.array([[a,a+1,a+2,a+1,a+3,a+2] for i in range(ns) for a in range(i*12,i*12+10,2)]).ravel()
    with open(os.path.join(OUT,f'{name}_hair.bin'),'wb') as fh:
        fh.write(np.array([len(H),len(ix)],np.int32).tobytes())
        for a in (cv(H[:,:3]),cv(H[:,3:6]),cv(H[:,6:9]),H[:,9:13],H[:,13:15],H[:,15:19]): fh.write(np.ascontiguousarray(a,np.float32).tobytes())
        fh.write(np.ascontiguousarray(H[:,19:23],np.int32).tobytes()); fh.write(np.ascontiguousarray(H[:,23:27],np.float32).tobytes()); fh.write(ix.astype(np.int32).tobytes())
    c3=lambda a:[float(a[0]*sc),float(a[2]*sc-lev(a[1]*sc)),float(-a[1]*sc)]
    json.dump(dict(bones=[dict(name=b['n'],parent=BI[b['p']] if b['p'] else -1,head=c3(b['ch']),tail=c3(b['ct'])) for b in B]),open(os.path.join(OUT,name+'_rig.json'),'w'))
    print('RIG',name,'unweighted',un,'bounds',O.min(0).round(2),O.max(0).round(2),'sole z',np.round(lift,3))
    if '--preview' in sys.argv:
        from mathutils import Vector
        for q in list(bpy.data.objects): bpy.data.objects.remove(q)
        s_=bpy.context.scene; me=bpy.data.meshes.new('l'); me.from_pydata(O.tolist(),[],F.tolist()); u=me.uv_layers.new(); u.data.foreach_set('uv',uv[F.ravel()].ravel())
        for part in ('body','horn')[:mat.max()+1]:
            mt=bpy.data.materials.new(part); mt.use_nodes=True; t=mt.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.join(HERE,'..','prey',f'{name}_{part}.png')); mt.node_tree.nodes.active=t; me.materials.append(mt)
        me.polygons.foreach_set('material_index',mat[F[:,0]]); me.shade_smooth(); s_.collection.objects.link(bpy.data.objects.new('l',me)); s_.render.engine='BLENDER_WORKBENCH'; q=s_.display.shading; q.light='STUDIO'; q.color_type='TEXTURE'
        cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s_.collection.objects.link(cam); s_.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=dict(zebra=3.0,impala=2.1,warthog=1.8,hyena=2.0)[name]
        for i,dr in enumerate(((1,0,0),(1,1.4,.4))): cam.location=Vector((0,0,O[:,2].max()/2))+Vector(dr).normalized()*6; cam.rotation_euler=(-Vector(dr)).to_track_quat('-Z','Y').to_euler(); s_.render.resolution_x,s_.render.resolution_y=1000,640; s_.render.filepath=os.path.join(OUT,f'q_{name}_{i}.png'); bpy.ops.render.render(write_still=True)
