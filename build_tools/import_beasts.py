"""Brings the elephant and the giraffe by Animal Animator (Sketchfab, CC BY 4.0) onto the game's own bones.
build_tools/out/models/<name>.glb -> out/<name>_<part>.bin + <name>_rig.json (read by prey/build_prey.gd) + prey/<name>_*.png
Run: Blender -b -P build_tools/import_beasts.py -- elephant|giraffe
1 a natural stance: the straight legs of the model, neck, trunk, ears and tail from its idle movement
2 fewer triangles, 3 every bone of the model handed to one or two of the game's bones, 4 its movements stored as turns away from that stance."""
import bpy,bmesh,numpy as np,json,os,sys,re
from mathutils import Vector,Matrix,Quaternion
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'out'); name=sys.argv[sys.argv.index('--')+1]
SPEC=dict(
 elephant=dict(scale=1.58,tris=30000,idle='01_Idle',neck=None,trunks=8,skin=(0,2,3),
  clips=dict(idle='01_Idle',walk='02_Walk',run='03_Run',eat='04_Eating',fight='05_Attack'),
  joint=dict(pelvis='pelvis',spine1='pelvis',spine2='spine_03',chest='spine_04',neck1='neck_01',neck2='neck_02',head='head',jaw='jaw'),
  leg=dict(F=('humerus','forearm','manus','pad_fore'),H=('femur','tibia','pes','pad_hind')),tail=('tail_01','tail_03','tail_06','tail_08')),
 giraffe=dict(scale=1.72,tris=26000,idle='01_Idle_Ruminating',neck=('04_Eat_Browsing',.45),trunks=0,skin=(0,2,3),
  clips=dict(idle='01_Idle_Ruminating',walk='02_Walk',run='03_Run_Gallop',eat='04_Eat_Browsing'),
  joint=dict(pelvis='hips',spine1='hips',spine2='spine_thorax_post',chest='spine_thorax_ant',neck1='neck_T1',neck2='neck_C4',head='skull',jaw='jaw'),
  leg=dict(F=('humerus','radius','metacarpus','pastern_fore'),H=('femur','tibia','metatarsus','pastern_hind')),tail=('tail_01','tail_03','tail_05','tail_07')))[name]
def give(b):
    """which of the game's bones move this bone of the model, and how much"""
    m=re.match(r'(.*)\.([LR])$',b); s=''
    if m: b,s=m.groups()
    F=dict(humerus='humerus_',triceps='humerus_',forearm='forearm_',radius='forearm_',manus='hand_',metacarpus='hand_',pad_fore='ftoes_',pastern_fore='ftoes_',hoof_fore='ftoes_',
           femur='femur_',hams='femur_',tibia='tibia_',pes='foot_',metatarsus='foot_',pad_hind='htoes_',pastern_hind='htoes_',hoof_hind='htoes_')
    H=dict(shoulder_hlp=('chest','humerus_'),elbow_hlp=('humerus_','forearm_'),wrist_hlp=('forearm_','hand_'),carpus_hlp=('forearm_','hand_'),fetlock_fore_hlp=('hand_','ftoes_'),
           hip_hlp=('pelvis','femur_'),knee_hlp=('femur_','tibia_'),stifle_hlp=('femur_','tibia_'),ankle_hlp=('tibia_','foot_'),hock_hlp=('tibia_','foot_'),fetlock_hind_hlp=('foot_','htoes_'))
    if b in F: return {F[b]+s:1.}
    if b in H: return {q+s if q[-1]=='_' else q:.5 for q in H[b]}
    if b=='scapula': return {'chest':1.}
    if b in ('pelvis','hips','GLTF_created_0_rootJoint'): return {'pelvis':1.}
    if b.startswith('trunk_finger'): return {'trunk%d'%SPEC['trunks']:1.}
    if b.startswith('trunk_'): return {'trunk%d'%((int(b[6:])-1)*SPEC['trunks']//16+1):1.}
    if b.startswith('ear_'): return {'ear_'+s:1.} if b in ('ear_root','ear_base') else ({'ear_'+s:.5,'ear2_'+s:.5} if b.endswith('_01') else {'ear2_'+s:1.})
    if b.startswith('tail_hair'): return {'tail3':1.}
    if b.startswith('tail_'): return {1:{'tail1':1.},2:{'tail1':1.},3:{'tail1':.5,'tail2':.5},4:{'tail2':1.},5:{'tail2':1.} if name=='elephant' else {'tail2':.5,'tail3':.5},6:{'tail2':.5,'tail3':.5} if name=='elephant' else {'tail3':1.}}.get(int(b[5:]),{'tail3':1.})
    if b in ('jaw','lip_lower') or b.startswith('tongue'): return {'jaw':1.}
    return dict(spine_01={'spine1':.7,'pelvis':.3},spine_02={'spine1':.4,'spine2':.6},spine_03={'spine2':.6,'chest':.4},spine_04={'chest':1.},neck_01={'neck1':1.},neck_02={'neck2':1.},belly={'spine1':.4,'spine2':.6},
      spine_lumbar={'spine1':.6,'pelvis':.4},spine_thorax_post={'spine2':.8,'chest':.2},spine_thorax_ant={'chest':1.},neck_T1={'chest':.45,'neck1':.55},neck_C7={'neck1':1.},neck_C6={'neck1':1.},neck_C5={'neck1':.7,'neck2':.3},neck_C4={'neck1':.35,'neck2':.65},
      neck_C3={'neck2':1.},neck_C2={'neck2':1.},neck_C1={'neck2':.6,'head':.4},esoph_01={'neck1':1.},esoph_02={'neck1':1.},esoph_03={'neck1':.8,'neck2':.2},esoph_04={'neck1':.5,'neck2':.5},esoph_05={'neck1':.2,'neck2':.8},esoph_06={'neck2':1.},esoph_07={'neck2':1.},esoph_08={'neck2':1.}).get(b,{'head':1.})
def clean(n): return re.sub(r'_\d+$','',n.replace('DEF-','')) if n!='GLTF_created_0_rootJoint' else n
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.join(OUT,'models',name+'.glb')); sc=bpy.context.scene
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; parts=[o for o in bpy.data.objects if o.type=='MESH' and o.find_armature()]; parts.sort(key=lambda o:(['ody','skin','Eye','Tail','Tongue'].index(next(k for k in ['ody','skin','Eye','Tail','Tongue'] if k in o.data.materials[0].name)),o.name)); print('PARTS',[(o.name,o.data.materials[0].name) for o in parts]); PB=arm.pose.bones; full={clean(b.name):b.name for b in PB}
G=np.array([[-1,0,0],[0,0,1],[0,1,0]],float); K=SPEC['scale']; SH=np.zeros(3); g=lambda p:(G@np.asarray(p,float))*K+SH              # Blender -> game: nose to -z, up y
def play(act):
    arm.animation_data_create()
    for t in list(arm.animation_data.nla_tracks): arm.animation_data.nla_tracks.remove(t)
    arm.animation_data.action=act
    if act and hasattr(arm.animation_data,'action_slot') and act.slots: arm.animation_data.action_slot=act.slots[0]
def basis(act,fr):
    for b in PB: b.matrix_basis=Matrix()
    play(bpy.data.actions[act]); sc.frame_set(int(fr),subframe=fr%1); bpy.context.view_layer.update(); return {b.name:b.matrix_basis.copy() for b in PB}
LEG=re.compile(r'scapula|humerus|forearm|radius|manus|metacarpus|pad_|pastern|hoof|femur|tibia|pes|metatarsus|_hlp|triceps|hams|pelvis|hips|root')
I=basis(SPEC['idle'],0); up=basis(SPEC['neck'][0],0) if SPEC['neck'] else None; play(None)
for b in PB:
    n=clean(b.name)
    if LEG.search(n) and 'ear_' not in n and 'trunk' not in n: b.matrix_basis=Matrix(); continue
    m=I[b.name]
    if up and ('neck' in n or n=='skull' or 'esoph' in n): q=m.to_quaternion().slerp(up[b.name].to_quaternion(),SPEC['neck'][1]); m=Matrix.LocRotScale(m.to_translation(),q,m.to_scale())
    b.matrix_basis=m
bpy.context.view_layer.update(); AW=arm.matrix_world.copy(); N0={b.name:(AW@b.matrix).copy() for b in PB}; at=lambda n:g(N0[full[n]].to_translation())
SH=np.array([0,0,.03-(at(SPEC['leg']['F'][0]+'.L')[2]+at(SPEC['leg']['H'][0]+'.L')[2])/2])      # the middle between shoulder and hip is where it turns
# ---- the game's bones, where they turn
B=[]; J=SPEC['joint']; add=lambda n,p,h,t:B.append((n,p,np.array(h,float),np.array(t,float)))
flat=lambda p:np.array([0,p[1],p[2]]); hipz=at(SPEC['leg']['H'][0]+'.L')[2]; pel=flat(at(J['pelvis'])); pel[2]=hipz-.02; t=[flat(at(q)) for q in SPEC['tail']]
s2,ch,n1,n2,hd=[flat(at(J[q])) for q in ('spine2','chest','neck1','neck2','head')]
V0=np.concatenate([np.array([o.matrix_world@v.co for v in (o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.vertices)]) for o in parts])@G.T*K+SH
nose=flat(at('trunk_01')) if SPEC['trunks'] else np.array([0,V0[V0[:,2]<V0[:,2].min()+.02][:,1].mean(),V0[:,2].min()])
add('root',None,(0,0,0),(0,0,-.2)); add('pelvis','root',pel,t[0]); add('spine1','pelvis',pel,s2); add('spine2','spine1',s2,ch); add('chest','spine2',ch,n1); add('neck1','chest',n1,n2); add('neck2','neck1',n2,hd); add('head','neck2',hd,nose)
for s,sg in (('R',1),('L',-1)):
    root='ear_root' if SPEC['trunks'] else 'ear_base'; tip='ear_mid_02' if SPEC['trunks'] else 'ear_tip'; add('ear_'+s,'head',at(root+'.'+s),at(tip+'.'+s)); add('ear2_'+s,'ear_'+s,at(tip+'.'+s),at(tip+'.'+s)*2-at(root+'.'+s))
    for pre,par,ch4 in ((('humerus_','forearm_','hand_','ftoes_'),'chest',SPEC['leg']['F']),(('femur_','tibia_','foot_','htoes_'),'pelvis',SPEC['leg']['H'])):
        q=[(at(c+'.L')*[-1,1,1]+at(c+'.R'))/2*[sg,1,1] for c in ch4]
        for i in range(4): add(pre[i]+s,par if i==0 else pre[i-1]+s,q[i],q[i+1] if i<3 else q[i]*[1,0,1]+[0,.02,-.12*K])
for i in range(3): add('tail%d'%(i+1),'pelvis' if i==0 else 'tail%d'%i,t[i],t[i+1])
add('jaw','head',flat(at('jaw')),flat(at('lip_lower')))
for i in range(SPEC['trunks']): k=i*16//SPEC['trunks']+1; k2=(i+1)*16//SPEC['trunks']+1; add('trunk%d'%(i+1),'head' if i==0 else 'trunk%d'%i,at('trunk_%02d'%k),at('trunk_%02d'%k2) if k2<=16 else at('trunk_finger_down'))
BI={b[0]:i for i,b in enumerate(B)}; low=0.
# ---- skins
dgr=lambda:bpy.context.evaluated_depsgraph_get()
def spread(objs,nm):
    """some parts as one mesh in the model's own rest pose, ears and trunk away from the body: that is how a skin is copied cleanly"""
    out=[]
    for o in objs: c=o.copy(); c.data=o.data.copy(); c.name=nm; c.parent=None; c.modifiers.clear(); sc.collection.objects.link(c); c.data.transform(o.matrix_world); c.matrix_world=Matrix(); out.append(c)
    alone(out[0],out)
    if len(out)>1: bpy.ops.object.join()
    return out[0]
def stand(o):
    """into the stance, and onto the game's bones"""
    n=len(o.data.vertices); w=np.zeros((n,len(B))); gn={x.index:x.name for x in o.vertex_groups}; tk=np.zeros(n)
    for v in o.data.vertices:
        for x in v.groups:
            if gn[x.group]=='tusk': tk[v.index]=x.weight; continue
            for q,k in give(clean(gn[x.group])).items(): w[v.index,BI[q]]+=x.weight*k
    alone(o); m=o.modifiers.new('a','ARMATURE'); m.object=arm; bpy.ops.object.modifier_apply(modifier='a'); o.vertex_groups.clear(); w=np.round(w,3)
    for i,b in enumerate([b[0] for b in B]+['tusk']):
        vg=o.vertex_groups.new(name=b); c=w[:,i] if i<len(B) else np.round(tk,3)
        for x in np.unique(c):
            if x>0: vg.add(np.where(c==x)[0].tolist(),float(x),'REPLACE')
    return o
def alone(a,more=()):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in more]; a.select_set(True); bpy.context.view_layer.objects.active=a
def tidy(o,tris,weld=1e-5):
    me=o.data; bm=bmesh.new(); bm.from_mesh(me)
    if weld: bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=weld)
    bmesh.ops.triangulate(bm,faces=bm.faces[:]); bm.to_mesh(me); bm.free(); n=len(me.polygons); alone(o)
    if tris<n*.97: d=o.modifiers.new('d','DECIMATE'); d.ratio=tris/n; d.use_collapse_triangulate=True; bpy.ops.object.modifier_apply(modifier='d')
    if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
    for p in o.data.polygons: p.use_smooth=True
def bake(hi,lo,px):
    """a new skin in few large pieces; colour and wrinkles come from the detailed model"""
    me=lo.data
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    me.uv_layers.new(name='UVMap'); alone(lo); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.0025,area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT')
    m=bpy.data.materials.new('low'); m.use_nodes=True; nt=m.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); me.materials.clear(); me.materials.append(m)
    for p in me.polygons: p.material_index=0
    sc.render.engine='CYCLES'; sc.cycles.samples=4; sc.cycles.device='CPU'; b=sc.render.bake; b.use_selected_to_active=True; b.cage_extrusion=.012/K*1.6; b.max_ray_distance=.05/K*1.6; b.margin=12
    for kind,suf in (('DIFFUSE','body'),('NORMAL','relief')):
        im=bpy.data.images.new(suf,px,px); im.colorspace_settings.name='sRGB' if kind=='DIFFUSE' else 'Non-Color'; t.image=im; nt.nodes.active=t; alone(lo,[hi]); b.use_pass_direct=b.use_pass_indirect=False; b.use_pass_color=True; bpy.ops.object.bake(type=kind); im.filepath_raw=os.path.join(HERE,'..','prey',f'{name}_{suf}.png'); im.file_format='PNG'; im.save(); print('BAKED',suf)
def write(part,o):
    me=o.data; me.calc_tangents(); L=len(me.loops); get=lambda c,a,n:(lambda x:(c.foreach_get(a,x),x)[1])(np.zeros(L*n,int if a=='vertex_index' else float))
    vi=get(me.loops,'vertex_index',1); tn=get(me.loops,'tangent',3).reshape(-1,3); bs=get(me.loops,'bitangent_sign',1); nr=get(me.loops,'normal',3).reshape(-1,3); uv=get(me.uv_layers[0].data,'uv',2).reshape(-1,2); vco=np.array([v.co[:] for v in me.vertices]); w=np.zeros((len(vco),len(B)))
    for v in me.vertices:
        for x in v.groups:
            if x.group<len(B): w[v.index,x.group]=x.weight
    key=np.concatenate([vi[:,None],np.round(uv*16384).astype(int),bs[:,None].astype(int)],1); _,f1,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); inv=inv.ravel(); ts=np.zeros((len(f1),3)); np.add.at(ts,inv,tn); ts/=np.linalg.norm(ts,axis=1,keepdims=True)+1e-9
    P=vco[vi[f1]]@G.T*K+SH; W=w[vi[f1]]; F=inv.reshape(-1,3)[:,[0,2,1]]; o4=np.argsort(-W,1)[:,:4]; w4=np.take_along_axis(W,o4,1); w4/=w4.sum(1,keepdims=True)+1e-9
    with open(os.path.join(OUT,f'{name}_{part}.bin'),'wb') as fh:
        fh.write(np.array([len(P),F.size],np.int32).tobytes())
        for a in (P,nr[f1]@G.T,ts@G.T,np.concatenate([np.ones((len(P),3)),bs[f1][:,None]],1),uv[f1]*[1,-1]+[0,1],np.zeros((len(P),4))): fh.write(np.ascontiguousarray(a,np.float32).tobytes())
        fh.write(np.ascontiguousarray(o4,np.int32).tobytes()); fh.write(np.ascontiguousarray(w4,np.float32).tobytes()); fh.write(np.ascontiguousarray(F,np.int32).tobytes())
    print('PART',part,'points',len(P),'triangles',len(F),'from',P.min(0).round(2),'to',P.max(0).round(2),'loose',int((W.sum(1)<.5).sum())); return P
def ivory(o):
    """marks the points of the tusks by their colour; they grow out of the same skin"""
    me=o.data; im=[n.image for n in me.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image.colorspace_settings.name=='sRGB'][0]; im=im.copy(); im.scale(2048,2048); px=np.array(im.pixels[:]).reshape(2048,2048,-1); uv=np.zeros(len(me.loops)*2); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,2); vi=np.zeros(len(me.loops),int); me.loops.foreach_get('vertex_index',vi)
    c=px[np.clip((uv[:,1]*2048).astype(int),0,2047),np.clip((uv[:,0]*2048).astype(int),0,2047),:3]; n=len(me.vertices); s=np.zeros((n,3)); np.add.at(s,vi,c); s/=np.maximum(np.bincount(vi,minlength=n),1)[:,None]; P=np.array([v.co[:] for v in me.vertices])@G.T*K+SH
    hz=B[BI['head']][2]; m=((s.mean(1)>.44)&(s[:,1]>s[:,0]*.72)&(P[:,2]<hz[2]-.12)&(np.abs(P[:,0])>.13)&(P[:,1]<hz[1]+.1)).astype(float); ed=np.array([e.vertices[:] for e in me.edges]); dg=np.maximum(np.bincount(ed.ravel(),minlength=n),1)
    for _ in range(6): a=np.zeros(n); np.add.at(a,ed[:,0],m[ed[:,1]]); np.add.at(a,ed[:,1],m[ed[:,0]]); m=(m*.5+.5*a/dg>.5).astype(float)
    pr=np.arange(n)
    def f(a):
        while pr[a]!=a: pr[a]=pr[pr[a]]; a=pr[a]
        return a
    for a,b_ in ed:
        if m[a] and m[b_]: pr[f(a)]=f(b_)
    r=np.array([f(i) for i in range(n)]); ids,cn=np.unique(r[m>0],return_counts=True); top=ids[np.argsort(-cn)[:4]]
    for t_ in top: q=r==t_; print('IVORY',(q&(m>0)).sum(),P[q].min(0).round(2),P[q].max(0).round(2))
    top=[t_ for i,t_ in enumerate(top) if i<2 or P[r==t_][:,1].min()<2.1]; keep=np.isin(r,top)&(m>0); seed=keep.copy()
    for sg in (1,-1):      # colour misses stains and the tip: everything round the line of the tusk, from the lip on, belongs to it
        q=P[seed&(P[:,0]*sg>0)]; c0=q.mean(0); ax=np.linalg.svd(q-c0,full_matrices=False)[2][0]; ax*=1 if ax[2]<0 else -1; t=(q-c0)@ax; bins=np.linspace(t.min(),t.max(),13); T=[];C=[];R=[]
        for a,b_ in zip(bins,bins[1:]):
            z=q[(t>=a)&(t<=b_)]
            if len(z)<6: continue
            mid=(z.min(0)+z.max(0))/2; T.append((a+b_)/2); C.append(mid); d=z-mid; d-=np.outer(d@ax,ax); R.append(np.linalg.norm(d,axis=1).max())
        fc=[np.polyfit(T,np.array(C)[:,i],3) for i in range(3)]; fr=np.polyfit(T,R,2); tt=(P-c0)@ax; cc=np.stack([np.polyval(x,np.clip(tt,T[0],T[-1])) for x in fc],1); d=P-cc; d-=np.outer(d@ax,ax); far=np.linalg.norm(d,axis=1); L_=t.max()-t.min(); lim=np.maximum(np.polyval(fr,np.clip(tt,T[0],T[-1])),.012)
        near=(P[:,0]*sg>0)&(tt>t.min()+.03*L_)&(tt<t.max()+.2*L_)&(far<lim*np.where(tt<t.min()+.18*L_,1.12,1.5)+.006); keep|=near; print('TUSK',sg,'long',L_.round(2),'thick',np.round(R,3),'found',near.sum(),'of',(P[:,0]*sg>0).sum())
    vg=o.vertex_groups.new(name='tusk'); vg.add(np.where(keep)[0].tolist(),1.,'REPLACE')
for p in ('horn','horn2','horn3','hair','eye','tuft','mouth'):
    q=os.path.join(OUT,f'{name}_{p}.bin')
    if os.path.exists(q): os.remove(q)
def picture(o,suf,px): im=[n.image for n in o.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image.colorspace_settings.name=='sRGB'][0]; im=im.copy(); im.scale(px,px); im.filepath_raw=os.path.join(HERE,'..','prey',f'{name}_{suf}.png'); im.file_format='PNG'; im.save()
hi=spread(parts[:1],'hi'); lo=spread(parts[:1],'lo'); me=lo.data; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=1e-5); bm.to_mesh(me); bm.free()
if name=='elephant': ivory(lo)
tidy(lo,SPEC['tris']); bake(hi,lo,2048); stand(lo); eye=spread(parts[1:3],'eye'); tidy(eye,700,0); stand(eye); picture(eye,'eye',256)
if name=='elephant':
    gi=lo.vertex_groups['tusk'].index; on=np.array([sum(x.weight for x in v.groups if x.group==gi) for v in lo.data.vertices])>.5
    def cut(keep,nm):
        c=lo.copy(); c.data=lo.data.copy(); c.name=nm; sc.collection.objects.link(c); bm=bmesh.new(); bm.from_mesh(c.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[f for f in bm.faces if all(on[v.index] for v in f.verts)!=keep],context='FACES'); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
        if not keep:      # the root is closed with the skin of the lip above it, so a calf without tusks has a whole mouth
            new=bmesh.ops.triangulate(bm,faces=bmesh.ops.holes_fill(bm,edges=[e for e in bm.edges if e.is_boundary],sides=0)['faces'])['faces']; ul=bm.loops.layers.uv.active; print('CLOSED',len(new)); ns=set(new)
            for fc in new:
                p=fc.calc_center_median(); g=np.array(G@np.array(p[:]))*K+SH; best=min((l for v in bm.verts for l in v.link_loops[:1] if l.face not in ns and (v.co-p).length<.16/K and (G@np.array(v.co[:]))[1]*K+SH[1]>g[1]+.05),key=lambda l:(l.vert.co-p).length,default=None)
                if best:
                    for i,l in enumerate(fc.loops): l[ul].uv=best[ul].uv+Vector(((i==1)*.004,(i==2)*.004)); l.face.smooth=True
        bm.to_mesh(c.data); bm.free(); return c
    P=write('body',cut(False,'b')); t_=cut(True,'t'); write('horn',t_)
    q=t_.data; co=np.array([v.co[:] for v in q.vertices]); gm=co@G.T*K+SH      # a cow's tusks: thinner and shorter, from the same root
    for sg in (1,-1):
        m=gm[:,0]*sg>0; r=co[m]; back=r[:,1].max(); root=r[r[:,1]>back-.12].mean(0); co[m]=root+(r-root)*.62
    q.vertices.foreach_set('co',co.ravel()); q.update(); write('horn2',t_)
else:
    P=write('body',lo); tuft=spread([parts[3]],'tuft'); tidy(tuft,1e9,0); stand(tuft); write('tuft',tuft); picture(tuft,'tuft',512); mo=spread([parts[4]],'mouth'); tidy(mo,900,0); stand(mo); write('mouth',mo); picture(mo,'mouth',256)
write('eye',eye)
low=np.sort(P[:,1])[:60].mean(); print('SOLE',round(low,3))
# ---- its movements: how far every bone is turned from the stance, 15 times a second
MOVE=['pelvis','spine2','chest','neck1','neck2','head','jaw','ear_L','ear2_L','ear_R','ear2_R','tail1','tail2','tail3']+['trunk%d'%(i+1) for i in range(SPEC['trunks'])]
SRC={m:[b for b in full if give(b).get(m,0)>=.5 and 'lid' not in b and 'eye' not in b and 'esoph' not in b and 'tongue' not in b and b not in ('lip_lower','lip_corner.L','lip_corner.R')] for m in MOVE}
SRC.update(head=['head' if SPEC['trunks'] else 'skull'],jaw=['jaw'],pelvis=[J['pelvis']],chest=[J['chest']]); print('SRC',{k:v for k,v in SRC.items()})
Gm=Matrix(G.tolist()); q0={n:N0[full[n]].to_quaternion() for n in full}; feet=[SPEC['leg'][w][3]+'.'+s for s,w in (('L','H'),('L','F'),('R','H'),('R','F'))]; clips={}
for nm,act in SPEC['clips'].items():
    a=bpy.data.actions[act]; f0,f1=a.frame_range; secs=(f1-f0)/sc.render.fps; n=max(int(round(secs*15)),8) if nm not in ('walk','run') else 48; dat=[]; tr=[]
    for k in range(n):
        basis(act,f0+(f1-f0)*k/n); row=[]
        for m in MOVE:
            qs=[(AW@PB[full[b]].matrix).to_quaternion()@q0[b].inverted() for b in SRC[m]]; q=qs[0]
            for i,x in enumerate(qs[1:]): q=q.slerp(x if q.dot(x)>0 else -x,1/(i+2))
            x=(Gm@q.to_matrix()@Gm.transposed()).to_quaternion(); row+=[x.x,x.y,x.z,x.w]
        dat+=row; tr.append([g((AW@PB[full[f]].matrix).to_translation()).tolist() for f in feet]+[g((AW@PB[full[J['pelvis']]].matrix).to_translation()).tolist()])
    clips[nm]=dict(secs=secs,frames=n,data=[round(x,4) for x in dat]); tr=np.array(tr)
    if nm in ('walk','run'):
        z=tr[:,:4,2]; y=tr[:,:4,1]; F_=np.fft.rfft(z-z.mean(0),axis=0); c=int(np.argmax(np.abs(F_[1:6,0])))+1; ph=(-np.angle(F_[c])/(2*np.pi)+.5)%1      # turn of the cycle when each foot is furthest forward
        dz=np.roll(z,-1,0)-z; back=dz>0; clips[nm]['cycles']=c; clips[nm]['start']=float(ph[0]); cyc=secs/c
        print('GAIT',nm,'secs per stride',round(cyc,2),'cycles',c,'forward LH LF RH RF after LH',((ph-ph[0])%1).round(2),'LH at',round(float(ph[0]),3),'on ground',back.mean(0).round(2),'speed',(np.array([np.median(dz[back[:,f],f]) for f in range(4)])*n/secs).round(2),'reach',(z.max(0)-z.min(0)).round(2),'lift',(y.max(0)-y.min(0)).round(2))
json.dump(dict(bones=[dict(name=b[0],parent=BI[b[1]] if b[1] else -1,head=[float(b[2][0]),float(b[2][1]-low*(b[0]!='root')),float(b[2][2])],tail=[float(b[3][0]),float(b[3][1]-low),float(b[3][2])]) for b in B],move=MOVE,clips=clips),open(os.path.join(OUT,name+'_rig.json'),'w'))
print({b[0]:b[2].round(2).tolist() for b in B if not b[0].endswith('_L')})
