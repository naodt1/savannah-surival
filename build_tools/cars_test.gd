extends Node
## Run: godot --path . res://build_tools/cars_test.tscn -- --hunt none <mode>
## Loads the real game and takes pictures of its cars and visitors, or measures them.
var ring := 0; var M: Node3D; var V: Visitors; var L: Lion; var cam: Camera3D; var out := ProjectSettings.globalize_path("res://build_tools/out/v_")
func frames(n: int) -> void: for i in n: await get_tree().physics_frame
func snap(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	cam.force_update_transform(); await get_tree().process_frame; await get_tree().process_frame; RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_png(out + n + ".png")
func look(from: Vector3, to: Vector3, fov := 40.0) -> void: from.y = maxf(from.y, M.world.ground(from.x, from.z) + 0.4); cam.fov = fov; cam.look_at_from_position(from, to)
func put_lion(p: Vector2, h := 0.0) -> void: L.global_position = Vector3(p.x, M.world.ground(p.x, p.y) + 0.05, p.y); L.heading = h; L.rotation.y = h; L.speed = 0.0; L.velocity = Vector3.ZERO; L.rig.reset_pose()
func _ready() -> void:
	M = load("res://main.tscn").instantiate(); add_child(M)
	while M.hud == null or not M.world.built: await get_tree().process_frame
	for c in M.get_children(): if c.get_script() and c.get_script().resource_path.ends_with("hunt_test.gd"): c.free()
	await frames(5); L = M.lion; L.auto = {x = 0.0}; cam = M.cam; cam.locked = true; M.hud.process_mode = Node.PROCESS_MODE_DISABLED; M.hud.visible = false; var a := OS.get_cmdline_user_args(); seed(5)
	V = M.visitors; print("TEST cars %d, viewpoints %d, routes %s m" % [V.cars.size(), V.points.size(), V.rings.map(func(r: Dictionary) -> int: return r.p.size() * 2)])
	for r in 3: if a.has("ring%d" % r): ring = r
	if a.has("drive"): await drive()
	elif a.has("pics"): await pics()
	elif a.has("lookout"): await lookout()
	elif a.has("cost"): await cost()
	elif a.has("block"): await block()
	elif a.has("draw"): await draw()
	elif a.has("meet"): await meet()
	elif a.has("day"): await whole_day()
	elif a.has("clear"): clear()
	get_tree().quit()
func car_near(k: int) -> SafariCar:
	var c := V.cars[0]; for o in V.cars: if o != c: o.go_home(); o.pause = 1e9
	c.start(V.rings[ring], k); return c
## Follows one car the whole way round and checks that it behaves.
func drive() -> void:
	var first := 5; var far := 1e9      # from=<point> and len=<metres> for a part of a long round
	for q in OS.get_cmdline_user_args(): first = int(q.substr(5)) if q.begins_with("from=") else first; far = float(q.substr(4)) if q.begins_with("len=") else far
	var c := car_near(first); var worst := 0.0; var slip := 0.0; var tilt := 0.0; var hits := 0; var n: int = c.ring.p.size(); var t := 0.0; var states := {}; var acc := 0.0; var clip := 0.0; var bumps := 0.0; var y0 := 0.0; var v0 := 0.0
	c._tired = 1e9 if OS.get_cmdline_user_args().has("nostop") else 0.0; var trail := 0.0
	for i in 60 * 400:
		var p := c.middle(); put_far(p); var was := c.rear; var s0 := c.speed; await get_tree().physics_frame
		t += 1.0 / 60.0; var mv := c.rear - was; trail += mv.length(); slip = maxf(slip, absf(mv.dot(Vector2(c.fwd().y, -c.fwd().x)))); worst = maxf(worst, (c.rear - c._point(c.at)).length()); tilt = maxf(tilt, maxf(absf(c._pitch), absf(c._roll))); acc = maxf(acc, absf(c.speed - s0) * 60.0)
		for o: Vector3 in M.world.near(c.middle()): if not c._marks.has(o) and Vector2(o.x, o.y).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(o.x, o.y), c.rear - c.fwd() * 0.7, c.rear + c.fwd() * 3.8)) < o.z + 0.95: hits += 1
		for h in M.herds: if not h.asleep: for m in h.members: if m.p2().distance_to(Geometry2D.get_closest_point_to_segment(m.p2(), c.rear - c.fwd() * 0.5, c.rear + c.fwd() * 3.6)) < 1.2: clip += 1.0 / 60.0
		states[c.state] = states.get(c.state, 0.0) + 1.0 / 60.0
		if i % 300 == 0: put_lion(p + Vector2.from_angle(i * 0.01) * 130.0)
		if i % 1200 == 0: print("  %4.0f s at %4.0f of %d, %.1f km/h, state %d gap %.1f subject %s crew %d" % [t, c.at, n, c.speed * 3.6, c.state, c._gap, c.subject.kind if c.subject is Prey else c.subject, c.crew.size()])
		if trail > minf(n * 2.0 + 40.0, far): break
	print("TEST round of %d m in %.0f s, off the line %.2f m, slip %.4f, tilt %.1f deg, hardest %.1f m/s2, obstacles touched %d, animals inside %.1f s, times %s" % [trail, t, worst, slip, rad_to_deg(tilt), acc, hits, clip, states])
func put_far(p: Vector2) -> void: cam.global_position = Vector3(p.x, 40.0, p.y + 60.0); cam.look_at(Vector3(p.x, 0, p.y)); M.world.lion = L
func shot(c: SafariCar, n: String, off: Vector3, to: Vector3, fov := 38.0) -> void: look(c.global_transform * off, c.global_transform * to, fov); await snap(n)
func pics() -> void:
	var a := OS.get_cmdline_user_args(); var c := car_near(150); put_lion(c.middle() + Vector2(400, 0)); look(c.position + Vector3(6, 3, 6), c.position); c._tired = 1e9; await frames(60 * 6)
	for i in 2: await shot(c, "dust%d" % i, [Vector3(13, 2.2, 6), Vector3(5, 2.0, 19)][i], Vector3(0, 1.0, 4 - i * 4), 46.0); await frames(40)
	if a.has("dust"): return
	await shot(c, "drive_front", Vector3(-3.4, 1.5, -6.2), Vector3(0, 1.2, 0)); await frames(30); await shot(c, "drive_side", Vector3(7.5, 1.6, 0.4), Vector3(0, 1.4, 0)); await frames(20); await shot(c, "drive_back", Vector3(3.4, 1.9, 8.2), Vector3(0, 1.2, 0), 44.0)
	var f := c.fwd(); var s := Vector2(-f.y, f.x); put_lion(c.middle() + f * 34.0 + s * 13.0, c.heading + 1.2); L.global_position.y += 0.1; c._tired = 0.0; await frames(60 * 9)
	print("TEST watching: state %d subject %s crew %d speed %.1f, lion at %.1f m from it, standing %d, danger %s" % [c.state, c.subject, c.crew.size(), c.speed, Vector2(L.position.x, L.position.z).distance_to(c.middle()), c.crew.filter(func(q: Dictionary) -> bool: return q.up).size(), c._danger])
	await shot(c, "watch_side", Vector3(7.0, 2.3, -1.4), Vector3(0, 1.7, 0.6), 40.0); await frames(60); await shot(c, "watch_front", Vector3(3.6, 1.7, -5.4), Vector3(0, 1.6, 0.4), 40.0); await shot(c, "watch_far", Vector3(9.0, 1.6, 15.0), Vector3(1.5, 1.4, -2.0), 38.0); await shot(c, "roof", Vector3(2.6, 3.0, 1.6), Vector3(0, 2.0, 0.8), 55.0)
	await shot(c, "inside", Vector3(1.75, 1.72, 0.55), Vector3(-0.2, 1.15, -0.5), 55.0); await shot(c, "back", Vector3(3.2, 1.7, 6.0), Vector3(0, 1.3, 0.6), 40.0); await shot(c, "lion", Vector3(-4.5, 2.6, 6.0), Vector3(3.5, 1.0, -9.0), 42.0); await shot(c, "10m", Vector3(-7, 1.6, -9), Vector3(0, 1.2, 0), 40.0); await shot(c, "40m", Vector3(-25, 2.4, -34), Vector3(0, 1.2, 0), 30.0)
	M.day.hour = 18.35; M.day.apply(); c.state = SafariCar.DRIVE; c._tired = 1e9; put_lion(c.middle() + Vector2(400, 0)); await frames(60 * 5); await shot(c, "dusk_front", Vector3(-3.8, 1.4, -7.5), Vector3(0, 1.2, 0), 42.0); await shot(c, "dusk_back", Vector3(3.4, 1.8, 7.5), Vector3(0, 1.1, -2.0), 46.0); await shot(c, "dusk_far", Vector3(-10, 2.0, -30), Vector3(0, 1.2, 0), 34.0)
func lookout() -> void:
	var v := V.points[0]; M.day.hour = 9.5; M.day.apply(); put_lion(v.at + Vector2(300, 0)); var q := v.car.middle(); look(Vector3(q.x + 12, 30, q.y + 200), Vector3(q.x, 0, q.y)); await frames(5); look(v.car.global_transform * Vector3(9, 2, -5), v.car.position); await frames(60 * 8)
	print("TEST lookout state %d folk %d" % [v.state, v.folk.size()]); var c := v.car
	await shot(c, "look_front", Vector3(11.0, 1.7, -4.0), Vector3(1.5, 1.2, 0.0), 40.0); await shot(c, "look_close", Vector3(8.0, 1.5, 3.0), Vector3(2.5, 1.1, 0.0), 38.0); await shot(c, "look_behind", Vector3(-7.5, 2.8, 5.0), Vector3(4.0, 1.0, -1.0), 48.0)
	var f := c.fwd(); var s := Vector2(-f.y, f.x); put_lion(c.middle() + s * 57.0, 0.0)
	for i in 7: await frames(40); print("  after %.1f s: state %d, inside %d of %d, lion at %.0f m" % [(i + 1) * 0.67, v.state, v.folk.filter(func(p: Dictionary) -> bool: return p.in_).size(), v.folk.size(), v._lion()]); if i == 2: await shot(c, "look_going", Vector3(9.0, 1.8, -5.0), Vector3(1.8, 1.1, 0.0), 40.0)
	put_lion(c.middle() + s * 14.0, 0.5); await frames(120); await shot(c, "look_inside", Vector3(10.0, 1.8, -5.0), Vector3(0.5, 1.4, 0.5), 40.0)
## The lion stands, then lies, on the track: the car must never touch him.
func block() -> void:
	var c := car_near(60); c._tired = 1e9; await frames(60 * 4); var p := c._point(c.at + 24.0); put_lion(p, c.heading + 1.5); var least := INF; var from := L.global_position
	for i in 60 * 80:
		await get_tree().physics_frame; look(c.position + Vector3(8, 5, 8), c.position); least = minf(least, Vector2(L.position.x, L.position.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(L.position.x, L.position.z), c.rear - c.fwd() * 0.8, c.rear + c.fwd() * 3.9)))
		if i % 600 == 0: print("  %.0f s: speed %.1f gap %.1f stuck %.0f lane %.1f, lion moved %.2f, distance %.1f" % [i / 60.0, c.speed, c._gap, c._stuck, c.lane, L.global_position.distance_to(from), least])
	print("TEST lion on the track: nearest %.2f m from the car's middle line, he was moved %.2f m" % [least, L.global_position.distance_to(from)])
func cost() -> void:
	var c := car_near(150); put_lion(c.middle() + Vector2(12, 12)); look(c.position + Vector3(8, 3, 8), c.position); await frames(240)
	var t := Time.get_ticks_usec(); for i in 600: V._physics_process(1.0 / 60.0)
	print("TEST engine sound: stream %s, loops %s, playing %s, pitch %.2f; shutter %s" % [V.kit.engine != null, V.kit.engine.loop_mode if V.kit.engine is AudioStreamWAV else -1, c._sound.playing if c._sound else false, c._sound.pitch_scale if c._sound else 0.0, V.kit.shutter != null])
	print("TEST step with one near car and %d people: %.3f ms" % [c.crew.size(), (Time.get_ticks_usec() - t) / 600000.0]); c.go_home(); c.pause = 1e9
	t = Time.get_ticks_usec(); for i in 600: V._physics_process(1.0 / 60.0)
	print("TEST step with no near car: %.3f ms" % ((Time.get_ticks_usec() - t) / 600000.0))

## Two cars come towards each other, a third one drives up behind.
func meet() -> void:
	var r: Dictionary = V.rings[0]; var n: int = r.p.size(); var a := V.cars[0]; var b := V.cars[1]; a.start(r, 60); var k := 0; var bd := INF
	for i in range(n / 2, n): var d: float = r.p[i].distance_to(r.p[100]); if d < bd: bd = d; k = i
	b.start(r, k); var c: SafariCar = null; if V.cars.size() > 2: c = V.cars[2]; c.start(r, 48)
	for x in V.cars: x._tired = 1e9; x._temper = 1.0 if x == c else 0.8
	var least := INF; var behind := INF; var line := 0.0
	for i in 60 * 60:
		put_far(a.middle()); if i % 300 == 0: put_lion(a.middle() + Vector2(0, 300))
		await get_tree().physics_frame; for q: float in [-0.7, 1.5, 3.8]: for w: float in [-0.7, 1.5, 3.8]: least = minf(least, (a.rear + a.fwd() * q).distance_to(b.rear + b.fwd() * w)); if c: behind = minf(behind, (a.rear + a.fwd() * q).distance_to(c.rear + c.fwd() * w))
		line = maxf(line, absf(a.lane))
	print("TEST meeting: nearest middle lines %.2f m, following %.2f m, moved over %.2f m, after a minute at %.0f and %.0f of %d" % [least, behind, line, a.at, b.at, n])
## Runs quickly from night to night and counts who is there.
func whole_day() -> void:
	put_lion(Vector2(0, 0)); look(Vector3(0, 20, 10), Vector3(0, 0, -30))
	for h: float in [5.0, 6.4, 6.7, 8.0, 12.0, 17.5, 18.3, 18.6, 20.0]:
		M.day.advance(fposmod(h - M.day.hour, 24.0) / 24.0); await frames(90); print("  %4.1f h: cars %d, near %d, viewpoint %d with %d people" % [M.day.hour, V.cars.filter(func(c: SafariCar) -> bool: return c.out).size(), V.cars.filter(func(c: SafariCar) -> bool: return c.real).size(), V.points[0].state, V.points[0].folk.size()])
	V.amount = 1.0; M.day.hour = 12.0
	for k in 3:
		Options.v["cars"] = k
		for c in V.cars: c.pause = 0.0
		put_far(Vector2(-20, 40) + Vector2(0, 100)); cam.look_at(cam.global_position + Vector3(0, 0, 50)); await frames(60); print("  setting cars = %d: on the road %d of %d, viewpoint %d" % [k, V.cars.filter(func(c: SafariCar) -> bool: return c.out).size(), V.cars.size(), V.points[0].state])
	V.amount = 0.0; M.day.hour = 12.0; await frames(60); print("  amount 0: cars %d, viewpoint %d" % [V.cars.filter(func(c: SafariCar) -> bool: return c.out).size(), V.points[0].state])
## Drawing cost of one car at some distances: with it and without it.
func draw() -> void:
	var c := car_near(150); put_lion(c.middle() + Vector2(300, 0)); c.state = SafariCar.PARKED; look(c.position + Vector3(8, 3, 8), c.position); await frames(120); c._empty()
	for d: float in [5.0, 12.0, 40.0, 100.0]:
		var r := []
		for on in [true, false, true, false]:
			c.kit.node.visible = on; look(c.global_transform * Vector3(-0.55 * d, 1.5, -0.83 * d), c.position + Vector3.UP); for i in 10: await get_tree().process_frame
			var t := 0.0; for i in 8: var a := Time.get_ticks_usec(); RenderingServer.force_draw(false); get_viewport().get_texture().get_image(); t += (Time.get_ticks_usec() - a) / 8000.0
			r.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, t])
		print("TEST car at %3.0f m: %d draws, %d k triangles with shadows, %.2f ms" % [d, r[2][0] - r[3][0], r[2][1] - r[3][1], (r[0][2] + r[2][2] - r[1][2] - r[3][2]) * 0.5])

## Without driving: what stands in the way of each route, and how steep is it there?
func clear() -> void:
	for q: Vector2 in [Vector2(-474, -604), Vector2(-896, -453)]: print("PIERS near ", q, ": ", M.world.near(q).filter(func(o: Vector3) -> bool: return is_equal_approx(o.z, 1.6)), M.world.near(q + Vector2(25, 0)).filter(func(o: Vector3) -> bool: return is_equal_approx(o.z, 1.6)), M.world.near(q - Vector2(25, 0)).filter(func(o: Vector3) -> bool: return is_equal_approx(o.z, 1.6)), M.world.near(q + Vector2(0, 25)).filter(func(o: Vector3) -> bool: return is_equal_approx(o.z, 1.6)), M.world.near(q - Vector2(0, 25)).filter(func(o: Vector3) -> bool: return is_equal_approx(o.z, 1.6)))
	for k in V.rings.size():
		var r: PackedVector2Array = V.rings[k].p; var seen := {}; var steep := []
		for i in r.size():
			for o: Vector3 in M.world.near(r[i]):
				var gap := Vector2(o.x, o.y).distance_to(r[i]) - o.z; if gap < 1.6 and (not seen.has(o) or gap < seen[o][0]): seen[o] = [gap, i, Savanna.track_dist(r[i])]
			var d := (r[(i + 1) % r.size()] - r[i]).normalized(); var w := Vector2(-d.y, d.x); var roll := absf(M.world.ground(r[i].x + w.x, r[i].y + w.y) - M.world.ground(r[i].x - w.x, r[i].y - w.y)) / 2.0; var climb := absf(M.world.ground(r[i].x + d.x * 1.5, r[i].y + d.y * 1.5) - M.world.ground(r[i].x - d.x * 1.5, r[i].y - d.y * 1.5)) / 3.0
			if maxf(roll, climb) > 0.33: steep.append([i, r[i].round(), "roll %.2f climb %.2f" % [roll, climb]])
		print("TEST ring%d: %d in the way %s" % [k, seen.size(), seen]); print("TEST ring%d: steep at %d points %s" % [k, steep.size(), steep.slice(0, 200).filter(func(x: Array) -> bool: return x[0] % 4 == 0)])
