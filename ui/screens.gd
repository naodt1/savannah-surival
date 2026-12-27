class_name Screens
extends CanvasLayer
## Everything that is not play: loading, title, the opening, pause, chart, journal, saves, chapters and endings.
var M: Node3D
var page := ""                    # which one is open, "" while playing
var slot := ""                    # the save this life belongs to
var _root: Control
var _shot: Image
var film: Film                    # the opening of a new life
var _auto := 0.0
var _then := Callable(); var _hold := 0.0
const GUIDE := [["Moving", [["W A S D", "walk"], ["Shift", "run far; flat out on a hunt"], ["F", "trot"], ["Ctrl or C", "stalk low"], ["Space", "leap, onto prey too"], ["X", "sit, lie down, stand"], ["P", "fly the drone, and back"], ["O", "lead the lion from the drone"], ["Mouse, wheel", "look, come closer"]]],
	["Hunting", [["Tab, right click", "choose an animal"], ["E or click", "pounce, hang on, swipe"], ["Space", "leap on it, drag it down"], ["hold E", "bite the throat; eat, drink"], ["hold E", "wrestle a rival, bite his back"], ["G", "carry a kill, put it down"], ["R", "roar, warn off rivals"], ["Q", "tell your family what to do"]]],
	["Living", [["B", "stay together, have cubs"], ["M", "map, set a goal"], ["J", "journal"], ["U", "Heshima and badges"], ["N", "skip to another season"], ["V", "night eyes"], ["L", "mark your border"], ["F5", "save now"], ["Esc", "pause"]]]]

func _ready() -> void:
	layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS
	for q in [["tap", -7.0], ["brush", -13.0]]: var p := AudioStreamPlayer.new(); p.stream = load("res://audio/%s.wav" % q[0]); p.volume_db = q[1]; p.bus = "Sounds"; add_child(p); _taps.append(p)
	get_tree().node_added.connect(_sounds)
# ---------------------------------------------------------------- everything that can be pressed is heard
var _taps: Array[AudioStreamPlayer] = []; var _opened := 0
func _sounds(n: Node) -> void:
	if n is BaseButton: n.pressed.connect(_tap); n.focus_entered.connect(_brush)
	elif n is Slider: n.drag_ended.connect(func(_c: bool) -> void: _tap()); n.focus_entered.connect(_brush)
func _tap() -> void: _taps[0].pitch_scale = randf_range(0.95, 1.05); _taps[0].play()
## Moving over a line: only when the player does it, not when a page opens with its first line chosen.
func _brush() -> void:
	if Time.get_ticks_msec() - _opened > 250: _taps[1].pitch_scale = randf_range(0.92, 1.08); _taps[1].play()
# ---------------------------------------------------------------- how pages come and go
const DEPTH := {"title": 0, "": 0, "pause": 0}      # everything else lies one page deeper
const LEFT := ["title", "create", "settings"]         # sheets that lie along the left edge
const WHOLE := ["loading", "chapter", "reel", "turn"]          # full pages: they fade as one, over whatever comes next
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
	_opened = Time.get_ticks_msec()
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
	if M.drone: M.drone.land()
	M.lion.auto = {x = 0.0} if on else {}; M.life.set_physics_process(not on); M.day.frozen = on or M.testing; M.weather.calm = on; if M.prides: M.prides.quiet = on
	M.cam.locked = on; M.hud.visible = not on; M.world.lion = M.cam if on else M.lion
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
	var last := Save.newest(); var y := 384.0; var first: Button = null
	if last != "": first = _go_on_card(last); first.position = Vector2(48, y); r.add_child(first); y += 172.0
	else: y += 40.0
	var v := _column(r, Vector2(48, y), 0)
	for q in [["New game", "sunrise", _create], ["Load game", "load", func() -> void: _saves(false, "title")], ["Settings", "gear", func() -> void: _settings("title")], ["Help", "guide", func() -> void: _guide("title")], ["Rate the game", "star", Itch.rate], ["Quit", "leave", func() -> void: _through(get_tree().quit)]]:
		var b := Icons.on(Look.button(q[0], 25, q[2]), q[1], 24); b.custom_minimum_size = Vector2(444, 46); b.disabled = q[0] == "Load game" and last == ""; _line(b); v.add_child(b)
	var low := HBoxContainer.new(); low.position = Vector2(60, _view().y - 46.0); low.custom_minimum_size.x = 420.0; r.add_child(low); low.add_child(Look.label("GoMobi Studio", "ital", 17, Look.FADED)); var gap := Control.new(); gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL; low.add_child(gap); low.add_child(_version(r))
	if first: first.grab_focus()
	else: _focus(v)
var itch: Itch
## The version in the corner of the title: press it to look for a newer one. The first title of a session looks by itself.
func _version(r: Control) -> Button:
	var b := Look.button("Version " + Itch.mine(), 17); b.add_theme_font_override("font", Look.font("ital")); b.add_theme_color_override("font_color", Look.FADED)
	if M.testing and Itch.page == Itch.PAGE: return b      # tests stay off the net
	if itch == null: itch = Itch.new(); add_child(itch)
	var by_hand := [false]
	b.pressed.connect(func() -> void: by_hand[0] = true; b.text = "Looking"; itch.look())
	var told := func(newer: String, trouble: bool) -> void:
		if by_hand[0]: b.text = "itch.io cannot be reached" if trouble else "No newer version found" if newer == "" else "Version " + Itch.mine()
		if newer != "": _newer(r, newer)
	itch.told.connect(told); b.tree_exiting.connect(func() -> void: itch.told.disconnect(told))
	if Itch.newest != "": _newer(r, Itch.newest)
	elif Options.v.updates and not Itch.asked: itch.look.call_deferred()
	return b
## A slip of paper on the title: a newer version waits on itch.io.
func _newer(r: Control, v: String) -> void:
	if r.has_node("Newer"): return
	var p := PanelContainer.new(); p.name = "Newer"; p.add_theme_stylebox_override("panel", Look.paper(Look.PAPER, 20)); var c := VBoxContainer.new(); c.add_theme_constant_override("separation", 4); p.add_child(c)
	c.add_child(Look.label("Version %s is out" % v, "head", 25, Look.EARTH)); c.add_child(Look.label("You have %s. Your saved lives stay." % Itch.mine(), "", 19)); c.add_child(Icons.on(Look.button("Get it on itch.io", 22, Itch.visit), "go", 22))
	r.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 36); p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	if _moves(): p.modulate.a = 0.0; p.create_tween().tween_property(p, "modulate:a", 1.0, 0.5)
## A line of the contents page: a thin rule under it, and a wash of ochre when it is chosen.
func _line(b: Button) -> void:
	for s in ["normal", "disabled", "hover", "focus", "pressed"]:
		var e := StyleBoxFlat.new(); e.bg_color = Color(Look.OCHRE, 0.0 if s in ["normal", "disabled"] else 0.24 if s != "pressed" else 0.42); e.border_color = Color(Look.INK, 0.20); e.border_width_bottom = 1; e.content_margin_left = 14; e.content_margin_right = 14; e.content_margin_top = 6; e.content_margin_bottom = 6
		if s == "focus": e.bg_color = Color(Look.OCHRE, 0.0)
		b.add_theme_stylebox_override(s, e)
	b.focus_entered.connect(func() -> void: (b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Color(Look.OCHRE, 0.20)); b.focus_exited.connect(func() -> void: (b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Color(Look.OCHRE, 0.0))
## The life he was last living: its picture taped into the notebook, and who he is now.
func _go_on_card(s: String) -> Button:
	var d := Save.peek(s); var F: Dictionary = d.life; var b := Look.button("", 20, func() -> void: _load(s)); b.size = Vector2(444, 152); b.custom_minimum_size = b.size
	for q in ["normal", "hover", "focus", "pressed"]:
		var e := Look.paper(Color("f6eed9") if q != "pressed" else Color("ecdfbf"), 0); e.border_color = Color(Look.INK, 0.30) if q == "normal" else Look.EARTH; e.set_border_width_all(1 if q == "normal" else 2); b.add_theme_stylebox_override(q, e)
	var fr := Panel.new(); fr.add_theme_stylebox_override("panel", Look.paper(Color("fffaf0"), 0)); fr.size = Vector2(190, 118); fr.position = Vector2(14, 20); fr.rotation = -0.035; fr.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(fr)
	var pic := TextureRect.new(); pic.position = Vector2(7, 7); pic.size = Vector2(176, 104); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; pic.texture = Save.picture(s); pic.mouse_filter = Control.MOUSE_FILTER_IGNORE; fr.add_child(pic)
	if pic.texture == null: var no := Icons.rect("paw", 56, Color(Look.INK, 0.18)); no.position = Vector2(67, 31); fr.add_child(no)
	var tape := ColorRect.new(); tape.color = Color(Look.OCHRE, 0.45); tape.size = Vector2(62, 18); tape.position = Vector2(76, 8); tape.rotation = 0.06; tape.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(tape)
	var v := _column(b, Vector2(220, 16), -1); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(Look.label("Continue", "head", 27, Look.EARTH, 1)); v.add_child(Look.label("%s, %d years old" % [F.his, int(F.age)], "bold", 20)); v.add_child(Look.label("Generation %d, %d cub%s" % [int(F.gen), F.cubs.size(), "" if F.cubs.size() == 1 else "s"], "", 18)); v.add_child(Look.label("Heshima %d" % int(d.heshima.points) if d.has("heshima") else Life.date(d.days), "", 18))
	return b
const SHEET := 540.0              # how wide the title's page is
func _draw_title(c: Control) -> void:
	var h := _view().y; var edge := PackedVector2Array([Vector2(0, 0)]); var n := 90
	for i in n + 1: edge.append(Vector2(SHEET + 7.0 * sin(i * 0.83) + 4.0 * sin(i * 2.1 + 1.0) + 2.5 * sin(i * 4.7), h * i / n))      # torn from the notebook
	edge.append(Vector2(0, h))
	var moved := func(by: float) -> PackedVector2Array:
		var o := PackedVector2Array(); for p in edge: o.append(p + (Vector2(by, 0) if p.x > 0 else Vector2.ZERO))
		return o
	for k in 6: c.draw_colored_polygon(moved.call(7.0 + k * 4.0), Color(0, 0, 0, 0.06))
	c.draw_colored_polygon(moved.call(4.0), Color("fbf5e6")); c.draw_colored_polygon(edge, Look.PAPER); _contours(c, Vector2(96, h * 0.96), 300.0, 0.10); _contours(c, Vector2(SHEET - 110.0, 60), 240.0, 0.07)
	for x in [26.0, 30.0]: c.draw_line(Vector2(x, 0), Vector2(x, h), Color(Look.EARTH, 0.30), 1.0, true)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; c.draw_texture_rect(preload("res://logo/logo.png"), Rect2(270 - 165, 8, 330, 330), false)
	var f := Look.font("ital"); var t := "One lion's life at the edge of the city"; var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x; c.draw_string(f, Vector2(270 - w * 0.5, 358), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Look.INK)
	for s in [-1.0, 1.0]: c.draw_line(Vector2(270 + s * (w * 0.5 + 12.0), 351), Vector2(270 + s * 222.0, 351), Color(Look.EARTH, 0.7), 1.5, true)

# ---------------------------------------------------------------- the opening
# ---------------------------------------------------------------- making your lion
var _first: Pride
func _create() -> void: LionPage.open(self)
func _slider(s: HSlider) -> void:
	var line := StyleBoxFlat.new(); line.bg_color = Look.FADED; line.content_margin_top = 2; line.content_margin_bottom = 2; line.set_corner_radius_all(2); s.add_theme_stylebox_override("slider", line); var full: StyleBoxFlat = line.duplicate(); full.bg_color = Look.EARTH
	for q in ["grabber_area", "grabber_area_highlight"]: s.add_theme_stylebox_override(q, full)
	var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.offsets = [0.0, 0.88, 1.0]; gr.colors = [Look.EARTH, Look.EARTH, Color(Look.EARTH, 0.0)]; g.gradient = gr; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5); g.width = 22; g.height = 22
	for q in ["grabber", "grabber_highlight"]: s.add_theme_icon_override(q, g)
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
	_first = M.prides.first_chance() if M.life.male and M.prides else null; page = "reel"; _open("reel"); _still(true); _mouse(false); film = Film.new(); add_child(film); film.start(self, _first)
func _start() -> void:
	if film: film.over(); film.queue_free(); film = null
	M.lion.hunt.food = 0.5; M.lion.hunt.water = 0.5      # he wakes hungry and thirsty: the first morning teaches him to drink and to hunt
	_still(false); _clear(); page = ""; _reveal(0.9); _mouse(false); slot = ""; M.cam.yaw = M.lion.heading + (0.12 if _first else 0.5); M.cam.pitch = -0.16; M.cam._focus = M.lion.position + Vector3.UP; M.lion.pose = 0; _auto = 0.0; Lessons.begin(M, _first)
	if Lessons.now == null: M.hud.announce(_first.name if _first else "Simba Kopje", Options.words("An old male holds this land. Fight him for it (E)") if _first else "Your den. Look for water and meat.")
	_first = null

# ---------------------------------------------------------------- pausing
func _playing() -> bool: return page == "" and M.life != null
## Five plain choices. What has its own key (map, journal, help) stands small underneath.
func _pause() -> void:
	_snap(); get_tree().paused = true; _mouse(true); var r := _open("pause", 0.45); var p := _sheet(430, 590, "Paused"); var v := _column(p, Vector2(42, 114), 15)
	for b in [["Resume", _resume, "go"], ["Save", _saves.bind(true, "pause"), "save"], ["Load", _saves.bind(false, "pause"), "load"], ["Settings", _settings.bind("pause"), "gear"], ["Quit to menu", _to_title, "leave"]]:
		var k := Icons.on(Look.button(b[0], 30, b[1]), b[2], 26); k.custom_minimum_size.x = 340; k.disabled = b[0] == "Save" and not can_save() or b[0] == "Load" and Save.newest() == ""; v.add_child(k)
	var low := HBoxContainer.new(); low.position = Vector2(42, 474); low.add_theme_constant_override("separation", 14); p.add_child(low)
	var line := ColorRect.new(); line.color = Color(Look.INK, 0.18); line.position = Vector2(48, 458); line.size = Vector2(334, 1.5); p.add_child(line)
	for b in [["Map", _chart.bind("pause"), "map", "map"], ["Journal", _journal.bind("pause"), "journal", "journal"], ["Badges", _honours.bind("pause"), "save", "honours"], ["Help", _guide.bind("pause"), "guide", "help"]]:
		var k := Icons.on(Look.button(b[0], 19, b[1]), b[2], 24); k.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; k.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; k.alignment = HORIZONTAL_ALIGNMENT_CENTER; k.custom_minimum_size.x = 76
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
	get_tree().paused = false; _still(false); Lessons.stop(); Save.put(M, d); slot = s if s != "auto" else ""; _resume(); _auto = 0.0; M.hud.say("%s, %d years old" % [M.life.his_name, int(M.life.age)])

# ---------------------------------------------------------------- the chart
func _toggle(nm: String, f: Callable) -> void:
	if page == nm: _resume()
	elif page == "" or page in ["map", "journal", "guide", "honours", "pause"]:
		if page == "": _snap(); get_tree().paused = true; _mouse(true)
		f.call()
## The part of the land the map shows: how much larger than whole, and around which spot.
var _zoom := 1.0; var _mid := Vector2.ZERO; var _paint: ShaderMaterial; var _pen: Control; var _where: Label; var _drop: Button
const CLOSEST := 8.0
func _look_at_map(z: float, mid: Vector2) -> void:
	_zoom = clampf(z, 1.0, CLOSEST); var room := Savanna.SIZE * 0.5 * (1.0 - 1.0 / _zoom); _mid = mid.clamp(-Vector2.ONE * room, Vector2.ONE * room)
	_paint.set_shader_parameter("view_mid", _mid / Savanna.SIZE + Vector2(0.5, 0.5)); _paint.set_shader_parameter("view_part", 1.0 / _zoom); _pen.queue_redraw()
func _under(q: Vector2, sz: float) -> Vector2: return (q / sz - Vector2(0.5, 0.5)) * Savanna.SIZE / _zoom + _mid
## Closer or farther, and what lies under the pointer stays there.
func _closer(by: float, q: Vector2, sz: float) -> void: var w := _under(q, sz); _zoom = clampf(_zoom * by, 1.0, CLOSEST); _look_at_map(_zoom, w - (q / sz - Vector2(0.5, 0.5)) * Savanna.SIZE / _zoom)
var _held_at := Vector2.INF; var _dragged := false
func _map_input(e: InputEvent, sz: float) -> void:
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed: _closer(1.18 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18, e.position, sz)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed: _aim_for(Vector2.INF)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _held_at = e.position; _dragged = false
			else:
				if _held_at.is_finite() and not _dragged: _choose(e.position, sz)
				_held_at = Vector2.INF
	elif e is InputEventMouseMotion and _held_at.is_finite():
		if _dragged or e.position.distance_to(_held_at) > 7.0: _dragged = true; _look_at_map(_zoom, _mid - e.relative / sz * Savanna.SIZE / _zoom)
	elif e is InputEventMagnifyGesture: _closer(e.factor, e.position, sz)
	elif e is InputEventPanGesture: _look_at_map(_zoom, _mid + e.delta * 14.0 / _zoom)
## A click sets the goal there, or on the place it nearly hit. A click on the goal itself takes it away.
func _choose(q: Vector2, sz: float) -> void:
	if M.hud.goal.is_finite() and _at(M.hud.goal, sz).distance_to(q) < 15.0: _aim_for(Vector2.INF); return
	var best := _under(q, sz); var nm := ""; var bd := 26.0; var spots := [["your den", Savanna.DEN]]; for p in Savanna.PLACES: spots.append([p[0] if M.hud.known.has(p[0]) else "an unknown place", p[1]])
	for p in spots: var d := _at(p[1], sz).distance_to(q); if d < bd: bd = d; best = p[1]; nm = p[0]
	if Savanna.inside(best, 4.0): _aim_for(best, nm)
func _aim_for(p: Vector2, nm := "") -> void: M.hud.goal = p; M.hud.goal_name = nm; _tell_goal(); _pen.queue_redraw()
func _tell_goal() -> void:
	var g: Vector2 = M.hud.goal; _drop.disabled = not g.is_finite()
	if not g.is_finite(): _where.text = "Click on the map to set a goal."; return
	var nm: String = M.hud.goal_name; _where.text = "%s, %d metres away" % ["Goal" if nm == "" else nm.left(1).to_upper() + nm.substr(1), roundi(Vector2(M.lion.position.x, M.lion.position.z).distance_to(g))]
func _chart(back := "") -> void:
	var r := _open("map", 0.6); _from = back; var sz := minf(_view().y - 70.0, 860.0); var board := Panel.new(); board.add_theme_stylebox_override("panel", Look.paper(Color("8a6a43"), 0)); board.size = Vector2(sz + 24, sz + 24); board.position = Vector2(_view().x * 0.5 - sz * 0.5 - 150, (_view().y - sz) * 0.5 - 12); r.add_child(board)
	var c := ColorRect.new(); c.size = Vector2(sz, sz); c.position = Vector2(12, 12); var m := ShaderMaterial.new(); m.shader = load("res://ui/chart.gdshader"); c.material = m; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; board.add_child(c)
	m.set_shader_parameter("land", M.world.map_height); m.set_shader_parameter("paint", M.world.map_paint); m.set_shader_parameter("pools", Savanna.pools_now()); m.set_shader_parameter("walked", ImageTexture.create_from_image(Image.create_from_data(M.CELLS, M.CELLS, false, Image.FORMAT_L8, M.walked)))
	var d := Control.new(); d.size = c.size; d.position = c.position; d.clip_contents = true; board.add_child(d); d.draw.connect(_draw_chart.bind(d, sz)); d.gui_input.connect(_map_input.bind(sz)); _paint = m; _pen = d; _held_at = Vector2.INF
	var me := Vector2(M.lion.position.x, M.lion.position.z); _look_at_map(_zoom, me)
	var g := Panel.new(); g.add_theme_stylebox_override("panel", Look.paper()); g.size = Vector2(270, 218); g.position = board.position + Vector2(sz + 44, 574); r.add_child(g); var gv := _column(g, Vector2(24, 16), 8)
	_where = Look.label("", "", 20); _where.custom_minimum_size = Vector2(222, 58); _where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; gv.add_child(_where); _drop = Look.button("Clear goal", 20, func() -> void: _aim_for(Vector2.INF)); gv.add_child(_drop); _tell_goal()
	var row0 := HBoxContainer.new(); row0.add_theme_constant_override("separation", 8); gv.add_child(row0); var half := Vector2(sz, sz) * 0.5
	for q in [["−", func() -> void: _closer(1.0 / 1.5, half, sz)], ["+", func() -> void: _closer(1.5, half, sz)], ["Find me", func() -> void: _look_at_map(maxf(_zoom, 3.0), me)]]: var kb := Look.button(q[0], 22, q[1]); kb.custom_minimum_size.x = 46; row0.add_child(kb)
	gv.add_child(Look.label("Wheel to zoom, drag to move", "ital", 17, Look.EARTH))
	var p := Panel.new(); p.add_theme_stylebox_override("panel", Look.paper()); p.size = Vector2(270, 512); p.position = board.position + Vector2(sz + 44, 40); r.add_child(p); var v := _column(p, Vector2(24, 20), 6); v.add_child(Look.label("Map", "head", 32, Look.INK, 2)); v.add_child(Look.label("%d of %d places found" % [M.hud.known.size(), Savanna.PLACES.size()], "ital", 20, Look.EARTH)); if M.prides.is_inside_tree(): v.add_child(Look.label("%d of %d lands held" % [M.realm.held(), M.realm.total()], "ital", 20, Look.EARTH))
	for k in [["You", Look.EARTH, "go"]] + ([[M.life.her_name, Color("7a3b1c"), "paw"]] if M.life.here(1) else []) + ([[M.life.sis_name, Color("b3693a"), "paw"]] if M.life.here(2) else []) + [["Den", Look.EARTH, "den"], ["Meat", Look.BLOOD, "food"], ["Water", Look.RIVER, "water"], ["Cubs", Look.OCHRE, "cub"], ["Other prides", Color("6b3f93"), "rival"], ["Fresh scent", Look.LEAF, "leaf"], ["Old scent", Color("a39274"), "leaf"]]:
		var row := HBoxContainer.new(); var dot := Icons.rect(k[2], 20, k[1]); if k[2] == "go": dot.pivot_offset = Vector2(10, 10); dot.set_deferred("rotation", -PI / 2)
		row.add_theme_constant_override("separation", 10); row.add_child(dot); row.add_child(Look.label(k[0], "", 20)); v.add_child(row)
	v.add_child(_out(back)); _focus(p)
func _at(p: Vector2, sz: float) -> Vector2: return ((p - _mid) / Savanna.SIZE * _zoom + Vector2(0.5, 0.5)) * sz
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
		var q := _at(p, sz); if q.x < -8.0 or q.y < -8.0 or q.x > sz + 8.0 or q.y > sz + 8.0: continue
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
			var c := _at(q[0], sz); var r: float = q[1] / Savanna.SIZE * sz * _zoom
			for i in 40: var a0 := TAU * i / 40.0; var a1 := a0 + TAU / 66.0; var w0 := r * (1.0 + 0.05 * sin(a0 * 3.0 + q[1])); var w1 := r * (1.0 + 0.05 * sin(a1 * 3.0 + q[1])); d.draw_line(c + Vector2.from_angle(a0) * w0, c + Vector2.from_angle(a1) * w1, Color(q[2], 0.85), 2.6, true)
			said.append([q[3], c, r * 0.62, 17, q[2]])
	said = said.filter(func(q: Array) -> bool: return Rect2(0, 0, sz, sz).grow(20.0).has_point(q[1]))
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
	var L: Lion = M.lion; var g := _at(Vector2(L.position.x, L.position.z), sz)
	if M.hud.goal.is_finite():
		var e := _at(M.hud.goal, sz); var way := e - g; for i in int(way.length() / 14.0): d.draw_line(g + way.normalized() * (i * 14.0 + 3.0), g + way.normalized() * (i * 14.0 + 10.0), Color(Look.BLOOD, 0.8), 2.4, true)
		d.draw_circle(e, 4.0, Look.PAPER); d.draw_circle(e, 2.8, Look.BLOOD); _mark(d, "flag", e + Vector2(8, -13), 28.0, Look.BLOOD)
	var n := Vector2(-sin(L.heading), -cos(L.heading)); var s := Vector2(-n.y, n.x); var tri := PackedVector2Array([g + n * 15, g - n * 9 + s * 9, g - n * 4, g - n * 9 - s * 9]); d.draw_colored_polygon(tri, Look.EARTH); tri.append(tri[0]); d.draw_polyline(tri, Look.PAPER, 1.5, true)
	var o := Vector2(sz - 62, 66); d.draw_arc(o, 26, 0, TAU, 40, ink, 1.4, true); d.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -34), o + Vector2(7, 0), o + Vector2(-7, 0)]), Look.EARTH); d.draw_polyline(PackedVector2Array([o + Vector2(-7, 0), o + Vector2(0, 34), o + Vector2(7, 0)]), ink, 1.4, true); d.draw_string(Look.font("head"), o + Vector2(-7, -38), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, ink)
	var k := Vector2(34, sz - 34); var far := 500.0 if _zoom < 2.2 else 200.0 if _zoom < 5.0 else 100.0; var len := far / Savanna.SIZE * sz * _zoom; d.draw_line(k, k + Vector2(len, 0), ink, 2.0); for i in 3: d.draw_line(k + Vector2(len * i * 0.5, -5), k + Vector2(len * i * 0.5, 5), ink, 2.0)
	d.draw_string(f, k + Vector2(0, -10), "%d metres" % int(far), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)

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
	_open("guide", 0.5); _from = back; var p := _sheet(1220, 740, "Help"); var x := 48.0
	for g in GUIDE:
		var v := _column(p, Vector2(x, 122), 9); v.add_child(Look.label(g[0], "head", 27, Look.EARTH)); x += 386.0
		for l in g[1]: var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12); var k := Look.label(_caps(l[0]), "bold", 20); k.custom_minimum_size.x = 142; row.add_child(k); row.add_child(Look.label(l[1], "", 20)); v.add_child(row)
	var t := Look.label(Options.words("The paw print is your body: the pad is health, the toes are food, water, breath, and how well hidden you are.\nThe paws over your family fill the same way, with health in the last toe. The pad goes green, amber, red.\nHeavy prey costs more breath to hold and to drag. Meat laid in the den keeps. Your young carry on after you.\nDrive the males off a land and it is yours. Mark it (L) and roar there now and then, or strangers settle. A lone male may join you (B).\nOn another pride's land, violet marks show each of its lions. A face with a mane is a male.\nElephants and rhinos warn you once, then charge. Giraffes kick. Leopards and cheetahs give up their kill to a lion."), "ital", 20); t.position = Vector2(48, 510); p.add_child(t)
	var key := HBoxContainer.new(); key.position = Vector2(48, 470); key.add_theme_constant_override("separation", 7); p.add_child(key)
	for q in [["food", Look.BLOOD], ["water", Look.RIVER], ["breath", Look.OCHRE], ["hidden", Look.LEAF]]: key.add_child(Icons.rect(q[0], 22, q[1])); key.add_child(Look.label(q[0] + "  ", "", 19))
	var k := _out(back); k.position = Vector2(42, 674); p.add_child(k); _focus(p)

# ---------------------------------------------------------------- Heshima and badges
func _honours(back := "") -> void:
	_open("honours", 0.5); _from = back; var H: Heshima = M.heshima; var p := _sheet(1330, 780, "Heshima"); var v := _column(p, Vector2(48, 116), 2); var r := H.rank()
	v.add_child(Look.label(str(H.points), "head", 58, Look.EARTH)); v.add_child(Look.label("Respect to spend. %d earned in all" % H.total, "", 18)); v.add_child(_gap(8)); v.add_child(Look.label(Heshima.RANKS[r][1], "head", 25))
	v.add_child(Look.label("The highest name there is" if r == Heshima.RANKS.size() - 1 else "%s at %d" % [Heshima.RANKS[r + 1][1], Heshima.RANKS[r + 1][0]], "ital", 18, Look.FADED)); v.add_child(_gap(10))
	v.add_child(Look.label("How to earn it", "head", 22)); for t in ["Kills, more for bigger animals", "Half for kills you help with", "Places you find", "Fights with rivals, and their land", "Cubs born and raised", "Badges"]: v.add_child(Look.label(t, "", 18))
	v.add_child(_gap(6)); v.add_child(Look.label("%s skips to another season for %d" % [Options.key("later"), Heshima.SKIP], "ital", 18, Look.EARTH)); v.add_child(_gap(10)); v.add_child(Look.label("Lately", "head", 22)); if H.last.is_empty(): v.add_child(Look.label("Nothing yet", "ital", 18, Look.FADED))
	for q in H.last.slice(0, 5): var row := HBoxContainer.new(); var a := Look.label("%+d" % q[1], "bold", 18, Look.EARTH if q[1] > 0 else Look.BLOOD); a.custom_minimum_size.x = 46; row.add_child(a); row.add_child(Look.label(q[0], "", 18)); v.add_child(row)
	var t := Look.label("%d of %d badges" % [H.badges.size(), Heshima.BADGES.size()], "ital", 21, Look.EARTH); t.position = Vector2(1130, 56); p.add_child(t)
	for i in Heshima.BADGES.size():
		var b: Array = Heshima.BADGES[i]; var got := H.has(b[0]); var at := Vector2(372 + (i % 4) * 234, 112 + (i / 4) * 91); var m := Hud.medal(b[3], 58.0, got); m.position = at; p.add_child(m)
		var c := _column(p, at + Vector2(70, 0), -2); c.add_child(Look.label(b[1], "bold", 18, Look.INK if got else Look.FADED)); var h := Look.label(b[2], "", 16, Look.EARTH if got else Look.FADED); h.custom_minimum_size.x = 156; h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.add_child(h)
	var k := _out(back); k.position = Vector2(42, 714); p.add_child(k); _focus(p)
static func _gap(y: float) -> Control: var c := Control.new(); c.custom_minimum_size.y = y; return c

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
	if not M.heshima.can_skip():
		if page == "skip": _hold = maxf(_hold, 1.5); return
		M.hud.say("Skipping to another season costs %d Heshima. You have %d" % [Heshima.SKIP, M.heshima.points]); return
	if page != "skip": _snap(); _autosave(); _far = 0
	M.heshima.spend(Heshima.SKIP, "time skipped")
	var on: int = M.weather.months_on(M.day.days); _leapt = true; _far += on; _since = M.day.days; M.life.leap(on)
	if M.life.over: _still(false); M.hud.visible = false; return      # the last page of a life has opened
## First the film of the land changing (Space, Enter, Esc or N: straight on), then the card.
var _since := 0.0; var turning: Turning; var _fresh: Array[String] = []
func _skipped(_months: int, changes: Array[String]) -> void:
	if M.testing and not moving: _card(changes); return
	_fresh = changes; _open("turn"); get_tree().paused = false; _still(true); _mouse(false); turning = Turning.new(); add_child(turning); turning.turn(self, _since, M.day.days, _turned)
func _turned() -> void:
	if turning == null: return
	turning.over(); turning.queue_free(); turning = null; _card(_fresh)
func _card(changes: Array[String]) -> void:
	if page != "skip":
		var r := _open("skip"); get_tree().paused = false; _still(true); M.cam.locked = false; M.hud.visible = false; _slip = PanelContainer.new(); _slip.add_theme_stylebox_override("panel", Look.paper(Look.PAPER, 26)); r.add_child(_slip)
		_slip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 96); _slip.grow_horizontal = Control.GROW_DIRECTION_BOTH; _lines = VBoxContainer.new(); _lines.add_theme_constant_override("separation", 6); _lines.custom_minimum_size.x = 460.0; _slip.add_child(_lines)
	for c in _lines.get_children(): _lines.remove_child(c); c.queue_free()
	var y := _far / 12; var gone := "%d months later" % _far if _far < 12 else "%d year%s%s later" % [y, "" if y == 1 else "s", "" if _far % 12 == 0 else " and a half" if _far % 12 == 6 else " and %d month%s" % [_far % 12, "" if _far % 12 == 1 else "s"]]
	var all := [Look.label(gone, "head", 34, Look.EARTH), Look.label("%s, %s years old, %s" % [M.life.his_name, Life._years(M.life.age), {"drought": "in a drought", "dry season": "in the dry season"}.get(M.weather.called(M.day.days), "in " + M.weather.called(M.day.days))], "ital", 23)]
	for t in changes.slice(0, 6): all.append(Look.label(t.trim_suffix("."), "", 23))
	for l: Label in all: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 460.0; l.size.x = 460.0; _lines.add_child(l)
	_lines.add_child(Look.label("%s  skip on for %d Heshima, you have %d" % [Options.key("later"), Heshima.SKIP, M.heshima.points] if M.heshima.can_skip() else "%d Heshima left. Earn more to skip again" % M.heshima.points, "ital", 18, Color(Look.INK, 0.6))); (_lines.get_child(-1) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fit.call_deferred(); _hold = 1.4 + 0.7 * mini(changes.size(), 6); _look_at_family(2.6); _flash()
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
	elif page == "create" and is_instance_valid(LionPage.now): LionPage.now.orbit(dt)
	elif page == "reel" and not _busy and film: film.roll(dt)
	elif page == "turn" and not _busy and turning: turning.roll(dt)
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
	elif page == "turn":
		if e.is_action_pressed("jump") or e.is_action_pressed("ui_cancel") or e.is_action_pressed("ui_accept") or e.is_action_pressed("later"): _through(_turned, Color.BLACK, 0.4)
		if press: get_viewport().set_input_as_handled()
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
	elif e.is_action_pressed("honours"): _toggle("honours", _honours)
	elif e.is_action_pressed("help"): _toggle("guide", _guide.bind(""))
	elif e.is_action_pressed("quicksave") and page == "": quick()
	elif page == "" and e is InputEventMouseButton and e.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE: _mouse(false)
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST and Options.dirty: Options.write()
	if w == NOTIFICATION_WM_CLOSE_REQUEST and M and not M.testing and _playing(): _autosave()
