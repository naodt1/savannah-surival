extends SceneTree
## build_tools/out/<name>_*.bin -> res://prey/<name>.scn, with automatic mesh LODs so a whole herd stays cheap.
## Run: godot --headless --path . --script res://prey/build_prey.gd
var dir := ProjectSettings.globalize_path("res://build_tools/out/")
const TINT := {wildebeest = Color(0.72, 0.70, 0.70), buffalo = Color(0.50, 0.48, 0.47), zebra = Color(0.88, 0.86, 0.84), impala = Color(0.86, 0.84, 0.82), warthog = Color(0.80, 0.72, 0.66), hyena = Color(0.92, 0.88, 0.84), elephant = Color(0.98, 0.95, 0.92), giraffe = Color(0.95, 0.92, 0.88), rhino = Color(0.98, 0.95, 0.92), leopard = Color(0.86, 0.84, 0.82), cheetah = Color(0.86, 0.84, 0.82), cattle = Color(0.96, 0.94, 0.92)}
var only := OS.get_cmdline_user_args()      # names after "--": build just these
func _init() -> void:
	for nm in ["wildebeest", "buffalo", "zebra", "impala", "warthog", "hyena", "elephant", "giraffe", "rhino", "leopard", "cheetah", "cattle"]:
		if not only.is_empty() and not nm in only: continue
		var rig: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + nm + "_rig.json"))
		var sk := Skeleton3D.new(); sk.name = "Skeleton"; var skin := Skin.new(); var heads := []
		for b in rig.bones: heads.append(Vector3(b.head[0], b.head[1], b.head[2]))
		for i in heads.size():
			var b: Dictionary = rig.bones[i]; var pa := int(b.parent)
			sk.add_bone(b.name); sk.set_bone_parent(i, pa); sk.set_bone_rest(i, Transform3D(Basis(), heads[i] - (heads[pa] if pa >= 0 else Vector3.ZERO)))
			sk.set_bone_meta(i, "tail", Vector3(b.tail[0], b.tail[1], b.tail[2])); skin.add_named_bind(b.name, Transform3D(Basis(), -heads[i]))
		sk.reset_bone_poses()
		if rig.has("clips"):                                     # movements made by the artist: turns away from the rest pose
			var clips := {}
			for c: String in rig.clips: var q: Dictionary = rig.clips[c]; clips[c] = {secs = float(q.secs), frames = int(q.frames), cycles = int(q.get("cycles", 1)), start = float(q.get("start", 0.0)), turns = PackedFloat32Array(q.data)}
			sk.set_meta("move", PackedStringArray(rig.move)); sk.set_meta("clips", clips)
		for part: String in ["body", "horn", "horn2", "horn3", "eye", "mouth", "tuft", "hair"]:
			if not FileAccess.file_exists(dir + nm + "_" + part + ".bin"): continue
			var mat: Material
			if part == "hair":
				var h := ShaderMaterial.new(); h.shader = load("res://lion/hair.gdshader"); h.set_shader_parameter("strands", load("res://lion/strands.png")); mat = h
			elif nm == "cattle" and part == "body":
				var h := ShaderMaterial.new(); h.shader = load("res://prey/cattle.gdshader"); h.set_shader_parameter("map", load("res://prey/cattle_body.png")); h.set_shader_parameter("relief", load("res://prey/cattle_relief.png")); mat = h
			else:
				var m := StandardMaterial3D.new(); m.albedo_texture = load("res://prey/%s_%s.png" % [nm, part if part in ["body", "mouth", "tuft"] or part == "eye" and rig.has("clips") else "body" if rig.has("clips") else "horn"]); m.roughness = 0.88 if part == "body" else 0.55; m.metallic_specular = 0.25; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				m.albedo_color = TINT[nm]; if nm == "zebra" and part == "horn": m.roughness = 0.12
				if part == "horn" and nm in ["elephant", "rhino"]: m.roughness = 0.38
				if part == "body" and rig.has("clips"): m.cull_mode = BaseMaterial3D.CULL_DISABLED      # thin ears, seen from both sides
				if part == "tuft": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.4; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.6
				if part == "eye": m.roughness = 0.10; m.metallic_specular = 0.6
				if (part == "body" or part.begins_with("horn") and rig.has("clips")) and ResourceLoader.exists("res://prey/%s_relief.png" % nm): m.normal_enabled = true; m.normal_texture = load("res://prey/%s_relief.png" % nm); m.normal_scale = 1.0
				mat = m
			_add(sk, skin, nm, part, mat)
		var ps := PackedScene.new(); ps.pack(sk); print(nm, " saved: ", error_string(ResourceSaver.save(ps, "res://prey/%s.scn" % nm, ResourceSaver.FLAG_COMPRESS)))
	quit()
func _add(sk: Skeleton3D, skin: Skin, nm: String, part: String, mat: Material) -> void:
	var f := FileAccess.open(dir + nm + "_" + part + ".bin", FileAccess.READ); var nv := f.get_32(); var ni := f.get_32()
	var v := _v3(f, nv); var n := _v3(f, nv); var t := _v3(f, nv); var c := f.get_buffer(nv * 16).to_float32_array(); var uv := f.get_buffer(nv * 8).to_float32_array(); var x := f.get_buffer(nv * 16).to_float32_array()
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n
	var T := PackedFloat32Array(); var C := PackedColorArray(); var U := PackedVector2Array()
	for i in nv: T.append_array([t[i].x, t[i].y, t[i].z, -1.0 if c[i * 4 + 3] < 0.0 else 1.0]); C.append(Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2])); U.append(Vector2(uv[i * 2], uv[i * 2 + 1]))
	a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_BONES] = f.get_buffer(nv * 16).to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(nv * 16).to_float32_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
	var m := ArrayMesh.new()
	if part == "hair":
		a[Mesh.ARRAY_TANGENT] = T; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_CUSTOM0] = x
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	else:
		if nm in ["elephant", "giraffe", "rhino", "cattle"]: a[Mesh.ARRAY_TANGENT] = T
		var own := nm == "cattle" and part == "body"; if own: a[Mesh.ARRAY_CUSTOM0] = x      # where the skin is at rest: the coat pattern hangs on it
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if own else 0); im.generate_lods(60.0, 25.0, []); print(nm, " ", part, " lods ", im.get_surface_lod_count(0)); m = im.get_mesh()
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new(); mi.name = part.capitalize(); mi.mesh = m; mi.skin = skin; mi.extra_cull_margin = 0.8
	if part == "eye": mi.visibility_range_end = 45.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if part == "mouth": mi.visibility_range_end = 45.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if part == "hair": mi.visibility_range_end = 60.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sk.add_child(mi); mi.owner = sk; mi.skeleton = NodePath("..")
func _v3(f: FileAccess, n: int) -> PackedVector3Array:
	var d := f.get_buffer(n * 12).to_float32_array(); var o := PackedVector3Array(); o.resize(n)
	for i in n: o[i] = Vector3(d[i * 3], d[i * 3 + 1], d[i * 3 + 2])
	return o
