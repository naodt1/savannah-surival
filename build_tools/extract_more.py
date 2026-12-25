"""Pulls the other savanna animals out of the pack -> out/<name>_raw.npz, prey/<name>_*.png, and side/top/front views with a 10 cm grid.
Run: Blender -b -P build_tools/extract_more.py -- pack.glb"""
import bpy,sys,os,math,numpy as np
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'out')
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=sys.argv[sys.argv.index('--')+1])
SET=dict(zebra=['M_Body','M_Eye'],impala=['M_Deer.001'],warthog=['M_Warthog','M_Warthog_Tusks'],hyena=['M_Hyena'],crocodile=['M_American_Alligator'],guineafowl=['M_Guineafowl']); res={}
obs={o.data.materials[0].name:o for o in bpy.data.objects if o.type=='MESH' and o.data.materials and o.data.materials[0]}
for name,mats in SET.items():
    Vs,Fs,Us,Ms=[],[],[],[]; o=0
    for k,mn in enumerate(mats):
        L=obs[mn]; m=L.data; V=np.array([(L.matrix_world@v.co)[:] for v in m.vertices])*[-1,-1,1]; m.calc_loop_triangles(); F=np.array([t.vertices[:] for t in m.loop_triangles])
        U=np.zeros(len(m.loops)*2); m.uv_layers[0].data.foreach_get('uv',U); U=U.reshape(-1,2); vi=np.zeros(len(m.loops),int); m.loops.foreach_get('vertex_index',vi); uv=np.zeros((len(V),2)); uv[vi]=U
        Vs.append(V);Fs.append(F+o);Us.append(uv);Ms.append(np.full(len(V),k)); o+=len(V)
        ims=[n for n in m.materials[0].node_tree.nodes if n.type=='TEX_IMAGE']
        if ims: im=ims[0].image; im.filepath_raw=os.path.join(HERE,'..','prey',f'{name}_{["body","horn"][k]}.png'); im.file_format='PNG'; im.save(); m.materials[0].node_tree.nodes.active=ims[0]
        else: print('no texture',mn)
    V=np.concatenate(Vs); M=np.concatenate(Ms); b=V[M==0]; c=(b.min(0)+b.max(0))/2; V-=[c[0],c[1],b[:,2].min()]; F=np.concatenate(Fs); uv=np.concatenate(Us)
    np.savez(os.path.join(OUT,name+'_raw.npz'),V=V,F=F,uv=uv,mat=M); res[name]=(V,F,uv,M,[bpy.data.materials[x] for x in mats]); print('RAW',name,V.min(0).round(2),V.max(0).round(2),len(V),len(F))
for q in list(bpy.data.objects): bpy.data.objects.remove(q)
sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'; s=sc.display.shading; s.light='STUDIO'; s.color_type='TEXTURE'; s.show_cavity=True
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; q=math.pi/2
for name,(V,F,uv,M,mats) in res.items():
    me=bpy.data.meshes.new(name); me.from_pydata(V.tolist(),[],F.tolist()); u=me.uv_layers.new(); u.data.foreach_set('uv',uv[F.ravel()].ravel()); [me.materials.append(m) for m in mats]; me.polygons.foreach_set('material_index',M[F[:,0]]); me.shade_smooth(); ob=bpy.data.objects.new(name,me); sc.collection.objects.link(ob)
    S=(V.max(0)-V.min(0)).max()*1.08; zc=V[:,2].max()/2
    for v,pos,rot in (('right',(9,0,zc),(q,0,q)),('left',(-9,0,zc),(q,0,-q)),('top',(0,0,9),(0,0,-q)),('front',(0,9,zc),(q,0,2*q))):
        cam.location=pos; cam.rotation_euler=rot; cam.data.ortho_scale=S; sc.render.resolution_x,sc.render.resolution_y=1000,1000 if v=='front' else 800; sc.render.filepath=os.path.join(OUT,f'p_{name}_{v}'); bpy.ops.render.render(write_still=True)
    open(os.path.join(OUT,f'p_{name}.txt'),'w').write(f'{S} {zc}'); bpy.data.objects.remove(ob)
