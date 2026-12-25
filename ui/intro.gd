class_name Intro extends CanvasLayer
## The start of the game. Two eyes blink awake in the dark and GOMOBI STUDIO forms around them. There is no bar: while the land is built the eyes open,
## and the morning comes up behind the grass. Wide awake means ready.
## Then the sun comes up in the logo, the lion walks into it, and the page is drawn aside to the menu. Any key goes straight to the menu.
signal shown                       # the first card stands: time for the slow work
const NIGHT := Color("120d09"); const T_CARD := 2.7; const T_LOGO := 5.6; const T_SLIDE := 0.95; const T_FADE := 0.35
static var seen := false
static func wanted() -> bool: var a := OS.get_cmdline_user_args(); return not seen and (a.is_empty() or "--intro" in a)
var part := 0.0                    # how much of the world is built: the eyes and the dawn show it
var _shown_part := 0.0; var _clock := 0.0; var _blades: Array = []; var _stars: Array = []
var stage := "card"; var t := 0.0; var deaf := false; var _skip := false; var _still := false
var _c: Control; var _disc: Control; var _top: Control; var _snd: AudioStreamPlayer; var _snd2: AudioStreamPlayer
var P: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://logo/parts.json"))
var _logo: Texture2D = preload("res://logo/logo.png"); var _words: Texture2D = preload("res://logo/words.png"); var _walk: Texture2D = preload("res://logo/walk.png")
var _rings: Array[PackedVector2Array] = []; var _lines: Array[PackedVector2Array] = []; var _land: PackedVector2Array
func _ready() -> void:
	layer = 50; seen = true; _still = not Options.v.motion; process_mode = Node.PROCESS_MODE_ALWAYS
	for q in P.rings: _rings.append(_pts(q))
	for q in P.lines: _lines.append(_pts(q))
	_land = _pts(P.land)
	var g := RandomNumberGenerator.new(); g.seed = 5
	for k in 210: _blades.append([g.randf_range(-0.02, 1.02), g.randf_range(0.03, 0.10) + 0.09 * pow(g.randf(), 3.0), g.randf_range(-0.5, 0.5), g.randf() * TAU, g.randf_range(0.0016, 0.0036)])
	for k in 70: _stars.append([g.randf(), pow(g.randf(), 1.4) * 0.62, g.randf_range(0.5, 1.5), g.randf() * TAU])
	_c = Control.new(); _disc = Control.new(); _top = Control.new()
	for c: Control in [_c, _disc, _top]: c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_STOP if c == _c else Control.MOUSE_FILTER_IGNORE; c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; add_child(c)
	var m := ShaderMaterial.new(); m.shader = preload("res://ui/clip.gdshader"); m.set_shader_parameter("disc", Vector3(P.c[0], P.c[1], P.c[2])); _disc.material = m
	_c.draw.connect(_draw_under); _disc.draw.connect(_draw_disc); _top.draw.connect(_draw_words); _snd = AudioStreamPlayer.new(); _snd2 = AudioStreamPlayer.new(); add_child(_snd); add_child(_snd2)
static func _pts(q: Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	for p in q: o.append(Vector2(p[0], p[1]))
	return o
func _play(p: AudioStreamPlayer, nm: String) -> void:
	var f := "res://audio/%s.wav" % nm
	if ResourceLoader.exists(f): p.stream = load(f); p.bus = "Sounds"; p.play()
## The world stands behind the page: carry on.
func go() -> void: part = 1.0; stage = "leave" if not _skip else "slide"; t = 0.0
func _process(dt: float) -> void:
	var was := t; t += minf(dt, 0.05)
	_clock += minf(dt, 0.05); _shown_part = move_toward(_shown_part, part, minf(dt, 0.05) * (0.75 if not _skip else 3.0))
	match stage:
		"card":
			if was < 0.05 and t >= 0.05: _play(_snd, "intro_card")
			if t >= T_CARD or _skip: t = T_CARD; stage = "wait"; _done.call_deferred()
		"leave":
			if _shown_part < 1.0 and not _skip: t = 0.0
			if t > 1.35: stage = "slide" if _still else "logo"; t = 0.0; if stage == "logo": _play(_snd2, "intro_logo")
		"logo": if t > T_LOGO: stage = "slide"; t = 0.0
		"slide": if t > T_SLIDE: stage = "fade"; t = 0.0
		"fade": if t > T_FADE and not _snd2.playing or t > 9.0: queue_free(); return
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE if stage == "fade" else Control.MOUSE_FILTER_STOP; visible = stage != "fade" or t < T_FADE
	for c: Control in [_c, _disc, _top]: c.queue_redraw()
## Two frames later, so that the finished card is on the screen before everything stops for the slow work.
func _done() -> void: await get_tree().process_frame; await get_tree().process_frame; await RenderingServer.frame_post_draw; shown.emit()
func _input(e: InputEvent) -> void:
	if stage == "fade" or deaf: return
	if e.is_pressed() and not e.is_echo() and (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton):
		_skip = true
		if stage in ["leave", "logo"]: stage = "slide"; t = 0.0
		if _snd2.playing: create_tween().tween_property(_snd2, "volume_db", -40.0, 0.8)
	if not e is InputEventMouseMotion: get_viewport().set_input_as_handled()

static func ease_out(x: float) -> float: x = clampf(x, 0.0, 1.0); return 1.0 - pow(1.0 - x, 3.0)
static func ease_io(x: float) -> float: x = clampf(x, 0.0, 1.0); return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)
func _part(a: float, b: float) -> float: return clampf((t - a) / (b - a), 0.0, 1.0)
func _view() -> Vector2: return _c.get_viewport_rect().size
# ---------------------------------------------------------------- GoMobi Studio
## Night over the grass, and as much of the morning as there is land.
func _draw_night(p: float, out: float) -> void:
	var v := _view(); var sway := 0.0 if _still else 1.0; var g := smoothstep(0.0, 1.0, p) * out; var y0 := v.y * lerpf(0.98, 0.50, g); var low := v.y * 0.97
	for q: Array in _stars: var tw := 0.6 + 0.4 * sin(_clock * 1.7 + q[3]) * sway; _c.draw_circle(Vector2(q[0] * v.x, q[1] * v.y), q[2] * v.y / 900.0, Color(1, 0.95, 0.85, 0.5 * tw * (1.0 - 0.85 * p) * smoothstep(0.1, 0.9, _clock) * out))
	var warm := Color("c4602f", 0.62 * g); var none := Color("c4602f", 0.0)
	_c.draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(v.x, y0), Vector2(v.x, low), Vector2(0, low)]), PackedColorArray([none, none, warm, warm]))
	_shine(Vector2(v.x * 0.5, v.y), Vector2(v.x * 0.62, v.y * 0.42 * g), Color("f0a52f", 0.80 * g))
	var dark := Color("0a0705", out); _c.draw_rect(Rect2(0, v.y * 0.965, v.x, v.y * 0.04), dark)
	for b: Array in _blades:
		var x: float = b[0] * v.x; var h: float = b[1] * v.y; var bend: float = (b[2] * 0.42 + sway * 0.09 * sin(_clock * 0.9 + b[3] * 0.4 + b[0] * 5.0)) * h; var w: float = b[4] * v.y; var foot := v.y * 0.972; var mid := Vector2(x + bend * 0.35, foot - h * 0.6); var tip := Vector2(x + bend, foot - h)
		_c.draw_colored_polygon(PackedVector2Array([Vector2(x - w, foot), mid - Vector2(w * 0.7, 0), tip, mid + Vector2(w * 0.7, 0), Vector2(x + w, foot)]), dark)
func _draw_card() -> void:
	var v := _view(); var u := v.y / 900.0; var T := t if stage == "card" else T_CARD; if _still: T = T_CARD
	var p := smoothstep(0.0, 1.0, _shown_part); var out := 1.0; var lids := 1.0; var flash := 0.0
	if stage == "leave" and _shown_part >= 1.0: flash = smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.30, 0.62, t)); lids = 1.0 - smoothstep(0.62, 0.78, t); out = 1.0 - smoothstep(0.78, 1.25, t)
	_draw_night(p, out)
	# sleepy slits at first; they sink shut, look about, and are wide open when the land lies there
	var c := _clock; var open := smoothstep(0.25, 0.75, T) * lerpf(0.15, 0.74, p); var look := 0.0
	if not _still and flash <= 0.0 and lids >= 1.0:
		var beat := fmod(c, 2.6); if c > 1.6: open *= 1.0 - (smoothstep(0.0, 0.10, beat) - smoothstep(0.13, 0.30, beat)) * 0.96
		open *= 1.0 + 0.07 * sin(c * 1.9) * (1.0 - p); var turn := fmod(c, 5.2); look = (smoothstep(1.0, 1.15, turn) - smoothstep(2.0, 2.15, turn)) - (smoothstep(3.0, 3.15, turn) - smoothstep(4.2, 4.35, turn))
	open = maxf(open * lids + 0.10 * flash, 0.0); var glow := (0.35 + 0.65 * p + 1.3 * flash) * out * lids
	var see := func(a: float, b: float) -> float: return smoothstep(a, b, T)
	var f := Look.font("head"); var sz := int(128 * u); var gap := 30.0 * u; var word := "GOMOBI"; var long := -gap; var base := v.y * 0.5 + 8.0 * u; var cap := sz * 0.68
	for ch in word: long += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + gap
	var x := (v.x - long) * 0.5; var i := 0; var ink := Color("8f7f63").lerp(Look.PAPER, clampf(p + flash, 0.0, 1.0))
	for ch in word:
		var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x; var a: float = see.call(1.10 + 0.07 * i, 1.55 + 0.07 * i) * out; var up: float = (1.0 - ease_out((T - 1.10 - 0.07 * i) / 0.5)) * 14.0 * u
		if ch != "O": _c.draw_string(f, Vector2(x, base + up), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(ink, a))
		else:                                          # a lion's eye: amber, round pupil, and a glow in the dark
			var at := Vector2(x + w * 0.5, base - cap * 0.5); var rx := sz * 0.30; var ry := sz * 0.30 * open
			if ry > 0.5:
				_shine(at, Vector2.ONE * rx * 4.2, Color("e59a2c", 0.30 * glow))
				var tilt := 0.20 if i < 3 else -0.20; _almond(at, rx * 1.05, ry * 1.08, tilt, Color("6b3a14", out)); _almond(at, rx * 0.96, ry * 0.93, tilt, Color("e0a033").lerp(Color("ffd36b"), 0.5 * flash) * Color(1, 1, 1, out))
				var r := sz * lerpf(0.135, 0.105, clampf(p + flash, 0.0, 1.0)); var q := at + Vector2(look * rx * 0.26, 0); var cut := minf(r, ry * 0.80)
				_oval(at + Vector2(look * rx * 0.20, 0), Vector2(minf(sz * 0.20, rx), minf(sz * 0.20, ry * 0.78)), Color(Color("f4c25a"), out * 0.6)); _oval(q, Vector2(r, cut), Color(NIGHT, out))
				_c.draw_circle(q + Vector2(-r * 0.45, -cut * 0.45), r * 0.26 * clampf(open * 1.4, 0.0, 1.0), Color(1, 0.97, 0.88, 0.9 * out))
			elif T > 0.3 or lids < 1.0: _c.draw_line(at - Vector2(rx * 0.8, 0), at + Vector2(rx * 0.8, 0), Color("8a5a20", 0.7 * out * smoothstep(0.25, 0.5, T)), 2.0 * u, true)
		x += w + gap; i += 1
	var f2 := Look.font("head", int(26 * u)); var s2 := int(40 * u); var tw := f2.get_string_size("STUDIO", HORIZONTAL_ALIGNMENT_LEFT, -1, s2).x - int(26 * u)
	_c.draw_string(f2, Vector2((v.x - tw) * 0.5, base + 78.0 * u), "STUDIO", HORIZONTAL_ALIGNMENT_LEFT, -1, s2, Color(ink, 0.85 * see.call(1.75, 2.3) * out))
## Light that thins out softly from the middle.
func _shine(at: Vector2, r: Vector2, col: Color) -> void:
	if _soft == null:
		var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0]); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.27), Color(1, 1, 1, 0.07), Color(1, 1, 1, 0)])
		_soft = GradientTexture2D.new(); _soft.gradient = g; _soft.width = 256; _soft.height = 256; _soft.fill = GradientTexture2D.FILL_RADIAL; _soft.fill_from = Vector2(0.5, 0.5); _soft.fill_to = Vector2(1.0, 0.5)
	_c.draw_texture_rect(_soft, Rect2(at - r, r * 2.0), false, col)
var _soft: GradientTexture2D
## The shape between two lids, pointed at the corners.
func _almond(at: Vector2, rx: float, ry: float, tilt: float, col: Color) -> void:
	var q := PackedVector2Array()
	for k in 40: var a := TAU * k / 40.0; q.append(at + Vector2(cos(a) * rx, signf(sin(a)) * pow(absf(sin(a)), 1.35) * ry * (0.86 if sin(a) < 0.0 else 1.0)).rotated(tilt))
	_c.draw_colored_polygon(q, col)
func _oval(at: Vector2, r: Vector2, col: Color) -> void:
	var q := PackedVector2Array()
	for k in 32: q.append(at + Vector2.from_angle(TAU * k / 32.0) * r)
	_c.draw_colored_polygon(q, col)
# ---------------------------------------------------------------- the logo
## Where the logo lies: in the middle first, then where the menu has it.
func _place() -> Rect2:
	var v := _view(); var s := v.y * 0.80; var a := Rect2((v.x - s) * 0.5, (v.y - s) * 0.5 + v.y * 0.02, s, s); var b := Rect2(44, 22, 430, 430)
	if stage == "fade": return b
	if stage != "slide": return a
	var k := ease_io(t / T_SLIDE); return Rect2(a.position.lerp(b.position, k), a.size.lerp(b.size, k))
func _light() -> float: return 0.0 if stage in ["card", "wait", "leave"] else 1.0 if stage != "logo" else smoothstep(0.1, 1.7, t)
func _draw_under() -> void:
	var v := _view()
	if stage in ["card", "wait", "leave"]: _c.draw_rect(Rect2(Vector2.ZERO, v), NIGHT); _draw_card(); return
	if stage == "logo": _c.draw_rect(Rect2(Vector2.ZERO, v), NIGHT.lerp(Color("8a3d20"), smoothstep(0.0, 0.5, _light())).lerp(Look.PAPER, smoothstep(0.35, 1.0, _light()))); return
	# the page is drawn aside; its torn edge ends exactly where the menu's page has it
	var a := 1.0 - (clampf(t / T_FADE, 0.0, 1.0) if stage == "fade" else 0.0); var shift := (1.0 - ease_io(t / T_SLIDE)) * (v.x - 440.0) if stage == "slide" else 0.0
	var edge := PackedVector2Array([Vector2.ZERO]); for i in 41: edge.append(Vector2(486.0 + shift + 9.0 * sin(i * 1.9) + 6.0 * sin(i * 4.3 + 1.0), v.y * i / 40.0))
	edge.append(Vector2(0, v.y)); var sh := PackedVector2Array(); for p in edge: sh.append(p + (Vector2(9, 0) if p.x > 0.0 else Vector2.ZERO))
	if stage == "slide": _c.draw_colored_polygon(sh, Color(0, 0, 0, 0.25))
	_c.draw_colored_polygon(edge, Color(Look.PAPER, a)); _c.draw_texture_rect(_logo, _place(), false, Color(1, 1, 1, a))
func _draw_disc() -> void:
	var r := _place(); _disc.position = r.position; _disc.scale = Vector2.ONE * r.size.x / 1000.0
	if stage != "logo": return
	var c := Vector2(P.c[0], P.c[1]); var R: float = P.c[2]; var dawn := smoothstep(0.0, 1.0, t)
	_disc.draw_circle(c, R + 2.0, Color("2a130b").lerp(Look.EARTH, dawn))
	for i in _rings.size(): _stroke(_rings[i], ease_out((t - 0.9 - 0.05 * i) / 0.8), Color(Color("c4602f"), smoothstep(0.9, 1.3, t)))
	var up := ease_out((t - 0.15) / 1.7); _disc.draw_circle(Vector2(P.sun[0], P.sun[1] + (1.0 - up) * R * 1.05), P.sun[2], Color("d9682a").lerp(Color("e6a63a"), smoothstep(0.3, 1.0, up)), true, -1.0, true)
	_disc.draw_colored_polygon(_land, Look.INK)
	for i in _lines.size(): _stroke(_lines[i], ease_out((t - 1.2 - 0.12 * i) / 0.7), Look.EARTH)
	# he walks at his real pace, slows, and stops on the step that is the logo
	var left := maxf(3.35 - t, 0.0); var n := 60.0 * (left * left / 1.2 if left < 0.6 else left - 0.3); var many: int = P.frames; var k := posmod(many - 1 - roundi(n), many); var b := Rect2(P.lion[0] - n * P.step, P.lion[1], P.lion[2], P.lion[3])
	_disc.draw_texture_rect_region(_walk, b, Rect2((k % 8) * 470 + 1, int(k / 8.0) * 220 + 1, 468, 218), Look.INK)
func _stroke(q: PackedVector2Array, far: float, col: Color) -> void:
	if far <= 0.01: return
	var n := (q.size() - 1) * far; var o := q.slice(0, int(n) + 1); if n > int(n): o.append(q[int(n)].lerp(q[int(n) + 1], n - int(n)))
	if o.size() > 1: _disc.draw_polyline(o, col, P.wide, true)
func _draw_words() -> void:
	var r := _place(); _top.position = r.position; _top.scale = Vector2.ONE * r.size.x / 1000.0
	if stage != "logo": return
	var q := _words.get_width() / 1000.0
	for i in P.letters.size():
		var row: Array = P.rows[0 if i < 8 else 1]; var at: float = (2.55 + 0.075 * i) if i < 8 else (3.45 + 0.05 * (i - 8)); var k := ease_out((t - at) / 0.5); if k <= 0.0: continue
		var b := Rect2(P.letters[i][0] - 3.0, row[0] - 4.0, P.letters[i][1] - P.letters[i][0] + 6.0, row[1] + 8.0); _top.draw_texture_rect_region(_words, Rect2(b.position + Vector2(0, (1.0 - k) * 26.0), b.size), Rect2(b.position * q, b.size * q), Color(Look.INK, k))
	var w := ease_io((t - 3.5) / 0.6); var y: float = P.rows[1][0] + P.rows[1][1] * 0.5; var th: float = P.rows[1][1] * 0.16
	if w > 0.0: for s in P.rules: var inner: float = s[1] if s[0] < 500.0 else s[0]; var outer: float = s[0] if s[0] < 500.0 else s[1]; var e := lerpf(inner, outer, w); _top.draw_rect(Rect2(minf(inner, e), y - th * 0.5, absf(e - inner), th), Look.EARTH)
