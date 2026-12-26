class_name Eyeshine
## Two small lights on a cat's head, one for each eye.
static var _mat: ShaderMaterial
static func on(sk: Skeleton3D, eye: Vector3, r: float) -> MeshInstance3D:
	if _mat == null: _mat = ShaderMaterial.new(); _mat.shader = load("res://lion/eyeshine.gdshader")
	var b := sk.find_bone("head"); var o := eye - sk.get_bone_global_rest(b).origin; var a := []; a.resize(Mesh.ARRAY_MAX); var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var t := PackedInt32Array()
	for s in [1.0, -1.0]:
		var i := v.size(); t.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: v.append(Vector3(o.x * s, o.y, o.z)); n.append(Vector3(0.42 * s, 0.10, -0.90).normalized()); u.append(c); w.append(Vector2(r, 0))
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = w; a[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.custom_aabb = AABB(o - Vector3.ONE * 0.6, Vector3.ONE * 1.2)
	var q := MeshInstance3D.new(); q.mesh = m; q.material_override = _mat; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.visibility_range_end = 270.0
	var h := BoneAttachment3D.new(); h.bone_name = "head"; sk.add_child(h); h.add_child(q); return q
