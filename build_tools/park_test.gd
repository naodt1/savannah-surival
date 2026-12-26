extends Node
## Looks at the park: run with  -- --hunt park <places...>. Silent. Pictures go to build_tools/out/park_*.png
var M; var C: Camera3D
## name: [from x, z, metres above ground, to x, z, metres above ground, field of view]
const VIEWS := {fig = [-318, 300, 2.4, -340, 330, 4.0, 60.0], fig2 = [-20, 40, 1.7, -34, 30, 3.4, 62.0], fence = [-30, -1106, 1.6, 60, -1140, 1.4, 60.0], gate = [-1218, 330, 3.0, -1262, 260, 1.0, 60.0], east = [8, 14, 1.4, 300, 14, 8.0, 60.0], n400 = [-40, -760, 3.0, 100, -2300, 80.0, 58.0], n300 = [-40, -840, 3.0, 100, -2300, 80.0, 58.0], n200 = [-40, -930, 3.0, 100, -2300, 80.0, 58.0], home = [8, 14, 3.0, -200, -1500, 30.0, 58.0], south = [60, 560, 5.0, -100, 1300, 0.0, 60.0], river = [-150, 610, 4.0, -40, 655, 0.0, 60.0], river2 = [420, 760, 7.0, 330, 690, 0.0, 60.0], forest = [-840, -520, 3.0, -900, -760, 2.0, 60.0], plain = [780, -160, 3.0, 1100, -300, 2.0, 60.0], city = [-40, -960, 3.0, 100, -2300, 80.0, 58.0],
	road = [-548, -646, 2.4, -430, -590, 0.0, 60.0], bridge = [-60, -640, 3.0, -190, -719, 10.0, 60.0], dam = [235, 110, 10.0, 330, 60, 0.0, 60.0], village = [-430, 1060, 6.0, -560, 1120, 1.0, 55.0], village2 = [-520, 1100, 1.8, -560, 1120, 1.0, 60.0], village3 = [-500, 1050, 26.0, -560, 1120, 0.0, 55.0], kopje = [900, 1080, 4.0, 960, 1130, 3.0, 55.0], air = [300, 1300, 320.0, 0, 0, 0.0, 62.0], air2 = [-300, -200, 420.0, 0, -900, 0.0, 62.0], west = [-300, 40, 6.0, -1400, 100, 30.0, 58.0], graze = [-300, 940, 4.0, -370, 985, 0.0, 55.0], den = [-30, 8, 4.0, -50, 28, 3.0, 60.0], croc = [330, 740, 4.0, 330, 700, 0.0, 60.0]}
func _ready() -> void:
	M = get_parent(); C = Camera3D.new(); C.far = 3400.0; add_child(C); C.make_current(); var a := OS.get_cmdline_user_args(); var hour := 9.0
	for q in a: if q.begins_with("h="): hour = float(q.substr(2))
	if a.has("spears"): await spears(); get_tree().quit(); return
	if a.has("pair"): await pair(); get_tree().quit(); return
	if a.has("land"): await land(a[a.find("land") + 1]); get_tree().quit(); return
	if a.has("front_page"): await front(); get_tree().quit(); return
	if a.has("film"): await film(a.has("she")); get_tree().quit(); return
	if a.has("manes"): await manes(); get_tree().quit(); return
	if a.has("mane"): await mane(a); get_tree().quit(); return
	if a.has("shakes"): await shakes(a); get_tree().quit(); return
	if a.has("furs"): await furs(); get_tree().quit(); return
	if a.has("water"): await water(a); get_tree().quit(); return
	if a.has("scarepics"): await scarepics(); get_tree().quit(); return
	if a.has("scare"): await scare(a); get_tree().quit(); return
	if a.has("guests"): await guests(); get_tree().quit(); return
	if a.has("pages"): await pages(); get_tree().quit(); return
	if a.has("drone"): await drone(a); get_tree().quit(); return
	if a.has("chatter"): await chatter(a); get_tree().quit(); return
	if a.has("voices"): await voices(); get_tree().quit(); return
	if a.has("people_there"): await people_there(); get_tree().quit(); return
	if a.has("borders"): await borders(); get_tree().quit(); return
	M.day.hour = hour; M.day.apply(); M.lion.auto = {x = 0.0}; M.hud.visible = false
	for nm in a:
		if not VIEWS.has(nm): continue
		var v: Array = VIEWS[nm]; var g := func(x: float, z: float, up: float) -> Vector3: return Vector3(x, M.world.ground(x, z) + up, z)
		var from: Vector3 = g.call(v[0], v[1], v[2]); M.lion.global_position = Vector3(from.x + 3.0, M.world.ground(from.x + 3.0, from.z + 3.0) + 0.1, from.z + 3.0); C.global_position = from; C.look_at(g.call(v[3], v[4], v[5])); C.fov = v[6]
		if nm.begins_with("village") or nm.begins_with("graze"): M.village.forget(); M.herds[-1].forget()
		for i in 190: await get_tree().process_frame
		var t := Time.get_ticks_usec(); for i in 10: RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build_tools/out/park_%s%s.png" % [nm, "" if hour == 9.0 else "_%d" % int(hour)]))
		print("PARK %s: %.1f ms a frame, %d draws, %dk triangles" % [nm, (Time.get_ticks_usec() - t) / 10000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().quit()

## He runs at the end of the land from all sides, and across the river: he must never get out, and must get across.
func borders() -> void:
	var L: Lion = M.lion
	var part := -1; for q in OS.get_cmdline_user_args(): part = int(q.trim_prefix("part=")) if q.begins_with("part=") else part
	for i in 12:
		if part >= 0 and i / 3 != part: continue
		var v := Vector2.from_angle(TAU * i / 12.0); var p := Vector2(0, 100); while Savanna.inside(p + v * 10.0, 20.0): p += v * 10.0
		while not M.world.is_free(p, 1.0) or Savanna.pool_dist(p) < 14.0: p -= v * 3.0
		L.global_position = Vector3(p.x, M.world.ground(p.x, p.y) + 0.1, p.y); L._safe = L.global_position; L.speed = 0.0; L.auto = {x = 0.0, y = -1.0, yaw = atan2(-v.x, -v.y), sprint = true}; var worst := INF
		for k in 60 * 12: await get_tree().physics_frame; worst = minf(worst, Savanna.reach(Vector2(L.position.x, L.position.z).normalized()) - Vector2(L.position.x, L.position.z).length())
		print("BORDER %d degrees: started %s, now %s, still inside %s, %.1f m to spare, on the ground %s" % [i * 30, p.round(), Vector2(L.position.x, L.position.z).round(), Savanna.inside(Vector2(L.position.x, L.position.z), 0.0), worst, absf(L.position.y - M.world.ground(L.position.x, L.position.z)) < 0.6])
	for x in [-900.0, -120.0, 640.0]:
		if part >= 0 and part != 4 + int(x > -500.0) + int(x > 0.0): continue
		var z := Savanna.mbagathi_z(x); L.global_position = Vector3(x, M.world.ground(x, z - 40.0) + 0.1, z - 40.0); L._safe = L.global_position; L.speed = 0.0; L.stamina = 1.0; L.auto = {x = 0.0, y = -1.0, yaw = PI, jog = true}; var t := 0
		while L.position.z < z + 35.0 and t < 60 * 40: await get_tree().physics_frame; t += 1
		print("RIVER at x %d: across %s after %.0f s" % [x, L.position.z >= z + 35.0, t / 60.0])

## Stands near the village at different hours, then walks up to it, and writes down what was heard.
func voices() -> void:
	var L: Lion = M.lion; var V: Village = M.village; var Q: Voices = M.voices
	for h in [8.0, 17.2]:
		M.day.hour = h; M.day.apply(); var p: Vector2 = V.graze if h < 9.0 else V.home.dance; p += (p - V.centre).normalized() * (45.0 if h < 9.0 else 60.0); L.auto = {x = 0.0}; L.global_position = Vector3(p.x, M.world.ground(p.x, p.y) + 0.1, p.y); L._safe = L.global_position; L.pose = 2; C.global_position = L.position + Vector3.UP * 3.0; V.forget(); M.herds[-1].forget(); V.state = 0; Q.spoken = {}; Q._rest = 1.0; Q._whistle = 4.0
		for i in 60 * 30: await get_tree().physics_frame
		print("VOICES %s h: yard %d dB, hum %d dB, state %d, said %s, dancing %d" % [h, Q._yard.volume_db, Q._hum.volume_db, V.state, Q.spoken, V.folk.filter(func(d: Dictionary) -> bool: return d.act_now in ["jump", "sway"]).size()])
	Q.spoken = {}; L.pose = 0; L.auto = {x = 0.0, y = -1.0, yaw = atan2(L.position.x - V.centre.x, L.position.z - V.centre.y), sprint = false}
	for i in 60 * 25: await get_tree().physics_frame
	print("VOICES walking up: state %d, said %s, yard %d dB" % [V.state, Q.spoken, Q._yard.volume_db])

## Pictures among the people: the dance, the morning, the pasture, the fire.
func people_there() -> void:
	var L: Lion = M.lion; var V: Village = M.village; M.hud.visible = false; L.auto = {x = 0.0}; L.visible = false; var out := ProjectSettings.globalize_path("res://build_tools/out/there_")
	var only := OS.get_cmdline_user_args()
	for q in [["dance", 17.4], ["morning", 9.8], ["herder", 10.5], ["fire", 19.6], ["guard", 12.0]]:
		if only.has("one") and not only.has(q[0]): continue
		M.day.hour = q[1]; M.day.apply(); var at: Vector2 = {dance = V.home.dance, morning = V.home.houses[2].at, herder = V.graze, fire = V.home.fire, guard = V.home.gates[0].inner}[q[0]]; var way := (at - V.centre).normalized(); var from := at + way.rotated(2.0 if q[0] != "herder" else 0.0) * (9.0 if q[0] != "herder" else 16.0)
		L.global_position = Vector3(from.x, M.world.ground(from.x, from.y) + 0.1, from.y) + Vector3(way.x, 0, way.y) * 130.0; L._safe = L.global_position; C.global_position = Vector3(from.x, M.world.ground(from.x, from.y) + 1.6, from.y); C.look_at(Vector3(at.x, M.world.ground(at.x, at.y) + 1.1, at.y)); C.fov = 50.0; V.forget(); M.herds[-1].forget()
		for i in 60 * 5: await get_tree().physics_frame
		if q[0] == "herder": for d in V.folk: if d.herds and d.n.visible: at = d.at; from = at + Vector2(3.0, 3.5); C.global_position = Vector3(from.x, M.world.ground(from.x, from.y) + 1.4, from.y); C.look_at(Vector3(at.x, M.world.ground(at.x, at.y) + 1.0, at.y)); break
		for i in 20: await get_tree().physics_frame
		C.force_update_transform(); await get_tree().process_frame; await get_tree().process_frame; RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_png(out + q[0] + ".png"); print("THERE ", q[0], " visible ", V.folk.filter(func(d: Dictionary) -> bool: return d.n.visible).size(), " state ", V.state)

## He walks up to the village and stays: do they throw, does it hurt, do they stop when he leaves?
func spears() -> void:
	var L: Lion = M.lion; var V: Village = M.village; M.day.hour = 12.0; M.day.apply(); var g: Vector2 = V.home.gates[0].outer; var way := (g - V.centre).normalized(); var p := V.centre + way * (Homestead.R + 2.5); var most := 0
	V.note.connect(func(t: String) -> void: print("   note: ", t)); L.auto = {x = 0.0}; L.global_position = Vector3(p.x, M.world.ground(p.x, p.y) + 0.1, p.y); L._safe = L.global_position; C.global_position = L.position + Vector3.UP * 3.0; V.forget(); var hp: float = M.life.health
	for i in 60 * 50: await get_tree().physics_frame; most = maxi(most, V.spears._fly.size())
	print("SPEARS after 50 s near the gate: state %d, thrown %d, health %.2f -> %.2f" % [V.state, most, hp, M.life.health]); way = way.rotated(1.2); L.auto = {x = 0.0, y = -1.0, yaw = atan2(-way.x, -way.y), sprint = true}; var had: float = M.life.health
	for i in 60 * 25: await get_tree().physics_frame; C.global_position = L.position + Vector3.UP * 3.0
	print("   foe ", V.foe, " me ", L, " at ", V.foe.position if V.foe else Vector3.ZERO); print("SPEARS after leaving: state %d, health %.2f -> %.2f, %d m away" % [V.state, had, M.life.health, int(Vector2(L.position.x, L.position.z).distance_to(V.centre))])

## He lies near a viewpoint and beside a car on its way: who speaks, and when is it quiet?
func guests() -> void:
	var L: Lion = M.lion; var Q: Voices = M.voices; var V: Visitors = M.visitors; M.day.hour = 10.0; M.day.apply(); L.auto = {x = 0.0}
	for k in 3:
		var v := V.points[k]; var m := v.car.middle(); var f := Vector2(-sin(v.heading), -cos(v.heading)); var out := []
		for far: float in [110.0, 75.0, 40.0]:
			var p: Vector2 = m + f * far; L.global_position = Vector3(p.x, M.world.ground(p.x, p.y) + 0.1, p.y); L._safe = L.global_position; L.pose = 2; C.global_position = L.position + Vector3.UP * 3.0; C.look_at(v.car.position + Vector3.UP); Q.spoken = {}; Q._told = 0.0; Q._seen = null
			for i in 60 * 9: await get_tree().physics_frame
			out.append("%d m: state %d, people %d, murmur %d dB, said %s" % [far, v.state, v.folk.size(), Q._murmur.volume_db, Q.spoken])
		print("GUESTS at viewpoint %d: %s" % [k, " | ".join(out)])

## Chases. scare back|front|roar k=<ring>, scare point k=<viewpoint>, scare village [out]
func _run_at(p: Vector2, on := true) -> void:
	var L: Lion = M.lion; var v := p - Vector2(L.position.x, L.position.z); L.auto = {x = 0.0, y = -1.0, yaw = atan2(-v.x, -v.y), sprint = true, flat = true} if on else {x = 0.0}; C.global_position = L.position + Vector3(0, 4, 0) - Vector3(v.x, 0, v.y).normalized() * 6.0; C.look_at(Vector3(p.x, L.position.y + 1.0, p.y))
func _at(p: Vector2) -> void: var L: Lion = M.lion; L.global_position = Vector3(p.x, M.world.ground(p.x, p.y) + 0.1, p.y); L._safe = L.global_position; L.speed = 0.0; L.velocity = Vector3.ZERO; L.pose = 0; L.stamina = 1.0
func _hits(c: SafariCar) -> int:
	var n := 0; for o: Vector3 in M.world.near(c.middle()): if not c._marks.has(o) and Vector2(o.x, o.y).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(o.x, o.y), c.rear - c.fwd() * 0.7, c.rear + c.fwd() * 3.8)) < o.z + 0.95: n += 1
	return n
func scare(a: PackedStringArray) -> void:
	var L: Lion = M.lion; var V: Visitors = M.visitors; var Q: Voices = M.voices; var k := 0; for q in a: if q.begins_with("k="): k = int(q.substr(2))
	M.day.hour = 10.0; M.day.apply(); M.day.frozen = true; L.auto = {x = 0.0}; Q.spoken = {}
	if a.has("village"):
		var W: Village = M.village; if a.has("out"): M.day.hour = 11.5; M.day.apply(); W.forget()
		var g: Vector2 = W.graze if a.has("out") else W.home.gates[0].outer; var way := (g - W.centre).normalized(); if a.has("out"): g = W.folk[1].at; way = (g - W.centre).normalized()
		_at(W.home.gates[0].inner if a.has("inside") else g + way * 75.0); _run_at(g, false); await wait(40)
		var most := 0; var top := 0.0; var near := INF; var said := 0.0; W.note.connect(func(t: String) -> void: print("   note: ", t))
		for i in 60 * 22:
			var up := W.folk.filter(func(d: Dictionary) -> bool: return d.scared > 0.0 and d.n.visible); most = maxi(most, up.size()); for d in up: top = maxf(top, d.v)
			var seen := W.folk.filter(func(d: Dictionary) -> bool: return d.n.visible); for d in seen: near = minf(near, (d.at as Vector2).distance_to(Vector2(L.position.x, L.position.z)))
			_run_at(up[0].at if not up.is_empty() and i < 60 * 9 else (g if a.has("out") else W.home.shade) if i < 60 * 9 else g + way * 400.0); await get_tree().physics_frame
			if i % 180 == 0: print("  %4.1f s: state %d, out in the open %d, running scared %d, lion %.0f m from the fence, health %.2f" % [i / 60.0, W.state, seen.size(), up.size(), W._off(Vector2(L.position.x, L.position.z)), M.life.health])
		print("SCARE village: %d ran, fastest %.1f m/s, nearest %.1f m, cries %s, health %.2f" % [most, top, near, Q.spoken, M.life.health]); return
	var c: SafariCar; var v: Viewpoint = null
	if a.has("point"):
		v = V.points[k]; c = v.car; var f := Vector2(-sin(v.heading), -cos(v.heading)); _at(c.middle() + f * 95.0); _run_at(c.middle(), false); await wait(150); print("  before: state %d, people %d" % [v.state, v.folk.size()])
	else:
		c = V.cars[0]; var r: Dictionary = V.rings[k]; var i := 0; for q in 400: i = randi() % r.p.size(); if V.world.is_free(r.p[i], 3.0) and r.v[i] > 6.0: break
		for o in V.cars: if o != c: o.go_home(); o.pause = 1e9
		c.start(r, i); c._tired = 1e9; var side := 46.0 if a.has("front") else -46.0; _at(c.middle() + c.fwd() * side); _run_at(c.middle(), false); await wait(60 if a.has("front") else 20)
	var fast := 0.0; var slow := 0.0; var near := INF; var hits := 0; var far := 0.0; var t0 := -1.0; var line := []; var off := 0.0; var secs := 40
	for i in 60 * secs:
		var p := Vector2(L.position.x, L.position.z); var d := p.distance_to(c.middle()); near = minf(near, d); fast = maxf(fast, c.speed); slow = minf(slow, c.speed); far = maxf(far, d)
		if c.real and c.state == SafariCar.FLEE: hits += _hits(c); off = maxf(off, (c.rear - c._point(c.at)).length() if i > 60 * 8 else 0.0); if t0 < 0.0: t0 = i / 60.0
		if a.has("roar"): L.auto = {x = 0.0, roar = i == 5}
		else: _run_at(c.middle(), L.stamina > 0.05 and i < 60 * 24)
		if a.has("roar"): C.global_position = L.position + Vector3.UP * 4.0; C.look_at(c.position)
		await get_tree().physics_frame
		if i % 240 == 0: line.append("%ds car %.1f lion %.1f gap %.0f st%d%s" % [i / 60, c.speed, L.speed, d, c.state, " v%d" % v.state if v else ""])
	print("SCARE %s: fled after %.1f s, fastest %.1f, backwards %.1f, nearest %.1f m, furthest %.0f m, off the line %.1f m, touched %d, cries %s\n     %s" % [" ".join(a), t0, fast, slow, near, far, off, hits, Q.spoken, ", ".join(line)])
	if v: _at(c.middle() * 0.0 + v.at + Vector2(600, 0)); C.global_position = L.position + Vector3.UP * 4.0; await wait(30); print("SCARE when he has gone: state %d, car %.1f m from its place" % [v.state, c.middle().distance_to(v._spot[0])])
func wait(n: int) -> void: for i in n: await get_tree().physics_frame

## Pictures of the chases, from behind the lion as the player sees them, and one from the side.
func _photo(nm: String, from: Vector3, to: Vector3, fov := 55.0) -> void:
	C.fov = fov; C.global_position = Vector3(from.x, maxf(from.y, M.world.ground(from.x, from.z) + 0.6), from.z); C.look_at(to); await wait(2); RenderingServer.force_draw(false); RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_png("res://build_tools/out/scare_%s.png" % nm)
func scarepics() -> void:
	var L: Lion = M.lion; var V: Visitors = M.visitors; M.day.hour = 9.0; M.day.apply(); M.day.frozen = true; if M.hud: M.hud.visible = false
	var v := V.points[0]; var f := Vector2(-sin(v.heading), -cos(v.heading)); _at(v.car.middle() + f * 62.0 + f.orthogonal() * 14.0); L.auto = {x = 0.0}; C.global_position = v.car.position + Vector3(8, 3, 8); C.look_at(v.car.position); await wait(200); L.pose = 0
	for i in 60 * 12:
		_run_at(v.car.middle()); await get_tree().physics_frame; var r := v.car.fwd().orthogonal()
		if v.state == Viewpoint.GOING_IN and not v.has_meta("a") and v.folk.any(func(p: Dictionary) -> bool: return p.get("doing", "") == "walk" and not p.in_): v.set_meta("a", i)
		if v.has_meta("a") and i == int(v.get_meta("a")) + 9: var m := v.car.middle(); var e := m + f * 8.5 + f.orthogonal() * 5.0; await _photo("point", Vector3(e.x, v.car.position.y + 1.7, e.y), v.car.position + Vector3.UP * 1.0)
		if v.car.state == SafariCar.FLEE and not v.has_meta("b"): v.set_meta("b", i)
		if v.has_meta("b") and i == int(v.get_meta("b")) + 200: var w := L.position - v.car.position; w.y = 0.0; var b := L.position + w.normalized() * 4.6; await _photo("drive", b + Vector3.UP * 1.9 + w.normalized().cross(Vector3.UP) * 1.5, v.car.position + Vector3.UP * 0.8, 60.0); break
	var c: SafariCar = V.cars[0]; c.start(V.rings[1], 300); C.global_position = c.position + Vector3.UP * 4.0; await wait(5); c._tired = 1e9; _at(c.middle() - c.fwd() * 24.0); await wait(30)
	for i in 60 * 7: _run_at(c.middle()); await get_tree().physics_frame
	var g := c.fwd(); var s := Vector3(g.x, 0, g.y); await _photo("chase_front", c.position + s * 9.0 + s.cross(Vector3.UP) * 3.0 + Vector3.UP * 1.5, c.position - s * 4.0 + Vector3.UP * 0.8, 58.0)
	var w := c.position - L.position; w.y = 0.0; w = w.normalized(); await _photo("chase_back", L.position - w * 4.2 + Vector3.UP * 1.8 + w.cross(Vector3.UP) * 1.4, c.position + Vector3.UP * 0.6, 60.0)
	var W: Village = M.village; M.day.hour = 10.0; M.day.apply(); _at(W.home.gates[0].inner); C.global_position = L.position + Vector3.UP * 5.0; await wait(30); W.forget()
	for i in 60 * 3:
		_run_at(W.home.shade); await get_tree().physics_frame
		if i != 95: continue
		var up := W.folk.filter(func(d: Dictionary) -> bool: return d.scared > 0.0 and d.n.visible); if up.is_empty(): return
		var p: Vector3 = up[0].n.position; var q := p - L.position; q.y = 0.0; q = q.normalized(); await _photo("village", L.position - q * 4.5 + Vector3.UP * 2.0 + q.cross(Vector3.UP) * 1.6, p + Vector3.UP * 0.9, 60.0)

## The water: standing by it, wading, running through it, drinking, coming out wet; at the first pool or in the river.
func _snap(nm: String) -> void: RenderingServer.force_draw(false); RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_png("res://build_tools/out/water_%s.png" % nm)
func _beside(back: Vector3, fov := 55.0) -> void: var L: Lion = M.lion; C.fov = fov; var p := L.position + L.global_basis * back; C.global_position = Vector3(p.x, maxf(p.y, maxf(M.world.ground(p.x, p.z), Savanna.surface(Vector2(p.x, p.z))) + 0.5), p.z); C.look_at(L.position + Vector3.UP * 0.35)
func water(a: PackedStringArray) -> void:
	var L: Lion = M.lion; M.day.hour = 17.0 if a.has("late") else 9.5; M.day.apply(); M.day.frozen = true; if M.hud: M.hud.visible = false
	for c in M.crocs: c.set_physics_process(false); c.visible = false
	var q := Savanna.river_at(Vector2(40, 640)) if a.has("river") else Savanna.pools[0]; var m := Vector2(q.x, q.y); var way := Vector2(1, 0) if a.has("river") else Vector2(1, 0.25).normalized(); var tag := "river_" if a.has("river") else ""
	var edge := 0.0
	for r in range(0, 200): edge = r * 0.1; if M.world.ground(m.x + way.x * edge, m.y + way.y * edge) > q.z - 1.38 and not a.has("river"): break
	_at(m + way * (edge + 1.0 if not a.has("river") else 8.0)); L.auto = {x = 0.0}; await wait(150); print("WATER edge at %.1f m, ground in the middle %.2f under the surface" % [edge, q.z - 1.38 - M.world.ground(m.x, m.y)])
	var h := L.position + Vector3(way.x, 0, way.y) * 5.0 + Vector3.UP * 2.2; C.fov = 65.0; C.global_position = h; C.look_at(Vector3(m.x, q.z - 1.4, m.y)); await wait(20); _snap(tag + "look")
	var n := 0; var top := 0.0
	for i in 150: L.auto = {x = -way.x, z = -way.y}; await get_tree().physics_frame; top = maxf(top, L.speed); if i == 149: _beside(Vector3(2.2, 0.9, -1.8)); await wait(2); _snap(tag + "wade")
	print("WATER walking speed %.2f" % L.speed); _beside(Vector3(-0.6, 1.7, 3.4), 60.0); await wait(2); _snap(tag + "wade_back")
	_at(m + way * (edge + 9.0)); await wait(30)
	for i in 130: L.auto = {x = -way.x, z = -way.y, sprint = true}; await get_tree().physics_frame; n += 1 if L.position.y < q.z - 1.5 else 0; if n in [8, 13, 18, 23, 28, 33] and L.position.y < q.z - 1.5: _beside(Vector3(2.4, 0.7, -1.6), 60.0); await wait(1); _snap(tag + "run%d" % n)
	print("WATER running speed %.2f, %s" % [L.speed, Ripples.it.count])
	_at(m + way * (edge + 1.0)); for i in 60: L.auto = {x = way.x, z = way.y}; await get_tree().physics_frame
	print("WATER wet ", Ripples.it._wet.get(L), " ", L.rig._hair_mats.map(func(m: ShaderMaterial) -> Variant: return m.get_shader_parameter("soak"))); _beside(Vector3(2.0, 0.6, 0.4), 50.0); await wait(1); _snap(tag + "out")
	if a.has("river"): return
	_at(m + way * (edge + 0.9)); L.auto = {x = 0.0}; L.hunt.water = 0.2; L.heading = atan2(way.x, way.y); L.rotation.y = L.heading; await wait(40)
	for i in 170: L.auto = {x = 0.0, eat = true}; await get_tree().physics_frame
	print("WATER drinking %s, water %.2f" % [L.hunt.state == Hunt.DRINK, L.hunt.water]); _beside(Vector3(1.7, 0.7, -2.0)); await wait(2); _snap("drink")

func furs() -> void:
	var L: Lion = M.lion; if M.hud: M.hud.visible = false
	M.day.hour = 9.5; M.day.apply(); M.day.frozen = true; _at(Vector2(2, 2)); L.auto = {x = 0.0}; await wait(60)
	if OS.get_cmdline_user_args().has("shake"):
		L.rotation.y = 0.0; Ripples.it._wet[L] = {h = 0.6, a = 1.0, t = 0.0, leg = 0, sent = -1.0, out = 9.0, shook = false, fling = 0.0, part = 0}; var n := 0
		for i in 125:
			await get_tree().physics_frame; if not L.rig.shaking() and n == 0: continue
			n += 1; if n % 4 == 0 and n < 80 or n % 15 == 0: _beside(Vector3(1.5, 0.95, -2.7), 48.0); RenderingServer.force_draw(false); _snap("shake_%03d" % n)
		return
	for h in [0.0, 0.3, 0.64, 1.2]: L.rig.soaked(h, 1.0); _beside(Vector3(2.6, 0.6, 0.2), 45.0); await wait(3); _snap("fur_%d" % int(h * 100))

## He walks out of the water and shakes himself: pictures through the shake, and whether everyone does it once.
func shakes(a: PackedStringArray) -> void:
	var L: Lion = M.lion; M.day.hour = 9.5; M.day.apply(); M.day.frozen = true; if M.hud: M.hud.visible = false
	for c in M.crocs: c.set_physics_process(false); c.visible = false
	var q := Savanna.pools[0]; var m := Vector2(q.x, q.y); var way := Vector2(1.0, 0.25).normalized(); var r := 0.0
	while M.world.ground(m.x + way.x * r, m.y + way.y * r) < q.z - 1.38 and r < 40.0: r += 0.2
	_at(m + way * (r - 5.0)); C.global_position = L.position + Vector3.UP * 3.0; await wait(20); var t := -1; var began := 0; var last := ""
	for i in 60 * 11:
		L.auto = {x = way.x, z = way.y, sprint = a.has("sprint") and i < 200}; await get_tree().physics_frame
		if L.rig.shaking() and t < 0: t = 0; began = i; print("SHAKE begins after %.1f s, %.1f m out, speed %.1f, wet %s" % [i / 60.0, Vector2(L.position.x, L.position.z).distance_to(m) - r, L.speed, Ripples.it._wet[L]])
		if t >= 0: t += 1
		if t >= 0 and t % 7 == 0 and t < 126 and not a.has("only"): _beside(Vector3(2.0, 0.75, -2.3), 42.0); RenderingServer.force_draw(false); _snap("shake_%02d" % (t / 7))
		if t >= 0 and not L.rig.shaking() and last == "": last = "x"; print("SHAKE over after %.2f s, wet left %.2f, speed %.2f" % [(i - began) / 60.0, Ripples.it._wet[L].a, L.speed])
	print("SHAKE count ", Ripples.it.count, " walking again ", L.speed)

## Close looks at the mane, from three sides and at a gallop.
func mane(a: PackedStringArray) -> void:
	var L: Lion = M.lion; if M.hud: M.hud.visible = false
	M.day.hour = 9.5; M.day.apply(); M.day.frozen = true; _at(Vector2(2, 2)); L.heading = 0.6; L.rotation.y = 0.6; L.auto = {x = 0.0}; await wait(90); var tag := "mane_"
	var g := L.rig.genes.duplicate(); for k in ["dark", "gold"]: for q in a: if q.begins_with(k + "="): g[k] = float(q.get_slice("=", 1))
	L.rig.genes = g; L.rig.set_age(6.5, true); await wait(30)
	for q in [["front", Vector3(0.9, 0.95, -3.0)], ["side", Vector3(2.4, 0.95, -0.9)], ["back", Vector3(1.6, 1.5, 1.7)]]:
		var p := L.position + L.global_basis * (q[1] as Vector3); C.fov = 34.0; C.global_position = p; C.look_at(L.position + L.global_basis * Vector3(0, 0.82, -0.75)); await wait(3); _snap(tag + q[0])
	for i in 110: L.auto = {x = -sin(0.6), z = -cos(0.6), sprint = true}; await get_tree().physics_frame
	var p := L.position + L.global_basis * Vector3(2.6, 0.9, -1.2); C.global_position = p; C.look_at(L.position + L.global_basis * Vector3(0, 0.75, -0.7)); await wait(1); _snap(tag + "run")

## Every type, shade and age of mane, in the sun.
func manes() -> void:
	var L: Lion = M.lion; if M.hud: M.hud.visible = false
	M.day.hour = 9.5; M.day.apply(); M.day.frozen = true; _at(Vector2(2, 2)); var sun: Vector3 = M.day.sun.global_basis.z; var h := atan2(-sun.x, -sun.z) + 0.7; L.heading = h; L.rotation.y = h; L.auto = {x = 0.0}; await wait(90); seed(5)
	for q in [["1grey", 0, 0.8, 6.0, 0.6], ["2black", 1, 1.0, 7.0, 0.9], ["3brown_wild", 1, 0.5, 6.0, 0.5], ["4blond", 1, 0.05, 6.0, 0.5], ["5white", 2, 0.5, 6.0, 0.6], ["6darkbrown", 3, 0.8, 6.0, 0.7], ["7young", 1, 0.8, 2.6, 0.5], ["8old", 1, 0.9, 13.5, 0.7]]:
		var g := Genes.wild(q[1]); g.dark = q[2]; g.reach = q[4]; g.fur = 0.6; g.shade = 0.0; L.rig.genes = g; L.rig.set_age(q[3], true); await wait(12)
		var p := L.position + L.global_basis * Vector3(2.2, 0.95, -2.3); C.fov = 34.0; C.global_position = p; C.look_at(L.position + L.global_basis * Vector3(0, 0.80, -0.70)); await wait(2); _snap("kind_" + q[0])

## A grown male beside a grown lioness, seen from the side at the same distance.
func pair() -> void:
	var L: Lion = M.lion; var she: Lion = M.mate.me if "me" in M.mate else M.mate.lion; if M.hud: M.hud.visible = false
	M.day.hour = 9.5; M.day.apply(); M.day.frozen = true; _at(Vector2(2, 2)); L.heading = -PI / 2; L.rotation.y = -PI / 2; L.auto = {x = 0.0}; await wait(30)
	L.set_male(true); L.set_size(Life.size_at(6.0, true)); L.rig.set_age(6.0, true); she.set_male(false); she.set_size(Life.size_at(6.0, false)); she.rig.set_age(6.0, false)
	for i in 60: she.global_position = L.position + Vector3(-2.7, 0.0, 0.0); she.heading = -PI / 2; she.rotation.y = -PI / 2; she.velocity = Vector3.ZERO; she.visible = true; await get_tree().physics_frame
	print("PAIR male %.2f pace %.2f, lioness %.2f pace %.2f" % [L.size, L.pace, she.size, she.pace])
	C.fov = 40.0; C.global_position = L.position + Vector3(-1.4, 0.9, 6.0); C.look_at(L.position + Vector3(-1.4, 0.65, 0.0)); await wait(2); _snap("pair")

## The opening film from start to end at double speed, a picture every 1.6 seconds. park film [she] rivals
func film(she: bool) -> void:
	var U: Screens = M.screens; M.life.his_name = "Zuri" if she else "Jabari"; U._create(); await wait(20); M.life.male = not she; M.life.begin(); U._bring(); U._begin(); var n := 0; var next := 0.0; var all := 0.0; var worst := 0.0; var on_bus := ""; Engine.time_scale = 2.0
	M.cam.make_current()
	while U.film:
		var a := Time.get_ticks_usec(); await get_tree().process_frame; var ms := (Time.get_ticks_usec() - a) / 1000.0; worst = maxf(worst, ms); if ms > 60.0 and U.film: print("SLOW %d ms in %s cut %d t %.1f" % [ms, U.film.scenes[mini(U.film.i, U.film.scenes.size() - 1)].v, U.film._cut, U.film.t])
		if U.film == null: break
		all += get_process_delta_time(); on_bus = U.film._voice.bus
		if all >= next: next += 1.6; _snap("film_%s%02d" % ["s" if she else "m", n]); print("FILM %02d %5.1f s scene %s cut %d fov %.0f" % [n, all, U.film.scenes[mini(U.film.i, U.film.scenes.size() - 1)].v, U.film._cut, M.cam.fov]); n += 1
	Engine.time_scale = 1.0; await wait(40); _snap("film_%s99" % ["s" if she else "m"]); print("FILM done after %.1f s, page '%s', he stands %.1f m from home, longest frame %d ms, music under %.2f, voice on bus %s" % [all, U.page, M.lion.position.length(), worst, M.music.under if M.music else -1.0, on_bus])

## The land from a lion's height and close up, always from the same places: park land <name>
func land(tag: String) -> void:
	var L: Lion = M.lion; M.day.hour = 9.2 if tag != "rain" else 15.8; if tag == "rain": M.day.days = Life.DAYS_PER_YEAR * 0.45
	M.day.apply(); M.day.frozen = true; if M.hud: M.hud.visible = false
	for h in M.herds: h.visible = false
	var o := Savanna.POND; var spots := {plain = Vector2(-40, 30), pool = o + Vector2(12.6, 3), track = Vector2.INF, bush = Vector2.INF, wood = Vector2(-300, -250)}
	for k in 4000:
		var p := Vector2.from_angle(k * 2.4) * (20.0 + k * 0.1)
		if spots.track == Vector2.INF and M.world.track_dist(p) < 0.5: spots.track = p
	spots.bush = _shrub(Vector2(60, 40)); spots.plain = Vector2(-150, 60) + Vector2(14, 9); spots.pool = o + Vector2.from_angle(2.4) * 16.5
	for k in 9000: var p := Vector2.from_angle(k * 2.4) * (12.0 + k * 0.12); if spots.track == Vector2.INF and M.world.track_dist(p) < 1.2 and Savanna.inside(p, 40.0): spots.track = p
	for nm in spots:
		var p: Vector2 = spots[nm]; if not p.is_finite(): print("LAND no ", nm); continue
		L.global_position = Vector3(p.x, M.world.ground(p.x, p.y) + 0.2, p.y); L.visible = nm == "plain"; M.world.lion = L; M.world._cells.values().map(func(c: Node) -> void: c.queue_free()); M.world._cells.clear(); M.world._last = Vector2i(99999, 0); await wait(8)
		var back := Vector3(0.6, 0, 1).normalized() * (7.0 if nm != "bush" else 4.6); var at := L.global_position + back; C.make_current(); C.fov = 55.0; C.global_position = Vector3(at.x, M.world.ground(at.x, at.z) + 1.7, at.z); C.look_at(L.global_position + Vector3.UP * (0.3 if nm != "bush" else 0.8)); await wait(3); _snap("land_%s_%s_a" % [tag, nm])
		C.global_position = Vector3(at.x, M.world.ground(at.x, at.z) + 0.95, at.z); C.look_at(L.global_position.lerp(at, 0.72) - Vector3.UP * 0.4 if nm != "bush" else L.global_position + Vector3.UP * 0.7); C.fov = 42.0; await wait(3); _snap("land_%s_%s_b" % [tag, nm])
	print("LAND done")
func _shrub(from: Vector2) -> Vector2:
	var best := Vector2.INF
	for n: Node3D in get_tree().get_nodes_in_group("bush_near"): var q := Vector2(n.position.x, n.position.z); if not best.is_finite() or q.distance_to(from) < best.distance_to(from): best = q
	return best

## Pictures for the front page: the skyline from the fence, a pride on the plain, the bank of the pool.
func front() -> void:
	var L: Lion = M.lion; M.day.frozen = true; M.hud.visible = false; C.make_current()
	for q in [["skyline", 17.9, Vector2(60, -930), 0.0, Vector3(2.6, 0, 6.2), 1.5, 50.0], ["morning", 7.4, Vector2(-128, 74), 2.4, Vector3(2.4, 0, -4.4), 0.95, 38.0]]:
		M.day.hour = q[1]; M.day.apply(); var p: Vector2 = q[2]; _at(p); L.heading = q[3]; L.rotation.y = q[3]; L.velocity = Vector3.ZERO; L.auto = {x = 0.0}; L.rig.reset_pose(); M.world.lion = L; await wait(150)
		var at := L.position + L.global_basis * (q[4] as Vector3); C.fov = q[6]; C.global_position = Vector3(at.x, M.world.ground(at.x, at.z) + float(q[5]), at.z); C.look_at(L.position + Vector3.UP * 1.0 + (L.global_basis * Vector3(0, 0, -9.0) if q[0] == "skyline" else Vector3.ZERO)); await wait(4); _snap("front_" + String(q[0]))
	print("FRONT done")

## Who says what, when: the homestead round the clock (chatter h=<hour>), and what a roar in the night does.
func chatter(a: PackedStringArray) -> void:
	var L: Lion = M.lion; var V: Village = M.village; var Q: Voices = M.voices; var h := 9.0
	for q in a: if q.begins_with("h="): h = float(q.substr(2))
	M.day.hour = h; M.day.apply(); V.forget(); var to: Vector2 = V.home.fire if h > 18.0 else V.home.dance if h > 16.0 else V.centre; if a.has("herd"): to = V.graze
	var way := (to - V.centre).normalized() if to != V.centre else Vector2.RIGHT; _at(V.centre + way * 420.0); L.auto = {x = 0.0}; L.pose = 2; Q.ear = C; C.global_position = V.home.v3(to) + Vector3(3, 2, 3); C.look_at(V.home.v3(to) + Vector3.UP); if a.has("herd"): C.global_position = Vector3(to.x, M.world.ground(to.x, to.y) + 3.0, to.y)
	Q.spoken = {}; var was := {}; var out := ""
	for i in 60 * 75:
		await get_tree().physics_frame
		if i == 60 * 45 and h > 18.0: Q.roar(L.position, L); out += "  [%d roar]" % (i / 60)
		for k in Q.spoken: if Q.spoken[k] != was.get(k, 0): out += "  %d %s" % [i / 60, k]
		was = Q.spoken.duplicate()
	print("CHATTER %.1f h, state %d, people out %d:%s" % [h, V.state, V.folk.filter(func(d: Dictionary) -> bool: return d.n.visible).size(), out])

## The drone: it rises, looks at the park from high and low, and comes back. Is the lion as he was?
func drone(a: PackedStringArray) -> void:
	var L: Lion = M.lion; M.day.hour = 8.6; M.day.apply(); L.auto = {}; await wait(30); M._fly(); var d: Drone = M.drone; print("DRONE up: ", d != null, " ", Drone.why_not(M)); if d == null: return
	M.day.frozen = false; var was := [M.life.age, M.life.health, L.hunt.food, L.hunt.water, M.day.days, L.position]; await wait(130); print("DRONE after 2 s: %.1f m up, lion posed %d" % [d.height(), L.pose])
	var list := [["home", null, 0, 0, 0, 0], ["high", 0, 0, 150, 0.9, -0.42], ["river", -120, 560, 60, 2.6, -0.35], ["herd", null, 0, 9, 0, -0.25], ["village", Savanna.VILLAGE.x, Savanna.VILLAGE.y, 45, 0.5, -0.75], ["village_low", Savanna.VILLAGE.x + 4, Savanna.VILLAGE.y + 34, 7, 0.1, -0.2], ["top", 200, 0, 300, 1.2, -1.2], ["night", Savanna.VILLAGE.x + 10, Savanna.VILLAGE.y + 46, 14, 0.2, -0.28]]
	for q: Array in list:
		if a.has("one") and not a.has(q[0]): continue
		if q[0] == "night": M.day.hour = 19.7; M.day.apply()
		if q[0] == "herd": var h: Herd = M.herds.filter(func(x: Herd) -> bool: return x.kind == "wildebeest")[0]; var c := h.centre; q[1] = c.x; q[2] = c.y + 34.0
		if q[1] != null: d.global_position = Vector3(q[1], M.world.ground(q[1], q[2]) + q[3], q[2]); d.yaw = q[4]; d.pitch = q[5]; d._v = Vector3.ZERO; d._t = 9.0
		await wait(240); var t := Time.get_ticks_usec(); for i in 60: await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t) / 60000.0; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://build_tools/out/water_drone_%s.png" % q[0]); print("DRONE %s: %.0f m up, %.1f ms a frame, people %d, hud %s" % [q[0], d.height(), ms, M.village.folk.filter(func(x: Dictionary) -> bool: return x.n.visible).size(), M.hud.visible])
	if a.has("one") and not a.has("landing"): return
	for k in ["forward", "sprint", "jump"]: Input.action_press(k)
	var top := 0.0; for i in 60 * 14: await get_tree().physics_frame; top = maxf(top, d._v.length())
	for k in ["forward", "sprint", "jump"]: Input.action_release(k)
	var e := Vector2(d.global_position.x, d.global_position.z); print("DRONE flown flat out: fastest %.0f m/s, %.0f m up, inside the park %s" % [top, d.height(), Savanna.inside(e, 10.0)])
	Input.action_press("stalk"); await wait(60 * 9); Input.action_release("stalk"); print("DRONE down: %.1f m" % d.height()); L.struck(Vector3.RIGHT, 0.3, "Nobody"); L.knocked(Vector3.RIGHT, 0.3, "crocodile"); var day: float = M.day.hour
	M._fly(); await wait(90); print("DRONE back: gone %s, camera on the lion %s, held %s, away %s, eye %s, hour %.1f, hud %s, moved %.2f m" % [M.drone == null, get_viewport().get_camera_3d() == M.cam, L.held, Lion.away, Herd.eye, day, M.hud.visible, L.position.distance_to(was[5])]); print("DRONE haze %.4f, shadows %.0f" % [M.day.env.fog_density, M.day.sun.directional_shadow_max_distance]); print("DRONE lion before ", was.slice(0, 5), " after ", [M.life.age, M.life.health, L.hunt.food, L.hunt.water, M.day.days])
	L.struck(Vector3.RIGHT, 0.1, "test"); await wait(5); print("DRONE then a blow counts again: ", M.life.health)

func pages() -> void:
	var U: Screens = M.screens
	for q in ["help", "keys"]:
		if q == "help": U._guide("")
		else: SettingsPage.tab = range(SettingsPage.TABS.size()).filter(func(i: int) -> bool: return SettingsPage.TABS[i][0] == "Keys")[0]; U._settings("")
		for i in 20: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://build_tools/out/water_page_%s.png" % q); U._resume(); await wait(5)
