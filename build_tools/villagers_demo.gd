extends Node3D
## Pictures and checks of the villagers.  godot --audio-driver Dummy --path . --script is not enough: run res://build_tools/villagers_demo.tscn -- out=<dir> [names of shots]
var out := "user://"; var cam := Camera3D.new(); var sun := DirectionalLight3D.new(); var env := Environment.new(); var folk: Array[Person] = []; var moving: Array[Person] = []
func _ready() -> void:
	var want: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4) + "/"
		else: want.append(a)
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.25, 0.42, 0.72); sm.sky_horizon_color = Color(0.68, 0.74, 0.80); sm.ground_bottom_color = Color(0.30, 0.22, 0.14); sm.ground_horizon_color = Color(0.62, 0.58, 0.50); sky.sky_material = sm
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.adjustment_enabled = true; env.adjustment_saturation = 1.22; env.ssao_enabled = true; env.fog_enabled = true; env.fog_density = 0.0016
	var we := WorldEnvironment.new(); we.environment = env; add_child(we); sun.shadow_enabled = true; sun.light_energy = 1.5; sun.light_color = Color(1.0, 0.93, 0.82); sun.rotation_degrees = Vector3(-42, -28, 0); sun.directional_shadow_max_distance = 60.0; add_child(sun)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(800, 800); g.mesh = pm; var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.40, 0.29, 0.18); gm.roughness = 1.0; g.material_override = gm; add_child(g); add_child(cam); cam.current = true
	for n in (want if not want.is_empty() else ["line", "faces"] as Array[String]): await call("shot_" + n)
	get_tree().quit()
func _physics_process(dt: float) -> void:
	for p in moving: p.position += -p.global_basis.z * p.pace * dt
func clear() -> void:
	for p in folk: p.queue_free()
	folk.clear(); moving.clear()
func add(who: String, sd: int, at := Vector3.ZERO, yaw := 0.0, act := "stand", thing := "") -> Person:
	var p := Person.make(who, sd); add_child(p); p.position = at; p.rotation.y = yaw; p.hold(thing); p.act(act, 0.01); folk.append(p); return p
func wait(t: float) -> void: for i in int(t * 60.0): await get_tree().physics_frame
func look(from: Vector3, to: Vector3, fov := 40.0) -> void: cam.fov = fov; cam.position = from; cam.look_at(to)
func snap(n: String) -> void: cam.force_update_transform(); RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_png(out + n + ".png")
func shot_line() -> void:
	var i := 0
	for w in ["moran", "man", "elder", "woman", "old_woman", "girl", "boy"]: add(w, 3 + i, Vector3((i - 3) * 0.95, 0, 0), PI); i += 1
	await wait(1.0); look(Vector3(0, 1.15, 5.8), Vector3(0, 0.9, 0), 44.0); await wait(0.1); await snap("line"); look(Vector3(-5.8, 1.3, -2.4), Vector3(0, 0.9, 0), 44.0); for p in folk: p.rotation.y = PI * 0.75
	look(Vector3(0, 1.3, -5.8), Vector3(0, 0.9, 0), 44.0); await wait(0.1); await snap("back"); clear()
func shot_faces() -> void:
	for w in ["moran", "man", "elder", "woman", "old_woman", "girl"]:
		var p := add(w, 5, Vector3.ZERO, PI + 0.35); await wait(0.5); var y := p._rest[4].y * p._size + 0.02; look(Vector3(0, y + 0.02, 1.35), Vector3(0, y - 0.03, 0), 26.0); await wait(0.1); await snap("face_" + w); clear()
func shot_cycle() -> void: # walking and running seen from the side, six moments each, and how far a standing foot slides
	for q in [["walk", 1.3, "", "man"], ["run", 3.6, "", "moran"], ["herd", 1.1, "stick", "man"], ["walk", 1.1, "", "woman"]]:
		var p := add(q[3], 8, Vector3(0, 0, 0), -PI / 2, q[0], q[2]); p.pace = q[1]; moving = [p]; await wait(1.5); var slip := 0.0; var worst := 0.0; var last := [Vector3.INF, Vector3.INF]; var n := 0; var ph := p._phase; var got := 0.0
		for i in 400:
			await get_tree().physics_frame; got += fposmod(p._phase - ph, 1.0); ph = p._phase
			for k in 2:
				var s := p._side[k]; var toe := p._sk.global_transform * (p._sk.get_bone_global_pose(s.b[14]).origin); if s.stance and last[k] != Vector3.INF and Vector2(toe.x - last[k].x, toe.z - last[k].z).length() < 0.2: worst = maxf(worst, Vector2(toe.x - last[k].x, toe.z - last[k].z).length()); slip += Vector2(toe.x - last[k].x, toe.z - last[k].z).length()
				last[k] = toe if s.stance else Vector3.INF
			if n < 6 and got >= n / 6.0: look(p.position + Vector3(0.1, 1.0, 3.4), p.position + Vector3(0.1, 0.92, 0), 38.0); await snap("%s_%s_%d" % [q[0], q[3], n]); n += 1
			if n == 6 and got > 2.0: break
		print("%s %s %.1f m/s: ball of a standing foot moves at most %.1f mm in a tick" % [q[3], q[0], q[1], worst * 1000.0]); clear()
func shot_jump() -> void:
	var p := add("moran", 5, Vector3.ZERO, PI - 0.5, "jump", "stick"); await wait(4.0)
	for i in 8:
		while fposmod(p.beat, 1.0) < i / 8.0 or fposmod(p.beat, 1.0) > (i + 1) / 8.0: await get_tree().physics_frame
		look(Vector3(0, 1.1, 4.4), Vector3(0, 1.12, 0), 34.0); await snap("jump_%d" % i)
	clear()
func shot_acts() -> void:
	for q in [["lean", "man", "stick"], ["talk", "woman", ""], ["sit", "old_woman", ""], ["sit", "elder", "stick"], ["squat", "man", ""], ["shout", "moran", "spear"], ["sway", "woman", ""], ["stand", "moran", "spear"], ["stand", "girl", "calabash"], ["point", "man", "stick"], ["wave", "boy", ""], ["listen", "elder", "stick"]]:
		add(q[1], 11, Vector3.ZERO, PI - 0.45, q[0], q[2]); await wait(1.6); look(Vector3(0, 1.15, 4.2), Vector3(0, 0.95, 0), 34.0); await wait(0.1); await snap("act_%s_%s" % [q[0], q[1]]); clear()
func shot_throw() -> void:
	var p := add("moran", 5, Vector3.ZERO, -PI / 2, "stand", "spear"); p.released.connect(func(t: Transform3D) -> void: print("released at ", t.origin, " towards ", -t.basis.z)); await wait(1.0); p.act("throw", 0.15); look(Vector3(0.2, 1.1, 4.6), Vector3(0.2, 1.05, 0), 36.0)
	for i in 8: await wait(0.12); await snap("throw_%d" % i)
	clear()
func shot_far() -> void:
	for i in 7: add(["moran", "man", "elder", "woman", "old_woman", "girl", "boy"][i], 20 + i, Vector3((i - 3) * 1.1, 0, 0), PI, "walk" if i == 1 else "stand"); 
	for d in [10.0, 40.0, 75.0]: look(Vector3(0, 1.6, d), Vector3(0, 0.95, 0), 40.0 if d < 20 else 14.0); await wait(0.4); await snap("far_%d" % int(d))
	clear()
func shot_dance() -> void:
	for i in 11: add("moran" if i < 7 else "woman", 40 + i, Vector3(cos(i * 0.30 - 0.2) * -3.4, 0, -sin(i * 0.30 - 0.2) * 2.6 - 0.5), PI + (i - 5) * -0.16, "sway")
	add("moran", 5, Vector3(-0.6, 0, 0.4), PI - 0.3, "jump", "stick"); add("moran", 9, Vector3(0.7, 0, 0.6), PI + 0.3, "jump", "rungu"); await wait(4.0)
	while absf(fposmod(folk[-1].beat, 1.0) - 0.64) > 0.03: await get_tree().physics_frame
	look(Vector3(0.6, 1.5, 7.6), Vector3(0, 1.15, 0), 44.0); await snap("dance"); sun.light_energy = 0.12; sun.light_color = Color(0.6, 0.7, 1.0); env.background_energy_multiplier = 0.03; env.ambient_light_energy = 0.05; var f := OmniLight3D.new(); f.light_color = Color(1.0, 0.55, 0.22); f.light_energy = 5.0; f.omni_range = 12.0; f.position = Vector3(0.2, 0.6, 2.6); f.shadow_enabled = true; add_child(f); await wait(0.6)
	while absf(fposmod(folk[-1].beat, 1.0) - 0.64) > 0.03: await get_tree().physics_frame
	await snap("night"); f.queue_free(); sun.light_energy = 1.5; env.background_energy_multiplier = 1.0; env.ambient_light_energy = 1.0; clear()
func shot_cost() -> void:
	for i in 17: add(["moran", "man", "woman", "elder"][i % 4], i, Vector3((i % 6 - 3) * 1.0, 0, -(i / 6) * 1.2), PI, ["walk", "stand", "sway", "jump", "talk"][i % 5]).pace = 1.2
	look(Vector3(0, 1.5, 9), Vector3(0, 1, 0), 60.0); await wait(1.0); var t := Time.get_ticks_usec()
	for k in 60: for p in folk: p._update(1.0 / 60.0)
	print("script per person and tick: %.3f ms" % ((Time.get_ticks_usec() - t) / 1000.0 / 60.0 / 17.0)); t = Time.get_ticks_usec(); for i in 17: Person.make("moran", 100 + i).free()
	print("make: %.2f ms each; draw calls %d" % [(Time.get_ticks_usec() - t) / 1000.0 / 17.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]); clear()
func shot_parts() -> void: # what goes wrong: rest pose, no face shapes, no relief
	for i in 5:
		var p := add("man", 5, Vector3((i - 2) * 1.0, 0, 0), PI); await wait(0.2); p.set_physics_process(false); p._wear.visible = i == 4
		if i in [0, 2, 3]: p._sk.reset_bone_poses()
		if i in [0, 1, 3]: for k in p._skin.mesh.get_blend_shape_count(): p._skin.set_blend_shape_value(k, 0.0)
		if i == 3: var m := StandardMaterial3D.new(); m.albedo_color = Color(0.5, 0.3, 0.2); p._skin.material_override = m
	look(Vector3(0, 1.15, 5.0), Vector3(0, 0.95, 0), 44.0); await wait(0.1); await snap("parts"); look(Vector3(0, 1.75, 2.2), Vector3(0, 1.62, 0), 50.0); await wait(0.1); await snap("parts_face"); clear()
func shot_mouth() -> void: # one face close, with one shape at a time
	for i in 6:
		var p := add("moran", 5, Vector3.ZERO, PI + 0.35); await wait(0.4); p.set_physics_process(false)
		if i > 0: for k in 8: p._skin.set_blend_shape_value(k, 0.0)
		if i > 1: p._skin.set_blend_shape_value(i - 1, 0.8)
		var y := p._rest[4].y * p._size + 0.02; look(Vector3(0, y + 0.02, 0.8), Vector3(0, y, 0), 24.0); await wait(0.1); await snap("mouth_%d" % i); clear()
