extends "res://main.gd"
## Pictures and checks for the village and its cattle. godot --audio-driver Dummy --path . res://build_tools/village_test.tscn -- <mode>
var out_dir := ProjectSettings.globalize_path("res://build_tools/out/vl_")
var args: PackedStringArray
var where := Vector2(-150, -60)
func _enter_tree() -> void: Options.FILE = "user://test_settings.cfg"; super._enter_tree(); AudioServer.set_bus_mute(0, true)
func _physics_process(_dt: float) -> void: pass
func _ready() -> void:
	testing = true; args = OS.get_cmdline_user_args(); _sky(); day.frozen = true; day.hour = 9.0
	var t := Time.get_ticks_msec(); world = Savanna.new(); add_child(world)
	while not world.built: await get_tree().process_frame
	lion = Lion.new(); lion.position = Vector3(0, world.height(0, 0) + 0.05, 0); lion.auto = {x = 0.0}; add_child(lion); cam = LionCamera.new(); cam.lion = lion; add_child(cam); lion.cam = cam; world.lion = lion; Lion.grass = world.cover; day.lion = lion
	add_child(preload("res://world/dust.gd").new()); print("world ", Time.get_ticks_msec() - t, " ms"); cam.set_process(false); cam.set_physics_process(false); day.apply(); seed(5)
	await call(args[0]); print("DONE"); get_tree().quit()
func frames(n: int) -> void: for i in n: await get_tree().physics_frame
func snap(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	cam.force_update_transform(); await get_tree().process_frame; await get_tree().process_frame; RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_png(out_dir + n + ".png")
func look(from: Vector3, at: Vector3, fov := 40.0) -> void: cam.fov = fov; cam.global_position = from; cam.look_at(at)
func g3(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, world.ground(p.x, p.y) + up, p.y)
func put(at: Vector2, yaw := 0.0) -> void: lion.global_position = g3(at, 0.05); lion.heading = yaw; lion.rotation.y = yaw; lion.speed = 0; lion.velocity = Vector3.ZERO; lion.stamina = 1; lion.rig.reset_pose()
func herd_of(n: int, at: Vector2) -> Cattle:
	var h := Cattle.new(); h.kind = "cattle"; h.count = n; h.home = at; h.spread = 9.0; h.world = world; h.lion = lion; h.day = day; h.lions.append(lion); add_child(h); herds.append(h); return h

func cow() -> void:
	day.hour = 9.0; day.apply(); put(Vector2(0, 60)); var h := herd_of(10, Vector2(6, 0)); h.set_physics_process(false); cam.set_process(false)
	for i in 10:
		var m: Prey = h.members[i]; var p := Vector2(-9.0 + (i % 5) * 4.2, -4.0 + int(i / 5.0) * 4.5); m.position = g3(p); m.heading = -PI / 2; m.rotation.y = m.heading; m.rig.graze = 0.0; m.rig.speed = 0.0; m.rig.reset_pose()
	for j in 90: for m in h.members: m.rig.update_rig(1.0 / 60.0)
	await frames(3); look(Vector3(0, 4.2, 14.5), Vector3(-0.4, 0.4, -1.0), 48); await snap("cow_all"); var a := h.members[5]; var p := a.position
	look(p + Vector3(0.3, 1.0, 4.4), p + Vector3(0.1, 0.75, 0), 38); await snap("cow_side"); look(p + Vector3(3.3, 1.2, 1.3), p + Vector3(0.3, 0.85, 0), 38); await snap("cow_front"); look(p + Vector3(-3.2, 1.2, 1.5), p + Vector3(0, 0.8, 0), 38); await snap("cow_back")
	look(p + Vector3(2.5, 1.45, 1.1), p + Vector3(1.0, 1.15, 0), 30); await snap("cow_head"); a = h.members[9]; p = a.position; look(p + Vector3(2.6, 1.3, 2.6), p + Vector3(0.2, 0.8, 0), 38); await snap("cow_b")
	for m in h.members: m.rig.graze = 1.0; if m.get_index() % 2: m.rig.graze = 0.0; m.rig.lie = 1.0
	for j in 200: for m in h.members: m.rig.update_rig(1.0 / 60.0)
	await frames(2); look(Vector3(-4, 1.8, 8.0), Vector3(-2.4, 0.4, -1.0), 48); await snap("cow_rest")
	a = h.members[5]; for v: float in [1.2, 8.5]:
		a.position = g3(Vector2(-8, 12)); a.rig.graze = 0.0; a.rig.lie = 0.0; a.rig.reset_pose()
		for i in 100: a.position += Vector3(v / 60.0, 0, 0); a.position.y = world.ground(a.position.x, a.position.z); a.rig.speed = v; a.rig.update_rig(1.0 / 60.0)
		for k in 3:
			await frames(1); look(a.position + Vector3(0, 0.9, 5.2), a.position + Vector3(0, 0.7, 0), 38); await snap("cow_go%d_%d" % [int(v), k])
			for i in int(26.0 / v) + 3: a.position += Vector3(v / 60.0, 0, 0); a.position.y = world.ground(a.position.x, a.position.z); a.rig.update_rig(1.0 / 60.0)

var hs: Homestead
func raise(real := true) -> void:
	var c := Homestead.site(world, Vector2(330, -330), 170.0); hs = Homestead.new(); hs.world = world; hs.centre = c; var best := INF
	for i in 24:
		var g := c + Vector2.from_angle(i * TAU / 24.0) * 185.0; var b := 0.0
		for o in world.obstacles: if Vector2(o.x, o.y).distance_to(g) < 25.0: b += 1.0
		if Savanna.pool_dist(g) < 60.0 or world.river(g.x, g.y) < 40.0 or not Savanna.inside(g, 100.0): b += 100.0
		if b < best: best = b; hs.graze = g
	if not real: return
	add_child(hs); var t := Time.get_ticks_usec(); await hs.build(); print("site ", c, " graze ", hs.graze, " built in ", (Time.get_ticks_usec() - t) / 1000.0, " ms, houses ", hs.houses.size())
func at(a: float, r: float, up: float) -> Vector3: return g3(hs.centre + Vector2.from_angle(hs._main + a) * r, up)
func grass_in(p: Vector2) -> void: put(p); world.lion = lion; for i in 5: world._process(0.016); await get_tree().process_frame
func place() -> void:
	await raise(); hs.close(0.0); hs.burn(day.hour); grass_in(hs.centre + Vector2.from_angle(hs._main) * 16.0); lion.visible = false; await frames(60)
	look(at(0.35, 78, 17), at(0, 0, 0), 46); await snap("pl_air"); look(at(0.12, 62, 1.7), at(0.0, 20, 1.5), 50); await snap("pl_gate"); look(at(0.25, 17, 1.7), at(1.0, 34, 1.0), 55); await snap("pl_in")
	var h: Dictionary = hs.houses[1]; var b := Basis(Vector3.UP, h.yaw); var o := g3(h.at); look(o + b * Vector3(4.2, 1.6, 6.5), o + b * Vector3(0, 0.8, 0.6), 45); await snap("pl_house"); look(o + b * Vector3(-3.4, 1.3, 4.4), o + b * Vector3(-1.4, 0.7, 1.4), 45); await snap("pl_door")
	look(at(0.75, 41.5, 1.5), at(0.85, 36, 0.9), 45); await snap("pl_thorn"); look(at(-1.05, 26, 1.6), at(-1.05, 16, 0.6), 50); await snap("pl_fire"); look(at(0.4, 330, 34), at(0, 0, 2), 20); await snap("pl_far"); look(at(3.35, 44, 1.6), at(3.35, 36, 0.7), 45); await snap("pl_weak")
	hs.close(1.0); look(at(0.05, 50, 1.7), at(0.0, 36, 1.0), 50); await snap("pl_shut")
	day.hour = 20.3; day.apply(); hs.burn(20.3); hs.flicker(); day._eyes = 1.0; await frames(30); hs.flicker(); look(at(-0.6, 27, 1.7), at(-1.5, 22, 0.8), 55); await snap("pl_night"); look(at(-0.6, 62, 9), at(0, 0, 0), 50); await snap("pl_night2")
	var tr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME); print("prims ", tr)

var vil: Village; var cattle: Cattle
func settle(hour: float) -> void:
	day.hour = hour; day.apply(); await raise(false); var c := hs.centre; var g := hs.graze; hs.free();
	cattle = herd_of(14, c); vil = Village.new(); vil.world = world; vil.lion = lion; vil.lions.append(lion); vil.day = day; vil.centre = c; vil.graze = g; vil.note.connect(func(t: String) -> void: print("   NOTE ", t, " at ", snappedf(clock, 0.1))); add_child(vil); var t := Time.get_ticks_usec(); vil.herd = cattle; await vil.build(); print("village built in ", (Time.get_ticks_usec() - t) / 1000.0, " ms"); hs = vil.home
var clock := 0.0
func far_put(a: float, r: float) -> void: var p := hs.centre + Vector2.from_angle(hs._main + a) * r; put(p); cam.global_position = g3(p, 3.0); cam.look_at(g3(hs.centre, 1.0))
## headless, --fixed-fps 60: a whole day from first light; tells who gets stuck and whether the cattle keep to their trail
func daily() -> void:
	await settle(5.6); lion.cub = true; day.frozen = false; far_put(2.6, 75.0); var next := 6.0; var t0 := Time.get_ticks_usec(); var fr := 0; var through := 0; var was := {}
	while next < 21.5:
		await get_tree().physics_frame; fr += 1; clock += 1 / 60.0
		if fr % 6 == 0:
			for m in cattle.members:
				var inside := m.p2().distance_to(hs.centre) < hs.rim((m.p2() - hs.centre).angle())
				if was.has(m) and was[m] != inside and m.p2().distance_to(hs.gates[0].at) > 5.0: through += 1; print("  a cow went through the thorns at ", m.p2() - hs.centre, " state ", m.state)
				was[m] = inside
		if day.hour > next:
			next += 0.5; var acts := {}; var lost := 0
			for d in vil.folk: var k: String = ("in" if not d.n.visible else d.act_now); acts[k] = acts.get(k, 0) + 1; lost += int(not d.there and d.n.visible)
			var off := 0.0; for m: Cow in cattle.members: off = maxf(off, m.p2().distance_to(cattle.place_of(m)) if cattle.led else 0.0)
			print("%5.1f h  along %6.1f of %5.1f  led %s home %s  off %4.1f  shut %.1f  folk %s walking %d stuck %.1f" % [day.hour, cattle.along, cattle._long, cattle.led, cattle.at_home(), off, hs.shut, acts, lost, vil.folk.map(func(d: Dictionary) -> float: return d.stuck).max()])
	print("through ", through, "  ms per frame ", (Time.get_ticks_usec() - t0) / 1000.0 / fr)

func report(tag: String) -> void:
	var near := INF; for d in vil.folk: if d.n.visible: near = minf(near, (d.at as Vector2).distance_to(vil._p(lion)))
	print("%-14s %5.1f s  state %d  press %.1f warn %.1f  lion to fence/cattle %.0f  nearest person %.1f  spears flown %d  hits %d  in %d  fleeing %d" % [tag, clock, vil.state, vil._press, vil._warn, vil._off(vil._p(lion)), near, vil.spears._fly.size(), hits, vil.folk.count(vil.folk[0]) * 0 + vil.folk.filter(func(d: Dictionary) -> bool: return not d.n.visible).size(), cattle.members.filter(func(m: Prey) -> bool: return m.state == Prey.FLEE).size()])
var hits := 0
func run_for(secs: float, tag: String, every := 4.0) -> void:
	var left := secs; var n := 0.0
	while left > 0.0:
		await get_tree().physics_frame; left -= 1 / 60.0; clock += 1 / 60.0; n -= 1 / 60.0; cam.global_position = lion.position + Vector3(0, 3, 6); cam.look_at(lion.position + Vector3.UP)
		if n <= 0.0: n = every; report(tag)
func go_to(p: Vector2, how := "") -> void: lion.auto = {x = 0.0, y = -1.0, dir = p}; if how: lion.auto[how] = true
func lion_day() -> void:
	await settle(12.0); lion.hurt.connect(func(h: float) -> void: hits += 1; print("   HIT ", h, " by ", lion.last_foe, " at ", snappedf(clock, 0.1)))
	var g := cattle.centre; var way := (g - hs.centre).normalized(); put(g + way * 100.0, atan2(way.x, way.y)); lion.set_physics_process(false); await run_for(6, "far off"); put(g + way * 62.0, atan2(way.x, way.y)); await run_for(14, "in the open"); put(cattle.centre + way * 24.0, 0.0); await run_for(75, "stays close"); put(cattle.centre + way * 110.0, 0.0); await run_for(20, "gone")
func lion_night() -> void:
	await settle(23.0); lion.hurt.connect(func(h: float) -> void: hits += 1; print("   HIT ", h, " by ", lion.last_foe, " at ", snappedf(clock, 0.1)))
	var w := (hs.weak - hs.centre).normalized(); lion.set_physics_process(false); lion.rig.stalk = 1.0; put(hs.weak + w * 6.0); lion.rig.stalk = 1.0; await run_for(12, "at the weak place"); put(hs.weak - w * 8.0); lion.rig.stalk = 1.0; await run_for(12, "inside, stalking"); put(hs.centre + w * 8.0); lion.rig.stalk = 0.0; await run_for(60, "among the cattle"); put(hs.weak + w * 60.0); await run_for(12, "outside"); put(hs.weak + w * 100.0); await run_for(12, "gone")

func eye(p: Vector2, up: float, to: Vector2, up2: float, fov := 45.0) -> void: look(g3(p, up), g3(to, up2), fov)
func jump_to(h: float) -> void: day.hour = h; day.days += 1.0; day.apply(); vil.forget(); cattle.forget(); await frames(200)
func hours() -> void:
	await settle(6.3); lion.cub = true; lion.visible = false; var c := hs.centre; grass_in(c); await frames(100)
	await jump_to(6.05); eye(c + Vector2.from_angle(hs._main + 0.9) * 16.0, 2.6, c, 0.6, 55); await snap("li_milk")
	await jump_to(7.6); var a := cattle.on_trail(cattle.along + 10.0); put(a + Vector2(20, 0)); lion.visible = false; await frames(60); eye(cattle.on_trail(cattle.along + 34.0) + Vector2(6, 3), 1.7, a, 0.8, 50); await snap("li_trail")
	await jump_to(12.2); var g := cattle.centre; put(g + Vector2(50, 0)); await frames(30); var h: Vector2 = vil.folk[0].at; eye(h + (h - g).normalized().rotated(0.5) * 6.0, 1.6, h.lerp(g, 0.3), 0.8, 50); await snap("li_herder"); eye(g + Vector2(24, 14), 1.8, g, 0.6, 50); await snap("li_graze")
	put(c); await jump_to(13.1); var s := hs.shade; eye(s + (c - s).normalized().rotated(0.7) * 7.5, 1.5, s, 0.6, 50); await snap("li_elders"); var w: Vector2 = vil.folk[13].at; eye(w + (c - w).normalized().rotated(0.4) * 6.0, 1.5, w, 0.6, 50); await snap("li_women")
	await jump_to(17.6); await frames(400); var d := hs.dance; eye(d - (c - d).normalized().rotated(0.45) * 8.0, 1.6, d, 0.9, 50); await snap("li_dance"); await frames(47); await snap("li_dance2")
	await jump_to(19.3); eye(hs.fire + Vector2(5.5, 4), 1.7, hs.fire, 0.6, 50); await snap("li_fire"); await jump_to(23.0); eye(hs.fire + Vector2(8, 6), 2.0, hs.fire, 0.6, 50); await snap("li_night"); eye(c + Vector2.from_angle(hs._main + 0.7) * 15.0, 2.4, c, 0.4, 55); await snap("li_pen")

func timing() -> void:
	var c := Homestead.site(world, Vector2(330, -330), 170.0); var h := Homestead.new(); h.world = world; h.centre = c; h.graze = c + Vector2(-92, 160); add_child(h); var t := Time.get_ticks_usec(); h._r.seed = 71; h._main = (h.graze - c).angle(); h._body = StaticBody3D.new(); h.add_child(h._body)
	for f: Array in [["load", h._load], ["plan", h._plan], ["yard", h._yard], ["houses", h._houses], ["fences", h._fences], ["trees", h._trees], ["gates", h._gates], ["fire", h._fire]]: await (f[1] as Callable).call(); print("  %s %.1f ms" % [f[0], (Time.get_ticks_usec() - t) / 1000.0]); t = Time.get_ticks_usec()
	world.regrow(); print("  regrow %.1f" % ((Time.get_ticks_usec() - t) / 1000.0)); t = Time.get_ticks_usec(); for i in 17: add_child(Person.make("moran", i)); print("  person %.1f" % ((Time.get_ticks_usec() - t) / 1000.0)); t = Time.get_ticks_usec()
	cattle = herd_of(14, c); print("  cattle %.1f" % ((Time.get_ticks_usec() - t) / 1000.0))

func timing2() -> void: await settle(9.0)

func push_at(a: float, r0: float, inward: bool, leap := false, secs := 6.0, sprint := false) -> float:
	var d := Vector2.from_angle(hs._main + a); var p := hs.centre + d * r0; var w := -d if inward else d; put(p, atan2(-w.x, -w.y)); cam.yaw = lion.heading; await frames(4)
	for i in int(secs * 60):
		lion.auto = {x = 0.0, y = -1.0, yaw = atan2(-w.x, -w.y)}
		if sprint: lion.auto.sprint = true
		if leap and i % 40 == 30: lion.auto.jump = true
		await get_tree().physics_frame
	return vil._p(lion).distance_to(hs.centre)
func walls() -> void:
	await settle(23.0); await frames(10); print("shut ", hs.shut)
	for a: float in [3.35, 2.9, 1.5, 0.0]: print("  fence at ", a, " is ", hs.rim(hs._main + a))
	print("weak place, walking in: ends at ", await push_at(3.35, 46.0, true, false, 9.0)); print("fence, leaping at it: ", await push_at(2.9, 46.0, true, true, 7.0)); print("fence, running leap: ", await push_at(1.5, 56.0, true, true, 5.0, true)); print("closed gate, running leap: ", await push_at(0.0, 56.0, true, true, 5.0, true))
	print("pen fence, walking: ", await push_at(3.0, 18.0, true, false, 4.0)); print("pen fence, leaping: ", await push_at(3.0, 20.0, true, true, 4.0, true)); print("out of the pen again: ", await push_at(3.0, 4.0, false, true, 4.0, true)); print("weak place, out: ", await push_at(3.35, 30.0, false))
	day.hour = 12.0; await frames(700); print("open gate, noon, shut ", hs.shut, ": ", await push_at(0.0, 50.0, true, false, 8.0))
func kill() -> void:
	await settle(12.0); await frames(60); lion.hurt.connect(func(h: float) -> void: hits += 1; print("   HIT ", snappedf(h, 0.01), " at ", snappedf(clock, 0.1))); var m := cattle.members[3]
	for q in cattle.members: if not q.young and q != m: q.position.x += 0.0
	lion.lock = m; put(m.p2() - m.fwd() * 2.6, m.heading); lion.lock = m
	for i in 40:
		lion.auto = {x = 0.0, attack = true}; await run_for(0.4, "attack", 3.0); if lion.hunt.state == Hunt.EAT or not m.alive(): break
	print("hunt ", lion.hunt.state, " cow alive ", m.alive(), " kills ", lion.hunt.kills); lion.auto = {x = 0.0, eat = true}; await run_for(45, "eating"); print("wary ", vil.wary, " food ", lion.hunt.food); var way := (vil._p(lion) - hs.centre).normalized()
	for i in 14: lion.auto = {x = 0.0, y = -1.0, sprint = true, yaw = atan2(-way.x, -way.y)}; await run_for(1.0, "leaves", 2.0)
	print("cattle left ", cattle.alive(), " of ", cattle.full)

func cost(n: Node, k := 400) -> float:
	var t := Time.get_ticks_usec(); for i in k: n._physics_process(1 / 60.0)
	return (Time.get_ticks_usec() - t) / 1000.0 / k
func info() -> Array: 
	await frames(8); return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
func perf() -> void:
	await settle(13.0); lion.cub = true; var c := hs.centre; grass_in(c + Vector2(14, 6)); await frames(60); vil.set_physics_process(false); cattle.set_physics_process(false)
	for v: Array in [["in the village, noon", 13.0, c + Vector2(16, 6), c], ["at the gate", 17.4, hs.on(hs._main, 60.0), c], ["with the herd", 13.0, cattle.centre + Vector2(20, 8), cattle.centre], ["300 m away", 13.0, hs.on(hs._main + 2.0, 300.0), c], ["500 m away", 13.0, hs.on(hs._main + 2.0, 640.0), c]]:
		day.hour = v[1]; day.apply(); put(v[2]); vil.forget(); cattle.forget(); vil._physics_process(0.3); cam.global_position = g3(v[2], 2.2); cam.look_at(g3(v[3], 1.0)); await frames(20)
		var a := cost(vil); var b := cost(cattle); vil.visible = true; cattle.visible = true; var x: Array = await info(); vil.visible = false; var y: Array = await info(); cattle.visible = false; var z: Array = await info(); vil.visible = true; cattle.visible = true
		print("%-22s village %.3f ms, herd %.3f ms per step; village %d k triangles %d draws, cattle %d k triangles %d draws (all %d k)" % [v[0], a, b, (x[0] - y[0]) / 1000, x[1] - y[1], (y[0] - z[0]) / 1000, y[1] - z[1], x[0] / 1000])

func stand_off() -> void:
	await settle(15.0); var g := cattle.centre; var way := Vector2(-sin(day.sun.rotation.y), -cos(day.sun.rotation.y)).rotated(1.2); lion.set_physics_process(false); put(g + way * 45.0, atan2(way.x, way.y)); grass_in(g + way * 45.0); lion.heading = atan2(way.x, way.y); lion.rotation.y = lion.heading
	for i in 2100:
		await get_tree().physics_frame
		if i % 20 == 0: put(vil._p(lion).move_toward(g, 0.6) if vil._p(lion).distance_to(g) > 24.0 else vil._p(lion), atan2(way.x, way.y))
	var p := vil._p(lion); print("state ", vil.state, " warn ", vil._warn, " flown ", vil.spears._fly.size()); look(g3(p + way * 5.0 + way.orthogonal() * 1.6, 1.7), g3(p - way * 12.0, 1.0), 50); await snap("so_a"); look(g3(p - way * 24.0 + way.orthogonal() * 5.0, 1.8), g3(p, 0.6), 45); await snap("so_b")
	for s in vil.spears._fly:
		if s.stuck: var o: Vector3 = s.n.global_position; look(o + Vector3(1.6, 0.8, 1.6), o, 45); await snap("so_spear"); break

func hold() -> void:
	day.hour = 10.0; day.apply(); var h := herd_of(3, Vector2(6, 0)); var p := h.members[0]; h.set_physics_process(true); await frames(5); cam.set_process(false)
	for m in h.members: if m != p: m.position += Vector3(0, 0, -60)
	p.speed = 0.0; p.state = Prey.ALERT; p.aware = 0.9; put(p.p2() + Vector2(1.2, 1.0), 0.6); lion.auto = {x = 0.0, attack = true}; await frames(4); lion.auto = {x = 0.0, attack = true}; await frames(34); print("hold ", lion.hunt.state)
	var v := func(o: Vector3) -> void: look(p.position + Basis(Vector3.UP, p.heading) * o, p.position + Vector3.UP * 0.8, 45)
	v.call(Vector3(lion.hunt._side * 4.4, 1.5, 1.2)); await snap("ho_a"); v.call(Vector3(-lion.hunt._side * 4.0, 1.6, -2.4)); await snap("ho_b"); p.life = 0.02
	for i in 90: await frames(1); lion.hunt.grip = 0.8
	await frames(60); v.call(Vector3(lion.hunt._side * 4.2, 1.8, -2.4)); await snap("ho_c"); await frames(200); lion.auto = {x = 0.0, eat = true}; await frames(120); v.call(Vector3(-3.6, 1.8, -2.2)); await snap("ho_d"); print("state ", lion.hunt.state, " food ", lion.hunt.food)

## the lab copy of the real game would add the cattle at the end of its herds; here only what a save does to them is played through
func saved() -> void:
	await settle(13.0); await frames(60); var was := cattle.members.map(func(m: Prey) -> Array: return [m.p2(), m.scale.x]); cattle.forget()
	for m in cattle.members: m.queue_free()
	cattle.members.clear(); cattle.asleep = false; cattle._nap = -1.0
	for a: Array in was.slice(3): cattle._spawn(a[0]); var m: Prey = cattle.members[-1]; m.scale = Vector3.ONE * a[1]; m.sized()
	await frames(120); print("calves ", cattle.members.filter(func(m: Prey) -> bool: return m.young).size(), " with horns ", cattle.members.filter(func(m: Prey) -> bool: return m.young and (m.rig.skel.get_node("Horn").visible or m.rig.skel.get_node("Horn 2").visible)).size(), " alive ", cattle.alive(), " slots ", cattle.members.map(func(m: Cow) -> int: return m.slot))
	var d := vil.to_dict(); vil.from_dict(d); day.days += 90.0; day.hour = 20.0; vil.forget(); cattle.forget(); await frames(30); print("home ", cattle.at_home(), " alive ", cattle.alive(), " village ", d); far_put(1.0, 20.0); day.days += 8.0; await frames(400); print("after a week ", cattle.alive())

func best() -> void:
	await settle(7.3); lion.cub = true; lion.visible = false; var c := hs.centre; var a := hs.on(hs._main, 44.0); put(a + Vector2.from_angle(hs._main + 1.4) * 14.0); lion.visible = false; await jump_to(7.35); day.frozen = false
	while cattle.along + 10.0 * Cattle.GAP < cattle.gate_at + 8.0 and clock < 40.0: await get_tree().physics_frame; clock += 1 / 60.0
	day.frozen = true; var q := cattle.on_trail(cattle.gate_at + 14.0); var w := (q - hs.gates[0].at as Vector2).normalized(); eye(q + w * 13.0 + w.orthogonal() * 7.0, 2.2, q - w * 6.0, 0.4, 50); await snap("be_out")
	await jump_to(23.0); eye(hs.on(hs._main + 0.9, 13.6), 2.9, hs.on(hs._main + 3.6, 4.0), 0.0, 60); await snap("be_pen"); await jump_to(8.6); eye(hs.on(hs._main + 0.5, 27.0), 7.0, hs.on(hs._main - 2.6, 14.0), 0.0, 62); await snap("be_yard"); eye(hs.on(hs._main + 0.35, 78.0), 17.0, c, 0.0, 46); await snap("be_air")
	var h: Dictionary = hs.houses[6]; var b := Basis(Vector3.UP, h.yaw); var o := g3(h.at); look(o + b * Vector3(3.4, 1.7, 7.5), o + b * Vector3(0, 0.7, 0.8), 45); await snap("be_house"); await jump_to(12.4); var g := cattle.centre; eye(g + Vector2(9, 11), 1.6, g, 0.7, 50); await snap("be_graze")

func timing3() -> void:
	for f: String in ["parts.scn", "thorn.png", "mud.png", "mud_relief.png", "thorn.gdshader", "mud.gdshader", "prop.gdshader", "yard.gdshader", "smoke.gdshader", "flame.gdshader"]:
		var t := Time.get_ticks_usec(); var r: Resource = load("res://village/" + f); if r is Shader: var m := ShaderMaterial.new(); m.shader = r; m.get_shader_parameter("x"); r.get_rid()
		print("  ", f, " %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
