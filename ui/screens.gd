class_name Screens
extends CanvasLayer
## Everything that is not play: loading, title, the opening, pause, chart, journal, saves, chapters and endings.
var M: Node3D
var page := ""                    # which one is open, "" while playing
var slot := ""                    # the save this life belongs to
var _root: Control
var _shot: Image
var _reel: Array = []; var _reel_i := -1; var _reel_t := 0.0; var _line: Label; var _sub: Label; var _black: ColorRect
var _auto := 0.0
var _then := Callable(); var _hold := 0.0
const GUIDE := [["Moving", [["W A S D", "walk"], ["Shift", "run far; flat out on a hunt"], ["F", "trot"], ["Ctrl or C", "stalk low"], ["Space", "leap"], ["X", "sit, lie down, stand"], ["Mouse, wheel", "look, come closer"]]],
	["Hunting", [["Tab, right click", "choose an animal"], ["E or click", "pounce, hang on, swipe"], ["hold E", "eat, drink"], ["G", "carry a kill, put it down"], ["R", "roar, warn off rivals"], ["Q", "ask for help hunting"], ["T", "companion waits, follows"], ["Z", "call the family"], ["K", "cubs come along, or hide"]]],
	["Living", [["B", "stay together, have cubs"], ["M", "map"], ["J", "journal"], ["N", "six months later"], ["V", "night eyes"], ["L", "mark your border"], ["F5", "save now"], ["Esc", "pause"], ["H", "this page"]]]]

func _ready() -> void:
	layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS
# ---------------------------------------------------------------- how pages come and go
const DEPTH := {"title": 0, "": 0, "pause": 0}      # everything else lies one page deeper
const LEFT := ["title", "create", "settings"]         # sheets that lie along the left edge
const WHOLE := ["loading", "chapter", "reel"]          # full pages: they fade as one, over whatever comes next
var moving := false               # tests may ask for motion; otherwise they get still pages
var _hidden := false              # the dark covers everything: pages change unseen
var _busy := false                # behind the dark: nothing can be pressed
var _veil: ColorRect
var quiet := false                # the intro lies on top: pages are simply there
func _moves() -> bool: return not quiet and Options.v.motion and (moving or not M.testing) and DisplayServer.get_name() != "headless"
## The parts of a page that travel; its shade stays where it is.
static func _parts(r: Control) -> Array: return r.get_children().filter(func(n: Node) -> bool: return n is Control and not n.has_meta("shade"))
static func _shade(r: Control) -> ColorRect:
	for n in r.get_children(): if n.has_meta("shade"): return n
	return null
func _clear(next := "") -> void:
	if _root == null: return
	var r := _root; var was: String = r.get_meta("page", ""); _root = null
	if not _moves() or _hidden or was == next or next == "" and Options.hud_scale() != 1.0: r.queue_free(); return
	if r.has_meta("tween"): (r.get_meta("tween") as Tween).kill()
	for c: Control in r.find_children("*", "Control", true, false): c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.focus_mode = Control.FOCUS_NONE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.process_mode = Node.PROCESS_MODE_DISABLED; r.set_meta("going", true); var t := create_tween().set_parallel(); t.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if was in WHOLE:
		r.move_to_front.call_deferred(); t.tween_property(r, "modulate:a", 0.0, 0.7 if was == "loading" else 0.5)
	else:
		var gone := 0.12 if was in LEFT and next in LEFT else 0.2; var way := _way(was, next); var s := _shade(r)
		if s and next in ["", "title", "create"]: t.tween_property(s, "color:a", 0.0, gone)
		elif s: s.visible = false
		for c: Control in _parts(r):
			t.tween_property(c, "modulate:a", 0.0, gone); if _loose(c): t.tween_property(c, "position", c.position - way * 0.7, gone)
	t.chain().tween_callback(r.queue_free)
## Where a page comes from: deeper pages turn in from the right, going back turns them the other way, and from play they rise.
func _way(from: String, to: String) -> Vector2:
	if to in LEFT and (from in LEFT or from in WHOLE): return Vector2(-150, 0)
	if from == "" or to == "": return Vector2(0, 54) if from == "" else Vector2(0, -54)
	return Vector2(90, 0) if DEPTH.get(to, 1) >= DEPTH.get(from, 1) else Vector2(-90, 0)
## Parts pinned to a corner only fade.
static func _loose(c: Control) -> bool: return c.anchor_left == 0.0 and c.anchor_top == 0.0
func _arrive(r: Control, from: String, dark: float) -> void:
	if not is_instance_valid(r) or r != _root: return
	var nm: String = r.get_meta("page"); var way := _way(from, nm); var t := create_tween().set_parallel(); r.set_meta("tween", t); t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); var s := _shade(r)
	if s: var full := s.color.a; s.color.a = dark; t.tween_property(s, "color:a", full, 0.25)
	var long := 0.7 if nm == "end" else 0.36
	for c: Control in _parts(r):
		var at := c.position; c.modulate.a = 0.0; t.tween_property(c, "modulate:a", 1.0, long * 0.8)
		if not _loose(c): continue
		var off := way; if nm in ["create", "map"] and at.x > _view().x * 0.6: off = Vector2(120, 0)      # what lies on the right comes from the right
		c.position = at + off; t.tween_property(c, "position", at, long)
		if c is Panel and from == "": c.pivot_offset = c.size * 0.5; c.rotation = -0.02; c.scale = Vector2.ONE * 0.97; t.tween_property(c, "rotation", 0.0, long); t.tween_property(c, "scale", Vector2.ONE, long)
	if nm in ["title", "pause"]:                       # the lines are written one after another
		var i := 0
		for b: Button in r.find_children("*", "Button", true, false): b.self_modulate.a = 0.0; t.tween_property(b, "self_modulate:a", 1.0, 0.22).set_delay(0.10 + 0.045 * i); i += 1
## Into the dark, do something, and out again.
func _through(what: Callable, col := Color.BLACK, out := 0.6) -> void:
	if _busy: return
	if not _moves(): what.call(); return
	_busy = true; _cover(col, 0.0); var t := create_tween(); t.tween_property(_veil, "color:a", 1.0, 0.24); await t.finished
	_busy = false; _hidden = true; what.call(); _hidden = false; _reveal(out, col)
func _cover(col: Color, a: float) -> void:
	if is_instance_valid(_veil): _veil.queue_free()
	_veil = ColorRect.new(); _veil.color = Color(col, a); _veil.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(_veil)
func _reveal(time: float, col := Color.BLACK) -> void:
	if not _moves(): return
	_cover(col, 1.0); _veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; var v := _veil; var t := create_tween(); t.tween_interval(0.05); t.tween_property(v, "color:a", 0.0, time); t.tween_callback(v.queue_free)
func _open(nm: String, dim := 0.0) -> Control:
	if M.hud: M.hud.visible = false
	if _root and _root.get_meta("page", "") != nm or _root == null and not quiet and nm != "loading": _rustle()
	get_window().content_scale_factor = 1.0; var from: String = _root.get_meta("page", "") if _root else ""; var dark := 0.0
	if _root and _shade(_root): dark = _shade(_root).color.a
	_clear(nm); page = nm; _from = ""; _root = Control.new(); _root.set_meta("page", nm); if _moves() and from != nm and not nm in WHOLE: _arrive.call_deferred(_root, from, dark)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(_root)
	if dim > 0.0: var c := ColorRect.new(); c.set_meta("shade", true); c.color = Color(0.06, 0.04, 0.02, dim); c.set_anchors_preset(Control.PRESET_FULL_RECT); _root.add_child(c)
	return _root
var _paper: AudioStreamPlayer
func _rustle() -> void:
	if _paper == null: _paper = AudioStreamPlayer.new(); add_child(_paper); _paper.stream = load("res://audio/page.wav"); _paper.bus = "Sounds"; _paper.volume_db = -9.0
	_paper.pitch_scale = randf_range(0.94, 1.08); _paper.play()
func _mouse(on: bool) -> void: if not M.testing: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
func _view() -> Vector2: return get_viewport().get_visible_rect().size
func _focus(n: Node) -> void:
	for b in n.find_children("*", "Button", true, false): if not (b as Button).disabled: (b as Button).grab_focus(); return
## A sheet of notebook paper with a heading, in the middle of the screen.
func _sheet(w: float, h: float, head: String) -> Control:
	var p := Panel.new(); p.add_theme_stylebox_override("panel", Look.paper()); p.size = Vector2(w, h); p.position = (_view() - p.size) * 0.5; _root.add_child(p)
	var lines := Control.new(); lines.set_anchors_preset(Control.PRESET_FULL_RECT); lines.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(lines)
	lines.draw.connect(func() -> void: _contours(lines, Vector2(w * 0.92, h * 0.96), w * 0.5, 0.07); lines.draw_line(Vector2(48, 98), Vector2(w - 48, 98), Color(Look.EARTH, 0.8), 2.0))
	lines.clip_contents = true; var t := Look.label(head, "head", 38, Look.INK, 2); t.position = Vector2(48, 38); p.add_child(t); return p
static func _contours(c: Control, at: Vector2, big: float, a: float) -> void:
	for k in 9:
		var pts := PackedVector2Array(); var r := big * (0.16 + 0.11 * k)
		for i in 73: var g := i * TAU / 72.0; pts.append(at + Vector2.from_angle(g) * r * (1.0 + 0.10 * sin(g * 3.0 + k * 0.3) + 0.05 * sin(g * 5.0 + 1.0 + k * 0.5)) * Vector2(1.0, 0.72))
		c.draw_polyline(pts, Color(Look.INK, a * (1.8 if k % 4 == 0 else 1.0)), 1.6 if k % 4 == 0 else 1.0, true)
func _column(p: Control, at: Vector2, gap := 4) -> VBoxContainer: var v := VBoxContainer.new(); v.position = at; v.add_theme_constant_override("separation", gap); p.add_child(v); return v

# ---------------------------------------------------------------- loading and title
var rings: Rings                 # the loading page draws the land as it is built
func loading() -> void:
	var r := _open("loading"); var c := ColorRect.new(); c.color = Look.PAPER; c.set_anchors_preset(Control.PRESET_FULL_RECT); r.add_child(c); rings = Rings.new(); rings.still = not Options.v.motion; r.add_child(rings)
	var t := Look.label("Walking out the land...", "ital", 34); t.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING; r.add_child(t); t.set_anchors_and_offsets_preset(Control.PRESET_CENTER); t.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if Options.v.motion: t.visible_ratio = 0.0; create_tween().tween_property(t, "visible_ratio", 1.0, 1.3)
func _still(on: bool) -> void:                                    # the lion waits while the story is told
	M.lion.auto = {x = 0.0} if on else {}; M.life.set_physics_process(not on); M.day.frozen = on or M.testing; M.cam.locked = on; M.hud.visible = not on; M.world.lion = M.cam if on else M.lion
const AT_EASE := 1                # how they rest on the title page: 1 sitting, 2 lying
var _seated: Array = []
## The family is already seated when the title page appears.
func _seat() -> void:
	_seated = [M.lion]; for q in [M.sister, M.mate]: if q and not q.gone: _seated.append(q.me); q._idle = 1.0; q.mode = q.FOLLOW
	for l: Lion in _seated: l.pose = AT_EASE; l.speed = 0.0; l.rig.settle(AT_EASE)
func title() -> void:
	var r := _open("title"); _still(true); _mouse(true); M.day.hour = 6.75; M.day.apply(); var o := Savanna.DEN_OUT; var L: Lion = M.lion; L.global_position = Vector3(Savanna.DEN.x + o.x * 5.6, Savanna.DEN_FLOOR + 0.05, Savanna.DEN.y + o.y * 5.6); L.heading = atan2(-o.x, -o.y); L.rotation.y = L.heading; L._safe = L.global_position; L.rig.reset_pose()
	_bring()
	if M.sister: M.sister.me.global_position = L.global_position + Vector3(o.y, 0.05, -o.x) * 2.6 - Vector3(o.x, 0, o.y) * 0.8; M.sister.me.rig.reset_pose()
	if M.mate: M.mate.me.global_position = L.global_position + Vector3(-o.y, 0.05, o.x) * 2.2; M.mate.me.rig.reset_pose()
	_seat()
	var side := Control.new(); side.set_anchors_preset(Control.PRESET_FULL_RECT); side.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.add_child(side); side.draw.connect(_draw_title.bind(side))
	var v := _column(r, Vector2(74, 524), 2); var last := Save.newest()
	if last != "": v.add_child(Icons.on(Look.button("Continue", 30, func() -> void: _load(last)), "paw"))
	v.add_child(Icons.on(Look.button("New game", 30, _create), "sunrise")); var l := Icons.on(Look.button("Load game", 30, func() -> void: _saves(false, "title")), "load"); l.disabled = last == ""; v.add_child(l)
	v.add_child(Icons.on(Look.button("Settings", 30, func() -> void: _settings("title")), "gear")); v.add_child(Icons.on(Look.button("Help", 30, func() -> void: _guide("title")), "guide")); v.add_child(Icons.on(Look.button("Quit", 30, func() -> void: _through(get_tree().quit)), "leave")); _focus(v)
func _draw_title(c: Control) -> void:
	var h := _view().y; var edge := PackedVector2Array([Vector2(0, 0)])
	for i in 41: var y := h * i / 40.0; edge.append(Vector2(486.0 + 9.0 * sin(i * 1.9) + 6.0 * sin(i * 4.3 + 1.0), y))      # torn from the notebook
	edge.append(Vector2(0, h)); var sh := PackedVector2Array(); for p in edge: sh.append(p + (Vector2(9, 0) if p.x > 0 else Vector2.ZERO))
	c.draw_colored_polygon(sh, Color(0, 0, 0, 0.25)); c.draw_colored_polygon(edge, Look.PAPER); _contours(c, Vector2(150, h * 0.92), 330.0, 0.13)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; c.draw_texture_rect(preload("res://logo/logo.png"), Rect2(44, 22, 430, 430), false)
	c.draw_string(Look.font("ital"), Vector2(78, 468), "One lion's life at the edge of the city", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Look.INK); c.draw_line(Vector2(78, 494), Vector2(440, 494), Look.EARTH, 3.0)

# ---------------------------------------------------------------- the opening
# ---------------------------------------------------------------- making your lion
var _turn := 0.9; var _hold_turn := 0.0; var _bars: Control
## the coat, the mane's outer edge; and the name of a lioness of that type
## With "natural only": what grows wild around Nairobi. The numbers are how dark the mane is and how golden the coat.
const NATURAL := [["Blond", Color("d6bf95"), Color("b99b6c"), "Sandy", 0.08, 0.15], ["Brown", Color("b3946c"), Color("5f4b38"), "Tawny", 0.5, 0.45], ["Black", Color("ba8f55"), Color("1d1915"), "Golden", 0.95, 0.75]]
static func _pick_type(g: Dictionary, i: int) -> void:
	if Options.v.natural: g.kind = [Genes.BLACK_MANE, Genes.BLACK_MANE]; g.dark = NATURAL[i][4]; g.gold = NATURAL[i][5]
	else: g.kind = [i, i]; g.dark = 0.85; g.gold = 0.45
const COATS := [["Greyish", Color("a59c91"), Color("675f58"), "Greyish"], ["Black mane", Color("b3946c"), Color("1b1618"), "Tawny"], ["White", Color("f4efe2"), Color("d8c7a4"), "White"], ["Dark brown", Color("b07a35"), Color("35241a"), "Dark brown"]]
var _first: Pride; var _grown := false
var _when: Panel; var _coats: Control
var _marks := 0
func _mark_lion() -> void:
	var l: Array = []; var want: int = [0, 3, 8][_marks]; for i in 40: if l.size() < want: for s in Scars.wild(9.0, true): if l.size() < want: l.append(s)
	for s in l: s.t = Scars.today - 30.0
	M.lion.scars = l
func _create() -> void:
	if float(M.life.genes.get("seed", 0.0)) == 0.0: Genes.own(M.life.genes)      # a face of its own
	if Options.v.natural and Genes.kind(M.life.genes) != Genes.BLACK_MANE: _pick_type(M.life.genes, 1)
	if page != "create": M.lion.pose = 0; M.lion.rig.settle(0); _marks = 0; _grown = false; M.lion.scars = []
	var again := page == "create"; var r := _open("create"); var F: Life = M.life; if not again: _turn = 4.75
	M.day.hour = 8.6; M.day.apply(); for q in [M.mate, M.sister]: if q: q.me.visible = false
	var pad := Control.new(); pad.set_anchors_preset(Control.PRESET_FULL_RECT); r.add_child(pad)                      # drag anywhere on the picture to turn him
	pad.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: _turn -= e.relative.x * 0.008; _hold_turn = 5.0)
	var side := Control.new(); side.set_anchors_preset(Control.PRESET_FULL_RECT); side.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.add_child(side)
	side.draw.connect(func() -> void:
		var h := _view().y; var edge := PackedVector2Array([Vector2.ZERO]); for i in 41: var y := h * i / 40.0; edge.append(Vector2(574.0 + 9.0 * sin(i * 1.9) + 6.0 * sin(i * 4.3 + 1.0), y))
		edge.append(Vector2(0, h)); var sh := PackedVector2Array(); for p in edge: sh.append(p + (Vector2(9, 0) if p.x > 0 else Vector2.ZERO))
		side.draw_colored_polygon(sh, Color(0, 0, 0, 0.25)); side.draw_colored_polygon(edge, Look.PAPER); _contours(side, Vector2(470, h * 0.97), 330.0, 0.09); side.draw_line(Vector2(64, 104), Vector2(520, 104), Color(Look.EARTH, 0.8), 2.0))
	var t := Look.label("Your lion", "head", 40, Look.INK, 2); t.position = Vector2(64, 42); r.add_child(t); var y := 124.0
	var nm := LineEdit.new(); nm.text = F.his_name; nm.max_length = 12; nm.position = Vector2(196, y - 4); nm.size = Vector2(300, 40); nm.add_theme_font_override("font", Look.font("hand")); nm.add_theme_font_size_override("font_size", 25); nm.add_theme_color_override("font_color", Look.INK); nm.add_theme_color_override("caret_color", Look.EARTH); nm.context_menu_enabled = false
	for s in ["normal", "focus"]: var b := StyleBoxFlat.new(); b.bg_color = Color(1, 1, 1, 0.0); b.border_color = Look.EARTH if s == "focus" else Look.FADED; b.border_width_bottom = 2; b.content_margin_left = 4; nm.add_theme_stylebox_override(s, b)
	r.add_child(nm); nm.text_changed.connect(func(q: String) -> void: F.his_name = q.strip_edges() if q.strip_edges() != "" else ("Jabari" if F.male else "Nia")); _row(r, "Name", y); y += 58
	var sex := func(i: int) -> void:
		var own: bool = F.his_name in (Life.SONS if F.male else Life.DAUGHTERS); F.male = i == 0
		if own: F.his_name = (Life.SONS if F.male else Life.DAUGHTERS).pick_random(); nm.text = F.his_name
	_row(r, "Sex", y); _choice(r, y, ["Lion", "Lioness"], 0 if F.male else 1, sex); y += 58
	_row(r, "Build", y); _choice(r, y, ["Lean", "Medium", "Heavy"], 0 if F.genes.build < -0.33 else 2 if F.genes.build > 0.33 else 1, func(i: int) -> void: F.genes.build = i - 1.0); y += 58
	_row(r, "Type", y); _coats = _swatches(r, y, NATURAL if Options.v.natural else COATS, (0 if F.genes.dark < 0.3 else 1 if F.genes.dark < 0.7 else 2) if Options.v.natural else Genes.kind(F.genes), func(i: int) -> void: _pick_type(F.genes, i)); y += 86
	_row(r, "Fur", y); var s := HSlider.new(); s.min_value = 0.0; s.max_value = 1.0; s.step = 0.05; s.value = F.genes.fur; s.position = Vector2(196, y + 2); s.size = Vector2(300, 30); _slider(s); r.add_child(s); s.value_changed.connect(func(q: float) -> void: F.genes.fur = q; F.genes.reach = clampf(q * 1.1, 0.05, 1.0); _shown())
	for e in [["thin", 196.0], ["thick", 462.0]]: var l := Look.label(e[0], "ital", 17, Look.FADED); l.position = Vector2(e[1], y + 28); r.add_child(l)
	y += 66
	_row(r, "Scars", y); _choice(r, y, ["None", "A few", "Many"], _marks, func(i: int) -> void: _marks = i; _mark_lion()); y += 54
	_bars = Control.new(); _bars.position = Vector2(64, y); _bars.size = Vector2(460, 170); _bars.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.add_child(_bars); _bars.draw.connect(_draw_bars)
	var row := HBoxContainer.new(); row.position = Vector2(58, _view().y - 82); row.add_theme_constant_override("separation", 26); r.add_child(row)
	var go := Look.button("Begin", 30, func() -> void: _through(func() -> void: _grown = false; F.begin(); _bring(); _begin(), Color.BLACK, 0.1)); row.add_child(go)
	row.add_child(Look.button("Surprise me", 24, func() -> void: F.male = randf() < 0.5; F.his_name = (Life.SONS if F.male else Life.DAUGHTERS).pick_random(); var g := Genes.wild(); g.build = [-1.0, 0.0, 1.0].pick_random(); _pick_type(g, randi() % (3 if Options.v.natural else 4)); g.reach = clampf(g.fur * 1.1, 0.05, 1.0); F.genes = g; _create()))
	row.add_child(Look.button("Back", 24, title)); var hint := Look.label("Drag to turn.", "ital", 19, Color(1, 1, 1, 0.75)); r.add_child(hint); hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 30); _card = Control.new(); _card.size = Vector2(390, 470); _card.position = Vector2(_view().x - 420, 30); _card.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.add_child(_card); _card.draw.connect(_draw_card); hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); hint.add_theme_constant_override("shadow_outline_size", 6); hint.add_theme_color_override("font_color", Color("f6ecd4"))
	_when = Panel.new(); _when.add_theme_stylebox_override("panel", Look.paper()); _when.size = Vector2(404, 54); _when.position = Vector2(620, _view().y - 84); r.add_child(_when); _choice(_when, 17, ["Now, at three", "Grown, at five"], 1 if _grown else 0, func(i: int) -> void: _grown = i == 1); (_when.get_child(-1) as Control).position = Vector2(14, 9)
	_shown(); go.grab_focus()
func _row(r: Control, t: String, y: float) -> Label: var l := Look.label(t, "bold", 23); l.position = Vector2(64, y); r.add_child(l); return l
func _choice(r: Control, y: float, names: Array, now: int, set_to: Callable) -> void:
	var row := HBoxContainer.new(); row.position = Vector2(190, y - 6); row.add_theme_constant_override("separation", 8); r.add_child(row); var all: Array[Button] = []
	for i in names.size(): var b := Look.button(names[i], 22); all.append(b); row.add_child(b)
	var mark := func(k: int) -> void: for i in all.size(): var on := StyleBoxFlat.new(); on.bg_color = Color(Look.EARTH, 0.92 if i == k else 0.0); on.set_corner_radius_all(3); on.set_content_margin_all(6); on.content_margin_left = 12; on.content_margin_right = 12; all[i].add_theme_stylebox_override("normal", on); all[i].add_theme_stylebox_override("hover", on); all[i].add_theme_stylebox_override("pressed", on); for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]: all[i].add_theme_color_override(c, Look.PAPER if i == k else Look.INK)
	mark.call(now); for i in all.size(): all[i].pressed.connect(func() -> void: set_to.call(i); mark.call(i); _shown())
func _swatches(r: Control, y: float, of: Array, now: int, set_to: Callable) -> Control:
	var row := HBoxContainer.new(); row.position = Vector2(196, y - 4); row.add_theme_constant_override("separation", 4); r.add_child(row); var pick := [now]
	for i in of.size():
		var b := Button.new(); b.flat = true; b.custom_minimum_size = Vector2(86, 64); row.add_child(b); for q in ["normal", "hover", "pressed", "focus", "disabled"]: b.add_theme_stylebox_override(q, StyleBoxEmpty.new())
		b.draw.connect(func() -> void:
			var mid := b.size.x * 0.5; var c := Vector2(mid, 21); b.draw_circle(c, 19.0, of[i][1], true, -1.0, true); if M.life.male: b.draw_arc(c, 15.5, 0, TAU, 40, of[i][2], 7.0, true)
			b.draw_arc(c, 19.0, 0, TAU, 40, Color(Look.INK, 0.45), 1.2, true)
			if pick[0] == i or b.has_focus() or b.is_hovered(): b.draw_arc(c, 23.5, 0, TAU, 44, Color(Look.EARTH, 1.0 if pick[0] == i else 0.4), 3.0, true)
			var f := Look.font("ital"); var nm: String = of[i][0 if M.life.male else 3]; b.draw_string(f, Vector2(mid - f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x * 0.5, 61), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Look.INK if pick[0] == i else Look.FADED))
		b.pressed.connect(func() -> void: pick[0] = i; set_to.call(i); _shown(); for o in row.get_children(): o.queue_redraw())
		b.mouse_entered.connect(b.queue_redraw); b.mouse_exited.connect(b.queue_redraw)
	return row
func _slider(s: HSlider) -> void:
	var line := StyleBoxFlat.new(); line.bg_color = Look.FADED; line.content_margin_top = 2; line.content_margin_bottom = 2; line.set_corner_radius_all(2); s.add_theme_stylebox_override("slider", line); var full: StyleBoxFlat = line.duplicate(); full.bg_color = Look.EARTH
	for q in ["grabber_area", "grabber_area_highlight"]: s.add_theme_stylebox_override(q, full)
	var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.offsets = [0.0, 0.88, 1.0]; gr.colors = [Look.EARTH, Look.EARTH, Color(Look.EARTH, 0.0)]; g.gradient = gr; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5); g.width = 22; g.height = 22
	for q in ["grabber", "grabber_highlight"]: s.add_theme_icon_override(q, g)
## Puts the choices onto the lion you see.
func _shown() -> void:
	M.life.apply(); if _grown and M.life.male: M.lion.set_size(Life.size_at(5.5, true) * Life.frame(M.life.genes)); M.lion.rig.set_age(5.5, true)
	if is_instance_valid(_when): _when.visible = M.life.male
	if is_instance_valid(_coats): for q in _coats.get_children(): q.queue_redraw()
	if _bars: _bars.queue_redraw()
	if is_instance_valid(_card): _card.queue_redraw()
func _draw_bars() -> void:
	var g: Dictionary = M.life.genes; var m: bool = M.life.male; var y := 14.0; var f := Look.font("")
	for q in [["Speed", Genes.speed(g, m), 0.90, 1.12, "%d km/h" % roundi(Lion.GALLOP * 3.6 * Genes.speed(g, m) * M.lion.vigour * M.lion.pace)], ["Breath", Genes.wind(g), 0.80, 1.18, ""], ["Bite and hold", Genes.grip(g, m), 0.50, 1.35, ""], ["Fighting", Genes.strike(g, m) * Genes.guard(g, m), 0.35, 1.50, ""], ["Appetite", Genes.hunger(g, m), 0.70, 1.20, ""]]:
		_bars.draw_string(f, Vector2(0, y + 5), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Look.INK); var w := 300.0 * clampf(inverse_lerp(q[2], q[3], q[1]), 0.04, 1.0); _bars.draw_rect(Rect2(132, y - 5, 300, 9), Color(Look.INK, 0.12)); _bars.draw_rect(Rect2(132, y - 5, w, 9), Look.BLOOD if q[0] == "Appetite" else Look.OCHRE)
		if q[4] != "": _bars.draw_string(Look.font("ital"), Vector2(364, y - 9), q[4], HORIZONTAL_ALIGNMENT_RIGHT, 68, 16, Look.FADED)
		y += 29.0
	_bars.draw_string(Look.font("ital"), Vector2(0, y + 7), "Cubs take after both parents, each in its own way.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Look.EARTH)
func _orbit(dt: float) -> void:
	var L: Lion = M.lion; L.pose = 0; _hold_turn -= dt; if _hold_turn < 0.0: _turn += dt * 0.16
	var a := L.heading + _turn; var mid := L.global_position + Vector3.UP * 0.72; var at := mid + Vector3(sin(a), 0.10, cos(a)) * 4.3; at.y = maxf(at.y, M.world.ground(at.x, at.z) + 0.5)
	M.cam.fov = 40.0; M.cam.global_position = at; M.cam.look_at(mid); M.cam.global_position -= M.cam.global_basis.x * 0.52
## How each sex lives in nature. A guide while choosing, never a rule.
const LIVES := {true: ["How lions live", [["Alone first", "A young male has no pride. He beats the males of one, and its lionesses may choose him (B)."], ["The border", "Males walk it at dusk, mark it (L) and roar. Old scent draws strange males."], ["Strange males", "Males meet them. If they win, they kill small cubs and take the den."], ["Hunting", "The lionesses do most of it. Males do well from thick cover and on heavy prey."], ["At the meat", "Males eat first. The lionesses wait."], ["The young", "Sons leave when grown. Daughters often stay."]]],
	false: ["How lionesses live", [["Hunting", "Sisters hunt together, one on each side. They go unseen even in the open."], ["Cubs", "She hides them in the den and nurses them. They need her back within a day. Sisters nurse each other's cubs."], ["The male", "He marks the border, meets strange males, and eats first."], ["New males", "If he is driven off, they kill small cubs, and one takes his place."], ["The young", "Daughters often stay on the land. Sons leave when grown."]]]}
var _card: Control
func _draw_card() -> void:
	var w: Array = LIVES[M.life.male]; _card.draw_style_box(Look.paper(), Rect2(Vector2.ZERO, _card.size)); _card.draw_string(Look.font("head", 1), Vector2(24, 46), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Look.INK); _card.draw_line(Vector2(24, 60), Vector2(_card.size.x - 24, 60), Color(Look.EARTH, 0.8), 2.0); var y := 90.0; var f := Look.font(""); var wide := _card.size.x - 48.0
	for q0 in w[1]:
		var q := [q0[0], Options.words(q0[1])]
		_card.draw_string(Look.font("bold"), Vector2(24, y), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Look.EARTH); _card.draw_multiline_string(f, Vector2(24, y + 22), q[1], HORIZONTAL_ALIGNMENT_LEFT, wide, 18, -1, Look.INK); y += 34.0 + f.get_multiline_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, wide, 18).y
	_card.draw_string(Look.font("ital"), Vector2(24, y + 4), "Only a guide. Live as you like.", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Look.INK)
	if absf(_card.size.y - y - 24.0) > 2.0: _card.set_deferred("size", Vector2(_card.size.x, y + 24.0)); _card.queue_redraw.call_deferred()
## How the land and the cubs stand, for the journal.
func _news() -> Array:
	var F: Life = M.life; var P: Prides = M.prides; var out := []
	if P.is_inside_tree() and not P.taken: out.append("Your border: %d of 8 stretches smell fresh" % P.marks.filter(func(m: float) -> bool: return m > 0.5).size())
	var ch: Pride = P.chance() if P.is_inside_tree() else null
	if ch: var v := ch.at - Vector2(M.lion.position.x, M.lion.position.z); var n := ch.males(); out.append("No lioness yet. The %s is %d m %s, with %s" % [ch.name, roundi(v.length()), ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"][posmod(roundi(v.angle() / (TAU / 8.0)), 8)], "no male left" if n == 0 else "one male" if n == 1 else "%d males" % n])
	if not F.male:
		var u := -1.0; for c in F.cubs: if c.dam == 0 and c.age < Cub.DEN_AGE: u = maxf(u, c._unfed)
		if u >= 0.0: out.append("Cubs last nursed %d hours ago" % int(u * 24.0) if u > 0.04 else "The cubs are nursed")
		if F.expecting >= 0.0: out.append("Your cubs come in %.1f days" % F.expecting)
	if P.is_inside_tree() and M.realm:
		var R: Realm = M.realm; out.append("Land held: %d of %d in the park%s" % [R.held(), R.total(), ", %d of %d beyond the river" % [R.held(false), R.total(false)] if R.held(false) or R.crowned else ""])
		for a in R.brothers(): out.append("%s, %s, %d years old, goes with you" % [a.called, "your son" if a.son else "your ally", int(a.age)])
	return out
func _bring() -> void: for q in [M.mate, M.sister]: if q: q.me.visible = not q.gone
func _begin() -> void:
	M.day.hour = 6.75; M.day.apply(); _first = M.prides.first_chance() if M.life.male and M.prides else null
	page = "reel"; _open("reel"); _mouse(false); var L: Vector3 = M.lion.global_position; var o := Vector3(Savanna.DEN_OUT.x, 0, Savanna.DEN_OUT.y)
	if _first: o = Vector3(_first.at.x - L.x, 0, _first.at.y - L.z).normalized()
	var s := Vector3(-o.z, 0, o.x); var pool := Vector3(Savanna.POND.x, 0, Savanna.POND.y); var herd: Herd = M.herds[0]; var hc := Vector3(herd.centre.x, M.world.ground(herd.centre.x, herd.centre.y), herd.centre.y)
	_reel = [
		[7.0, Vector3(20, M.world.ground(20, -560) + 26, -560), Vector3(60, M.world.ground(60, -640) + 20, -640), Vector3(120, M.world.ground(120, -1130) + 34, -1130), "Nairobi, Kenya", "Where the city ends, the savannah begins."],
		[7.0, pool + Vector3(34, 7, 30), pool + Vector3(24, 4.5, 26), pool + Vector3(0, -1, 0), "The dry season", "Everything that lives here comes to the last water."],
		[7.0, hc + Vector3(26, 5.5, 24), hc + Vector3(16, 3.4, 21), hc + Vector3(0, 0.8, 0), "Wildebeest, zebra, buffalo", "They are always moving, and always watching."],
		[7.0, L + o * 4.2 + s * 1.6 + Vector3.UP * 1.1, L + o * 2.7 + s * 0.9 + Vector3.UP * 1.05, L + Vector3.UP * 0.95 + o * 0.5, "You are a lion" if M.life.male else "You are a lioness", ("%s. Three years old, driven out of your father's pride." if M.life.male else "%s. Three years old, looking for a pride of your own.") % M.life.his_name],
		[7.5, L - o * 1.0 + s * 7.5 + Vector3.UP * 1.9, L - o * 3.4 + s * 4.2 + Vector3.UP * 2.0, L + Vector3.UP * 0.8 + o * 3.0, "This is Simba Kopje", "%s guards it, and he has chosen you.\nHunt. Drink. Raise cubs. Be heard." % M.life.her_name]]
	if _first: var c := Vector3(_first.at.x, M.world.ground(_first.at.x, _first.at.y), _first.at.y); _reel[4] = [8.5, c - o * 17.0 + s * 9.0 + Vector3.UP * 2.6, c - o * 12.0 + s * 6.0 + Vector3.UP * 1.7, c + Vector3.UP * 0.6, "The " + _first.name, "One old male holds these lionesses, and he is tired.\nMake him leave, and they may choose you."]
	for y in 2: var b := ColorRect.new(); b.color = Color.BLACK; _root.add_child(b); b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if y == 0 else Control.PRESET_BOTTOM_WIDE); b.custom_minimum_size.y = 84; b.grow_vertical = Control.GROW_DIRECTION_END if y == 0 else Control.GROW_DIRECTION_BEGIN
	_black = ColorRect.new(); _black.color = Color.BLACK; _black.set_anchors_preset(Control.PRESET_FULL_RECT); _root.add_child(_black)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); _root.add_child(v); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 128); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_line = Look.label("", "head", 52, Color("f6ecd4"), 4); _sub = Look.label("", "ital", 27, Color("f6ecd4"))
	for l in [_line, _sub]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); l.add_theme_constant_override("shadow_outline_size", 8); v.add_child(l)
	var k := Look.label("Space to skip", "ital", 17, Color(1, 1, 1, 0.55)); _root.add_child(k); k.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 30); _reel_i = 0; _reel_t = 0.0
func _roll(dt: float) -> void:
	var s: Array = _reel[_reel_i]; _reel_t += dt; var t := clampf(_reel_t / float(s[0]), 0.0, 1.0); var e := t * t * (3.0 - 2.0 * t); var p: Vector3 = (s[1] as Vector3).lerp(s[2], e)
	p.y = maxf(p.y, M.world.ground(p.x, p.z) + 0.6); M.cam.global_position = p; M.cam.look_at(s[3]); M.cam.fov = 46.0; _line.text = (s[4] as String).to_upper(); _sub.text = s[5]
	var a := smoothstep(0.08, 0.24, t) * smoothstep(1.0, 0.9, t); _line.modulate.a = a; _sub.modulate.a = smoothstep(0.24, 0.40, t) * smoothstep(1.0, 0.9, t); _black.color.a = maxf(smoothstep(0.09, 0.0, t), smoothstep(0.93, 1.0, t))
	if t >= 1.0: _reel_i += 1; _reel_t = 0.0; if _reel_i >= _reel.size(): _start()
func _start() -> void:
	_reel_i = -1; _still(false); _clear(); page = ""; _reveal(0.9); _mouse(false); slot = ""; M.cam.yaw = M.lion.heading + (0.12 if _first else 0.5); M.cam.pitch = -0.16; M.cam._focus = M.lion.position + Vector3.UP; M.lion.pose = 0; _auto = 0.0; M.hud._hint_t = 30.0; M.hud.announce(_first.name if _first else "Simba Kopje", Options.words("Walk up to the old male. Roar (R) or fight him (E)") if _first else "Your den. Look for water and meat."); _first = null

# ---------------------------------------------------------------- pausing
func _playing() -> bool: return page == "" and M.life != null
## Five plain choices. What has its own key (map, journal, help) stands small underneath.
func _pause() -> void:
	_snap(); get_tree().paused = true; _mouse(true); var r := _open("pause", 0.45); var p := _sheet(430, 590, "Paused"); var v := _column(p, Vector2(42, 114), 15)
	for b in [["Resume", _resume, "go"], ["Save", _saves.bind(true, "pause"), "save"], ["Load", _saves.bind(false, "pause"), "load"], ["Settings", _settings.bind("pause"), "gear"], ["Quit to menu", _to_title, "leave"]]:
		var k := Icons.on(Look.button(b[0], 30, b[1]), b[2], 26); k.custom_minimum_size.x = 340; k.disabled = b[0] == "Save" and not can_save() or b[0] == "Load" and Save.newest() == ""; v.add_child(k)
	var low := HBoxContainer.new(); low.position = Vector2(42, 474); low.add_theme_constant_override("separation", 14); p.add_child(low)
	var line := ColorRect.new(); line.color = Color(Look.INK, 0.18); line.position = Vector2(48, 458); line.size = Vector2(334, 1.5); p.add_child(line)
	for b in [["Map", _chart.bind("pause"), "map", "map"], ["Journal", _journal.bind("pause"), "journal", "journal"], ["Help", _guide.bind("pause"), "guide", "help"]]:
		var k := Icons.on(Look.button(b[0], 19, b[1]), b[2], 24); k.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; k.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; k.alignment = HORIZONTAL_ALIGNMENT_CENTER; k.custom_minimum_size.x = 104
		var q := VBoxContainer.new(); q.add_theme_constant_override("separation", -2); var l := Look.label(Options.key(b[3]), "", 15, Look.FADED); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; q.add_child(k); q.add_child(l); low.add_child(q)
	_focus(r)
func _resume() -> void:
	if page == "skip": _still(false); _look_at_family(0.5); _flash()
	_clear(); page = ""; M.hud.visible = true; get_tree().paused = false; _mouse(false)
func _to_title() -> void: _autosave(); _reload()
func _reload() -> void: _through(func() -> void: get_tree().paused = false; get_tree().reload_current_scene(), Look.PAPER)
func _snap() -> void:
	if DisplayServer.get_name() == "headless": _shot = null
	else: _shot = get_viewport().get_texture().get_image()
var _from := ""                   # the page behind this one: Back and Esc lead there
func _out(back: String) -> Button: return Look.button("Back" if back != "" else "Close", 24, _back.bind(back))
func _back(to: String) -> void:
	if to == "title": title()
	elif to == "end": ending(_end[0], _end[1])
	elif to == "pause": var s := _shot; _pause(); _shot = s
	else: _resume()

# ---------------------------------------------------------------- saves
func can_save() -> bool: return M.life != null and not M.life.over and M.life.together < 0.0
func _write(s: String) -> bool:
	var ok := can_save() and Save.write(M, s, _shot.duplicate() if _shot else null)
	if ok and s != "auto": slot = s
	return ok
func _autosave() -> void: if can_save() and M.lion.auto.is_empty(): _write("auto"); _auto = 0.0
func quick() -> void:
	if not can_save(): M.hud.say("Not at this moment"); return
	if slot == "":
		for s in Save.SLOTS.slice(1): if not FileAccess.file_exists(Save.path(s)): slot = s; break
	if slot == "": _snap(); get_tree().paused = true; _mouse(true); _saves(true, ""); return      # never write over another life unasked
	_snap(); M.hud.say("Saved" if _write(slot) else "Could not save")
func _saves(writing: bool, back: String) -> void:
	var mine: Button; _open("saves", 0.45); var tall := 600.0 if writing else 790.0; var p := _sheet(1420, tall, "Save game" if writing else "Load game"); var g := GridContainer.new(); g.columns = 3; g.position = Vector2(48, 122); g.add_theme_constant_override("h_separation", 28); g.add_theme_constant_override("v_separation", 18); p.add_child(g)
	for s in Save.SLOTS:
		if writing and s == "auto": continue
		var d := Save.peek(s); var row := HBoxContainer.new(); row.custom_minimum_size = Vector2(425, 190); row.add_theme_constant_override("separation", 14); g.add_child(row)
		var pic := TextureRect.new(); pic.custom_minimum_size = Vector2(192, 108); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; pic.texture = Save.picture(s); var fr := PanelContainer.new(); fr.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; fr.add_theme_stylebox_override("panel", Look.paper(Color("f7f0de"), 7)); fr.add_child(pic); row.add_child(fr)
		var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); row.add_child(v); v.add_child(Look.label("Autosave" if s == "auto" else ("Slot %s, this game" if s == slot else "Slot %s") % s, "ital", 19, Look.EARTH))
		if d.is_empty(): v.add_child(Look.label("Empty", "", 24, Look.FADED))
		else:
			var F: Dictionary = d.life; v.add_child(Look.label("%s, %d years" % [F.his, int(F.age)], "bold", 23)); v.add_child(Look.label("%s, %02d:%02d" % [Life.date(d.days), int(d.hour), int(fmod(d.hour, 1.0) * 60.0)], "", 18)); v.add_child(Look.label("Generation %d, %d cubs" % [int(F.gen), F.cubs.size()], "", 18))
		var b := Look.button(("Save here" if d.is_empty() or s == slot else "Save over this") if writing else "Load", 20)
		if writing:
			b.pressed.connect(func() -> void:
				if not d.is_empty() and s != slot and b.text != "Sure? Press again": b.text = "Sure? Press again"; return
				var ok := _write(s); _resume(); M.hud.say("Saved" if ok else "Could not save"))
		else: b.disabled = d.is_empty(); b.pressed.connect(func() -> void: _load(s))
		v.add_child(b); if writing and s == slot: mine = b
	var k := Look.button("Back", 24, func() -> void: _back(back)); k.position = Vector2(42, tall - 68.0); p.add_child(k); _from = back; _focus(_root); if mine: mine.grab_focus()
func _load(s: String) -> void:
	var d := Save.peek(s); if not d.is_empty(): _through(_put_back.bind(s, d))
func _put_back(s: String, d: Dictionary) -> void:
	get_tree().paused = false; _still(false); Save.put(M, d); slot = s if s != "auto" else ""; _resume(); _auto = 0.0; M.hud.say("%s, %d years old" % [M.life.his_name, int(M.life.age)])

# ---------------------------------------------------------------- the chart
func _toggle(nm: String, f: Callable) -> void:
	if page == nm: _resume()
	elif page == "" or page in ["map", "journal", "guide", "pause"]:
		if page == "": _snap(); get_tree().paused = true; _mouse(true)
		f.call()
func _chart(back := "") -> void:
	var r := _open("map", 0.6); _from = back; var sz := minf(_view().y - 70.0, 860.0); var board := Panel.new(); board.add_theme_stylebox_override("panel", Look.paper(Color("8a6a43"), 0)); board.size = Vector2(sz + 24, sz + 24); board.position = Vector2(_view().x * 0.5 - sz * 0.5 - 150, (_view().y - sz) * 0.5 - 12); r.add_child(board)
	var c := ColorRect.new(); c.size = Vector2(sz, sz); c.position = Vector2(12, 12); var m := ShaderMaterial.new(); m.shader = load("res://ui/chart.gdshader"); c.material = m; board.add_child(c)
	m.set_shader_parameter("land", M.world.map_height); m.set_shader_parameter("paint", M.world.map_paint); m.set_shader_parameter("pools", PackedVector4Array(Savanna.pools)); m.set_shader_parameter("walked", ImageTexture.create_from_image(Image.create_from_data(M.CELLS, M.CELLS, false, Image.FORMAT_L8, M.walked)))
	var d := Control.new(); d.size = c.size; d.position = c.position; d.mouse_filter = Control.MOUSE_FILTER_IGNORE; board.add_child(d); d.draw.connect(_draw_chart.bind(d, sz))
	var p := Panel.new(); p.add_theme_stylebox_override("panel", Look.paper()); p.size = Vector2(270, 512); p.position = board.position + Vector2(sz + 44, 40); r.add_child(p); var v := _column(p, Vector2(24, 20), 6); v.add_child(Look.label("Map", "head", 32, Look.INK, 2)); v.add_child(Look.label("%d of %d places found" % [M.hud.known.size(), Savanna.PLACES.size()], "ital", 20, Look.EARTH)); if M.prides.is_inside_tree(): v.add_child(Look.label("%d of %d lands held" % [M.realm.held(), M.realm.total()], "ital", 20, Look.EARTH))
	for k in [["You", Look.EARTH, "go"]] + ([[M.life.her_name, Color("7a3b1c"), "paw"]] if M.life.here(1) else []) + ([[M.life.sis_name, Color("b3693a"), "paw"]] if M.life.here(2) else []) + [["Den", Look.EARTH, "den"], ["Meat", Look.BLOOD, "food"], ["Water", Look.RIVER, "water"], ["Cubs", Look.OCHRE, "cub"], ["Other prides", Color("6b3f93"), "rival"], ["Fresh scent", Look.LEAF, "leaf"], ["Old scent", Color("a39274"), "leaf"]]:
		var row := HBoxContainer.new(); var dot := Icons.rect(k[2], 20, k[1]); if k[2] == "go": dot.pivot_offset = Vector2(10, 10); dot.set_deferred("rotation", -PI / 2)
		row.add_theme_constant_override("separation", 10); row.add_child(dot); row.add_child(Look.label(k[0], "", 20)); v.add_child(row)
	v.add_child(_out(back)); _focus(p)
func _at(p: Vector2, sz: float) -> Vector2: return (p / Savanna.SIZE + Vector2(0.5, 0.5)) * sz
func _seen(p: Vector2) -> bool: var c := Vector2i((p / Savanna.SIZE + Vector2(0.5, 0.5)) * M.CELLS); return M.walked[clampi(c.y, 0, M.CELLS - 1) * M.CELLS + clampi(c.x, 0, M.CELLS - 1)] > 110
## A small drawing on a paper edge, so that it stands out from the land.
func _mark(d: Control, nm: String, at: Vector2, px: float, col: Color) -> void:
	for k in 8: Icons.draw(d, nm, at + Vector2.from_angle(TAU * k / 8.0) * 1.8, px, Look.PAPER)
	Icons.draw(d, nm, at, px, col)
## Made by people: dirt tracks, the railway on its bridge, and the city fence.
func _ways(d: Control, sz: float) -> void:
	for t in Savanna.tracks():
		var a := _at(t[0], sz)
		for i in range(4, t.size(), 4):
			var b := _at(t[i], sz); if _seen(t[i]): d.draw_line(a, b, Color("8a5a33"), 2.2, true)
			a = b
	var r: Array = Savanna.RAIL; var n: float = (r[1] - r[0]).length() / 40.0; var side: Vector2 = (r[1] - r[0]).normalized().orthogonal() * 4.0
	for i in int(n):
		var w: Vector2 = r[0].lerp(r[1], i / n); if not _seen(w): continue
		var a := _at(w, sz); d.draw_line(a, _at(r[0].lerp(r[1], (i + 1) / n), sz), Color(Look.INK, 0.8), 1.8, true); d.draw_line(a - side, a + side, Color(Look.INK, 0.8), 1.4, true)
	for i in Savanna.FENCE.size() - 1:
		var a: Vector2 = Savanna.FENCE[i]; var b: Vector2 = Savanna.FENCE[i + 1]; var m := int(a.distance_to(b) / 26.0)
		for k in m: var p := _at(a.lerp(b, float(k) / m), sz); var q := _at(a.lerp(b, (k + 1.0) / m), sz); d.draw_line(p, q, Color(Look.INK, 0.75), 1.4, true); d.draw_line(p - Vector2(0, 5), p + Vector2(0, 2), Color(Look.INK, 0.75), 1.4, true)
	d.draw_string(Look.font("head"), _at(Vector2(60, -1230), sz) - Vector2(50, 0), "NAIROBI", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(Look.INK, 0.65))
func _draw_chart(d: Control, sz: float) -> void:
	var f := Look.font("ital"); var ink := Look.INK
	for i in range(0, M.world.obstacles.size(), 2):                      # trees and stones, as a naturalist would dot them in
		var o: Vector3 = M.world.obstacles[i]; var p := Vector2(o.x, o.y); if not _seen(p): continue
		var q := _at(p, sz)
		if o.z < 0.6: d.draw_line(q, q - Vector2(0, 4), Color(ink, 0.6), 1.0); d.draw_arc(q - Vector2(0, 3.5), 3.0, PI, TAU, 6, Color(ink, 0.6), 1.3)
		elif o.z > 1.6: d.draw_arc(q, 1.4 + o.z * 0.45, PI * 0.95, TAU * 1.02, 6, Color(ink, 0.75), 1.4)
	_ways(d, sz)
	var taken: Array[Rect2] = []; var said := []      # every name finds a free spot
	for q in Savanna.PLACES:
		var t: String = q[0] if M.hud.known.has(q[0]) else "?"; said.append([t, _at(q[1], sz), 14.0 if t != "?" else -6.0, 18, ink])
	if M.prides.is_inside_tree():                                        # whose land is whose
		var lands := [[Prides.HOME, Prides.REACH, Look.EARTH, "Taken" if M.prides.taken else "Your land"]]
		for q: Pride in M.prides.list: if not q.nomads and q.met: lands.append([q.centre, q.radius, (Look.EARTH if q.scent >= 0.35 else Look.BLOOD) if q.yours else Color("6b3f93"), q.name + ("" if not q.yours else ", scent is old" if q.scent < 0.35 else ", kept by " + q.kin if q.kin != "" else ", yours")])
		for q in lands:
			var c := _at(q[0], sz); var r: float = q[1] / Savanna.SIZE * sz
			for i in 40: var a0 := TAU * i / 40.0; var a1 := a0 + TAU / 66.0; var w0 := r * (1.0 + 0.05 * sin(a0 * 3.0 + q[1])); var w1 := r * (1.0 + 0.05 * sin(a1 * 3.0 + q[1])); d.draw_line(c + Vector2.from_angle(a0) * w0, c + Vector2.from_angle(a1) * w1, Color(q[2], 0.85), 2.6, true)
			said.append([q[3], c, r * 0.62, 17, q[2]])
	for q in said:
		var w := f.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[3]).x; var best := Rect2(); var least := INF
		for k: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(0, -1.7), Vector2(0, 1.7), Vector2(0.55, -1.2), Vector2(-0.55, -1.2), Vector2(0.55, 1.2), Vector2(-0.55, 1.2), Vector2(0, -2.6), Vector2(0, 2.6), Vector2(0.7, 0), Vector2(-0.7, 0)]:
			var b := Rect2(q[1] + Vector2(k.x * (w + 16.0) - w * 0.5, -k.y * -maxf(absf(q[2]), 10.0) - 9.0), Vector2(w, 17.0)); b.position.x = clampf(b.position.x, 6.0, sz - w - 6.0); var over := 0.0
			for o in taken: if o.intersects(b): over += o.intersection(b).get_area() + 30.0
			if over < least: least = over; best = b
			if over == 0.0: break
		taken.append(best); var at := best.position + Vector2(0, 14); d.draw_string_outline(f, at, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[3], 5, Color(Look.PAPER, 0.85)); d.draw_string(f, at, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[3], q[4])
	if M.realm: for a in M.realm.allies: _mark(d, "rival", _at(Vector2(a.me.position.x, a.me.position.z), sz), 16.0, Color("7a3b1c") if a.joined else Look.OCHRE)
	_mark(d, "den", _at(Savanna.DEN, sz), 22.0, Look.EARTH)
	for h: Herd in M.herds: for m in h.members: if m.state == Prey.DEAD and m.meat > 0.05 and _seen(m.p2()): _mark(d, "food", _at(m.p2(), sz), 17.0, Look.BLOOD)
	if M.prides.is_inside_tree() and not M.prides.taken:                    # scent on each stretch of the border
		for i in 8: var q := _at(M.prides.post(i), sz); var x: float = M.prides.marks[i]; d.draw_circle(q, 7.0, Look.PAPER); d.draw_circle(q, 5.5, Color("a39274").lerp(Look.LEAF, smoothstep(0.3, 0.7, x))); d.draw_arc(q, 7.0, 0, TAU, 24, Look.INK, 1.2, true)
	var foes: Array = M.prides.shown()                                   # you stand on their land: where each of them is
	for i in foes.size(): var q: Dictionary = foes[i]; _mark(d, "rival" if q.male else "cub", _at(Vector2(foes[0].at.x, foes[0].at.z), sz) + Vector2((i - (foes.size() - 1) * 0.5) * 21.0, 0), 20.0 if q.male else 17.0, Color("6b3f93"))
	if M.sister and not M.sister.gone: _mark(d, "paw", _at(Vector2(M.sister.me.position.x, M.sister.me.position.z), sz), 18.0, Color("b3693a"))
	for c in M.life.cubs: _mark(d, "cub", _at(Vector2(c.me.position.x, c.me.position.z), sz), 14.0, Look.OCHRE)
	if M.mate and not M.mate.gone: _mark(d, "paw", _at(Vector2(M.mate.me.position.x, M.mate.me.position.z), sz), 18.0, Color("7a3b1c"))
	var L: Lion = M.lion; var g := _at(Vector2(L.position.x, L.position.z), sz); var n := Vector2(-sin(L.heading), -cos(L.heading)); var s := Vector2(-n.y, n.x); var tri := PackedVector2Array([g + n * 15, g - n * 9 + s * 9, g - n * 4, g - n * 9 - s * 9]); d.draw_colored_polygon(tri, Look.EARTH); tri.append(tri[0]); d.draw_polyline(tri, Look.PAPER, 1.5, true)
	var o := Vector2(sz - 62, 66); d.draw_arc(o, 26, 0, TAU, 40, ink, 1.4, true); d.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -34), o + Vector2(7, 0), o + Vector2(-7, 0)]), Look.EARTH); d.draw_polyline(PackedVector2Array([o + Vector2(-7, 0), o + Vector2(0, 34), o + Vector2(7, 0)]), ink, 1.4, true); d.draw_string(Look.font("head"), o + Vector2(-7, -38), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, ink)
	var k := Vector2(34, sz - 34); var len := 500.0 / Savanna.SIZE * sz; d.draw_line(k, k + Vector2(len, 0), ink, 2.0); for i in 3: d.draw_line(k + Vector2(len * i * 0.5, -5), k + Vector2(len * i * 0.5, 5), ink, 2.0)
	d.draw_string(f, k + Vector2(0, -10), "500 metres", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)

# ---------------------------------------------------------------- journal and guide
func _journal(back := "") -> void:
	_open("journal", 0.5); _from = back; var p := _sheet(1180, 740, "Journal"); var F: Life = M.life; var a := _column(p, Vector2(48, 120), 5); var h: Hunt = M.lion.hunt; var now := func(x: float) -> String: return "good" if x > 0.6 else "fair" if x > 0.3 else "poor"
	a.add_child(Look.label(F.his_name, "head", 32)); a.add_child(Look.label("%s, %.1f years old. Generation %d." % [F.stage(), F.age, F.generation], "ital", 21, Look.EARTH)); a.add_child(Look.label("Body %s, food %s, water %s" % [now.call(F.health), now.call(h.food), now.call(h.water)], "", 20))
	if M.prides.is_inside_tree(): a.add_child(Look.label("The kopje is lost" if M.prides.taken else "Your land is %s" % ("firmly held" if M.prides.hold > 0.66 else "held" if M.prides.hold > 0.33 else "weakly held"), "", 20))
	a.add_child(Look.label("Strength %d%% of %s best. Build %s, %s" % [roundi(100.0 * Life.vigour_at(F.age)), F.his(), Genes.build_word(F.genes), Genes.coat_word(F.genes, F.male)], "", 20)); var gap := Control.new(); gap.custom_minimum_size.y = 8; a.add_child(gap)
	if M.mate and not M.mate.gone: a.add_child(Look.label(F.her_name, "head", 26)); a.add_child(Look.label("%d years old, %s" % [int(F.her_age), "carrying cubs" if F.expecting >= 0.0 and F.male else M.mate.status()], "ital", 20, Look.EARTH)); var no := F.why_not(); a.add_child(Look.label("Ready for cubs. Stand close and press B." if no == "" else no + ".", "", 19))
	if M.sister and not M.sister.gone: a.add_child(Look.label("%s, %d years old, %s" % [F.sis_name, int(F.sis_age), "carrying cubs" if F.due(2) >= 0.0 else M.sister.status()], "", 20))
	if M.sister and not M.sister.gone and F.male: var no2 := F.why_not(M.sister); a.add_child(Look.label("Ready for cubs too. Stand close and press B." if no2 == "" else no2 + ".", "", 19))
	for t in _news(): a.add_child(Look.label(t, "ital", 19, Look.EARTH))
	for q in a.find_children("*", "Label", true, false): q.text = Options.words(q.text)
	var b := _column(p, Vector2(560, 120), 5); b.add_child(Look.label("Kills", "head", 26)); var total := PackedStringArray()
	for k in h.kills: total.append("%d %s" % [h.kills[k], Prey.PLURAL[k] if h.kills[k] != 1 else "cow" if k == "cattle" else k])
	var kl := Look.label(", ".join(total) if total.size() else "None yet", "", 20); kl.custom_minimum_size.x = 570; kl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.add_child(kl); b.add_child(Look.label("Cubs", "head", 26))
	if F.cubs.is_empty(): b.add_child(Look.label("None yet" if F.raised == 0 else "None now", "ital", 20, Look.FADED))
	for k in [0, 1, 2, -1]:
		var own := F.cubs.filter(func(c: Cub) -> bool: return c.dam == k); if own.is_empty(): continue
		b.add_child(Look.label("Yours" if k == 0 else "With no mother" if k < 0 else "%s's" % F.name_of(k), "ital", 19, Look.EARTH))
		for c in own: b.add_child(Look.label("%s, %s, %.1f years, %s, %s, %s" % [c.called, "son" if c.male else "daughter", c.age, Genes.build_word(c.me.genes), Genes.coat_word(c.me.genes), "on milk" if c.age < Cub.DEN_AGE and c.milk() else "dying" if c.me.health < 0.5 else "thirsty" if c.me.hunt.water < 0.2 else "hungry" if c.hungry() else "fed"], "", 18, Look.BLOOD if c.hungry() else Look.INK))
	b.add_child(Look.label("Raised and gone: %d" % F.raised, "", 18, Look.FADED)); b.add_child(Look.label("What happened", "head", 26))
	for t in F.story.slice(-maxi(11 - F.cubs.size(), 2)): var l := Look.label(t, "hand", 19); l.custom_minimum_size.x = 570; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.add_child(l)
	var k := _out(back); k.position = Vector2(42, 676); p.add_child(k); _focus(p)
## The guide's key names, in the player's own keys.
func _caps(t: String) -> String:
	if Options.keys.is_empty(): return t
	var own := {"W A S D": ["forward", "left", "back", "right"], "Tab, right click": ["lock", ", right click"], "E or click": ["attack", " or click"], "hold E": ["attack"], "Ctrl or C": ["stalk"]}
	if t == "W A S D": return " ".join(own[t].map(Options.key))
	if own.has(t): return ("hold " if t.begins_with("hold") else "") + Options.key(own[t][0]) + (own[t][1] if own[t].size() > 1 else "")
	for r in Options.KEYS: if OS.get_keycode_string(r[2][0]) == t: return Options.key(r[0])
	return t
func _guide(back: String) -> void:
	_open("guide", 0.5); _from = back; var p := _sheet(1220, 700, "Help"); var x := 48.0
	for g in GUIDE:
		var v := _column(p, Vector2(x, 122), 9); v.add_child(Look.label(g[0], "head", 27, Look.EARTH)); x += 386.0
		for l in g[1]: var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12); var k := Look.label(_caps(l[0]), "bold", 20); k.custom_minimum_size.x = 142; row.add_child(k); row.add_child(Look.label(l[1], "", 20)); v.add_child(row)
	var t := Look.label(Options.words("The paw print is your body: the pad is health, the toes are food, water, breath, and how well hidden you are.\nThe paws over your family fill the same way, with health in the last toe. The pad goes green, amber, red.\nHeavy prey costs more breath to hold and to drag. Meat laid in the den keeps. Your young carry on after you.\nDrive the males off a land and it is yours. Mark it (L) and roar there now and then, or strangers settle. A lone male may join you (B).\nOn another pride's land, violet marks show each of its lions. A face with a mane is a male.\nElephants and rhinos warn you once, then charge. Giraffes kick. Leopards and cheetahs give up their kill to a lion."), "ital", 20); t.position = Vector2(48, 466); p.add_child(t)
	var key := HBoxContainer.new(); key.position = Vector2(48, 424); key.add_theme_constant_override("separation", 7); p.add_child(key)
	for q in [["food", Look.BLOOD], ["water", Look.RIVER], ["breath", Look.OCHRE], ["hidden", Look.LEAF]]: key.add_child(Icons.rect(q[0], 22, q[1])); key.add_child(Look.label(q[0] + "  ", "", 19))
	var k := _out(back); k.position = Vector2(42, 632); p.add_child(k); _focus(p)

# ---------------------------------------------------------------- turning points
func chapter(head: String, text: String) -> void:
	var r := _open("chapter"); get_tree().paused = true; var c := ColorRect.new(); c.color = Color("14100b"); c.set_anchors_preset(Control.PRESET_FULL_RECT); r.add_child(c); var d := Control.new(); d.set_anchors_preset(Control.PRESET_FULL_RECT); r.add_child(d); d.draw.connect(func() -> void: for i in 7: d.draw_arc(Vector2(_view().x * 0.5, _view().y * 0.56), 170.0 + i * 74.0, 0, TAU, 90, Color(0.93, 0.80, 0.55, 0.10 - i * 0.012), 1.5, true))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 20); r.add_child(v); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BOTH
	for l in [Look.label(head.to_upper(), "head", 50, Color("f0c070"), 5), Look.label(text, "ital", 28, Color("f0e4c8"))]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	r.modulate.a = 0.0; create_tween().tween_property(r, "modulate:a", 1.0, 0.6); _hold = 6.0
func ending(cause: String, heir: Cub) -> void:
	get_tree().paused = true; _mouse(true); var r := _open("end", 0.72); var F: Life = M.life; var p := _sheet(760, 520, F.his_name); var v := _column(p, Vector2(48, 124), 12)
	var how: String = {age = F.he().capitalize() + " lay down in the shade and did not get up.", hunger = "The hunt failed once too often.", thirst = F.he().capitalize() + " did not reach the water.", wounds = "The wounds were too deep."}.get(cause, "%s was beaten by %s." % [F.he().capitalize(), cause])
	v.add_child(Look.label("%d years. %s" % [int(F.age), how], "ital", 25, Look.EARTH)); var n := 0; for k in M.lion.hunt.kills: n += M.lion.hunt.kills[k]
	v.add_child(Look.label("%d kills, %d cubs raised, %d places known." % [n, F.raised, M.hud.known.size()], "", 22))
	if heir: v.add_child(Look.label("%s %s %s, %.1f years old, is still here." % [F.his().capitalize(), "son" if heir.male else "daughter", heir.called, heir.age], "", 22)); v.add_child(Look.button("Live on as %s" % heir.called, 29, func() -> void: _through(func() -> void: var was: String = F.his_name; F.carry_on(heir); _resume(); M.hud.announce(F.his_name, "%s of %s. The kopje is %s now." % ["Son" if F.male else "Daughter", was, F.his()]))))
	else: v.add_child(Look.label("%s left no cub to follow %s." % [F.he().capitalize(), F.him()], "", 22))
	var s := Look.button("Load game", 25, func() -> void: _saves(false, "end")); s.disabled = Save.newest() == ""; v.add_child(s); v.add_child(Look.button("Main menu", 25, _reload)); _focus(p); _end = [cause, heir]
var _end := []
## The whole park, and later the wild land too, belongs to the family: its story so far. Then life simply goes on.
func crowned(all: bool) -> void:
	await get_tree().create_timer(5.0, false).timeout
	while not _playing(): await get_tree().create_timer(1.0).timeout
	_snap(); get_tree().paused = true; _mouse(true); _open("crown", 0.62); _from = ""; var F: Life = M.life; var p := _sheet(860, 660, "The wild land is yours" if all else "The whole park is yours"); var v := _column(p, Vector2(48, 124), 8)
	v.add_child(Look.label("%s, %d years old, holds every land %s." % [F.his_name, int(F.age), "from the city to the last hills" if all else "from the city fence to the river"], "ital", 25, Look.EARTH))
	var n: int = M.realm.brothers().size(); v.add_child(Look.label("%s generation. %d cubs raised. %s." % [["First", "Second", "Third", "Fourth", "Fifth", "Sixth"][clampi(F.generation - 1, 0, 5)], F.raised, "Nobody stood beside " + F.him() if n == 0 else M.realm.brothers()[0].called + " stood beside " + F.him() if n == 1 else "%s and %s stood beside %s" % [M.realm.brothers()[0].called, M.realm.brothers()[1].called, F.him()]], "", 22)); v.add_child(Look.label("How it came to this", "head", 26))
	var big: Array = F.story.filter(func(t: String) -> bool: return " takes " in t or " settles " in t or " together" in t or " falls " in t or " grown and stays" in t or "belongs" in t)
	for t in big.slice(-10): var l := Look.label(t, "hand", 20); l.custom_minimum_size.x = 760; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	var go := Look.button("Live on", 29, func() -> void: _resume(); M.hud.announce("Yours", "Keep it, or go south of the river" if not all else "Keep it as long as you can")); go.position = Vector2(42, 594); p.add_child(go); _focus(p)
## Six months at one press. The moment before is kept as the automatic save, in case it was a slip.
var _leapt := false
var _far := 0                     # months skipped in one go of presses
var _slip: PanelContainer; var _lines: VBoxContainer; var _big: Label
## N: half a year on. A small card says only what is new; N again goes on at once, any other key puts the card away.
func later() -> void:
	if page != "skip" and not _playing() or _busy: return
	var no: String = M.life.no_leap()
	if no != "":
		if page == "skip": _resume()
		M.hud.say(no); return
	if page != "skip": _snap(); _autosave(); _far = 0
	_leapt = true; _far += 6; M.life.leap(6)
	if M.life.over: _still(false); M.hud.visible = false; return      # the last page of a life has opened
	_look_at_family(2.6)
func _skipped(_months: int, changes: Array[String]) -> void:
	if page != "skip":
		var r := _open("skip"); get_tree().paused = false; _still(true); M.cam.locked = false; M.hud.visible = false; _slip = PanelContainer.new(); _slip.add_theme_stylebox_override("panel", Look.paper(Look.PAPER, 26)); r.add_child(_slip)
		_slip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 96); _slip.grow_horizontal = Control.GROW_DIRECTION_BOTH; _lines = VBoxContainer.new(); _lines.add_theme_constant_override("separation", 6); _lines.custom_minimum_size.x = 460.0; _slip.add_child(_lines)
	for c in _lines.get_children(): _lines.remove_child(c); c.queue_free()
	var y := _far / 12; var gone := "%d months later" % _far if _far < 12 else "%d year%s%s later" % [y, "" if y == 1 else "s", " and a half" if _far % 12 else ""]
	var all := [Look.label(gone, "head", 34, Look.EARTH), Look.label("%s, %s years old, %s" % [M.life.his_name, Life._years(M.life.age), "in the rains" if M.day.wet() > 0.5 else "in the dry season"], "ital", 23)]
	for t in changes.slice(0, 6): all.append(Look.label(t.trim_suffix("."), "", 23))
	for l: Label in all: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 460.0; l.size.x = 460.0; _lines.add_child(l)
	_lines.add_child(Look.label(Options.words("N  skip on"), "ital", 18, Color(Look.INK, 0.6))); (_lines.get_child(-1) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fit.call_deferred(); _hold = 1.4 + 0.7 * mini(changes.size(), 6); _flash()
func _look_at_family(turn: float) -> void: M.cam.yaw = M.lion.heading + turn; M.cam.pitch = -0.12; M.cam._focus = M.lion.position + Vector3.UP; M.cam.reset_physics_interpolation()
func _fit() -> void:
	await get_tree().process_frame
	if is_instance_valid(_slip): _slip.reset_size()
## A blink of dark over the jump, so nothing is seen to pop.
func _flash() -> void:
	if not _moves(): return
	_cover(Color.BLACK, 0.75); _veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; var v := _veil; var t := create_tween(); t.tween_property(v, "color:a", 0.0, 0.18); t.tween_callback(v.queue_free)
func hook() -> void:
	if M.realm: M.realm.crown.connect(crowned)
	M.life.chapter.connect(chapter); M.life.skipped.connect(_skipped); M.life.died.connect(ending)

func _process(dt: float) -> void:
	if M == null: return
	var big := Options.hud_scale() if page == "" else 1.0; if get_window().content_scale_factor != big: get_window().content_scale_factor = big
	if Options.dirty: _keep -= dt; if _keep <= 0.0: _keep = 0.6; Options.write()
	if page == "title":
		var L: Lion = M.lion; for l: Lion in _seated: if is_instance_valid(l): l.pose = AT_EASE; l.rig.sit = float(AT_EASE == 1); l.rig.lie = float(AT_EASE == 2)
		var t := Time.get_ticks_msec() * 0.00006; var a := L.heading + PI * 0.80 + 0.22 * sin(t * 3.0); var at := L.global_position + Vector3(-sin(a), 0, -cos(a)) * -4.4 + Vector3.UP * 1.25; at.y = maxf(at.y, M.world.ground(at.x, at.z) + 0.7); M.cam.fov = 44.0; M.cam.global_position = at; M.cam.look_at(L.global_position + Vector3.UP * 0.75); M.cam.global_position -= M.cam.global_basis.x * 0.95
	elif page == "create": _orbit(dt)
	elif page == "reel" and not _busy: _roll(dt)
	elif page in ["chapter", "skip"]:
		_hold -= dt; if _hold <= 0.0: _resume(); _auto = 0.0 if _leapt else 999.0; _leapt = false
	elif _playing() and not M.testing:
		_auto += dt; if _auto > Options.save_every() and M.lion.hunt.state == Hunt.NONE and M.lion.is_on_floor() and M.lion._stagger <= 0.0: _snap(); _autosave()
var _keep := 0.6
func _settings(back: String) -> void:
	if not M.testing: Options.v.full = Options.whole()      # it may have been changed with the window's own button
	var r := _open("settings", 0.0 if back == "title" else 0.12); var s := SettingsPage.new(); s.U = self; s.M = M; s.back = back; s.set_anchors_preset(Control.PRESET_FULL_RECT); r.add_child(s)
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and not M.testing and (e.keycode == KEY_F11 or e.keycode == KEY_F and e.meta_pressed):
		Options.v.full = not Options.whole(); Options.apply(M, "full"); Options.write(); get_viewport().set_input_as_handled(); return
	if _busy: get_viewport().set_input_as_handled(); return
	if page == "settings" and SettingsPage.now and SettingsPage.now.take(e): get_viewport().set_input_as_handled(); return
	if M == null or M.life == null or e.is_echo(): return
	var press := e.is_pressed() and (e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton)
	if page == "reel":
		if e.is_action_pressed("jump") or e.is_action_pressed("ui_cancel") or e.is_action_pressed("ui_accept"): _through(_start); get_viewport().set_input_as_handled()
	elif page == "skip":
		if press:
			get_viewport().set_input_as_handled()
			if e.is_action_pressed("later"): later()
			else: _hold = 0.0
	elif page == "chapter":
		if press and _hold < 5.0: _hold = 0.0; get_viewport().set_input_as_handled()
	elif page == "create":
		if e.is_action_pressed("ui_cancel"): get_viewport().set_input_as_handled(); title()
	elif page in ["title", "loading", "end"]: pass
	elif e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if page == "": _pause()
		elif page == "settings": SettingsPage.now.leave()
		elif page in ["saves", "guide"] and M.cam.locked and not M.testing: title()
		elif page == "saves" and M.life.over: ending(_end[0], _end[1])
		elif page != "pause" and _from == "pause": _back("pause")
		else: _resume()
	elif M.cam.locked and not M.testing: pass
	elif e.is_action_pressed("map"): _toggle("map", _chart)
	elif e.is_action_pressed("journal"): _toggle("journal", _journal)
	elif e.is_action_pressed("help"): _toggle("guide", _guide.bind(""))
	elif e.is_action_pressed("quicksave") and page == "": quick()
	elif page == "" and e is InputEventMouseButton and e.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE: _mouse(false)
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST and Options.dirty: Options.write()
	if w == NOTIFICATION_WM_CLOSE_REQUEST and M and not M.testing and _playing(): _autosave()
