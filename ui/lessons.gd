class_name Lessons
extends Control
## The first minutes of a new life: one paper card at a time, spoken by the narrator. Whoever does what it says gets the next one.
## Until it is over the other prides mind their own business.
const VOICE := "res://audio/story/first_%s.mp3"
const WIDE := 336.0                # it stands over the paw, out of the way: the middle of the screen is for the plain
const DONE := Color("66703a")
static var now: Lessons
var M: Node; var first: Pride
var steps: Array = []; var i := -1; var t := 0.0; var part := 0.0      # part: how much of this step is done, 0 to 1
var _voice := AudioStreamPlayer.new(); var _len := 0.0; var _was := Vector3.ZERO; var _yaw := 0.0; var _pitch := 0.0; var _ok := 0.0
var _card: PanelContainer; var _col: VBoxContainer; var _line: Control; var _a := 0.0; var _ring: Control

static func begin(m: Node, near: Pride) -> void:
	stop(); if not Options.v.tips: return
	now = Lessons.new(); now.M = m; now.first = near; m.hud.add_child(now)
static func stop() -> void:
	if is_instance_valid(now): now._free_all()
	now = null
func _free_all() -> void:
	if M.prides: M.prides.quiet = false
	if M.music: M.music.under = 1.0
	if _flag: M.hud.goal = Vector2.INF; M.hud.goal_name = ""
	queue_free()
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; if M.prides: M.prides.quiet = true
	M.lion.hunt.felled.connect(_felled); add_child(_voice); _voice.bus = "Sounds"; _ring = Control.new(); _ring.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_ring); _ring.draw.connect(_draw_ring)
	_card = PanelContainer.new(); _card.mouse_filter = Control.MOUSE_FILTER_IGNORE; _card.add_theme_stylebox_override("panel", Look.paper(Look.PAPER, 14)); _card.custom_minimum_size.x = WIDE; add_child(_card)
	_col = VBoxContainer.new(); _col.add_theme_constant_override("separation", 6); _card.add_child(_col); _card.modulate.a = 0.0
	var k := func(a: String) -> String: return Options.key(a)
	var walk := " ".join(["forward", "left", "back", "right"].map(k)); var he: bool = M.life.male
	# name, title, [key, what it does], a line more, how it is done ("" = read it)
	steps = [["look", "Look around", [["Mouse", "look around"]], "", "look"],
		["walk", "Walk", [[walk, "walk"]], "", "walk"],
		["run", "Run", [["hold " + k.call("sprint"), "run while you walk"]], "The yellow toe of the paw is your breath.", "run"],
		["stalk", "Stalk", [["hold " + k.call("stalk") if not Options.v.stalk_once else k.call("stalk"), "creep low through the grass"]], "The green toe shows how well you are hidden.", "stalk"],
		["leap", "Leap", [[k.call("jump"), "leap"]], "", "leap"],
		["paw", "Your body", [], "Red toe: food. Blue: water. Yellow: breath. Green: how well you are hidden. The middle: your health. Food and water are only half full.", "paw"],
		["water", "Drink", [["hold " + k.call("attack"), "drink at the edge"]], "The flag on the compass and on the small map leads to the nearest water.", "water"],
		["hunt", "Your first hunt", [[k.call("lock"), "choose an animal"], [k.call("stalk"), "creep close, unseen"], [k.call("jump"), "leap on it from a run"], ["hold " + k.call("attack"), "hang on and bite"]], "The flag leads to a herd. Pick one marked as a slow one.", "hunt"],
		["eat", "Eat", [["hold " + k.call("attack"), "eat"], [k.call("carry"), "carry it away"]], "", "eat"],
		["points", "Heshima, your points", [[k.call("honours"), "Heshima and badges"]], "Heshima means respect. You earn it with kills, won fights and land, new places, cubs and badges. When the ring is full, you get a new title.", "seal"]]
	if he and first: steps.append(["fight", "Fighting", [[k.call("attack"), "strike"], ["hold " + k.call("attack"), "wrestle, face to face"], [k.call("jump"), "leap at him"], [k.call("sprint"), "turn and run away"]], "The violet mark on the compass is the old male. He waits until you come.", ""])
	steps.append(["rest", "That is all", [[M.hud._help_cap(), "controls, at any time"], [k.call("help"), "all keys"], [k.call("roar"), "roar"]], "", ""])
	_next()
func _next() -> void:
	i += 1; if i < steps.size() and steps[i][0] == "eat" and not _killed: i += 1      # he passed over the hunt: nothing to eat
	t = 0.0; part = 0.0; _ok = 0.0; _was = M.lion.position; _yaw = M.cam.yaw; _pitch = M.cam.pitch; _voice.stop()
	if i >= steps.size(): _finish(); return
	_begun = M.lion.hunt.water if steps[i][0] == "water" else M.lion.hunt.food; _look = 0.0; _herd = null; if _flag: _flag = false; M.hud.goal = Vector2.INF; M.hud.goal_name = ""
	var s: Array = steps[i]; var f: String = VOICE % s[0]; _len = 0.0
	if ResourceLoader.exists(f): _voice.stream = load(f); _len = _voice.stream.get_length(); _voice.play()
	for c in _col.get_children(): _col.remove_child(c); c.queue_free()
	var top := HBoxContainer.new(); _col.add_child(top); var h := Look.label(s[1], "head", 21, Look.EARTH); h.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(h); top.add_child(Look.label("%d of %d" % [i + 1, steps.size()], "ital", 16, Look.FADED))
	if s[2].size():
		var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 5); _col.add_child(g)
		for r: Array in s[2]: g.add_child(_key(r[0])); var l := Look.label(r[1], "", 19); l.size_flags_vertical = Control.SIZE_SHRINK_CENTER; g.add_child(l)
	if s[3] != "": var l := Look.label(s[3], "", 18); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = WIDE - 28.0; _col.add_child(l)
	_line = Control.new(); _line.custom_minimum_size.y = 5; _line.mouse_filter = Control.MOUSE_FILTER_IGNORE; _line.draw.connect(_draw_line_); _col.add_child(_line)
	var foot := HBoxContainer.new(); foot.add_theme_constant_override("separation", 8); _col.add_child(foot)
	for q in [["Enter", "next"], ["Backspace", "skip all"]]: foot.add_child(_key(q[0], 12)); var l := Look.label(q[1], "ital", 15, Look.FADED); l.size_flags_vertical = Control.SIZE_SHRINK_CENTER; foot.add_child(l); var gap := Control.new(); gap.custom_minimum_size.x = 10; foot.add_child(gap)
	_card.reset_size(); _a = 0.0
func _key(t_: String, size_ := 15) -> Control:
	var p := PanelContainer.new(); var b := StyleBoxFlat.new(); b.bg_color = Look.INK if size_ > 14 else Color(Look.INK, 0.62); b.set_corner_radius_all(4); b.content_margin_left = 9; b.content_margin_right = 9; b.content_margin_top = 1; b.content_margin_bottom = 1; p.add_theme_stylebox_override("panel", b); p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(Look.label(t_, "head", size_, Look.PAPER)); return p
func _draw_line_() -> void:
	var w := _line.size.x; _line.draw_rect(Rect2(0, 1, w, 3), Color(Look.INK, 0.14)); _line.draw_rect(Rect2(0, 1, w * part, 3), DONE if part >= 1.0 else Look.EARTH)
var _begun := 0.0; var _look := 0.0; var _herd: Herd; var _flag := false; var _killed := false; var _meat: Variant      # the animal he killed: it may be gone later
func _felled(m: Prey, _lead: bool) -> void: _killed = true; _meat = m
## The way to the water, to his kill, or to a herd of small animals, some of them slow: a first hunt that can be won.
func _lead_to(dt: float) -> void:
	_look -= dt; if _look > 0.0: return
	_look = 1.0; var here := Vector2(M.lion.position.x, M.lion.position.z); var to := Vector2.INF
	if steps[i][4] == "water": var q := Savanna.pool_at(here); var c := Vector2(q.x, q.y); to = c + (here - c).limit_length(q.w * 0.95)
	elif steps[i][4] == "eat":
		if is_instance_valid(_meat) and _meat.meat > 0.02: to = _meat.p2()
		else: part = 1.0      # nothing left of it: go on
	else:
		var best := INF
		for h: Herd in M.herds:
			if not h.kind in ["impala", "warthog", "zebra", "wildebeest"] or h.members.is_empty(): continue
			var d := h.centre.distance_to(here) * (1.0 if h.kind in ["impala", "warthog"] else 1.7) * (0.7 if h == _herd else 1.0); if d < best: best = d; _herd = h
		if _herd:
			var bd := INF; for m: Prey in _herd.members:
				if not m.alive(): continue
				if m.get_index() % 2 == 0: m.fit = minf(m.fit, 0.82)
				var d := m.p2().distance_to(here); if d < bd: bd = d; to = m.p2()
	var far := to.is_finite() and to.distance_to(here) > 16.0
	if far: M.hud.goal = to; M.hud.goal_name = {water = "the water", eat = "your kill"}.get(steps[i][4], "the herd"); _flag = true
	elif _flag: _flag = false; M.hud.goal = Vector2.INF; M.hud.goal_name = ""
## A ring round what the card talks about: the paw, or the seal with the points.
func _draw_ring() -> void:
	if i < 0 or i >= steps.size() or not steps[i][4] in ["paw", "seal"]: return
	var c: Control = M.hud._paw if steps[i][4] == "paw" else M.hud._seal; var r := c.get_rect(); var x := 0.5 + 0.5 * sin(t * 4.0)
	_ring.draw_arc(r.get_center(), r.size.x * 0.5 + 6.0 + 5.0 * x, 0.0, TAU, 72, Color(0.96, 0.78, 0.42, (0.45 + 0.4 * x) * _a), 3.5, true)
func _process(dt: float) -> void:
	if i >= steps.size(): return
	if M.life.over: stop(); return
	if M.life.leaping or M.screens.page != "": return
	var L: Lion = M.lion; var foes: bool = M.prides != null and M.prides.hostile() != null and steps[i][0] != "fight"
	var away: bool = foes or t > 2.0 and (L.speed > 8.0 and steps[i][4] != "run" or L.hunt.state in [Hunt.HOLD, Hunt.FINISH] or L.springing and steps[i][4] == "hunt")      # nothing in the way of a chase
	_a = move_toward(_a, 0.0 if away else 1.0, dt * 4.0); if foes and _a <= 0.0: _card.modulate.a = 0.0; return
	t += dt; var e := smoothstep(0.0, 1.0, _a)
	_card.modulate.a = e; _card.reset_size()
	var foot: float = M.hud._paw.position.y - 18.0; var small := minf(1.0, (foot - M.hud._seal.position.y - M.hud._seal.size.y - 26.0) / _card.size.y)      # with very large signs there is less room between the seal and the paw
	_card.scale = Vector2.ONE * small; _card.position = Vector2(26.0 - 14.0 * (1.0 - e), foot - _card.size.y * small)
	if M.music: M.music.under = move_toward(M.music.under, 0.42 if _voice.playing else 1.0, dt)
	var add := 0.0; var moved := Vector2(L.position.x - _was.x, L.position.z - _was.z).length(); _was = L.position
	match steps[i][4]:
		"look": add = (absf(angle_difference(_yaw, M.cam.yaw)) + absf(M.cam.pitch - _pitch)) / 1.3; _yaw = M.cam.yaw; _pitch = M.cam.pitch
		"walk": add = moved / 7.0 if moved < 2.0 else 0.0
		"run": add = dt / 1.6 if L.speed > 4.2 and L._pressed("sprint") else 0.0
		"stalk": add = dt / 1.8 if L.rig.stalk > 0.5 else 0.0
		"leap": add = 1.0 if L.springing or L.velocity.y > 2.5 and not L.is_on_floor() else 0.0
		"water": _lead_to(dt); part = clampf((L.hunt.water - _begun) / maxf(0.9 - _begun, 0.05), 0.0, 1.0)
		"hunt": _lead_to(dt); add = 1.0 if _killed else 0.0
		"eat": part = maxf(part, clampf((L.hunt.food - _begun) / minf(0.2, maxf(0.98 - _begun, 0.02)), 0.0, 1.0)); _lead_to(dt)
		_: add = dt / maxf(_len + 3.0, 7.5 + 1.2 * steps[i][2].size())      # only to read
	if t > 0.4: part = minf(part + add, 1.0)
	_line.queue_redraw(); _ring.queue_redraw()
	if part >= 1.0:
		_ok += dt; if _ok > 0.6 and not _voice.playing: _next()
		return
	# he walked right up to the old male: then the last thing he must know comes at once
	if first == null or not M.prides.quiet: return
	var f := -1; for q in steps.size(): if steps[q][0] == "fight": f = q
	if f > i and M.prides.rival_near(L.position, 38.0): var s: Array = steps[f]; steps.remove_at(f); steps.insert(i, s); i -= 1; _next()
	elif f < i or f == i and M.prides.rival_near(L.position, 24.0): M.prides.quiet = false
func _finish() -> void:
	var p := first; stop(); if p and (p.yours or p.mood != Pride.CALM): return
	if p: M.hud.announce(p.name, Options.words("An old male holds this land. Fight him for it (E)"))
	elif p == null: M.hud.announce("Simba Kopje", "Your den. Look for water and meat.")
func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey; if k == null or not k.pressed or k.echo or M.screens.page != "" or M.life.over: return
	if k.keycode in [KEY_ENTER, KEY_KP_ENTER]: get_viewport().set_input_as_handled(); _next()
	elif k.keycode == KEY_BACKSPACE: get_viewport().set_input_as_handled(); i = steps.size(); _finish()
