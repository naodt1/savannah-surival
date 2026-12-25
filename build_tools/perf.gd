extends Node
## Frame cost at the start position, and what each part contributes (switched off, measured, switched on again). Silent.
var M; var rid: RID
## Timed as forced draws with a read-back, so it is right even when the window is covered (macOS stops drawing covered windows).
func t(n: String) -> void:
	for i in 6: await get_tree().process_frame
	var tex := get_viewport().get_texture(); var d := []; RenderingServer.render_loop_enabled = false
	for i in 14:
		await get_tree().process_frame
		var a := Time.get_ticks_usec(); RenderingServer.force_draw(false); tex.get_image(); var b := Time.get_ticks_usec()
		if i > 2: d.append((b - a) / 1000.0)
	RenderingServer.render_loop_enabled = true; d.sort(); print("PERF %-14s draw %.1f ms (worst %.1f)  prims %dk draws %d" % [n, d[d.size() / 2], d[-1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	M = get_parent(); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); rid = get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true); M.lion.auto = {x = 0.0}
	if "south" in OS.get_cmdline_user_args(): M.lion.global_position = Vector3(20, M.world.ground(20, 400) + 0.2, 400); M.cam._focus = M.lion.global_position; for q in [M.mate, M.sister]: if q: q.me.global_position = M.lion.global_position + Vector3(2, 0.1, 2)
	if "who" in OS.get_cmdline_user_args():                        # one place, standing: which part takes the time between two frames
		M.lion.auto = {x = 0.0}; M.lion.global_position = Vector3(24, M.world.ground(24, 500) + 0.2, 500); M.cam._focus = M.lion.global_position
		for i in 200: await get_tree().process_frame
		var H: Hud = M.hud; var parts := {"all": [], "hud": [H], "small map": [H._dots], "marks": [H._lions], "compass": [H._tape], "world": [M.world], "herds": M.herds, "prides": [M.prides], "cam": [M.cam], "day": [M.day], "all again": []}
		for nm in parts:
			for x in parts[nm]:
				x.process_mode = Node.PROCESS_MODE_DISABLED
				if "visible" in x: x.visible = false
			for i in 20: await get_tree().process_frame
			var a := Time.get_ticks_usec(); var pt := 0.0; for i in 60: await get_tree().process_frame; pt += Performance.get_monitor(Performance.TIME_PROCESS)
			print("WHO without %-10s %.1f ms a frame" % [nm, (Time.get_ticks_usec() - a) / 60000.0], "   step %.1f draw %s" % [Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, DisplayServer.window_can_draw()])
			for x in parts[nm]:
				x.process_mode = Node.PROCESS_MODE_INHERIT
				if "visible" in x: x.visible = true
		get_tree().quit(); return
	if "spot" in OS.get_cmdline_user_args():                       # drawing cost at a place, by kind of thing
		var at := Vector2(24, 500) if "south" in OS.get_cmdline_user_args() else Vector2(-330, -250) if "wood" in OS.get_cmdline_user_args() else Vector2.ZERO
		M.lion.auto = {x = 0.0}; M.lion.global_position = Vector3(at.x, M.world.ground(at.x, at.y) + 0.2, at.y); M.cam._focus = M.lion.global_position; for i in 150: await get_tree().process_frame
		get_tree().paused = true; await t("all")
		for g in ["trees_near", "trees_far", "trees_tiny", "bush_near"]:
			var on := get_tree().get_nodes_in_group(g); for x in on: x.visible = false
			await t("-" + g); for x in on: x.visible = true
		for g in ["trees_near", "bush_near"]:
			var on := get_tree().get_nodes_in_group(g); for x in on: x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			await t("-sh " + g); for x in on: x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for h in M.herds: h.visible = false
		await t("-herds"); for h in M.herds: h.visible = true
		M.day.sun.shadow_enabled = false; await t("-shadow"); M.day.sun.shadow_enabled = true; await t("all again"); get_tree().quit(); return
	if "adapt" in OS.get_cmdline_user_args():                       # real play: what the automatic quality settles on
		M.day.frozen = false; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED); M.lion.auto = {x = 0.0, y = -1.0, yaw = PI if "south" in OS.get_cmdline_user_args() else 0.6, sprint = true}
		for k in 7:
			var a := Time.get_ticks_usec(); var n := 0; var worst := 0.0; var last := a
			while Time.get_ticks_usec() - a < 3000000: await get_tree().process_frame; n += 1; var b := Time.get_ticks_usec(); worst = maxf(worst, (b - last) / 1000.0); last = b
			var aw := 0; var run := 0; for h: Herd in M.herds: if not h.asleep: aw += h.members.size(); for m in h.members: run += int(m.speed > 3.0)
			print("PERF play %2d s: %.0f fps, worst %.0f ms, scale %.2f, msaa %d, drawable %s | step %.1f ms frame %.1f ms gpu %.1f ms, awake %d running %d at %s" % [k * 3 + 3, n / 3.0, worst, M._res, get_viewport().msaa_3d, DisplayServer.window_can_draw(), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(rid), aw, run, M.lion.position.round()])
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build_tools/out/adapt.png")); get_tree().quit(); return
	if "parts" in OS.get_cmdline_user_args():                      # what one animal costs, piece by piece, in microseconds
		await get_tree().create_timer(1.0).timeout
		for state in [Prey.GRAZE, Prey.FLEE]:
			var h: Herd = M.herds[0]; var m: Prey = h.members[0]; var us := _us.bind(state)
			for x in h.members: x.state = state; x.speed = 10.0 if state == Prey.FLEE else 0.0
			m.rig.speed = m.speed; var w2 := Vector2(1, 0.2)
			us.call("rig", func() -> void: m.rig.update_rig(0.016)); us.call("steer", func() -> void: h.steer(m, w2)); us.call("unblock", func() -> void: h.unblock(m, m.p2())); us.call("see", func() -> void: m._see(M.lion)); us.call("ground", func() -> void: M.world.ground(m.position.x, m.position.z)); us.call("move", func() -> void: m._move(0.0, w2, 0.0)); us.call("on_screen", func() -> void: h.on_screen(m.position)); us.call("cam_dist", func() -> void: h.cam_dist(m.position)); us.call("think", func() -> void: m.state = state; m.think(0.0001, h.lions))
		get_tree().quit(); return
	if "think" in OS.get_cmdline_user_args():                       # only what the animals cost to think, at a few places, and which kind costs most
		for at in [Vector2.ZERO, Vector2(150, -100), Vector2(330, -250), Vector2(-330, 200), Vector2(60, 440)]:
			M.lion.global_position = Vector3(at.x, M.world.ground(at.x, at.y) + 0.1, at.y); M.cam._focus = M.lion.global_position; for q in [M.mate, M.sister]: q.me.global_position = M.lion.global_position + Vector3(2, 0.1, 2)
			for i in 150: await get_tree().physics_frame
			var by := {}; var sum := 0.0; var n := 0; var old := 0.0
			for h: Herd in M.herds:
				var w := Time.get_ticks_usec(); for i in 120: h._physics_process(1.0 / 60.0)
				var c := (Time.get_ticks_usec() - w) / 120000.0; sum += c; if M.herds.find(h) < 23: old += c
				by[h.kind] = snappedf(by.get(h.kind, 0.0) + c, 0.01); if not h.asleep: n += h.members.size()
			print("THINK at %s: %.2f ms a step (first 23 herds %.2f), %d animals awake, %s" % [at, sum, old, n, by])
		get_tree().quit(); return
	for i in 150: await get_tree().process_frame
	await t("all")
	var u := Time.get_ticks_usec(); for i in 200: for h in M.herds: h._physics_process(1.0 / 60.0); for m in h.members: m._physics_process(1.0 / 60.0) if m.has_method("_physics_process") else null
	print("PERF herds script %.2f ms a step" % ((Time.get_ticks_usec() - u) / 200000.0))
	var v0 := get_viewport(); v0.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	for k in [0.8, 0.6]: v0.scaling_3d_scale = k; await t("scale %.1f" % k)
	v0.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; v0.scaling_3d_scale = 1.0
	for h in M.herds: h.visible = false; h.set_physics_process(false)
	await t("-herds"); for h in M.herds: h.visible = true; h.set_physics_process(true)
	var fl; for c in M.world.get_children(): if c is Flora: fl = c
	fl.visible = false; await t("-flora"); fl.visible = true
	for k in M.world._cells: M.world._cells[k].visible = false
	await t("-grass"); for k in M.world._cells: M.world._cells[k].visible = true
	M.mate.me.visible = false; await t("-lioness"); M.lion.rig.visible = false; await t("-both lions"); M.lion.rig.visible = true; M.mate.me.visible = true
	M.day.env.background_mode = Environment.BG_COLOR; await t("-sky"); M.day.env.background_mode = Environment.BG_SKY
	M.day.sun.shadow_enabled = false; await t("-shadow"); M.day.sun.shadow_enabled = true
	M.day.env.ssao_enabled = false; await t("-ssao"); M.day.env.ssao_enabled = true
	var v := get_viewport(); var ms := v.msaa_3d; v.msaa_3d = Viewport.MSAA_DISABLED; await t("-msaa"); v.msaa_3d = ms; M.world.visible = false; M.lion.visible = false; for h in M.herds: h.visible = false
	M.mate.me.visible = false; await t("empty"); M.world.visible = true; M.lion.visible = true; M.mate.me.visible = true; for h in M.herds: h.visible = true
	await t("all again"); get_tree().quit()

func _us(n: String, f: Callable, state: int) -> void:
	var w := Time.get_ticks_usec()
	for i in 400: f.call()
	print("PART state %d %-10s %.0f us" % [state, n, (Time.get_ticks_usec() - w) / 400.0])
