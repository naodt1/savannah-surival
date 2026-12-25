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
	if a.has("scare"): await scare(a); get_tree().quit(); return
	if a.has("guests"): await guests(); get_tree().quit(); return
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
	for i in 60 * 50: await get_tree().physics_frame; most = maxi(most, V._fly.size())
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
