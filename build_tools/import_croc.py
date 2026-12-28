"""The Nile crocodile by Animal Animator (Sketchfab, CC BY 4.0), made light enough for a pool full of them: fewer triangles, one clean skin, all its movements kept.
build_tools/out/models/crocodile.glb -> world/crocodile.glb      Run: Blender -b -P build_tools/import_croc.py"""
import bpy,bmesh,os,numpy as np
HERE=os.path.dirname(os.path.abspath(__file__)); bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.join(HERE,'out','models','crocodile.glb')); sc=bpy.context.scene
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; arm.data.pose_position='REST'; bpy.context.view_layer.update(); ms=[o for o in bpy.data.objects if o.type=='MESH' and o.find_armature()]; of=lambda k:[o for o in ms if k in o.data.materials[0].name]
def alone(a,more=()):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in more]; a.select_set(True); bpy.context.view_layer.objects.active=a
def light(o,tris,weld=False):
    if weld: bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=2e-6); bm.to_mesh(o.data); bm.free()
    n=len(o.data.polygons); alone(o)
    if tris<n: d=o.modifiers.new('d','DECIMATE'); d.ratio=tris/n; d.use_collapse_triangulate=True; bpy.ops.object.modifier_move_to_index(modifier='d',index=0); bpy.ops.object.modifier_apply(modifier='d')
    if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
    for p in o.data.polygons: p.use_smooth=True
    while len(o.data.uv_layers)>1: o.data.uv_layers.remove(o.data.uv_layers[-1])
def shrink(im,px,nm,q=90): im=im.copy(); im.scale(px,px*im.size[1]//im.size[0] or px); im.name=nm; im.pack(); return im
body=of('Body'); lids=of('Eyelid'); tongue=of('Tongue'); ey=[o for o in of('Nile_Crocodile_Eye') if 'lid' not in o.data.materials[0].name]; alone(body[0],body); bpy.ops.object.join(); lo=body[0]; hi=lo.copy(); hi.data=lo.data.copy(); sc.collection.objects.link(hi); light(lo,24000,True)
me=lo.data
while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
me.uv_layers.new(name='UVMap'); alone(lo); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.0025,area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT')
m=bpy.data.materials.new('Hide'); m.use_nodes=True; nt=m.node_tree; bs=[n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'][0]; t=nt.nodes.new('ShaderNodeTexImage'); t2=nt.nodes.new('ShaderNodeTexImage'); me.materials.clear(); me.materials.append(m)
for p in me.polygons: p.material_index=0
sc.render.engine='CYCLES'; sc.cycles.samples=4; b=sc.render.bake; b.use_selected_to_active=True; b.cage_extrusion=.004; b.max_ray_distance=.014; b.margin=12
for kind,node in (('DIFFUSE',t),('NORMAL',t2)):
    im=bpy.data.images.new('crocodile_'+kind.lower(),2048,2048); im.colorspace_settings.name='sRGB' if kind=='DIFFUSE' else 'Non-Color'; node.image=im; nt.nodes.active=node; alone(lo,[hi]); b.use_pass_direct=b.use_pass_indirect=False; b.use_pass_color=True; bpy.ops.object.bake(type=kind); im.pack(); print('BAKED',kind)
nt.links.new(t.outputs['Color'],bs.inputs['Base Color']); nm=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(t2.outputs['Color'],nm.inputs['Color']); nt.links.new(nm.outputs['Normal'],bs.inputs['Normal']); bs.inputs['Roughness'].default_value=.62; bs.inputs['Metallic'].default_value=0
def plain(objs,nm,tris,px,rough):
    alone(objs[0],objs)
    if len(objs)>1: bpy.ops.object.join()
    o=objs[0]; im=[n.image for n in o.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image.colorspace_settings.name=='sRGB'][0]; light(o,tris); m=bpy.data.materials.new(nm); m.use_nodes=True; x=m.node_tree.nodes.new('ShaderNodeTexImage'); x.image=shrink(im,px,nm); q=[n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'][0]; m.node_tree.links.new(x.outputs['Color'],q.inputs['Base Color']); q.inputs['Roughness'].default_value=rough; o.data.materials.clear(); o.data.materials.append(m); o.name=nm; return o
lo.name='Hide'; out=[lo,plain(lids,'Lid',700,512,.6)]; out+=[plain(ey,'Eyes',700,256,.1),plain(tongue,'Tongue',1400,512,.4)]
for o in out: print('PART',o.name,len(o.data.vertices),len(o.data.polygons),[g.name for g in o.vertex_groups][:2])
arm.data.pose_position='POSE'; alone(arm,out); bpy.ops.export_scene.gltf(filepath=os.path.join(HERE,'..','world','crocodile.glb'),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='ACTIONS',export_tangents=False,export_image_format='AUTO',export_influence_nb=4,export_optimize_animation_size=True)
print('SAVED',os.path.getsize(os.path.join(HERE,'..','world','crocodile.glb')))
