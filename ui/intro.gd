class_name Intro extends CanvasLayer
## The start of the game. Two eyes open in the dark and GOMOBI PRODUCTIONS forms around them; the world is built while that stands still.
## Then the sun comes up in the logo, the lion walks into it, and the page is drawn aside to the menu. Any key goes straight to the menu.
signal shown                       # the first card stands: time for the slow work
const NIGHT := Color("120d09"); const T_CARD := 2.7; const T_LOGO := 5.6; const T_SLIDE := 0.95; const T_FADE := 0.35
static var seen := false
static func wanted() -> bool: var a := OS.get_cmdline_user_args(); return not seen and (a.is_empty() or "--intro" in a)
var part := 0.0                    # how much of the world is built: the red line shows it
var _shown_part := 0.0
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
	_shown_part = move_toward(_shown_part, part, dt * 1.6)
	match stage:
		"card":
			if was < 0.05 and t >= 0.05: _play(_snd, "intro_card")
			if t >= T_CARD or _skip: t = T_CARD; stage = "wait"; _done.call_deferred()
		"leave":
			if _shown_part < 1.0 and not _skip: t = 0.0
			if t > 1.0: stage = "slide" if _still else "logo"; t = 0.0; if stage == "logo": _play(_snd2, "intro_logo")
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
# ---------------------------------------------------------------- Gomobi Productions
func _draw_card() -> void:
	var v := _view(); var u := v.y / 900.0; var T := t if stage == "card" else T_CARD; if _still: T = T_CARD
	var out := 1.0; var lids := 1.0
	if stage == "leave": lids = 1.0 - smoothstep(0.12, 0.30, t); out = 1.0 - smoothstep(0.30, 0.75, t)
	var see := func(a: float, b: float) -> float: return smoothstep(a, b, T)
	var f := Look.font("head"); var sz := int(128 * u); var gap := 30.0 * u; var word := "GOMOBI"; var long := -gap; var base := v.y * 0.5 + 24.0 * u; var cap := sz * 0.68
	for ch in word: long += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + gap
	var x := (v.x - long) * 0.5; var i := 0; var blink := 1.0 - (smoothstep(1.02, 1.10, T) - smoothstep(1.12, 1.24, T)); var open := smoothstep(0.25, 0.75, T) * blink * lids
	for ch in word:
		var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x; var a: float = see.call(1.30 + 0.07 * i, 1.75 + 0.07 * i) * out; var up: float = (1.0 - ease_out((T - 1.30 - 0.07 * i) / 0.5)) * 14.0 * u
		_c.draw_string(f, Vector2(x, base + (up if ch != "O" else 0.0)), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(Look.PAPER, a))
		if ch == "O":                                  # a lion's eye: amber, round pupil, and a glow in the dark
			var at := Vector2(x + w * 0.5, base - cap * 0.5); var rx := sz * 0.128; var ry := sz * 0.172 * open
			if ry > 0.5:
				for k in 6: _c.draw_circle(at, rx * (1.3 + 0.55 * k), Color(Look.OCHRE, 0.030 * open * out * (1.0 - a * 0.7)))
				_oval(at, Vector2(rx, ry), Color("e0a033", out)); _oval(at, Vector2(rx * 0.82, ry * 0.82), Color("f0bd55", out * 0.55)); _oval(at, Vector2(rx * 0.52, minf(rx * 0.52, ry)), Color(NIGHT, out)); _c.draw_circle(at + Vector2(-rx * 0.28, -rx * 0.42) * Vector2(1, open), rx * 0.13 * open, Color(1, 0.97, 0.88, 0.85 * out))
		x += w + gap; i += 1
	var ln := ease_out((T - 1.75) / 0.6) * lerpf(0.10, 1.0, _shown_part) * long * 0.5; var y := base + 40.0 * u
	if ln > 1.0: _c.draw_line(Vector2(v.x * 0.5 - ln, y), Vector2(v.x * 0.5 + ln, y), Color(Look.EARTH, out), 4.0 * u)
	var f2 := Look.font("head", int(17 * u)); var s2 := int(34 * u); var tw := f2.get_string_size("PRODUCTIONS", HORIZONTAL_ALIGNMENT_LEFT, -1, s2).x - int(17 * u)
	_c.draw_string(f2, Vector2((v.x - tw) * 0.5, y + 56.0 * u), "PRODUCTIONS", HORIZONTAL_ALIGNMENT_LEFT, -1, s2, Color(Look.PAPER, 0.8 * see.call(2.0, 2.5) * out))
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
