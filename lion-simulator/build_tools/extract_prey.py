"""Pulls wildebeest and buffalo (body + horns) out of the pack -> out/<name>_raw.npz, prey/<name>_*.png and grid views."""
import bpy,sys,os,math,numpy as np
from mathutils import Vector
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'out')
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=sys.argv[sys.argv.index('--')+1])
SET=dict(wildebeest=['M_Wildebeest','Gnou_Antler.png'],buffalo=['M_Buffalo','M_Buffalo_Antler']); res={}
for name,mats in SET.items():
    Vs,Fs,Us,Ms=[],[],[],[]; o=0
    for k,mn in enumerate(mats):
        L=[q for q in bpy.data.objects if q.type=='MESH' and q.data.materials and q.data.materials[0].name==mn][0]; m=L.data
        V=np.array([(L.matrix_world@v.co)[:] for v in m.vertices])*[-1,-1,1]; m.calc_loop_triangles(); F=np.array([t.vertices[:] for t in m.loop_triangles])
        U=np.zeros(len(m.loops)*2); m.uv_layers[0].data.foreach_get('uv',U); U=U.reshape(-1,2); vi=np.zeros(len(m.loops),int); m.loops.foreach_get('vertex_index',vi); uv=np.zeros((len(V),2)); uv[vi]=U
        Vs.append(V);Fs.append(F+o);Us.append(uv);Ms.append(np.full(len(V),k)); o+=len(V)
        im=[n.image for n in m.materials[0].node_tree.nodes if n.type=='TEX_IMAGE'][0]; im.filepath_raw=os.path.join(HERE,'..','prey',f'{name}_{["body","horn"][k]}.png'); im.file_format='PNG'; im.save()
    V=np.concatenate(Vs); b=V[Ms[0].size*0:][np.concatenate(Ms)==0]; c=(b.min(0)+b.max(0))/2; V-=[c[0],c[1],b[:,2].min()]
    F=np.concatenate(Fs); uv=np.concatenate(Us); M=np.concatenate(Ms); np.savez(os.path.join(OUT,name+'_raw.npz'),V=V,F=F,uv=uv,mat=M); res[name]=(V,F,uv,M,[bpy.data.materials[x] for x in mats]); print(name,V.min(0).round(3),V.max(0).round(3),len(F))
for q in list(bpy.data.objects): bpy.data.objects.remove(q)
sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'; s=sc.display.shading; s.light='STUDIO'; s.color_type='TEXTURE'; s.show_cavity=True
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; q=math.pi/2
for name,(V,F,uv,M,mats) in res.items():
    me=bpy.data.meshes.new(name); me.from_pydata(V.tolist(),[],F.tolist()); u=me.uv_layers.new(); u.data.foreach_set('uv',uv[F.ravel()].ravel()); [me.materials.append(m) for m in mats]; me.polygons.foreach_set('material_index',M[F[:,0]]); me.shade_smooth(); ob=bpy.data.objects.new(name,me); sc.collection.objects.link(ob)
    S=3.6 if name=='buffalo' else 2.8; zc=1.0 if name=='buffalo' else .9
    for v,pos,rot,(w,h),sz in (('right',(6,0,zc),(q,0,q),(1500,900),S),('top',(0,0,6),(0,0,-q),(1500,600),S),('front',(0,6,zc),(q,0,2*q),(1000,1000),2.2),('back',(0,-6,zc),(q,0,0),(1000,1000),2.2)):
        cam.location=pos; cam.rotation_euler=rot; cam.data.ortho_scale=sz; sc.render.resolution_x,sc.render.resolution_y=w,h; sc.render.filepath=os.path.join(OUT,f'p_{name}_{v}'); bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(ob)
