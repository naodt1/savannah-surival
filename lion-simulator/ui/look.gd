class_name Look
## The hand of the game: a field naturalist's notebook. Paper, ink, red earth.
const PAPER := Color("e9dcbd"); const PAPER2 := Color("d9c79e"); const INK := Color("2a2016"); const FADED := Color("2a2016a6")
const EARTH := Color("a8431f"); const OCHRE := Color("c98a2b"); const LEAF := Color("66703a"); const RIVER := Color("3f6f7d"); const BLOOD := Color("93291f")
static var _f := {}
static func font(kind: String, space := 0) -> Font:
	var k := kind + str(space)
	if _f.has(k): return _f[k]
	var s := SystemFont.new(); s.antialiasing = TextServer.FONT_ANTIALIASING_GRAY; s.multichannel_signed_distance_field = false
	match kind:
		"head": s.font_names = ["Rockwell", "Superclarendon", "Roboto Slab", "American Typewriter", "Georgia"]; s.font_weight = 700
		"hand": s.font_names = ["Bradley Hand", "Noteworthy", "Segoe Print", "Comic Neue"]; s.font_weight = 700
		"ital": s.font_names = ["Baskerville", "Iowan Old Style", "Georgia", "DejaVu Serif"]; s.font_italic = true
		_: s.font_names = ["Baskerville", "Iowan Old Style", "Georgia", "DejaVu Serif"]; s.font_weight = 600 if kind == "bold" else 400
	var v := FontVariation.new(); v.base_font = s; v.spacing_glyph = space; _f[k] = v; return v
static func label(t: String, kind: String, size: int, col := INK, space := 0) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", font(kind, space)); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
static func paper(c := PAPER, pad := 14, edge := true) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = c; b.set_content_margin_all(pad); b.set_corner_radius_all(2); b.shadow_color = Color(0, 0, 0, 0.28); b.shadow_size = 7; b.shadow_offset = Vector2(0, 3)
	if edge: b.border_color = Color(INK, 0.35); b.set_border_width_all(1)
	return b
## A line of writing you can press: a red stroke is drawn under it when chosen.
static func button(t: String, size := 26, done := Callable()) -> Button:
	var b := Button.new(); b.text = t; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_override("font", font("head", 1)); b.add_theme_font_size_override("font_size", size)
	for s in ["normal", "disabled"]: var e := StyleBoxEmpty.new(); e.set_content_margin_all(6); b.add_theme_stylebox_override(s, e)
	for s in ["hover", "focus", "pressed"]: var e := StyleBoxEmpty.new(); e.set_content_margin_all(6); b.add_theme_stylebox_override(s, e)
	# the red stroke is drawn from left to right, as with a pen
	b.set_meta("ink", 0.0); b.draw.connect(func() -> void: var x: float = b.get_meta("ink"); if x > 0.01: b.draw_rect(Rect2(0, b.size.y - 3.0, b.size.x * x, 3.0), EARTH))
	var pen := func(to: float) -> void:
		if b.has_meta("pen"): (b.get_meta("pen") as Tween).kill()
		if not b.is_inside_tree(): return
		var w := func(x: float) -> void: b.set_meta("ink", x); b.queue_redraw()
		if not Options.v.motion: w.call(to); return
		var tw := b.create_tween(); b.set_meta("pen", tw); tw.tween_method(w, float(b.get_meta("ink")), to, 0.16 if to > 0.5 else 0.10).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	b.focus_entered.connect(pen.bind(1.0)); b.focus_exited.connect(pen.bind(0.0))
	b.add_theme_color_override("font_color", INK); b.add_theme_color_override("font_disabled_color", Color(INK, 0.35))
	for s in ["hover", "focus", "pressed", "hover_pressed"]: b.add_theme_color_override("font_%s_color" % s, EARTH)
	b.mouse_entered.connect(func() -> void: if not b.disabled: b.grab_focus())
	if done.is_valid(): b.pressed.connect(done)
	return b
