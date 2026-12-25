extends SceneTree
## Turns build_tools/out/* into res://lion/lion_model.scn.
## Run: godot --headless --path . --script res://lion/build_scene.gd
const SHELLS := 22
var dir := ProjectSettings.globalize_path("res://build_tools/out/")

func _init() -> void:
	var rig: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "rig.json"))
	var sk := Skeleton3D.new(); sk.name = "Skeleton"
	var skin := Skin.new()
	for i in rig.bones.size():
		var b: Dictionary = rig.bones[i]
		sk.add_bone(b.name); sk.set_bone_parent(i, int(b.parent))
		var h := Vector3(b.head[0], b.head[1], b.head[2])
		var ph := Vector3.ZERO
		if int(b.parent) >= 0:
			var a: Array = rig.bones[int(b.parent)].head; ph = Vector3(a[0], a[1], a[2])
		sk.set_bone_rest(i, Transform3D(Basis(), h - ph))
		sk.set_bone_meta(i, "tail", Vector3(b.tail[0], b.tail[1], b.tail[2]))
		skin.add_named_bind(b.name, Transform3D(Basis(), -h))
	sk.reset_bone_poses()
	var tex: Texture2D = load("res://lion/lioness_albedo.png")
	var hair := _mat("mane", {strands = load("res://lion/mane_strands.png")})
	_add(sk, skin, "body", _mat("coat", {albedo_tex = tex}), 1)
	_add(sk, skin, "fur", _mat("fur", {albedo_tex = tex}), SHELLS)
	_add(sk, skin, "eyes", _mat("eye", {albedo_tex = tex}), 1)
	_add(sk, skin, "mane", hair, 1)
	_add(sk, skin, "tuft", _mat("mane", {strands = load("res://lion/mane_strands.png")}), 1)
	var ps := PackedScene.new(); ps.pack(sk)
	print("saved: ", error_string(ResourceSaver.save(ps, "res://lion/lion_model.scn", ResourceSaver.FLAG_COMPRESS)))
	quit()

func _mat(shader: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://lion/%s.gdshader" % shader)
	for k in params: m.set_shader_parameter(k, params[k])
	return m

func _add(sk: Skeleton3D, skin: Skin, nm: String, mat: Material, shells: int) -> void:
	var f := FileAccess.open(dir + nm + ".bin", FileAccess.READ)
	var nv := f.get_32(); var ni := f.get_32()
	var v := _v3(f, nv)
	var n := _v3(f, nv); var t := _v3(f, nv)
	var c := f.get_buffer(nv * 16).to_float32_array(); var uv := f.get_buffer(nv * 8).to_float32_array(); var x := f.get_buffer(nv * 16).to_float32_array()
	var bi := f.get_buffer(nv * 16).to_int32_array(); var bw := f.get_buffer(nv * 16).to_float32_array(); var ix := f.get_buffer(ni * 4).to_int32_array()
	var tan := PackedFloat32Array(); var col := PackedColorArray(); var uvs := PackedVector2Array()
	for i in nv:
		tan.append_array([t[i].x, t[i].y, t[i].z, 1.0]); uvs.append(Vector2(uv[i * 2], uv[i * 2 + 1]))
		col.append(Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3]))
	var a := []; a.resize(Mesh.ARRAY_MAX)
	var V := PackedVector3Array(); var N := PackedVector3Array(); var T := PackedFloat32Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var X := PackedFloat32Array(); var BI := PackedInt32Array(); var BW := PackedFloat32Array(); var IX := PackedInt32Array()
	for s in shells:
		V.append_array(v); N.append_array(n); T.append_array(tan); C.append_array(col); U.append_array(uvs); X.append_array(x); BI.append_array(bi); BW.append_array(bw)
		var l := PackedVector2Array(); l.resize(nv)
		for i in nv: l[i] = Vector2(float(s + 1) / shells, v[i].y)
		U2.append_array(l)
		var o := ix.duplicate()
		for k in o.size(): o[k] += s * nv
		IX.append_array(o)
	a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TANGENT] = T; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = U2
	a[Mesh.ARRAY_CUSTOM0] = X; a[Mesh.ARRAY_BONES] = BI; a[Mesh.ARRAY_WEIGHTS] = BW; a[Mesh.ARRAY_INDEX] = IX
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new(); mi.name = nm.capitalize(); mi.mesh = m; mi.skin = skin; mi.extra_cull_margin = 0.6
	if nm == "fur": mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sk.add_child(mi); mi.owner = sk; mi.skeleton = NodePath("..")
	print(nm, " ", V.size(), " verts")

func _v3(f: FileAccess, n: int) -> PackedVector3Array:
	var d := f.get_buffer(n * 12).to_float32_array(); var o := PackedVector3Array(); o.resize(n)
	for i in n: o[i] = Vector3(d[i * 3], d[i * 3 + 1], d[i * 3 + 2])
	return o
