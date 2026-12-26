class_name Weather
extends Node3D
## The year on the plains: short rains in November and December, long rains from March to May, dry between them. Now and then the rains fail,
## the small pools dry out and it is a drought until they come back. Everything follows from the date and one number of the story,
## so months can be skipped and saves need to remember next to nothing.
const SLOT := 0.125                    # three hours of the game: at most one shower in each
const PER_YEAR := 24                   # so many of them make a year
const LASTING := [0, 1, 3, 7]          # the pools that hold water in the worst year
static var rain := 0.0                 # 0 dry .. 1 a downpour, here and now
static var grey := 0.0                 # how much of the sky is covered
static var storm := 0.0                # how dark and wild it is
static var gust := 0.0                 # wind
static var moon := 0.5                 # 0 new .. 1 full
static var lean := 0.0                 # 0 .. 1: how thin the grazers have become
static var parch := 0.0                # 0 .. 1: how dried out the land is
static var damp := 0.0                 # wet ground: comes with the rain, dries within hours
static var green := 0.0
static var hauls := 1.0                # how thirsty a day makes
var M: Node; var day: Daytime
var number := 1                        # which weather this story has
var calm := false                      # titles and films have a fair sky
var force := {}                        # tests: fixed values
var flash := 0.0
signal season(title: String, text: String)
signal note(text: String)

# ---------------------------------------------------------------- the years
func _roll(a: int, b: int) -> RandomNumberGenerator: var r := RandomNumberGenerator.new(); r.seed = hash([number, a, b]); return r
## How good a rainy season is, 0 .. 1. Two to a year: 0 the short rains, 1 the long ones.
## In every four years or so one or two in a row fail, a short echo of Kenya from 2020 to 2022.
func rains(n: int) -> float:
	var r := _roll(n, 7); var good := r.randf_range(0.78, 1.0); if r.randf() < 0.14 and n > 1: good = 0.5
	var b := _roll(n / 8, 3); var from := (n / 8) * 8 + b.randi_range(2, 4); var long := b.randi_range(1, 2)
	return r.randf_range(0.0, 0.12) if n >= from and n < from + long else good
## Which rains belong to this part of the year, or -1 between them. The story opens in October.
static func _rainy(k: int) -> int: var m := posmod(k, PER_YEAR) / 2; return 0 if m == 1 or m == 2 else 1 if m >= 5 and m <= 7 else -1
var _showers := {}
## The shower in one slot: when it begins and ends, how hard it rains, and whether it is only wind and thunder.
func shower(k: int) -> Dictionary:
	if _showers.has(k): return _showers[k]
	var out := {}
	if k > 0:
		var s := _rainy(k); var y := floori(float(k) / PER_YEAR); var r := _roll(k, 11); var q := rains(y * 2 + maxi(s, 0)); var luck := r.randf(); var long := r.randf_range(1.4, 2.6) / 24.0
		var a := k * SLOT + r.randf() * (SLOT - long); var hard := r.randf_range(0.35, 1.0)
		if s >= 0 and luck < 0.92 * q: out = {a = a, b = a + long, hard = hard * lerpf(0.6, 1.0, q) * (1.0 if s == 1 else 0.85), dry = false}
		elif s >= 0 and q < 0.2 and luck > 0.62: out = {a = a, b = a + long, hard = 0.75, dry = true}      # the clouds come, and pass over
		elif s < 0 and luck < 0.07 * q: out = {a = a, b = a + long * 0.7, hard = hard * 0.4, dry = false}
	if _showers.size() > 400: _showers.clear()
	_showers[k] = out; return out
## Grass, water and the condition of the animals, worked out slot by slot from the beginning of the story and remembered.
var _g := PackedFloat32Array(); var _w := PackedFloat32Array(); var _l := PackedFloat32Array(); var _d := PackedByteArray()
func _grow(k: int) -> void:
	if _g.is_empty(): _g.append(0.12); _w.append(0.56); _l.append(0.0); _d.append(0)
	while _g.size() <= k:
		var i := _g.size(); var s := shower(i - 1); var wet: float = 0.0 if s.is_empty() or s.dry else s.hard; var g := clampf(_g[i - 1] * 0.86 + 0.42 * wet, 0.0, 1.0); var w := clampf(_w[i - 1] - 0.014 - 0.026 * _w[i - 1] + 0.24 * wet, 0.0, 1.0)
		_g.append(g); _w.append(w); _l.append(move_toward(_l[i - 1], smoothstep(0.34, 0.08, w) * smoothstep(0.40, 0.15, g), 0.10 if g < 0.4 else 0.22)); _d.append(1 if w < 0.17 and g < 0.35 or _d[i - 1] == 1 and w < 0.33 else 0)      # it takes more than one shower to end a drought
func _at(a: PackedFloat32Array, d: float) -> float: var x := maxf(d, 0.0) / SLOT; var k := int(x); _grow(k + 1); return lerpf(a[k], a[k + 1], x - k)
func grass(d: float) -> float: _grow(int(maxf(d, 0.0) / SLOT) + 1); return smoothstep(0.10, 0.80, _at(_g, d))
func store(d: float) -> float: _grow(int(maxf(d, 0.0) / SLOT) + 1); return _at(_w, d)
func thin(d: float) -> float: _grow(int(maxf(d, 0.0) / SLOT) + 1); return _at(_l, d)
func drought(d: float) -> bool: var k := int(maxf(d, 0.0) / SLOT); _grow(k); return _d[k] == 1
## The time of year in words.
func called(d: float) -> String:
	if drought(d): return "drought"
	return ["the short rains", "the long rains", "dry season"][_rainy(int(maxf(d, 0.0) / SLOT))]
## How many months to let pass so that he wakes in another season: about half a year, a little more or less when that would be the same one again.
func months_on(d: float) -> int:
	var now := called(d); var g := grass(d); var first := 0
	for m: int in [6, 7, 5, 8, 4, 9, 3, 10, 11, 12]:
		var then := d + m * Life.DAYS_PER_YEAR / 12.0; if called(then) == now or drought(then) and grass(then) > 0.28: continue      # not into a drought that is already ending
		if first == 0: first = m
		if absf(grass(then) - g) > 0.30: return m      # and the land looks it
	return first if first else 6
## A new story has weather of its own.
func begin() -> void: number = randi() % 1000000 + 1; forget()
func forget() -> void: _showers.clear(); _g.clear(); _w.clear(); _l.clear(); _d.clear(); _told = ""; _drift = 0.0; damp = 0.0; _sank = INF
func to_dict() -> Dictionary: return {number = number, drift = _drift, damp = damp}
func from_dict(d: Dictionary) -> void: forget(); number = int(d.get("number", 1)); _drift = d.get("drift", 0.0); damp = d.get("damp", 0.0); _told = called(day.days)

# ---------------------------------------------------------------- this hour
var _drift := 0.0                      # while the drone is up the story stands still, but clouds do not
var _told := ""; var _soon := {}; var _sank := INF; var _beat := 0
func look(dt: float) -> void:
	var d := day.days; if day.aloft and not day.frozen: _drift += dt / (Options.day_minutes() * 60.0)
	var t := d + _drift; var k := floori(t / SLOT); var r := 0.0; var g := 0.0; var w := 0.0; var h := 1.0 / 24.0
	for i in range(k - 1, k + 2):
		var s := shower(i); if s.is_empty(): continue
		var hard: float = s.hard; var fall := smoothstep(s.a, s.a + 0.35 * h, t) * (1.0 - smoothstep(s.b - 0.45 * h, s.b, t)); r = maxf(r, fall * hard * (0.0 if s.dry else 1.0))
		g = maxf(g, smoothstep(s.a - 1.5 * h, s.a - 0.1 * h, t) * (1.0 - smoothstep(s.b - 0.2 * h, s.b + 1.0 * h, t)) * lerpf(0.65, 1.0, hard)); w = maxf(w, smoothstep(s.a - 0.6 * h, s.a, t) * (1.0 - smoothstep(s.a + 0.7 * h, s.b, t) * 0.65) * (1.0 - smoothstep(s.b, s.b + 0.5 * h, t)) * hard)
		if t > s.a - 0.7 * h and t < s.a and hard > 0.6 and not calm and not _soon.has(i): _soon = {i: true}; note.emit("The wind turns. A storm is coming" if not s.dry else "Thunder, but the air smells of dust")
	var m := posmod(k, PER_YEAR) / 2; var over := 0.42 * smoothstep(12.0, 6.5, day.hour) if m >= 8 and m <= 10 else 0.0      # from June to August the mornings are cool and grey
	if calm: r = 0.0; g = 0.0; w = 0.0; over = 0.0
	rain = force.get("rain", r); grey = maxf(force.get("grey", g), over); storm = force.get("storm", g * smoothstep(0.45, 0.95, g)); green = force.get("green", grass(d)); lean = force.get("lean", thin(d)); var left: float = force.get("store", store(d))
	parch = smoothstep(0.42, 0.10, left) * (1.0 - green); gust = maxf(force.get("gust", w), 0.22 * parch); moon = force.get("moon", 0.5 - 0.5 * cos(phase() * TAU)); hauls = lerpf(1.0, 1.3, parch) * lerpf(1.0, 0.6, rain)
	var hours := absf(d - _last) * 24.0 if _last >= 0.0 else 0.0; _last = d; if hours > 6.0: damp = rain
	elif rain > 0.05: damp = move_toward(damp, minf(rain * 1.6, 1.0), hours * 3.5 + dt * 0.02)
	else: damp = move_toward(damp, 0.0, hours * lerpf(0.42, 0.22, green))
	if force.has("damp"): damp = force.damp
	for q: Array in [["wet", green], ["rain", rain], ["damp", damp], ["parch", parch], ["gust", gust]]: RenderingServer.global_shader_parameter_set(q[0], q[1])
	_levels(left); _beat += 1; if _beat % 30 == 0 and not calm and not day.frozen: _tell(d)
## A film has already told of the season: only the story remembers it, no banner.
func settle() -> void:
	var c := called(day.days); if c == _told: return
	if M.life and _told != "": if c == "drought": M.life.tell("The rains fail. A drought begins.")
	if M.life and _told == "drought": M.life.tell("Rain at last. The drought is over.")
	_told = c
var _last := -1.0
## From new moon to new moon: a week or so of the game.
func phase() -> float: return fposmod((day.days + _drift) / 7.3 + 0.32, 1.0)
## Pools fill and sink. The small ones dry out altogether; the river and the deep ones only get lower.
func _levels(left: float) -> void:
	if absf(left - _sank) < 0.004: return
	_sank = left; for i in Savanna.pools.size(): Savanna.sunk[i] = lerpf(-0.08, 0.22, smoothstep(0.9, 0.05, left)) if i in LASTING else lerpf(-0.08, 0.66, smoothstep(0.85, 0.14, left))
	Savanna.river_sunk = lerpf(-0.06, 0.16, smoothstep(0.9, 0.05, left)); if M and M.world: M.world.set_water()
func _tell(d: float) -> void:
	var c := called(d); if c == _told: return
	var was := _told; _told = c; if was == "": return
	match c:
		"drought": season.emit("Drought", "The rains have failed. Small pools are dry, and the herds crowd the last water."); if M.life: M.life.tell("The rains fail. A drought begins.")
		"the short rains": season.emit("The short rains", "Clouds build over the plains. Rain hides your steps.")
		"the long rains": season.emit("The long rains", "Grass grows tall, and the herds spread out.")
		_: season.emit("Dry season", "The grass turns gold. The herds move closer to water.")
	if was == "drought" and c != "drought" and M.life: M.life.tell("Rain at last. The drought is over.")

# ---------------------------------------------------------------- what is seen
var _fall: GPUParticles3D; var _splash: GPUParticles3D; var _tone: ShaderMaterial; var _tone2: ShaderMaterial; var _bolt: MeshInstance3D; var _bolt_t := 0.0; var _next := 6.0; var _pulse := -1.0; var _near := 0.0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(11, 2.0, 11); pm.direction = Vector3.DOWN; pm.spread = 1.5; pm.initial_velocity_min = 15.0; pm.initial_velocity_max = 19.0; pm.gravity = Vector3.ZERO; pm.scale_min = 0.7; pm.scale_max = 1.3
	_fall = GPUParticles3D.new(); _fall.amount = 6000; _fall.lifetime = 0.85; _fall.preprocess = 0.8; _fall.process_material = pm; _fall.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY; _fall.visibility_aabb = AABB(Vector3(-24, -20, -24), Vector3(48, 34, 48)); _fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _fall.emitting = false; _fall.visible = false
	var q := QuadMesh.new(); q.size = Vector2(0.009, 0.50); _tone = ShaderMaterial.new(); _tone.shader = load("res://world/drop.gdshader"); q.material = _tone; _fall.draw_pass_1 = q; add_child(_fall)
	var sm := ShaderMaterial.new(); sm.shader = load("res://world/splash.gdshader"); sm.set_shader_parameter("land", M.world.map_height); sm.set_shader_parameter("size", Savanna.SIZE); sm.set_shader_parameter("grid", Savanna.STEP)
	_splash = GPUParticles3D.new(); _splash.amount = 420; _splash.lifetime = 0.30; _splash.process_material = sm; _splash.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD; _splash.visibility_aabb = AABB(Vector3(-14, -30, -14), Vector3(28, 60, 28)); _splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _splash.emitting = false; _splash.visible = false
	var q2 := QuadMesh.new(); q2.size = Vector2(0.10, 0.07); q2.center_offset = Vector3(0, 0.03, 0); _tone2 = ShaderMaterial.new(); _tone2.shader = load("res://world/drop.gdshader"); _tone2.set_shader_parameter("crown", true); q2.material = _tone2; _splash.draw_pass_1 = q2; add_child(_splash)
	_bolt = MeshInstance3D.new(); var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.albedo_color = Color(0.86, 0.90, 1.0); bm.emission_enabled = true; bm.emission = Color(0.7, 0.78, 1.0); bm.emission_energy_multiplier = 3.0; bm.cull_mode = BaseMaterial3D.CULL_DISABLED; bm.disable_fog = true; _bolt.material_override = bm; _bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _bolt.visible = false; add_child(_bolt)
	_hear()
func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var stop := get_tree().paused; var c := cam.global_position; var under := Savanna.in_den(c.x, c.z, 6.0) and c.y < Savanna.DEN_FLOOR + 4.0; var on := rain > 0.02 and not under
	for p: GPUParticles3D in [_fall, _splash]: p.visible = on; p.speed_scale = 0.0 if stop else 1.0; if p.emitting != on: p.emitting = on
	if on:
		var f := -cam.global_basis.z; f.y = 0.0; _fall.global_position = c + f.normalized() * 7.0 + Vector3.UP * 7.0; _fall.amount_ratio = lerpf(0.12, 1.0, rain); var pm: ParticleProcessMaterial = _fall.process_material; pm.direction = Vector3(0.10 + 0.22 * gust, -1.0, 0.05 + 0.10 * gust).normalized()
		_splash.global_position = c; _splash.amount_ratio = lerpf(0.15, 1.0, rain); (_splash.process_material as ShaderMaterial).set_shader_parameter("eye", c)
		var a: Color = day.env.ambient_light_color; var lit := Vector3(a.r, a.g, a.b) * 1.15 + Vector3.ONE * (0.03 + flash * 0.8); _tone.set_shader_parameter("lit", lit); _tone2.set_shader_parameter("lit", lit)
	_sound(dt, under, c)
	if stop: return
	_bolt_t -= dt; _bolt.visible = _bolt_t > 0.0
	if storm > 0.35 and not calm:
		_next -= dt; if _next <= 0.0: _next = randf_range(7.0, 24.0) / storm; strike(randf_range(260.0, 900.0) if randf() < 0.3 * storm else randf_range(900.0, 3200.0))
	if _pulse >= 0.0: _pulse += dt; flash = _near * (exp(-_pulse * 9.0) + 0.65 * exp(-absf(_pulse - 0.22) * 16.0)); if _pulse > 0.8: _pulse = -1.0; flash = 0.0
## Lightning so many metres away. The sound takes its time to arrive.
func strike(far: float) -> void:
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var c := cam.global_position; var f := -cam.global_basis.z; var a := atan2(f.x, f.z) + randf_range(-1.0, 1.0) * (0.5 if randf() < 0.6 else PI); var p := c + Vector3(sin(a), 0, cos(a)) * far; p.y = M.world.ground(clampf(p.x, -1430.0, 1430.0), clampf(p.z, -1430.0, 1430.0))
	_pulse = 0.0; _near = lerpf(0.75, 0.22, smoothstep(300.0, 2600.0, far)); _bolt_t = 0.30; _draw_bolt(p, c, far)
	get_tree().create_timer(minf(far / 343.0, 9.0), false).timeout.connect(_boom.bind(far, a))
	if far < 700.0: for h: Herd in M.herds:                      # close by, the grazers start
		if h.asleep or h is Clan or h is Cats or h is Cattle or h is Giants: continue
		var gap := h.centre.distance_to(Vector2(p.x, p.z)); if gap < 380.0 and randf() < 0.6: for m in h.members: if m.state == Prey.GRAZE: m.aware = maxf(m.aware, 0.5)
func _draw_bolt(p: Vector3, c: Vector3, far: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var side := (p - c).cross(Vector3.UP).normalized(); var top := far * 0.42 + 120.0; var arms := [[Vector2(0, top), 1.0, 22]]
	while not arms.is_empty():
		var arm: Array = arms.pop_back(); var at: Vector2 = arm[0]; var w: float = arm[1] * far * 0.0016; var n: int = arm[2]; var lean_ := randf_range(-0.5, 0.5) if arm[1] < 1.0 else 0.0; var drop := at.y / 22.0 if arm[1] == 1.0 else top / 26.0
		for i in n:
			var to := at + Vector2(randf_range(-1.0, 1.0) * drop * 0.75 + lean_ * drop, -drop); var e := w * lerpf(1.0, 0.35, float(i) / n)
			for v: Vector2 in [at + Vector2(-e, 0), at + Vector2(e, 0), to + Vector2(e, 0), at + Vector2(-e, 0), to + Vector2(e, 0), to + Vector2(-e, 0)]: st.add_vertex(side * v.x + Vector3.UP * v.y)
			at = to; if arm[1] == 1.0 and i > 3 and i < 18 and randf() < 0.22: arms.append([at, 0.45, randi_range(4, 8)])
	_bolt.mesh = st.commit(); _bolt.global_position = p

# ---------------------------------------------------------------- what is heard
var _soft: AudioStreamPlayer; var _hard: AudioStreamPlayer; var _wind: AudioStreamPlayer; var _frogs: AudioStreamPlayer3D; var _claps: Array[AudioStreamPlayer] = []; var _ci := 0
func _loop(f: String) -> AudioStreamWAV: var s: AudioStreamWAV = load("res://audio/%s.wav" % f); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate); return s
func _hear() -> void:
	_soft = AudioStreamPlayer.new(); _soft.stream = _loop("rain_soft"); _hard = AudioStreamPlayer.new(); _hard.stream = _loop("rain_hard"); _wind = AudioStreamPlayer.new(); _wind.stream = _loop("wind")
	for p: AudioStreamPlayer in [_soft, _hard, _wind]: p.volume_db = -80.0; add_child(p); p.bus = "Nature"
	_frogs = AudioStreamPlayer3D.new(); _frogs.stream = _loop("frogs"); _frogs.unit_size = 16.0; _frogs.max_distance = 170.0; _frogs.volume_db = -80.0; add_child(_frogs); _frogs.bus = "Nature"
	for i in 3: var p := AudioStreamPlayer.new(); add_child(p); p.bus = "Nature"; _claps.append(p)
var _loud := [0.0, 0.0, 0.0, 0.0]
func _sound(dt: float, under: bool, c: Vector3) -> void:
	var k := 0.0 if get_tree().paused and M.screens and M.screens.page == "title" else 0.45 if under else 1.0; var near := Savanna.pool_at(Vector2(c.x, c.z)); var night := 1.0 - Savanna.daylight
	var to := [smoothstep(0.0, 0.30, rain) * lerpf(1.0, 0.55, smoothstep(0.35, 0.9, rain)) * 0.85 * k, smoothstep(0.30, 1.0, rain) * k, clampf(gust * 0.9, 0.0, 1.0) * k * 0.8, night * smoothstep(0.30, 0.65, green) * (1.0 - rain)]
	_frogs.global_position = Vector3(near.x, near.z - 1.2, near.y); var all := [_soft, _hard, _wind, _frogs]
	for i in 4:
		_loud[i] = move_toward(_loud[i], to[i], dt * 0.5); var p: Node = all[i]; var v: float = _loud[i]; p.volume_db = linear_to_db(maxf(v, 0.0001)) + [-6.0, -5.0, -9.0, -9.0][i]
		if v > 0.004 and not p.playing: p.play(randf() * 20.0)
		elif v <= 0.004 and p.playing: p.stop()
func _boom(far: float, _way: float) -> void:
	var p := _claps[_ci]; _ci = (_ci + 1) % _claps.size(); p.stream = load("res://audio/thunder_%s.wav" % (("crack%d" % (randi() % 2)) if far < 900.0 else "roll%d" % (randi() % 3))); p.pitch_scale = randf_range(0.88, 1.06); p.volume_db = lerpf(-3.0, -8.0, smoothstep(250.0, 900.0, far)) if far < 900.0 else lerpf(-5.0, -15.0, smoothstep(900.0, 3200.0, far)); p.play()
