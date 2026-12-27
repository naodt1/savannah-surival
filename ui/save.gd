class_name Save
## Writes the whole living world to a file at any moment, and puts it back.
static var DIR := "user://park_saves"; const SLOTS := ["auto", "1", "2", "3", "4", "5", "6"]
static func path(s: String) -> String: return "%s/%s.json" % [DIR, s]
static func peek(s: String) -> Dictionary:
	if not FileAccess.file_exists(path(s)): return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path(s))); return d if d is Dictionary and d.has("life") and int(d.get("v", 0)) == 2 else {}
static func picture(s: String) -> Texture2D:
	var f := "%s/%s.jpg" % [DIR, s]; if not FileAccess.file_exists(f): return null
	var i := Image.load_from_file(f); return ImageTexture.create_from_image(i) if i else null
static func newest() -> String:
	var best := ""; var t := 0
	for s in SLOTS: var d := peek(s); if not d.is_empty() and int(d.when) > t: t = int(d.when); best = s
	return best
static func write(M: Node, s: String, shot: Image = null) -> bool:
	DirAccess.make_dir_recursive_absolute(DIR); var tmp := path(s) + ".tmp"; var f := FileAccess.open(tmp, FileAccess.WRITE); if f == null: return false
	f.store_string(JSON.stringify(take(M))); var ok := f.get_error() == OK; f.close()
	if not ok or DirAccess.rename_absolute(tmp, path(s)) != OK: return false      # the old save survives until the new one is complete
	if shot: shot.resize(320, 180, Image.INTERPOLATE_LANCZOS); shot.convert(Image.FORMAT_RGB8); shot.save_jpg("%s/%s.jpg" % [DIR, s], 0.85)
	return true
static func take(M: Node) -> Dictionary:
	var L: Lion = M.lion; var h := L.hunt; var hs := []; var carry: Variant = null
	for i in M.herds.size():
		var g: Herd = M.herds[i]; var ms := []
		for m in g.members:
			if m.state == Prey.DYING or m.state == Prey.DEAD: if m.meat <= 0.0 and m.dead_for > 900.0: continue
			if m.carrier == L: carry = [i, ms.size()]
			ms.append([snappedf(m.position.x, 0.01), snappedf(m.position.z, 0.01), snappedf(m.heading, 0.001), int(m.alive()), snappedf(m.meat, 0.001), int(m.stored), snappedf(m.scale.x, 0.001), snappedf(m.fit, 0.001), m.rig.fall_dir, snappedf(m.dead_for, 0.1), int(m.brave), snappedf(m.life if m.alive() else 0.0, 0.01), int(m.throat), snappedf(m.body._start, 0.01) if m.body else 0.72])
		hs.append({kind = g.kind, cx = g.centre.x, cz = g.centre.y, ax = g.anchor.x, az = g.anchor.y, members = ms})
	var d := {v = 2, when = int(Time.get_unix_time_from_system()), days = M.day.days, hour = M.day.hour, life = M.life.to_dict(), herds = hs, carry = carry, known = M.hud.known.keys(), walked = Marshalls.raw_to_base64(M.walked), village = M.village.to_dict(), camp = M.camp.to_dict(), news = News.to_list(), weather = M.weather.to_dict()}
	if M.prides.is_inside_tree(): d.prides = M.prides.to_dict(); d.realm = M.realm.to_dict()
	d.heshima = M.heshima.to_dict(); if M.hud.goal.is_finite(): d.goal = [M.hud.goal.x, M.hud.goal.y, M.hud.goal_name]
	d.lion = {x = L.position.x, y = L.position.y, z = L.position.z, heading = L.heading, food = h.food, water = h.water, stamina = L.stamina, kills = h.kills, pose = L.pose, yaw = M.cam.yaw, pitch = M.cam.pitch}
	for k in ["mate", "sister"]: var q: Mate = M.get(k); if q: d[k] = _out(q)
	return d
static func put(M: Node, d: Dictionary) -> void:
	if M.family: M.family.part()
	var L: Lion = M.lion; var h := L.hunt; h.let_go(); h.food = d.lion.food; h.water = d.lion.water; h.kills = {}; for k in d.lion.kills: h.kills[k] = int(d.lion.kills[k])
	_place(L, d.lion); L.lock = null; L.quarry = null; L.springing = false; L.held = false; L.greet = Vector3.ZERO; L.stamina = d.lion.stamina; L.winded = false; L.pose = int(d.lion.pose); L.rig.lie = 1.0 if L.pose == 2 else 0.0; L.rig.sit = 1.0 if L.pose == 1 else 0.0; M.cam.yaw = d.lion.yaw; M.cam.pitch = d.lion.pitch; M.cam._focus = L.position + Vector3.UP
	M.day.days = d.days; M.day.hour = d.hour; M.weather.from_dict(d.get("weather", {})); M.weather.look(0.0); M.day.apply()
	if M.mate and d.has("mate"): _in(M.mate, d.mate, d.life.get("alone", 0.0) < 0.7)
	if M.sister and d.has("sister"): _in(M.sister, d.sister, false)
	elif M.sister: M.sister.revive(L.global_position + Vector3(-2.0, 0.2, 1.5))      # a save from before there were two
	for g: Herd in M.herds: g.forget()
	for i in mini(M.herds.size(), d.herds.size()):
		var g: Herd = M.herds[i]; var q: Dictionary = d.herds[i]; if g.kind != q.kind: continue
		for m in g.members: m.queue_free()
		g.members.clear(); g._alarms.clear(); g.centre = Vector2(q.cx, q.cz); g.anchor = Vector2(q.ax, q.az); g.asleep = false; g._nap = -1.0
		if g is Clan: g.food = null; g.bold = 0.0
		for a in q.members:
			g._spawn(Vector2(a[0], a[1])); var m: Prey = g.members[-1]; m.position = Vector3(a[0], M.world.ground(a[0], a[1]), a[1]); m.heading = a[2]; m.rotation.y = a[2]; m.meat = a[4]; m.stored = bool(int(a[5])); m.scale = Vector3.ONE * float(a[6]); m.sized(); m.fit = a[7]; m.brave = bool(int(a[10])); m._goal = m.p2()
			if int(a[3]) == 0: m.state = Prey.DEAD; m.life = 0.0; m.dead_for = a[9]; if a.size() > 13: m.throat = bool(int(a[12])); m.opened = a[13]
			if int(a[3]) == 0: m.rig.graze = 0.0; m.rig.fall_dir = a[8]; m.rig.fall = 1.0; m.settle = 1.5
			else: m.life = maxf(a[11], 0.1)
			m.rig.reset_pose(); m.rig.update_rig(0.016)
	M.life.from_dict(d.life); if M.prides.is_inside_tree(): M.prides.from_dict(d.get("prides", {})); M.realm.from_dict(d.get("realm", {}))
	News.now = d.days; News.from_list(d.get("news", [])); M.village.from_dict(d.get("village", {})); M.camp.from_dict(d.get("camp", {}))
	M.hud.known = {}; for k in d.known: M.hud.known[k] = true
	M.heshima.from_dict(d.get("heshima", {})); var g: Array = d.get("goal", []); M.hud.goal = Vector2(g[0], g[1]) if g.size() else Vector2.INF; M.hud.goal_name = g[2] if g.size() else ""
	M.walked = Marshalls.base64_to_raw(d.walked); M.map_changed = true
	if d.carry != null: var m: Prey = M.herds[int(d.carry[0])].members[int(d.carry[1])]; h._take(m); h.state = Hunt.CARRY; h._t = 0.0; h._wag = angle_difference(L.heading, m.heading); h._from = m.position
static func _place(l: Lion, d: Dictionary) -> void:
	l.global_position = Vector3(d.x, d.y + 0.05, d.z); l.heading = d.heading; l.rotation.y = d.heading; l.speed = 0.0; l.velocity = Vector3.ZERO; l._stagger = 0.0; l._shove = Vector3.ZERO; l._safe = l.global_position; l.fight.reset(); l.rig.reset_pose()
static func _out(q: Mate) -> Dictionary:
	var s := q.me; return {x = s.position.x, y = s.position.y, z = s.position.z, heading = s.heading, food = s.hunt.food, water = s.hunt.water, health = s.health, gone = q.gone, hidden = not s.visible, mode = Mate.NURSE if q.duty else q.mode if q.mode in [Mate.STAY, Mate.NURSE] else Mate.FOLLOW}
static func _in(q: Mate, d: Dictionary, shown: bool) -> void:
	var s := q.me; s.hunt.let_go(); _place(s, d); s.hunt.food = d.food; s.hunt.water = d.get("water", 0.7); s.health = d.get("health", 1.0); q.gone = d.get("gone", false); s.visible = not q.gone or shown; s.pose = 2 if q.gone else 0; q.court = false; q.goal = null; q.target = null; q.own = false; q._seen = null; q.duty = int(d.mode) == Mate.NURSE; q._enter(int(d.mode)); s.held = false; s.greet = Vector3.ZERO
	if q.gone and d.get("hidden", not shown): q.away()
	else: q.back()
