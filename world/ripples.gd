class_name Ripples extends Node3D
## What happens when something touches the water: rings, drops, a splash, stirred mud, wet legs, and the sound of it.
static var it: Ripples
const LIFE := 5.0
var mat: ShaderMaterial; var cam: Camera3D
var _rings: Array[Vector4] = []; var _now := 0.0; var _dirty := false
var _drops: Array[GPUParticles3D] = []; var _di := 0
var _sheets: Array[GPUParticles3D] = []; var _si := 0
var _voices: Array[AudioStreamPlayer3D] = []; var _vi := 0; var _wade: AudioStreamRandomizer; var _splash: AudioStreamRandomizer; var _lap: AudioStreamRandomizer; var _flap: AudioStreamRandomizer
var _wet := {}                         # lion -> how high he is wet, how wet, and his small clocks
var count := {rings = 0, splashes = 0, laps = 0, shakes = 0}
func _ready() -> void:
	it = self; _wade = _takes("step_water", 5); _splash = _takes("splash", 4); _lap = _takes("lap", 4); _flap = _takes("shake", 2)
	for i in 6: var a := AudioStreamPlayer3D.new(); a.unit_size = 5.0; a.max_distance = 60.0; add_child(a); _voices.append(a)
	var ball := SphereMesh.new(); ball.radius = 0.0065; ball.height = 0.030; ball.radial_segments = 5; ball.rings = 2
	var m := StandardMaterial3D.new(); m.albedo_color = Color(1.0, 0.98, 0.94, 0.62); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.08; m.metallic_specular = 0.8; ball.material = m
	var veil := QuadMesh.new(); veil.size = Vector2(0.5, 0.5); var vm := StandardMaterial3D.new(); vm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; vm.vertex_color_use_as_albedo = true; vm.roughness = 1.0; vm.albedo_texture = _spatter(); veil.material = vm
	var fade := CurveTexture.new(); var cv := Curve.new(); cv.add_point(Vector2(0, 0.0)); cv.add_point(Vector2(0.12, 1.0)); cv.add_point(Vector2(1, 0.0)); fade.curve = cv
	for i in 12:                             # the sheet of water a running foot throws up
		var pm := ParticleProcessMaterial.new(); pm.gravity = Vector3(0, -8.0, 0); pm.scale_min = 0.7; pm.scale_max = 1.7; pm.angle_min = -40.0; pm.angle_max = 40.0; pm.color = Color(1.0, 0.98, 0.94, 1.0); pm.alpha_curve = fade
		var p := GPUParticles3D.new(); p.amount = 14; p.lifetime = 0.7; p.one_shot = true; p.explosiveness = 0.95; p.emitting = false; p.process_material = pm; p.draw_pass_1 = veil; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6)); add_child(p); _sheets.append(p)
	for i in 18:
		var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.06; pm.particle_flag_align_y = true; pm.gravity = Vector3(0, -9.8, 0); pm.scale_min = 0.45; pm.scale_max = 1.5
		var p := GPUParticles3D.new(); p.amount = 90; p.lifetime = 0.75; p.one_shot = true; p.explosiveness = 0.93; p.emitting = false; p.process_material = pm; p.draw_pass_1 = ball; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6)); add_child(p); _drops.append(p)
## A torn sheet of drops, white on nothing.
func _spatter() -> ImageTexture:
	var im := Image.create(64, 64, true, Image.FORMAT_RGBA8); var n := FastNoiseLite.new(); n.frequency = 0.11; n.seed = 7
	for y in 64:
		for x in 64: var q := Vector2(x - 31.5, y - 31.5) / 32.0; var a := smoothstep(0.02, 0.45, n.get_noise_2d(x * 1.6, y * 0.8)) * smoothstep(1.0, 0.35, q.length()); im.set_pixel(x, y, Color(1, 1, 1, a))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func _exit_tree() -> void: if it == self: it = null
func _takes(n: String, k: int) -> AudioStreamRandomizer:
	var r := AudioStreamRandomizer.new(); r.random_pitch = 1.12; r.random_volume_offset_db = 2.0
	for i in k: r.add_stream(-1, load("res://audio/%s%d.wav" % [n, i + 1]))
	return r
## How deep the water is at this spot, 0 on dry land.
static func depth(p: Vector3) -> float: return maxf(Savanna.surface(Vector2(p.x, p.z)) - p.y, 0.0)
## A foot comes down at p. True if that was in the water, and then it has been seen and heard.
static func step(p: Vector3, hard: float, size: float, going := Vector3.ZERO) -> bool:
	if it == null: return false
	var d := depth(p); if d < 0.03: return false
	it._step(Vector3(p.x, p.y + d, p.z), clampf(hard, 0.0, 1.0), size, going, d); return true
func _step(p: Vector3, hard: float, size: float, going: Vector3, d: float) -> void:
	var far := _away(p); if far > 60.0: return
	var s := lerpf(0.30, 1.15, hard) * clampf(size, 0.35, 1.6); ring(p, s)
	if far < 45.0: drops(p, s, going, 1.0 - 0.4 * smoothstep(0.25, 0.55, d))
	_play(_splash if hard > 0.55 else _wade, p, lerpf(-17.0, -3.0, hard) + lerpf(-7.0, 0.0, clampf((size - 0.3) / 0.6, 0.0, 1.0)), lerpf(1.3, 0.95, clampf((size - 0.3) / 0.7, 0.0, 1.0)))
	count.splashes += 1
func _away(p: Vector3) -> float: var c := get_viewport().get_camera_3d(); return c.global_position.distance_to(p) if c else 0.0
func ring(p: Vector3, s: float) -> void:
	if _rings.size() >= 32: _rings.pop_front()
	_rings.append(Vector4(p.x, p.z, _now, s)); _dirty = true; count.rings += 1
func drops(p: Vector3, s: float, going := Vector3.ZERO, many := 1.0) -> void:
	var d := _drops[_di]; _di = (_di + 1) % _drops.size(); var pm: ParticleProcessMaterial = d.process_material; var k := clampf(s, 0.05, 1.4)
	pm.direction = (Vector3.UP * 1.5 + going * 0.22).normalized(); pm.spread = lerpf(48.0, 38.0, k / 1.4); pm.initial_velocity_min = 0.5 + 0.8 * k; pm.initial_velocity_max = 1.0 + 3.0 * k
	d.amount_ratio = clampf(k * k * 0.9 * many, 0.05, 1.0); d.global_position = p; d.restart()
	if k < 0.55: return
	var t := _sheets[_si]; _si = (_si + 1) % _sheets.size(); pm = t.process_material; pm.direction = (Vector3.UP + going * 0.16).normalized(); pm.spread = 40.0; pm.initial_velocity_min = 1.2 * k; pm.initial_velocity_max = 3.4 * k; t.amount_ratio = clampf(k * many, 0.2, 1.0); t.global_position = p; t.restart()
func _play(what: AudioStream, p: Vector3, db: float, pitch: float) -> void:
	var a := _voices[_vi]; _vi = (_vi + 1) % _voices.size(); a.stream = what; a.global_position = p; a.volume_db = db; a.pitch_scale = pitch; a.play()
func _physics_process(dt: float) -> void:
	_now += dt; while not _rings.is_empty() and _now - _rings[0].z > LIFE: _rings.pop_front(); _dirty = true
	if mat:
		if _dirty: var a := _rings.duplicate(); a.resize(32); mat.set_shader_parameter("rings", PackedVector4Array(a)); mat.set_shader_parameter("ring_n", _rings.size()); _dirty = false
		if not _rings.is_empty(): mat.set_shader_parameter("now", _now)
	for l: Lion in get_tree().get_nodes_in_group("lions"): _lion(l, dt)
## Legs that push through the water leave rings behind; the fur is dark as far up as the water came, drips, and dries again.
func _lion(l: Lion, dt: float) -> void:
	var w: Dictionary = _wet.get(l, {}); var d := minf(depth(l.position), 0.8) if l.visible and _away(l.position) < 55.0 else 0.0
	var pour := Weather.rain if Weather.rain > 0.12 and l.visible and _away(l.position) < 55.0 and not Savanna.in_den(l.position.x, l.position.z) else 0.0      # rain wets all of him, slowly
	if w.is_empty(): if d < 0.02 and l.hunt.state != Hunt.DRINK and pour == 0.0: return
	if w.is_empty(): w = {h = 0.0, a = 0.0, t = 0.0, leg = 0, sent = -1.0, out = 9.0, shook = false, fling = 0.0, part = 0}; _wet[l] = w
	w.t -= dt; var top := l.position.y + d
	if d > 0.02:
		var up := d / l.size + 0.03 + 0.10 * clampf(l.speed / 8.0, 0.0, 1.0); up = minf(up, 0.72); w.h = maxf(up, lerpf(w.h, up, dt * 0.02)); w.a = move_toward(w.a, 1.0, dt * 2.5); w.out = 0.0
		if l.speed > 0.3 and w.t <= 0.0:
			w.leg = (int(w.leg) + 1) % 4; w.t = lerpf(0.30, 0.13, clampf(l.speed / 5.0, 0.0, 1.0)); var f: Vector3 = l.rig.foot(w.leg); ring(Vector3(f.x, top, f.z), (0.16 + 0.05 * minf(l.speed, 7.0)) * l.size)
			if l.speed > 1.9: drops(Vector3(f.x, top, f.z), minf(0.55 + 0.16 * (l.speed - 1.9), 1.35) * l.size, l.velocity * 1.3)
	elif pour > 0.0:
		w.a = move_toward(w.a, 0.92, dt * pour / 14.0); w.h = 1.35 if w.a < 0.3 else move_toward(w.h, 1.35, dt * 0.08); w.out = 0.0; w.shook = false
		if w.t <= 0.0 and w.a > 0.5: w.t = randf_range(0.25, 0.6); var f: Vector3 = l.rig.foot(randi() % 4); _drip(f + Vector3.UP * randf_range(0.25, 0.5) * l.size)
	else:
		w.a = move_toward(w.a, 0.0, dt / 75.0); w.out += dt
		if w.out < 6.0 and w.t <= 0.0 and w.a > 0.2: w.t = 0.12 + w.out * 0.08; var f: Vector3 = l.rig.foot(randi() % 4); _drip(f + Vector3.UP * minf(w.h, 0.6) * l.size * randf_range(0.3, 0.9))
	if d < 0.02 and w.a > 0.55 and w.h > 0.2 and w.out > 0.8 and not w.shook and not l.rig.shaking() and l.speed < 2.4 * l.pace and l.hunt.state == Hunt.NONE and l.is_on_floor() and maxf(l.rig.lie, l.rig.sit) < 0.05 and not l.rig.is_roaring() and l._stagger <= 0.0:
		w.shook = true; l.rig.shake(); _play(_flap, l.position + Vector3.UP * 0.7, lerpf(-15.0, -4.0, clampf((l.size - 0.3) / 0.6, 0.0, 1.0)), lerpf(1.3, 1.0, clampf(l.size, 0.3, 1.0))); count.shakes += 1
	if d > 0.05: w.shook = false
	if l.rig.shaking():
		w.a = move_toward(w.a, 0.30, dt * 0.45); w.fling -= dt
		if w.fling <= 0.0 and l.rig._shake > 0.12 and l.rig._shake < 1.6:
			w.fling = 0.045; w.part = (int(w.part) + 1) % 3; var at: Vector3 = l.rig.point(["head", "chest", "pelvis"][w.part]); var tw: float = l.rig._twist([0.0, 0.10, 0.24][w.part])
			_fling(at + Vector3.UP * 0.10 * l.size, (l.global_basis.x * (1.0 if randf() < 0.5 else -1.0) + Vector3.UP * randf_range(0.1, 1.2)).normalized(), (0.5 + absf(tw)) * l.size)
	if l.hunt.state == Hunt.DRINK and l.hunt._t > 0.9 and w.t <= 0.0:      # the tongue
		w.t = 0.46; var j := l.rig.jaw_position() - l.global_basis.z * 0.06 * l.size; var s := Savanna.surface(Vector2(j.x, j.z)); ring(Vector3(j.x, s, j.z), 0.22 * l.size); count.laps += 1
		if _away(j) < 25.0: _play(_lap, j, -9.0, lerpf(1.35, 1.0, clampf(l.size, 0.3, 1.0)))
	var send := snappedf(w.a, 0.02) + snappedf(w.h, 0.02) * 10.0
	if send != w.sent: w.sent = send; l.rig.soaked(w.h, w.a)
	if w.a <= 0.0 and d <= 0.02 and pour == 0.0 and l.hunt.state != Hunt.DRINK: _wet.erase(l)
func _fling(p: Vector3, way: Vector3, s: float) -> void:
	var d := _drops[_di]; _di = (_di + 1) % _drops.size(); var pm: ParticleProcessMaterial = d.process_material; pm.direction = way; pm.spread = 32.0; pm.initial_velocity_min = 1.2 * s; pm.initial_velocity_max = 4.2 * s; d.amount_ratio = 0.5; d.global_position = p; d.restart()
	if _away(p) < 14.0: var t := _sheets[_si]; _si = (_si + 1) % _sheets.size(); pm = t.process_material; pm.direction = way; pm.spread = 35.0; pm.initial_velocity_min = 0.8 * s; pm.initial_velocity_max = 2.4 * s; t.amount_ratio = 0.14; t.global_position = p; t.restart()
func _drip(p: Vector3) -> void:
	var d := _drops[_di]; _di = (_di + 1) % _drops.size(); var pm: ParticleProcessMaterial = d.process_material; pm.direction = Vector3.DOWN; pm.spread = 25.0; pm.initial_velocity_min = 0.0; pm.initial_velocity_max = 0.3; d.amount_ratio = 0.07; d.global_position = p; d.restart()
