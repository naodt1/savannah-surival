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
	elif a.has("flight"): await flight()
	elif a.has("ways"): await ways()
	elif a.has("home"): await home()
	elif a.has("faint"): await faint()
	elif a.has("odds"): await odds()
	elif a.has("lie"): await lie()
	elif a.has("back"): await back()
	elif a.has("tour"): await tour()
	elif a.has("drone"): await drone()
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
func tell(s: String) -> void: print("TEST %s: state %d, outside %d, in tents %s, in cars %s, in the grass %d, cars %s" % [s, K.state, K.folk.filter(func(f: Dictionary) -> bool: return f.n != null and f.car == null).size(), K.folk.filter(func(f: Dictionary) -> bool: return f.inside >= 0).map(func(f: Dictionary) -> String: return "%s%d" % [f.id, f.inside]), K.folk.filter(func(f: Dictionary) -> bool: return f.car != null).map(func(f: Dictionary) -> String: return "%s%d" % [f.id, f.seat]), K.folk.filter(func(f: Dictionary) -> bool: return f.go in ["foot", "back"]).size(), K.cars.map(func(c: SafariCar) -> String: return "%s st%d %.1fm/s %.0fm" % [c.out, c.state, c.speed, c.middle().distance_to(K.CENTRE)])])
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
	put(K.on(-10, -24)); L.auto = {x = 0.0, stalk = true}; look(at(6, 8, 2.0), at(0, 0)); when(hs[0]); await frames(120); M.voices._rest = 0.0; var open := {}
	for i in 60 * 40:
		await get_tree().physics_frame
		for f in K.folk: if f.n is Tourist and Mouths.busy: open[f.id] = maxf(open.get(f.id, 0.0), snappedf(f.n._lips.x, 0.01))
	print("TEST widest mouths while somebody speaks: ", open); print("TEST said at %.1f h (camp state %d): %s" % [hs[0], K.state, M.voices.spoken.keys()])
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
func who() -> String: return ", ".join(K.folk.map(func(f: Dictionary) -> String: return "%s %s%s%s" % [f.id, "car%d" % K.cars.find(f.car) if f.car else "in%d" % f.inside if f.inside >= 0 else f.go if f.go != "" else f.spot, " down" if f.down else "", "" if f.car or f.inside >= 0 or f.n == null else " %.0fm" % f.p.distance_to(K._lp())]))
## Chased all the way to the gate: nobody may vanish while he looks on.
func flight() -> void:
	K = M.camp; M.hud.visible = false; put(K.on(0, 60)); look(at(16, 14, 8), at(0, 2)); when(16.0); await frames(120); K.note.connect(func(t: String) -> void: print("   NOTE ", t)); put(K.on(3, -4.8)); await frames(10); K.panic(); var c: SafariCar = null; var gone := 0; var seen := {}
	for t in 60 * 130:
		await get_tree().physics_frame
		if c == null: for q in K.cars: if K.trip[K.cars.find(q)] == "out": c = q
		if t % 60 == 0 and c == null: put(K.on(3, -4.8))
		if c == null: continue
		var i := K.cars.find(c); if OS.get_cmdline_user_args().has("far") and c.at < 400.0: c.at = 400.0; c._put()
		if K.trip[i] != "out": print("TEST out of sight at %.0f s: camera %.0f m away, in view %s, at %s" % [t / 60.0, c.position.distance_to(cam.global_position), not M.visitors.hidden_from_view(c.position), c.position]); break
		var b := c.flat() - c.fwd() * 16.0; put(b, c.heading); cam.global_position = Vector3(b.x, M.world.ground(b.x, b.y) + 3.0, b.y); cam.look_at(c.position + Vector3.UP); cam.fov = 60.0
		var n := c.crew.filter(func(q: Dictionary) -> bool: return q.n != null and q.n.is_visible_in_tree()).size(); if not c.visible or n < c.crew.size(): gone += 1
		if c.speed < 0.3 and t % 180 == 0: print("TEST stands: st%d gap %.1f stuck %.0f lane %.1f, near %s, cars %s" % [c.state, c._gap, c._stuck, c._lane_to, c._found.filter(func(q: Array) -> bool: return q[1].distance_to(c.middle()) < 22.0).map(func(q: Array) -> String: return "%s %s" % [q[0].name, (q[1] - c.middle()).rotated(c.heading)]), M.visitors.traffic().filter(func(o: SafariCar) -> bool: return o != c and o.middle().distance_to(c.middle()) < 40.0).map(func(o: SafariCar) -> String: return "st%d %s" % [o.state, (o.middle() - c.middle()).rotated(c.heading)])])
		if t % 600 == 0: print("TEST %3.0f s: %.1f m/s, point %.0f of %d, %d in it, %d seen, gate open %.1f, height off %.2f" % [t / 60.0, c.speed, c.at, c.ring.p.size(), c.crew.size(), n, K._gate, c.position.y - M.world.ground(c.position.x, c.position.z)])
		for m: Array in [["start", 0.0, 60.0], ["gate", 1.0, 26.0], ["road", 2.0, 0.0]]:
			var dg := c.middle().distance_to(K._gate_at); var hit: bool = K._road.p.size() > 0 and (m[1] == 0.0 and c.at > K._start[i] + 14 or m[1] == 1.0 and dg < 26.0 or m[1] == 2.0 and dg < 60.0 and c.at > K._nearest(K._road.p, K._gate_at) + 20); if hit and not seen.has(m[0]): seen[m[0]] = 1; await snap("flight_" + m[0])
	print("TEST frames without the car or its people: ", gone); tell("after the flight"); print("TEST ", who())
## Ten frights: who does what.
func ways() -> void:
	K = M.camp; M.hud.visible = false
	for k in 5:
		put(K.on(0, 60)); look(at(16, 14, 8), at(0, 2)); when([17.0, 19.6][k % 2]); await frames(60); put(K.on(3, -4.8)); await frames(5); K.panic(); print("TEST fright %d: %s" % [k, ", ".join(K.folk.map(func(f: Dictionary) -> String: return f.id + " " + f.go))]); look(at(11, 11, 4.4), at(0, 2, 0.8), 65.0); await frames(110); if k < 3: await snap("ways%d_a" % k)
		await frames(170); if k < 3: await snap("ways%d_b" % k)
		for j in 3: await frames(280); print("   %2d s state %d: %s" % [9 + j * 5, K.state, who()])
	print("TEST said ", M.voices.spoken.keys())
## Seventy frights, only counted.
func odds() -> void:
	K = M.camp; put(K.on(0, 60)); look(at(16, 14, 8), at(0, 2)); when(17.0); await frames(60); put(K.on(3, -4.8)); var c := {}; var none := 0; var two := 0
	for k in 70:
		K.forget(); await frames(48)
		K.panic(); var n := 0
		for f in K.folk: if f.id != "w" and f.go != "": c[f.go] = c.get(f.go, 0) + 1; n += int(f.go == "faint")
		none += int(n == 0); two += int(n > 1); await frames(1)
	print("TEST 70 frights %s, without anybody fainting %d, with more than one %d" % [c, none, two])
## Once the lion has gone: they creep back, wake up, and the car comes home.
func home() -> void:
	K = M.camp; M.hud.visible = false; put(K.on(0, 60)); look(at(16, 14, 8), at(0, 2)); when(9.0); await frames(60); put(K.on(3, -4.8)); await frames(5); K.panic(); await frames(60 * 12); put(K.on(0, 60)); print("TEST ", who()); var last := ""
	for s in 130:
		await frames(60); put(K.on(-40, -120))
		for i in 2: if s > 28 and K.trip[i] in ["out", "in"] and K.cars[i].at < K.cars[i].ring.p.size() - 45: K.cars[i].at = K.cars[i].ring.p.size() - 45; K.cars[i]._put()      # not the whole way
		var now := "%s %s state %d" % [K.trip[0], K.trip[1], K.state]; if s > 32: for i in 2: K._due[i] = 0.0
		if now != last or s % 25 == 0: print("TEST %d s %s: %s" % [s, now, who()]); last = now
		for i in 2: if K.trip[i] == "back" and not has_meta("b"): set_meta("b", 1); look(at(-2, 30, 3.0), at(0, 14, 0.8), 65.0); await snap("home_back")
		if has_meta("b") and not has_meta("c") and K.trip[0] == "" and K.trip[1] == "": set_meta("c", s)
		if has_meta("c") and s == int(get_meta("c")) + 2: look(at(-1, 24, 2.6), at(0, 10, 0.8), 60.0); await snap("home_out")
		if has_meta("c") and s > int(get_meta("c")) + 22: break
	look(at(5, 21, 2.6), at(0, -2, 1.0), 55.0); await snap("home_all"); tell("home")
## A car full of people comes home from the town.
func back() -> void:
	K = M.camp; M.hud.visible = false; when(10.5); K.from_dict({raids = 2, gone = M.day.days}); print("TEST loaded just after a raid: ", K.trip, " state ", K.state); put(K.on(-40, -120)); look(at(4, 34, 4.0), at(0, 14, 0.8), 65.0); await frames(30); tell("empty"); var last := ""; var done := -1
	for s in 75:
		await frames(60); K._due[0] = 0.0; K._due[1] = 0.0
		for i in 2: if K.trip[i] == "in" and K.cars[i].at < K.cars[i].ring.p.size() - 40: K.cars[i].at = K.cars[i].ring.p.size() - 40; K.cars[i]._put()
		var now := "%s %s state %d" % [K.trip[0], K.trip[1], K.state]; if now != last: print("TEST %d s %s: %s, seats %s" % [s, now, who(), K.cars.map(func(c: SafariCar) -> int: return c.crew.filter(func(q: Dictionary) -> bool: return q.n != null).size())]); last = now
		if s in [6, 16]: await snap("back%d" % s)
		if done < 0 and K.trip[0] == "" and K.trip[1] == "": done = s
		if done >= 0 and s == done + 2: await snap("back_out")
		if done >= 0 and s > done + 16: break
	look(at(5, 21, 2.6), at(0, -2, 1.0), 55.0); await snap("back_all"); tell("home"); print("TEST parked off %s" % [K.cars.map(func(c: SafariCar) -> float: return c.flat().distance_to(K._places[K.cars.find(c)][0]))])
func faint() -> void:
	K = M.camp; M.hud.visible = false; put(K.on(0, 60)); look(at(4, 22, 3.0), at(0, 0, 1.0)); when(17.0); await frames(60); K.state = Camp.PANIC; put(K.on(3, -9)); var f := K._f("k"); f.p = K.on(0, 9); K._reset(f); K._go(f, "faint"); f.late = 0.3; var j := K._f("h"); j.p = K.on(3, 10); K._reset(j); K._go(j, "statue")
	for s in 7: look(at(4.4, 13.0, 1.7), at(1.0, 9.5, 0.6), 50.0); await snap("faint%d" % s); await frames(24 if s < 5 else 90)
	put(f.p + Vector2(0.9, 0.9)); var d: Vector2 = f.p - K._lp(); L.heading = atan2(-d.x, -d.y); await frames(40); print("prompt ", K.prompt()); await snap("sniff"); K.struck(); await frames(50); await snap("sniff2"); print("prompt ", K.prompt()); K.struck(); await frames(70); await snap("sniff3"); await frames(100); print("TEST ", who(), " said ", M.voices.spoken.keys())
	var l := K._f("l"); l.p = K.on(0, 10); K._reset(l); K._go(l, "foot"); l.late = 0.0; put(K.on(0, 5)); await frames(50); look(K.site.v3(l.p, 1.5) + Vector3(2.5, 0, 2.5), K.site.v3(l.p, 1.0), 45.0); await snap("run")
## Lying down, from close by.
func lie() -> void:
	K = M.camp; M.hud.visible = false; put(K.on(0, 60)); look(at(4, 22, 3.0), at(0, 0, 1.0)); when(13.0); await frames(30); K.state = Camp.PANIC; put(K.on(9, -12)); var n := 0
	for id: String in ["k", "l", "h"]: var f := K._f(id); f.p = K.on(-4 + n * 4, 17); K._reset(f); K._go(f, "faint"); f.late = 0.1; n += 1
	await frames(200)
	for id: String in ["k", "l", "h"]: var f := K._f(id); var m: Vector2 = f.p + Vector2(sin(f.h), cos(f.h)) * 0.9; var side := Vector2(cos(f.h), -sin(f.h)); var q := m + side * 2.6; look(Vector3(q.x, M.world.ground(q.x, q.y) + 0.9, q.y), K.site.v3(m, 0.2), 48.0); await frames(2); await snap("lie_" + id); look(K.site.v3(m, 3.2) + Vector3(0.1, 0, 0.1), K.site.v3(m, 0.0), 45.0); await snap("lie_top_" + id)
## The morning drive, there and back.
func tour() -> void:
	K = M.camp; M.hud.visible = false; put(K.on(-20, -120)); look(at(8, 26, 4.0), at(-4, 10, 0.8), 60.0); when(9.75); var last := ""
	for s in 110:
		await frames(60); var now := "%s %s" % [K.trip[0], K._plan[0]]; if now != last or s % 20 == 0: print("TEST %d s, %.1f h, '%s' %.0f m: %s" % [s, M.day.hour, now, K.cars[0].flat().distance_to(K.CENTRE), who()]); last = now
		if s in [8, 14]: await snap("tour%d" % s)
		if s == 40: K._due[0] = 0.0
		if s > 42 and K.trip[0] == "tour" and not has_meta("j"): set_meta("j", 1); var c: SafariCar = K.cars[0]; var w: Array = M.visitors.way_on(K._ways_in[0].p[K._ways_in[0].p.size() - 60], (K._ways_in[0].p[-58] - K._ways_in[0].p[-60]).normalized()); c.ring = w[0]; c.at = w[1]; c._put()
		if s > 30 and K.trip[0] == "": break
func drone() -> void:
	K = M.camp; put(K.on(-30, 40)); when(16.5); cam.locked = false; M.screens.page = ""; await frames(60); M._fly(); print("TEST up: held %s, away %s" % [L.held, Lion.away]); await frames(150); await snap("drone_fly"); M.drone.swap(); print("TEST led: held %s, away %s, steer %s" % [L.held, Lion.away, M.drone.steer]); var a := K._lp(); L.auto = {}; Input.action_press("forward"); Input.action_press("sprint"); await frames(240); print("TEST he ran %.1f m, drone %.1f m from him, his way %.2f, drone's %.2f" % [a.distance_to(K._lp()), M.drone.global_position.distance_to(L.global_position), L.heading, M.drone.yaw]); await snap("drone_lead"); Input.action_release("forward"); Input.action_release("sprint")
	M.drone._off = 60.0; M.drone.pitch = -0.9; await frames(150); await snap("drone_high"); print("TEST hud %s" % M.hud.visible); M.drone.swap(); await frames(20); print("TEST flying again: held %s steer %s" % [L.held, M.drone.steer]); M.drone.swap(); await frames(20); M.drone.land(); await frames(30); print("TEST landed: held %s, away %s, drone %s, camera his %s" % [L.held, Lion.away, M.drone, get_viewport().get_camera_3d() == cam]); await snap("drone_down")
