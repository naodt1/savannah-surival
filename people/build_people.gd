extends SceneTree
## <workdir>/<who>.asm (from build_tools/villagers/people.sh) -> res://people/<who>.scn: skeleton, skin, clothes, a light copy for far away.
## Run: godot --headless --audio-driver Dummy --path . --script res://people/build_people.gd -- <workdir>
const WHO := {moran = "man", man = "man", elder = "man", woman = "woman", girl = "child", boy = "child"}
const SHAPES := ["blink", "nose", "lips", "jaw", "cheeks", "lean", "smile", "heavy"]
var f: FileAccess
func _init() -> void:
	var dir := OS.get_cmdline_user_args()[0] + "/"
	for who: String in WHO:
		f = FileAccess.open(dir + who + ".asm", FileAccess.READ); var sk := Skeleton3D.new(); sk.name = "Skeleton"; var skin := Skin.new(); var at := {}; var heads: Array[Vector3] = []
		for i in f.get_32():
			var nm := f.get_buffer(16).get_string_from_ascii(); var pa := _signed(f.get_32()); var p := Vector3(f.get_float(), f.get_float(), f.get_float()); heads.append(p); at[nm] = p
			sk.add_bone(nm); sk.set_bone_parent(i, pa); sk.set_bone_rest(i, Transform3D(Basis(), p - (heads[pa] if pa >= 0 else Vector3.ZERO))); skin.add_named_bind(nm, Transform3D(Basis(), -p))
		sk.reset_bone_poses(); var body: String = WHO[who]
		# skin with eyes, teeth and the shapes a face can take
		var nv := f.get_32(); var ni := f.get_32(); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _v3(nv); a[Mesh.ARRAY_NORMAL] = _v3(nv); a[Mesh.ARRAY_TANGENT] = f.get_buffer(nv * 16).to_float32_array(); a[Mesh.ARRAY_TEX_UV] = _v2(nv); a[Mesh.ARRAY_COLOR] = _col(nv)
		a[Mesh.ARRAY_BONES] = f.get_buffer(nv * 16).to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(nv * 16).to_float32_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
		var im := ImporterMesh.new(); im.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED); var bs := []
		for k in f.get_32(): im.add_blend_shape(SHAPES[k]); bs.append(_shape(a, _v3(nv), _v3(nv)))
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, bs); im.generate_lods(60.0, 25.0, [])
		var m := ShaderMaterial.new(); m.shader = load("res://people/skin.gdshader"); m.set_shader_parameter("skin_map", load("res://people/%s_skin.png" % body)); m.set_shader_parameter("relief", load("res://people/%s_relief.png" % body))
		_mesh(sk, skin, "Skin", im, m, 0.0, 60.0); var note := "%s: skin %d" % [who, ni / 3.0]
		# worn things, near and far
		for far in [false, true]:
			nv = f.get_32(); ni = f.get_32(); a = []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _v3(nv); a[Mesh.ARRAY_NORMAL] = _v3(nv); a[Mesh.ARRAY_TEX_UV] = _v2(nv); a[Mesh.ARRAY_COLOR] = _col(nv); a[Mesh.ARRAY_TEX_UV2] = _v2(nv); a[Mesh.ARRAY_CUSTOM0] = f.get_buffer(nv * 16).to_float32_array()
			a[Mesh.ARRAY_BONES] = f.get_buffer(nv * 16).to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(nv * 16).to_float32_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array(); var w := ImporterMesh.new(); bs = []
			if f.get_32() > 0: w.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED); w.add_blend_shape("heavy"); var z := PackedVector3Array(); z.resize(nv); bs.append(_shape(a, _v3(nv), z))
			w.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, bs, {}, null, "", Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			if not far: w.generate_lods(60.0, 25.0, [])
			m = ShaderMaterial.new(); m.shader = load("res://people/wear.gdshader")
			for q in ["thigh", "shin", "foot"]: m.set_shader_parameter("rest_" + q, at[q + "_R"])
			_mesh(sk, skin, "Far" if far else "Wear", w, m, 60.0 if far else 0.0, 300.0 if far else 60.0); note += (", far %d" if far else ", wear %d") % [ni / 3.0]
		var ps := PackedScene.new(); ps.pack(sk); print(note, "  ", error_string(ResourceSaver.save(ps, "res://people/%s.scn" % who, ResourceSaver.FLAG_COMPRESS)))
	quit()
func _signed(x: int) -> int: return x if x < 0x80000000 else x - 0x100000000
func _shape(a: Array, v: PackedVector3Array, n: PackedVector3Array) -> Array:
	# the file holds differences; Godot wants the whole shape (differences of normals do not survive its packing)
	var s := []; s.resize(Mesh.ARRAY_MAX)
	for i in v.size():
		var was: Vector3 = a[Mesh.ARRAY_NORMAL][i]; var now := (n[i] + was).normalized(); n[i] = was if v[i].length() < 0.00005 or now.dot(was) < 0.5 else now      # folds like the corners of the mouth keep theirs
		v[i] += a[Mesh.ARRAY_VERTEX][i]
	s[Mesh.ARRAY_VERTEX] = v; s[Mesh.ARRAY_NORMAL] = n
	if a[Mesh.ARRAY_TANGENT] != null: s[Mesh.ARRAY_TANGENT] = a[Mesh.ARRAY_TANGENT]
	return s
func _mesh(sk: Skeleton3D, skin: Skin, nm: String, im: ImporterMesh, mat: Material, from: float, to: float) -> void:
	var m := im.get_mesh(); m.surface_set_material(0, mat); if m.get_blend_shape_count() > 0: print(nm, " shape mode ", m.blend_shape_mode); m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var mi := MeshInstance3D.new(); mi.name = nm; mi.mesh = m; mi.skin = skin; mi.extra_cull_margin = 0.7; mi.visibility_range_begin = from; mi.visibility_range_end = to; mi.visibility_range_begin_margin = 1.0 if from > 0 else 0.0; mi.visibility_range_end_margin = 1.0
	if nm == "Far": mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sk.add_child(mi); mi.owner = sk; mi.skeleton = NodePath("..")
func _v3(n: int) -> PackedVector3Array:
	return f.get_buffer(n * 12).to_vector3_array()
func _v2(n: int) -> PackedVector2Array: return f.get_buffer(n * 8).to_vector2_array()
func _col(n: int) -> PackedColorArray: return f.get_buffer(n * 16).to_color_array()
