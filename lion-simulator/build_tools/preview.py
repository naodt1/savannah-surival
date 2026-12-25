import bpy,math,os
from mathutils import Vector
def run(V,F,uv,OUT,HERE,EMc,pre='n'):
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    sc=bpy.context.scene; me=bpy.data.meshes.new('l'); me.from_pydata(V.tolist(),[],F.tolist()); ul=me.uv_layers.new(); ul.data.foreach_set('uv',uv[F.ravel()].ravel())
    m=bpy.data.materials.new('m'); m.use_nodes=True; t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.join(HERE,'..','lion','lioness_albedo.png')); m.node_tree.nodes.active=t; me.materials.append(m); me.shade_smooth()
    sc.collection.objects.link(bpy.data.objects.new('l',me)); sc.render.engine='BLENDER_WORKBENCH'; s=sc.display.shading; s.light='STUDIO'; s.color_type='TEXTURE'; s.show_cavity=True
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.clip_start=.001
    def shot(nm,dr,tg,sz,wh): cam.location=Vector(tg)+Vector(dr).normalized()*4; cam.rotation_euler=(-Vector(dr)).to_track_quat('-Z','Y').to_euler(); cam.data.ortho_scale=sz; sc.render.resolution_x,sc.render.resolution_y=wh; sc.render.filepath=os.path.join(OUT,pre+'_'+nm+'.png'); bpy.ops.render.render(write_still=True)
    e=tuple(EMc)
    shot('right',(1,0,0),(0,.06,.6),2.5,(1000,640)); shot('left',(-1,0,0),(0,0,.6),2.3,(1000,640)); shot('f34',(1,1.6,.4),(0,.2,.6),1.9,(1000,640)); shot('top',(0,-.001,1),(0,0,.6),2.3,(1000,640))
    shot('face',(0,1,.05),(0,e[1],e[2]-.03),.42,(1000,800)); shot('faceR',(1,0.0,0),(0,e[1]-.02,e[2]-.03),.42,(1000,800)); shot('under',(.6,1,-.7),(0,e[1]+.05,e[2]-.12),.22,(1000,800)); shot('eye',(.3,1,.0),(.06,e[1],e[2]+(.08 if pre=='r' else 0)),.14,(1000,800))
