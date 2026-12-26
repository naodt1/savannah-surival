class_name LionPage
extends Node
## Making your lion: a page of the notebook on the left, five small tabs, and the lion himself large beside it.
## Every slider ends where real lions end (Genes.SPAN).
static var now: LionPage
static var tab := 0
static var _grown := false; static var _asked := false       # how old you see him; what you asked for before the mane showed him grown
static var _marks := 0; static var _guide := false
static var _turn := 1.70; static var _tilt := 0.03; static var _near := 1.0; static var _hold := 0.0
static var _eye := [Vector3.ZERO, 4.2, 40.0]                  # what the camera looks at, from how far, how wide: it glides there
const TABS := ["Basics", "Face", "Body", "Coat", "Mane"]
const LEFT := 64.0; const AT := 196.0; const WIDE := 324.0    # where the lines begin, where what you set begins, how wide it is
## coat, mane's outer edge, around the face; the names for him and for her
const COATS := [["Greyish", Color("a59c91"), Color("675f58"), "Greyish"], ["Black mane", Color("b8925c"), Color("1b1618"), "Tawny"], ["White", Color("f4efe2"), Color("d8c7a4"), "White"], ["Dark brown", Color("a9713a"), Color("35241a"), "Dark brown"]]
var U: Screens
var M: Node3D
var L: Lion
var _r: Control; var _body: Control; var _card: Control; var _bars: Control; var _tabs: HBoxContainer; var _when: Control; var _go: Button; var _from := -1

static func open(u: Screens) -> void:
	var again := u.page == "create"; var m := u.M; var F: Life = m.life
	if float(F.genes.get("seed", 0.0)) == 0.0: Genes.own(F.genes)      # a face of its own
	if not again:
		m.lion.pose = 0; m.lion.rig.settle(0); m.lion.scars = []; _marks = 0; _grown = false; _asked = false; tab = 0; _turn = 1.70; _tilt = 0.03; _near = 1.0; _hold = 0.0; _eye[0] = Vector3.ZERO
	m.day.hour = 8.6; m.day.apply(); for q in [m.mate, m.sister]: if q: q.me.visible = false
	var p := LionPage.new(); p.U = u; p.M = m; p.L = m.lion; p._r = u._open("create"); p._r.add_child(p)
func _ready() -> void: now = self; _build(); get_viewport().size_changed.connect(func() -> void: if U.page == "create" and now == self: open.call_deferred(U))
func _exit_tree() -> void: if now == self: now = null
func _him() -> bool: return M.life.male
func _build() -> void:
	var F: Life = M.life; var v := U._view()
	var pad := Control.new(); pad.set_anchors_preset(Control.PRESET_FULL_RECT); _r.add_child(pad); pad.gui_input.connect(_handled)
	var side := Control.new(); side.set_anchors_preset(Control.PRESET_FULL_RECT); side.mouse_filter = Control.MOUSE_FILTER_IGNORE; _r.add_child(side); side.draw.connect(_paper.bind(side))
	var stop := Control.new(); stop.size = Vector2(574, v.y); _r.add_child(stop)      # dragging on the paper does not turn him
	var t := Look.label("Your lion" if _him() else "Your lioness", "head", 40, Look.INK, 2); t.position = Vector2(LEFT, 34); stop.add_child(t)
	_tabs = HBoxContainer.new(); _tabs.position = Vector2(LEFT - 6, 102); _tabs.add_theme_constant_override("separation", 3); stop.add_child(_tabs)
	for i in TABS.size():
		var b := Look.button(TABS[i], 21); b.pressed.connect(show_tab.bind(i)); _tabs.add_child(b)
	_body = Control.new(); stop.add_child(_body)
	var row := HBoxContainer.new(); row.position = Vector2(LEFT - 6, v.y - 86); row.add_theme_constant_override("separation", 22); stop.add_child(row)
	_go = Look.button("Begin", 28, _begin); row.add_child(_go); SettingsPage._ink(_go, true)
	for q in ["normal", "pressed", "hover_pressed", "focus", "hover"]: var s: StyleBoxFlat = _go.get_theme_stylebox(q); s.content_margin_left = 24; s.content_margin_right = 24
	for b in [["Surprise me", surprise], ["Back", U.title]]: var k := Look.button(b[0], 22, b[1]); k.size_flags_vertical = Control.SIZE_SHRINK_CENTER; row.add_child(k)
	# beside him: how old you see him, and a guide for those who want one
	_when = Panel.new(); _when.add_theme_stylebox_override("panel", Look.paper()); _when.size = Vector2(404, 54); _when.position = Vector2(574 + (v.x - 574 - 404) * 0.5, v.y - 78); _r.add_child(_when)
	var hint := Look.label("Drag to turn. Scroll to come closer.", "ital", 18, Color(1, 1, 1, 0.8)); hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); _r.add_child(hint); hint.position = Vector2(620, 34)
	_card = Control.new(); _card.size = Vector2(390, 470); _card.position = Vector2(v.x - 420, 84); _card.mouse_filter = Control.MOUSE_FILTER_IGNORE; _card.visible = _guide; _r.add_child(_card); _card.draw.connect(_draw_card)
	var ask := Panel.new(); ask.add_theme_stylebox_override("panel", Look.paper()); _r.add_child(ask); var g := Icons.on(Look.button("How lions live" if _him() else "How lionesses live", 20), "guide", 22); ask.add_child(g); g.position = Vector2(8, 4); ask.size = g.get_combined_minimum_size() + Vector2(16, 8); ask.position = Vector2(v.x - 30 - ask.size.x, 28)
	g.pressed.connect(func() -> void: _guide = not _guide; _card.visible = _guide)
	if tab == 4 and not _him(): tab = 0
	_ages(); fill(); shown(); _go.grab_focus()
func _paper(c: Control) -> void:
	var h := U._view().y; var edge := PackedVector2Array([Vector2.ZERO]); for i in 41: var y := h * i / 40.0; edge.append(Vector2(574.0 + 9.0 * sin(i * 1.9) + 6.0 * sin(i * 4.3 + 1.0), y))
	edge.append(Vector2(0, h)); var sh := PackedVector2Array(); for p in edge: sh.append(p + (Vector2(9, 0) if p.x > 0 else Vector2.ZERO))
	c.draw_colored_polygon(sh, Color(0, 0, 0, 0.25)); c.draw_colored_polygon(edge, Look.PAPER); c.draw_line(Vector2(LEFT, 150), Vector2(520, 150), Color(Look.EARTH, 0.8), 2.0); c.draw_line(Vector2(LEFT, h - 104), Vector2(520, h - 104), Color(Look.INK, 0.18), 1.0)
func _ages() -> void:
	for c in _when.get_children(): c.free()
	var names := ["Now, at three", "Grown, at five"]; var row := HBoxContainer.new(); row.position = Vector2(14, 8); row.add_theme_constant_override("separation", 8); _when.add_child(row)
	for i in 2: var b := Look.button(names[i], 21, func() -> void: _grown = i == 1; _asked = _grown; _ages(); shown()); row.add_child(b); SettingsPage._ink(b, _grown == (i == 1))
	_when.size = row.get_combined_minimum_size() + Vector2(28, 16); _when.position.x = 574 + (U._view().x - 574 - _when.size.x) * 0.5

# ---------------------------------------------------------------- the tabs
func show_tab(i: int) -> void:
	if i == tab: return
	_from = tab; tab = i; _hold = 0.0; _near = 1.0; _tilt = 0.03; _grown = true if i == 4 else _asked; _ages(); fill(); shown()
func fill() -> void:
	for i in TABS.size(): SettingsPage._ink(_tabs.get_child(i), i == tab)
	(_tabs.get_child(4) as Button).visible = _him()
	for c in _body.get_children(): c.queue_free()
	_bars = null; var g: Dictionary = M.life.genes; var own := Genes.kind(g) == Genes.BLACK_MANE; var y := 182.0
	match TABS[tab]:
		"Basics":
			_name(y); y += 62; _pick("Sex", y, ["Lion", "Lioness"], 0 if _him() else 1, _sex); y += 62
			_label("Type", y); _types(y + 38); y += 178
			_pick("Build", y, ["Lean", "Medium", "Heavy"], 0 if g.build < -0.33 else 2 if g.build > 0.33 else 1, func(i: int) -> void: g.build = i - 1.0); y += 58
			_bars = Control.new(); _bars.position = Vector2(LEFT, y); _bars.size = Vector2(460, 170); _bars.mouse_filter = Control.MOUSE_FILTER_IGNORE; _body.add_child(_bars); _bars.draw.connect(_draw_bars.bind(_bars))
		"Face":
			var eyes := []; for i in 9: var q := g.duplicate(); q.eyes = i / 8.0; var c := Genes.iris(q); eyes.append(Color(0.66 * c.x, 0.40 * c.y, 0.13 * c.z).clamp())
			for q in [["eyes", "Eyes", "brown" if Genes.kind(g) != Genes.WHITE else "hazel", "gold", eyes], ["nose", "Nose", "pink", "black", [Color("b8776a"), Color("75493f"), Color("221815")]], ["muzzle", "Muzzle", "narrow", "broad"], ["cheeks", "Cheeks", "slim", "full"], ["ears", "Ears", "small", "large"], ["head", "Head", "small", "large"]]: _dial(q, y); y += 76
			_note("Noses darken with the years.", y)
		"Body":
			for q in [["height", "Height", "short", "tall"], ["limbs", "Legs", "slim", "sturdy"], ["belly", "Belly", "tucked in", "full"]]: _dial(q, y); y += 76
			_pick("Scars", y, ["None", "A few", "Many"], _marks, func(i: int) -> void: _marks = i; _scar()); y += 60; _note("More scars come with every fight.", y)
		"Coat":
			if own: _dial(["gold", "Colour", "sandy", "golden", [Color("bfa98c"), Color("c39a62"), Color("b97a30")]], y); y += 76
			for q in [["shade", "Shade", "dark", "light"], ["marks", "Markings", "pale belly", "dark back"], ["spots", "Leg spots", "none", "clear"]]: _dial(q, y); y += 76
			if not _him(): _dial(["fur", "Fur", "short", "thick"], y); y += 76
			_note("Grown lions keep spots only on their legs." if own else "The colour itself comes with the type.", y)
		"Mane":
			if own: _dial(["dark", "Colour", "blond", "black", [Color("d6bf95"), Color("8a6f4c"), Color("4a3a2c"), Color("1d1915")]], y); y += 76
			for q in [["fur", "Hair", "thin", "thick"], ["reach", "Spread", "neck only", "to the belly"]]: _dial(q, y); y += 76
			_note("It grows and darkens until he is five or six." if own else "The colour comes with the type.", y)
	if _from >= 0 and U._moves():
		var way := 40.0 if tab > _from else -40.0; var t := create_tween(); t.set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); _body.position.x = way; _body.modulate.a = 0.0; t.tween_property(_body, "position:x", 0.0, 0.28); t.tween_property(_body, "modulate:a", 1.0, 0.24)
	_from = -1
func _label(t: String, y: float) -> void: var l := Look.label(t, "bold", 22); l.position = Vector2(LEFT, y); _body.add_child(l)
func _note(t: String, y: float) -> void: var l := Look.label(t, "ital", 18, Look.EARTH); l.position = Vector2(LEFT, y + 4); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 440; l.size = Vector2(440, 0); _body.add_child(l)
func _name(y: float) -> void:
	var F: Life = M.life; _label("Name", y); var nm := LineEdit.new(); nm.text = F.his_name; nm.max_length = 12; nm.position = Vector2(AT, y - 8); nm.size = Vector2(WIDE, 42); nm.context_menu_enabled = false
	nm.add_theme_font_override("font", Look.font("hand")); nm.add_theme_font_size_override("font_size", 27); nm.add_theme_color_override("font_color", Look.INK); nm.add_theme_color_override("caret_color", Look.EARTH)
	for s in ["normal", "focus"]: var b := StyleBoxFlat.new(); b.bg_color = Color(1, 1, 1, 0.0); b.border_color = Look.EARTH if s == "focus" else Look.FADED; b.border_width_bottom = 2; b.content_margin_left = 4; nm.add_theme_stylebox_override(s, b)
	nm.text_changed.connect(func(q: String) -> void: F.his_name = q.strip_edges() if q.strip_edges() != "" else ("Jabari" if F.male else "Nia")); _body.add_child(nm)
func _sex(i: int) -> void:
	var F: Life = M.life; if F.male == (i == 0): return
	var own: bool = F.his_name in (Life.SONS if F.male else Life.DAUGHTERS); F.male = i == 0; if own: F.his_name = (Life.SONS if F.male else Life.DAUGHTERS).pick_random()
	open.call_deferred(U)
func _pick(t: String, y: float, names: Array, on: int, set_to: Callable) -> void:
	_label(t, y); var row := HBoxContainer.new(); row.position = Vector2(AT - 8, y - 1); row.add_theme_constant_override("separation", 6); _body.add_child(row); var all: Array[Button] = []
	for i in names.size():
		var b := Look.button(names[i], 21); all.append(b); row.add_child(b); SettingsPage._ink(b, i == on)
		b.pressed.connect(func() -> void:
			set_to.call(i)
			for k in all.size(): SettingsPage._ink(all[k], k == i)
			shown())
## A slider from one natural extreme to the other. With colours, its line shows what you get.
func _dial(q: Array, y: float) -> void:
	var g: Dictionary = M.life.genes; var span: Array = Genes.SPAN[q[0]]; var painted := q.size() > 4; _label(q[1], y)
	if painted:
		var line := TextureRect.new(); var t := GradientTexture2D.new(); var gr := Gradient.new(); var cs := PackedColorArray(q[4]); var at := PackedFloat32Array(); for i in cs.size(): at.append(i / float(cs.size() - 1))
		gr.offsets = at; gr.colors = cs; t.gradient = gr; t.width = int(WIDE); t.height = 12; line.texture = t; line.position = Vector2(AT, y + 11); line.size = Vector2(WIDE, 12); line.mouse_filter = Control.MOUSE_FILTER_IGNORE; _body.add_child(line)
		line.draw.connect(func() -> void: line.draw_rect(Rect2(Vector2.ZERO, line.size), Color(Look.INK, 0.55), false, 1.0))
	var s := HSlider.new(); s.name = q[0]; s.min_value = span[0]; s.max_value = span[1]; s.step = (span[1] - span[0]) / 40.0; s.value = g.get(q[0], 0.0); s.position = Vector2(AT, y + 2); s.size = Vector2(WIDE, 30); U._slider(s); _body.add_child(s)
	if painted: for k in ["slider", "grabber_area", "grabber_area_highlight"]: s.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	s.draw.connect(func() -> void: if s.has_focus(): s.draw_rect(Rect2(-8, -1, s.size.x + 16, s.size.y + 2), Color(Look.EARTH, 0.55), false, 2.0))
	s.mouse_entered.connect(func() -> void: if not get_viewport().gui_get_focus_owner() is LineEdit: s.grab_focus())
	s.value_changed.connect(func(x: float) -> void: g[q[0]] = x; shown())
	for e in [[q[2], 0.0], [q[3], 1.0]]: var l := Look.label(e[0], "ital", 17, Look.FADED); l.position = Vector2(AT + (WIDE - l.get_combined_minimum_size().x) * e[1], y + 30); _body.add_child(l)
## The four types, each as a small head in its own colours.
func _types(y: float) -> void:
	var row := HBoxContainer.new(); row.position = Vector2(LEFT - 6, y); row.add_theme_constant_override("separation", 4); _body.add_child(row)
	for i in COATS.size():
		var b := Button.new(); b.flat = true; b.custom_minimum_size = Vector2(114, 118); row.add_child(b); for q in ["normal", "hover", "pressed", "focus", "disabled"]: b.add_theme_stylebox_override(q, StyleBoxEmpty.new())
		b.draw.connect(func() -> void:
			var on := Genes.kind(M.life.genes) == i
			if on or b.has_focus() or b.is_hovered(): b.draw_style_box(_frame(on), Rect2(Vector2(1, 1), b.size - Vector2(2, 2)))
			_head(b, Vector2(b.size.x * 0.5, 48), COATS[i][1], COATS[i][2], _him())
			var f := Look.font("bold" if on else ""); var nm: String = COATS[i][0 if _him() else 3]; b.draw_string(f, Vector2((b.size.x - f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x) * 0.5, 107), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Look.INK))
		b.pressed.connect(func() -> void: _type(M.life.genes, i); shown(); for o in row.get_children(): o.queue_redraw())
		b.mouse_entered.connect(b.queue_redraw); b.mouse_exited.connect(b.queue_redraw)
static func _frame(on: bool) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = Color(Look.EARTH, 0.10 if on else 0.0); s.border_color = Color(Look.EARTH, 1.0 if on else 0.4); s.set_border_width_all(2); s.set_corner_radius_all(4); s.anti_aliasing = true; return s
static func _type(g: Dictionary, i: int) -> void:
	if Genes.kind(g) != i: g.kind = [i, i]; g.dark = 0.85; g.gold = 0.45
static func _head(c: CanvasItem, at: Vector2, coat: Color, mane: Color, maned: bool) -> void:
	var dark := coat.darkened(0.55)
	if maned:
		var pts := PackedVector2Array(); for i in 72: var a := i * TAU / 72.0; pts.append(at + Vector2(0, 2) + Vector2(sin(a), -cos(a)) * (33.0 + 2.6 * absf(sin(a * 9.0)) + 3.0 * maxf(-cos(a), 0.0)))
		c.draw_colored_polygon(pts, mane); c.draw_circle(at + Vector2(0, 1), 25.0, mane.lerp(coat, 0.45), true, -1.0, true)
	for s in [-1.0, 1.0]: c.draw_circle(at + Vector2(17.0 * s, -17.0), 8.0, coat.darkened(0.18), true, -1.0, true); c.draw_circle(at + Vector2(17.0 * s, -16.5), 4.4, dark, true, -1.0, true)
	var f := PackedVector2Array(); for i in 48: var a := i * TAU / 48.0; f.append(at + Vector2(sin(a) * (19.5 - 4.0 * smoothstep(0.0, 1.0, -cos(a))), -cos(a) * 23.0 + 1.0))
	c.draw_colored_polygon(f, coat); f.append(f[0]); c.draw_polyline(f, coat.darkened(0.22), 1.2, true)
	for s in [-1.0, 1.0]: c.draw_circle(at + Vector2(5.4 * s, 13.5), 6.4, coat.lerp(Color("f6efe0"), 0.6), true, -1.0, true); c.draw_circle(at + Vector2(8.2 * s, -4.0), 3.1, Color("241a13"), true, -1.0, true); c.draw_circle(at + Vector2(8.2 * s, -4.0), 1.9, Color("c98a2b"), true, -1.0, true); c.draw_circle(at + Vector2(8.2 * s, -4.0), 0.9, Color("241a13"), true, -1.0, true)
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 5.5), at + Vector2(5, 5.5), at + Vector2(0, 11.5)]), Color("241a13")); c.draw_line(at + Vector2(0, 11), at + Vector2(0, 16), Color("241a13"), 1.4, true)

# ---------------------------------------------------------------- what the choices do
func _scar() -> void:
	var l: Array = []; var want: int = [0, 3, 8][_marks]; for i in 40: if l.size() < want: for s in Scars.wild(9.0, true): if l.size() < want: l.append(s)
	for s in l: s.t = Scars.today - 30.0
	L.scars = l
func surprise() -> void:
	var F: Life = M.life; F.male = randf() < 0.5; F.his_name = (Life.SONS if F.male else Life.DAUGHTERS).pick_random(); var g := Genes.wild(); g.build = [-1.0, 0.0, 1.0].pick_random(); g.kind = [0, 0]; g.kind.fill(randi() % 4); F.genes = g; open(U)
func _begin() -> void: U._through(func() -> void: _grown = false; M.life.begin(); U._bring(); U._begin(), Color.BLACK, 0.1)
## Puts the choices onto the lion you see.
func shown() -> void:
	M.life.apply(); if _grown and _him(): L.set_size(Life.size_at(5.5, true) * Life.frame(M.life.genes)); L.rig.set_age(5.5, true)
	_when.visible = _him(); if is_instance_valid(_bars): _bars.queue_redraw()
func _draw_bars(c: Control) -> void:
	var g: Dictionary = M.life.genes; var m := _him(); var y := 12.0; var f := Look.font("")
	for q in [["Speed", Genes.speed(g, m), 0.90, 1.12], ["Breath", Genes.wind(g), 0.80, 1.18], ["Bite and hold", Genes.grip(g, m), 0.50, 1.35], ["Fighting", Genes.strike(g, m) * Genes.guard(g, m), 0.35, 1.50], ["Appetite", Genes.hunger(g, m), 0.70, 1.20]]:
		c.draw_string(f, Vector2(0, y + 5), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Look.INK); var w := WIDE * clampf(inverse_lerp(q[2], q[3], q[1]), 0.04, 1.0); c.draw_rect(Rect2(AT - LEFT, y - 5, WIDE, 9), Color(Look.INK, 0.12)); c.draw_rect(Rect2(AT - LEFT, y - 5, w, 9), Look.BLOOD if q[0] == "Appetite" else Look.OCHRE); y += 27.0
	c.draw_string(Look.font("ital"), Vector2(0, y + 8), "Cubs take after both parents, in looks and in strength.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Look.EARTH)

# ---------------------------------------------------------------- looking at him
func _handled(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: _turn -= e.relative.x * 0.008; _tilt = clampf(_tilt + e.relative.y * 0.004, -0.08, 0.7); _hold = 6.0
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _near = clampf(_near * (0.93 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.07), 0.6, 1.25)
	elif e is InputEventMagnifyGesture: _near = clampf(_near / e.factor, 0.6, 1.25)
	elif e is InputEventPanGesture: _near = clampf(_near * (1.0 + e.delta.y * 0.02), 0.6, 1.25)
func orbit(dt: float) -> void:
	var fwd := Vector3(-sin(L.heading), 0, -cos(L.heading)); L.pose = 0; L.auto = {x = 0.0, look = (fwd + Vector3(0, -0.04, 0)).normalized()}; _hold -= dt; var s: float = L.rig.size; var close: bool = TABS[tab] in ["Face", "Mane"]
	var to: Array = [L.rig.head_position() + fwd * 0.10 * s, 1.6, 34.0] if TABS[tab] == "Face" else [L.global_position + Vector3.UP * 0.80 * s + fwd * 0.40 * s, 3.1, 36.0] if close else [L.global_position + Vector3.UP * 0.62, 4.35, 40.0]
	if _hold < 0.0:                # the whole lion turns slowly; a face stays in view
		if close: _turn = lerp_angle(_turn, PI + SIDE * (0.62 if TABS[tab] == "Face" else 1.05) + 0.28 * sin(Time.get_ticks_msec() * 0.0003), 1.0 - exp(-3.5 * dt))
		else: _turn += dt * 0.16
	var k := 1.0 if _eye[0] == Vector3.ZERO or M.testing and not U.moving else 1.0 - exp(-5.0 * dt); _eye[0] = (_eye[0] as Vector3).lerp(to[0], k); _eye[1] = lerpf(_eye[1], to[1] * _near, k); _eye[2] = lerpf(_eye[2], to[2], k)
	var a := L.heading + _turn; var mid: Vector3 = _eye[0]; var d: float = _eye[1]; var at := mid + Vector3(sin(a) * cos(_tilt), sin(_tilt), cos(a) * cos(_tilt)) * d; at.y = maxf(at.y, M.world.ground(at.x, at.z) + 0.35)
	M.cam.fov = _eye[2]; M.cam.global_position = at; M.cam.look_at(mid); M.cam.global_position -= M.cam.global_basis.x * 287.0 * 2.0 * d * tan(deg_to_rad(_eye[2]) * 0.5) / U._view().y      # into the middle of what the paper leaves free
const SIDE := -1.0      # the side the morning sun is on

## How each sex lives in nature. A guide while choosing, never a rule.
const LIVES := {true: ["How lions live", [["Alone first", "A young male has no pride. He beats the males of one, and its lionesses may choose him (B)."], ["The border", "Males walk it at dusk, mark it (L) and roar. Old scent draws strange males."], ["Strange males", "Males meet them. If they win, they kill small cubs and take the den."], ["Hunting", "The lionesses do most of it. Males do well from thick cover and on heavy prey."], ["At the meat", "Males eat first. The lionesses wait."], ["The young", "Sons leave when grown. Daughters often stay."]]],
	false: ["How lionesses live", [["Hunting", "Sisters hunt together, one on each side. They go unseen even in the open."], ["Cubs", "She hides them in the den and nurses them. They need her back within a day. Sisters nurse each other's cubs."], ["The male", "He marks the border, meets strange males, and eats first."], ["New males", "If he is driven off, they kill small cubs, and one takes his place."], ["The young", "Daughters often stay on the land. Sons leave when grown."]]]}
func _draw_card() -> void:
	var w: Array = LIVES[M.life.male]; _card.draw_style_box(Look.paper(), Rect2(Vector2.ZERO, _card.size)); _card.draw_string(Look.font("head", 1), Vector2(24, 46), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Look.INK); _card.draw_line(Vector2(24, 60), Vector2(_card.size.x - 24, 60), Color(Look.EARTH, 0.8), 2.0); var y := 90.0; var f := Look.font(""); var wide := _card.size.x - 48.0
	for q0 in w[1]:
		var q := [q0[0], Options.words(q0[1])]
		_card.draw_string(Look.font("bold"), Vector2(24, y), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Look.EARTH); _card.draw_multiline_string(f, Vector2(24, y + 22), q[1], HORIZONTAL_ALIGNMENT_LEFT, wide, 18, -1, Look.INK); y += 34.0 + f.get_multiline_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, wide, 18).y
	_card.draw_string(Look.font("ital"), Vector2(24, y + 4), "Only a guide. Live as you like.", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Look.INK)
	if absf(_card.size.y - y - 24.0) > 2.0: _card.set_deferred("size", Vector2(_card.size.x, y + 24.0)); _card.queue_redraw.call_deferred()
