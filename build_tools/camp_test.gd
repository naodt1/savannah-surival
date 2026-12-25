extends Node
## Run: godot --audio-driver Dummy --path . res://build_tools/camp_test.tscn -- --hunt none <mode>
var M: Node3D; var L: Lion; var cam: Camera3D; var out := ProjectSettings.globalize_path("res://build_tools/out/camp_")
func frames(n: int) -> void: for i in n: await get_tree().physics_frame
func _ready() -> void:
	M = load("res://main.tscn").instantiate(); add_child(M)
	while M.hud == null or not M.world.built: await get_tree().process_frame
	for c in M.get_children(): if c.get_script() and c.get_script().resource_path.ends_with("hunt_test.gd"): c.free()
	await frames(5); L = M.lion; L.auto = {x = 0.0}; cam = M.cam; cam.locked = true; var a := OS.get_cmdline_user_args()
	if a.has("site"): site()
	elif a.has("pics"): await pics()
	elif a.has("raid"): await raid()
	elif a.has("sneak"): await sneak()
	elif a.has("day"): await whole_day()
	elif a.has("chat"): await chat()
	elif a.has("cost"): await cost()
	get_tree().quit()
var K: Camp
func snap(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	cam.force_update_transform(); await get_tree().process_frame; await get_tree().process_frame; RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_png(out + n + ".png")
func look(from: Vector3, to: Vector3, fov := 45.0) -> void: from.y = maxf(from.y, M.world.ground(from.x, from.z) + 0.4); cam.fov = fov; cam.look_at_from_position(from, to)
func put(p: Vector2, h := 0.0) -> void: L.global_position = Vector3(p.x, M.world.ground(p.x, p.y) + 0.05, p.y); L.heading = h; L.rotation.y = h; L.speed = 0.0; L.velocity = Vector3.ZERO; L.rig.reset_pose()
func at(x: float, y: float, up := 1.6) -> Vector3: return K.site.v3(K.on(x, y), up)
func when(h: float) -> void: M.day.hour = h; M.day.apply(); K.forget()
func shot(n: String, a: Vector3, b: Vector3, fov := 45.0) -> void: look(a, b, fov); await frames(3); await snap(n)
func tell(s: String) -> void: print("TEST %s: state %d, outside %d, in tents %s, in cars %s, gone %d, cars %s" % [s, K.state, K.folk.filter(func(f: Dictionary) -> bool: return f.n != null and f.car == null).size(), K.folk.filter(func(f: Dictionary) -> bool: return f.inside >= 0).map(func(f: Dictionary) -> String: return "%s%d" % [f.id, f.inside]), K.folk.filter(func(f: Dictionary) -> bool: return f.car != null).map(func(f: Dictionary) -> String: return "%s%d" % [f.id, f.seat]), K.folk.filter(func(f: Dictionary) -> bool: return f.go == "gone").size(), K.cars.map(func(c: SafariCar) -> String: return "%s st%d %.1fm/s %.0fm" % [c.out, c.state, c.speed, c.middle().distance_to(K.CENTRE)])])
func pics() -> void:
	K = M.camp; M.hud.visible = false; put(K.on(0, 60)); look(at(4, 22, 3.0), at(0, 0, 1.0)); when(17.0); await frames(200)
	await shot("day_front", at(5, 21, 2.6), at(0, -2, 1.0), 55.0); await shot("day_high", at(20, 22, 13.0), at(0, 0, 0.0), 50.0); await shot("day_tent", at(-3.0, -3.0, 1.7), at(-4.6, -10.6, 1.3), 55.0); await shot("day_fire", at(1.0, 6.5, 1.7), at(0, 0, 0.7), 50.0)
	await shot("day_table", at(-5.0, 9.5, 1.8), at(-9.8, 5.6, 1.1), 45.0); await shot("day_kitchen", at(6.5, 11.5, 1.8), at(9.8, 6.0, 0.9), 50.0); await shot("day_wash", at(10.0, 8.5, 1.7), at(15.0, 3.6, 1.2), 50.0); await shot("day_back", at(-2, -19, 1.2), at(0, -4, 1.3), 55.0)
	when(20.3); await frames(220); await shot("eve_front", at(4, 15, 2.2), at(0, -3, 1.0), 55.0); await shot("eve_fire", at(1.5, 5.0, 1.5), at(-0.5, -0.6, 0.8), 50.0); await shot("eve_high", at(18, 20, 11.0), at(0, 0, 0.0), 50.0); await shot("eve_grass", at(-13, -17, 0.8), at(0, 0, 1.0), 45.0)
	when(1.5); await frames(260); await shot("night", at(4, 15, 2.2), at(0, -3, 1.0), 55.0); var w := K._f("w"); await shot("night_guard", Vector3(w.p.x, 0, w.p.y) + Vector3(3, w.n.position.y + 1.5, 3), w.n.position + Vector3.UP * 1.1, 50.0)
## Walks him from one place to another the way a player would: low, or at a run.
func go(to: Vector2, low: bool, secs := 60.0, run := false) -> void:
	for i in int(secs * 60):
		var v := to - Vector2(L.position.x, L.position.z); if v.length() < 0.8: break
		var w := M.world.avoid(Vector2(L.position.x, L.position.z), v.normalized(), L.speed) as Vector2; v = v.normalized() + w; L.auto = {x = 0.0, y = -1.0, yaw = atan2(-v.x, -v.y), stalk = low, sprint = run}; await get_tree().physics_frame
	L.auto = {x = 0.0}
func sneak() -> void:
	K = M.camp; M.hud.visible = false
	var hs := [13.0, 20.5, 2.0]; for q in OS.get_cmdline_user_args(): if q.begins_with("h="): hs = [float(q.substr(2))]
	for h: float in hs:
		for low: bool in [true, false]:
			put(K.on(-7, -46), 0.0); look(at(-9, -52, 6), at(0, 0)); when(h); await frames(150); var top := 0.0; var t := 0; var log_ := []
			for q: Vector2 in [K.on(-8, -20), K.on(-8.4, -13.5), K.on(-8.0, -7.4)]:
				await go(q, low, 40.0); log_.append("%.2f/%d" % [K.sees(), K.state])
			await frames(200); print("TEST hour %.1f %s: %s, then %.2f state %d, prompt '%s', stealth '%s', known here %s" % [h, "stalking" if low else "walking", log_, K.sees(), K.state, K.prompt(), L.hunt.stealth, K._sly])
func raid() -> void:
	K = M.camp; M.hud.visible = false; var night := OS.get_cmdline_user_args().has("night"); put(K.on(0, 60)); look(at(16, 14, 8), at(0, 2)); when(2.0 if night else 20.0); await frames(200); tell("before"); await snap("raid0")
	var said := []; M.voices._line.finished.connect(func() -> void: pass); K.note.connect(func(t: String) -> void: print("   NOTE ", t))
	if night: put(K.on(-4.6, -14.5), 0.0); await frames(30); print("prompt ", K.prompt()); K.struck(); await frames(20); await snap("raid1")
	else: put(K.on(3, -4.8), 0.0); await frames(20); K.panic(); await frames(45); look(at(9, 9, 3.4), at(0, 3, 0.8), 60.0); await snap("raid1"); await frames(50); await snap("raid2")
	for s in 12: await frames(60); tell("%d s" % (s + 1)); if s in [2, 4]: await snap("raid_%d" % s)
	for lap in 10:
		var i := -1; for t in 4: if K.folk.any(func(f: Dictionary) -> bool: return f.inside == t and f.id != "w"): i = t
		if i < 0: break
		var d := K.site.door_at(i, 5.0); put(d); var v := K.site.door_at(i, 0.0) - d; L.heading = atan2(-v.x, -v.y); L.rotation.y = L.heading; var side := v.normalized().rotated(1.2) * 7.0; look(K.site.v3(d + side, 2.2), K.site.v3(K.site.door_at(i, 1.0), 1.2), 55.0); await frames(20); print("  at tent %d prompt '%s'" % [i, K.prompt()]); K.struck(); await frames(12); if lap < 2: await snap("shake%d" % lap)
		await frames(80); K.struck(); await frames(50); if lap < 2: await snap("burst%d" % lap)
		await frames(120); tell("after tent %d" % i)
	for s in 25: await frames(60); if s % 4 == 0: tell("later %d s" % s); if s == 5: await snap("late")
	put(K.site.box_at + Vector2(1.2, 0.6)); var b: Vector2 = K.site.box_at - Vector2(L.position.x, L.position.z); L.heading = atan2(-b.x, -b.y); L.rotation.y = L.heading; look(K.site.v3(K.site.box_at, 1.6) + Vector3(-2.5, 0, 2.6), K.site.v3(K.site.box_at, 0.4), 50.0); await frames(20); var fo := L.hunt.food; L.hunt.food = 0.4; print("prompt '%s'" % K.prompt()); K.struck(); await frames(40); await snap("steal"); print("TEST food 0.40 -> %.2f, stolen %s, raids %d" % [L.hunt.food, K.stolen, K.raids]); tell("end")
	print("TEST said ", M.voices.spoken.keys().filter(func(f: String) -> bool: return f.begins_with("c"))); print("TEST story ", M.life.story.slice(-3))
	var all: Dictionary = Save.take(M); K.raids = 0; Save.put(M, all); await frames(10); print("TEST whole save: camp %s, raids back %d, state %d" % [all.camp, K.raids, K.state])
	var keep: Dictionary = K.to_dict(); K.from_dict(keep); print("TEST saved %s -> state %d" % [keep, K.state]); M.day.days += 1.0; put(K.on(0, 400)); look(at(0, 400, 3), at(0, 0)); await frames(30); put(K.on(0, 60)); look(at(5, 21, 2.6), at(0, -2, 1.0), 55.0); await frames(120); tell("a day later")
func whole_day() -> void:
	K = M.camp; M.hud.visible = false; var from := 5.0; for q in OS.get_cmdline_user_args(): if q.begins_with("h="): from = float(q.substr(2))
	put(K.on(0, 100)); look(at(14, 16, 7), at(0, 0)); when(from); await frames(60)
	for h in 6: M.day.hour = fposmod(from + h * 1.2, 24.0); M.day.apply(); await frames(60 * 28); print("TEST %4.1f h, state %d: %s" % [M.day.hour, K.state, ", ".join(K.folk.map(func(f: Dictionary) -> String: return "%s %s %s" % [f.id, f.spot, ("in%d" % f.inside) if f.inside >= 0 else f.doing]))])
## What they say to each other when nobody troubles them, in real time.
func chat() -> void:
	K = M.camp; M.hud.visible = false; var hs := [8.0]; for q in OS.get_cmdline_user_args(): if q.begins_with("h="): hs = [float(q.substr(2))]
	put(K.on(-10, -24)); L.auto = {x = 0.0, stalk = true}; look(at(6, 8, 2.0), at(0, 0)); when(hs[0]); await frames(120); M.voices._rest = 0.0; await frames(60 * 48); print("TEST said at %.1f h (camp state %d): %s" % [hs[0], K.state, M.voices.spoken.keys()])
## How long one step takes with the camp and without it.
func cost() -> void:
	K = M.camp; M.hud.visible = false; put(K.on(0, 60)); look(at(4, 22, 3.0), at(0, 0, 1.0)); when(17.0); await frames(240)
	for on_: bool in [true, false, true, false]:
		K.visible = on_; K.process_mode = Node.PROCESS_MODE_INHERIT if on_ else Node.PROCESS_MODE_DISABLED; for c in K.cars: c.visible = on_
		for f in K.folk: if f.n: f.n.visible = on_; f.n.process_mode = Node.PROCESS_MODE_INHERIT if on_ else Node.PROCESS_MODE_DISABLED
		await frames(60); var ph := 0.0; var pr := 0.0; var t0 := Time.get_ticks_usec(); var n := Engine.get_frames_drawn()
		for i in 300: await get_tree().physics_frame; ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS); pr += Performance.get_monitor(Performance.TIME_PROCESS)
		print("TEST camp %s: physics %.2f ms, process %.2f ms, %.0f fps, %d draw calls" % [on_, ph / 0.3, pr / 0.3, (Engine.get_frames_drawn() - n) * 1e6 / (Time.get_ticks_usec() - t0), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
## Where a camp could stand: beside a track, level, open, away from everybody else.
func site() -> void:
	var w: Savanna = M.world; var found := []
	for r: Dictionary in M.visitors.rings:
		var n: int = r.p.size()
		for i in range(0, n, 6):
			var p: Vector2 = r.p[i]; var d: Vector2 = (r.p[(i + 1) % n] - p).normalized()
			for s: float in [1.0, -1.0]:
				var side := Vector2(-d.y, d.x) * s; var c := p + side * 33.0
				if Savanna.track_dist(c) < 28.0 or Savanna.pool_dist(c) < 45.0 or not Savanna.inside(c, 90.0) or w.river(c.x, c.y) < 30.0 or Savanna.river_dist(c) < 45.0 or Savanna.rail_dist(c) < 120.0: continue
				if Savanna.LOOKOUTS.any(func(q: Vector3) -> bool: return Vector2(q.x, q.y).distance_to(c) < 200.0) or Savanna.GATES.any(func(q: Vector3) -> bool: return Vector2(q.x, q.y).distance_to(c) < 200.0): continue
				var lo := INF; var hi := -INF; for k in 40: var q := c + Vector2.from_angle(k * 2.39996) * 20.0 * sqrt(k / 40.0); var h := w.ground(q.x, q.y); lo = minf(lo, h); hi = maxf(hi, h)
				var bad := (hi - lo) * 1.5; var in_way := 0; var edge := 0
				for o in w.obstacles:
					var e := Vector2(o.x, o.y).distance_to(c); if e < 17.0: in_way += 1
					elif e < 34.0: edge += 1
				for k in 12: if not w.is_free(p + side * k * 2.0, 1.6): in_way += 1
				bad += in_way * 2.0 - minf(edge, 6) * 0.25; for h: Herd in M.herds: if h.home.distance_to(c) < 70.0: bad += 1.5
				found.append([bad, c, d, side, hi - lo, in_way, edge, c.length()])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); var shown: Array[Vector2] = []
	for f in found:
		if shown.any(func(q: Vector2) -> bool: return q.distance_to(f[1]) < 90.0): continue
		shown.append(f[1]); print("SITE bad %.1f at %s away %s rise %.1f in the way %d trees round %d from the start %.0f" % [f[0], f[1], f[3], f[4], f[5], f[6], f[7]]); if shown.size() > 16: break
