extends "res://build_tools/poster_shots.gd"
## Films the shots of the trailer inside the game, silently: godot --audio-driver Dummy --fixed-fps 60 --path . --script res://build_tools/trailer.gd -- <folder> <scene> [more scenes]
## Every shot becomes a film of its own, 1920 x 1080 at 60 pictures a second; build_tools/trailer.py cuts them together. Nothing here is part of the game.
var W := Vector2i(1920, 1080)          # small previews: a scene name "small"
func small() -> void: W = Vector2i(640, 360); V.msaa_3d = Viewport.MSAA_2X
func dark() -> void: M.day.night_eyes = false; M.day._eyes = 0.0; M.day.apply()
var DOF := CameraAttributesPractical.new()
func ready_to_film() -> void:
	V.size = W; V.msaa_3d = Viewport.MSAA_4X; Q.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH, true); RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_CIRCLE)
	root.disable_3d = true; RenderingServer.render_loop_enabled = false
var _ready_done := false; var every := 1          # draw only every second picture: 30 a second
func at3(l: Node3D) -> Vector3: return l.get_global_transform_interpolated().origin if l.is_inside_tree() else l.global_position
func up(p: Vector2, h := 0.0) -> Vector3: return Vector3(p.x, M.world.ground(p.x, p.y) + h, p.y)
func sm(e: float) -> float: return e * e * (3.0 - 2.0 * e)
## Films for secs seconds of film. cam(e, t) gives [camera, looks at, field of view, (sharp up to this distance)]; each(t, dt) moves what has to be moved.
const LEN := {fire_low = 5.4, dawn_walk = 6.0, dawn_low = 3.2, dawn_face = 4.6, stalk_front = 4.6, stalk_back = 3.2, herd_look = 2.8, rhino = 2.7, rival_roar = 2.8, rival_fight = 3.0, kind_0 = 1.2, kind_1 = 1.2, kind_2 = 1.2, kind_3 = 1.2, cub = 3.6, car_front = 2.8, car_back = 2.6, dance = 3.2, air = 5.0, skyline = 3.0, shake = 3.0}      # what the cut needs
func film(n: String, secs: float, cam: Callable, each := Callable(), slow := 1.0) -> void:
	secs = LEN.get(n, secs)
	if OS.has_environment("ONLY") and not n in OS.get_environment("ONLY").split(","): return
	if not _ready_done: ready_to_film(); _ready_done = true
	Engine.time_scale = slow; var pipe := OS.execute_with_pipe("/opt/homebrew/bin/ffmpeg", ["-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % [W.x, W.y], "-r", str(60 / every), "-i", "-", "-c:v", "libx264", "-preset", "veryfast", "-crf", "12", "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-vf", "scale=out_color_matrix=bt709", dir + n + ".mp4"], true)
	var io: FileAccess = pipe.stdio; V.render_target_update_mode = SubViewport.UPDATE_ALWAYS; var warm := 14; var all := int(secs * 60.0)
	for i in all + warm:
		await process_frame
		var t := maxf(i - warm, 0) / 60.0; if each.is_valid(): each.call(t, slow / 60.0)
		var c: Array = cam.call(clampf(t / secs, 0.0, 1.0), t); var p: Vector3 = c[0]; p.y = maxf(p.y, M.world.ground(p.x, p.z) + 0.22)
		Q.fov = c[2]; Q.global_position = p; Q.look_at(c[1]); C.global_position = p; C.look_at(c[1]); C.fov = c[2]
		if c.size() > 3: Q.attributes = DOF; DOF.dof_blur_far_enabled = true; DOF.dof_blur_far_distance = c[3]; DOF.dof_blur_far_transition = float(c[3]) * 1.6; DOF.dof_blur_amount = 0.055 if c.size() < 5 else float(c[4])
		else: Q.attributes = null
		if i >= warm and (i - warm) % every: continue
		RenderingServer.force_draw(false, slow / 60.0 * every)      # drawn by hand: macOS draws no window that others cover
		if i < warm: continue
		var im := V.get_texture().get_image(); if im.get_format() != Image.FORMAT_RGB8: im.convert(Image.FORMAT_RGB8)
		io.store_buffer(im.get_data())
	io.close(); V.render_target_update_mode = SubViewport.UPDATE_DISABLED; Engine.time_scale = 1.0; print("FILM ", n)
	while OS.is_process_running(pipe.pid): await process_frame
func away() -> void: L.auto = {x = 0.0}; L.visible = false
func near_grass(p: Vector2) -> void: M.world.lion = L; put(L, p, L.heading); await frames(60); await grown()
func look_home(p: Vector2, to: Vector2) -> void: C.global_position = up(p, 1.5); C.look_at(up(to, 1.0))

# ---------------------------------------------------------------- night: the fire, and what they hear
func fire() -> void:
	alone(); var H: Village = M.village; light(19.75, 0.0); var o: Vector2 = H.home.fire; var a := (o - H.centre).normalized().rotated(2.0); away(); put(L, o + a * 135.0); look_home(o + a * 9.0, o); H.forget(); M.herds[-1].forget(); await frames(420); dark()
	for d in H.folk: if d.n.visible: print("FOLK ", d.i, " ", d.n.who, " ", d.act_now, " ", ((d.at as Vector2) - o).rotated(-a.angle()).round())
	await film("fire_wide", 6.0, func(e: float, _t: float) -> Array: var q := o + a.rotated(lerpf(-0.10, 0.10, e)) * lerpf(11.5, 8.0, sm(e)); return [up(q, lerpf(1.7, 1.25, e)), up(o, 0.95), 40.0])
	var who: Dictionary = {}; for d in H.folk: if d.n.visible and d.i in [7, 8] and who.is_empty(): who = d
	if who.is_empty(): return
	var n: Node3D = who.n; var f := Vector2(-sin(n.rotation.y), -cos(n.rotation.y)); var low: float = 0.82 if who.act_now == "sit" else 1.62; print("ELDER ", who.act_now, " ", f)
	await film("fire_elder", 6.0, func(e: float, _t: float) -> Array: var q: Vector2 = (who.at as Vector2) + f.rotated(lerpf(0.75, 0.62, e)) * lerpf(2.0, 1.75, sm(e)); return [up(q, low + 0.05), n.global_position + Vector3.UP * low, 27.0, 3.0])
	var g := o - a * 1.0; await film("fire_low", 5.0, func(e: float, _t: float) -> Array: return [up(o + a.rotated(0.7) * lerpf(5.6, 5.0, e), 0.7), up(g, 1.25), 34.0])

# ---------------------------------------------------------------- dawn
func dawn() -> void:
	alone(); king(1, 3.2, 0.3, 0.45); L.pose = 0; light(6.55, 0.0); var cy: float = sun_yaw() + PI; var s: Vector3 = M.day.sun.global_basis.z; var want := asin(s.normalized().y); var at := crest(cy, 26.0, Vector2(0, 0), 700.0, want * 0.7); var fw := Vector2(-sin(cy), -cos(cy)); var rt := Vector2(-fw.y, fw.x)
	put(L, at - rt * 7.6, atan2(-rt.x, -rt.y)); await frames(40); await grown(); L.auto = {x = 0.0, y = -1.0, yaw = atan2(-rt.x, -rt.y)}; await frames(30); var eye := at - fw * 26.0
	await film("dawn_walk", 8.0, func(e: float, _t: float) -> Array: var h := at3(L); return [up(eye + rt * lerpf(-1.5, 1.5, e), 0.55), h.lerp(up(at, 0.9), 0.55) + Vector3.UP * 1.5, lerpf(19.0, 17.0, e)])
	light(6.8, 0.0); cy = sun_yaw() + 0.85; at = open_spot(cy); face(L, at, cy, 0.62, 0.15, 0.06); await frames(110); await grown()
	await film("dawn_face", 6.0, func(e: float, _t: float) -> Array: var h: Vector3 = L.rig.head_position(); return [h + Vector3(sin(cy), 0.02, cos(cy)) * lerpf(3.1, 2.5, sm(e)), h + Vector3(0, -0.10, 0), 24.0, 4.5])
	await film("dawn_low", 5.0, func(e: float, _t: float) -> Array: var h := at3(L); return [h + Vector3(sin(cy + 0.5), 0, cos(cy + 0.5)) * lerpf(6.5, 5.6, e) + Vector3.UP * 0.35, h + Vector3.UP * 0.9, 34.0, 9.0])

# ---------------------------------------------------------------- learning to hunt
func stalk() -> void:
	alone(); king(1, 4.5, 0.3, 0.6); L.pose = 0; light(7.3, 0.0); var h := herd_of("wildebeest"); var b: float = sun_yaw() + 0.9; var d := -Vector2(sin(b), cos(b)); var c := h.centre; var yaw := atan2(-d.x, -d.y)
	var from := c - d * 46.0; var best := -1.0
	for k in 60: var p := c + Vector2.from_angle(k * 0.105) * 44.0; var v := M.world.cover(p.x, p.y) as float - (2.0 if not M.world.is_free(p, 4.0) else 0.0); if v > best: best = v; from = p
	d = (c - from).normalized(); yaw = atan2(-d.x, -d.y); put(L, from, yaw); await frames(50); await grown(); L.auto = {x = 0.0, y = -1.0, yaw = yaw, stalk = true}; await frames(60); print("STALK ", L.speed, " stalk ", L.rig.stalk, " cover ", best)
	await film("stalk_front", 6.0, func(e: float, _t: float) -> Array: var q := at3(L); return [q + Vector3(d.x, 0, d.y).rotated(Vector3.UP, 0.32) * lerpf(4.6, 3.4, e) + Vector3.UP * 0.55, L.rig.head_position() + Vector3.UP * 0.02, 27.0, 5.5])
	await film("stalk_back", 5.0, func(e: float, _t: float) -> Array: var q := at3(L); return [q - Vector3(d.x, 0, d.y).rotated(Vector3.UP, -0.22) * lerpf(4.4, 3.8, e) + Vector3.UP * 1.25, up(c, 1.1), 38.0])
	var m: Prey = h.members[2]; var a := (Vector2(L.position.x, L.position.z) - m.p2()).normalized(); m.rig.alert = 1.0
	for q in h.members: q.state = Prey.GRAZE; q._timer = 6.0
	await film("herd_look", 4.0, func(e: float, _t: float) -> Array: return [up(m.p2() + a.rotated(0.4) * lerpf(9.0, 8.0, e), 1.0), at3(m) + Vector3.UP * 1.1, 24.0, 13.0])
func chase() -> void:
	alone(); L.pose = 0; king(1, 6.0, 0.27, 0.8); light(7.2, 0.0); var cy: float = sun_yaw() + 0.7; var end := open_spot(cy, Vector2(0, 40), 300.0, 120.0, 0.6)
	var h := herd_of("wildebeest"); h.set_physics_process(false); var dirn := Vector2(sin(cy), cos(cy)).rotated(0.45); var yaw := atan2(-dirn.x, -dirn.y); var at := end - dirn * 34.0; var ps: Array = h.members.slice(0, 13)
	var spots := [[3.4, -0.75], [5.9, 1.5], [6.9, -2.9], [1.6, -4.4], [8.9, -0.6], [-1.8, -6.4], [3.6, -6.6], [9.8, -4.2], [12.4, 1.8], [12.9, -2.2], [7.2, 4.6], [14.8, -5.6], [10.9, 6.4]]
	for i in h.members.size(): if i >= 13: h.members[i].visible = false; h.members[i].set_physics_process(false)
	for p: Prey in ps: hold(p, at, yaw); p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var beat := [0.0]
	var carry := func(dt: float) -> void:
		var f := Vector2(-sin(L.heading), -cos(L.heading)); var r := Vector2(-f.y, f.x); var z := at3(L); beat[0] += dt
		for i in ps.size():
			var o: Vector2 = Vector2(z.x, z.z) + f * (spots[i][0] + 0.35 * sin(beat[0] * 1.3 + i)) + r * (spots[i][1] + 0.25 * sin(beat[0] * 0.9 + i * 2.0)); ps[i].position = up(o); ps[i].rotation.y = L.heading + sin(i * 2.4) * 0.08; ps[i].heading = ps[i].rotation.y; ps[i].rig.speed = maxf(L.speed, 9.0) + i * 0.13; ps[i].rig.update_rig(dt)
			if fposmod(beat[0] + i * 0.071, 0.30) < dt: call_group("dust", "puff", ps[i].position + Vector3(0, 0.12, 0), 0.9)
	for v in [["chase_side", 0.5, 4.6], ["chase_front", 0.5, 3.6], ["chase_back", 1.0, 3.0]]:
		put(L, at, yaw); L.set_physics_process(true); await grown(); L.speed = 13.0; L.stamina = 1.0; L.auto = {x = 0.0, y = -1.0, yaw = yaw, sprint = true, flat = true}
		for i in 45: await physics_frame; carry.call(1.0 / 60.0)
		var f := Vector3(dirn.x, 0, dirn.y); var r := Vector3(-f.z, 0, f.x)
		await film(v[0], v[2], func(e: float, _t: float) -> Array:
			var z := at3(L)
			if v[0] == "chase_side": return [z + r * lerpf(5.6, 4.4, e) + f * lerpf(-1.2, 2.6, e) + Vector3.UP * 0.75, z + f * lerpf(1.0, 1.9, e) + Vector3.UP * 0.85, 44.0]
			if v[0] == "chase_front": return [z + r * lerpf(2.6, 1.7, e) + f * lerpf(8.6, 7.4, e) * 1.0 + Vector3.UP * 0.6, z + f * 1.2 + Vector3.UP * 0.8, 38.0]
			return [z - f * 4.3 + r * 1.2 + Vector3.UP * 1.5, z + f * 6.0 + Vector3.UP * 0.7, 58.0], func(_t: float, dt: float) -> void: carry.call(dt), v[1])

# ---------------------------------------------------------------- the leap, as it happens in the game
func pounce() -> void:
	alone(); king(1, 6.0, 0.27, 0.8); L.pose = 0; light(16.9, 0.0); seed(11); var h := herd_of("wildebeest"); var b: float = sun_yaw() + 1.2; var d := -Vector2(sin(b), cos(b)); var near: Prey = h.members[0]
	for p in h.members: if p.p2().dot(d) < near.p2().dot(d) and not p.young: near = p
	put(L, near.p2() - d * 17.0, atan2(-d.x, -d.y)); L.set_physics_process(true); await grown(); L.lock = near; L.speed = 12.0; L.stamina = 1.0; F.set_physics_process(false); var R := Vector3(-d.y, 0, d.x); var hit := [-1.0]; var side := [Vector3.ZERO]
	var go := func(t: float, _dt: float) -> void:
		var v: Vector3 = near.position - L.position; var far := v.length(); if L.hunt.state == Hunt.NONE: L.stamina = 1.0; L.auto = {x = 0.0, y = -1.0, sprint = true, flat = true, yaw = atan2(-v.x, -v.z), attack = far < 6.0 and int(t * 60.0) % 20 == 0}
		elif hit[0] < 0.0: hit[0] = t; print("SAY seized at ", snappedf(t, 0.01)); L.auto = {x = 0.0}
		else: L.auto = {x = 0.0, eat = true, attack = int(t * 60.0) % 45 == 0}
	await film("pounce", 7.0, func(e: float, t: float) -> Array:
		var z := at3(L); var g := at3(near); var f := (g - z); f.y = 0.0; f = f.normalized() if f.length() > 1.5 and hit[0] < 0.0 else side[0]; side[0] = f if side[0] == Vector3.ZERO else (side[0] as Vector3).lerp(f, 0.06); f = side[0]; var r := Vector3(-f.z, 0, f.x)
		return [z.lerp(g, 0.5) + r * 5.2 - f * 1.4 + Vector3.UP * 0.95, z.lerp(g, 0.55) + Vector3.UP * 0.85, 46.0], go, 0.6)

# ---------------------------------------------------------------- the giants
func giants() -> void:
	alone(); king(1, 7.0, 0.27, 0.85); L.pose = 0; var h := herd_of("elephant"); h.set_physics_process(false); var big: Array = h.members.filter(func(p: Prey) -> bool: return not p.young); var little: Array = h.members.filter(func(p: Prey) -> bool: return p.young)
	light(6.95, 0.0); var cy: float = sun_yaw() - 0.65; var c := open_spot(cy); var fw := Vector2(-sin(cy), -cos(cy)); var rt := Vector2(-fw.y, fw.x)
	for p: Prey in h.members: p.set_physics_process(false); p.visible = false; p.position.y = -500.0
	var e0 := c + fw * 7.4 + rt * 1.5; stand(L, c + fw * 2.8 - rt * 1.0, atan2(-(fw + rt * 0.5).x, -(fw + rt * 0.5).y), 0, Vector3(fw.x, 0.3, fw.y)); var hd := Vector2(L.position.x, L.position.z)
	hold(big[0], e0, atan2(-(hd - e0).x, -(hd - e0).y) + 0.25); hold(big[1], e0 + fw * 7.0 - rt * 6.0, cy + PI - 0.2); hold(big[2], e0 + fw * 9.0 + rt * 6.5, cy + PI + 0.4); if little.size(): hold(little[0], e0 + fw * 2.0 + rt * 4.0, cy + PI + 0.6)
	var all := [big[0], big[1], big[2]] + little.slice(0, 1); for p: Prey in all: p.rig.alert = 1.0; p.rig.look_at_point = L.global_position + Vector3.UP
	await frames(120); animate(all, 120); await grown()
	await film("elephant", 6.0, func(e: float, _t: float) -> Array: return [up(c - fw * lerpf(1.6, 0.4, sm(e)) + rt * lerpf(0.6, 0.0, e), 0.7), up(e0, 2.0) - Vector3(rt.x, 0, rt.y) * 0.9, 45.0], func(t: float, dt: float) -> void:
		big[0].rig.trunk_up = smoothstep(1.2, 2.0, t) * smoothstep(5.4, 4.6, t); for p: Prey in all: p.rig.update_rig(dt))
	# a rhino, straight at us
	for p: Prey in all: p.visible = false; p.position.y = -500.0
	var rh := herd_of("rhino"); rh.set_physics_process(false); var x: Prey = rh.members[0]; L.visible = false; light(17.0, 0.0); cy = sun_yaw() + 0.6; c = open_spot(cy); fw = Vector2(-sin(cy), -cos(cy)); rt = Vector2(-fw.y, fw.x); put(L, c - fw * 60.0); await frames(30)
	put(L, c + fw * 12.0); hold(x, c + fw * 19.0, cy + PI); x.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; await frames(40); await grown(); var run := [19.0, 0.0]
	await film("rhino", 4.6, func(e: float, _t: float) -> Array: return [up(c + rt * 1.3, 0.6), up(c + fw * maxf(run[0], 1.5), 1.05), 26.0 + 22.0 * sm(e)], func(t: float, dt: float) -> void:
		run[0] -= 11.0 * dt; run[1] += dt; x.position = up(c + fw * float(run[0])); x.rig.speed = 11.0; x.rig.update_rig(dt); if fposmod(run[1], 0.16) < dt: call_group("dust", "puff", x.position + Vector3(0, 0.15, 0), 1.0), 0.6)

# ---------------------------------------------------------------- other lions
func rival() -> void:
	alone(); king(1, 6.0, 0.27, 0.8); L.pose = 0; light(17.35, 0.0); var P: Prides = M.prides; P.next = 999.0; var cy: float = sun_yaw() + 0.8; var c := open_spot(cy, Vector2(0, 40), 260.0); var fw := Vector2(-sin(cy), -cos(cy)); var rt := Vector2(-fw.y, fw.x)
	var foe: Lion = P._spare.pop_back(); foe.process_mode = Node.PROCESS_MODE_INHERIT; foe.visible = true; var g := Genes.wild(1); g.dark = 1.0; g.reach = 0.95; g.fur = 0.6; foe.rig.genes = g; foe.rig.set_age(8.0, true); foe.health = 1.0
	stand(L, c - rt * 4.2, atan2(-rt.x, -rt.y), 0, Vector3(rt.x, 0.02, rt.y)); stand(foe, c + rt * 4.2, atan2(rt.x, rt.y), 0, Vector3(-rt.x, 0.02, -rt.y)); await frames(100); await grown()
	L.auto = {x = 0.0, y = -0.55, yaw = atan2(-rt.x, -rt.y), look = Vector3(rt.x, 0.0, rt.y)}; foe.auto = {x = 0.0, y = -0.55, yaw = atan2(rt.x, rt.y), look = Vector3(-rt.x, 0.0, -rt.y)}
	await film("rival_meet", 4.0, func(e: float, _t: float) -> Array: return [up(c - fw * lerpf(7.6, 6.6, e), 0.75), up(c, 0.85), 40.0], func(t: float, _dt: float) -> void: if t > 2.4: L.rig.snarl = 1.0; foe.rig.snarl = 1.0)
	stand(L, c - rt * 1.6, atan2(-rt.x, -rt.y), 0, Vector3(rt.x, 0.0, rt.y)); stand(foe, c + rt * 1.6, atan2(rt.x, rt.y), 0, Vector3(-rt.x, 0.0, -rt.y)); await frames(20)
	await film("rival_fight", 4.0, func(e: float, _t: float) -> Array: var m := at3(L).lerp(at3(foe), 0.5); var v := Vector3(-fw.x, 0, -fw.y).rotated(Vector3.UP, lerpf(-0.5, 0.5, e)); return [m + v * 4.6 + Vector3.UP * 0.7, m + Vector3.UP * 0.8, 42.0], func(t: float, _dt: float) -> void:
		for q in [[L, foe, 0.2], [foe, L, 0.75]]:
			var v: Vector3 = q[1].position - q[0].position; q[0].auto = {x = 0.0, y = -0.3 if v.length() > 2.1 else 0.0, yaw = atan2(-v.x, -v.z), look = v.normalized()}; q[0].rig.snarl = 1.0; if fposmod(t + float(q[2]), 1.1) < 0.02: q[0].rig.swipe(), 0.6)
	L.visible = false; L.position = up(c + fw * 40.0); stand(foe, c, cy + PI + 0.35, 0, Vector3(-fw.x, 0.05, -fw.y)); await frames(60); foe.rig.roar("roar2")
	await film("rival_roar", 5.0, func(e: float, _t: float) -> Array: var hp: Vector3 = foe.rig.head_position(); return [Vector3(hp.x, 0, hp.z) - Vector3(fw.x, 0, fw.y) * lerpf(2.9, 2.3, e) + Vector3.UP * (M.world.ground(c.x, c.y) + 0.62), up(c - fw * 0.8, 1.0), 34.0, 6.0])

# ---------------------------------------------------------------- your own lion: the same place, four types
func kinds() -> void:
	alone(); L.pose = 0; light(7.6, 0.0); var cy: float = sun_yaw() + 0.55; var c := open_spot(cy); face(L, c, cy, 0.42, 0.25, 0.04); king(1); await frames(100); await grown(); L.set_physics_process(false); var i := 0; for h in M.herds: h.set_physics_process(false); for p: Prey in h.members: p.set_physics_process(false); p.visible = false
	for q in [[1, 1.0, 0.95, 7.0, 0.1], [2, 0.5, 0.7, 6.0, 0.4], [0, 0.8, 0.7, 6.0, 0.3], [3, 0.8, 0.8, 6.5, 0.9]]:
		var g := Genes.wild(q[0]); g.dark = q[1]; g.reach = q[2]; g.gold = q[4]; g.fur = 0.55; g.shade = 0.0; L.rig.genes = g; L.rig.set_age(q[3], true); for k in 30: L.rig.update_rig(1.0 / 60.0); await physics_frame
		await film("kind_%d" % i, 1.6, func(e: float, _t: float) -> Array: var h := up(c, 0.0); return [h + Vector3(sin(cy), 0, cos(cy)) * lerpf(3.3, 3.05, e) + Vector3.UP * 0.85, h + Vector3(sin(cy), 0, cos(cy)) * 0.5 + Vector3.UP * 0.95, 34.0, 5.5], func(_t: float, dt: float) -> void: L.rig.update_rig(dt)); i += 1

# ---------------------------------------------------------------- the family
func pride() -> void:
	alone(); king(1, 6.5, 0.27, 0.85); L.pose = 0; seed(4); light(17.45, 0.0); var cy: float = sun_yaw() + 0.75; var c := open_spot(cy, Vector2(0, 40), 260.0); var fw := Vector2(-sin(cy), -cos(cy)); var rt := Vector2(-fw.y, fw.x); var B := Vector3(-fw.x, 0, -fw.y); var R := Vector3(rt.x, 0, rt.y); var all := family(c, fw); var y := cy + PI
	stand(L, c + rt * 0.9 + fw * 0.7, y + 0.35, 2, B + R * 0.3 + Vector3.UP * 0.1); stand(all[1], c - rt * 1.1 + fw * 0.2, y - 1.1, 2, B - R * 0.1); stand(all[2], c - rt * 0.1 - fw * 1.1, y - 0.5, 1, B + Vector3.UP * 0.35); stand(all[3], c - rt * 1.7 - fw * 1.2, y + 0.9, 0, R + B * 0.3); stand(all[4], c + rt * 0.7 - fw * 1.3, y + 1.3, 1, -R + B * 0.4)
	await frames(260); await grown()
	await film("pride_rest", 6.0, func(e: float, _t: float) -> Array: return [up(c - fw * lerpf(5.7, 4.7, sm(e)) + rt * lerpf(-0.9, 0.5, e), 0.55), up(c, 0.62), 36.0, 9.0], func(t: float, _dt: float) -> void: if t > 2.6: (all[2] as Lion).auto.look = (R + Vector3.UP * 0.5).normalized())
	await film("cub", 5.0, func(e: float, _t: float) -> Array: var h: Vector3 = all[2].rig.head_position(); return [h - Vector3(fw.x, 0, fw.y).rotated(Vector3.UP, 0.25) * lerpf(2.0, 1.65, e) + Vector3.UP * 0.05, h - Vector3.UP * 0.03, 24.0, 2.6])
	var way := (rt + fw * 0.15).normalized(); var yw := atan2(-way.x, -way.y); var off := [[0.0, 0.0, -1.0], [-2.2, 0.9, -1.0], [-1.0, -1.1, -1.0], [-2.7, -0.7, -1.0], [-3.7, 0.2, -1.0]]; c -= way * 5.0; var side := Vector2(-way.y, way.x)
	for i in all.size(): var l: Lion = all[i]; stand(l, c + way * float(off[i][0]) + side * float(off[i][1]), yw, 0, Vector3(way.x, 0, way.y)); l.auto = {x = 0.0, y = -1.0, yaw = yw}
	await frames(40)
	await film("pride_walk", 6.0, func(e: float, _t: float) -> Array: var m := (at3(L) + at3(all[4])) * 0.5; return [m - Vector3(fw.x, 0, fw.y) * lerpf(6.6, 6.0, e) + Vector3(way.x, 0, way.y) * lerpf(2.6, 1.6, e) + Vector3.UP * 0.55, m + Vector3.UP * 0.6, 40.0], func(_t: float, _dt: float) -> void:
		var z := Vector2(L.position.x, L.position.z).dot(way); for i in range(1, all.size()): var l: Lion = all[i]; var lag := z + float(off[i][0]) - Vector2(l.position.x, l.position.z).dot(way); l.auto.y = -clampf(1.0 + lag * 0.8, 0.3, 1.0); l.auto.jog = lag > 0.5)
func night() -> void:
	alone(); king(1, 6.5, 0.27, 0.85); L.pose = 0; seed(4); light(19.6, 0.0); var cy := moon_yaw() + PI; var c := open_spot(cy, Vector2(0, 40), 260.0); var fw := Vector2(-sin(cy), -cos(cy)); var rt := Vector2(-fw.y, fw.x); var all := family(c, fw, 2); M.mate.away(); var G := Vector3(fw.x, 0, fw.y)
	stand(all[2], c + rt * 0.25, cy + 0.1, 0, G); stand(all[3], c - rt * 0.45 - fw * 0.3, cy - 0.2, 1, G); L.visible = false; put(L, c - fw * 40.0)
	var h := herd_of("hyena"); h.set_physics_process(false); var ps: Array = h.members.slice(0, 6); var pl := [[8.0, -2.3], [8.8, 1.7], [10.5, -4.6], [11.0, 4.4], [11.6, 0.1], [13.5, -2.0]]
	for i in ps.size(): var o: Vector2 = c + fw * float(pl[i][0]) + rt * float(pl[i][1]); hold(ps[i], o, cy + PI); ps[i].physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; ps[i].rig.alert = 1.0; ps[i].rig.look_at_point = up(c, 0.4)
	await frames(140); put(L, c); L.visible = false; L.position = up(c - fw * 14.0); await frames(40); await grown(); dark(); fill(up(c - rt * 5.0 + fw * 3.0, 4.5), 0.55, Color(0.55, 0.68, 1.0), 22.0); var gone := [0.0]
	await film("hyenas", 6.0, func(e: float, _t: float) -> Array: return [up(c - fw * lerpf(3.0, 2.4, e) + rt * 0.1, 0.85), up(c + fw * 6.0, 0.55), 44.0], func(_t: float, dt: float) -> void:
		gone[0] += dt; for i in ps.size(): var o: Vector2 = c + fw * (float(pl[i][0]) - 0.85 * float(gone[0])) + rt * float(pl[i][1]); ps[i].position = up(o); ps[i].rig.speed = 0.85; ps[i].rig.update_rig(dt))

# ---------------------------------------------------------------- people
func cars() -> void:
	alone(); king(1, 6.0, 0.27, 0.8); L.pose = 0; light(8.6, 0.0); F.set_physics_process(false); var Vs: Visitors = M.visitors; var c: SafariCar = Vs.cars[0]; c.start(Vs.rings[1], 300); C.global_position = c.position + Vector3.UP * 4.0; await frames(5); c._tired = 1e9; var o := c.middle() - c.fwd() * 20.0; put(L, o); await frames(20)
	var run := func(_t := 0.0, _dt := 0.0) -> void: var v := c.middle() - Vector2(L.position.x, L.position.z); L.stamina = 1.0; L.auto = {x = 0.0, y = -1.0, yaw = atan2(-v.x, -v.y), sprint = true, flat = true}
	for i in 60 * 5: run.call(); C.global_position = L.position + Vector3.UP * 4.0; await physics_frame
	print("SAY gap ", c.middle().distance_to(Vector2(L.position.x, L.position.z)), " car ", c.speed, " lion ", L.speed)
	await film("car_back", 4.5, func(e: float, _t: float) -> Array: var z := at3(L); var w := at3(c) - z; w.y = 0.0; w = w.normalized(); return [z - w * lerpf(4.8, 4.2, e) + w.cross(Vector3.UP) * 1.3 + Vector3.UP * 1.15, z + w * 9.0 + Vector3.UP * 0.7, 56.0], run)
	await film("car_front", 4.5, func(e: float, _t: float) -> Array: var g := c.fwd(); var s := Vector3(g.x, 0, g.y); var z := at3(c); return [z + s * lerpf(4.5, 3.2, e) + s.cross(Vector3.UP) * 6.0 + Vector3.UP * 1.3, z.lerp(at3(L), 0.45) + Vector3.UP * 1.0, 52.0], run)
func dance() -> void:
	alone(); var H: Village = M.village; light(17.5, 0.0); away(); var o: Vector2 = H.home.dance; var way := (o - H.centre).normalized(); put(L, o + way.rotated(2.0) * 140.0); look_home(o + way.rotated(2.0) * 8.0, o); H.forget(); M.herds[-1].forget(); await frames(500)
	await film("dance", 7.0, func(e: float, _t: float) -> Array: var u := -way.rotated(lerpf(-0.30, 0.05, e)); return [up(o + u * lerpf(4.6, 3.9, e), 0.55), up(o, 1.55), 50.0])

# ---------------------------------------------------------------- water, the city, the air, the end
func water() -> void:
	alone(); king(1, 6.0, 0.27, 0.8); L.pose = 0; light(7.9, 0.0); for c in M.crocs: c.set_physics_process(false); c.visible = false
	var q: Vector4 = Savanna.pools[0]; var m := Vector2(q.x, q.y); var s := Vector2(sin(sun_yaw()), cos(sun_yaw())); var way := s.rotated(1.2); var r := 0.0
	while M.world.ground(m.x + way.x * r, m.y + way.y * r) < q.z - 1.38 and r < 40.0: r += 0.2
	put(L, m + way * (r + 9.0), atan2(way.x, way.y)); await frames(100); await grown(); L.auto = {x = -way.x, z = -way.y, sprint = true, flat = true}; L.auto = {x = 0.0, y = -1.0, yaw = atan2(way.x, way.y), sprint = true, flat = true}; await frames(38); var D := Vector3(-way.x, 0, -way.y); var R := Vector3(-D.z, 0, D.x); if R.dot(Vector3(s.x, 0, s.y)) < 0.0: R = -R
	await film("splash", 6.5, func(e: float, _t: float) -> Array: var z := at3(L); return [z + D * lerpf(4.2, 3.4, e) + R * lerpf(2.6, 2.2, e) + Vector3.UP * 0.35, z + D * 0.5 + Vector3.UP * 0.65, 42.0], func(_t: float, _dt: float) -> void: L.stamina = 1.0, 0.4)
	put(L, m + way * (r + 3.0), atan2(-way.x, -way.y) + 0.5); L.auto = {x = 0.0}; Ripples.it._wet[L] = {h = 0.7, a = 1.0, t = 0.0, leg = 0, sent = -1.0, out = 9.0, shook = false, fling = 0.0, part = 0}; await frames(4)
	for i in 200: if L.rig.shaking(): break; await physics_frame
	print("SAY shaking ", L.rig.shaking()); await film("shake", 4.0, func(e: float, _t: float) -> Array: var h: Vector3 = at3(L) + Vector3.UP * 0.9; var f := -L.global_basis.z; return [h + f.rotated(Vector3.UP, 0.55) * lerpf(3.2, 2.9, e) - Vector3.UP * 0.15, h + f * 0.5, 38.0, 6.0], Callable(), 0.4)
func skyline() -> void:
	alone(); king(1, 6.5, 0.27, 0.9); L.pose = 0; light(17.7, 0.0); put(L, Vector2(60, -930), 0.0); L.auto = {x = 0.0}; await frames(150); await grown(); L.auto = {x = 0.0, y = -1.0, yaw = 0.0}; await frames(30)
	await film("skyline", 6.0, func(e: float, _t: float) -> Array: var z := at3(L); return [z + Vector3(lerpf(2.4, 1.4, e), 1.2, 5.6), z + Vector3(0, 1.5, -9.0), 46.0])
func air() -> void:
	alone(); light(7.4, 0.0); away(); var h := herd_of("wildebeest", 1); var o := h.centre; put(L, o + Vector2(70, 0)); Herd.eye = C; Lion.away = true; var b: float = sun_yaw() + 2.2; var d := -Vector2(sin(b), cos(b)); C.global_position = up(o - d * 40.0, 8.0); await frames(120); var E: Environment = M.day.env; var haze := E.fog_density
	for p in h.members: p.state = Prey.FLEE; p.spook(0.0)
	await film("air", 8.0, func(e: float, _t: float) -> Array: var k := e * e; var q := o - d * lerpf(46.0, -20.0, e); E.fog_density = haze * lerpf(1.0, 0.42, k); return [up(q, lerpf(5.0, 95.0, k)), up(o + d * lerpf(6.0, 260.0, sm(e)), lerpf(1.0, 0.0, e)), 58.0])
func roar() -> void:
	alone(); L.pose = 0; light(6.6, 0.0); king(1, 7.0, 0.27, 1.0); var cy: float = sun_yaw() + 0.75; var at := open_spot(cy); face(L, at, cy, 0.36, 0.12, 0.06); await frames(110); await grown(); var hd: Vector3 = L.rig.head_position(); var S := Vector3(sin(cy), 0, cos(cy)); var cam: Vector3 = hd + S * 2.3 - Vector3.UP * 0.32
	fill(cam + Vector3(0, 0.9, 0) + Vector3(cos(cy), 0, -sin(cy)) * 1.4, 0.35, Color(1.0, 0.74, 0.5), 9.0); await frames(2)
	await film("roar", 13.0, func(_e: float, t: float) -> Array: var e := minf(t / 8.0, 1.0); return [hd + S * (lerpf(2.7, 1.95, sm(e)) - maxf(t - 8.0, 0.0) * 0.012) - Vector3.UP * lerpf(0.10, 0.34, e), hd + Vector3(0, -0.10, 0), 34.0, 5.0], func(t: float, _dt: float) -> void: if t > 1.6 and t < 1.63: L.rig._roar = -1.0; L.rig.roar("roar1"), 0.75)
func moon() -> void:
	alone(); L.pose = 0; king(1, 7.0, 0.27, 0.85); seed(4); light(18.95, 0.0); var m: Vector3 = M.day.sky.get_shader_parameter("moon_dir"); var cy := moon_yaw() + PI; var fw := Vector2(-sin(cy), -cos(cy)); var rt := Vector2(-fw.y, fw.x); var far := 34.0; var at := crest(cy, far, Vector2(0, 0), 900.0, moon_up() * 0.72) - rt * 4.0
	var all := family(at, fw); var eye := at - fw * far; var yw := atan2(-rt.x, -rt.y); var off := [1.2, -1.4, -0.2, -2.7, -3.6]
	for i in all.size(): stand(all[i], at + rt * (float(off[i]) - 2.6), yw, 0, Vector3(rt.x, 0, rt.y)); all[i].auto = {x = 0.0, y = -1.0, yaw = yw}
	await frames(140); for i in all.size(): stand(all[i], at + rt * (float(off[i]) - 2.6), yw, 0, Vector3(rt.x, 0, rt.y)); all[i].auto = {x = 0.0, y = -1.0, yaw = yw}
	await grown(); dark(); await frames(20); dark()
	await film("moon", 8.0, func(e: float, _t: float) -> Array: return [up(eye, 0.5), up(at, 0.0) + Vector3.UP * lerpf(2.2, 2.6, e), lerpf(16.0, 14.5, e)], func(_t: float, _dt: float) -> void:
		var z := Vector2(L.position.x, L.position.z).dot(rt); for i in range(1, all.size()): var l: Lion = all[i]; var lag := z + float(off[i]) - float(off[0]) - Vector2(l.position.x, l.position.z).dot(rt); l.auto.y = -clampf(1.0 + lag * 0.8, 0.3, 1.0); l.auto.jog = lag > 0.5)
## The cover of the itch.io page: he roars on a ridge, the rising sun right behind his head, seen through a long lens.
func still_sun() -> void:
	alone(); king(1, 8.0, 0.27, 1.0); L.pose = 0; var far := 30.0; light(6.4, 0.0); var E: Environment = M.day.env
	for at in [Vector2(642, -148)]:
		var hour := 6.0; var best := INF; var sun := Vector3.UP
		for i in 160:
			light(6.05 + i * 0.005, 0.0); var d: Vector3 = (M.day.sky.get_shader_parameter("sun_dir") as Vector3).normalized(); var f2 := Vector2(d.x, d.z).normalized(); var hd := up(at, 1.12) + Vector3(-f2.y, 0, f2.x) * 0.85; var e := hd - d * far; var o := absf(e.y - M.world.ground(e.x, e.z) - 0.4)
			if o < best: best = o; hour = 6.05 + i * 0.005; sun = d
		light(hour, 0.0); var fw := Vector2(sun.x, sun.z).normalized(); var rt := Vector2(-fw.y, fw.x); var R := Vector3(rt.x, 0, rt.y); print("SAY hour ", hour, " off ", best)
		stand(L, at, atan2(-rt.x, -rt.y) + 0.22, 0, (R - Vector3(fw.x, 0, fw.y) * 0.25 + Vector3.UP * 0.2).normalized()); await frames(60); await grown(); await roar_now()
		var h: Vector3 = L.rig.head_position(); var eye := h - sun * far; eye.y = maxf(eye.y, M.world.ground(eye.x, eye.z) + 0.25); E.fog_density *= 0.12; E.glow_intensity *= 0.3
		ss = 2.0; await shot("sun_cover", Vector2i(1260, 1000), eye, h - R * 0.62 - Vector3.UP * 0.60, 6.2); ss = 1.0; await shot("sun_wide", Vector2i(2560, 1440), eye, h - R * 0.5 - Vector3.UP * 0.55, 6.0)
## The end of the trailer: the same picture, alive.
func sun_roar() -> void:
	alone(); king(1, 8.0, 0.27, 1.0); L.pose = 0; var far := 30.0; var at := Vector2(642, -148); light(6.49, 0.0); var E: Environment = M.day.env; var sun: Vector3 = (M.day.sky.get_shader_parameter("sun_dir") as Vector3).normalized(); var fw := Vector2(sun.x, sun.z).normalized(); var rt := Vector2(-fw.y, fw.x); var R := Vector3(rt.x, 0, rt.y)
	stand(L, at, atan2(-rt.x, -rt.y) + 0.22, 0, (R - Vector3(fw.x, 0, fw.y) * 0.25 + Vector3.UP * 0.12).normalized()); await frames(60); await grown(); L.rig.roar("roar1"); L.rig._roar = 0.93; await frames(1); var h: Vector3 = L.rig.head_position(); L.rig.stop_roar(); await frames(60)
	var eye := h - sun * far; eye.y = maxf(eye.y, M.world.ground(eye.x, eye.z) + 0.25); E.fog_density *= 0.12; E.glow_intensity *= 0.3
	await film("sun_roar", 12.7, func(_e: float, _t: float) -> Array: return [eye, h - R * 0.5 - Vector3.UP * 0.55, 6.0], func(t: float, _dt: float) -> void:
		if t > 1.2 and t < 1.23: L.rig._roar = -1.0; L.rig.roar("roar1")
		if t < 4.3 and L.rig._roar > 0.92: L.rig._roar = 0.90 + 0.03 * sin(t * 9.0), 0.7)
