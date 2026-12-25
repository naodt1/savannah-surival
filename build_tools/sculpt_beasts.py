"""beasts.py -> skin surface, fewer triangles, UVs -> out/<name>_sculpt.npz, with a quick look in out/b_<name>_*.png
Run: Blender -b -P build_tools/sculpt_beasts.py -- elephant [giraffe rhino] [--look]"""
import bpy,bmesh,sys,os,math,time,numpy as np,openvdb as vdb
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'out'); sys.path.insert(0,HERE); import beasts
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:]
for name in [a for a in args if a in beasts.ALL]:
    t0=time.time(); S=beasts.ALL[name](); lo,hi=np.array(S['box'][0]),np.array(S['box'][1]); h=S['vox']*(1.6 if '--rough' in args else 1); ax=[np.arange(lo[i],hi[i]+h,h) for i in range(3)]; D=np.empty([len(a) for a in ax],np.float32); X,Y=np.meshgrid(ax[1],ax[2],indexing='ij')
    half=len(ax[0])//2+2      # both sides are the same: work out one and mirror it
    n=len(ax[0]); step=16; nb=[F for F in S['forms']]
    for i in range(0,n,step):
        xs=ax[0][i:i+step]
        if xs[0]>h*2: continue
        P=np.empty((len(xs),len(ax[1]),len(ax[2]),3)); P[...,0]=xs[:,None,None]; P[...,1]=X; P[...,2]=Y; D[i:i+step]=beasts.field(nb,P,.0)
    for i in range(n):
        if ax[0][i]>h*2: j=int(round((-ax[0][i]-lo[0])/h)); D[i]=D[max(j,0)]
    np.save(os.path.join(OUT,name+'_field.npy'),D); g=vdb.FloatGrid(1.0); g.copyFromArray(np.clip(D,-6*h,6*h)); g.transform=vdb.createLinearTransform(h); pts,quads=g.convertToQuads(isovalue=0.0); pts=pts+lo
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; me=bpy.data.meshes.new(name); me.from_pydata(pts.tolist(),[],quads.tolist()); ob=bpy.data.objects.new(name,me); sc.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob; ob.select_set(True)
    bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); seen=np.zeros(len(bm.verts),bool); best=[]
    for v0 in bm.verts:
        if seen[v0.index]: continue
        st=[v0]; seen[v0.index]=True; c=[]
        while st:
            v=st.pop(); c.append(v)
            for e in v.link_edges:
                o=e.other_vert(v)
                if not seen[o.index]: seen[o.index]=True; st.append(o)
        if len(c)>len(best): best=c
    k=set(best); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v not in k],context='VERTS'); bmesh.ops.triangulate(bm,faces=bm.faces[:]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]); bm.to_mesh(me); bm.free(); full=len(me.polygons)
    m=ob.modifiers.new('s','SMOOTH'); m.factor=.5; m.iterations=2; m=ob.modifiers.new('d','DECIMATE'); m.ratio=S['tris']/full; m.use_symmetry=True; m.symmetry_axis='X'
    # the head keeps more triangles than the barrel of the body
    vg=ob.vertex_groups.new(name='less'); hp=np.array(S['J']['head']); co=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',co); co=co.reshape(-1,3); dd=np.linalg.norm(co-hp,axis=1); w=np.clip((dd-.35*S['size'])/(.5*S['size']),0,1)*.75+.25
    for q in range(5): i=np.flatnonzero(np.round(w*4)==q); vg.add(i.tolist(),max(q/4,.05),'REPLACE') if len(i) else None
    m.vertex_group='less'; m.vertex_group_factor=1.0
    for q in ('s','d'): bpy.ops.object.modifier_apply(modifier=q)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=.004,area_weight=.4); bpy.ops.object.mode_set(mode='OBJECT')
    V=np.array([v.co[:] for v in me.vertices]); F=np.array([p.vertices[:] for p in me.polygons]); U=np.empty(len(me.loops)*2); me.uv_layers[0].data.foreach_get('uv',U); U=U.reshape(-1,3,2)
    np.savez(os.path.join(OUT,name+'_sculpt.npz'),V=V,F=F,U=U,lo=lo,h=h); print('SCULPT',name,'full',full,'->',len(F),'verts',len(V),'%.0f s'%(time.time()-t0))
    if '--look' in args:
        me.shade_smooth(); mt=bpy.data.materials.new('m'); mt.diffuse_color=(.55,.5,.46,1); me.materials.append(mt); dk=bpy.data.materials.new('d'); dk.diffuse_color=(.03,.02,.02,1); iv=bpy.data.materials.new('i'); iv.diffuse_color=(.85,.8,.68,1)
        for (c,r),b,two in S['horns']:
            for s in ((1,-1) if two else (1,)):
                for i in range(len(c)-1):
                    for f in (0,.5):
                        p=c[i]*(1-f)+c[i+1]*f; bpy.ops.mesh.primitive_uv_sphere_add(segments=14,ring_count=8,radius=max(r[i]*(1-f)+r[i+1]*f,.004),location=(p[0]*s,p[1],p[2])); q=bpy.context.object; q.data.materials.append(iv); q.data.shade_smooth()
        for c,r,b in S['eyes']:
            for s in (1,-1): bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=r,location=(c[0]*s,c[1],c[2])); q=bpy.context.object; q.data.materials.append(dk); q.data.shade_smooth()
        sc.render.engine='BLENDER_WORKBENCH'; q=sc.display.shading; q.light='STUDIO'; q.color_type='MATERIAL'; q.show_cavity=True; q.cavity_type='BOTH'
        cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; mid=Vector((lo+hi)/2); L=float((hi-lo).max())
        for i,(d,s,at,rx,ry) in enumerate((((1,0,.0),1.04,mid,1000,900),((.75,1,.22),1.0,mid,1000,900),((0,1,0),.98,mid,800,900),((.9,.7,.15),.36,Vector(hp)+Vector((0,.15*S['size'],-.02)),1000,900))):
            cam.location=at+Vector(d).normalized()*12; cam.rotation_euler=(-Vector(d)).to_track_quat('-Z','Y').to_euler(); cam.data.ortho_scale=L*s; sc.render.resolution_x,sc.render.resolution_y=rx,ry; sc.render.filepath=os.path.join(OUT,f'b_{name}_{i}.png'); bpy.ops.render.render(write_still=True)
