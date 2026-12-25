extends SceneTree
## build_tools/out/car_*.bin (from build_tools/safari_car.py) -> res://visitors/safari_car.scn, with automatic LODs.
## Run: godot --headless --path . --script res://visitors/build_car.gd
var dir := ProjectSettings.globalize_path("res://build_tools/out/")
const WHEELS := {wheel_fl = Vector3(-0.765, 0.402, -1.55), wheel_fr = Vector3(0.765, 0.402, -1.55), wheel_rl = Vector3(-0.765, 0.402, 1.55), wheel_rr = Vector3(0.765, 0.402, 1.55)}
func _init() -> void:
	var paint := ShaderMaterial.new(); paint.shader = load("res://visitors/car.gdshader"); var glass := ShaderMaterial.new(); glass.shader = load("res://visitors/glass.gdshader"); glass.render_priority = 1
	var top := Node3D.new(); top.name = "Car"; var body := _part("body", paint); _put(top, body, "Body")
	var ins := _part("inside", paint); ins.visibility_range_end = 70.0; ins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _put(top, ins, "Inside")
	var g := _part("glass", glass, "lens"); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _put(top, g, "Glass")
	var s := _part("steer", paint); s.visibility_range_end = 25.0; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-28.0)), Vector3(0.40, 1.135, -0.575)); _put(top, s, "Steer")
	var w := _part("wheel", paint)
	for n: String in WHEELS:
		var q := MeshInstance3D.new(); q.mesh = w.mesh; q.position = WHEELS[n]; q.rotation.y = PI if q.position.x < 0.0 else 0.0; _put(top, q, n)
	w.free(); var ps := PackedScene.new(); ps.pack(top); print("saved: ", error_string(ResourceSaver.save(ps, "res://visitors/safari_car.scn", ResourceSaver.FLAG_COMPRESS))); top.free(); quit()
func _put(top: Node3D, n: Node3D, nm: String) -> void: n.name = nm; top.add_child(n); n.owner = top
func _part(nm: String, mat: Material, also := "") -> MeshInstance3D:
	var a := _read(nm)
	if also:
		var b := _read(also); var o: int = a[Mesh.ARRAY_VERTEX].size(); var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]: a[k] = a[k] + b[k]
		for i: int in b[Mesh.ARRAY_INDEX]: ix.append(i + o)
		a[Mesh.ARRAY_INDEX] = ix
	var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mat); im.generate_lods(50.0, 25.0, [])
	var t := []; for i in im.get_surface_lod_count(0): t.append([snappedf(im.get_surface_lod_size(0, i), 0.001), im.get_surface_lod_indices(0, i).size() / 3])
	print(nm, " ", a[Mesh.ARRAY_INDEX].size() / 3, " triangles, lods ", t)
	var mi := MeshInstance3D.new(); mi.mesh = im.get_mesh(); return mi
func _read(nm: String) -> Array:
	var f := FileAccess.open(dir + "car_" + nm + ".bin", FileAccess.READ); var nv := f.get_32(); var ni := f.get_32(); var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v3(f, nv); a[Mesh.ARRAY_NORMAL] = _v3(f, nv); var c := f.get_buffer(nv * 16).to_float32_array(); var u := f.get_buffer(nv * 8).to_float32_array(); var C := PackedColorArray(); var U := PackedVector2Array()
	for i in nv: C.append(Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])); U.append(Vector2(u[i * 2], u[i * 2 + 1]))
	a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array(); return a
func _v3(f: FileAccess, n: int) -> PackedVector3Array:
	var d := f.get_buffer(n * 12).to_float32_array(); var o := PackedVector3Array(); o.resize(n)
	for i in n: o[i] = Vector3(d[i * 3], d[i * 3 + 1], d[i * 3 + 2])
	return o
