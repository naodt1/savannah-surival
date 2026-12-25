extends SceneTree
## build_tools/out/<name>_static.bin -> res://world/<name>.res
func _init() -> void:
	for nm in ["crocodile", "guineafowl"]:
		var f := FileAccess.open(ProjectSettings.globalize_path("res://build_tools/out/%s_static.bin" % nm), FileAccess.READ); var n := f.get_32(); var ni := f.get_32(); var a := []; a.resize(Mesh.ARRAY_MAX)
		for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
			var d := f.get_buffer(n * 12).to_float32_array(); var o := PackedVector3Array(); o.resize(n)
			for i in n: o[i] = Vector3(d[i * 3], d[i * 3 + 1], d[i * 3 + 2])
			a[k] = o
		var u := f.get_buffer(n * 8).to_float32_array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var w := f.get_buffer(n * 4).to_float32_array()
		for i in n: uv.append(Vector2(u[i * 2], u[i * 2 + 1])); c.append(Color(w[i], 0, 0))
		a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(60.0, 25.0, []); var m := im.get_mesh(); var mt := ShaderMaterial.new(); mt.shader = load("res://world/creature.gdshader"); mt.set_shader_parameter("tex", load("res://prey/%s_body.png" % nm)); mt.set_shader_parameter("bird", nm == "guineafowl"); m.surface_set_material(0, mt)
		print(nm, " saved: ", error_string(ResourceSaver.save(m, "res://world/%s.res" % nm, ResourceSaver.FLAG_COMPRESS)))
	quit()
