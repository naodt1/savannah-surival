extends SceneTree
## Real shots of the game for the shop page: godot --audio-driver Dummy --path . --script res://build_tools/poster_shots.gd -- <folder> <scene> [more scenes]
## Each picture is drawn into a viewport of its own, so it can be larger than the screen. Nothing here is part of the game.
var M: Node; var L: Lion; var C: LionCamera; var F: Life; var dir := ""; var V: SubViewport; var Q: Camera3D
var ss := 1.0
func _initialize() -> void: go()
func frames(n: int) -> void: for i in n: await physics_frame
func put(l: Lion, at: Vector2, yaw := 0.0, y := INF) -> void:
	l.global_position = Vector3(at.x, (M.world.ground(at.x, at.y) + 0.05) if y == INF else y, at.y); l.heading = yaw; l.rotation.y = yaw; l.speed = 0; l.velocity = Vector3.ZERO; l.stamina = 1; l.rig.reset_pose()
func grown() -> void:            # the grass around him is ready
	for i in 400:
		if M.world._queue.is_empty(): return
		await process_frame
func light(h: float, days := -1.0) -> void:
	M.day.hour = h; if days >= 0.0: M.day.days = days
	M.day.apply()
## One picture. cam and to are places in the world.
func shot(n: String, size: Vector2i, cam: Vector3, to: Vector3, fov := 35.0, roll := 0.0, warm := 3) -> void:
	V.size = Vector2i(Vector2(size) * ss); Q.fov = fov; Q.global_position = cam; Q.look_at(to); Q.rotate_object_local(Vector3.BACK, deg_to_rad(roll)); Q.reset_physics_interpolation()
	C.global_position = cam; C.look_at(to); C.fov = fov
	V.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in warm: await process_frame
	RenderingServer.force_draw(false); V.get_texture().get_image().save_png(dir + n + ".png"); V.render_target_update_mode = SubViewport.UPDATE_DISABLED; print("SHOT ", n, " ", V.size)
## A point beside a lion: x to its right, y up, z behind it.
func by(l: Node3D, o: Vector3) -> Vector3: return l.global_position + Basis(Vector3.UP, l.rotation.y) * o
func go() -> void:
	var a := OS.get_cmdline_user_args(); dir = a[0] + "/"; change_scene_to_file("res://main.tscn")
	while current_scene == null or current_scene.life == null or current_scene.hud == null: await process_frame
	M = current_scene; M.testing = true; AudioServer.set_bus_mute(0, true); await create_timer(1.2).timeout
	for c in M.get_children(): if c is Intro: c.queue_free()
	paused = false; M.screens._busy = false; M.screens._resume(); M.screens._still(false); M.day.frozen = true; L = M.lion; C = M.cam; F = M.life; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Options.v.shadows = 3; Options.v.grass = 2; Options.v.edges = 2; Options.v.tips = false; Options.apply(M); M.hud.visible = false; C.locked = true; C.set_process(false); C.set_physics_process(false)
	V = SubViewport.new(); V.world_3d = root.world_3d; V.msaa_3d = Viewport.MSAA_8X; V.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA; V.mesh_lod_threshold = 0.0; V.positional_shadow_atlas_size = 4096; V.render_target_update_mode = SubViewport.UPDATE_DISABLED; root.add_child(V); Q = Camera3D.new(); Q.near = 0.05; Q.far = 3000.0; V.add_child(Q); Q.current = true
	RenderingServer.directional_shadow_atlas_set_size(8192, true); RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	for q in a.slice(1): if q.begins_with("ss="): ss = float(q.substr(3))      # first of all, wherever it stands
	for q in a.slice(1):
		if q.begins_with("ss="): ss = float(q.substr(3)); continue
		print("SCENE ", q); await call(q)
	quit()
func alone() -> void:            # only him: no family, no prides, nothing walking through the picture
	F.set_physics_process(false); M.mate.away(); M.sister.away(); L.auto = {x = 0.0}
func king(kind := 1, age := 7.0, fur := 0.62, reach := 0.85) -> void:
	F.male = true; F.age = age; F.genes = Genes.plain(); F.genes.merge({kind = [kind, kind], reach = reach, fur = fur, nose = 0.6, eyes = 0.8, build = 0.35}, true); L.scars = []; F.apply()
## Roaring, held at the widest moment.
func roar_now(at := 0.62) -> void:
	L.rig._roar = -1.0; L.rig.roar("roar1")
	var top := 0.0; var best := 0.0
	for i in 60: L.rig._roar = i * 0.05; var e: float = L.rig._roar_env(); if e > top: top = e; best = L.rig._roar
	L.rig._roar = maxf(best - 0.5, 0.0)
	for i in 200:
		await physics_frame
		if L.rig._roar >= best - 0.02 or L.rig._roar < 0.0: break
	print("ROAR at ", L.rig._roar, " env ", L.rig._roar_env()); L.set_physics_process(false)

## Level open ground where nothing tall stands before (short way) or behind (long way) him, seen from bearing cy.
func open_spot(cy: float, mid := Vector2(0, 60), reach := 260.0, back := 120.0, wide := 0.42) -> Vector2:
	var best := mid; var bs := -INF; var away := Vector2(-sin(cy), -cos(cy)); var pts: Array = []
	for t in M.world.trees: var o: Vector3 = t[0].origin; pts.append(Vector2(o.x, o.z))
	var low: Array = get_nodes_in_group("bush_near").map(func(n: Node3D) -> Vector2: return Vector2(n.global_position.x, n.global_position.z)); for o: Vector3 in M.world.obstacles: low.append(Vector2(o.x, o.y))
	var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 900:
		var p := mid + Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * reach; var h: float = M.world.ground(p.x, p.y)
		if Savanna.pool_dist(p) < 25.0 or M.world.river(p.x, p.y) < 14.0 or p.distance_to(Savanna.DEN) < 35.0: continue
		var s: float = -7.0 * M.world.cover(p.x, p.y) - 5.0 * M.world.cover(p.x - away.x * 2.5, p.y - away.y * 2.5); for q in 8: var e := p + Vector2.from_angle(q * TAU / 8.0) * 3.0; s -= absf(M.world.ground(e.x, e.y) - h) * 4.0
		for t in pts:
			var d: Vector2 = t - p; var l := d.length()
			if l < 7.0: s -= 20.0
			var f := d.dot(away)
			if f > 0.0 and l < back and absf(d.angle_to(away)) < wide: s -= 9.0 * (1.0 - l / back) + 0.5
			elif f < 0.0 and l < 12.0: s -= 5.0
		for t in low: if t.distance_squared_to(p) < 90.0: s -= 12.0
		for u in [20.0, 50.0, 100.0]: s -= maxf(M.world.ground(p.x + away.x * u, p.y + away.y * u) - h, 0.0) * 0.35
		if s > bs: bs = s; best = p
	print("NOTE open spot ", best.round(), " score ", snappedf(bs, 0.1)); return best
func sun_yaw() -> float: var s: Vector3 = M.day.sun.global_basis.z; return atan2(s.x, s.z)
## Turns him so that he looks past the camera (bearing cy) by off radians, up by lift.
func face(l: Lion, at: Vector2, cy: float, off: float, turn := 0.2, lift := 0.1) -> void:
	l.set_physics_process(true); put(l, at, cy + PI + off); var g := cy + PI + off - turn; l.auto = {x = 0.0, look = Vector3(-sin(g), lift, -cos(g))}
func herd_of(kind: String, big := 0) -> Herd:
	var l: Array = M.herds.filter(func(h: Herd) -> bool: return h.kind == kind); l.sort_custom(func(x: Herd, y: Herd) -> bool: return x.members.size() > y.members.size()); return l[big]
## Holds a grazer where it is told, with its rig alive.
func hold(p: Prey, at: Vector2, yaw: float) -> void:
	p.set_physics_process(false); p.position = Vector3(at.x, M.world.ground(at.x, at.y), at.y); p.heading = yaw; p.rotation.y = yaw; p.speed = 0.0; p.rig.speed = 0.0; p.rig.graze = 0.0; p.rig.reset_pose(); p.visible = true
func animate(ps: Array, n: int) -> void:
	for i in n: for p: Prey in ps: p.rig.update_rig(1.0 / 60.0)
func bare(p: Vector2) -> float: return M.world.lush(p.x, p.y)
## A crest with nothing but sky behind it, seen from bearing cy.
var TOP: Array = []
func crest(cy: float, back := 13.0, mid := Vector2(0, 0), reach := 520.0, want := -1.0) -> Vector2:
	var fw := Vector2(-sin(cy), -cos(cy)); var best := mid; var bs := -INF; var r := RandomNumberGenerator.new(); r.seed = 7; var pts: Array = []
	for t in M.world.trees: var o: Vector3 = t[0].origin; pts.append(Vector2(o.x, o.z))
	var low: Array = get_nodes_in_group("bush_near").map(func(n: Node3D) -> Vector2: return Vector2(n.global_position.x, n.global_position.z)); for o: Vector3 in M.world.obstacles: low.append(Vector2(o.x, o.y))
	for i in 14000:
		var p := mid + Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * reach
		if Savanna.pool_dist(p) < 20.0 or M.world.river(p.x, p.y) < 12.0: continue
		var h: float = M.world.ground(p.x, p.y); var c := p - fw * back; var ch: float = M.world.ground(c.x, c.y); var s := clampf(h - ch, -2.0, 4.0) * 3.0; var up := -INF
		for u in [6.0, 15.0, 30.0, 60.0, 100.0, 160.0, 240.0]: var e: Vector2 = p + fw * float(u); up = maxf(up, (M.world.ground(e.x, e.y) - ch - 0.6) / (back + u) - (h - ch - 0.6) / back)
		s -= maxf(up + 0.02, 0.0) * 120.0; s -= absf(M.world.ground(p.x + fw.y * 3.0, p.y - fw.x * 3.0) - M.world.ground(p.x - fw.y * 3.0, p.y + fw.x * 3.0)) * 2.0
		if want > 0.0: s = -absf(atan((h - ch - 0.5) / back) - want) * 260.0 - maxf(up + 0.012, 0.0) * 160.0 - 3.0 * M.world.cover(p.x, p.y)
		if s <= bs: continue
		if want > 0.0:
			s -= 9.0 * M.world.cover(c.x, c.y) + 5.0 * M.world.cover(c.x + fw.x * 2.0, c.y + fw.y * 2.0)
			for u in [0.25, 0.45, 0.6, 0.75, 0.88]: var g: Vector2 = c.lerp(p, float(u)); s -= maxf((M.world.ground(g.x, g.y) - ch - 0.5) / (back * u) - (h - ch - 0.5) / back + 0.01, 0.0) * 160.0
			for w in [-3.4, 3.0]: var g: Vector2 = p + Vector2(-fw.y, fw.x) * float(w); s -= absf(M.world.ground(g.x, g.y) - h) * 3.0
			for t in pts: var d: Vector2 = t - c; if d.dot(fw) > back * 0.4 and d.length() < 700.0 and absf(d.angle_to(fw)) < 0.10: s -= 12.0 if absf(d.angle_to(fw)) < 0.045 else 2.5
		for t in low: if t.distance_squared_to(p) < 36.0 or t.distance_squared_to(c) < 30.0 or t.distance_squared_to((p + c) * 0.5) < 25.0: s -= 6.0
		if want > 0.0: TOP.append([s, p])
		if s > bs: bs = s; best = p
	print("NOTE crest ", best.round(), " score ", snappedf(bs, 0.1), " rise ", snappedf(M.world.ground(best.x, best.y) - M.world.ground(best.x - fw.x * back, best.y - fw.y * back), 0.1)); return best
func moon_yaw() -> float: var m: Vector3 = M.day.sky.get_shader_parameter("moon_dir"); return atan2(m.x, m.z)
func family(at: Vector2, fw: Vector2, who := 3) -> Array:
	var rt := Vector2(-fw.y, fw.x); M.mate.revive(Vector3(at.x, M.world.ground(at.x, at.y) + 0.1, at.y)); var she: Lion = M.mate.me; M.mate.set_physics_process(false); she.visible = true; F.her_genes = Genes.plain(); F.her_genes.kind = [1, 1]; F.her_age = 5.0; F.apply(); she.auto = {x = 0.0}; she.hunt.tame = true
	var all: Array = [L, she]
	for i in who:
		var c := F.add_cub([0.42, 0.5, 0.36][i], i != 1, "", Vector3(at.x, M.world.ground(at.x, at.y) + 0.2, at.y), Genes.mix(F.genes, F.her_genes)); c.set_physics_process(false); all.append(c.me)
	return all
func stand(l: Lion, at: Vector2, yaw: float, pose: int, gaze: Vector3) -> void: l.set_physics_process(true); put(l, at, yaw); l.pose = pose; l.auto = {x = 0.0, look = gaze.normalized()}
func moon_up() -> float: var m: Vector3 = M.day.sky.get_shader_parameter("moon_dir"); return asin(m.y)
var FILL: OmniLight3D
func fill(at: Vector3, energy: float, tint: Color, reach := 60.0) -> void:
	if FILL == null: FILL = OmniLight3D.new(); M.add_child(FILL)
	FILL.position = at; FILL.light_energy = energy; FILL.light_color = tint; FILL.omni_range = reach; FILL.omni_attenuation = 0.6; FILL.shadow_enabled = false; FILL.light_specular = 0.3
func ticks(n: int) -> void: for i in n: await physics_frame
func get_tree_dust(ps: Array) -> void: for p: Prey in ps: call_group("dust", "puff", p.position + Vector3(0, 0.1, 0), 0.9)
func f_p1() -> void:
	alone(); L.pose = 0; light(6.55, 0.0); king(1, 7.0, 0.27, 1.0); var cy: float = sun_yaw() + 0.75; var at := open_spot(cy); face(L, at, cy, 0.36, 0.12, 0.10); await frames(110); await grown(); await roar_now()
	var hd: Vector3 = L.rig.head_position(); var cam: Vector3 = hd + Vector3(sin(cy) * 1.9, -0.4, cos(cy) * 1.9); cam.y = maxf(cam.y, M.world.ground(cam.x, cam.z) + 0.35)
	fill(cam + Vector3(0, 0.9, 0) + Vector3(cos(cy), 0, -sin(cy)) * 1.4, 0.35, Color(1.0, 0.74, 0.5), 9.0); await frames(2)
	eyes(cam, 0.5, -0.12); await frames(2)
	await shot("f_p1", Vector2i(600, 900), cam, hd + Vector3(0, -0.12, 0), 34.0)
func f_cover() -> void:
	alone(); L.pose = 0; light(6.6, 0.0); king(1, 7.0, 0.27, 1.0); var cy: float = sun_yaw() + 0.75; var at := open_spot(cy)
	for v in [["roar", 0.34, 1.65, -0.22, -0.17, 31.0], ["calm", 0.05, 1.6, -0.02, -0.12, 32.5]]:
		face(L, at, cy, v[1], 0.08, 0.05 if v[0] == "roar" else 0.0); await frames(110); await grown()
		if v[0] == "roar": await roar_now()
		else: L.set_physics_process(false)
		var hd: Vector3 = L.rig.head_position(); var cam: Vector3 = hd + Vector3(sin(cy) * v[2], v[3], cos(cy) * v[2]); fill(cam + Vector3(0, 0.9, 0) + Vector3(cos(cy), 0, -sin(cy)) * 1.4, 0.35, Color(1.0, 0.74, 0.5), 9.0); await frames(2)
		eyes(cam, 0.5, -0.24 if v[0] == "calm" else -0.12); await frames(2)
		await shot("f_cover_" + v[0], Vector2i(1260, 1000), cam, hd + Vector3(0, v[4], 0), v[5])

## The pride goes home along the ridge under the full moon.
func f_p3() -> void:
	alone(); L.pose = 0; king(1, 7.0, 0.27, 0.85); seed(4); light(18.95, 0.0); var cy := moon_yaw() + PI; var fw := Vector2(-sin(cy), -cos(cy)); var rt := Vector2(-fw.y, fw.x); var far := 34.0; var at := Vector2(318.2, -411.4)
	var eye := at - fw * far; var ey: float = M.world.ground(eye.x, eye.y) + 0.5; light(18.9, 0.0); var m: Vector3 = M.day.sky.get_shader_parameter("moon_dir"); var mx := far * (m.x * rt.x + m.z * rt.y) / (m.x * fw.x + m.z * fw.y); print("NOTE moon sits ", snappedf(mx, 0.01))
	var line := func(side: float) -> Vector2:
		var b := 0.0; var bs := -INF
		for i in 100: var u := -14.0 + i * 0.25; var p: Vector2 = at + fw * u + rt * (side + mx); var a: float = (M.world.ground(p.x, p.y) - ey) / (far + u); if a > bs: bs = a; b = u
		return at + fw * (b - 0.1) + rt * (side + mx)
	var all := family(at, fw); var side := atan2(-rt.x, -rt.y); var R := Vector3(rt.x, 0, rt.y)
	stand(L, line.call(-0.42), side, 0, R + Vector3.UP * 0.14); stand(all[1], line.call(-2.62), side + 0.1, 1, R + Vector3.UP * 0.1)
	stand(all[2], line.call(1.12), side + PI, 1, -R + Vector3.UP * 0.5); stand(all[3], line.call(2.0), side, 1, R); stand(all[4], line.call(-1.72) - fw * 0.8, side, 1, R)
	await frames(200); await grown(); var lp := Vector3(at.x + rt.x * mx, L.global_position.y, at.y + rt.y * mx)
	fill(Vector3(eye.x, ey + 5.0, eye.y) - Vector3(rt.x, 0, rt.y) * 14.0, 1.7, Color(0.55, 0.62, 1.0)); M.day.night_eyes = false; M.day._eyes = 0.0; M.day.apply(); await frames(3)
	await shot("f_p3", Vector2i(600, 900), Vector3(eye.x, ey, eye.y), lp + Vector3.UP * -0.35, 13.6); await shot("f_p3w", Vector2i(960, 540), Vector3(eye.x, ey, eye.y), lp + Vector3.UP * 0.3, 13.0)
## Eye to eye with the mother elephant.
func f_p2() -> void:
	alone(); L.pose = 0; king(1, 7.0, 0.27, 0.85); var h := herd_of("elephant"); h.set_physics_process(false); var k := 0
	var big: Array = h.members.filter(func(p: Prey) -> bool: return not p.young); var small: Array = h.members.filter(func(p: Prey) -> bool: return p.young)
	for q in [[-0.65, 6.8, 1.0, 1.4, 2.6, -0.53, 0.12, 1.0, 6.7, -0.42]]:
		light(q[1], 0.0); var cy: float = sun_yaw() + q[0]; var c := open_spot(cy); var fw := Vector2(-sin(cy), -cos(cy)); var rt := Vector2(-fw.y, fw.x); var F := fw * cos(q[3]) + rt * sin(q[3]); var hd: Vector2 = c + fw * float(q[4]) + rt * float(q[5]); var e: Vector2 = c + fw * 7.2 + rt * float(q[7])
		stand(L, hd - F * 0.95, atan2(-F.x, -F.y), 0, Vector3(F.x, 0.22, F.y)); var d := hd - e
		hold(big[0], e, atan2(-d.x, -d.y) + float(q[6])); big[0].rig.alert = 1.0; big[0].rig.trunk_up = q[2]; big[0].rig.look_at_point = L.global_position + Vector3.UP
		for i in range(1, big.size()): big[i].visible = false; big[i].position.y = -500.0; big[i].set_physics_process(false)
		if small.size(): hold(small[0], c + fw * float(q[8]) + rt * float(q[9]), cy + PI - 0.75); small[0].rig.alert = 1.0
		await frames(130); animate(h.members, 150); await grown(); await roar_now(); var gy: float = M.world.ground(c.x, c.y)
		await shot("f_p2_%d" % k, Vector2i(600, 900), Vector3(c.x, gy + 0.62, c.y), Vector3(c.x, gy + 2.2, c.y) + Vector3(fw.x, 0, fw.y) * 6.0, 54.0); k += 1

# ---------------------------------------------------------------- pages for the shop: 1920 x 1080
func screen(n: String) -> void:            # just what the player sees, with everything drawn on top but passing messages
	var H: Hud = M.hud; Options.v.prompts = false; H.fresh()
	for i in 3: await process_frame
	paused = true
	for c in [H._note_box, H._place, H._place_note, H._rep, H._rep_more]: c.visible = false
	for i in 2: await process_frame
	for c in [H._note_box, H._place, H._place_note, H._rep, H._rep_more]: c.visible = false
	RenderingServer.force_draw(false); var im := root.get_texture().get_image(); im.save_png(dir + n + ".png"); print("SHOT ", n, " ", im.get_size()); paused = false
	for c in [H._note_box, H._place, H._place_note, H._rep, H._rep_more]: c.visible = true
func play(yaw: float, pitch := -0.15, dist := 4.2) -> void:
	C.locked = false; C.set_process(true); C.set_physics_process(true); C.yaw = yaw; C.pitch = pitch; C.dist = dist; C._dist = dist; M.hud.visible = true; C.current = true; F.set_physics_process(true); F.health = 0.95; L.hunt.food = 0.62; L.stamina = 0.85
func s_hunt() -> void:
	king(1, 6.0, 0.27, 0.8); L.pose = 0; var k := 0
	for q in [["wildebeest", 7.3, 1.3], ["wildebeest", 7.3, -1.3], ["buffalo", 16.8, 1.0], ["zebra", 16.8, -1.2]]:
		light(q[1], 0.0); var h := herd_of(q[0]); var b: float = sun_yaw() + q[2]; var d := -Vector2(sin(b), cos(b)); var near: Prey = h.members[0]
		for p in h.members: if p.p2().dot(d) < near.p2().dot(d) and not p.young: near = p
		var from := near.p2() - d * 11.0; put(L, from, atan2(-d.x, -d.y)); L.set_physics_process(true); L.rig.stalk = 1.0; play(atan2(-d.x, -d.y) + 0.16, -0.10, 3.5); await grown(); L.lock = near; L.speed = 11.0; L.auto = {x = 0.0, y = -1.0, sprint = true, yaw = atan2(-d.x, -d.y)}
		for i in 3:
			for n in (34 if i == 0 else 16): var v: Vector3 = near.position - L.position; L.auto.yaw = atan2(-v.x, -v.z); C.yaw = L.auto.yaw + 0.16; await physics_frame
			print("NOTE ", q[0], " gap ", near.position.distance_to(L.position), " speed ", L.speed); await screen("s_hunt_%02d" % k); k += 1
func s_rival() -> void:
	king(1, 6.5, 0.27, 0.9); light(16.9, 0.0); L.pose = 0; var P: Prides = M.prides; var k := 0; L.hunt.food = 0.7
	for name in ["Kusini pride", ""]:
		var p: Pride = null
		for q in P.list: if not q.nomads and q.males() > 0 and (name == "" and q.name != "Kusini pride" or q.name == name): p = q; break
		var c := open_spot(sun_yaw() + 0.5, p.at, 60.0, 60.0); p.at = c; p.goal = c; p.moving = false; p._wait = 300.0; var b := sun_yaw() + 0.5; var from := c + Vector2(sin(b), cos(b)) * 19.0; var v := c - from; put(L, from, atan2(-v.x, -v.y)); L.set_physics_process(true); play(atan2(-v.x, -v.y) + 0.2, -0.08, 3.6); print("NOTE pride ", p.name, " at ", c)
		L.auto = {x = 0.0}; await ticks(150); var foe: Lion = null
		for r in p.bodies: if r.me.male: foe = r.me
		if foe == null: continue
		var cen := Vector2.ZERO; for r in p.bodies: cen += Vector2(r.me.position.x, r.me.position.z) / p.bodies.size()
		for turn in [0.0, 0.7, -0.7]:
			var t := Vector2(foe.position.x, foe.position.z); var away := Vector2(sin(b + turn), cos(b + turn)); put(L, t + away * 7.5, 0.0); var w := t.lerp(cen, 0.35) - Vector2(L.position.x, L.position.z); L.heading = atan2(-w.x, -w.y); L.rotation.y = L.heading; L.auto = {x = 0.0, look = Vector3(w.x, 0.6, w.y).normalized()}
			C.yaw = L.heading + 0.34; C.pitch = -0.06; await ticks(50); C.yaw = L.heading + 0.34; await ticks(20); await grown(); print("NOTE rivals ", p.bodies.size(), " mood ", p.mood); await screen("s_rival_%d" % k); k += 1
var CROCS: Array = []
func s_water() -> void:
	alone(); king(1, 7.0, 0.27, 0.85); L.pose = 0; light(17.3, 0.0); var k := 0; var pool: Vector4 = Savanna.pools[0]
	for q in Savanna.pools: print("NOTE pool ", q)
	for c in M.crocs: if c.position.distance_to(Vector3(pool.x + 40.0, 0, pool.y)) > 0.0: CROCS.append(c)
	for turn in [0.6]:
		var o := Vector2(pool.x, pool.y); var cy: float = sun_yaw() + turn; var fw := Vector2(-sin(cy), -cos(cy)); var rt := Vector2(-fw.y, fw.x); var w := pool.w
		var shore := func(dir2: Vector2, extra: float) -> Vector2: return o + dir2 * (11.0 * w + extra)
		var spots := {elephant = [[0.05, 5.0], [0.32, 3.0], [0.2, 9.0], [0.5, 6.0], [0.62, 10.0]], giraffe = [[-0.42, 7.0], [-0.6, 5.0], [-0.52, 13.0]], zebra = [[-0.18, 1.0], [-0.28, 1.4], [-0.08, 4.0], [-0.36, 3.0]]}
		for kind in spots:
			var h := herd_of(kind); h.set_physics_process(false); for p in h.members: p.set_physics_process(false); p.visible = false
			for i in mini(spots[kind].size(), h.members.size()): var a: float = spots[kind][i][0]; var at: Vector2 = shore.call(fw.rotated(a), spots[kind][i][1]); var i2 := o - at; hold(h.members[i], at, atan2(-i2.x, -i2.y) + sin(i * 2.7) * 0.5); h.members[i].rig.graze = 1.0 if i % 2 else 0.0
			animate(h.members, 90)
		var me: Vector2 = shore.call(-fw.rotated(0.14), 3.6); put(L, me, cy - 0.95); L.set_physics_process(true); L.auto = {x = 0.0, look = Vector3(fw.x, 0.1, fw.y)}; await frames(130); await grown(); var c: Vector2 = me - fw * 7.5 + rt * 1.7
		for q in CROCS: var to: Vector3 = q.global_position - Vector3(c.x, 0, c.y); if absf(Vector2(to.x, to.z).angle_to(fw)) < 0.22 or Vector2(to.x, to.z).angle_to(fw) * Vector2(rt.x, rt.y).angle_to(fw) < 0.0: q.visible = false      # none of them right behind his head
		var gy: float = M.world.ground(c.x, c.y); await shot("s_water_%d" % k, Vector2i(960, 540), Vector3(c.x, maxf(gy, M.world.ground(me.x, me.y)) + 1.5, c.y), Vector3(o.x, pool.z + 0.55, o.y) + Vector3(rt.x, 0, rt.y) * 1.0, 33.0); k += 1
func s_den() -> void:
	alone(); L.pose = 0; king(1, 7.0, 0.27, 0.85); seed(4); light(17.1, 0.0); var o := Savanna.DEN_OUT; var D := Savanna.DEN; var rt := Vector2(o.y, -o.x); var k := 0; var at := D + o * 8.0; var all := family(at, -o); var face_out := atan2(-o.x, -o.y); var O := Vector3(o.x, 0, o.y); var R := Vector3(rt.x, 0, rt.y)
	stand(L, at + rt * 0.9 - o * 0.4, face_out - 0.75, 0, O + R * 0.25 + Vector3.UP * 0.1); stand(all[1], at - rt * 1.2 + o * 0.9, face_out + 1.2, 2, O - R * 0.2)
	stand(all[2], at + rt * 0.25 + o * 1.7, face_out + 0.5, 1, O + Vector3.UP * 0.2); stand(all[3], at - rt * 2.5 + o * 2.0, face_out - 0.9, 0, R + O * 0.4); stand(all[4], at + rt * 1.9 + o * 1.9, face_out + 1.3, 1, -R + O * 0.5)
	await frames(260); await grown(); var gy: float = L.global_position.y; var a3 := Vector3(at.x, gy, at.y)
	for v in [[O * 9.0 - R * 0.6 + Vector3.UP * 1.2, 0.42, 34.0], [O * 9.0 + R * 0.4 + Vector3.UP * 1.1, 0.4, 33.0]]: await shot("s_den_%d" % k, Vector2i(960, 540), a3 + v[0], a3 + Vector3.UP * v[1], v[2]); k += 1

func f_chase() -> void:
	alone(); L.pose = 0; king(1, 7.0, 0.27, 0.8); light(7.2, 0.0); var cy: float = sun_yaw() + 0.7; var end := open_spot(cy, Vector2(0, 40), 300.0, 120.0, 0.6)
	var h := herd_of("wildebeest"); h.set_physics_process(false); var dirn := Vector2(sin(cy), cos(cy)).rotated(0.45); var yaw := atan2(-dirn.x, -dirn.y); var at := end - dirn * 26.0; var ps: Array = h.members.slice(0, 9)
	var spots := [[3.0, -0.75], [5.6, 1.5], [6.6, -2.9], [1.4, -4.4], [8.6, -0.6], [-1.8, -6.4], [3.6, -6.6], [9.8, -4.2], [-5.0, -4.6]]
	for i in h.members.size(): if i >= 9: h.members[i].visible = false; h.members[i].set_physics_process(false)
	var carry := func(dt: float) -> void:
		var f := Vector2(-sin(L.heading), -cos(L.heading)); var r := Vector2(-f.y, f.x)
		for i in ps.size(): var o: Vector2 = Vector2(L.position.x, L.position.z) + f * spots[i][0] + r * spots[i][1]; ps[i].position = Vector3(o.x, M.world.ground(o.x, o.y), o.y); ps[i].rotation.y = L.heading + sin(i * 2.4) * 0.12; ps[i].heading = ps[i].rotation.y; ps[i].rig.speed = maxf(L.speed, 9.0) + i * 0.23; ps[i].rig.update_rig(dt)
	for p: Prey in ps: hold(p, at, yaw)
	put(L, at, yaw); L.set_physics_process(true); await grown(); L.speed = 13.0; L.auto = {x = 0.0, y = -1.0, yaw = yaw, sprint = true}
	for i in 6:
		for n in (95 if i == 0 else 7): await physics_frame; carry.call(1.0 / 60.0)
		print("NOTE chase speed ", snappedf(L.speed, 0.1)); get_tree_dust(ps); await ticks(1); carry.call(1.0 / 60.0)
		paused = true; var f := Vector3(-sin(L.heading), 0, -cos(L.heading)); var r := Vector3(-f.z, 0, f.x); var mid: Vector3 = L.position.lerp(ps[0].position, 0.5); var up := Vector3.UP
		for q in [["b", mid + r * 4.4 + f * 0.9 + up * 0.7, mid + up * 0.8, 50.0, Vector2i(960, 540)]]:
			var cam: Vector3 = q[1]; cam.y = maxf(cam.y, M.world.ground(cam.x, cam.z) + 0.4); await shot("f_chase_%d" % i, q[4], cam, q[2], q[3])
		paused = false

## For a portrait at this size: his eyes meet the lens (target), and a dark lining behind them, where the mane would show through the corners.
var LINING: Array = []
func eyes(target: Vector3, most := 0.5, lift := 0.0) -> void:
	var r: LionRig = L.rig; var d: Dictionary = r._id; var h: Basis = r._bas[d.head]; var to := r.global_transform.affine_inverse() * target
	for m in LINING: m.queue_free()
	LINING.clear(); var gap: float = (r._pos[d.eye_L] - r._pos[d.eye_R]).length(); print("NOTE eyes apart ", snappedf(gap, 0.001))
	for s in ["L", "R"]:
		var p: Vector3 = r._pos[d["eye_" + s]]; var f := (h * Vector3.FORWARD).normalized(); var w := (to - p).normalized(); var a := f.angle_to(w); print("NOTE eye ", s, " turns ", snappedf(a, 0.01))
		if a > 0.001: w = f.slerp(w, minf(a, most) / a).normalized()
		r._child(d["eye_" + s], d.head, Basis(Quaternion(f, w)) * h * Basis(Vector3.RIGHT, lift))
		var m := MeshInstance3D.new(); var b := SphereMesh.new(); b.radius = gap * 0.36; b.height = gap * 0.72; var k := StandardMaterial3D.new(); k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.albedo_color = Color(0.035, 0.014, 0.008); b.material = k; m.mesh = b; r.add_child(m); m.position = p - f * gap * LINE_BACK - (h * Vector3.UP) * gap * 0.12 - (h * Vector3.RIGHT) * gap * 0.10 * (1.0 if s == "R" else -1.0); LINING.append(m)
	r._apply()
var LINE_BACK := 0.42
