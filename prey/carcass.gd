class_name Carcass
extends Node
## A dead body: blood at the throat, dull eyes, a dark patch on the ground. Whatever eats of it opens it: first the flank, then flesh, ribs and bones.
static var _kit := {}                                    # species -> [skin mesh, bones, hide, meat, bone material]
static var _stain: Array[Texture2D] = []; static var _dull: StandardMaterial3D
var of: Prey; var body: MeshInstance3D; var meat: MeshInstance3D; var bones: MeshInstance3D; var pool: Decal
var shown := 0.0; var _age := -1.0; var _start := 0.72; var _bled := 0.0; var _at := Vector3.INF
static func kit(kind: String) -> Array:
	if _kit.has(kind): return _kit[kind]
	var sk: Mesh = load("res://prey/carcass/%s_skin.res" % kind); var scene: Node = load("res://prey/%s.scn" % kind).instantiate(); var old := (scene.get_node("Body") as MeshInstance3D).mesh.surface_get_material(0); scene.free()
	var hide := ShaderMaterial.new(); var flesh := ShaderMaterial.new(); var bone := ShaderMaterial.new(); flesh.shader = load("res://prey/carcass/meat.gdshader"); bone.shader = load("res://prey/carcass/bone.gdshader")
	if old is StandardMaterial3D:
		hide.shader = load("res://prey/carcass/hide.gdshader"); hide.set_shader_parameter("map", old.albedo_texture); hide.set_shader_parameter("tint", old.albedo_color)
		if old.normal_enabled: hide.set_shader_parameter("relief", old.normal_texture); hide.set_shader_parameter("bumps", 1.0)
	else: hide.shader = load("res://prey/carcass/cattle_hide.gdshader"); hide.set_shader_parameter("map", old.get_shader_parameter("map")); hide.set_shader_parameter("relief", old.get_shader_parameter("relief"))
	for m: ShaderMaterial in [hide, flesh, bone]: for q in ["trunk", "tall", "throat"]: m.set_shader_parameter(q, sk.get_meta(q))
	_kit[kind] = [sk, load("res://prey/carcass/%s_bones.res" % kind), hide, flesh, bone]; return _kit[kind]
static func stain(i: int) -> Texture2D:
	if _stain.is_empty():
		for s in 3:
			var n := FastNoiseLite.new(); n.seed = 11 + s; n.frequency = 0.022; n.fractal_octaves = 4; var im := Image.create_empty(128, 128, true, Image.FORMAT_RGBA8)
			for y in 128:
				for x in 128: var v := Vector2(x - 63.5, y - 63.5) / 63.5; var a := smoothstep(0.0, 0.16, 0.66 - v.length() + n.get_noise_2d(x, y) * 0.62) * smoothstep(1.0, 0.86, v.length()); im.set_pixel(x, y, Color(0.105 + 0.03 * n.get_noise_2d(y, x), 0.010, 0.007, a * 0.93))
			im.generate_mipmaps(); _stain.append(ImageTexture.create_from_image(im))
	return _stain[i % 3]
func _ready() -> void:
	of = get_parent(); _start = of.opened; var k := kit(of.kind); var sk := of.rig.skel; body = sk.get_node("Body"); body.mesh = k[0]; body.material_override = k[2]
	meat = _layer(k[0], k[3]); bones = _layer(k[1], k[4])
	for p in [body, meat, bones]: p.set_instance_shader_parameter("side", -of.rig.fall_dir); p.set_instance_shader_parameter("seed", fmod(of.fit * 97.0, 1.0)); p.set_instance_shader_parameter("start", _start)
	body.set_instance_shader_parameter("wound", 1.0 if of.throat else 0.0)
	if _dull == null: _dull = StandardMaterial3D.new(); _dull.albedo_color = Color(0.105, 0.098, 0.095); _dull.roughness = 0.62; _dull.metallic_specular = 0.25
	var eye := sk.get_node_or_null("Eye"); if eye: eye.material_override = _dull
	for c in sk.get_children(): if c is BoneAttachment3D: c.visible = false       # no more light in a cat's eyes
	shown = eaten(); _show()
func _layer(m: Mesh, mat: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.skin = body.skin; i.extra_cull_margin = 0.8; i.visible = false; i.visibility_range_end = 140.0; of.rig.skel.add_child(i); i.skeleton = NodePath(".."); return i
func eaten() -> float: return clampf(1.0 - of.meat / float(of.k.meat), 0.0, 1.0)
## Somebody sets his teeth in it for the first time: there it opens.
func open_at(p: Vector3) -> void:
	if shown > 0.01: return
	var a := of.rig.point("chest"); var b := of.rig.point("pelvis"); _start = clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.01), 0.15, 1.15)
	var back := (p - a.lerp(b, _start)).dot(of.rig._bas[of.rig.id.chest].y.rotated(Vector3.UP, of.heading)) > 0.0      # from which side he eats
	for q in [body, meat, bones]: q.set_instance_shader_parameter("start", _start); q.set_instance_shader_parameter("high", 0.66 if back else 0.34)
func _show() -> void:
	for p in [body, meat, bones]: p.set_instance_shader_parameter("eaten", shown)
	meat.visible = shown > 0.002; bones.visible = shown > 0.06
func step(dt: float) -> void:
	var e := eaten()
	if absf(e - shown) > 0.0005: shown = move_toward(shown, e, dt * maxf(0.05, absf(e - shown) * 1.5)); _show()
	var old := smoothstep(60.0, 900.0, of.dead_for); if absf(old - _age) > 0.02: _age = old; for p in [body, meat, bones]: p.set_instance_shader_parameter("dry", old)
	_ground(dt)
## Blood soaks into the soil. A body that is dragged leaves the patch behind and makes a small new one.
func _ground(dt: float) -> void:
	var want := (0.45 if of.throat else 0.0) + minf(shown * 2.2, 0.75); _bled = move_toward(_bled, want, dt * (0.10 if of.dead_for < 30.0 else 0.5))
	if _bled < 0.02 or of.carrier != null: return
	var s := of.rig.size * of.scale.x; var c := of.rig.point("neck2").lerp(of.rig.point("spine2"), clampf(shown * 4.0, 0.25, 0.9)); c.y = of.herd.world.ground(c.x, c.z)
	if pool == null or _at.distance_to(c) > 1.6 * s:
		if pool: get_tree().create_tween().tween_property(pool, "albedo_mix", 0.0, 30.0); pool.get_tree().create_timer(31.0).timeout.connect(pool.queue_free); _bled *= 0.4
		pool = Decal.new(); pool.texture_albedo = stain(randi()); pool.cull_mask = 1 << 10; pool.top_level = true; pool.distance_fade_enabled = true; pool.distance_fade_begin = 60.0; pool.distance_fade_length = 20.0; pool.rotation.y = randf() * TAU; pool.upper_fade = 0.1; pool.lower_fade = 0.1; of.herd.world.add_child(pool); pool.global_position = c; _at = c
	var w := s * lerpf(0.5, 2.6, sqrt(minf(_bled, 1.0))); pool.size = Vector3(w, 1.6, w * 0.8)
func _exit_tree() -> void: if is_instance_valid(pool): pool.queue_free()
