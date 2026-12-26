extends Node
## godot --path . -- --hunt poses | sim   (poses: pictures of prey and kill; sim: a scripted hunter, prints the outcomes)
var M; var L: Lion; var C: LionCamera
var out := ProjectSettings.globalize_path("res://build_tools/out/h_")
func _ready() -> void:
	M = get_parent(); L = M.lion; C = M.cam; _run()
func frames(n: int) -> void: for i in n: await get_tree().physics_frame
func snap(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	C.force_update_transform(); await get_tree().process_frame; await get_tree().process_frame; RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_png(out + n + ".png")
func view(p: Vector3, yaw: float, off: Vector3, up := 0.8, fov := 40.0) -> void: C.fov = fov; C.global_position = p + Basis(Vector3.UP, yaw) * off; C.look_at(p + Vector3.UP * up)
func put(at: Vector2, yaw := 0.0) -> void: L.global_position = Vector3(at.x, M.world.ground(at.x, at.y) + 0.05, at.y); L.heading = yaw; L.rotation.y = yaw; L.speed = 0; L.velocity = Vector3.ZERO; L.stamina = 1; L.rig.reset_pose()
func _run() -> void:
	var a := OS.get_cmdline_user_args(); await frames(20)
	if a.has("cost5"): await cost5()
	elif a.has("coats"): await coats()
	elif a.has("faces"): await faces()
	elif a.has("beast"): await beast(a)
	elif a.has("wild"): await wild(a)
	elif a.has("manes"): await manes()
	elif a.has("mini"): await small_map()
	elif a.has("single"): await single(a)
	elif a.has("wind"): await wind_test(a)
	elif a.has("months"): await months_test(a)
	elif a.has("first"): await first_test(a)
	elif a.has("logo"): await logo()
	elif a.has("mixdown"): await mixdown()
	elif a.has("music"): await music_test(a)
	elif a.has("faraway"): await faraway()
	elif a.has("settings"): await settings(a)
	elif a.has("moms"): await moms(a)
	elif a.has("hungry"): await hungry(a)
	elif a.has("grip"): await grip(a)
	elif a.has("motion"): await motion()
	elif a.has("stride"): await stride()
	elif a.has("roles"): await roles(a)
	elif a.has("rivals"): await rivals(a)
	elif a.has("create"): await create_test()
	elif a.has("builds"): await builds_test(a)
	elif a.has("breed"): await breed_test()
	elif a.has("edge"): await edge()
	elif a.has("den"): await den()
	elif a.has("land2"): await land2()
	elif a.has("night"): await night()
	elif a.has("menu"): await menu()
	elif a.has("seated"): await seated()
	elif a.has("breath"): await breath()
	elif a.has("slopes"): await slopes(a)
	elif a.has("hills"): await hills()
	elif a.has("falls"): await falls()
	elif a.has("needs"): await needs(a)
	elif a.has("paws"): await paws()
	elif a.has("lone"): await lone(a)
	elif a.has("order"): await order_test()
	elif a.has("call"): await call_test()
	elif a.has("ages"): await ages()
	elif a.has("ui"): await ui()
	elif a.has("save"): await save()
	elif a.has("family"): await family()
	elif a.has("body"): await body()
	elif a.has("mouth"): await mouth()
	elif a.has("trail"): await trail()
	elif a.has("carry"): await carry(a)
	elif a.has("land"): await land(a)
	elif a.has("clan"): await clan(a)
	elif a.has("croc"): await croc(a)
	elif a.has("birds"): await birds(a)
	elif a.has("clock"): await clock()
	elif a.has("lock"): await lock_test(a)
	elif a.has("voice"): await voice_test()
	elif a.has("mate") and not a.has("cost"): await mate(a)
	elif a.has("poses"): await poses(a)
	elif a.has("charge"): await charge()
	elif a.has("cost"): await cost()
	elif a.has("refill"): await refill()
	elif a.has("hold"): await hold()
	else: await sim(a)
	get_tree().quit()
func poses(a: PackedStringArray) -> void:
	C.locked = true; M.hud.visible = false; L.auto = {x = 0.0}
	var names := ["wildebeest", "buffalo", "zebra", "impala", "warthog", "", "hyena"]; var list := []
	for q in names: if a.has(q) and q != "": list.append(q)
	if list.is_empty(): list = ["wildebeest", "buffalo"]
	for kind in list:
		var h: Herd = M.herds[names.find(kind)]; put(Vector2(0, 0)); var p := h.members[0]
		for m in h.members: m.aware = 0.0; m.state = Prey.GRAZE; m.rig.graze = 1.0; m._timer = 99.0; m._goal = m.p2()
		await frames(130); p = h.members[1] if h.members.size() > 1 else p; view(p.position, p.heading, Vector3(3.4, 1.1, -0.6), 0.6); print(kind, " at ", p.position, " cam ", C.global_position, " graze ", p.rig.graze); C.set_process(false); C.set_physics_process(false); await snap(kind + "_graze")
		view(Vector3(h.centre.x, M.world.ground(h.centre.x, h.centre.y), h.centre.y), 0.4, Vector3(4, 4, 26), 0.5); await frames(5); await snap(kind + "_herd")
		h.set_physics_process(false)
		for g in [["walk", 1.1], ["trot", 3.4], ["run", 10.0 if kind == "buffalo" else 12.0]]:
			p.position = Vector3(0, 0, 40); p.heading = 0.0; p.rotation.y = 0.0; p.rig.graze = 0.0; p.rig.reset_pose(); var next := 0.0; var got := 0; var slip := 0.0; var last := {}
			for i in 600:
				p.position.z -= g[1] / 60.0; p.position.y = M.world.ground(p.position.x, p.position.z); p.rig.speed = g[1]; p.rig.yaw_rate = 0.0; var b := p.rig.phase; p.rig.update_rig(1.0 / 60.0)
				for f in p.rig.hooves:
					var tip: Vector3 = p.rig.global_transform * p.rig.pos[f.b[3]]
					if not f.swing and last.has(f) and i > 60: slip = maxf(slip, tip.distance_to(last[f]))
					if f.swing: last.erase(f)
					else: last[f] = tip
				if i > 70: next += fposmod(p.rig.phase - b, 1.0)
				if i > 70 and next >= got / 4.0: view(p.position, 0.0, Vector3(4.6, 0.9, 0)); await snap("%s_%s%d" % [kind, g[0], got]); got += 1
				if got >= 4: break
				await get_tree().physics_frame
			print("%s %s hoof slip/frame %.3f m" % [kind, g[0], slip])
		h.set_physics_process(true); p.speed = 0.0; p.state = Prey.ALERT; p.aware = 0.9; put(p.p2() + Vector2(1.2, 1.0), 0.6); p.rig.reset_pose(); L.stamina = 1.0
		for m in h.members: if m != p: m.position += Vector3(0, 0, -60)
		L.auto = {x = 0.0, attack = true}; await frames(4); L.auto = {x = 0.0, attack = true}; await frames(34); print("hold state ", L.hunt.state, " grip ", L.hunt.grip)
		view(p.position, p.heading, Vector3(L.hunt._side * 4.4, 1.5, 1.2), 0.9); await snap(kind + "_hold_a"); view(p.position, p.heading, Vector3(L.hunt._side * 1.5, 1.8, -4.4), 0.9); await snap(kind + "_hold_b")
		p.life = 0.02
		for i in 90:
			await frames(1); L.hunt.grip = 0.8
			if i == 40: view(p.position, p.heading, Vector3(L.hunt._side * 4.4, 1.6, -1.6), 0.6); await snap(kind + "_fall")
		await frames(60); view(p.position, p.heading, Vector3(L.hunt._side * 4.2, 1.8, -2.4), 0.4); await snap(kind + "_finish"); await frames(100)
		view(p.position, p.heading, Vector3(1.0, 3.6, -3.6), 0.2); await snap(kind + "_dead"); L.auto = {x = 0.0, eat = true}; await frames(120); print("eat state ", L.hunt.state, " food ", L.hunt.food)
		view(p.position, L.heading, Vector3(3.6, 1.3, 1.2), 0.4); await snap(kind + "_eat"); L.auto = {x = 0.0}; await frames(5)
## A simple hunter: stalk in, sprint, pounce, tap. Prints how each attempt ends.
func sim(a: PackedStringArray) -> void:
	var stalk := not a.has("rush"); var hi := 1 if a.has("b") else 0; var taps := 14 if a.has("lazy") else 24; var wins := 0; C.locked = false
	for n in 6:
		var h: Herd = M.herds[hi]; seed(n * 7 + 1); L.hunt.let_go(); L.hunt.food = 0.6; for m in h.members: if m.alive(): m.state = Prey.GRAZE; m.aware = 0.0; m.breath = 1.0; m.life = 1.0
		var c := h.centre; var from := c + (Vector2.ZERO - c).normalized() * 48.0; put(from, 0.0); L._stagger = 0.0; await frames(3); var t0 := 0; var charge := -1; var res := "timeout"; var gap := 0.0; var seized := false; var goal: Prey = null
		for i in 60 * 75:
			var best: Prey = null; var bd := 1e9
			for m in h.members:
				if m.alive(): var d := m.position.distance_to(L.position) * (0.6 if m == goal else 1.0); if d < bd: bd = d; best = m
			if best == null: break
			goal = best; bd = best.position.distance_to(L.position); var lead := best.position + Vector3(best.fwd().x, 0, best.fwd().y) * best.speed * clampf(bd / 14.0, 0, 1.2); var to := lead - L.position
			if charge < 0 and (best.state >= Prey.FLEE or bd < 11.0 or not stalk): charge = i; gap = bd
			L.auto = {x = 0.0, y = -1.0, yaw = atan2(-to.x, -to.z)}; if charge >= 0: L.auto.sprint = true
			else: L.auto.stalk = true
			if L.hunt.state == Hunt.HOLD:
				if not seized: seized = true; t0 = i; if a.has("pics") and n == 0: await frames(15); await snap("sim_hold")
				if i % taps == 0: L.auto.attack = true
			elif L.hunt.state == Hunt.FINISH: res = "KILL"; wins += 1; break
			elif seized: res = "shaken off"; break
			elif L.hunt.prompt.begins_with("E"): L.auto.attack = true
			if a.has("pics") and n == 0 and charge >= 0 and i == charge + 70: await snap("sim_chase")
			if a.has("pics") and n == 0 and charge < 0 and i == 400: await snap("sim_stalk")
			if charge >= 0 and not seized and (L.winded or i - charge > 60 * 16): res = "outrun"; break
			await get_tree().physics_frame
		print("%s try %d: %s  charge from %.0f m, chase %.1f s" % [h.kind, n, res, gap, ((t0 if t0 else 0) - charge) / 60.0 if t0 else 0.0]); await frames(200 if res == "KILL" else 5)
	print("WINS %d of 6, alive %d, fps %d" % [wins, M.herds[hi].alive(), Engine.get_frames_per_second()])

func charge() -> void:
	var h: Herd = M.herds[1]; var hits := 0
	for n in 4:
		for m in h.members: m.state = Prey.GRAZE; m.aware = 0.0; m.brave = true
		var c: Prey = h.members[n]; put(c.p2() + c.fwd() * 16.0); L.auto = {x = 0.0}; c.aware = 1.2; c.state = Prey.ALERT; c._timer = 0.0; L._stagger = 0.0; var p0 := L.position; var seen := false
		for i in 420:
			await get_tree().physics_frame
			if h.members.any(func(m: Prey) -> bool: return m.state == Prey.CHARGE): seen = true
			if L._stagger > 1.0: hits += 1; await frames(8); await snap("charge_%d" % n); break
		await frames(90); print("charge %d: charged %s, lion moved %.1f m, on floor %s" % [n, seen, L.position.distance_to(p0), L.is_on_floor()])
	print("hits ", hits)
func cost() -> void:
	var hl := [M.herds[0], M.herds[1]]; put(M.herds[0].centre + Vector2(0, 24)); L.auto = {x = 0.0, y = -1.0, yaw = 0.0, sprint = true}
	for h in hl: h.set_physics_process(false)
	var a := 0; var b := 0; var worst := 0; var worst_f := 0; var t := Time.get_ticks_usec(); var t0 := t
	for i in 300:
		await get_tree().physics_frame
		var u := Time.get_ticks_usec(); for h in hl: h._physics_process(1.0 / 60.0)
		var w := Time.get_ticks_usec(); L.rig.update_rig(1.0 / 60.0); a += w - u; b += Time.get_ticks_usec() - w; worst = maxi(worst, w - u)
	print("herds %.2f ms (worst %.2f), lion rig %.2f ms per tick; real %.1f s for 5 s; fps %d" % [a / 300000.0, worst / 1000.0, b / 300000.0, (Time.get_ticks_usec() - t0) / 1e6, Engine.get_frames_per_second()])

func refill() -> void:
	var h: Herd = M.herds[0]; put(Vector2(0, 40)); L.auto = {x = 0.0}; var m := h.members[0]; m.collapse(1.0); await frames(120); print("down ", m.state == Prey.DEAD, " alive ", h.alive())
	m.meat = 0.0; m.dead_for = 41.0; await frames(5); print("carcass cleared ", h.members.size() == h.count - 1); h._respawn = 74.9; await frames(30); print("refilled ", h.alive() == h.count)
func hold() -> void:
	L.auto = {x = 0.0}; C.locked = false; var p: Prey = M.herds[0].members[0]; put(p.p2() + Vector2(1.4, 1.6), 0.6); C.yaw = p.heading + 0.7; await frames(3)
	for i in 6: L.auto = {x = 0.0, attack = true}; await frames(12)
	await snap("sim_hold"); print("holding ", L.hunt.state == Hunt.HOLD)
	for i in 30: L.auto = {x = 0.0, attack = true}; await frames(12)
	await frames(200); L.auto = {x = 0.0, eat = true}; await frames(240); await snap("sim_eat"); print("kills ", L.hunt.kills, " food ", snappedf(L.hunt.food, 0.01))
func mate(a: PackedStringArray) -> void:
	var S: Mate = M.mate; var she := S.me; C.locked = false; S.note.connect(func(t: String) -> void: print("   note: ", t))
	if a.has("keys"):
		L.auto = {}; await frames(5); S.boss.hunt.food = 0.6
		for k in [[KEY_T, "stay"], [KEY_T, "follow"], [KEY_Q, "hunt"], [KEY_T, "call off"], [KEY_Q, "hunt"], [KEY_Q, "go"], [KEY_TAB, "lock"], [KEY_TAB, "unlock"]]:
			for down in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k[0]; e.pressed = down; Input.parse_input_event(e); await frames(4)
			await frames(20); print("key ", k[1], " -> ", S.status(), "  locked ", L.lock != null)
		return
	if a.has("follow"):
		for leg in [["walk", {y = -1.0, yaw = 0.3}, 8], ["stop", {y = 0.0}, 4], ["trot", {y = -1.0, yaw = -0.8, jog = true}, 8], ["gallop", {y = -1.0, yaw = -2.2, sprint = true}, 7], ["stop", {y = 0.0}, 17]]:
			var worst := 0.0; var jump := 0.0; var p := she.position; L.jogging = false; var q: Dictionary = leg[1].duplicate(); q.x = 0.0; L.auto = q; var closest := 99.0
			for i in int(leg[2]) * 60: await get_tree().physics_frame; worst = maxf(worst, she.position.distance_to(L.position)); closest = minf(closest, she.position.distance_to(L.position)); jump = maxf(jump, she.position.distance_to(p)); p = she.position
			print("%s: gap %.1f..%.1f m, now %.1f, her %s %.1f m/s pose %d, max step %.2f" % [leg[0], closest, worst, she.position.distance_to(L.position), she.rig.gait_name, she.speed, she.pose, jump]); C.yaw = L.heading + 0.5; await frames(2); await snap("m_follow_" + leg[0])
		return
	var hi := 1 if a.has("b") else 0; var alone := a.has("alone"); var wins := 0; var both := 0; var n0 := 3; var sd := 3 if a.has("s2") else 0
	for n in n0:
		var h: Herd = M.herds[hi]; seed((n + sd) * 13 + 5); L.hunt.let_go(); she.hunt.let_go(); S._enter(Mate.FOLLOW)
		for m in h.members.duplicate(): if m.down(): h.members.erase(m); m.queue_free()
		for m in h.members: m.state = Prey.GRAZE; m.aware = 0.0; m.breath = 1.0; m.life = 1.0
		var from := h.centre - h.centre.normalized() * 56.0; put(from); she.position = L.position + Vector3(2.5, 0.2, 2); she.stamina = 1.0; she.speed = 0.0; she.rig.reset_pose(); L.auto = {x = 0.0}; L._stagger = 0.0; she._stagger = 0.0
		var v := h.centre - from; C.yaw = atan2(-v.x, -v.y); await frames(20); S.ask(); var res := "timeout"; var ready := -1; var go := -1; var team := false; var who := ""; var goal: Prey = null; var spotted := false
		for i in 60 * 130:
			await get_tree().physics_frame
			if S.mode == Mate.READY and ready < 0: ready = i; if a.has("pics") and n == 0: await snap("m_ready"); 
			if ready < 0 and not spotted:
				for m in h.members: if m.state == Prey.FLEE: print("   FLED: you %.0f m %s, her %.0f m %s %.1f m/s cover %.1f" % [m.position.distance_to(L.position), L.rig.gait_name, m.position.distance_to(she.position), she.rig.gait_name, she.speed, L.rig.stalk]); spotted = true; break
			if S.mode == Mate.FLANK and h.members.any(func(m: Prey) -> bool: return m.state == Prey.FLEE): spotted = true
			if a.has("pics") and n == 0 and i == 500: await snap("m_flank")
			if S.mode == Mate.CHASE and go < 0: go = i
			if a.has("pics") and n == 0 and go > 0 and i == go + 100: await snap("m_chase")
			if L.hunt.state == Hunt.HOLD and she.hunt.state == Hunt.HOLD:
				if not team and a.has("pics"): await frames(25); await snap("m_team%d" % n)
				team = true
			if L.hunt.state == Hunt.FINISH or she.hunt.state == Hunt.FINISH: res = "KILL"; who = "both" if team else "you" if L.hunt.state == Hunt.FINISH else "her"; break
			if go > 0 and S.mode == Mate.FOLLOW and L.hunt.state == Hunt.NONE and (L.winded or alone): res = "escaped"; break
			# the player: stalk to 24 m, wait for her, then run
			var best: Prey = null; var bd := 1e9
			for m in h.members:
				if m.alive(): var d := m.position.distance_to(L.position) * (0.6 if m == goal else 1.0); if d < bd: bd = d; best = m
			if she.hunt.state == Hunt.HOLD: best = she.hunt.prey
			if best == null: break
			goal = best; bd = best.position.distance_to(L.position); if i == 60 * 129: print("   stuck: you ", snappedf(bd, 1), " ", L.rig.gait_name, " floor ", L.is_on_floor(), " her ", S.status())
			var to := best.position + Vector3(best.fwd().x, 0, best.fwd().y) * best.speed * clampf(bd / 14.0, 0, 1.2) - L.position; L.auto = {x = 0.0} if alone else {x = 0.0, stalk = true}
			if alone:
				if ready > 0 and i == ready + 60: S.ask()
				continue
			if L.hunt.state == Hunt.HOLD: L.auto.attack = i % 38 == 0
			elif go > 0: L.auto = {x = 0.0, y = -1.0, yaw = atan2(-to.x, -to.z), sprint = true, attack = L.hunt.prompt.begins_with("E")}
			elif bd > 27.0 or ready > 0: L.auto = {x = 0.0, y = -1.0, yaw = atan2(-to.x, -to.z), stalk = true}; if ready > 0 and bd < 17.0: L.auto.erase("stalk"); L.auto.sprint = true
		if res == "KILL": wins += 1; both += int(team)
		print("%s try %d: %s %s  in position %.0f s, chase began %.0f s%s" % [h.kind, n, res, who, ready / 60.0, go / 60.0, ", SPOTTED while circling" if spotted else ""])
		if res == "KILL" and n < 2: await frames(200); for i in 420: L.auto = {x = 0.0, eat = true}; await get_tree().physics_frame
		if res == "KILL" and n < 2: await snap("m_eat%d" % n); print("   after: ", S.status(), " food ", snappedf(she.hunt.food, 0.01), " gap ", snappedf(she.position.distance_to(L.position), 0.1))
	print("TEAM WINS %d of %d (%d together)" % [wins, n0, both])

func voice_test() -> void:
	C.locked = true; M.hud.visible = false; put(Vector2(0, 30))
	for c in M.get_children(): if c is AudioStreamPlayer: var len: float = c.stream.get_length(); c.play(len - 1.0); var t0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - t0 < 2500: await get_tree().process_frame
	for c in M.get_children(): if c is AudioStreamPlayer: print("ambience loops: ", c.playing, " at ", snappedf(c.get_playback_position(), 0.1), " s of ", snappedf(c.stream.get_length(), 0.1), " stereo ", c.stream.stereo)
	for n in LionRig.ROARS:
		var e: Array = LionRig.ROARS[n].env; var s: AudioStream = L._sfx[n].stream; L.auto = {x = 0.0, look = Vector3(0, 0, -1)}; L.rig.roar(n); L._sfx[n].play(); var jaw := 0.0; var at := 0.0; var pic := false
		for i in e.size() * 3 + 20:
			await get_tree().physics_frame
			if L.rig._jaw > jaw: jaw = L.rig._jaw; at = i / 60.0
			if not pic and L.rig._roar_env() > 0.9 and L.rig._jaw > 0.4: pic = true; view(L.position, 0.0, Vector3(1.3, 1.1, -2.7), 0.95, 32); await frames(1); await snap("v_" + n)
		print("%s: sound %.1f s, mouth %.1f s, jaw peak %.2f at %.2f s, loud at %.2f s, over %s" % [n, s.get_length(), e.size() / 20.0, jaw, at, LionRig.ROARS[n].hit, not L.rig.is_roaring()])
	L.auto = {x = 0.0, roar = true}; await frames(150); print("still: bout playing ", L._sfx.bout.playing, " roaring ", L.rig.is_roaring()); L.auto = {x = 0.0, y = -1.0, yaw = 0.0}; await frames(60); print("walked off: bout playing ", L._sfx.bout.playing, " roaring ", L.rig.is_roaring(), " speed ", snappedf(L.speed, 0.1))
	L.auto = {x = 0.0, y = -1.0, yaw = 0.0, roar = true}; await frames(20); print("moving: short ", ["roar1", "roar2", "roar3"].any(func(q: String) -> bool: return L._sfx[q].playing), " bout ", L._sfx.bout.playing); await frames(150)
	L.auto = {x = 0.0, attack = true}; await frames(20); view(L.position, L.heading, Vector3(1.3, 1.1, -2.7), 0.9, 34); await frames(1); await snap("v_snarl"); print("swipe snarl ", L.rig.snarl > 0.0)

## Plays like a person: lock, hold forward, crouch part of the way, sprint, react late, hold E. No steering at all.
func lock_test(a: PackedStringArray) -> void:
	C.locked = false; var solo := not a.has("mate"); var S: Mate = M.mate; var hi := 1 if a.has("b") else 0
	for q in a: if q.begins_with("k="): hi = int(q.substr(2))
	if a.has("prime"): M.life.age = 6.0; M.life.her_age = 6.0; M.life.apply()
	var from_d := 40.0 if a.has("far") else 24.0; var wins := 0; var fed := 0
	for n in 4:
		var h: Herd = M.herds[hi]; seed(n * 17 + 3 + (100 if a.has("s2") else 0)); L.hunt.let_go(); L.lock = null; L.hunt.food = 0.5; L._stagger = 0.0
		for m in h.members.duplicate(): if m.down(): h.members.erase(m); m.queue_free()
		for m in h.members: m.state = Prey.GRAZE; m.aware = 0.0; m.breath = 1.0; m.life = 1.0
		var from := h.centre - h.centre.normalized() * 58.0; put(from); L.auto = {x = 0.0}; var v := h.centre - from; C.yaw = atan2(-v.x, -v.y) + 0.1; C.pitch = -0.15
		if S: S.me.hunt.let_go(); S._enter(Mate.FOLLOW); S._seen = null; S.me.position = L.position + Vector3(2.5, 0.2, 1); S.me.stamina = 1.0; S.me.rig.reset_pose(); S.me._stagger = 0.0
		await frames(20); L.toggle_lock(); var q := L.lock; var res := "timeout"; var run := -1; var seen_prompt := -1; var held := -1; var tried := 0
		if q == null:
			var near := INF
			for m in h.members: near = minf(near, m.position.distance_to(L.position))
			print("no lock: herd %d, centre %s, nearest %.0f m, cam %.2f want %.2f" % [h.members.size(), h.centre, near, C.yaw, atan2(-v.x, -v.y)])
			continue
		for i in 60 * 100:
			await get_tree().physics_frame
			var d := q.position.distance_to(L.position); L.auto = {x = 0.0, y = -1.0}
			if L.hunt.state == Hunt.FINISH: res = "KILL"; break
			if L.hunt.state == Hunt.HOLD:
				if held < 0: held = i; if a.has("pics") and n == 0: await frames(10); await snap("l_hold")
				L.auto = {x = 0.0, eat = true}; if hi == 1 and i % 20 == 0: L.auto.attack = true
				continue
			if run < 0 and (d < from_d or q.state == Prey.FLEE) and (solo or S.mode != Mate.FLANK or q.state == Prey.FLEE): run = i
			if run < 0:
				L.auto.stalk = true
				if d < from_d - 0.5: L.auto.y = 0.0
			else:
				L.auto.sprint = true
			if a.has("pics") and n == 0 and (i == 200 or run > 0 and i == run + 110): await snap("l_run" if run > 0 else "l_stalk")
			if not L.hunt.prompt.begins_with("E "): seen_prompt = -1
			elif seen_prompt < 0: seen_prompt = i
			if seen_prompt >= 0 and i - seen_prompt >= 14: L.auto.attack = true; seen_prompt = -1; tried += 1      # a quarter second to react
			if q.down(): res = "she killed it"; break
			if run > 0 and L.winded and (solo or S.mode == Mate.FOLLOW): res = "got away at %.0f m" % d; break
		if L.hunt.prey != null and L.hunt.state != Hunt.NONE: q = L.hunt.prey
		if res == "timeout": print("   timeout: d %.0f, her %s, quarry state %d, run %d, pos %s, blocked speed %.1f" % [q.position.distance_to(L.position), S.status() if S else "", q.state, run, L.position, L.speed])
		if L.hunt.state == Hunt.FINISH: await frames(200)
		var ate := 0.0
		if q.down():
			wins += 1; var f0 := L.hunt.food
			for i in 60 * 14:
				L.auto = {x = 0.0, eat = true}
				if L.hunt.state == Hunt.NONE and not L.hunt.prompt.contains("eat"): L.auto.y = -1.0; L.auto.sprint = q.position.distance_to(L.position) > 7.0
				await get_tree().physics_frame
			ate = L.hunt.food - f0; fed += int(ate > 0.1); L.jogging = false; if a.has("pics") and n == 0: await snap("l_eat")
		print("%s try %d (fit %.2f): %s, ran %.1f s, pounces %d, ate %.2f" % [h.kind, n, q.fit, res, ((held if held > 0 else run + 1) - run) / 60.0, tried, ate])
	print("CAUGHT %d of 4, ate %d" % [wins, fed])

func at(h: float) -> void: M.day.hour = h; M.day.apply(); await frames(12)
func cam(p: Vector2, up: float, to: Vector2, tup: float, fov := 60.0) -> void: C.fov = fov; C.global_position = Vector3(p.x, M.world.ground(p.x, p.y) + up, p.y); C.look_at(Vector3(to.x, M.world.ground(to.x, to.y) + tup, to.y))
func land(a: PackedStringArray) -> void:
	C.locked = true; M.hud.visible = false; L.auto = {x = 0.0}
	var spots := {pool = [Vector2(8, -30), 2.2, Savanna.POND, 0.0], river = [Vector2(M.world.river_x(10) + 3.0, 10), 2.0, Vector2(M.world.river_x(45), 45), 1.0], baobab = [Vector2(-20, 38), 1.6, Vector2(-34, 30), 3.6], hill = [Vector2(-60, 58), 2.2, Vector2(-78, 44), 2.2], plain = [Vector2(-10, 10), 2.6, Vector2(-60, -90), 3.0], volcano = [Vector2(0, 20), 2.2, Vector2(60, -80), 9.0]}
	if a.has("times"):
		put(Vector2(0, 12), -0.3)
		for h in [5.6, 6.6, 9.0, 13.0, 17.3, 18.4, 21.0, 0.0]: await at(h); await frames(40); cam(Vector2(-3, 19), 1.7, Vector2(26, -44), 5.0, 65.0); await frames(20); await snap("time_%04d" % int(h * 100))
	else:
		await at(8.5)
		for n in spots: var s = spots[n]; put(s[0] + (s[2] - s[0]).normalized() * 5.0, 0.4); await frames(70); cam(s[0], s[1], s[2], s[3]); await snap("land_" + n)
func clan(a: PackedStringArray) -> void:
	var c: Clan = M.herds[6]; C.locked = true; M.hud.visible = false; var h: Herd = M.herds[0]; var m := h.members[0]; put(Vector2(0, 0)); L.auto = {x = 0.0}
	m.position = Vector3(-60, 0, -80); m.position.y = M.world.ground(-60, -80); m.collapse(1.0); var t0 := 0
	for i in 60 * 70:
		await get_tree().physics_frame
		if i % 600 == 0: print("t %d food %s bold %.2f dist %.0f meat %.2f eating %d" % [i / 60, c.food != null, c.bold, c.centre.distance_to(Vector2(-60, -80)), m.meat, c.members.filter(func(q: Prey) -> bool: return q.rig.graze > 0.5).size()])
		if m.meat < Prey.KIND[m.kind].meat - 0.04 and t0 == 0: t0 = i; view(m.position, m.heading, Vector3(5, 2.2, 5), 0.5, 50.0); await frames(120); await snap("clan_eat"); break
	print("ate from it: ", t0 > 0, " after s ", t0 / 60)
	put(m.p2() + Vector2(0, 22)); L.auto = {x = 0.0}; await frames(30); L.auto = {x = 0.0, roar = true}; await frames(240); print("after roar: fleeing ", c.members.filter(func(q: Prey) -> bool: return q.state == Prey.FLEE).size(), " of ", c.members.size(), " nearest ", c.members.map(func(q: Prey) -> int: return int(q.p2().distance_to(m.p2()))), " bold ", c.bold)
	# lion guards the kill by eating: how close do they come
	put(m.p2() + Vector2(1.4, 1.2), 0.9); var near := INF
	for i in 60 * 45: L.auto = {x = 0.0, eat = true}; await get_tree().physics_frame; for q in c.members: near = minf(near, q.p2().distance_to(m.p2()))
	print("lion eating (state %d): nearest hyena got %.1f m, bold %.2f, meat %.2f, food %.2f" % [L.hunt.state, near, c.bold, m.meat, L.hunt.food])
func croc(a: PackedStringArray) -> void:
	C.locked = true; M.hud.visible = false; var c: Crocodile = M.crocs[0]; put(Vector2(0, 0)); L.auto = {x = 0.0}; await frames(60); print("states ", M.crocs.map(func(q: Crocodile) -> int: return q.state), " depth ", M.crocs.map(func(q: Crocodile) -> float: return snappedf(q.position.y - M.world.ground(q.position.x, q.position.z), 0.01)))
	for q in M.crocs: print("croc y %.2f ground %.2f, nose %.2f tail %.2f, bank from centre %.1f" % [q.position.y, M.world.ground(q.position.x, q.position.z), M.world.ground(q.position.x - sin(q.rotation.y) * 1.8, q.position.z - cos(q.rotation.y) * 1.8), M.world.ground(q.position.x + sin(q.rotation.y) * 1.8, q.position.z + cos(q.rotation.y) * 1.8), q._p().distance_to(Savanna.POND)])
	view(c.position, c.rotation.y, Vector3(3.2, 1.3, -2.6), 0.3, 48.0); await snap("croc_bask"); var out2 := (c._p() - Savanna.POND).normalized(); put(c._p() + out2 * 6.0); await frames(90); print("near: state ", c.state); view(c.position, c.rotation.y, Vector3(3.4, 2.2, 3.0), 0.2, 50.0); await snap("croc_slide"); await frames(300); view(c.position, c.rotation.y, Vector3(3.0, 2.0, -2.0), 0.1, 50.0); await snap("croc_swim")
	var hit := [0]; for q in M.crocs: q.bit.connect(func(_w: Lion) -> void: hit[0] += 1)
	put(Savanna.POND + out2 * 5.0); print("wet ", Crocodile.wet(M.world, L.position), " ground ", M.world.ground(L.position.x, L.position.z)); var i := 0
	while hit[0] == 0 and i < 1800: await get_tree().physics_frame; i += 1
	print("bitten after s ", i / 60.0, " times ", hit[0]); await frames(20); view(L.position, 0.0, Vector3(5, 2.5, 4), 0.4, 55.0); await snap("croc_bite"); await frames(120); print("lion now at ", L.position, " from pool ", Vector2(L.position.x, L.position.z).distance_to(Savanna.POND))
func birds(a: PackedStringArray) -> void:
	C.locked = true; M.hud.visible = false; var B: Birds = M.birds; var f: Vector2 = B._flocks[0].at; put(f + Vector2(0, 7.0)); L.auto = {x = 0.0}; await frames(45); print("in the air ", B.flushing()); view(Vector3(f.x, M.world.ground(f.x, f.y), f.y), 0.0, Vector3(0.6, 1.2, 6.5), 1.6, 50.0); await snap("fowl"); await frames(600); print("after 10 s ", B.flushing())
	var v: Vector3 = B._vult[0].n.position; C.fov = 14.0; C.global_position = v + Vector3(20, -34, 20); C.look_at(v); await snap("vulture"); var m: Prey = M.herds[0].members[0]; m.collapse(1.0); await frames(1500); print("vulture centre to kill ", B._vult[0].c.distance_to(m.p2()))
func clock() -> void:
	M.day.frozen = false; var h0: float = M.day.hour; for i in 600: await get_tree().process_frame
	print("10 s: +%.3f h" % (M.day.hour - h0)); L.auto = {x = 0.0, rest = true}; await frames(5); L.auto = {x = 0.0, rest = true}; await frames(300); h0 = M.day.hour; await frames(120); print("lying 2 s: +%.2f h, pose %d" % [M.day.hour - h0, L.pose]); h0 = M.day.hour; L.auto = {x = 0.0, y = -1.0}; await frames(200); print("clock ", M.day.label())

func edge() -> void:
	for h in M.herds: h.set_physics_process(false)
	for k in 8:
		var d := Vector2.from_angle(k * PI / 4.0); var from := d * (640.0 if k % 2 == 0 else 905.0); put(from); var far := 0.0; var air := 0; var low := 99.0
		if M.mate: M.mate.me.position = L.position + Vector3(-d.x * 3.0, 0.5, -d.y * 3.0)
		for i in 60 * 9:
			L.stamina = 1.0; L.winded = false; L.auto = {x = 0.0, y = -1.0, yaw = atan2(-d.x, -d.y) + (0.5 if i > 300 else 0.0), sprint = true}
			if i % 50 == 49: L.auto.jump = true
			await get_tree().physics_frame; far = maxf(far, maxf(absf(L.position.x), absf(L.position.z))); low = minf(low, L.position.y - M.world.ground(L.position.x, L.position.z))
		var o := 0.0
		if M.mate: o = maxf(absf(M.mate.me.position.x), absf(M.mate.me.position.z))
		print("edge dir %d: furthest %.1f, lowest above ground %.2f, now %s, lioness %.1f" % [k, far, low, L.position.snapped(Vector3.ONE), o])
	# someone placed outside is brought back
	L.auto = {x = 0.0}; L.global_position = Vector3(730, -40, 10); await frames(60); print("rescued to ", L.position, " floor ", L.is_on_floor())
	var p: Prey = M.herds[0].members[0]; p.position.x = 660.0; p.heading = -PI / 2; p.speed = 10.0
	for i in 200: p._move(1.0 / 60.0, Vector2(1, 0), 12.0)
	print("prey stops at ", p.position.x)
	put(Vector2(216, 0), -PI / 2); C.locked = false; C.yaw = -PI / 2; L.auto = {x = 0.0, y = -1.0, yaw = -PI / 2}; await frames(150); await snap("edge")

func fell(kind: String, at: Vector2) -> Prey:
	var h: Herd = M.herds.filter(func(q: Herd) -> bool: return q.kind == kind)[0]; var m := h.members[0]
	m.position = Vector3(at.x, M.world.ground(at.x, at.y), at.y); m.rig.reset_pose(); m.collapse([-1.0, 1.0].pick_random()); return m
func den() -> void:
	C.locked = true; M.hud.visible = false; L.auto = {x = 0.0}; var o := Savanna.DEN_OUT; var d := Savanna.DEN; put(d + o * 6.0, atan2(o.x, o.y)); await frames(60)
	var p := Vector3(d.x, Savanna.DEN_FLOOR, d.y); C.fov = 55.0
	for v in [["front", 17.0, 0.0, 3.0], ["side", 13.0, 12.0, 4.5], ["far", 48.0, 10.0, 6.0]]: var q: Vector2 = d + o * v[1] + Vector2(-o.y, o.x) * v[2]; C.global_position = Vector3(q.x, M.world.ground(q.x, q.y) + v[3], q.y); C.look_at(p + Vector3.UP * 1.5); await snap("den_" + v[0])
	C.global_position = p + Vector3(-o.x, 1.5, -o.y) * 2.6; C.global_position.y = p.y + 1.5; C.look_at(p + Vector3(o.x, 0.1, o.y) * 8.0); await snap("den_inside")
	put(d - o * 0.5, atan2(-o.x, -o.y)); L.auto = {x = 0.0}; await frames(60); C.locked = false; C.yaw = atan2(o.x, o.y); C.pitch = -0.2; await frames(90); print("lion inside at floor ", L.position.y, " camera ", C.global_position.distance_to(L.position)); await snap("den_play")
## Pick up, walk off, put down; with "home" every animal is taken into the den from about 45 m away.
func carry(a: PackedStringArray) -> void:
	seed(5); M.hud.visible = a.has("home"); var o := Savanna.DEN_OUT; var worst := 0.0
	for kind in ["impala", "warthog", "wildebeest", "zebra", "buffalo", "hyena"]:
		if a.size() > 0 and ["impala", "warthog", "wildebeest", "zebra", "buffalo", "hyena"].any(func(q: String) -> bool: return a.has(q)) and not a.has(kind): continue
		for h in M.herds: h.set_physics_process(h.kind == kind)
		var at := Vector2(3, 6) if not a.has("home") else Savanna.DEN + o.rotated(randf_range(-0.7, 0.7)) * 42.0
		var m := fell(kind, at); await frames(110); L.hunt.food = 0.6; var off := Vector2.from_angle(randf() * TAU); put(at + off * 1.9, atan2(off.x, off.y)); L.auto = {x = 0.0}; await frames(20); var from := L.position
		print(kind, " prompt: ", L.hunt.prompt); L.auto = {x = 0.0, carry = true}; var i := 0
		while L.hunt.state != Hunt.CARRY and i < 300: await frames(1); i += 1
		print("  lifted after %.1f s, side %d heft %.2f" % [i / 60.0, L.hunt._side, L.hunt.heft()])
		if a.has("home"):
			i = 0; var q := Savanna.DEN + o * 9.0; var top := 0.0; var low := 1.0; var rests := 0; L.stamina = 1.0
			while i < 60 * 90 and L.hunt.state == Hunt.CARRY:
				var here := Vector2(L.position.x, L.position.z)
				if q != Savanna.DEN and here.distance_to(q) < 2.5: q = Savanna.DEN
				if q == Savanna.DEN and here.distance_to(q) < 1.4: break
				var w: Vector2 = (q - here).normalized(); if q != Savanna.DEN: w = (w + M.world.avoid(here, w, L.speed)).normalized()
				L.auto = {x = 0.0, y = -1.0, yaw = atan2(-w.x, -w.y), sprint = true}; await frames(1); i += 1; top = maxf(top, L.speed); low = minf(low, L.stamina); rests += int(L.winded and L.speed < 0.2)
				if i == 500: await snap("carry_%s_way" % kind)
				if i % 300 == 0 and i > 1200: print("   still going: %.1f m from the den, speed %.1f, stamina %.2f, target den %s, pos %s" % [here.distance_to(Savanna.DEN), L.speed, L.stamina, q == Savanna.DEN, here])
			L.auto = {x = 0.0}; await frames(20); print("  home in %.0f s, top %.1f m/s, stamina down to %.2f, resting %.0f s, prompt %s" % [i / 60.0, top, low, rests / 60.0, L.hunt.prompt]); L.auto = {x = 0.0, carry = true}; await frames(90); print("  stored ", m.stored, " carrier ", m.carrier, " state ", L.hunt.state, " at ", m.p2().distance_to(Savanna.DEN)); await snap("carry_%s_home" % kind); continue
		C.locked = true; var gap := 0.0; var jump := 0.0; var old := m.position; var clip := INF
		for k in 420:
			L.auto = {x = 0.0, y = -1.0 if k < 330 else 0.0, yaw = L.heading if k < 150 else L.heading + 0.7}; await frames(1)
			gap = maxf(gap, m.rig.point("neck2").distance_to(L.rig.jaw_position())) if k > 60 else 0.0; var st := m.position.distance_to(old); if st > 0.08: print("   step %.2f at %d, wag %.2f, neck %s" % [st, k, L.hunt._wag, m.rig.pos[m.rig.id.neck1]])
			jump = maxf(jump, st); old = m.position
			var pv := (m.rig.point("pelvis") - L.position) * L.global_basis; if k > 60: clip = minf(clip, pv.x * L.hunt._side)
			if k in [4, 25, 140, 149, 230, 400]: view(L.position + L.global_basis.z * 0.2, L.heading, Vector3(L.hunt._side * 3.4, 1.3, -1.6), 0.45); await snap("carry_%s_%d" % [kind, k])
			if k == 141: view(L.position, L.heading, Vector3(-1.2, 1.5, -3.6), 0.45); await snap("carry_%s_front" % kind); view(L.position, L.heading, Vector3(0.0, 5.0, 0.3), 0.2); await snap("carry_%s_top" % kind)
		print("  neck to jaw at most %.2f m, body step at most %.3f m, hips beside lion %.2f m, speed %.2f" % [gap, jump, clip, L.speed]); L.auto = {x = 0.0, carry = true}; await frames(120); view(m.position, m.heading, Vector3(2.6, 2.0, -2.6), 0.2); await snap("carry_%s_down" % kind); print("  put down: state ", L.hunt.state, " stored ", m.stored); C.locked = false
		m.position.z += 80
func mouth() -> void:
	C.locked = true; M.hud.visible = false; put(Vector2(0, 0), PI); L.auto = {x = 0.0}; await frames(40); L.auto = {x = 0.0, roar = true}; await frames(3); var top := 0.0; var got := false
	for i in 400:
		L.auto = {x = 0.0}; await frames(1); top = maxf(top, L.rig._jaw)
		if L.rig._roar_env() > 0.9 and not got and i > 30:
			got = true; var h := L.rig.head_position()
			for v in [["front", Vector3(0.05, -0.12, -1.0)], ["side", Vector3(-0.95, 0.0, -0.45)], ["quarter", Vector3(0.6, -0.05, -0.85)]]: C.fov = 38.0; C.global_position = h + L.global_basis * v[1]; C.look_at(h + L.global_basis * Vector3(0, -0.03, -0.08)); await snap("mouth_" + v[0])
	print("jaw opened to %.2f rad" % top)
## A clan follows a dragged kill; the lioness walks on the free side; a roar drops it; the den is safe.
func trail() -> void:
	C.locked = false; var c: Clan = M.herds[6]; var m := fell("wildebeest", Vector2(8, 4)); await frames(110); m.dead_for = 20.0
	for h in M.herds: if h != c and h != m.herd: h.set_physics_process(false)
	for q in c.members: q.position = Vector3(34 + randf() * 4, 0, 4 + randf() * 6); q.position.y = M.world.ground(q.position.x, q.position.z)
	await frames(60); put(Vector2(8, 6), 0.0); L.hunt.food = 1.0; L.auto = {x = 0.0}; await frames(10); L.auto = {x = 0.0, carry = true}; await frames(240); var o := Savanna.DEN_OUT; var q := Savanna.DEN + o * 9.0
	print("state ", L.hunt.state, " prompt ", L.hunt.prompt); var near := INF; var she := INF; var i := 0
	while i < 60 * 70 and L.hunt.state == Hunt.CARRY:
		var here := Vector2(L.position.x, L.position.z)
		if here.distance_to(q) < 2.5 and q == Savanna.DEN: break
		if here.distance_to(q) < 2.5: q = Savanna.DEN
		var w: Vector2 = (q - here).normalized(); w = (w + M.world.avoid(here, w, L.speed)).normalized() if q != Savanna.DEN else w
		L.auto = {x = 0.0, y = -1.0, yaw = atan2(-w.x, -w.y), sprint = L.stamina > 0.4}; await frames(1); i += 1
		for h in c.members: near = minf(near, h.p2().distance_to(m.p2()))
		if M.mate: she = minf(she, M.mate.me.position.distance_to(L.position))
		if i % 600 == 0: print("  %d s: %.0f m left, hyenas %s, bold %.2f, meat %.2f, stamina %.2f, lioness %.1f m (%s)" % [i / 60, here.distance_to(q), c.members.map(func(h: Prey) -> int: return int(h.p2().distance_to(m.p2()))), c.bold, m.meat, L.stamina, M.mate.me.position.distance_to(L.position) if M.mate else 0.0, M.mate.status() if M.mate else "-"])
		if i == 900: await snap("trail")
	print("arrived after %d s, state %d, hyena nearest %.1f, lioness nearest %.1f" % [i / 60, L.hunt.state, near, she]); L.auto = {x = 0.0, roar = true}; await frames(60)
	print("roared: state %d, carrier %s, stored %s, roaring %s" % [L.hunt.state, m.carrier, m.stored, L.rig.is_roaring()]); L.auto = {x = 0.0}; put(Vector2(60, 60)); var meat := m.meat; await frames(60 * 12); print("left alone 12 s: meat lost %.3f, clan food %s" % [meat - m.meat, c.food])
func land2() -> void:
	C.locked = true; M.hud.visible = false; L.auto = {x = 0.0}; C.far = 1800.0
	print("world: %d obstacles, %d nodes, pools %s" % [M.world.obstacles.size(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Savanna.pools])
	for p in Savanna.PLACES:
		var c: Vector2 = p[1]; var r: float = p[2]; var o := c + Vector2(0.7, 0.7) * (r + 8.0); put(o); M.world._last = Vector2i(9999, 0); await frames(3)
		for i in 200:
			if M.world._queue.is_empty(): break
			await get_tree().process_frame
		var g: float = M.world.ground(o.x, o.y); C.fov = 60.0; C.global_position = Vector3(o.x + 3, g + 3.2, o.y + 3); C.look_at(Vector3(c.x, M.world.ground(c.x, c.y) + 1.5, c.y)); await snap("place_" + str(p[0]).to_lower().replace(" ", "_")); print(p[0], " ground ", g)
	C.global_position = Vector3(0, 700, 760); C.look_at(Vector3(0, 0, 60)); M.world.lion = null; await snap("world")
func ages() -> void:
	C.locked = true; M.hud.visible = false; L.auto = {x = 0.0}; var F: Life = M.life; F.set_physics_process(false); put(Vector2(0, 0), 0.6)
	for y in [3.0, 5.0, 8.0, 14.0]: F.age = y; F.apply(); await frames(30); view(L.position, L.heading, Vector3(2.6, 1.0, -1.6), 0.75, 42.0); await snap("age_%d" % y)
	var x := 0
	for y in [0.0, 0.4, 1.0, 2.0]: var c := F.add_cub(y, true, "", Vector3(-1.2 - x * 1.1, M.world.ground(-1.2 - x * 1.1, 0) + 0.1, 0)); c.set_physics_process(false); c.me.auto = {x = 0.0}; c.me.heading = 0.6; c.me.rotation.y = 0.6; c.me.rig.reset_pose(); x += 1
	await frames(60); C.fov = 45.0; C.global_position = Vector3(-3.0, 1.5, -5.6); C.look_at(Vector3(-2.2, 0.45, 0)); await snap("cubs"); C.fov = 30; C.global_position = Vector3(-1.9, 0.75, -2.3); C.look_at(Vector3(-1.5, 0.2, 0)); await snap("cub_close")
	for c in F.cubs: c.me.auto = {x = 0.0, y = -1.0, yaw = 0.6}; c.me.jogging = true
	await frames(100); var q: Lion = F.cubs[1].me; print("cub trots at %.2f m/s, size %.2f" % [q.speed, q.size]); view(q.position, q.heading, Vector3(1.7, 0.6, -0.5), 0.25); await snap("cub_trot")
func family() -> void:
	var F: Life = M.life; var N: Mate = M.mate; C.locked = false; L.auto = {x = 0.0}; await frames(60); print("why not: '%s' can: %s" % [F.why_not(), F.can_court()]); F.chapter.connect(func(t: String, x: String) -> void: print("  CHAPTER ", t, " / ", x.replace("\n", " "))); F.note.connect(func(t: String) -> void: print("  note: ", t)); F.died.connect(func(c: String, h: Cub) -> void: print("  DIED of ", c, ", heir ", h.called if h else "none"))
	F.court(N); await frames(200); print("courting %.1f s, apart %.2f" % [F.together, N.me.position.distance_to(L.position)]); var m := (N.me.position + L.position) * 0.5; C.locked = true; C.fov = 45; C.global_position = m + Vector3(2.6, 1.2, 2.6); C.look_at(m + Vector3.UP * 0.7); await snap("court"); await frames(260); print("expecting ", F.expecting, " age ", F.age)
	L.hunt.food = 1.0; L.hunt.water = 1.0; N.me.hunt.water = 1.0 if not OS.get_cmdline_user_args().has("thirsty") else 0.35; M.day.advance(0.7); for i in 10: await frames(300); print("    %d s: den %.0f m, water %.2f, hunt %d, speed %.1f at %s" % [i * 5 + 5, N._p(N.me).distance_to(Savanna.DEN), N.me.hunt.water, N.me.hunt.state, N.me.speed, N._p(N.me)]); if N.at_den(): break
	print("she: ", N.status(), " at den ", N.at_den(), " dist ", N._p(N.me).distance_to(Savanna.DEN)); M.day.advance(0.21); await frames(120); print("cubs ", F.cubs.map(func(c: Cub) -> String: return c.called), " her mode ", N.mode)
	put(Savanna.DEN + Savanna.DEN_OUT * 7.0, atan2(Savanna.DEN_OUT.x, Savanna.DEN_OUT.y)); await frames(300); C.fov = 50; C.global_position = Vector3(Savanna.DEN.x + Savanna.DEN_OUT.x * 4.6, Savanna.DEN_FLOOR + 1.3, Savanna.DEN.y + Savanna.DEN_OUT.y * 4.6); C.look_at(Vector3(Savanna.DEN.x, Savanna.DEN_FLOOR + 0.3, Savanna.DEN.y)); await snap("nursery"); print("cubs from den centre ", F.cubs.map(func(c: Cub) -> float: return snappedf(c._p(c.me).distance_to(Savanna.DEN), 0.1)))
	N.me.hunt.water = 1.0; M.day.advance(1.1); L.hunt.food = 1.0; L.hunt.water = 1.0; await frames(120); print("cub ages ", F.cubs.map(func(c: Cub) -> float: return snappedf(c.age, 0.01)), " her mode ", N.mode)
	var k := fell("zebra", Vector2(L.position.x, L.position.z) + Savanna.DEN_OUT * 14.0); for c in F.cubs: c.me.hunt.food = 0.3
	await frames(60 * 25); print("cub food after a kill nearby ", F.cubs.map(func(c: Cub) -> float: return snappedf(c.me.hunt.food, 0.01)), " meat ", k.meat); C.global_position = k.position + Vector3(3.5, 1.8, 3.5); C.look_at(k.position + Vector3.UP * 0.3); await snap("cubs_eat")
	for i in 60 * 25: L.auto = {x = 0.0, y = -1.0, yaw = atan2(-Savanna.DEN_OUT.x, -Savanna.DEN_OUT.y)}; await frames(1)
	print("after a 25 s walk, cubs behind by ", F.cubs.map(func(c: Cub) -> float: return snappedf(c.me.position.distance_to(L.position), 0.1))); view(L.position, L.heading, Vector3(5.0, 2.2, 3.4), 0.4, 50.0); await snap("cubs_follow"); L.auto = {x = 0.0}
	F.age = 20.0; await frames(10); var h := F.heir(); if h: F.carry_on(h); await frames(60); print("now ", F.his_name, " aged ", F.age, " gen ", F.generation, " health ", F.health); print("\n".join(F.story))
func body() -> void:
	var F: Life = M.life; L.auto = {x = 0.0}; await frames(30); var q := Savanna.pools[0]; L.hunt.water = 0.2; var got := 0.0
	for r in range(20, 5, -1):
		put(Vector2(q.x, q.y) + Vector2(1, 0) * float(r), PI / 2); await frames(8)
		if L.hunt.prompt.ends_with("drink"): print("drink prompt at %d m, ground %.2f, wet %s" % [r, L.position.y, Crocodile.wet(M.world, L.position)]); break
	for c in M.crocs: c.set_physics_process(false)
	for i in 60 * 5: L.auto = {x = 0.0, eat = true}; await frames(1)
	print("water after 5 s ", L.hunt.water); C.locked = true; view(L.position, L.heading, Vector3(2.8, 1.0, -1.4), 0.4); await snap("drink"); L.auto = {x = 0.0}
	L.knocked(Vector3(3, 0, 0), 0.2); await frames(60); print("health after a hit ", F.health); L.hunt.food = 0.0; L.hunt.water = 0.0; var i := 0
	while not F.over and i < 60 * 200: await frames(1); i += 1
	print("starved and parched: dead after %.0f s" % (i / 60.0))
func shot(n: String) -> void:
	await get_tree().create_timer(0.35, true, false, true).timeout; await get_tree().process_frame; if DisplayServer.get_name() == "headless": return
	RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_png(out + n + ".png")
func ui() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var U: Screens = M.screens; U.title(); await frames(150); await shot("ui_title")
	U._begin()
	while U.film: U.film.t = 3.4; await frames(12); await shot("ui_reel%d" % U.film.i); U.film._next()
	U._start(); await frames(40); await shot("ui_play"); L.auto = {x = 0.0}; M.life.add_cub(0.6, true); M.life.add_cub(0.6, false); fell("zebra", Vector2(-20, 18)); L.hunt.kills = {wildebeest = 3, impala = 1}
	for p in [Vector2(26, -44), Vector2(80, 20), Vector2(150, 40), Vector2(220, 60), Vector2(300, 70), Vector2(-112, -98), Vector2(-160, 60)]: put(p + Vector2(20, 20)); M._walk(); await frames(25)
	put(Vector2(10, -10), 2.2); await frames(20); L.hunt.food = 0.14; L.hunt.water = 0.45; L.stamina = 0.6; L.hunt.event.emit("Zebra down"); await frames(20); await shot("ui_hud")
	U._chart(); await shot("ui_map"); U._journal(); await shot("ui_journal"); U._guide(""); await shot("ui_guide"); U._pause(); await shot("ui_pause"); U._saves(true, "pause"); await shot("ui_saves"); U._resume()
	U.chapter("Two days together", "Jabari and Sanaa leave the others behind.\nThey hunt little, sleep close, and the plain is theirs."); await get_tree().create_timer(0.8, true, false, true).timeout; await shot("ui_chapter"); U._resume(); M.life.die("age"); await shot("ui_end"); get_tree().paused = false
func save() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var F: Life = M.life; var z := "test_only"; put(Vector2(12, 5), -PI / 2); L.hunt.food = 0.41; L.hunt.water = 0.33; F.age = 5.2; F.add_cub(0.7, true); F.expecting = 0.4; M.day.days = 7.3; F._seen = 7.3; M.day.hour = 19.2
	var m := fell("wildebeest", Vector2(13.5, 5)); await frames(110); L.auto = {x = 0.0, carry = true}; await frames(240); print("carrying before: ", L.hunt.state == Hunt.CARRY, " pos ", L.position.snapped(Vector3.ONE * 0.1)); var n: Array = M.herds.map(func(h: Herd) -> int: return h.members.size()); var t0 := Time.get_ticks_msec(); print("written ", Save.write(M, z), " in ", Time.get_ticks_msec() - t0, " ms, ", FileAccess.get_file_as_string(Save.path(z)).length() / 1024, " KB"); var was := Save.take(M)
	L.hunt.let_go(); put(Vector2(200, 100)); F.age = 9.0; L.hunt.food = 1.0; L.hunt.water = 1.0; M.day.advance(3.0); for h in M.herds: h.members[0].collapse(1.0)
	await frames(200); t0 = Time.get_ticks_msec(); Save.put(M, Save.peek(z)); print("read in ", Time.get_ticks_msec() - t0, " ms"); await frames(1); var now := Save.take(M)
	print("carrying after: ", L.hunt.state == Hunt.CARRY, " pos ", L.position.snapped(Vector3.ONE * 0.1), " food %.2f water %.2f age %.2f days %.2f hour %.2f expecting %.2f cubs %d" % [L.hunt.food, L.hunt.water, F.age, M.day.days, M.day.hour, F.expecting, F.cubs.size()]); print("animals same: ", n == M.herds.map(func(h: Herd) -> int: return h.members.size()))
	var off := 0.0; for i in was.herds.size(): for j in was.herds[i].members.size(): off = maxf(off, Vector2(was.herds[i].members[j][0], was.herds[i].members[j][1]).distance_to(Vector2(now.herds[i].members[j][0], now.herds[i].members[j][1])))
	print("furthest any animal moved: %.2f m" % off); L.auto = {x = 0.0, y = -1.0, yaw = L.heading}; await frames(200); print("walks on with it: ", L.hunt.state == Hunt.CARRY, " ", L.position.snapped(Vector3.ONE * 0.1)); DirAccess.remove_absolute(Save.path(z)); print("test save removed: ", not FileAccess.file_exists(Save.path(z)))
	FileAccess.open(Save.path(z), FileAccess.WRITE).store_string("{broken"); print("broken file ignored: ", Save.peek(z).is_empty()); DirAccess.remove_absolute(Save.path(z))
func night() -> void:
	L.auto = {x = 0.0}; var A: Ambience; for c in M.get_children(): if c is Ambience: A = c
	var h: Herd = M.herds[0]; var v := h.centre.normalized() * 24.0; put(h.centre - v, atan2(-v.x, -v.y)); C.locked = false; C.yaw = L.heading + 0.25; C.pitch = -0.12; M.hud.visible = false; await frames(60)
	for q in [[12.0, true, "noon"], [19.2, true, "dusk"], [23.0, false, "off"], [23.0, true, "on"]]:
		M.day.hour = q[0]; M.day.night_eyes = q[1]; M.day._eyes = 1.0 if q[1] else 0.0; M.day.apply(); await frames(240); await snap("night_" + q[2])
		print("%s: dark %.2f, day sound %s %.0f dB, night sound %s %.0f dB" % [q[2], A.dark, A._day.playing, A._day.volume_db, A._night[A._on].playing, A._night[A._on].volume_db])
	A._night[A._on].seek(A._night[A._on].stream.get_length() - 7.0); var both := 0; var gap := 0
	for i in 60 * 10: await frames(1); both += int(A._night[0].playing and A._night[1].playing); gap += int(not A._night[0].playing and not A._night[1].playing)
	print("night loop: overlap %.1f s, silent frames %d" % [both / 60.0, gap])
## Breaths heard at each level of tiredness, and that every animal has its voice.
func breath() -> void:
	var n := [0, 0]; L.rig.breathed.connect(func(o: bool) -> void: n[int(o)] += 1); L.auto = {x = 0.0}; put(Vector2(10, -10)); await frames(20)
	for s in [1.0, 0.6, 0.35, 0.05]:
		n[0] = 0; n[1] = 0; var on := 0; var over := 0
		for i in 300:
			L.stamina = s; await frames(1); var o: bool = L._sfx.breath_out.playing; var i2: bool = L._sfx.breath_in.playing; on += int(o or i2); over += int(o and i2)
		print("stamina %.2f: %d in, %d out in 5 s, heard %d %%, out and in at once %d %%, %.1f dB" % [s, n[0], n[1], on / 3, over / 3, L._sfx.breath_out.volume_db])
	for h: Herd in M.herds:
		var q: Prey = h.members[0]; q._voice.play(); await frames(2); print(h.kind, " voice plays: ", q._voice.playing, ", ", (q._voice.stream as AudioStreamRandomizer).streams_count, " takes")
## The first moments of the start menu: the lions must already sit still.
func seated() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var U: Screens = M.screens; await frames(30); U.title(); var was := {}
	for i in 240:
		await frames(1); var far := 0.0
		for l: Lion in U._seated:
			var h := l.rig.head_position() - l.global_position; var k: float = l.position.y + l.rig._pos[l.rig._id.pelvis].y; if was.has(l): far = maxf(far, absf(k - was[l]))
			was[l] = k
		if i in [1, 5, 15, 40, 90, 200]: print("frame %d: %d lions, hips moved %.1f mm in this frame, speeds %s" % [i, U._seated.size(), far * 1000.0, U._seated.map(func(l: Lion) -> float: return snappedf(l.speed, 0.01))])
		if i in [1, 40, 200]: await snap("seat_%03d" % i)
	U._create(); await frames(2); await snap("seat_create"); print("create: sit %.2f" % L.rig.sit)
## The pause menu and all it leads to, and that Esc and Back go one step back.
func menu() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var U: Screens = M.screens; var tree := get_tree(); L.auto = {x = 0.0}; Save.DIR = "user://test_menu"; await frames(60)
	var esc := func() -> void: var e := InputEventAction.new(); e.action = "ui_cancel"; e.pressed = true; U._input(e); await frames(3)
	var hit := func(t: String) -> void:
		for b in U._root.find_children("*", "Button", true, false): if (b as Button).text == t and not b.disabled: b.pressed.emit(); await frames(3); return
		print("!! no button ", t, " on ", U.page)
	await esc.call(); print("Esc opens: ", U.page, ", Load can be pressed: ", not U._root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Load")[0].disabled); await snap("menu_pause0")
	await hit.call("Save"); await snap("menu_save"); await hit.call("Save here"); print("after saving: '", U.page, "' slot ", U.slot, " paused ", tree.paused)
	await esc.call(); await snap("menu_pause")
	for b in ["Save", "Load", "Settings", "Map", "Journal", "Help"]:
		await hit.call(b); var on := U.page; if b != "Settings": await snap("menu_" + b.to_lower() + "2")
		await esc.call(); var one := U.page; await hit.call(b); await hit.call("Back"); print("%-9s opens %-9s Esc -> %s, Back -> %s" % [b, on, one, U.page])
	await hit.call("Resume"); print("resumed: '", U.page, "' paused ", tree.paused); U._toggle("map", U._chart); await frames(3); await esc.call(); print("map from play, Esc -> '", U.page, "' paused ", tree.paused)
	U.title(); await frames(90); await snap("menu_title"); for x in [".json", ".jpg"]: DirAccess.remove_absolute(Save.path("1").trim_suffix(".json") + x)
## One whole stride in eight pictures, side on, on a long steep hillside. slopes <up|down|across> <walk|jog|run>
func slopes(a: Array) -> void:
	M.hud.visible = false; C.locked = true; C.set_process(false); C.set_physics_process(false); var W: Savanna = M.world; var best := Vector2.ZERO; var up := Vector2.ZERO; var top := -9.0; M.day.hour = 10.0; seed(5)
	for i in 6000:
		var p := Vector2(randf_range(-420, 420), randf_range(-420, 420)); if not W.is_free(p, 3.0) or p.distance_to(Savanna.DEN) < 45.0 or Savanna.pool_dist(p) < 34.0: continue
		var gr := Vector2(W.ground(p.x + 2, p.y) - W.ground(p.x - 2, p.y), W.ground(p.x, p.y + 2) - W.ground(p.x, p.y - 2)) / 4.0; var u := gr.normalized(); if gr.length() < 0.2: continue
		var least := 9.0; for k in range(-7, 8): var q := p + u * k * 1.5; least = minf(least, (W.ground(q.x + u.x, q.y + u.y) - W.ground(q.x - u.x, q.y - u.y)) / 2.0)
		if least > top and least < 0.6: top = least; best = p; up = u
	for h in M.herds: h.set_physics_process(false); for m in h.members: m.set_physics_process(false); m.visible = false
	for c in W.get_children(): if c is Flora or c is MultiMeshInstance3D: c.visible = false
	W.set_process(false); for k in W._cells: W._cells[k].visible = false
	var way := "down" if a.has("down") else "across" if a.has("across") else "up"; var run := a.has("run"); var d := -up if way == "down" else up.orthogonal() if way == "across" else up; var yaw := atan2(-d.x, -d.y)
	print("slope at least %.0f degrees at %s" % [rad_to_deg(atan(top)), best]); put(best - d * (15.0 if run else 3.0), yaw); L.jogging = a.has("jog")
	for i in 130 if not run else 100: L.auto = {x = 0.0, y = -1.0, yaw = yaw, flat = run, sprint = run}; await frames(1)
	var side := Vector3(-d.y, 0, d.x); if side.dot(Vector3(up.x, 0, up.y)) > 0.1: side = -side
	if a.has("stand"):
		C.fov = 24.0; for q in 4:
			if q == 2: L.pose = 1
			for i in 90: L.auto = {x = 0.0}; if q == 2: L.pose = 1
			if q == 3: L.pose = 2
			await frames(150); C.global_position = L.position + side * 6.5 + Vector3.UP * 0.8; C.look_at(L.position + Vector3.UP * 0.5); await snap("stand_%s_%d" % [way, q])
		return
	C.fov = 24.0; var last := int(L.rig.phase * 8.0); var n := 0; var name := "slope_%s_%s_" % [way, "run" if run else "jog" if L.jogging else "walk"]
	for i in 400:
		L.auto = {x = 0.0, y = -1.0, yaw = yaw, flat = run, sprint = run}; await frames(1); var now := int(L.rig.phase * 8.0)
		if now == last: continue
		last = now; C.global_position = L.position + side * 6.5 + Vector3.UP * (0.8 if way != "across" else 0.4); C.global_position.y = maxf(C.global_position.y, W.ground(C.global_position.x, C.global_position.z) + 0.35); C.look_at(L.position + Vector3.UP * 0.5)
		await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); var w := im.get_width(); var hh := im.get_height(); im = im.get_region(Rect2i(w * 0.14, hh * 0.12, w * 0.72, hh * 0.76)); im.save_png(out + name + str(n) + ".png"); n += 1; if n == 8: break
## Side views on the steepest ground near the den, lion and herd animals, going up, down and across.
func hills() -> void:
	M.hud.visible = false; C.locked = true; var best := Vector2(40, 40); var top := 0.0; var W: Savanna = M.world
	for i in 4000:
		var p := Vector2(randf_range(-260, 260), randf_range(-260, 260)); var s := Vector2(W.ground(p.x + 3, p.y) - W.ground(p.x - 3, p.y), W.ground(p.x, p.y + 3) - W.ground(p.x, p.y - 3)).length() / 6.0
		if s > top and s < 0.42 and W.is_free(p, 7.0) and p.distance_to(Savanna.DEN) > 45.0 and Savanna.pool_dist(p) > 34.0: top = s; best = p
	var up := Vector2(W.ground(best.x + 3, best.y) - W.ground(best.x - 3, best.y), W.ground(best.x, best.y + 3) - W.ground(best.x, best.y - 3)).normalized(); print("slope %.0f degrees at %s" % [rad_to_deg(atan(top)), best])
	for h in M.herds: h.set_physics_process(false); for m in h.members: m.set_physics_process(false)
	for c in W.get_children(): if c is Flora or c is MultiMeshInstance3D: c.visible = false
	W.set_process(false); for k in W._cells: W._cells[k].visible = false
	for q in [["up", up, 1.3], ["down", -up, 3.4], ["across", up.orthogonal(), 1.3], ["back", up.orthogonal(), 1.31]]:
		var d: Vector2 = q[1]; var side := Vector3(-d.y, 0, d.x); if side.dot(Vector3(up.x, 0, up.y)) > 0.1: side = -side
		put(best - d * 2.0, atan2(-d.x, -d.y)); L.jogging = q[2] > 2.0
		for i in 100: L.auto = {x = 0.0, y = -1.0, yaw = atan2(-d.x, -d.y)}; await frames(1)
		C.fov = 34.0; if q[0] == "back": side = Vector3(-d.x, 0, -d.y)
		C.global_position = L.position + side * 5.2 + Vector3.UP * 0.9; C.global_position.y = maxf(C.global_position.y, W.ground(C.global_position.x, C.global_position.z) + 0.5); C.look_at(L.position + Vector3.UP * 0.55); await snap("hill_lion_" + q[0])
		var m: Prey = M.herds[1].members[0] if q[0] == "up" else M.herds[0].members[0]; put(best + Vector2(30, 30)); var p := best - d * 2.0
		for i in 110: p += d * 1.3 / 60.0; m.position = Vector3(p.x, W.ground(p.x, p.y), p.y); m.rotation.y = atan2(-d.x, -d.y); m.visible = true; m.rig.graze = 0.0; m.rig.speed = 1.3; m.rig.update_rig(1.0 / 60.0); await frames(1) if i % 20 == 0 else null
		C.global_position = m.position + side * 6.0 + Vector3.UP * 1.0; C.global_position.y = maxf(C.global_position.y, W.ground(C.global_position.x, C.global_position.z) + 0.5); C.look_at(m.position + Vector3.UP * 0.65); await snap("hill_prey_" + q[0]); m.position.y -= 50.0
## Film strips of falls, and numbers: how deep any part goes into the ground, and the fastest any joint moves.
func falls() -> void:
	M.hud.visible = false; C.locked = true; var W: Savanna = M.world; W.set_process(false); for c in W._cells: W._cells[c].visible = false
	for h in M.herds: h.set_physics_process(false)
	put(Vector2(60, 60)); L.auto = {x = 0.0}; var spots := {impala = [Vector2(6, 8), 6.0], buffalo = [Vector2(6, 8), 0.4], wildebeest = [Vector2(-16.5, 180.4), 3.0]}
	for kind in spots:
		var h: Herd = M.herds.filter(func(q: Herd) -> bool: return q.kind == kind)[0]; var m := h.members[0]; var at: Vector2 = spots[kind][0]; h.centre = at; m.set_physics_process(false)
		m.heading = 1.2; m.rotation.y = 1.2; m.state = Prey.HELD; m.speed = spots[kind][1]; m.position = Vector3(at.x, W.ground(at.x, at.y), at.y); m.rig.graze = 0.0; m.rig.reset_pose(); C.fov = 34.0
		for i in 30: m.speed = spots[kind][1]; m._move(1.0 / 60.0, m.fwd(), m.speed); m._animate(1.0 / 60.0)
		m.collapse(-1.0); var t := 0; var deep := 0.0; var fast := 0.0; var where := ""; var prev: Array[Vector3] = []; var shots := [0, 14, 28, 42, 54, 64, 78, 130]
		var side := Vector3(cos(m.heading), 0, -sin(m.heading)); var f := m.position + Vector3(m.fwd().x, 0, m.fwd().y) * 0.4; var cam := f + side * (5.0 if kind == "impala" else 6.6) + Vector3.UP * 1.5; cam.y = maxf(cam.y, W.ground(cam.x, cam.z) + 0.6)
		while t < 180:
			m._timer -= 0.0; m.think(1.0 / 60.0, h.lions); var g := m.rig.global_transform; var now: Array[Vector3] = []
			for i in m.rig.pos.size():
				var w := g * m.rig.pos[i]; now.append(w); var d := W.ground(w.x, w.z) - w.y
				if d > deep: deep = d; where = m.rig.skel.get_bone_name(i)
				if t > 1 and i < prev.size(): fast = maxf(fast, prev[i].distance_to(w) * 60.0)
			prev = now
			if t in shots: var go := m.position - f; C.global_position = cam + go; C.look_at(f + go + Vector3.UP * 0.35); await frames(1); await snap("fall_%s_%d" % [kind, shots.find(t)])
			t += 1
		print("%s: state %d, slid %.2f m, deepest %.2f m (%s), fastest joint %.1f m/s, joint heights %.2f..%.2f" % [kind, m.state, m.position.distance_to(f), deep, where, fast, prev.map(func(p: Vector3) -> float: return p.y - W.ground(p.x, p.z)).min(), prev.map(func(p: Vector3) -> float: return p.y - W.ground(p.x, p.z)).max()]); m.position.y -= 60.0
## How long each lasts, day by day, with nothing to eat or drink; then without food only.
func needs(a: PackedStringArray) -> void:
	var F: Life = M.life; var N: Mate = M.mate; L.auto = {x = 0.0}; await frames(20); F.span = 99.0; F.note.connect(func(t: String) -> void: print("   note day %.1f: %s" % [M.day.days, t])); F.died.connect(func(c: String, _h: Cub) -> void: print("   YOU died day %.1f of %s" % [M.day.days, c]))
	for dry in ([] if a.has("herd") else [a.has("dry")]):
		for q in F.cubs.duplicate(): F.cubs.erase(q); q.me.queue_free(); q.queue_free()
		F.add_cub(0.6, true); F.over = false; F.health = 1.0; L.hunt.food = 1.0; L.hunt.water = 1.0; N.revive(L.position + Vector3(2, 0.2, 1)); N.me.hunt.food = 1.0; N.me.hunt.water = 1.0; for c in F.cubs: c.me.hunt.food = 1.0; c.me.hunt.water = 1.0
		M.day.days = 0.0; F._seen = 0.0; F.age = 5.0; print("without ", "food and water" if dry else "food only")
		for i in 160:
			M.day.advance(0.1); if not dry: L.hunt.water = 1.0; N.me.hunt.water = 1.0; for c in F.cubs: c.me.hunt.water = 1.0
			await frames(2); if N.gone: F.alone = 0.0
			if i % 20 == 19: print("  day %.0f  food %.2f water %.2f health %.2f | her health %.2f gone %s | cubs %d" % [M.day.days, L.hunt.food, L.hunt.water, F.health, N.me.health, N.gone, F.cubs.size()])
			if F.over: break
	if not a.has("herd"): return
	N.me.health = 0.01; N.me.hunt.water = 0.0; M.day.advance(0.1); await frames(5); print("gone ", N.gone, " why not: ", F.why_not()); F.alone = 1.95; M.day.advance(0.1); await frames(30); print("new lioness ", F.her_name, " gone ", N.gone, " at %.0f m, visible %s" % [N.me.position.distance_to(L.position), N.me.visible])
	# awake for one minute: what it costs
	L.hunt.food = 1.0; L.hunt.water = 1.0; M.day.frozen = false; M.day.hour = 9.0; await frames(3600); print("one real minute standing: food %.3f water %.3f" % [1.0 - L.hunt.food, 1.0 - L.hunt.water]); M.day.frozen = true
	# they drink by themselves when he brings them to water
	for c in M.crocs: c.set_physics_process(false)
	var p := Savanna.pools[0]; put(Vector2(p.x - 31.0, p.y), PI / 2); N.me.global_position = L.position + Vector3(-3, 0.3, 2); for c in F.cubs: c.me.queue_free(); c.queue_free()
	F.cubs.clear(); F.add_cub(0.7, true, "", L.position + Vector3(-2, 0.3, -2)); N.me.hunt.water = 0.2; F.cubs[0].me.hunt.water = 0.2; await frames(60 * 40); print("brought to water: her %.2f, cub %.2f" % [N.me.hunt.water, F.cubs[0].me.hunt.water])
func call_test() -> void:
	var F: Life = M.life; var N: Mate = M.mate; put(Vector2(0, 20)); L.auto = {x = 0.0}; F.add_cub(0.8, true, "", L.position + Vector3(8, 0.2, 60)); F.add_cub(0.8, false, "", L.position + Vector3(-45, 0.2, 10)); N.me.global_position = Vector3(90, M.world.ground(90, 60) + 0.2, 60); N._enter(Mate.STAY); await frames(30)
	var gap := func() -> Array: return [snappedf(N.me.position.distance_to(L.position), 0.1)] + F.cubs.map(func(c: Cub) -> float: return snappedf(c.me.position.distance_to(L.position), 0.1))
	print("before ", gap.call()); F.call_family(); for i in 5: await frames(300); print("after %d s " % (i * 5 + 5), gap.call(), " ", N.status())
func paws() -> void:
	var F: Life = M.life; var N: Mate = M.mate; C.locked = true; L.auto = {x = 0.0}; put(Vector2(0, 0)); await frames(20); for i in 3: F.add_cub([0.5, 0.9, 1.6][i], i != 1, "", L.position + Vector3(-1.5 + i * 1.6, 0.1, 3.2))
	N.set_physics_process(false); N.me.auto = {x = 0.0}; N.me.global_position = L.position + Vector3(2.6, 0.1, 0.8); for c in F.cubs: c.set_physics_process(false); c.me.auto = {x = 0.0}
	for q in [[N.me, 0.85, 0.8, 1.0], [F.cubs[0].me, 0.4, 0.7, 0.9], [F.cubs[1].me, 0.9, 0.9, 1.0], [F.cubs[2].me, 0.05, 0.3, 0.5]]: q[0].hunt.food = q[1]; q[0].hunt.water = q[2]; q[0].health = q[3]
	await frames(90); C.fov = 50.0; C.global_position = L.position + Vector3(1.0, 2.3, 8.6); C.look_at(L.position + Vector3(0.6, 0.6, 0)); M.hud.visible = true; M.day.hour = 9.0; M.day.apply(); await snap("paws_day")
	C.global_position = L.position + Vector3(5.0, 5.0, 26.0); C.look_at(L.position + Vector3.UP); await snap("paws_far"); C.global_position = L.position + Vector3(1.0, 2.3, 8.6); C.look_at(L.position + Vector3(0.6, 0.6, 0)); M.day.hour = 23.0; M.day.apply(); await frames(60); await snap("paws_night")
## Hyenas and cubs. alone / big / roar / den / hide / guarded, lioness with "mate" and "near".
func lone(a: PackedStringArray) -> void:
	var F: Life = M.life; var c: Clan = M.herds[6]; var at := Vector2(-60, -90); L.auto = {x = 0.0}; M.day.frozen = false; M.day.hour = 9.0; put(at + (Vector2(6, 0) if a.has("guarded") else Vector2(75, 30) if a.has("near") else Vector2(150, 60))); await frames(10)
	for h in M.herds: if h != c: h.set_physics_process(false)
	var p := at if not a.has("home") else Savanna.DEN; var q := F.add_cub(2.4 if a.has("big") else 0.6, true, "", Vector3(p.x, M.world.ground(p.x, p.y) + 0.2 if not a.has("home") else Savanna.DEN_FLOOR + 0.1, p.y)); q.order = Cub.WAIT; q.me.pose = 2; if a.has("mate"): M.mate.me.global_position = L.position + Vector3(2, 0.3, 0)
	F.note.connect(func(t: String) -> void: print("   note ", t)); c.after.connect(func(_l: Lion) -> void: print("   they go after the cub")); c._rest = 0.0; if not a.has("hide"): q.order = Cub.AUTO; q.set_meta("slow", true)
	var hc := c.centre; for m in c.members: m.position += Vector3(p.x - hc.x - 25.0, 0, p.y - hc.y - 25.0)
	c.home = p + Vector2(-25, -25); c.anchor = c.home; var done := false; var top := 0.0; var shot_ := false
	for i in 60 * 34:
		if not is_instance_valid(q): print("   cub gone at %.0f s" % (i / 60.0)); done = true; break
		if a.has("roar") and q.threat > 0.0 and i % 200 == 100: put(Vector2(q.me.position.x + 30, q.me.position.z)); L.auto = {x = 0.0, roar = true}
		await frames(1); if not is_instance_valid(q): continue
		top = maxf(top, q.me.speed); var g := INF; for m in c.members: if m.alive(): g = minf(g, m.position.distance_to(q.me.position))
		if g < 1.5 and not shot_ and q.me.health < 0.8: shot_ = true; M.hud.visible = true; C.locked = true; C.fov = 45.0; var o: Vector3 = q.me.position + Vector3(4.5, 2.0, 4.5); o.y = maxf(o.y, M.world.ground(o.x, o.z) + 1.0); C.global_position = o; C.look_at(q.me.position + Vector3.UP * 0.4); await snap("lone_attack")
		if i % 240 == 0: print("  %d s  health %.2f threat %.1f nearest %.0f m, to lion %.0f, fleeing hyenas %d, cub speed %.1f" % [i / 60, q.me.health, q.threat, g, q.me.position.distance_to(L.position), c.members.filter(func(m: Prey) -> bool: return m.state == Prey.FLEE).size(), q.me.speed])
	print("RESULT ", "killed" if done else "alive %.2f" % q.me.health, ", top speed %.1f" % top)
func order_test() -> void:
	var F: Life = M.life; L.auto = {x = 0.0}; put(Vector2(0, 20)); F.note.connect(func(t: String) -> void: print("   note ", t)); F.add_cub(0.05, true); F.order_cubs(); await frames(200); F.cubs[0].age = 0.2; F.add_cub(0.7, false); await frames(60)
	var gap := func() -> Array: return F.cubs.map(func(c: Cub) -> float: return snappedf(c.me.position.distance_to(L.position), 0.1))
	F.order_cubs(); print("from the den ", gap.call()); await frames(60 * 14); print("after 14 s ", gap.call()); for i in 480: L.auto = {x = 0.0, y = -1.0, yaw = 1.2}; await frames(1)
	print("walking ", gap.call()); L.auto = {x = 0.0}; F.order_cubs(); await frames(60); for i in 600: L.auto = {x = 0.0, y = -1.0, yaw = 1.2}; await frames(1)
	print("told to hide, he walks on ", gap.call(), " lying ", F.cubs.map(func(c: Cub) -> int: return c.me.pose)); L.auto = {x = 0.0}; F.call_family(); await frames(600); print("called again ", gap.call())
const MOODS := ["calm", "warn", "advance", "fight", "leave"]
func rivals(a: PackedStringArray) -> void:
	var P: Prides = M.prides; var F: Life = M.life; L.auto = {x = 0.0}; P.next = 999.0; var t0 := Engine.get_physics_frames(); var secs := func() -> String: return "%.0fs" % ((Engine.get_physics_frames() - t0) / 60.0)
	for sg in [F.note, P.note]: sg.connect(func(t: String) -> void: print("   ", secs.call(), " note ", t))
	P.ground.connect(func(n: String, _t: String) -> void: print("   ", secs.call(), " border ", n)); F.died.connect(func(c: String, _h: Variant) -> void: print("   ", secs.call(), " DIED: ", c)); F.chapter.connect(func(h: String, _t: String) -> void: print("   ", secs.call(), " CHAPTER ", h); get_tree().paused = false; M.screens._resume())
	var state := func() -> String:
		var g: Pride = P._near; return "me %.2f her %s | %s" % [F.health, "%.2f" % M.mate.me.health if M.mate and not M.mate.gone else "-", "nobody" if g == null else "%s %s d=%.0f edge=%.2f %s" % [g.name, MOODS[g.mood], P.rival_near(L.position, 999.0).position.distance_to(L.position) if P.rival_near(L.position, 999.0) else -1.0, g.edge(), g.bodies.map(func(b: Rival) -> float: return snappedf(b.me.health, 0.01))]]
	var together := func(at: Vector2) -> void:
		put(at); if M.mate: M.mate.me.global_position = L.global_position + Vector3(2.5, 0.2, 1)
	var strike := func() -> void:
		var r := P.rival_near(L.position, 80.0); if r == null: L.auto = {x = 0.0}; return
		var v := r.position - L.position; var d := v.length(); L.auto = {x = 0.0, y = -1.0 if d > 1.7 else -0.12, yaw = atan2(-v.x, -v.z), sprint = d > 8.0, attack = d < 2.0 and Engine.get_physics_frames() % 75 == 0}
	if a.has("border") or a.has("pack"):
		var g: Pride = P.list[0 if a.has("pack") else 1]; g.at = g.centre; g.goal = g.at; g._wait = 9999.0; var e := (Prides.HOME - g.centre).normalized(); together.call(g.centre + e * (g.radius + 12.0)); await frames(60)
		for i in 60 * 110:
			var v := g.at - Vector2(L.position.x, L.position.z); var near := g.mood != Pride.CALM
			if a.has("pack"): L.auto = {x = 0.0} if near else {x = 0.0, y = -1.0, yaw = atan2(-v.x, -v.y), sprint = true}
			elif not near and i < 60 * 40: L.auto = {x = 0.0, y = -1.0, yaw = atan2(-v.x, -v.y), sprint = true}
			else: L.auto = {x = 0.0, y = -1.0, yaw = atan2(v.x, v.y), sprint = true}
			await frames(1); if i % 300 == 0: print(secs.call(), " ", state.call())
			if F.over: break
			if g.mood == Pride.FIGHT and g.t > 3.0 and g.t < 3.02: await snap("rival_pack")
	elif a.has("duel"):
		var g := P.arrive(2 if a.has("two") else 1); together.call(Vector2(-15, 5)); g.at = Vector2(-15, -55); g.goal = g.at; await frames(100); var shot := 0
		for i in 60 * 120:
			if g.mood >= Pride.ADVANCE or i > 60 * 20: strike.call()
			await frames(1); if i % 300 == 0: print(secs.call(), " ", state.call())
			if DisplayServer.get_name() != "headless" and g.bodies.size() and shot < 5 and (shot == 0 and g.mood == Pride.WARN and g.t > 2.0 or g.mood == Pride.FIGHT and g.t > 2.5 * shot): shot += 1; await snap("rival_%d" % shot)
			if F.over or not P.list.has(g): break
		print("end ", secs.call(), " ", state.call(), " gone ", not P.list.has(g))
	elif a.has("roar"):
		var g := P.arrive(1); together.call(Vector2(-15, 5)); g.at = Vector2(-15, -230); print("they come, edge ", g.edge())
		for k in 5: await frames(60 * 6); L.auto = {x = 0.0, roar = true}; await frames(2); L.auto = {x = 0.0}; print(secs.call(), " roared, at ", g.at, " doubt %.2f" % g.doubt, " here ", P.list.has(g), " ", MOODS[g.mood])
	elif a.has("newmales"):
		F.male = false; F.his_name = "Zuri"; F.begin(); F.add_cub(0.2, true); await frames(30); P.arrive(2); put(Vector2(-300, 280)); M.mate.me.global_position = Vector3(-46, 6, 26); print("with ", F.her_name)
		for i in 45: M.day.advance(0.04); L.hunt.food = 1.0; L.hunt.water = 1.0; await frames(20)
		print("now with ", F.her_name, " gone ", M.mate.gone, " male ", M.mate.me.male, " taken ", P.taken, " cubs ", F.cubs.size(), " groups ", P.list.size()); for l in F.story: print("  story ", l)
	elif a.has("raid"):
		F.add_cub(0.2, true); F.add_cub(0.3, false); await frames(30); var g := P.arrive(2); put(Vector2(-300, 280)); if M.mate and not M.mate.gone: M.mate.me.global_position = Vector3(-46, 6, 26)
		for i in 60: M.day.advance(0.04); await frames(20); if i % 6 == 0: print("+%.2f d" % (i * 0.04), " at ", g.at, " claim %.2f" % g.claim, " cubs ", F.cubs.size(), " taken ", P.taken, " her ", M.mate.gone if M.mate else "-")
		F.health = 1.0; L.hunt.food = 1.0; L.hunt.water = 1.0; var d := Save.take(M); print("saved ", JSON.stringify(d.prides).length(), " bytes"); Save.put(M, JSON.parse_string(JSON.stringify(d))); await frames(30); print("back: taken ", P.taken, " prides ", P.list.map(func(p: Pride) -> String: return p.name))
		g = P.list.filter(func(p: Pride) -> bool: return p.nomads)[0]; for c in g.cards: c.hp = 0.6
		put(Prides.GATE + Vector2(45, -25)); for i in 60 * 80:
			strike.call(); F.health = maxf(F.health, 0.6); await frames(1); if i % 600 == 0: print(secs.call(), " ", state.call())
			if not P.list.has(g): break
		print("won back: taken ", P.taken, " her gone ", M.mate.gone if M.mate else "-"); for l in F.story: print("  story ", l)
	elif a.has("cubs"):
		F.add_cub(1.0, true); F.add_cub(0.6, false); await frames(20); put(Vector2(150, -150)); for i in 2: F.cubs[i].me.global_position = Vector3(20 + i * 2, M.world.ground(20 + i * 2, 10) + 0.1, 10)
		if M.mate: M.mate.me.global_position = Vector3(24, M.world.ground(24, 14) + 0.1, 14)
		var g := P.arrive(2); g.at = Vector2(40, -45); g.goal = g.at; for i in 60 * 60: await frames(1); if i % 300 == 0: print(secs.call(), " ", state.call(), " cubs ", F.cubs.map(func(c: Cub) -> String: return "%s %.2f" % [c.me.position.round(), c.me.health]))
	elif a.has("chart"):
		for p in P.list: p.met = true
		P.list[1].yours = true; P.bearing = Vector2(200, 5); P.bearing_t = 20.0; M.walked.fill(255); put(Vector2(-15, 5)); await frames(30); await snap("rival_hud"); M.screens._chart(); await frames(20); await snap("rival_chart")
	elif a.has("quiet"):
		put(Vector2(0, 0)); P.next = 0.0; var seen := {}
		for i in 400: M.day.advance(0.03); F.health = 1.0; L.hunt.food = 1.0; L.hunt.water = 1.0; await frames(4); seen[P.list.size()] = seen.get(P.list.size(), 0) + 1
		print("12 days: group counts ", seen, " hold %.2f" % P.hold, " taken ", P.taken); for l in F.story: print("  story ", l)

func create_test() -> void:
	var U: Screens = M.screens; var F: Life = M.life; U.title(); await frames(30); U._create(); LionPage._hold = 999.0; LionPage._turn = 4.75; await frames(40); await snap("make_start"); var i := 0
	for q in [[true, -1.0, 0, 0.1], [true, 1.0, 1, 1.0], [true, 0.0, 2, 0.5], [true, 1.0, 3, 0.8], [false, -1.0, 1, 0.2], [false, 1.0, 3, 0.9]]:
		F.male = q[0]; F.genes = Genes.plain(); F.genes.merge({build = q[1], kind = [q[2], q[2]], fur = q[3], reach = q[3], seed = 5.0}, true)
		LionPage._grown = i < 4; U._create(); LionPage._hold = 999.0; LionPage._turn = 4.75; await frames(40); await snap("make_%d" % i); i += 1
	F.male = true; LionPage._grown = true; U._create(); LionPage._grown = false; F.begin(); await frames(5); print("CREATE after begin: age ", F.age, " size ", snappedf(L.size, 0.01), " wanted ", snappedf(Life.size_at(F.age, true) * Life.frame(F.genes), 0.01))
func breed_test() -> void:
	seed(4); var F: Life = M.life; L.auto = {x = 0.0}
	for q in [[1.0, 1.0], [-1.0, -1.0], [1.0, -1.0]]:
		var s := []; for k in 9: s.append(snappedf(Genes.mix({build = q[0], fur = 0.2}, {build = q[1], fur = 0.8}).build, 0.01))
		print("parents ", q, " cubs ", s)
	F.note.connect(func(t: String) -> void: print("   note ", t)); F.chapter.connect(func(h: String, t: String) -> void: print("   CHAPTER ", h, " / ", t.replace("\n", " ")); get_tree().paused = false; M.screens._resume())
	F.male = false; F.his_name = "Zuri"; F.genes.build = 1.0; F.begin(); print("you ", F.his_name, " mane ", L.rig.skel.get_node("Mane").visible, " | companion ", F.her_name, " mane ", M.mate.me.rig.skel.get_node("Mane").visible); put(Vector2(0, 5)); F.expecting = 0.1; M.day.advance(0.05); await frames(10); M.day.advance(0.1); await frames(10); print("away from den, cubs ", F.cubs.size())
	L.global_position = Vector3(Savanna.DEN.x, Savanna.DEN_FLOOR + 0.1, Savanna.DEN.y); await frames(10); M.day.advance(0.01); await frames(20); print("in den, cubs ", F.cubs.map(func(c: Cub) -> String: return "%s %s %s food %.2f" % [c.called, Genes.build_word(c.me.genes), Genes.coat_word(c.me.genes), c.me.hunt.food]))
	put(Vector2(80, 60)); for k in 6: M.day.advance(0.4); L.hunt.food = 1.0; L.hunt.water = 1.0; await frames(5); print("away %.1f d, milk " % (0.4 * (k + 1)), F.cubs.map(func(c: Cub) -> bool: return c.milk()), " health ", F.cubs.map(func(c: Cub) -> float: return snappedf(c.me.health, 0.01)), " unfed ", F.cubs.map(func(c: Cub) -> float: return snappedf(c._unfed, 0.01)), " age ", snappedf(F.cubs[0].age, 0.01), " far ", snappedf(F.cubs[0].me.position.distance_to(L.position), 0.1))
	F.cubs.clear(); F.add_cub(2.0, true); var g := F.add_cub(2.2, false); print("heir ", F.heir().called, " want ", g.called); var d: Dictionary = JSON.parse_string(JSON.stringify(Save.take(M))); F.genes = Genes.plain(); F.male = true; Save.put(M, d); print("loaded: male ", F.male, " build ", F.genes.build, " cub same ", is_equal_approx(F.cubs[1].me.genes.build, g.me.genes.build) if is_instance_valid(g) else F.cubs[1].me.genes)
	d.life.erase("male"); d.life.erase("genes"); d.life.erase("her_genes"); d.erase("prides"); for q in d.life.cubs: q.erase("genes")
	Save.put(M, d); print("old save: male ", F.male, " ", F.genes); F.male = false; F.apply(); F.carry_on(F.heir()); print("carried on as ", F.his_name, " with ", F.her_name)

func builds_test(a: PackedStringArray) -> void:
	var F: Life = M.life; var only := [-1.0, 0.0, 1.0]; for k in 3: if a.has("b%d" % k): only = [k - 1.0]
	for b in ([-1.0, 0.0, 1.0] if only.size() == 3 else []):
		F.genes = Genes.plain(); F.genes.build = b; F.apply(); put(Vector2(200, -200)); var top := 0.0; var t := 0.0; L.winded = false
		for i in 60 * 20: L.auto = {x = 0.0, y = -1.0, yaw = 0.6, sprint = true, flat = true}; await frames(1); top = maxf(top, L.speed); t += 1.0 / 60.0 if L.speed > 9.0 else 0.0
		print("build %+.0f  top %.1f km/h, runs %.1f s, size %.3f" % [b, top * 3.6, t, L.size])
	for kind in ["buffalo"]:
		for b in only:
			seed(11); F.genes = Genes.plain(); F.genes.build = b; F.apply(); var got := 0; var n := 0; var h: Herd
			for g in M.herds: if g.kind == kind and h == null: h = g
			for m: Prey in h.members.slice(0, 7):
				if not m.alive(): continue
				put(m.p2() + Vector2(1.6, 0.3), PI * 0.5); L.hunt.food = 1.0; await frames(1); L.hunt._seize(m); n += 1
				for i in 60 * 25:
					L.auto = {x = 0.0, attack = i % 38 == 0}; await frames(1); if L.hunt.state != Hunt.HOLD: break
				got += int(m.down()); L.hunt.let_go(); L.auto = {x = 0.0}; await frames(70); if m.down(): m.life = 1.0; m.state = Prey.GRAZE; m.meat = 0.0
			print("%s build %+.0f  brought down %d of %d" % [kind, b, got, n])
func cost5() -> void:
	var P: Prides = M.prides; P.next = 999.0; L.auto = {x = 0.0}; Engine.max_fps = 0
	for near in [false, true]:
		var g: Pride = P.list[0]; g.at = Vector2(g.centre if near else Vector2(-300, 300)); g.goal = g.at; g._wait = 9999.0; put(g.centre + Vector2(-95, 60)); M.life.health = 1.0; await frames(200); var t := Time.get_ticks_usec(); var f0 := Engine.get_frames_drawn(); await frames(420); print("pride near ", near, " bodies ", g.bodies.size(), " %.1f fps" % ((Engine.get_frames_drawn() - f0) * 1e6 / (Time.get_ticks_usec() - t)), " physics %.1f ms" % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0))

func roles(a: PackedStringArray) -> void:
	var P: Prides = M.prides; var F: Life = M.life; var S: Mate = M.sister; var H: Mate = M.mate; P.next = 999.0; L.auto = {x = 0.0}
	for sg in [F.note, P.note, H.note, S.note]: sg.connect(func(t: String) -> void: print("   note ", t))
	F.male = not a.has("female"); F.his_name = "Jabari" if F.male else "Zuri"; F.begin(); put(Vector2(0, 5)); H.revive(L.global_position + Vector3(2, 0.2, 1)); S.revive(L.global_position + Vector3(-2, 0.2, 1)); F.apply(); await frames(120); await snap("role_pride")
	var who := func() -> String: return "%s %s %s d=%.0f food %.2f | %s %s d=%.0f food %.2f | hold %.2f" % [F.her_name, "m" if H.me.male else "f", H.status(), H.me.position.distance_to(L.position), H.me.hunt.food, F.sis_name, S.status(), S.me.position.distance_to(L.position), S.me.hunt.food, P.hold]
	if a.has("night"):                                                    # the male on his round
		M.day.hour = 20.0; M.day.apply(); P.marks.fill(0.1); F.expecting = 0.8; for i in 60 * 260: await frames(1); if i % 1800 == 0: print("%ds " % (i / 60), who.call(), " marks ", P.marks.map(func(m: float) -> float: return snappedf(m, 0.1)))
		F.call_family(); await frames(60 * 40); print("called ", who.call())
	elif a.has("alone"):                                                  # hungry lionesses, resting lion
		put(Vector2(-26, -25)); H.me.global_position = L.global_position + Vector3(2, 0.2, 1); S.me.global_position = L.global_position + Vector3(-2, 0.2, 1); H.me.hunt.food = 0.4; S.me.hunt.food = 0.4
		for i in 60 * 170:
			await frames(1); if i % 900 == 0: print("%ds " % (i / 60), who.call())
			if H.me.hunt.food > 0.6 or S.me.hunt.food > 0.6: print("fed after %ds" % (i / 60)); break
	elif a.has("meat"):
		var h: Herd = M.herds[0]; var m := h.members[0]; put(Vector2(120, 60)); m.position = L.position + Vector3(2.2, 0, 0); m.die() if m.has_method("die") else null; m.state = Prey.DEAD; m.life = 0.0; m.rig.fall = 1.0; m.rig.graze = 0.0; h.centre = m.p2(); L.hunt.food = 0.4; S.me.hunt.food = 0.4; H.me.hunt.food = 0.4; H.me.global_position = L.global_position + Vector3(-4, 0.2, 3); S.me.global_position = L.global_position + Vector3(-5, 0.2, -3); H._called = 60.0
		for i in 60 * 22: L.auto = {x = 0.0, eat = true, attack = i % 40 == 0}; await frames(1); if i % 180 == 0: print("%ds me %.2f share %.1f " % [i / 60, L.hunt.food, L.hunt.share], who.call())
		await snap("role_meat")
	elif a.has("hunt2"):
		M.day.hour = 9.0; put(Vector2(-26, -20)); H.me.global_position = L.global_position + Vector3(2, 0.2, 1); S.me.global_position = L.global_position + Vector3(-2, 0.2, 1); S.ask(); H.ask(); for i in 60 * 60: await frames(1); if i % 600 == 0: print("%ds " % (i / 60), who.call(), " wings ", H._turn, " ", S._turn)
	elif a.has("mark"):
		P.marks.fill(0.2); put(P.post(2) + Vector2(3, 3)); await frames(40); print("prompt: ", M.hud._tags_text() if M.hud.has_method("_tags_text") else P.can_mark()); P.mark_here(); await frames(40); view(L.position, L.heading, Vector3(3.6, 1.0, 1.4), 0.8); C.set_process(false); C.set_physics_process(false); await snap("role_mark"); print("marks ", P.marks); C.set_process(true); C.set_physics_process(true); put(Vector2.ZERO); await frames(20); P.mark_here(); M.screens._chart(); await frames(20); await snap("role_chart"); M.screens._resume(); M.screens._journal(); await frames(20); await snap("role_journal"); M.screens._resume(); M.screens._pause(); await frames(10); await snap("role_pause"); get_tree().paused = false
	elif a.has("grow"):
		S.die(); S.me.visible = false; F.add_cub(3.55, false, "Neema"); F.add_cub(3.55, true, "Kito"); M.day.advance(0.3); await frames(30); print("sister now ", F.sis_name, " gone ", S.gone, " cubs ", F.cubs.size())
		H.me.health = 0.0; M.day.advance(0.01); await frames(20); print("after the companion dies: ", F.her_name, " gone ", H.gone, " sister gone ", S.gone)
		var d: Dictionary = JSON.parse_string(JSON.stringify(Save.take(M))); Save.put(M, d); await frames(20); print("saved and back: ", who.call()); d.erase("sister"); d.life.erase("sis_name"); d.prides.erase("marks"); d.prides.hold = 0.4; Save.put(M, d); await frames(20); print("old save: ", who.call())
		for q in F.cubs.duplicate(): q.me.queue_free(); q.queue_free()
		F.cubs.clear(); F.add_cub(2.0, not F.male, "Other"); F.die("age"); await frames(5); F.carry_on(F.heir()); M.screens._resume(); await frames(30); print("lives on as ", F.his_name, " male ", F.male, " with ", who.call())

## Black outlines of the lion for the logo: no light, white behind.
func logo() -> void:
	M.life.set_physics_process(false); M.hud.visible = false; C.locked = true; C.set_process(false); C.set_physics_process(false); put(Vector2(0, 0), 0.0); var g := Genes.plain(); g.fur = 0.75; L.genes = g; L.set_size(1.0); L.rig.set_age(8.0, true)
	L.auto = {x = 0.0, look = Vector3(0, 0.12, -1).normalized()}; await frames(150)
	for n in M.find_children("*", "VisualInstance3D", true, false): if not L.is_ancestor_of(n): n.visible = false
	for n in M.find_children("*", "CanvasLayer", true, false): n.visible = false
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color.WHITE; e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; C.environment = e
	for q in [["stand", false, 0.0], ["roar", true, 0.0], ["roar34", true, 0.5], ["head", true, 0.0], ["headshut", false, 0.0]]:
		L.auto = {x = 0.0, look = Vector3(0, 0.22 if q[1] else 0.05, -1).normalized(), roar = q[1]}; await frames(2); L.auto.roar = false; await frames(75 if q[1] else 30)
		var head: bool = q[0].begins_with("head"); var mid := L.position + Vector3(0, 0.62, 0.0) if not head else L.position + Vector3(0, 1.0, -0.75); C.fov = 12.0
		C.global_position = mid + Vector3(cos(q[2]), 0.02, -sin(q[2])) * (13.5 if not head else 7.0); C.look_at(mid); await snap("logo_" + q[0]); await frames(200)
	for i in 100: L.auto = {x = 0.0, y = -1.0, yaw = 0.0, look = Vector3(0, 0.05, -1).normalized()}; await frames(1)
	for k in 8:
		for i in 7: L.auto = {x = 0.0, y = -1.0, yaw = 0.0, look = Vector3(0, 0.05, -1).normalized()}; await frames(1)
		var mid := L.position + Vector3(0, 0.62, 0.0); C.fov = 9.0; C.global_position = mid + Vector3(cos(0.12), 0.0, -sin(0.12)) * 13.5; C.look_at(mid); await snap("logo_walk%d" % k)
func settings(a: PackedStringArray) -> void:
	var U: Screens = M.screens; put(Vector2(-6, -20)); L.auto = {x = 0.0}; await frames(60); Options.v = Options.DEF.duplicate(); Options.keys = {}; Options.bind(); Options.apply(M)
	if a.has("cost"):
		for q in [["balanced", {}], ["far shadows", {shadows = 3}], ["thick grass", {grass = 2}], ["best edges", {edges = 2}], ["all three", {shadows = 3, grass = 2, edges = 2}], ["all three, sharpness 80%", {shadows = 3, grass = 2, edges = 2, sharp = 2}]]:
			Options.v = Options.DEF.duplicate(); Options.v.merge(q[1], true); Options.apply(M); get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if q[1].has("sharp") else Viewport.SCALING_3D_MODE_BILINEAR; get_viewport().scaling_3d_scale = 0.8 if q[1].has("sharp") else 1.0
			await frames(30); var t := Time.get_ticks_usec(); await frames(100); print("%s: %.1f fps" % [q[0], 100e6 / (Time.get_ticks_usec() - t)])
		return
	if a.has("look"):
		for i in 6: SettingsPage.tab = i; U._settings("pause"); await frames(12); await snap("set_%d" % i)
		U._resume()
		for i in 3:
			for k in Options.LOOKS[i]: Options.v[k] = Options.LOOKS[i][k]; Options.apply(M, k)
			await frames(20); await snap("set_look%d" % i); var t := Time.get_ticks_usec(); await frames(90); print("look %d: %.1f fps" % [i, 90e6 / (Time.get_ticks_usec() - t)])
		for i in [0, 3]: Options.v.size = i; Options.v.colours = 1; Options.v.rate = true; M.hud.fresh(); await frames(30); await snap("set_size%d" % i)
		return
	U._settings("pause"); await frames(4); var P := SettingsPage.now; var tree := get_tree()
	print("buses ", range(AudioServer.bus_count).map(func(i: int) -> String: return AudioServer.get_bus_name(i))); var by := {}
	for n in M.find_children("*", "AudioStreamPlayer3D", true, false) + M.find_children("*", "AudioStreamPlayer", true, false): by[String(n.bus)] = by.get(String(n.bus), 0) + 1
	print("sounds on each ", by)
	P._set_to("lions", 0.5); print("lions at half: %.2f" % AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Lions"))); P._set_to("quiet", true); M.notification(NOTIFICATION_APPLICATION_FOCUS_OUT); print("away: %.2f" % AudioServer.get_bus_volume_linear(0)); M.notification(NOTIFICATION_APPLICATION_FOCUS_IN); print("back: %.2f" % AudioServer.get_bus_volume_linear(0))
	P._set_to("shadows", 0); print("shadows off ", not M.day.sun.shadow_enabled, ", mixed look ", Options.look()); P._set_to("bright", 1.2); print("brightness ", M.day.env.adjustment_brightness)
	# keys: mark to R, which roar had
	SettingsPage.tab = 3; P._fill(); await frames(2); var press := func(k: int) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = true; Input.parse_input_event(e); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e)
	var cap := func(x: String) -> Button: return P._body.get_children().filter(func(n: Node) -> bool: return n.get_meta("action", "") == x and not n.is_queued_for_deletion())[0]
	cap.call("mark").pressed.emit(); press.call(KEY_R); await frames(3); print("mark ", Options.key("mark"), " roar ", Options.key("roar"), " | ", P._why.text)
	cap.call("sprint").pressed.emit(); press.call(KEY_C); await frames(3); print("run ", Options.key("sprint"), " stalk keys ", InputMap.action_get_events("stalk").map(func(e: InputEvent) -> String: return e.as_text())); cap.call("jump").pressed.emit(); press.call(KEY_UP); await frames(2); print("arrow: ", P._why.text); press.call(KEY_ESCAPE); await frames(2); print("esc while choosing: page ", U.page, " leap ", Options.key("jump"))
	print(Options.words("A fresh mark (L). Answer them (R). Stand close and press B.")); print("guide: ", U._caps("Ctrl or C"), " / ", U._caps("Shift"), " / ", U._caps("W A S D"), " / ", U._caps("Tab, right click"))
	P.leave(); await frames(3); print("back to ", U.page, ", file kept ", FileAccess.file_exists(Options.FILE)); U._resume(); var kept: Dictionary = Options.v.duplicate(); Options.v = Options.DEF.duplicate(); Options.keys = {}; Options.read(); print("read back same ", Options.v == kept, " keys ", Options.keys)
	var f := FileAccess.open(Options.FILE, FileAccess.WRITE); f.store_string("[settings]\nall=\"loud\"\nshadows=99\nbright=-4.0\nmouse=1.5\n[keys]\nroar=\"x\"\n"); f.close(); Options.read(); print("damaged file: all ", Options.v.all, " shadows ", Options.v.shadows, " bright ", Options.v.bright, " mouse ", Options.v.mouse, " keys ", Options.keys)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Options.FILE)); Options.read(); Options.apply(M)
	# press once to run and stalk, with real keys
	Options.v.run_once = true; Options.v.stalk_once = true; L.auto = {}; var hold := func(k: int, d: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d; Input.parse_input_event(e)
	hold.call(KEY_W, true); await frames(40); hold.call(KEY_SHIFT, true); await frames(5); hold.call(KEY_SHIFT, false); await frames(120); print("run after one press: %.1f m/s" % L.speed); hold.call(KEY_W, false); await frames(90); hold.call(KEY_W, true); await frames(60); print("walks again after stopping: %.1f m/s" % L.speed); hold.call(KEY_CTRL, true); await frames(5); hold.call(KEY_CTRL, false); await frames(90); print("stalks after one press: %.1f m/s, low %.2f" % [L.speed, L.rig.stalk]); hold.call(KEY_W, false); Options.v = Options.DEF.duplicate(); L.auto = {x = 0.0}
	for w in 3: Options.v.need = w; L.hunt.food = 1.0; L.hunt.water = 1.0; Life._live(L, 1.0, 1.0); print("needs %d: after a day food %.2f water %.2f" % [w, L.hunt.food, L.hunt.water])
	Options.v.need = 1
	for w in 3: Options.v.wounds = w; var h: float = M.life.health; M.life._on_hurt(0.1); print("wound %d: %.3f" % [w, h - M.life.health])
	Options.v.wounds = 1; print("autosave ", Options.save_every(), " day ", Options.day_minutes())
func moms(a: PackedStringArray) -> void:
	var F: Life = M.life; var N: Mate = M.mate; var T: Mate = M.sister; M.prides.next = 999.0; L.auto = {x = 0.0}; F.male = not a.has("female"); F.his_name = "Jabari" if F.male else "Zuri"; F.begin(); put(Vector2(0, 5)); await frames(30)
	F.note.connect(func(t: String) -> void: print("   note ", t)); N.note.connect(func(t: String) -> void: print("   note ", t)); T.note.connect(func(t: String) -> void: print("   note ", t)); F.chapter.connect(func(t: String, x: String) -> void: print("   CHAPTER ", t, " / ", x.replace("\n", " ")))
	var full := func() -> void: for l in [L, N.me, T.me]: l.hunt.food = 1.0; l.hunt.water = 1.0
	var line := func(t: String) -> void: print(t, " | due %.2f %.2f %.2f | milk %s %s %s | modes %d %d | cubs %s" % [F.due(0), F.due(1), F.due(2), F.milks(0), F.milks(1), F.milks(2), N.mode, T.mode, F.cubs.map(func(c: Cub) -> String: return "%s:%d %.2f%s" % [c.called, c.dam, c.age, "" if c.milk() or c.age >= Cub.DEN_AGE else "!"])])
	if a.has("sexes"):
		var sons := 0; var all := 0; var mixed := {}
		for i in 60:
			F._birth(1); var m := F.cubs.filter(func(c: Cub) -> bool: return c.male).size(); sons += m; all += F.cubs.size(); mixed["%d of %d" % [m, F.cubs.size()]] = mixed.get("%d of %d" % [m, F.cubs.size()], 0) + 1
			for c in F.cubs: c.me.queue_free(); c.queue_free()
			F.cubs.clear(); M.screens._resume(); await frames(2)
		print("sons %d of %d cubs, litters by sons " % [sons, all], mixed); F._birth(1); await frames(100); await snap("birth"); return
	if a.has("crowd"):
		for i in 8: F.add_cub(0.05 if i < 4 else 0.9, i % 2 == 0, "", Vector3.INF if i < 4 else L.position + Vector3(i - 6, 0.2, 2.5), {}, 1 + i % 2)
		N.to_den(); T.to_den(); await frames(120); M.screens._journal(); await frames(10); await snap("moms_journal"); M.screens._resume(); var t := Time.get_ticks_usec(); await frames(200); print("eight cubs: %.1f fps" % (200e6 / (Time.get_ticks_usec() - t))); for i in 60 * 40: await frames(1); if N.at_den() and T.at_den(): break
		await frames(300); C.locked = true; C.fov = 55; C.global_position = Vector3(Savanna.DEN.x + Savanna.DEN_OUT.x * 5.4, Savanna.DEN_FLOOR + 1.7, Savanna.DEN.y + Savanna.DEN_OUT.y * 5.4); C.look_at(Vector3(Savanna.DEN.x, Savanna.DEN_FLOOR + 0.3, Savanna.DEN.y)); await frames(10); await snap("moms_den"); print("mothers apart %.1f m, from den %.1f %.1f, lying %d %d" % [N.me.position.distance_to(T.me.position), N._p(N.me).distance_to(Savanna.DEN), T._p(T.me).distance_to(Savanna.DEN), N.me.pose, T.me.pose]); return
	if F.male:
		for w in [T, N]: M.screens._resume(); await frames(5); full.call(); w.me.global_position = L.global_position + Vector3(1.8, 0.1, 0); (N if w == T else T).me.global_position = L.global_position + Vector3(-9, 0.4, 0); await frames(12); print("beside ", w.me.get_meta("called"), " prompt ", M.hud._shown, " | ", F.name_of(F.who(F.partner()))); F.court(); await frames(420); line.call("after courting"); w.me.global_position = L.global_position + Vector3(-3, 0.3, 0)
		print("again: ", F.why_not(N), " / ", F.why_not(T)); full.call(); var d: Dictionary = JSON.parse_string(JSON.stringify(Save.take(M))); Save.put(M, d); line.call("saved and back")
	else:
		F.expecting = 0.9; for i in 40: M.day.advance(0.05); full.call(); await frames(6); if F.sis_exp >= 0.0: break
		line.call("sister")
	put(Savanna.DEN + Savanna.DEN_OUT * 7.0); await frames(5)
	for i in 14:
		full.call(); M.day.advance(0.1); await frames(60 * 7); if not F.male and F.expecting >= 0.0 and F.expecting < 0.2: put(Savanna.DEN + Savanna.DEN_OUT * 2.0)
		if F.cubs.size() and F.due(0) < 0 and F.due(1) < 0 and F.due(2) < 0: break
	line.call("born"); print("born to both ", F.cubs.map(func(c: Cub) -> int: return c.dam)); await frames(120)
	if not F.male: put(Vector2(140, -60)); for i in 6: full.call(); M.day.advance(0.2); await frames(5); line.call("away %.1f d" % (0.2 * i + 0.2)); if i == 2: for c in F.cubs: c.age = 0.05
	for c in F.cubs: c.age = 0.1
	var d2: Dictionary = JSON.parse_string(JSON.stringify(Save.take(M))); Save.put(M, d2); line.call("saved and back"); d2.life.erase("sis_exp"); for q in d2.life.cubs: q.erase("dam")
	T.me.health = 0.0 if not F.male else T.me.health; N.me.health = 0.0 if F.male else N.me.health; full.call(); M.day.advance(0.01); await frames(10); line.call("one mother dies, companion now %s gone %s, second gone %s" % [F.her_name, N.gone, T.gone])
	for c in F.cubs: c.age = 0.36
	M.day.advance(0.02); await frames(60); line.call("weaned"); Save.put(M, d2); line.call("old save")
## A starving family. "real" loads a copy of a saved game, read only.
func hungry(a: PackedStringArray) -> void:
	var F: Life = M.life; var N: Mate = M.mate; var T: Mate = M.sister; M.prides.next = 999.0; L.auto = {x = 0.0}
	for q in [F, N, T]: q.note.connect(func(t: String) -> void: print("   note ", t))
	if a.has("real"): Save.put(M, JSON.parse_string(FileAccess.get_file_as_string("user://saves/auto.json"))); await frames(5)
	else:
		put(Vector2(-26, -25)); F.age = 5.0; for l in [N.me, T.me]: l.hunt.food = 0.9; l.global_position = L.global_position + Vector3(2 if l == N.me else -2, 0.3, 1.5)
		if a.has("cubs"):
			for i in 4: F.add_cub(1.1 if i < 2 else 2.1, i % 2 == 0, "", L.position + Vector3(i - 2, 0.3, 3), {}, 1).me.hunt.food = 0.1
			N.stay(); T.stay()
		if a.has("nurse"): F.add_cub(0.05, true, "", Vector3.INF, {}, 1); F.add_cub(0.05, true, "", Vector3.INF, {}, 2); N.to_den(); T.to_den(); for l in [N.me, T.me]: l.global_position = Vector3(Savanna.DEN.x + (1.0 if l == N.me else -1.0), Savanna.DEN_FLOOR + 0.2, Savanna.DEN.y); l.hunt.food = 0.3
		if a.has("close"): var wh: Herd = M.herds.filter(func(h: Herd) -> bool: return h.kind == ("impala" if a.has("imp") else "warthog"))[0]; put(wh.centre + Vector2(38, 0)); for i in F.cubs.size(): F.cubs[i].me.global_position = L.global_position + Vector3(i - 2, 0.3, 2)
		if a.has("walk"): N.me.hunt.food = 0.3; T.me.hunt.food = 0.3
		F.apply()
	var line := func(t: String) -> void: print(t, " you %.2f | " % L.hunt.food, [N, T].map(func(m: Mate) -> String: return "gone" if m.gone else "%s %.2f hp %.2f %d%s d%.0f" % [m.status(), m.me.hunt.food, m.me.health, m.mode, " duty" if m.duty else "", m.me.position.distance_to(L.position)]), " | ", F.cubs.map(func(c: Cub) -> String: return "%s %.1f food %.2f hp %.2f st%d d%.0f%s%s%s" % [c.called, c.age, c.me.hunt.food, c.me.health, c.me.hunt.state, c.me.position.distance_to(L.position), " hunts" if c._prey else "", " meal %.0f" % c._meal.position.distance_to(c.me.position) if is_instance_valid(c._meal) and c._meal else "", " threat" if c.threat > 0.0 else ""]))
	var shot := 0; line.call("start")
	for i in 60 * (int(a[a.find("for") + 1]) if a.has("for") else 240):
		if a.has("walk"): L.auto = {x = 0.0, y = -0.6, yaw = i * 0.0008}
		await frames(1); if i % 1200 == 1199: line.call("%ds" % (i / 60 + 1)); M.screens._resume()
		if a.has("pics"):
			if i == 90: await snap("names")
			for c in F.cubs: if c.me.hunt.state == Hunt.HOLD and c.me.hunt._t > 0.7 and shot < 2: shot += 1; C.locked = true; C.global_position = c.me.global_position + Vector3(3.4, 1.9, 2.4); C.look_at(c.me.global_position + Vector3.UP * 0.7); await frames(2); await snap("cubhold%d" % shot); C.locked = false; await frames(90)
	line.call("end"); print("cub kills ", F.cubs.map(func(c: Cub) -> Dictionary: return c.me.hunt.kills), " mates ", N.me.hunt.kills, T.me.hunt.kills)
## Cubs of different ages put beside prey: how well do they hold on, and how does it look?
func grip(_a: PackedStringArray) -> void:
	L.auto = {x = 0.0}; M.prides.next = 999.0; put(Vector2(-26, -25)); var F: Life = M.life
	for q in [["warthog", 1.1], ["impala", 1.5], ["warthog", 2.2], ["impala", 2.6]]:
		var h: Herd = M.herds.filter(func(x: Herd) -> bool: return x.kind == q[0])[0]; var won := 0; var shot := false; put(h.centre + Vector2(30, 0)); await frames(40)
		for n in 6:
			var c := F.add_cub(q[1], true, "", L.global_position + Vector3(2, 0.3, 0), {}, 1); c.me.hunt.food = 0.2; await frames(5); if h.alive() < 2: h._spawn(h.centre)
			var m: Prey = h.members.filter(func(x: Prey) -> bool: return x.alive())[0]
			c.me.global_position = m.global_position + Vector3(cos(m.heading), 0.1, -sin(m.heading)) * 1.5; c.me.speed = 5.0; c._prey = m; c._run_t = 0.1; c.me.hunt.tame = false; c.me.hunt._seize(m)
			for i in 60 * 25:
				await frames(1)
				if not shot and i == 70 and DisplayServer.get_name() != "headless": shot = true; C.locked = true; C.global_position = c.me.global_position + Vector3(2.6, 1.5, 2.2); C.look_at(c.me.global_position + Vector3.UP * 0.5); await frames(2); await snap("grip_%s_%d" % [q[0], int(q[1] * 10)]); C.locked = false
				if m.down(): won += 1; break
				if c.me.hunt.state == Hunt.NONE: break
			F.cubs.erase(c); c.me.queue_free(); c.queue_free(); await frames(10); M.screens._resume()
		print("%s, cub of %.1f: %d of 6 held to the end" % [q[0], q[1], won])
## Pages caught half way, to see how they move.
func motion() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var U: Screens = M.screens; put(Vector2(-6, -20)); L.auto = {x = 0.0}; await frames(90); U.moving = true
	var see := func(n: String) -> void:
		for i in 5: await get_tree().create_timer(0.07, true, false, true).timeout; get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build_tools/out/h_mo_%s%d.png" % [n, i]))
		await get_tree().create_timer(0.5, true, false, true).timeout; var kids := U.get_children().map(func(c: Node) -> String: return str(c.get_meta("page", "veil"))); print(n, " page '", U.page, "' left ", kids, " paused ", get_tree().paused)
	U._toggle("journal", U._journal); await see.call("a_journal"); U._toggle("map", U._chart); await see.call("b_map"); U._resume(); await see.call("c_close"); U._pause(); await see.call("d_pause"); U._settings("pause"); await see.call("e_settings"); SettingsPage.now._from = 0; SettingsPage.now.tab = 4; SettingsPage.now._fill(true); await see.call("f_tab"); SettingsPage.now.leave(); await see.call("g_back")
	for i in 12: U._resume(); await get_tree().create_timer(0.03, true, false, true).timeout; U._toggle("journal", U._journal); await get_tree().create_timer(0.03, true, false, true).timeout; U._toggle("journal", U._journal)
	await see.call("h_spam"); U.chapter("Two cubs", "Juma, a son"); await see.call("i_chapter"); U._resume(); await see.call("j_after"); U.title(); await see.call("k_title"); U._create(); await see.call("l_create"); U._through(func() -> void: U._resume(); U._still(false)); await see.call("m_through")
## The lion's outline through one walk, for the logo and its animation: 100 pictures, 1/60 s apart, 320 pixels to the metre. Copy them to logo_src with build_tools/logo.py --take
func stride() -> void:
	M.life.set_physics_process(false); M.hud.visible = false; C.locked = true; C.set_process(false); C.set_physics_process(false); put(Vector2(0, 0), 0.0); var g := Genes.plain(); g.fur = 1.0; g.mane = 1.0; g.build = 0.35; L.genes = g; L.set_size(1.0); L.rig.set_age(8.5, true); M.day.hour = 12.0
	L.auto = {x = 0.0}; await frames(60)
	for n in M.find_children("*", "VisualInstance3D", true, false): if not L.is_ancestor_of(n): n.visible = false
	for n in M.find_children("*", "CanvasLayer", true, false): n.visible = false
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color.WHITE; e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; C.environment = e
	C.projection = Camera3D.PROJECTION_ORTHOGONAL; C.size = 900.0 / 320.0; C.near = 0.05; var way := []; var shots: Array[Image] = []
	var step := func() -> void: L.auto = {x = 0.0, y = -1.0, yaw = 0.0, look = Vector3(0, 0.12, -1).normalized()}; await frames(1)
	for i in 120: await step.call()
	for k in 100:
		await step.call()
		var gy: float = M.world.ground(L.position.x, L.position.z); var mid := Vector3(L.position.x, gy + 0.62, L.position.z); C.global_position = mid + Vector3(9, 0, 0); C.look_at(mid); await RenderingServer.frame_post_draw; way.append(snappedf(-L.position.z, 0.001)); var im := get_viewport().get_texture().get_image(); im.resize(1600, 900); shots.append(im.get_region(Rect2i(330, 230, 940, 440)))
	for k in shots.size(): shots[k].save_png(ProjectSettings.globalize_path("res://build_tools/out/h_st%03d.png" % k))
	print("WAY ", way)
## The four types: a male and a lioness of each, then litters beside their parents, then old saves and other prides.
func coats() -> void:
	C.set_process(false); C.set_physics_process(false); var F: Life = M.life; L.auto = {x = 0.0}; M.day.hour = 6.75 if OS.get_cmdline_user_args().has("dawn") else 9.0; M.day.apply(); put(Vector2(8, 22), PI); F.set_physics_process(false); M.mate.set_physics_process(false); M.sister.away(); M.hud.visible = false; F.male = true
	var she: Lion = M.mate.me; she.auto = {x = 0.0}; F.age = 6.5; F.her_age = 5.0; await frames(40)
	for k in 4:
		F.genes = Genes.plain(); F.genes.kind = [k, k]; F.genes.reach = 0.55; F.genes.fur = 0.65; F.her_genes = Genes.wild(k); F.apply(); she.global_position = L.global_position + Vector3(-1.5, 0.05, -0.5); she.heading = PI; she.rotation.y = PI; she.rig.reset_pose(); L.pose = 0; she.pose = 0
		await frames(24); view(L.global_position + Vector3(-0.6, 0, 0), PI, Vector3(2.6, 1.0, -3.0), 0.68, 36.0); await snap("coat_%d" % k)
	var n := 4
	for q in [[Genes.WHITE, Genes.BLACK_MANE], [Genes.BROWN, Genes.GREY]]:
		F.genes = Genes.plain(); F.genes.kind = [q[0], q[0]]; F.her_genes = Genes.wild(q[1]); F.her_genes.kind = [q[1], q[1]]; F.apply(); var words := []; var got := {}
		for i in 4:
			var c := F.add_cub(0.45 if i < 2 else 1.3, i % 2 == 0, "", L.global_position + Vector3(-1.9 + i * 0.95, 0.1, 1.6), Genes.mix(F.genes, F.her_genes)); c.set_physics_process(false); c.me.auto = {x = 0.0}; c.me.heading = PI; c.me.rotation.y = PI; words.append(Genes.coat_word(c.me.genes))
		await frames(40); view(L.global_position + Vector3(-0.6, 0, 0.6), PI, Vector3(1.4, 1.6, -4.6), 0.4, 42.0); await snap("coat_%d" % n); n += 1
		for i in 1000: var w := Genes.coat_word(Genes.mix(F.genes, F.her_genes)); got[w] = got.get(w, 0) + 1
		print("litter ", words, " of a thousand ", got)
		for c in F.cubs: c.me.queue_free(); c.queue_free()
		F.cubs.clear()
	var tally := {}; for i in 3000: var w := Genes.coat_word(Genes.wild()); tally[w] = tally.get(w, 0) + 1
	print("wild lions: ", tally); for p in M.prides.list: print(p.name, " ", p.cards.map(func(c: Dictionary) -> String: return "%s %s" % [c.name, Genes.coat_word(c.genes, c.male)]))
	for q in [["white", {white = [1.0, 1.0], black = [0, 0], tone = 1.0}], ["cream", {white = [1.0, 0.0], tone = 0.8}], ["black", {white = [0, 0], black = [1, 1], tone = 0.3}], ["smoky", {black = [1, 0], tone = 0.3}], ["silver", {white = [1, 0], black = [0, 1]}], ["grey", {ash = 1.0}], ["gold", {tone = 0.33}], ["dark", {tone = 1.0}], ["nothing", null]]: print("old ", q[0], " -> ", Genes.coat_word(Genes.read(q[1]), true), " keys left ", Genes.read(q[1]).size())
## N, six months at a time: as a male with a lioness expecting, alone, or as a lioness.
func months_test(a: PackedStringArray) -> void:
	var F: Life = M.life; var U: Screens = M.screens; F.note.connect(func(t: String) -> void: if not F.leaping: print("   note ", t)); F.chapter.connect(func(h: String, t: String) -> void: print("== ", h, "\n     ", t.replace("\n", "\n     ")))
	M.day.hour = 9.0; M.day.days = 0.1; F._seen = 0.1; M.day.apply(); F.male = not a.has("she"); F.his_name = "Jabari" if F.male else "Nala"; L.auto = {x = 0.0}; put(Vector2(8, 22), PI)
	if a.has("old"): F.age = 12.0
	elif a.has("lone"): F.begin()
	else: F.age = 3.0; F.genes = Genes.plain(); F.expecting = 0.8; if F.male: F.sis_exp = 0.5
	F.apply(); await frames(40)
	if a.has("old"):                                        # pressing on until the last page of his life
		F.age = F.span - 1.3; M.heshima.points = 5000; F.expecting = 0.3; F.sis_exp = 0.2; print("OLDAGE his span is %.1f years" % F.span)
		for i in 8:
			U.later(); await get_tree().create_timer(0.3).timeout; print("OLDAGE press %d: age %.1f over %s page '%s' cubs %d expecting %.2f mate here %s | %s" % [i, F.age, F.over, U.page, F.cubs.size(), F.expecting, F.here(1), " / ".join(U._lines.get_children().map(func(q: Label) -> String: return q.text)) if U.page == "skip" else ""])
			if F.over: break
		await get_tree().create_timer(3.0).timeout; print("OLDAGE at last: page '%s' hud %s paused %s" % [U.page, M.hud.visible, get_tree().paused]); await snap("oldage")
		var h: Cub = F.heir(); print("OLDAGE heir ", h.called if h else "none")
		if h: var was := F.his_name; F.carry_on(h); U._resume(); await get_tree().create_timer(1.0).timeout; print("OLDAGE %s lives on as %s, %.1f years, page '%s' hud %s paused %s, moves freely %s" % [was, F.his_name, F.age, U.page, M.hud.visible, get_tree().paused, not M.cam.locked and F.is_physics_processing()])
		return
	M.heshima.points = 5000
	if a.has("weak"): L.hunt.food = 0.05; U.later(); await frames(5); print("weak: ", M.hud._note.text, " days ", M.day.days); L.hunt.food = 1.0; F.together = 1.0; F.courting = M.mate; U.later(); print("courting: ", M.hud._note.text); return
	M.heshima.points = 5000; var k := 0; await snap("months_0")
	for turn in 4 if not a.has("long") else 22:
		if F.over: print("died at ", F.age); break
		var e := InputEventKey.new(); e.keycode = KEY_N; e.physical_keycode = KEY_N; e.pressed = true; var w := Time.get_ticks_msec(); Input.parse_input_event(e); Input.flush_buffered_events(); w = Time.get_ticks_msec() - w; await get_tree().create_timer(0.35).timeout; k += 1
		if U.page == "skip": print("CARD %d (%d ms, stays %.1f s): " % [k, w, U._hold + 0.35], " / ".join(U._lines.get_children().map(func(q: Label) -> String: return q.text)))
		if turn < 3: await snap("monthspage_%d" % k)
		if a.has("fast") and turn < 7: continue      # keep pressing
		U._resume(); L.auto = {x = 0.0}; await frames(40)
		print("   %s  age %.2f food %.2f water %.2f health %.2f wet %.2f | here %s %s expecting %.2f %.2f | cubs %s | next strangers in %.1f | prides %s" % [Life.date(M.day.days), F.age, L.hunt.food, L.hunt.water, F.health, M.day.wet(), F.here(1), F.here(2), F.expecting, F.sis_exp, F.cubs.map(func(c: Cub) -> String: return "%s %.2f %.0fm%s" % [c.called, c.age, c.me.position.distance_to(L.position), " milk" if c.milk() else ""]), M.prides.next - M.day.days, M.prides.list.map(func(p: Pride) -> int: return int(p.cards[0].age))])
		if k <= 4: C.yaw = L.heading + 2.6; C.pitch = -0.12; await frames(90); await snap("months_%d" % k)
## How far his breath takes him: the easy run, the sprint, what is left when it is gone, and how soon it is back.
func wind_test(a: PackedStringArray) -> void:
	var F: Life = M.life; F.set_physics_process(false); F.male = true; F.genes = Genes.plain(); F.age = 3.0; F.apply()
	for q in ([] if a.has("rest") else [["easy run from a quarter breath", {sprint = true}, 40, 0.25], ["sprint", {sprint = true, flat = true}, 32, 1.0]]):
		put(Vector2(150, -210)); L.stamina = q[3]; L.winded = false; var t := 0.0; var far := 0.0; var yaw := 0.9; var after := 0.0; var back := 0.0; var ran := 0.0; var top := 0.0
		for i in 60 * int(q[2]):
			var here := Vector2(L.position.x, L.position.z); if here.distance_to(Vector2(200, -260)) > 70.0: var w := Vector2(200, -260) - here; yaw = lerp_angle(yaw, atan2(-w.x, -w.y), 0.03)
			L.auto = {x = 0.0, y = -1.0, yaw = yaw}; L.auto.merge(q[1]); await frames(1); t += 1.0 / 60.0; if ran == 0.0: far += L.speed / 60.0; top = maxf(top, L.speed)
			if L.winded and ran == 0.0: ran = t
			if ran > 0.0 and t > ran + 4.0 and after == 0.0: after = L.speed
			if ran > 0.0 and not L.winded and back == 0.0: back = t - ran
		print("%s: top %.1f m/s, lasted %.0f s and %.0f m, then %.1f m/s, runs again after %.0f s" % [q[0], top, ran, far, after, back])
	for q in [] if not a.has("rest") else [["lying", 2, {x = 0.0}], ["standing", 0, {x = 0.0}], ["walking", 0, {x = 0.0, y = -1.0, yaw = 0.6}]]:
		put(Vector2(150, -210)); L.stamina = 0.0; L.pose = q[1]; var t := 0.0
		while L.stamina < 0.99 and t < 60.0: L.auto = q[2].duplicate(); await frames(1); t += 1.0 / 60.0
		print("full breath after %.0f s %s, speed %.2f" % [t, q[0], L.speed])
## A new life as a male, from the story to the first lioness: "roar" sends the old male off, otherwise he is fought.
func first_test(a: PackedStringArray) -> void:
	var F: Life = M.life; var P: Prides = M.prides; var U: Screens = M.screens; for sg in [F.note, P.note]: sg.connect(func(t: String) -> void: print("   note ", t))
	P.ground.connect(func(h: String, t: String) -> void: print("   ground ", h, " | ", t)); F.male = true; F.his_name = "Jabari"; F.genes = Genes.plain(); F.genes.build = -1.0 if a.has("lean") else 0.0; F.begin(); U._bring(); U._begin(); await frames(30); var g: Pride = P.chance()
	print("starts %.0f m from the %s, water %.0f m, den %.0f m, free %s" % [L.position.distance_to(Vector3(g.at.x, L.position.y, g.at.y)), g.name, Savanna.pool_dist(Vector2(L.position.x, L.position.z)), Vector2(L.position.x, L.position.z).distance_to(Savanna.DEN), M.world.is_free(Vector2(L.position.x, L.position.z), 1.0)])
	await frames(200)
	for k in [8, 9]: U.film.i = k - 1; U.film._next(); await frames(100); print("shot ", k, " cam ", M.cam.global_position, " pride at ", g.at, " lion ", L.position, " bodies ", g.bodies.map(func(b: Rival) -> Vector3: return b.me.position)); await snap("first_%d" % k)
	U._start(); await frames(150); await snap("first_5"); print("news ", U._news(), " bodies ", g.bodies.size()); var t0 := 0.0
	for i in 60 * 90:
		var r: Rival = null; for b in g.bodies: if b.card.male and b.me.health > 0.0: r = b
		if g.yours or F.over or r == null: break
		var v := r.me.position - L.position; var d := v.length(); t0 += 1.0 / 60.0
		if a.has("roar"): L.auto = {x = 0.0, y = -1.0 if d > 30.0 else 0.0, yaw = atan2(-v.x, -v.z), sprint = d > 60.0, roar = d < 30.0 and i % 200 == 0}
		else: L.auto = {x = 0.0, y = -1.0 if d > 1.7 else -0.12, yaw = atan2(-v.x, -v.z), sprint = d > 8.0, attack = d < 2.0 and i % 60 == 0}
		await frames(1); if i % 300 == 0: print("  %ds mood %d edge %.2f me %.2f he %.2f breath %.2f" % [i / 60, g.mood, g.edge(), F.health, r.me.health, L.stamina])
	print("land won ", g.yours, " after %.0f s, my health %.2f" % [t0, F.health]); L.auto = {x = 0.0}; await frames(300)
	var q: Rival = null; for b in g.bodies: if not b.card.male: q = b
	for i in 60 * 40:
		if not is_instance_valid(q): break
		var v := q.me.position - L.position; if v.length() < 3.0: break
		L.auto = {x = 0.0, y = -1.0, yaw = atan2(-v.x, -v.z), sprint = v.length() > 25.0}; await frames(1)
	L.auto = {x = 0.0}; await frames(40); await snap("first_6"); F.court(); await frames(60 * 9); print("lioness with him ", F.here(1), " ", F.her_name, " marker gone ", P.chance() == null); await snap("first_7")
## A young male on his own: beats the old male of a pride, chooses a lioness, then another, saves and loads.
func single(a: PackedStringArray) -> void:
	var P: Prides = M.prides; var F: Life = M.life; L.auto = {x = 0.0}; for sg in [F.note, P.note]: sg.connect(func(t: String) -> void: print("   note ", t))
	F.chapter.connect(func(h: String, t: String) -> void: print("   chapter ", h, " | ", t.replace("\n", " "))); F.male = true; F.his_name = "Jabari"; F.begin(); await frames(60)
	print("starts alone ", not F.here(1), not F.here(2), " bodies hidden ", not M.mate.me.visible, not M.sister.me.visible, " lions near ", get_tree().get_nodes_in_group("lions").filter(func(l: Lion) -> bool: return l.position.distance_to(L.position) < 60.0).size()); F.court(); await snap("single_0")
	M.day.days += 3.0; await frames(120); print("after three days still alone ", not F.here(1), " strangers came ", P.list.any(func(q: Pride) -> bool: return q.nomads)); F.health = 1.0; L.hunt.food = 0.9; L.hunt.water = 0.9
	var g: Pride = P.chance(); g.at = g.centre; g.goal = g.at; g._wait = 9999.0; put(g.centre + Vector2(0, -60)); await frames(120); var seen := false
	for i in 60 * 110:
		var r: Rival = null; for b in g.bodies: if b.card.male and b.me.health > 0.0: r = b
		if r and not g.yours:
			var v := r.me.position - L.position; var d := v.length(); L.auto = {x = 0.0, y = -1.0 if d > 1.7 else -0.12, yaw = atan2(-v.x, -v.z), sprint = d > 8.0, attack = d < 2.0 and i % 75 == 0}
		await frames(1); if i % 600 == 0: print("  %ds mood %d edge %.2f me %.2f he %.2f" % [i / 60, g.mood, g.edge(), F.health, r.me.health if r else 0.0])
		if g.mood == Pride.FIGHT and g.t > 2.0 and not seen: seen = true; await snap("single_1")
		if g.yours or F.over: break
	print("won ", g.yours, " health %.2f" % F.health, " lionesses ", g.bodies.filter(func(b: Rival) -> bool: return not b.card.male).size()); L.auto = {x = 0.0}; if not g.yours: return
	F.health = 1.0; L.hunt.food = 0.9; L.hunt.water = 0.9; L.hunt.lion.lock = null; await frames(60 * 6)
	for turn in 2:
		var q: Rival = null; for b in g.bodies: if not b.card.male: q = b
		if q == null: print("no lioness left"); break
		for i in 60 * 40:
			if not is_instance_valid(q): break
			var v := q.me.position - L.position; if v.length() < 3.0: break
			L.auto = {x = 0.0, y = -1.0, yaw = atan2(-v.x, -v.z), sprint = v.length() > 25.0}; await frames(1)
		L.auto = {x = 0.0}; await frames(60); var look := Genes.coat_word(q.card.genes); print("beside ", q.card.name, " ", look, " prompt: ", M.hud._tags.get_child_count() > 0, " can choose ", F.wild_one() != null); if turn == 0: view(L.global_position, L.heading, Vector3(3.4, 1.6, -3.4), 0.6, 50.0); await snap("single_2")
		F.court(); await frames(60 * 8); print("  with him ", F.here(1), F.here(2), " carrying %.2f" % F.due(turn + 1), " coat kept ", Genes.coat_word(F.her_genes if turn == 0 else F.sis_genes) == look, " left in pride ", g.cards.size(), " status ", M.mate.status())
		F.health = 1.0; L.hunt.food = 0.9; L.hunt.water = 0.9
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.take(M))); Save.put(M, d); await frames(60); print("after loading ", F.her_name, " ", F.sis_name, " here ", F.here(1), F.here(2), " pride his ", P.list[2].yours)
	F.over = false; F.begin(); d = JSON.parse_string(JSON.stringify(Save.take(M))); Save.put(M, d); await frames(60); print("lone save: alone ", not F.here(1), not F.here(2), " hidden ", not M.mate.me.visible); F.male = false; M.mate.revive(L.global_position + Vector3(2, 0, 0)); print("back in the group ", M.mate.me.is_in_group("lions"), M.mate.me.process_mode == Node.PROCESS_MODE_INHERIT)
## Six wild lionesses close up, then scars: fresh and healed, on light and dark coats, and a spotted cub.
func faces() -> void:
	C.set_process(false); C.set_physics_process(false); var F: Life = M.life; L.auto = {x = 0.0}; M.day.hour = 9.0; M.day.apply(); put(Vector2(8, 22)); F.set_physics_process(false); M.mate.set_physics_process(false); M.sister.away(); M.hud.visible = false
	var she: Lion = M.mate.me; she.auto = {x = 0.0}; she.pose = 0; she.position = L.position + Vector3(6, 0.1, 0); await frames(60); seed(11)
	for k in 6:
		F.her_genes = Genes.wild(k % 4); F.her_age = 5.0; she.scars = []; F.apply(); she.auto = {x = 0.0, look = Vector3(0, 0, 1)}; she.heading = PI; she.rotation.y = PI; await frames(20)
		view(she.position, 0.0, Vector3(0.75, 1.15, 2.6), 0.98, 30.0); await snap("face_%d" % k)
		view(she.position, 0.0, Vector3(3.6, 0.9, 0.9), 0.62, 36.0); await snap("body_%d" % k)
	for k in 6:
		var old: bool = k % 2 == 1; F.genes = Genes.wild([1, 3, 0, 2, 1, 3][k]); F.age = 7.0; F.male = k < 4; L.scars = []
		for q in [[0, "flank", 0.1], [0, "face", 0.045], [1, "rump", 0.11], [2, "shoulder", 0.045], [3, "ear", 0.02], [1, "foreleg", 0.06], [0, "face", 0.05]]:
			var s := Scars.make(q[0], q[1], q[2], Scars.today - (30.0 if old else 0.0)); for t in 60: if q[0] != 3 and s.p[0] < 0.0: s = Scars.make(q[0], q[1], q[2], Scars.today - (30.0 if old else 0.0))
			L.scars.append(s)
		F.apply(); L.heading = PI; L.rotation.y = PI; L.auto = {x = 0.0, look = Vector3(0, 0, 1)}; await frames(25)
		view(L.position, PI, Vector3(3.0, 1.0, -0.6), 0.72, 34.0); await snap("scar_%d" % k); view(L.position, PI, Vector3(0.9, 1.15, -2.5), 0.98, 28.0); await snap("scarface_%d" % k)
	F.her_genes.spots = 0.8; var c := F.add_cub(0.3, true, "", she.position + Vector3(0.6, 0.05, 6.0), Genes.mix(F.genes, F.her_genes)); c.set_physics_process(false); c.me.auto = {x = 0.0}; c.me.heading = PI; c.me.rotation.y = PI; await frames(30); view(c.me.position, PI, Vector3(1.3, 0.6, -1.3), 0.3, 32.0); await snap("cub")
	L.scars = []; F.apply(); var n := 0; for i in 60: L.struck(Vector3(0, 0, -1.7), 0.05, "test")
	print("sixty blows left ", L.scars.size(), " saved alike ", str(JSON.parse_string(JSON.stringify(L.scars))[0].p[0]).left(5) == str(L.scars[0].p[0]).left(5))
	for y in [3.5, 5.0, 7.0, 9.0]:
		var m := 0; var f := 0
		for i in 200: m += Scars.wild(y, true).size(); f += Scars.wild(y, false).size()
		print("wild scars at ", y, ": male ", m / 200.0, " female ", f / 200.0)
## The small map: the same place seen facing north, east and along the river, and near another pride.
func small_map() -> void:
	C.set_process(false); C.set_physics_process(false); L.auto = {x = 0.0}; M.day.hour = 10.0; M.day.apply(); M.walked.fill(255); Options.v.rate = true; M.hud.fresh()
	var pool := Savanna.pools[0]; var spots := [Vector2(8, 22), Vector2(8, 22), Vector2(pool.x + 45, pool.y + 20), Vector2(pool.x + 45, pool.y + 20)]
	M.life.add_cub(0.6, true, "", Vector3(20, M.world.ground(20, 30) + 0.1, 30))
	for k in 4:
		put(spots[k], [0.0, -PI / 2, 0.0, -PI / 2][k]); view(L.position, L.heading, Vector3(0, 2.4, 6.0), 1.0, 58.0); await frames(80); await snap("mini_%d" % k)
	for q: Pride in M.prides.list: q.met = true
	var P: Pride = M.prides.list[0]; put(P.at + Vector2(22, 0), PI / 2); view(L.position, L.heading, Vector3(0, 2.4, 6.0), 1.0, 58.0); await frames(150); await snap("mini_4")
	Options.v.mini = false; M.hud.fresh(); await frames(5); await snap("mini_5"); Options.v.mini = true
	print("MINI DONE walked texture ", M.hud._walk != null, " near bodies ", M.prides._near.bodies.size() if M.prides._near else 0)
## The manes and coats of the photographs: front and side, one lying down, then a young male growing up.
func manes() -> void:
	C.set_process(false); C.set_physics_process(false); var F: Life = M.life; M.day.hour = 9.0; M.day.apply(); F.set_physics_process(false); M.mate.away(); M.sister.away(); M.hud.visible = false; put(Vector2(8, 22), PI); F.male = true; F.age = 7.0
	var k := 0
	for q in [{kind = [1, 1], reach = 0.7, fur = 0.75}, {kind = [1, 1], reach = 1.0, fur = 0.95}, {kind = [0, 0], reach = 0.4, fur = 0.6}, {kind = [1, 1], reach = 0.3, fur = 0.4}, {kind = [2, 2], reach = 0.4, fur = 0.7}, {kind = [3, 3], reach = 0.4, fur = 0.6}]:
		F.genes = Genes.plain(); F.genes.merge(q, true); F.genes.nose = 0.4; F.genes.eyes = 0.75; F.apply(); L.pose = 2 if k == 1 else 0; L.auto = {x = 0.0, look = Vector3(0, 0, 1)}; await frames(130 if k in [1, 2] else 25); var low := 0.45 if k == 1 else 0.0
		view(L.position, PI, Vector3(0.35, 1.2 - low, -2.7), 0.95 - low, 26.0); await snap("mane_%d" % k); view(L.position, PI, Vector3(3.1, 1.0 - low * 0.5, -1.3), 0.68 - low * 0.4, 34.0); await snap("maneside_%d" % k); k += 1
	F.genes = Genes.plain(); L.pose = 0; await frames(100)
	for y in [1.6, 2.4, 3.0, 4.0, 5.0, 13.0]: F.age = y; F.apply(); await frames(20); view(L.position, PI, Vector3(2.3, 1.1, -2.0), 0.72, 34.0); await snap("maneage_%d" % roundi(y))
	print("MANES DONE")

## One new animal by itself: standing, feeding, every gait, falling. beast <kind> [look walk run fall]
func beast(a: PackedStringArray) -> void:
	C.set_process(false); C.set_physics_process(false); M.hud.visible = false; L.auto = {x = 0.0}; put(Vector2(0, 60)); var at := Vector2(0, 30)
	for kind in ["elephant", "giraffe", "rhino", "leopard", "cheetah"]:
		if not a.has(kind): continue
		var r := PreyRig.new(); r.species = kind; r.ground = M.world.ground; var n := Node3D.new(); n.add_child(r); M.add_child(n); n.position = Vector3(at.x, M.world.ground(at.x, at.y), at.y); r.reset_pose()
		var z: float = r.back_height; var all := a.size() <= 3
		var step := func(k: int, v: float) -> void:
			for i in k: n.position.z -= v / 60.0; n.position.y = M.world.ground(n.position.x, n.position.z); r.speed = v; r.update_rig(1.0 / 60.0); await get_tree().physics_frame
		print("BEAST ", kind, " size ", snappedf(r.size, 0.01), " stretch ", snappedf(r._stretch, 0.01), " g ", r._g, " tris bones ", r.skel.get_bone_count())
		if all or a.has("look"):
			await step.call(60, 0.0)
			view(n.position, 0.0, Vector3(z * 3.0, z * 0.7, -z * 0.2), z * 0.62, 38.0); await snap("bst_%s_side" % kind)
			view(n.position, 0.0, Vector3(z * 1.7, z * 1.0, -z * 2.4), z * 0.66, 38.0); await snap("bst_%s_front" % kind)
			view(n.position, 0.0, Vector3(-z * 1.7, z * 0.9, z * 2.4), z * 0.6, 38.0); await snap("bst_%s_back" % kind)
			var hd: Vector3 = r.point("head"); C.fov = 34.0; C.global_position = hd + Vector3(z * 0.75, z * 0.12, -z * 0.95); C.look_at(hd + Vector3(0, -0.03 * z, -0.12 * z)); await snap("bst_%s_head" % kind)
		if all or a.has("feed"):
			r.graze = 1.0; await step.call(200, 0.0); view(n.position, 0.0, Vector3(z * 3.0, z * 0.7, -z * 0.5), z * 0.5, 38.0); await snap("bst_%s_feed" % kind); r.graze = 0.0
			r.alert = 1.0; r.look_at_point = n.position + Vector3(4, 1, -8); await step.call(90, 0.0); view(n.position, 0.0, Vector3(z * 1.7, z * 1.0, -z * 2.4), z * 0.66, 38.0); await snap("bst_%s_alert" % kind); r.alert = 0.0; r.look_at_point = Vector3.INF
			if r._trunks: r.trunk_up = 1.0; await step.call(60, 0.0); view(n.position, 0.0, Vector3(z * 2.6, z * 0.7, -z * 0.9), z * 0.7, 38.0); await snap("bst_%s_trumpet" % kind); r.trunk_up = 0.0
			if r._cat: r.lie = 1.0; await step.call(120, 0.0); view(n.position, 0.0, Vector3(z * 2.6, z * 0.8, -z * 0.9), z * 0.3, 38.0); await snap("bst_%s_lie" % kind); r.lie = 0.0; await step.call(90, 0.0)
		for g in [["walk", 1.3 if z > 1.4 else 1.0], ["run", {elephant = 6.0, giraffe = 13.0, rhino = 12.0, leopard = 14.0, cheetah = 26.0}[kind]]]:
			if not all and not a.has(g[0]): continue
			n.position.z = 60.0; r.reset_pose(); var got := 0; var next := 0.0; var slip := 0.0; var last := {}
			for i in 500:
				var b := r.phase; await step.call(1, g[1])
				for f in r.hooves:
					var tip: Vector3 = r.global_transform * r.pos[f.b[3]]
					if not f.swing and last.has(f) and i > 60: slip = maxf(slip, tip.distance_to(last[f]))
					if f.swing: last.erase(f)
					else: last[f] = tip
				if i > 70: next += fposmod(r.phase - b, 1.0)
				if i > 70 and next >= got / 4.0: view(n.position, 0.0, Vector3(z * 3.1, z * 0.7, -z * 0.1), z * 0.6, 38.0); await snap("bst_%s_%s%d" % [kind, g[0], got]); got += 1
				if got >= 4: break
			print("%s %s slip %.3f" % [kind, g[0], slip])
		if all or a.has("fall"):
			n.position.z = 30.0; r.reset_pose()
			for i in 140: r.fall = minf(r.fall + 1.0 / 110.0, 1.0); await step.call(1, 0.0); if i in [40, 70, 139]: view(n.position, 0.0, Vector3(z * 2.6, z * 1.3, -z * 1.2), z * 0.25, 40.0); await snap("bst_%s_fall%d" % [kind, i])
		n.queue_free()

func herd_of(kind: String, n := 0) -> Herd: return M.herds.filter(func(h: Herd) -> bool: return h.kind == kind)[n]
## How the new animals behave: wild giants | sneak | cheetah | leopard | giraffe
func wild(a: PackedStringArray) -> void:
	var F: Life = M.life
	C.locked = true; M.hud.visible = false; var hurt := [0.0]; L.hurt.connect(func(x: float) -> void: hurt[0] += x); var pics := a.has("pics")
	if a.has("land"):                                        # on each pride's land its lions are shown
		M.hud.visible = true; C.locked = false; M.walked.fill(255); var P: Prides = M.prides; P.next = 999.0
		for i in ([0, 1] if a.has("one") else [2, 3]):
			var g: Pride = P.list[i]; var e := Vector2.from_angle(i * 1.7 + 0.4); L.auto = {x = 0.0}; put(Vector2(0, 0)); await frames(80); var none := P.shown().size(); var from := g.centre - e * g.radius * 0.72; g.at = g.centre + e * 60.0; g.goal = g.at; g._wait = 999.0; put(from); var v := g.at - from; L.heading = atan2(-v.x, -v.y); C.yaw = L.heading; C.pitch = -0.08; C._focus = L.global_position + Vector3.UP; await frames(50); await snap("land%d_far" % i)
			print("WILD land %s: outside %d shown, inside %d (%s), nearest %.0f m, says '%s'" % [g.name, none, P.shown().size(), P.shown().map(func(q: Dictionary) -> String: return "male" if q.male else "lioness"), P.shown().map(func(q: Dictionary) -> float: return q.at.distance_to(L.position)).min(), M.hud._place_note.text + " | " + str(M.hud._queue)])
			if i == 0: M.screens._chart(); await frames(20); await snap("land_chart"); M.screens._resume(); await frames(10)
			from = g.at - e * 95.0; put(from, atan2(-e.x, -e.y)); C.yaw = L.heading; C._focus = L.global_position + Vector3.UP; await frames(140); await snap("land%d_mid" % i)
			from = g.at - e * 34.0; put(from, atan2(-e.x, -e.y)); C.yaw = L.heading; C._focus = L.global_position + Vector3.UP; await frames(60); await snap("land%d_near" % i)
		M.screens._guide(""); await frames(20); await snap("land_guide")
	if a.has("eyes"):                                        # what the player sees around the map
		M.hud.visible = a.has("hud"); C.locked = false; var at := [Vector2(0, 0), Vector2(70, 60), Vector2(110, -90), Vector2(-150, 60), Vector2(230, 30), Vector2(-330, -250), Vector2(300, -290), Vector2(-250, 230), Vector2(40, 420)]
		for i in at.size():
			if a.has("one") and i > 4 or a.has("two") and i <= 4 or a.has("bush") and i != 5: continue
			L.auto = {x = 0.0}; put(at[i], [0.8, -2.2, 0.6, 1.6, -1.4, 0.4, 2.2, -0.6, 1.2][i]); C.yaw = L.heading; C.pitch = -0.10; C._focus = L.global_position + Vector3.UP; await frames(170); await snap("eye%d" % i)
	if a.has("giants"):
		for q in [["elephant", 0], ["rhino", 0], ["rhino", 1], ["elephant", 2]]:
			if a.has("e") and q[0] != "elephant" or a.has("r") and q[0] != "rhino": continue
			var h: Giants = herd_of(q[0], q[1]); put(h.centre + Vector2(60, 0)); await frames(60); var m: Prey = h.members[0]; hurt[0] = 0.0; var warned := [0]; h.warned.connect(func(_k: String) -> void: warned[0] += 1)
			var v := (h.centre - Vector2(L.position.x, L.position.z)).normalized(); var e := Vector2.ZERO; var bd := INF
			for x in h.members: if x.p2().distance_to(Vector2(L.position.x, L.position.z)) < bd: bd = x.p2().distance_to(Vector2(L.position.x, L.position.z)); m = x
			put(m.p2() - v * (19.0 if q[0] == "elephant" else 8.0), atan2(-v.x, -v.y)); L.auto = {x = 0.0}; var t := -1; var seen := {}; var shot := 0; var tries := 0; var was: Prey = null
			for i in 60 * 40:
				await frames(1); if h.guard != was: was = h.guard; tries += int(was != null and not (was as Giant).bluff)
				for x in h.members: if x.state == Prey.CHARGE: seen["bluff" if x.bluff else "charge"] = snappedf(i / 60.0, 0.1) if not seen.has("bluff" if x.bluff else "charge") else seen["bluff" if x.bluff else "charge"]
				if h.guard and pics and (shot == 0 or shot == 1 and not h.guard.bluff) and h.guard.speed > 4.0: shot += 1; var g := h.guard; view(g.position, g.heading, Vector3(5.0, 2.2, -9.0) * g.scale.x, 1.2, 42.0); await snap("wild_%s%d_%d" % [q[0], q[1], shot])
				if hurt[0] > 0.0 and t < 0: t = i; if pics: view(L.position, m.heading, Vector3(7, 2.5, 2), 1.0, 45.0); await snap("wild_%s%d_hit" % q)
				if t > 0 and i > t + 60: break
			print("WILD %s %d (%d, %d young, scales %s): %s warned %d charges %d hurt %.2f at %.1f s" % [q[0], q[1], h.members.size(), h.members.filter(func(x: Prey) -> bool: return x.young).size(), h.members.map(func(x: Prey) -> float: return snappedf(x.scale.x, 0.01)), seen, warned[0], tries, hurt[0], t / 60.0])
			if pics: put(h.centre + Vector2(80, 0)); await frames(200); view(Vector3(h.centre.x, M.world.ground(h.centre.x, h.centre.y), h.centre.y), 0.5, Vector3(3, 5, 24), 1.4, 46.0); await snap("wild_%s%d_herd" % q)
	if a.has("sneak"):                                       # a rhino does not notice a lion that creeps
		for how in [{x = 0.0, y = -1.0, stalk = true}, {x = 0.0, y = -1.0}, {x = 0.0, y = -1.0, sprint = true}]:
			var h: Giants = herd_of("rhino", 0); var m := h.members[0]; h.anger = 0.0; h.guard = null; m.state = Prey.GRAZE; put(m.p2() + Vector2(0, 45), 0.0); await frames(30); var d := INF; L.auto = how.duplicate(); L.auto.yaw = 0.0
			for i in 60 * 40:
				await frames(1); var v := m.p2() - Vector2(L.position.x, L.position.z); L.auto.yaw = atan2(-v.x, -v.y); d = minf(d, v.length())
				if m.state == Prey.CHARGE or d < 3.0: break
			print("WILD rhino, lion %s: noticed at %.0f m" % ["creeping" if how.has("stalk") else "running" if how.has("sprint") else "walking", d])
	if a.has("cheetah"):
		for n in ([1, 2] if a.has("n1") else [0]):
			var h: Cats = herd_of("cheetah", n); var g: Herd = null; var bd := INF
			for x: Herd in M.herds: if x.kind == "impala" and x.home.distance_to(h.home) < bd: bd = x.home.distance_to(h.home); g = x
			h.centre = g.centre + Vector2(70, 0); h.anchor = h.centre; put(g.centre + Vector2(30, 85)); L.auto = {x = 0.0}; await frames(40)
			for m in h.members: m.position = Vector3(h.centre.x + randf() * 4.0, M.world.ground(h.centre.x, h.centre.y), h.centre.y + randf() * 4.0); m.rig.reset_pose(); m.aware = 0.0
			h.hunger = 1.0; var log := []; var was := -1; var top := 0.0; var fast := false; var lead: Cat = h.members[0]; var kills := [0]; h.killed.connect(func(_k: String, _o: Prey) -> void: kills[0] += 1)
			for i in 60 * 75:
				await frames(1); top = maxf(top, lead.speed); if lead.mode != was: was = lead.mode; log.append("%s %.0fs" % [Cat.keys_of(was) if lead.state != Prey.FLEE else "flee", i / 60.0])
				if pics and lead.mode == Cat.SPRINT and lead.speed > 22.0 and not fast: fast = true; view(lead.position, lead.heading, Vector3(5.0, 1.3, -2.0), 0.6, 42.0); await snap("wild_cheetah_sprint")
				if lead.mode == Cat.FEED and lead._run == 0.0 and lead._timer < 80.0: if pics: view(lead.position, lead.heading, Vector3(3.4, 1.4, -1.6), 0.4, 42.0); await snap("wild_cheetah_feed%d" % n)
				if lead.mode == Cat.FEED and lead._timer < 78.0: break
			var fed := lead.mode == Cat.FEED; var how := ""
			if fed: put(lead.p2() + Vector2(26, 0), PI / 2); L.auto = {x = 0.0, y = -1.0, yaw = PI / 2}; await frames(240); how = "after the lion came: flees %s, meal left %s, food there %s" % [lead.state == Prey.FLEE, h.meal == null, h.meal == null and M.herds.any(func(x: Herd) -> bool: return x.members.any(func(z: Prey) -> bool: return z.state == Prey.DEAD and z.meat > 0.1 and z.position.distance_to(lead.position) < 70.0))]
			if not fed: print("   not fed: asleep %s state %d game %s hunger %.2f centre %s lead %s impala asleep %s %s daylight %.2f" % [h.asleep, lead.state, h.game, h.hunger, h.centre, lead.position, g.asleep, g.centre, Savanna.daylight])
			print("WILD cheetah %d: %s top %.1f m/s kills %d %s" % [n, log, top, kills[0], how])
	if a.has("leopard"):
		var h: Cats = herd_of("leopard", 0); var m: Cat = h.members[0]; put(h.centre + Vector2(75, 0)); L.auto = {x = 0.0}; await frames(120); print("WILD leopard by day: mode %s at %s bough %s, %.1f m up" % [Cat.keys_of(m.mode), m.position.snapped(Vector3.ONE * 0.1), h.bough, m.position.y - M.world.ground(m.position.x, m.position.z)])
		if pics: view(m.position, m.heading, Vector3(5.5, -0.4, -2.0), 0.2, 40.0); await snap("wild_leopard_tree"); view(m.position, m.heading, Vector3(9, 0.4, 7), 0.4, 48.0); await snap("wild_leopard_tree2")
		M.day.hour = 21.0; M.day.apply(); m._timer = 0.0; var log := []; var was := -1; var g: Herd = herd_of("impala", 0); g.centre = h.centre + Vector2(30, 10); for x in g.members: var p := g.centre + Vector2.from_angle(randf() * TAU) * randf() * 9.0; x.position = Vector3(p.x, M.world.ground(p.x, p.y), p.y); x._goal = p; x.rig.reset_pose()
		g.home = g.centre; g.anchor = g.centre; h.hunger = 1.0
		for i in 60 * 80:
			await frames(1); if m.mode != was: was = m.mode; log.append("%s %.0fs" % [Cat.keys_of(was), i / 60.0]); if pics and was == Cat.DROP: await frames(22); view(m.position, m.heading, Vector3(5.5, 0.6, -2.0), 0.2, 45.0); await snap("wild_leopard_drop")
		print("WILD leopard by night: ", log, " hunger ", snappedf(h.hunger, 0.01)); m.state = Prey.GRAZE; M.day.hour = 21.0
		var t: Vector2 = h.bough.trunk; m.position = Vector3(t.x + 12, M.world.ground(t.x + 12, t.y), t.y); m._enter(Cat.ROAM); h.meal = null; put(t + Vector2(26, 0), PI / 2); L.auto = {x = 0.0, y = -1.0, yaw = PI / 2, sprint = true}; log = []; was = -1
		for i in 60 * 9:
			await frames(1); if m.mode != was: was = m.mode; log.append("%s %.1fs" % [Cat.keys_of(was), i / 60.0]); if pics and was == Cat.CLIMB: for j in 240: await frames(1); if m._run > 0.45: view(m.position, m._turn, Vector3(4.5, 0.2, 1.0), 0.2, 45.0); await snap("wild_leopard_climb"); break
		print("WILD leopard rushed: ", log, " %.1f m up" % (m.position.y - M.world.ground(m.position.x, m.position.z)))
	if a.has("grab"):                                        # he jumps on each of them, alone
		var said := []; L.hunt.event.connect(func(t: String) -> void: said.append(t))
		for q in [["elephant", false], ["elephant", true], ["rhino", false], ["rhino", true], ["giraffe", true], ["leopard", false], ["cheetah", false]]:
			if (q[0] in ["elephant", "rhino"]) != a.has("big"): continue
			var won := 0; var ends := []; hurt[0] = 0.0; said.clear(); var who := ""; var secs := 0.0; var can := ""
			for n in 3:
				var hs: Array = M.herds.filter(func(h: Herd) -> bool: return h.kind == q[0] and h.members.any(func(x: Prey) -> bool: return x.alive() and x.young == q[1])); if hs.is_empty(): break
				var h: Herd = hs[n % hs.size()]; put(h.centre + Vector2(50, 0)); await frames(30); var m: Prey = h.members.filter(func(x: Prey) -> bool: return x.alive() and x.young == q[1])[0]; if m is Cat: m._enter(Cat.REST, 9.0); m.position.y = M.world.ground(m.position.x, m.position.z)
				put(m.p2() + Vector2(1.4, 1.0)); who = m.title(); L.stamina = 1.0; L.health = 1.0; L._stagger = 0.0; F.health = 1.0; await frames(2); L.auto = {x = 0.0, attack = true}; L.hunt._seize(m); var i := 0
				while i < 60 * 22 and L.hunt.state == Hunt.HOLD: await frames(1); i += 1; L.auto.attack = i % 12 == 0
				secs = i / 60.0; won += int(m.down()); ends.append("%s %.0fs" % ["down" if m.down() else "lost", secs])
				if m.down():
					L.auto = {x = 0.0}; await frames(200); L.hunt.state = Hunt.NONE; L.hunt.food = 0.2; can = "carry %s meat %.1f" % [m.load_of() <= 1.3, m.meat]
			print("GRAB %s: %d of 3 %s, hurt %.2f, %s, says %s" % [who, won, ends, hurt[0], can, said])
	if a.has("refuse") and M.mate:
		var said := []; for q in [M.mate, M.sister]: if q: q.note.connect(func(t: String) -> void: said.append(t)) if q.has_signal("note") else null
		for k in ["elephant", "rhino", "giraffe", "leopard", "zebra"]:
			var h: Herd = herd_of(k, 0); put(h.centre + Vector2(48, 0)); M.mate.me.global_position = L.global_position + Vector3(2, 0.1, 0); await frames(30); L.lock = h.members[0]; said.clear(); M.mate.ask() if M.mate.has_method("ask") else null; await frames(30); print("REFUSE ask for ", k, ": target ", M.mate.target.kind if M.mate.target else "none", " mode ", M.mate.status(), " says ", said, " hud ", M.hud._note.text); M.mate.target = null; L.lock = null
	if a.has("giraffe"):
		for alone in [true, false]:
			if not alone and M.mate == null: continue
			var won := 0; var kicked := [0]; L.hunt.event.connect(func(t: String) -> void: if t == "Kicked off": kicked[0] += 1)
			for n in 4:
				var h: Herd = herd_of("giraffe", 0); var m: Prey = h.members[n % 2]; if not m.alive(): m = h.members.filter(func(x: Prey) -> bool: return x.alive() and not x.young)[0]
				put(m.p2() + Vector2(1.6, 1.4).rotated(randf() * TAU)); L.stamina = 1.0; m.life = 1.0; m.breath = 0.5; L._stagger = 0.0; await frames(3); L.auto = {x = 0.0, attack = true}; L.hunt._seize(m)
				if not alone: M.mate.me.global_position = L.global_position + Vector3(1.2, 0.05, 0); await frames(2); M.mate.me.hunt._seize(m); M.mate.target = m.herd; M.mate.goal = m; M.mate._enter(Mate.CHASE); if M.sister: M.sister.me.global_position = L.global_position + Vector3(-1.2, 0.05, 0); M.sister.me.hunt._seize(m); M.sister.target = m.herd; M.sister.goal = m; M.sister._enter(Mate.CHASE)
				var at_start := m.holders.size()
				for i in 60 * 25:
					await frames(1); if i % 12 == 0: L.auto.attack = true
					if n == 0 and i == 50 and pics: view(m.position, m.heading, Vector3(L.hunt._side * 6.5, 2.6, -2.5), 1.7, 50.0); await snap("wild_giraffe_hold" + ("" if alone else "2"))
					if L.hunt.state != Hunt.HOLD: break
				if not alone: print("   try %d: life left %.2f, lions on it %d of %d, down %s" % [n, m.life, m.holders.size(), at_start, m.down()])
				if m.down(): won += 1
				if m.down() and won == 1 and pics: await frames(150); view(m.position, m.heading, Vector3(5, 3.5, 5), 0.4, 50.0); await snap("wild_giraffe_down")
				await frames(30)
			print("WILD giraffe %s: killed %d of 4, kicked off %d, hurt %.2f" % ["alone" if alone else "with her", won, kicked[0], hurt[0]])

## When do the drums start and stop, and do the two mutes only silence their own half? Stand-in streams when there are no files.
func music_test(_a: PackedStringArray) -> void:
	var U: Screens = M.screens; var R: Music = M.music; var had := Music.any()
	if Music.calm.is_empty(): Music.calm.append(load("res://audio/night.mp3"))
	if Music.hunt.is_empty(): Music.hunt.append(load("res://audio/bout.wav"))
	print("MUSIC files calm %d hunt %d (real %s)" % [Music.calm.size(), Music.hunt.size(), had])
	var show := func(what: String) -> void: print("MUSIC %-34s tense %s slow %.2f drums %.2f playing %s/%s" % [what, R.tense, R._vs, R._vd, ("%.0f s" % R._slow.get_playback_position()) if R._slow.playing else "no", R._drums.any(func(p: AudioStreamPlayer) -> bool: return p.playing)])
	R._rest = 0.0; var h: Herd = M.herds[0]; var out := func(d: float) -> void: var c := h.members[0].global_position; put(Vector2(c.x + d, c.z))
	L.lock = null; await get_tree().create_timer(1.0).timeout; show.call("walking, nothing near")
	out.call(140.0); L.auto = {x = 0.0}; await frames(20); L.lock = h.members[0]; await get_tree().create_timer(1.5).timeout; show.call("animal chosen 140 m off")
	out.call(38.0); L.lock = h.members[0]; await get_tree().create_timer(2.0).timeout; show.call("the same animal 38 m off")
	L.lock = null; out.call(160.0); await get_tree().create_timer(3.0).timeout; show.call("3 s after giving up"); await get_tree().create_timer(6.5).timeout; show.call("9 s after giving up")
	var b := func(n: String) -> bool: return AudioServer.is_bus_mute(AudioServer.get_bus_index(n))
	for q in [[true, true], [false, true], [true, false], [false, false], [true, true]]: Options.v.music_on = q[0]; Options.v.sound_on = q[1]; Options.apply(M); print("MUSIC set music %s sounds %s -> muted music %s sounds %s; nature goes to %s, music to %s" % [q[0], q[1], b.call("Music"), b.call("Sounds"), AudioServer.get_bus_send(AudioServer.get_bus_index("Nature")), AudioServer.get_bus_send(AudioServer.get_bus_index("Music"))])
	var odd: Array = []
	for p in M.find_children("*", "AudioStreamPlayer", true, false) + M.find_children("*", "AudioStreamPlayer3D", true, false): if p.bus == "Master" or p.bus == "Music" and p.get_parent() != R: odd.append(p.get_path())
	print("MUSIC players outside both channels: ", odd)
	SettingsPage.tab = 0; U._settings(""); await frames(30); await snap("music_settings"); U._resume()

## The change from single trees to patches of far ones, seen from three distances to the same wood.
func faraway() -> void:
	L.auto = {x = 0.0}; M.hud.visible = false; C.set_process(false); C.set_physics_process(false); C.fov = 60.0
	for i in 4:
		var z := 380.0 + i * 45.0; put(Vector2(24, z)); await frames(50); C.global_position = L.global_position + Vector3(0, 7, 4); C.look_at(L.global_position + Vector3(0, 3, 60)); await frames(12); await snap("faraway_%d" % i)

## Written to a file with --write-movie, never to the speakers: plain alone, music over it, drums, a roar over the drums.
func mixdown() -> void:
	if AudioServer.get_driver_name() != "Dummy": print("MIX only with the silent driver"); return
	AudioServer.set_bus_mute(0, false); var R: Music = M.music; var h: Herd = M.herds[0]; var t0 := Engine.get_process_frames(); var fps := 20.0
	var at := func(w: String) -> void: print("MIX %.2f %s" % [(Engine.get_process_frames()) / fps, w])
	Options.v = Options.DEF.duplicate(); Options.v.music_on = false; Options.apply(M); L.auto = {x = 0.0}; R._rest = 0.0; at.call("plain"); await get_tree().create_timer(5.0).timeout
	Options.v.music_on = true; Options.apply(M); at.call("calm"); await get_tree().create_timer(10.0).timeout
	R._slow.stop(); R._rest = 0.0; at.call("calm2"); await get_tree().create_timer(8.0).timeout
	var c := h.members[0].global_position; put(Vector2(c.x + 38.0, c.z)); L.lock = h.members[0]; at.call("drums"); await get_tree().create_timer(6.0).timeout
	L.auto = {x = 0.0, roar = true}; at.call("roar"); await get_tree().create_timer(0.3).timeout; L.auto = {x = 0.0}; await get_tree().create_timer(5.0).timeout; at.call("end")
