"""Pulls the lioness out of the animal pack -> out/lioness_raw.npz + lioness_albedo.png (facing +Y, floor at z=0)."""
import bpy,sys,os,numpy as np
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'out')
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[sys.argv.index('--')+1])
L=[o for o in bpy.data.objects if o.type=='MESH' and 'M_Lioness' in o.name][0]
V=np.array([(L.matrix_world@v.co)[:] for v in L.data.vertices]); V=V*[-1,-1,1]        # turn to face +Y
c=(V.min(0)+V.max(0))/2; V-=[c[0],c[1],V[:,2].min()]
m=L.data; m.calc_loop_triangles(); F=np.array([t.vertices[:] for t in m.loop_triangles])
uv=np.zeros((len(V),2)); U=np.zeros(len(m.loops)*2); m.uv_layers[0].data.foreach_get('uv',U); U=U.reshape(-1,2)
vi=np.zeros(len(m.loops),int); m.loops.foreach_get('vertex_index',vi); uv[vi]=U
split=np.abs(uv[vi]-U).max(); print('max uv mismatch',split)
# weld id by position, and islands on the welded mesh
_,wid=np.unique(np.round(V/2e-5).astype(np.int64),axis=0,return_inverse=True); wid=wid.ravel(); par=np.arange(wid.max()+1)
def find(a):
    while par[a]!=a: par[a]=par[par[a]]; a=par[a]
    return a
for f in wid[F]:
    a=find(f[0])
    for b in f[1:]: par[find(b)]=a
isl=np.array([find(w) for w in wid]); ids,isl,cnt=np.unique(isl,return_inverse=True,return_counts=True)
for i in np.argsort(-cnt)[:40]: P=V[isl==i]; print(i,cnt[i],P.min(0).round(3),P.max(0).round(3),'uv',uv[isl==i].min(0).round(2),uv[isl==i].max(0).round(2))
img=[n.image for n in m.materials[0].node_tree.nodes if n.type=='TEX_IMAGE'][0]; img.filepath_raw=os.path.join(HERE,'..','lion','lioness_albedo.png'); img.file_format='PNG'; img.save()
np.savez(os.path.join(OUT,'lioness_raw.npz'),V=V,F=F,uv=uv,wid=wid,isl=isl); print(V.min(0),V.max(0),len(ids),'islands')
me=bpy.data.meshes.new('l'); me.from_pydata(V.tolist(),[],F.tolist()); ul=me.uv_layers.new(); ul.data.foreach_set('uv',uv[F.ravel()].ravel()); me.materials.append(m.materials[0]); me.shade_smooth(); o=bpy.data.objects.new('l',me)
for q in list(bpy.data.objects): bpy.data.objects.remove(q)
o=bpy.data.objects.new('l',me); sc=bpy.context.scene; sc.collection.objects.link(o)
from mathutils import Vector
sc.render.engine='BLENDER_WORKBENCH'; s=sc.display.shading; s.light='STUDIO'; s.color_type='TEXTURE'; s.show_cavity=True
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.clip_start=.001
def shot(nm,pos,rot,w,h,sc_): cam.location=pos; cam.rotation_euler=rot; cam.data.ortho_scale=sc_; sc.render.resolution_x,sc.render.resolution_y=w,h; sc.render.filepath=os.path.join(OUT,nm); bpy.ops.render.render(write_still=True)
import math; q=math.pi/2
shot('v_right.png',(5,0,.52),(q,0,q),1500,660,2.5); shot('v_left.png',(-5,0,.52),(q,0,-q),1500,660,2.5)
shot('v_top.png',(0,0,5),(0,0,-q),1500,780,2.5); shot('v_front.png',(0,5,.52),(q,0,2*q),1200,1050,1.25)
