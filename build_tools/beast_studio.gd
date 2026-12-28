extends Node3D
## A plain ground, sun and one animal: every pose and movement of it as pictures in build_tools/out/loadcheck/s_<name>_<n>.jpg
## Run: godot --audio-driver Dummy --path . --resolution 640x400 res://build_tools/beast_studio.tscn -- elephant [close]
var rig: PreyRig; var cam := Camera3D.new(); var nm := "elephant"; var n := 0; var z := 0.0; var dt := 1.0 / 60.0
func _ready() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true); var a := OS.get_cmdline_user_args(); nm = a[0]
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.62, 0.70, 0.78); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.62, 0.68, 0.78); e.environment.ambient_light_energy = 0.55; e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-48, 40, 0); s.light_energy = 1.5; s.light_color = Color(1.0, 0.95, 0.86); s.shadow_enabled = true; add_child(s)
	var g := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(400, 400); g.mesh = p; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.50, 0.42, 0.28); m.roughness = 1.0; g.material_override = m; add_child(g); add_child(cam); cam.fov = 38.0; cam.make_current()
	rig = PreyRig.new(); rig.species = nm; rig.ground = func(_x: float, _z: float) -> float: return 0.0
	add_child(rig)
	var h := rig.skel.get_node_or_null("Horn 2"); if h: h.visible = false
	var side := Vector3(1, 0.12, 0); var front := Vector3(0.75, 0.25, -1.0)
	if "close" in a:
		await run(0.0, 40)
		for v: Vector3 in [Vector3(0.6, 0.1, -1), Vector3(1, 0.1, -0.2), Vector3(0, 0.2, -1), Vector3(-0.8, 0.4, 1)]: await snap(v, 0.62)
		for d: float in [-1.0, 1.0]:
			rig.fall_dir = d; rig.fall = 0.01
			for q in 150: rig.fall = minf(rig.fall + 0.01, 1.0); rig.update_rig(dt)
			for v: Vector3 in [Vector3(-d * 0.5, 0.45, -1), Vector3(d * 0.6, 0.7, -0.4)]: await snap(v, 0.99)
			rig.fall = 0.0; rig.reset_pose()
	else:
		await run(0.0, 60); await snap(side); await snap(front)
		rig.graze = 1.0; for i in 4: await run(0.0, 130); await snap(side)
		rig.graze = 0.0; await run(0.0, 60); rig.alert = 1.0; rig.look_at_point = Vector3(3, 1, -6); await run(0.0, 80); await snap(front); rig.trunk_up = 1.0; await run(0.0, 90); await snap(side); await snap(front)
		if nm == "elephant": rig.trunk_up = 0.0; rig.strike = 0.0; for i in 3: await run(0.0, 26); await snap(side)
		rig.trunk_up = 0.0; rig.alert = 0.0; rig.look_at_point = Vector3.INF
		var go: Array = {elephant = [1.3, 5.5], giraffe = [1.4, 11.0]}.get(nm, [1.2, 10.0])
		for v: float in go:
			await run(v, 150); var turn := 1.0 / maxf(freq(v), 0.1)
			for i in 6: await run(v, int(turn * 60.0 / 6.0)); await snap(side)
		await run(0.0, 50); rig.fall_dir = -1.0
		for i in 5: for q in 20: rig.fall = minf(rig.fall + 0.01, 1.0); rig.update_rig(dt); 
		rig.reset_pose(); rig.fall = 0.0; for i in 3: for q in 40: rig.fall = minf(rig.fall + 1.0 / 115.0, 1.0); rig.update_rig(dt)
		rig.fall = 1.0; for q in 20: rig.update_rig(dt)
		await snap(front)
	print("TEST done ", n); get_tree().quit()
func freq(v: float) -> float: return v / (PreyRig._tab(PreyRig.STRIDE, v / sqrt(rig.size)) * rig.size * rig._step)
func run(v: float, frames: int) -> void:
	for i in frames: rig.speed = v; rig.position.z -= v * dt; rig.update_rig(dt); if i % 30 == 0: await get_tree().process_frame
func snap(d: Vector3, near := 1.0) -> void:
	var tall: float = rig.rest[rig.id.head].y; var c := rig.global_position + Vector3(0, tall * (0.52 if near == 1.0 else 0.3 if near > 0.9 else 0.95), 0.0 if near > 0.9 else rig.rest[rig.id.head].z); cam.global_position = c + d.normalized() * (tall * 1.05 + 5.2) * near * (0.75 if near < 1.0 else 1.0); cam.look_at(c)
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("res://build_tools/out/loadcheck/s_%s_%02d.jpg" % [nm, n], 0.9); n += 1
