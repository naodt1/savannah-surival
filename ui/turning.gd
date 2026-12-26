class_name Turning extends Film
## Months go by in a few seconds: the sun races, the clouds build or clear, and all over the park the land takes on its next season.
## Shown after a skip in time, told by the same voice as the opening. What he says depends on the season that has come.
const MONTHS := ["October", "November", "December", "January", "February", "March", "April", "May", "June", "July", "August", "September"]
const WORDS := {
	short1 = [[0.0, "After months of dust, the clouds return."], [3.75, "The short rains have come, and the whole land breathes again."]],
	short2 = [[0.0, "The first drops fall on dry ground."], [3.05, "Within days, the plains begin to turn green."]],
	long1 = [[0.0, "The long rains arrive."], [2.10, "Rivers rise, the grass grows tall, and the herds scatter across the plains."]],
	long2 = [[0.0, "Day after day, the rain falls."], [2.95, "For the grazers, this is the season of plenty."]],
	back = [[0.0, "At last, after the long drought, the rain returns."], [4.20, "Those who are left have survived the worst."]],
	dry1 = [[0.0, "The rains move on."], [2.05, "The grass turns to gold, and the pools begin to shrink."]],
	dry2 = [[0.0, "Now the land dries, day by day."], [3.35, "The herds draw closer to the water. And the lions know it."]],
	drought1 = [[0.0, "This year, the rains do not come."], [2.80, "The pools turn to dust, and only the strongest will see the next green season."]],
	drought2 = [[0.0, "The sky stays empty."], [2.0, "Drought has taken the land, and every drop of water is worth a fight."]],
	late = [[0.0, "The season of rain has begun."], [2.25, "But the clouds are late, and the land is still waiting."]]}
static var _last := {}                 # which of two takes he said last time
var a := 0.0; var b := 0.0             # from this day to that one
var _long := 11.0; var _key := ""; var _month: Label; var _wet := 0.0; var _dusty := 0.0; var _was_wet := false; var _struck := false; var _plan: Array = []; var _then: Callable
func turn(s: Screens, from: float, to: float, then: Callable) -> void:
	S = s; M = s.M; a = from; b = to; _then = then; Herd.eye = M.cam; _home = M.lion.global_transform; _turned = M.lion.heading
	for p in [_voice, _calls]: add_child(p); p.bus = "Sounds"
	_frame(s._root); _month = Look.label("", "head", 25, Color("f6ecd4")); _month.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; s._root.add_child(_month); _month.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); _month.offset_top = 26; _month.offset_bottom = 62
	var W: Weather = M.weather; _key = pick(W, a, b); _wet = 1.0 if _key in ["short1", "short2", "long1", "long2", "back"] else 0.0; _dusty = 1.0 if _key.begins_with("drought") else 0.55 if _key == "late" else 0.0; _was_wet = W.called(a).ends_with("rains")
	_voice.stream = load(VOICE % _key); _len = _voice.stream.get_length(); _long = maxf(11.0, 1.1 + _len + 1.7); if M.music: M.music.under = 0.42
	# four places, and not the same ones every time
	var far := [Vector2(300, -330), Vector2(820, -160), Vector2(150, 1040), Vector2(-250, -300), Vector2(420, -60), Vector2(-330, 300)]; far.shuffle(); var small := [2, 4, 5, 8]; small.shuffle(); var at := Vector2(_home.origin.x, _home.origin.z)
	_plan = [[0.0, _over.bind(at, 24.0)], [0.31, _water.bind(small[0])], [0.54, _herd.bind(["wildebeest", "zebra"].pick_random(), 13.0, 2.2, 32.0, 0.14)], [0.77, _over.bind(far[0], 34.0)]]
	i = 0; roll(0.0)
static func pick(W: Weather, from: float, to: float) -> String:
	var was := W.called(from); var now := W.called(to); var g := W.grass(to); var k := ""
	if now == "drought": k = "drought"
	elif now.ends_with("rains"):
		if g < 0.30: return "late"
		if was == "drought": return "back"
		k = "short" if now == "the short rains" else "long"
	else: k = "dry"
	_last[k] = 3 - int(_last.get(k, randi_range(1, 2))); return k + str(_last[k])
## The value of a day between the two: straight across when the seasons differ, otherwise as it really went.
func _mix(f: Callable, e: float) -> float: var x: float = f.call(a); var y: float = f.call(b); return lerpf(x, y, e) if absf(x - y) > 0.25 else f.call(lerpf(a, b, e))
func roll(dt: float) -> void:
	if i < 0: return
	t += minf(dt, 0.1); var u := t / _long; var W: Weather = M.weather; var e := smoothstep(0.06, 0.84, u); var at := t - 1.1
	var c := 0; for k in _plan.size(): if u >= float(_plan[k][0]): c = k
	if not _said and at >= 0.0: _said = true; _voice.play()
	# the weather of all these months, pressed together
	var build := smoothstep(0.05, 0.30, u) * (1.0 - smoothstep(0.58, 0.84, u)); var left := (1.0 - smoothstep(0.02, 0.26, u)) * (0.7 if _was_wet else 0.0); var grey := maxf(build * (0.74 * _wet + (0.45 if _key == "late" else 0.0)), left)
	W.force = {green = _mix(W.grass, e), store = _mix(W.store, e), lean = _mix(W.thin, e), grey = grey, storm = 0.55 * _wet * build, rain = 0.50 * _wet * smoothstep(0.24, 0.36, u) * (1.0 - smoothstep(0.55, 0.68, u)), gust = maxf(0.75 * _dusty, 0.5 * _wet) * build, damp = maxf(_wet * smoothstep(0.28, 0.45, u) * (1.0 - 0.7 * smoothstep(0.8, 1.0, u)), 0.0)}
	if _wet > 0.0 and not _struck and u > 0.34: _struck = true; W.strike(1700.0)
	M.day.hour = lerpf(6.9, 17.3, u); W.look(0.0); M.day.apply(); M.day.sky.set_shader_parameter("rush", t * 0.055)
	if c != _cut:
		_cut = c; _strike(); _cam = (_plan[c][1] as Callable).call(); _cam.t0 = t; _clear_view(0.0); _cam.long = (_long if c == _plan.size() - 1 else float(_plan[c + 1][0]) * _long) - t; _aim = _spot(_cam.look)
	_clear_view(3.2)
	var line := ""; for q in WORDS[_key]: if at >= float(q[0]) - 0.1 and at < _len + 0.5: line = q[1]
	_text.text = line; _month.text = MONTHS[posmod(int(floorf(lerpf(a, b, smoothstep(0.0, 0.92, u)) * 12.0 / Life.DAYS_PER_YEAR + 0.001)), 12)]
	var k := clampf((t - float(_cam.t0)) / maxf(_cam.long, 0.1), 0.0, 1.0); var look := _spot(_cam.look); _aim = look if _cam.get("tight", false) else _aim.lerp(look, 1.0 - exp(-4.0 * dt)); var p: Vector3 = (_cam.a as Vector3).lerp(_cam.b, k); p.y = maxf(p.y, M.world.ground(p.x, p.z) + 0.6)
	M.cam.global_position = p; M.cam.look_at(_aim); M.cam.fov = _cam.fov; if t - float(_cam.t0) < dt * 1.5: M.cam.reset_physics_interpolation()
	if p.y - M.world.ground(p.x, p.z) > 12.0: M.day.env.fog_density *= 0.55      # from up here one sees far
	var since := t - float(_cam.t0); var to_go := float(_cam.long) - since; _black.color.a = maxf(smoothstep(0.7 if c == 0 else 0.22, 0.0, since), smoothstep(0.7 if c == _plan.size() - 1 else 0.18, 0.0, to_go))
	if t >= _long: i = -1; _then.call()
## Everything back to the day he wakes in.
func over() -> void:
	Herd.eye = null; _strike(); _voice.stop(); _calls.stop(); M.weather.force = {}; M.weather.damp = 0.0; M.weather.settle(); M.day.sky.set_shader_parameter("rush", 0.0); M.day.hour = 7.2; M.weather.look(0.0); M.day.apply(); if M.music: M.music.under = 1.0
## Gliding over the land, along the way that is most open.
func _over(c: Vector2, up: float) -> Dictionary:
	var sun: Vector3 = M.day.sun.global_basis.z; var s := Vector2(sun.x, sun.z).normalized(); var best := Vector2.RIGHT; var most := -INF; var y: float = M.world.ground(c.x, c.y)
	for k in 24:
		var u := Vector2.from_angle(k * TAU / 24.0); var v := -1.6 * absf(u.dot(s) + 0.35)
		for q in range(1, 9): var p := c + u * q * 45.0; v -= 0.06 * maxf(M.world.ground(p.x, p.y) - y - 4.0, 0.0); v -= 0.0 if M.world.inside(p, 0.0) else 1.5
		for q in M.world.pools: var w := Vector2(q.x, q.y) - c; if w.length() < 420.0 and absf(u.angle_to(w)) < 0.4: v += 0.7      # water in the picture is welcome
		if v > most: most = v; best = u
	var from := c - best * 46.0; var to := c + best * 6.0; var side := Vector2(-best.y, best.x) * 7.0; var h := maxf(M.world.ground(from.x, from.y), M.world.ground(to.x, to.y))
	var p1 := Vector3(from.x - side.x, h + up, from.y - side.y); var p2 := Vector3(to.x + side.x, h + up * 0.80, to.y + side.y); var goal := c + best * 150.0; return {a = p1, b = p2, look = Vector3(goal.x, y + up * 0.12, goal.y), fov = 50.0, tight = true}
## One of the small pools: it fills, or it sinks away.
func _water(n: int) -> Dictionary:
	var q: Vector4 = M.world.pools[n]; var c := Vector2(q.x, q.y); var at := Vector3(q.x, q.z, q.y); var out := 9.0 + 8.5 * q.w; var g := _side(at, out, 4.6, Vector2.ZERO, 0.4, 0.16)
	return {a = _g(c + Vector2.from_angle(g - 0.16) * out, 5.4), b = _g(c + Vector2.from_angle(g + 0.16) * out * 0.92, 4.2), look = at, fov = 46.0, tight = true}
