extends Node
## Test runner: drives the lion with scripted input, checks paw slip and leg reach, saves screenshots.
## godot --path . -- --shots [name ...]
var L: Lion; var C: LionCamera; var W
var out := ProjectSettings.globalize_path("res://build_tools/out/shot_")
func _ready() -> void:
	var m = get_parent(); L = m.lion; m.hud.visible = false; C = m.cam; W = m.world; C.locked = true; _run()
var _lp := Vector3.ZERO
var _tele := 0
func _physics_process(dt: float) -> void:
	if L == null: return
	var m := L.global_position.distance_to(_lp); _lp = L.global_position; _tele -= 1
	if _tele < 0 and (m > 0.5 or dt > 0.02): print("JUMP %.2f m dt %.4f frame %d lion %s v %s speed %.2f floor %s plat %s" % [m, dt, Engine.get_physics_frames(), L.global_position, L.velocity, L.speed, L.is_on_floor(), L.get_platform_velocity()])
	for b in ["head", "chest", "pelvis", "tail7", "forearm_R", "foot_L"]:
		if _tele < 0 and L.rig._pos[L.rig._id[b]].length() > 3.0 or not L.rig._pos[L.rig._id[b]].is_finite(): print("BONE ", b, " ", L.rig._pos[L.rig._id[b]], " frame ", Engine.get_physics_frames())
func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame
func view(off: Vector3, tgt := Vector3(0, 0.65, 0), fov := 40.0) -> void:
	C.fov = fov; var b := Basis(Vector3.UP, L.heading); C.global_position = L.global_position + b * off; C.look_at(L.global_position + b * tgt)
func snap(n: String) -> void:
	print(n, " lion ", L.global_position, " cam ", C.global_position, " floor ", L.is_on_floor(), " phase ", L.rig.phase, " v ", L.velocity, " f ", Engine.get_physics_frames())
	if DisplayServer.get_name() == "headless": return
	RenderingServer.force_draw(false); RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_png(out + n + ".png")
func place(p := Vector2.ZERO) -> void:
	_tele = 3
	L.global_position = Vector3(p.x, W.height(p.x, p.y) + 0.05, p.y); L.heading = 0.0; L.rotation.y = 0; L.speed = 0; L.velocity = Vector3.ZERO; L.yaw_rate = 0; L.stamina = 1; L.pose = 0; L.rig.reset_pose()
func cycle(n: String, inp: Dictionary, warm: int, off: Vector3, tgt := Vector3(0, 0.62, 0), fov := 36.0) -> void:
	place(); L.auto = inp.duplicate(); await frames(warm)
	var slip := 0.0; var last := []; var worst := 0.0; var ph := 0; var cnt := 0
	var got := 0; var start := L.rig.phase; var acc := 0.0; var prev := start
	for k in 400:
		await get_tree().physics_frame
		for i in 4:
			var f: Dictionary = L.rig._feet[i]; var tip: Vector3 = L.rig.global_transform * L.rig._pos[f.bones[3]]
			if last.size() == 4 and not f.swing and not last[i][1]: slip = maxf(slip, tip.distance_to(last[i][0]))
			if not f.swing: worst = maxf(worst, Vector2(tip.x - f.pos.x, tip.z - f.pos.z).length()); cnt += 1
			if last.size() < 4: last.append([tip, f.swing]) 
			else: last[i] = [tip, f.swing]
		acc += fposmod(L.rig.phase - prev, 1.0); prev = L.rig.phase
		if acc >= got / 6.0: view(off, tgt, fov); await snap("%s_%d" % [n, got]); got += 1
		if got >= 6: break
	print("%-8s v=%.1f m/s gait=%s  max paw slip/frame=%.3f m  worst stance miss=%.3f m" % [n, L.speed, L.rig.gait_name, slip, worst])
func _run() -> void:
	var want := OS.get_cmdline_user_args(); var all := want.size() <= 1
	await frames(30)
	var fwd := {x = 0.0, y = -1.0, yaw = 0.0, look = Vector3(0, 0, -1)}
	if all or want.has("idle"):
		place(); L.auto = {x = 0.0, look = Vector3(0, 0, -1)}; await frames(50)
		view(Vector3(3.6, 0.9, -0.2)); await snap("idle_side"); view(Vector3(1.9, 1.1, -3.1), Vector3(0, 0.7, -0.2)); await snap("idle_34"); view(Vector3(0.25, 1.05, -2.6), Vector3(0, 0.98, -0.9), 26); await snap("idle_face"); view(Vector3(-2.2, 1.7, 2.9)); await snap("idle_back")
		L.set_male(false); await frames(3); view(Vector3(1.9, 1.1, -3.1), Vector3(0, 0.7, -0.2)); await snap("idle_female"); L.set_male(true)
	if all or want.has("walk"): await cycle("walk", fwd, 150, Vector3(4.2, 0.75, 0))
	if all or want.has("trot"): var q := fwd.duplicate(); q.jog = true; await cycle("trot", q, 170, Vector3(4.4, 0.75, 0)); L.jogging = false
	if all or want.has("gallop"): var q := fwd.duplicate(); q.sprint = true; await cycle("gallop", q, 240, Vector3(4.8, 0.8, 0))
	if all or want.has("stalk"): var q := fwd.duplicate(); q.stalk = true; await cycle("stalk", q, 150, Vector3(4.2, 0.75, 0))
	if all or want.has("turn"): await cycle("turn", {x = 0.0, y = -1.0, yaw = 3.0, look = Vector3(0, 0, 1)}, 45, Vector3(1.6, 3.6, 1.6), Vector3(0, 0.5, 0), 46.0)
	if all or want.has("acts"):
		place(); L.auto = {x = 0.0, roar = true, look = Vector3(0, 0, -1)}; await frames(85); view(Vector3(1.0, 1.0, -2.8), Vector3(0, 0.95, -0.8), 34); await snap("roar_a"); view(Vector3(3.0, 1.0, -0.9), Vector3(0, 0.85, -0.6), 40); await snap("roar_b"); await frames(160)
		L.auto = {x = 0.0, rest = true, look = Vector3(0, 0, -1)}; await frames(110); view(Vector3(3.4, 0.9, -0.8)); await snap("sit"); L.auto.rest = true; await frames(130); view(Vector3(3.2, 0.9, -1.2), Vector3(0, 0.4, 0)); await snap("lie"); L.auto = fwd.duplicate(); await frames(90)
		place(); L.auto = {x = 0.0, attack = true, look = Vector3(0, 0, -1)}; await frames(16); view(Vector3(2.6, 1.0, -2.6)); await snap("swipe")
		var q := fwd.duplicate(); q.sprint = true; place(); L.auto = q; await frames(110); L.auto.jump = true
		for i in 4: await frames(9 if i else 12); view(Vector3(5, 0.9, 0), Vector3(0, 0.8, 0)); await snap("jump_%d" % i)
	if all or want.has("play"):
		place(); L.auto = fwd.duplicate(); await frames(90); C.locked = false; C.yaw = 0.45; C.pitch = -0.12; await frames(80); await snap("play"); L.auto.sprint = true; await frames(200); await snap("play_run"); print("fps ", Engine.get_frames_per_second())
	get_tree().quit()
