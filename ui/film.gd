class_name Film extends Node
## The opening of a new life, told like a nature film: the land, its animals, and at last the lion who is you.
## Every scene is cut to the narrator's words (audio/story). He never says where in Kenya it is.
const VOICE := "res://audio/story/%s.mp3"
const DIP := 0.35                 # seconds of dark between two scenes
var S: Screens; var M: Node3D; var first: Pride
var scenes: Array = []; var i := -1; var t := 0.0
var _voice := AudioStreamPlayer.new(); var _calls := AudioStreamPlayer.new()
var _text: Label; var _name: Label; var _black: ColorRect
var _cut := -1; var _cam := {}; var _aim := Vector3.ZERO; var _said := false; var _called := false; var _len := 0.0; var _home: Transform3D; var _turned := 0.0; var _others: Array = []; var _cast: Array[Prey] = []; var _star: Prey; var _king: Rival
func start(s: Screens, near: Pride) -> void:
	Herd.eye = s.M.cam; S = s; M = s.M; first = near; _home = M.lion.global_transform; _turned = M.lion.heading
	for q in [M.sister, M.mate]: if q and not q.gone: _others.append([q.me, q.me.global_transform])
	for p in [_voice, _calls]: add_child(p); p.bus = "Sounds"
	_frame(S._root); _write(); _next()
## Black bars, his words, and the dark between two pictures.
func _frame(r: Control) -> void:
	for y in 2: var b := ColorRect.new(); b.color = Color.BLACK; r.add_child(b); b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if y == 0 else Control.PRESET_BOTTOM_WIDE); b.custom_minimum_size.y = 84; b.grow_vertical = Control.GROW_DIRECTION_END if y == 0 else Control.GROW_DIRECTION_BEGIN
	_black = ColorRect.new(); _black.color = Color.BLACK; _black.set_anchors_preset(Control.PRESET_FULL_RECT); r.add_child(_black)
	_text = Look.label("", "ital", 26, Color("f6ecd4")); _name = Look.label("", "head", 64, Color("f6ecd4"), 6)
	for l: Label in [_text, _name]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; r.add_child(l); l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_text.offset_top = -62; _text.offset_bottom = -22; _name.offset_top = -200; _name.offset_bottom = -112; _name.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); _name.add_theme_constant_override("shadow_outline_size", 10)
	var k := Look.label("Space to skip", "ital", 17, Color(1, 1, 1, 0.45)); r.add_child(k); k.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 30)
## voice, what he says and from which second, the hour of the day, and the pictures: [from which second, what the camera does]
func _write() -> void:
	var he: bool = M.life.male
	scenes = [
		{v = "sunrise", hour = 6.42, lead = 1.6, tail = 1.2, say = [[0.0, "Somewhere in Kenya, the sun rises over an ancient land."]], cuts = [[0.0, _dawn]]},
		{v = "plains", hour = 7.6, tail = 1.3, say = [[0.0, "Out here, on the open plains, life still follows the oldest rules of all."]], cuts = [[0.0, _herd.bind("wildebeest", 46.0, 5.0, 26.0, 0.10)]]},
		{v = "water", hour = 9.0, say = [[0.0, "In the dry season, everything depends on water."], [3.68, "And sooner or later, everything must come to it."]], cuts = [[0.0, _pool.bind(false)], [3.5, _pool.bind(true)]]},
		{v = "herds", hour = 10.0, call = ["gnu", 0.0], say = [[0.0, "Wildebeest and zebra follow the grass."], [3.24, "Always walking."], [4.44, "Always watching."]], cuts = [[0.0, _herd.bind("wildebeest", 12.0, 2.3, 32.0, 0.16)], [3.1, _herd.bind("zebra", 8.5, 1.5, 28.0, 0.12)]]},
		{v = "giraffe", hour = 16.2, say = [[0.0, "High above the thorn trees, the giraffe sees danger long before it arrives."]], cuts = [[0.0, _herd.bind("giraffe", 12.5, 1.5, 40.0, 0.14)]]},
		{v = "giants", hour = 16.9, call = ["elephant2", 0.6], say = [[0.0, "The elephant fears almost nothing."], [2.48, "And the black rhino, one of the rarest animals on Earth, still finds a refuge here."]], cuts = [[0.0, _herd.bind("elephant", 13.0, 1.7, 34.0, 0.10)], [2.4, _herd.bind("rhino", 9.5, 1.3, 30.0, 0.16)]]},
		{v = "hunters", hour = 17.2, call = ["whoop", 5.4], say = [[0.0, "There are other hunters."], [1.79, "The cheetah lives by speed."], [3.99, "The hyena, by numbers, and by patience."]], cuts = [[0.0, _herd.bind("cheetah", 6.5, 1.0, 28.0, 0.12)], [3.9, _herd.bind("hyena", 9.0, 1.7, 34.0, 0.12)]]},
		{v = "one", hour = 6.6, lead = 1.0, tail = 1.4, say = [[0.0, "But only one animal has ever ruled this land."]], cuts = [[0.0, _behind]]}]
	if he:
		scenes.append({v = "male", hour = 6.75, say = [[0.0, "A young male."], [1.58, "Three years old, and driven out of his father's pride."], [5.34, "He has no family."], [6.86, "He has no land."], [8.38, "Not yet."]], cuts = [[0.0, _walks], [5.2, _face]]})
		if first: scenes.append({v = "old", hour = 6.75, say = [[0.0, "Not far away, an old male still holds his pride."], [4.29, "But he is tired, and his time is running out."]], cuts = [[0.0, _rival]]})
	else: scenes.append({v = "female", hour = 6.75, say = [[0.0, "A young lioness."], [1.86, "Three years old, and strong enough to hunt for a family of her own."], [5.98, "The kill, the cubs, the future of the pride: all of it will rest on her."]], cuts = [[0.0, _walks], [5.9, _face]]})
	scenes.append({v = "king" if he else "hers", hour = 6.75, tail = 3.6, call = ["roar1", -1.0], you = 4.57 if he else 4.07, say = [[0.0, "This land is waiting for a new king."], [3.05, "And that lion is you."]] if he else [[0.0, "Her story begins this morning."], [2.39, "And that lioness is you."]], cuts = [[0.0, _stands]]})
func _next() -> void:
	i += 1; t = 0.0; _cut = -1; _said = false; _called = false; _voice.stop(); _text.text = ""; _name.text = ""
	if i >= scenes.size(): S._start(); return
	var s: Dictionary = scenes[i]; M.day.hour = s.hour; M.day.apply(); _voice.stream = load(VOICE % s.v); _len = _voice.stream.get_length(); if M.music: M.music.under = 0.42
## Back to where the player begins.
func over() -> void:
	Herd.eye = null; _strike(); for o in _others: _put(o[0], o[1].origin, o[0].heading)
	_voice.stop(); _calls.stop(); M.lion.auto = {}; M.lion.rig.stop_roar(); M.lion.global_transform = _home; M.lion.heading = _turned; M.lion.velocity = Vector3.ZERO; M.lion.speed = 0.0; M.lion.rig.reset_pose(); M.day.hour = 6.75; M.day.apply(); if M.music: M.music.under = 1.0
func roll(dt: float) -> void:
	if i >= scenes.size(): return
	var s: Dictionary = scenes[i]; var lead: float = s.get("lead", 0.6); var tail: float = s.get("tail", 0.8); var long := lead + _len + tail; t += minf(dt, 0.1); var at := t - lead      # at: seconds into his words
	if not _said and at >= 0.0: _said = true; _voice.play()
	var c := 0; for k in s.cuts.size(): if k == 0 or at >= float(s.cuts[k][0]): c = k
	_clear_view(3.2)
	if c != _cut: _cut = c; _strike(); M.lion.auto = {x = 0.0}; _cam = (s.cuts[c][1] as Callable).call(); _cam.t0 = t; _clear_view(0.0); _cam.long = (long if c == s.cuts.size() - 1 else float(s.cuts[c + 1][0]) + lead) - t; _aim = _spot(_cam.look)
	if s.has("call") and not _called and at >= (float(s.call[1]) if float(s.call[1]) >= 0.0 else _len + 0.25):
		_called = true; if s.call[0] == "roar1": M.lion.rig.roar("roar1")
		_calls.stream = load("res://audio/%s.wav" % s.call[0]); _calls.volume_db = -3.0 if s.call[0] == "roar1" else -13.0; _calls.play()
	var line := ""; for q in s.say: if at >= float(q[0]) - 0.1 and at < _len + 0.7: line = q[1]
	_text.text = line; if s.has("you"): _name.text = String(M.life.his_name).to_upper(); _name.modulate.a = smoothstep(float(s.you), float(s.you) + 0.7, at) * smoothstep(long, long - 0.6, t)
	var e := clampf((t - float(_cam.t0)) / maxf(_cam.long, 0.1), 0.0, 1.0); var look := _spot(_cam.look); _aim = _aim.lerp(look, 1.0 - exp(-4.0 * dt)) if not _cam.get("tight", false) else look
	var base: Vector3 = _spot(_cam.by) if _cam.has("by") else Vector3.ZERO; var p: Vector3 = base + (_cam.a as Vector3).lerp(_cam.b, e); p.y = maxf(p.y, M.world.ground(p.x, p.z) + 0.45)
	M.cam.global_position = p; M.cam.look_at(_aim + (_cam.get("off", Vector3.ZERO) as Vector3)); M.cam.fov = lerpf(_cam.fov, float(_cam.fov) * float(_cam.get("zoom", 0.94)), e); if t - float(_cam.t0) < dt * 1.5: M.cam.reset_physics_interpolation()
	var ends := i == 0 or i == scenes.size() - 1; _black.color.a = maxf(smoothstep(1.5 if i == 0 else DIP, 0.0, t), smoothstep(long - (0.9 if i == scenes.size() - 1 else DIP), long, t))
	if ends and i == 0: _black.color.a = maxf(_black.color.a, 0.0)
	if t >= long: _next()
## Nobody of the herd may stand in front of the lens. Those in the way leave the picture at the cut; who walks into it later, too.
func _clear_view(near: float) -> void:
	if _cast.is_empty() or not _cam.has("a") or not is_instance_valid(_star): return
	var a := Vector2(_cam.a.x, _cam.a.z); var b := Vector2(_cam.b.x, _cam.b.z); var now := Vector2(M.cam.global_position.x, M.cam.global_position.z); var c := _star.p2()
	for m in _cast:
		if m == _star or not is_instance_valid(m): continue
		var wide: float = 0.9 + m.rig.back_height * m.scale.x
		if near > 0.0:
			if m.p2().distance_to(now) < wide + 1.2: m.visible = false
		else: for from: Vector2 in [a, b, (a + b) * 0.5]: if m.p2().distance_to(Geometry2D.get_closest_point_to_segment(m.p2(), from, from.lerp(c, 0.72))) < wide: m.visible = false
func _strike() -> void:
	for m in _cast: if is_instance_valid(m) and not m.herd.asleep: m.visible = true
	_cast.clear(); if is_instance_valid(_king): _king.set_physics_process(true); _king.me.pose = 0
	_king = null
func _put(l: Lion, at: Vector3, turn: float) -> void: l.global_position = at; l.heading = turn; l.rotation.y = turn; l.velocity = Vector3.ZERO; l.speed = 0.0; l.rig.reset_pose()
func _spot(x: Variant) -> Vector3: return x.call() if x is Callable else x
func _g(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, M.world.ground(p.x, p.y) + up, p.y)

# ---------------------------------------------------------------- where the camera stands
## The best side to see something from: nothing in between, the light on it, and its face rather than its tail. Gives the angle.
func _side(at: Vector3, out: float, up: float, front: Vector2, tall: float, drift := 0.12) -> float:
	var c := Vector2(at.x, at.z); var sun: Vector3 = M.day.sun.global_basis.z; var s := Vector2(sun.x, sun.z).normalized(); var near: Array = (M.world.obstacles as Array).filter(func(o: Vector3) -> bool: return Vector2(o.x, o.y).distance_to(c) < out + 6.0); var best := 0.0; var most := -INF
	for k in 36:
		var u := Vector2.from_angle(k * TAU / 36.0); var from := c + u * out; var v := -absf(u.dot(s) - 0.6) - 1.2 * absf(u.dot(front) - 0.45)
		for o: Vector3 in near:
			var on := Geometry2D.get_closest_point_to_segment(Vector2(o.x, o.y), c + u * 0.7, from); if on.distance_to(Vector2(o.x, o.y)) < o.z + 0.9: v -= 3.0
			for w: float in [-drift, 0.0, drift]: if (c + Vector2.from_angle(u.angle() + w) * out * (0.95 - 0.4 * w)).distance_to(Vector2(o.x, o.y)) < o.z + 2.4 + out * 0.06: v -= 5.0      # never through a tree
		if Ripples.depth(_g(from)) > 0.0: v -= 2.0
		var eye := M.world.ground(from.x, from.y) + up as float
		for q in 7: var h := c.lerp(from, q / 7.0); if M.world.ground(h.x, h.y) + 0.25 > lerpf(at.y + tall, eye, q / 7.0): v -= 1.5
		if v > most: most = v; best = u.angle()
	return best
func _herd(kind: String, out: float, up: float, fov: float, drift: float) -> Dictionary:
	var from: Vector3 = _home.origin; var h: Herd = null; var d := INF
	for q: Herd in M.herds: if q.kind == kind and not q.members.is_empty(): var w := q.centre.distance_to(Vector2(from.x, from.z)) + (900.0 if q.asleep else 0.0); if w < d: d = w; h = q
	var hero: Prey = null; var b := INF
	for m in h.members:
		if not m.alive() or h.young_at(h.members.find(m)): continue
		var w := m.p2().distance_to(h.centre) + (6.0 if m.rig.graze > 0.5 and kind in ["zebra", "giraffe", "rhino"] else 0.0) + (30.0 if M.world.near(m.p2()).any(func(o: Vector3) -> bool: return Vector2(o.x, o.y).distance_to(m.p2()) < o.z + 2.2) else 0.0)
		if w < b: b = w; hero = m
	h.wake(); _cast = h.members.duplicate(); _star = hero
	var tall: float = hero.rig.back_height * hero.scale.x * (1.45 if kind == "giraffe" else 0.62)
	if kind != "wildebeest" and hero.state == Prey.GRAZE: hero.rig.graze = 0.0; hero._timer = 9.0; hero._goal = hero.p2()      # the one in the picture lifts its head
	var a := _side(hero.position, out, up, hero.fwd(), tall, drift); var c := hero.p2()
	if kind in ["zebra", "giraffe", "rhino"] and hero.state == Prey.GRAZE: var to := Vector2.from_angle(a + (0.95 if c.x > 0.0 else -0.95)); hero.heading = atan2(-to.x, -to.y); hero.rotation.y = hero.heading; hero.speed = 0.0; hero.rig.reset_pose()
	var p1 := c + Vector2.from_angle(a - drift) * out; var p2 := c + Vector2.from_angle(a + drift) * out * 0.90
	return {a = _g(p1, up), b = _g(p2, up), look = func() -> Vector3: return (hero.global_position if is_instance_valid(hero) else Vector3(c.x, 0, c.y)) + Vector3.UP * tall, fov = fov}
## Low over the grass, into the rising sun, with thorn trees standing black against it.
func _dawn() -> Dictionary:
	var sun: Vector3 = M.day.sun.global_basis.z; var s := Vector2(sun.x, sun.z).normalized(); var o := Vector2(_home.origin.x, _home.origin.z); var best := o; var most := -INF
	for k in 60:
		var c := o + Vector2.from_angle(k * 2.4) * (12.0 + 3.0 * k); if Ripples.depth(_g(c)) > 0.0 or not M.world.is_free(c, 5.0): continue
		var v := 0.0; var y: float = M.world.ground(c.x, c.y)
		for q in range(1, 8): v -= maxf(M.world.ground(c.x + s.x * q * 22.0, c.y + s.y * q * 22.0) - y - 1.0, 0.0) * 0.5
		for z: Vector3 in M.world.obstacles:
			var w := Vector2(z.x, z.y) - c; var l := w.length(); if l > 95.0: continue
			var off := absf(s.angle_to(w)); if off < 7.0 / maxf(l, 1.0) and l > 10.0: v -= 1.2
			if off < 0.5 and l < 16.0: v -= 3.0
			elif off < 0.45 and off > 0.06: v += 0.5 if l < 60.0 else 0.25
		v = minf(v, 3.0) - 0.004 * c.distance_to(o); if v > most: most = v; best = c
	var side := Vector2(-s.y, s.x); return {a = _g(best - side * 1.5, 0.9), b = _g(best + side * 2.0 + s * 3.0, 2.6), look = _g(best, 1.0) + Vector3(s.x, 0.13, s.y) * 100.0, fov = 38.0, tight = true}
## Thirsty animals at the edge of the nearest pool: first all of them, then one with its nose at the water.
var _drinker: Prey
func _pool(close: bool) -> Dictionary:
	var o := Savanna.POND; var h: Herd = null; for q: Herd in M.herds: if q.kind == "impala" and (h == null or q.centre.distance_to(o) < h.centre.distance_to(o)): h = q
	_cast.clear(); h.wake()
	if not close:
		var sun: Vector3 = M.day.sun.global_basis.z; var face := Vector2(-sun.x, -sun.z).angle(); var n := h.members.size()
		for k in n:                               # they stand on the far bank, in the light
			var m := h.members[k]; if not m.alive(): continue
			var a := face + (k - n * 0.5) * 1.7 / n + 0.03 * sin(k * 5.0); var r := 2.0; while r < 40.0 and Ripples.depth(_g(o + Vector2.from_angle(a) * r)) > 0.02: r += 0.2
			var at := o + Vector2.from_angle(a) * (r + 0.55 + (0.0 if k % 4 else 2.2)); m.position = _g(at); m.heading = atan2(-(o - at).x, -(o - at).y) + 0.25 * sin(k * 3.0); m.rotation.y = m.heading; m.state = Prey.GRAZE; m.speed = 0.0; m._goal = at; m._timer = 16.0; m.rig.graze = 1.0 if k % 4 else 0.0; m.rig.reset_pose()
			if k == int(n / 2.0) + (1 if int(n / 2.0) % 4 == 0 else 0): _drinker = m
		h.centre = Vector2(_drinker.position.x, _drinker.position.z)
		var u := Vector2.from_angle(face + PI); var side := Vector2(-u.y, u.x); var mid := o - u * 8.0; return {a = _g(o + u * 15.0 - side * 5.0, 2.0), b = _g(o + u * 13.0 - side * 1.5, 1.5), look = _g(mid, 0.8), fov = 40.0}
	_cast = h.members.duplicate(); _star = _drinker; var d := _drinker.p2(); var f := _drinker.fwd(); var sd := Vector2(-f.y, f.x); return {a = _g(d + f * 2.3 + sd * 3.1, 0.75), b = _g(d + f * 2.8 + sd * 2.2, 0.62), look = func() -> Vector3: return _drinker.global_position + Vector3(f.x, 0, f.y) * 0.45 + Vector3.UP * 0.42, fov = 34.0}

# ---------------------------------------------------------------- the lion
func _l(x: float, y: float, z: float) -> Vector3: return M.lion.global_basis.orthonormalized() * Vector3(x, 0, z) + Vector3.UP * y
func _here() -> Vector3: return M.lion.global_position
func _at_head() -> Vector3: return M.lion.rig.head_position()
func _behind() -> Dictionary: return {by = _here, a = _l(1.5, 1.0, 1.9), b = _l(0.8, 1.35, 2.3), look = func() -> Vector3: return _here() + _l(0, 1.0, -3.0), fov = 44.0, zoom = 1.0}
func _walks() -> Dictionary:
	# he sets off the way that is freest and most open, and the camera goes with him
	var c := Vector2(_home.origin.x, _home.origin.z); var best := 0.0; var most := -INF; var s: Vector3 = M.day.sun.global_basis.z
	for k in 24:
		var u := Vector2.from_angle(k * TAU / 24.0); var v := 0.4 * u.dot(Vector2(s.x, s.z).normalized())
		for q in range(1, 9): var p := c + u * q * 2.0; if not M.world.is_free(p, 2.0): v -= 1.0
		for q in range(1, 9): var p := c + u * q * 2.0; v -= maxf(Ripples.depth(_g(p)), 0.0) * 4.0 + absf(M.world.ground(p.x, p.y) - M.world.ground(c.x, c.y)) * 0.1
		if v > most: most = v; best = atan2(-u.x, -u.y)
	M.lion.heading = best; M.lion.rotation.y = best; M.lion.rig.reset_pose(); M.lion.auto = {y = -1.0, yaw = best}; var sg := 1.0 if (_l(1, 0, 0)).dot(s) > 0.0 else -1.0
	for k in _others.size(): var at := _here() + _l((-4.5 - 2.0 * k) * sg, 0, 5.0 + 2.5 * k); _put(_others[k][0], Vector3(at.x, M.world.ground(at.x, at.z) + 0.1, at.z), best)
	return {by = _here, a = _l(3.6 * sg, 1.0, -2.6), b = _l(3.2 * sg, 0.8, -1.4), look = func() -> Vector3: return _here() + _l(0, 0.72, -0.3), fov = 38.0}
func _face() -> Dictionary: M.lion.auto = {y = -1.0, yaw = M.lion.heading}; var s: Vector3 = M.day.sun.global_basis.z; var sg := 1.0 if (_l(1, 0, 0)).dot(s) > 0.0 else -1.0; return {by = _here, a = _l(1.5 * sg, 1.0, -3.4), b = _l(1.1 * sg, 1.0, -2.9), look = _at_head, fov = 27.0}
func _stands() -> Dictionary: var s: Vector3 = M.day.sun.global_basis.z; var sg := 1.0 if (_l(1, 0, 0)).dot(s) > 0.0 else -1.0; return {by = _here, a = _l(1.9 * sg, 0.62, -4.6), b = _l(1.3 * sg, 0.72, -3.0), look = func() -> Vector3: return _here() + _l(0, 0.86, -0.7), fov = 34.0}
func _rival() -> Dictionary:
	var him: Lion = null; var age := -1.0; for r: Rival in first.bodies: if is_instance_valid(r) and r.me.male and float(r.card.age) > age: age = r.card.age; him = r.me; _king = r
	if him == null: var c := _g(first.at, 0.8); return {a = c + Vector3(12, 1.6, 8), b = c + Vector3(9, 1.2, 6), look = c, fov = 34.0}
	# he lies in the morning sun and lets the others do the work
	_king.set_physics_process(false); him.auto = {x = 0.0, y = 0.0}; him.pose = 2; him.rig.sit = 0.0; him.rig.lie = 1.0; var f := Vector2(-sin(him.heading), -cos(him.heading)); var a := _side(him.position, 5.5, 0.9, f, 0.5); var to := Vector2.from_angle(a + 0.7); _put(him, him.global_position, atan2(-to.x, -to.y)); var p := Vector2(him.position.x, him.position.z)
	return {a = _g(p + Vector2.from_angle(a - 0.12) * 6.0, 0.95), b = _g(p + Vector2.from_angle(a + 0.10) * 4.4, 0.8), look = func() -> Vector3: return him.global_position + Vector3.UP * 0.55, fov = 32.0}
