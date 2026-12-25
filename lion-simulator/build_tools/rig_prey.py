"""Rigs wildebeest and buffalo: joints -> heat weights -> small un-pose to a symmetric stance -> out/<name>_*.bin + <name>_rig.json
Run: Blender -b -P build_tools/rig_prey.py [-- --preview]   (after extract_prey.py)"""
import bpy,numpy as np,math,os,json,sys
from mathutils.kdtree import KDTree
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'out'); A=lambda *v:np.array(v,float)
def nrm(v): v=np.asarray(v,float); return v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
def sstep(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
ln=lambda a,b:np.linalg.norm(a-b)
SPEC=dict(
 wildebeest=dict(scale=.86,x0=.06,xf=(.185,.0),xh=(.215,.055),spine=[(-.72,1.32),(-.30,1.36),(.0,1.36),(.32,1.30),(.55,1.36),(.80,1.45)],nose=(1.12,1.16),
  fore=[(.33,1.12),(.12,.88),(.145,.53),(.12,.175),(.24,.04)],hr=[(-.78,1.18),(-.68,.92),(-.86,.60),(-.80,.175),(-.70,.05)],hl=[(-.86,1.18),(-.80,.92),(-1.10,.60),(-1.14,.175),(-1.07,.05)],
  tail=[(-1.0,1.24),(-1.06,1.12),(-1.085,1.0),(-1.085,.88)],ear=(.13,.83,1.56),sw=.10,hw=.10),
 buffalo=dict(scale=.86,x0=.06,xf=(.24,-.10),xh=(.235,-.06),spine=[(-.95,1.55),(-.45,1.50),(.0,1.50),(.50,1.43),(.80,1.45),(1.08,1.54)],nose=(1.58,1.34),
  fore=[(.46,1.22),(.10,.90),(.075,.50),(.03,.175),(.17,.04)],hr=[(-1.08,1.32),(-.98,.98),(-1.19,.66),(-1.18,.18),(-1.05,.04)],hl=[(-1.18,1.32),(-1.12,.98),(-1.50,.66),(-1.52,.20),(-1.43,.04)],
  tail=[(-1.50,1.55),(-1.60,1.30),(-1.61,1.08),(-1.585,.88)],ear=(.25,1.17,1.50),sw=.17,hw=.15))
def ik(a,c,la,lb,s):
    v=c-a; D=min(np.linalg.norm(v),(la+lb)*.999); u=nrm(v); x=(la*la-lb*lb+D*D)/(2*D); h=math.sqrt(max(la*la-x*x,0)); p=np.cross(A(1,0,0),u); p=p if p[1]*s>0 else -p; return a+u*x+p*h
for name,S in SPEC.items():
    d=np.load(os.path.join(OUT,name+'_raw.npz')); V=d['V'];F=d['F'];uv=d['uv'];mat=d['mat']; body=mat==0; x0=S['x0']
    def cx(p,r=.10):                                    # sideways centre of the leg at that height
        q=V[body]; q=q[(np.abs(q[:,2]-p[2])<.03)&(np.abs(q[:,1]-p[1])<.13)&(np.abs(q[:,0]-p[0])<r)]; return A((q[:,0].min()+q[:,0].max())/2,p[1],p[2]) if len(q)>4 else p
    sp=[A(x0*(1 if i<4 else .5 if i==4 else .1),*p) for i,p in enumerate(S['spine'])]; n=['pelvis','spine1','chest','neck1','neck2','head']; P=dict(zip(n,sp)); C={k:v*A(0,1,1) for k,v in P.items()}
    legs={}
    for s,k in (('R',0),('L',1)):
        sg=1-2*k; f=[A(x0+sg*S['sw']*1.05,*S['fore'][0]),A(S['xf'][k],*S['fore'][1])]+[cx(A(S['xf'][k],*p)) for p in S['fore'][2:]]; hh=S['hr'] if s=='R' else S['hl']
        h=[A(x0+sg*S['hw'],*hh[0]),A((x0+sg*S['hw'])*.5+S['xh'][k]*.5,*hh[1])]+[cx(A(S['xh'][k],*p)) for p in hh[2:]]; legs[s]=(f,h)
    can={}; m=lambda w,i:(ln(legs['R'][w][i],legs['R'][w][i+1])+ln(legs['L'][w][i],legs['L'][w][i+1]))/2
    fw=(legs['R'][0][3][0]-legs['L'][0][3][0])/2; hw=(legs['R'][1][3][0]-legs['L'][1][3][0])/2; hw=max(hw,fw*.8)
    cf=[A(S['sw'],*S['fore'][0])]+[A(fw,*p) for p in S['fore'][1:]]
    hy=(S['hr'][0][0]+S['hl'][0][0])/2; hip=A(S['hw'],hy,S['hr'][0][1]); fet=A(hw,hy-.12,.175); hock=fet+nrm(A(0,-.02,1))*m(1,2); ch=[hip,ik(hip,hock,m(1,0),m(1,1),1),hock,fet,fet+A(0,.11,-.13)]
    B=[]
    def bone(n,p,ph,pt,ch_,ct,heat=True): B.append(dict(n=n,p=p,ph=A(*ph),pt=A(*pt),ch=A(*ch_),ct=A(*ct),heat=heat))
    T=[A(x0*(1+.3*i),*p) for i,p in enumerate(S['tail'])]; Tc=[t*A(0,1,1) for t in T]
    bone('root',None,(0,0,0),(0,.2,0),(0,0,0),(0,.2,0),False); bone('pelvis','root',P['pelvis'],T[0],C['pelvis'],Tc[0]); bone('spine1','pelvis',P['pelvis'],P['spine1'],C['pelvis'],C['spine1'])
    bone('spine2','spine1',P['spine1'],P['chest'],C['spine1'],C['chest']); bone('chest','spine2',P['chest'],P['neck1'],C['chest'],C['neck1']); bone('neck1','chest',P['neck1'],P['neck2'],C['neck1'],C['neck2']); bone('neck2','neck1',P['neck2'],P['head'],C['neck2'],C['head'])
    bone('head','neck2',P['head'],A(0,*S['nose']),C['head'],A(0,*S['nose']))
    for s,sg in (('R',1),('L',-1)):
        e=A(sg*S['ear'][0],*S['ear'][1:]); bone('ear_'+s,'head',e,e+A(sg*.15,0,0),e,e+A(sg*.15,0,0),False)
        for w,(pre,par,cc) in enumerate((((('humerus_','forearm_','hand_','ftoes_')),'chest',cf),((('femur_','tibia_','foot_','htoes_')),'pelvis',ch))):
            q=[c*A(sg,1,1) for c in cc]
            for i in range(4): bone(pre[i]+s,par if i==0 else pre[i-1]+s,legs[s][w][i],legs[s][w][i+1],q[i],q[i+1])
    for i in range(3): bone('tail%d'%(i+1),'pelvis' if i==0 else 'tail%d'%i,T[i],T[i+1],Tc[i],Tc[i+1])
    BI={b['n']:i for i,b in enumerate(B)}
    bpy.ops.wm.read_factory_settings(use_empty=True); col=bpy.context.scene.collection
    _,wid=np.unique(np.round(V/2e-5).astype(np.int64),axis=0,return_inverse=True); wid=wid.ravel(); _,first=np.unique(wid,return_index=True); bf=wid[F[body[F[:,0]]]]
    me=bpy.data.meshes.new('p'); me.from_pydata(V[first].tolist(),[],[t for t in bf.tolist() if len(set(t))==3]); prox=bpy.data.objects.new('p',me); col.objects.link(prox)
    arm=bpy.data.armatures.new('a'); rig=bpy.data.objects.new('a',arm); col.objects.link(rig); bpy.context.view_layer.objects.active=rig; bpy.ops.object.mode_set(mode='EDIT')
    for b in B:
        e=arm.edit_bones.new(b['n']); e.head=b['ph']; e.tail=b['pt']; e.use_deform=b['heat']
        if b['p']: e.parent=arm.edit_bones[b['p']]
    bpy.ops.object.mode_set(mode='OBJECT'); rm=prox.modifiers.new('r','REMESH'); rm.mode='VOXEL'; rm.voxel_size=.014; bpy.context.view_layer.objects.active=prox; bpy.ops.object.modifier_apply(modifier='r')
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
    hy_=S['spine'][5][0]; hd=np.maximum(sstep(hy_-.06,hy_+.08,V[:,1]-.25*(S['spine'][5][1]-V[:,2])),0.); hd=np.where(mat==1,1.,hd)
    ex=np.abs(V[:,0]); er=body&(ex>S['ear'][0]+.01)&(np.abs(V[:,1]-S['ear'][1])<.17)&(np.abs(V[:,2]-S['ear'][2])<.17); hd=np.where(er,1.,hd); W*=1-hd[:,None]; W[:,BI['head']]+=hd
    for s,sg in (('R',1),('L',-1)): e=er*sstep(S['ear'][0]+.01,S['ear'][0]+.07,V[:,0]*sg); W*=1-e[:,None]; W[:,BI['ear_'+s]]+=e
    W/=W.sum(1,keepdims=True)
    def fr(h,t): y=nrm(t-h); x=nrm(A(1,0,0)-y*y[0]); return np.stack([x,y,np.cross(x,y)],1)
    O=np.zeros_like(V)
    for i,b in enumerate(B): k=ln(b['ch'],b['ct'])/ln(b['ph'],b['pt']); M=fr(b['ch'],b['ct'])@np.diag([1,k,1])@fr(b['ph'],b['pt']).T; O+=W[:,[i]]*((V-b['ph'])@M.T+b['ch'])
    sc=S['scale']; O*=sc; lift=[O[body&(O[:,1]*sg>0)&(O[:,2]<.4)][:,2].min() for sg in (1,-1)]
    yf,yh=cf[3][1]*sc,ch[3][1]*sc; lev=lambda y:lift[1]+(lift[0]-lift[1])*np.clip((y-yh)/(yf-yh),0,1); O[:,2]-=lev(O[:,1])
    fn=np.cross(O[F[:,1]]-O[F[:,0]],O[F[:,2]]-O[F[:,0]]); wn=np.zeros((wid.max()+1,3))
    for k in range(3): np.add.at(wn,wid[F[:,k]],fn)
    N=nrm(wn)[wid]; cv=lambda a:np.stack([a[:,0],a[:,2],-a[:,1]],1); T3=nrm(np.cross(N,A(.3,.5,.8)))
    for part,k in (('body',0),('horn',1)):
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
    ty=B[BI['tail3']]['ch']*sc; tm=lambda up:(np.abs(cen[:,1]-ty[1])<.10)&(cen[:,2]<ty[2]+up)&(cen[:,1]<ch[2][1]*sc+.05)&(np.abs(cen[:,0])<.09)&(cen[:,2]>.55)
    K=A(.055,.05,.048)
    if name=='wildebeest':
        grow((np.abs(cen[:,0])<.035)&(tn[:,2]>.45)&(cen[:,1]>.10)&(cen[:,1]<.70),420,lambda q,n:A(np.sign(q[0]+rng.normal(0,.02))*.55,-.55,.75),.20,.020,K,K*1.5,.35,1.5)
        grow((np.abs(cen[:,0])<.05)&(tn[:,2]<-.35)&(cen[:,1]>.34)&(cen[:,1]<.80)&(cen[:,2]>.75),460,lambda q,n:A(0,-.25,-1),.20,.018,A(.42,.38,.32),A(.74,.70,.62),.3,.5)
    grow(tm(.03),200,lambda q,n:A(n[0]*.25,n[1]*.25-.1,-1),.34 if name=='wildebeest' else .26,.014,K,K*1.3,.35,.3)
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
        for part in ('body','horn'):
            mt=bpy.data.materials.new(part); mt.use_nodes=True; t=mt.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.join(HERE,'..','prey',f'{name}_{part}.png')); mt.node_tree.nodes.active=t; me.materials.append(mt)
        me.polygons.foreach_set('material_index',mat[F[:,0]]); me.shade_smooth(); s_.collection.objects.link(bpy.data.objects.new('l',me)); s_.render.engine='BLENDER_WORKBENCH'; q=s_.display.shading; q.light='STUDIO'; q.color_type='TEXTURE'
        cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s_.collection.objects.link(cam); s_.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=3.1
        for i,dr in enumerate(((1,0,0),(1,1.4,.4))): cam.location=Vector((0,0,.85))+Vector(dr).normalized()*6; cam.rotation_euler=(-Vector(dr)).to_track_quat('-Z','Y').to_euler(); s_.render.resolution_x,s_.render.resolution_y=1000,640; s_.render.filepath=os.path.join(OUT,f'q_{name}_{i}.png'); bpy.ops.render.render(write_still=True)
