class_name Hud
extends CanvasLayer
## What you see while playing: a paw print for the body, a compass tape, the sun's path, and paper tags for what you can do.
var lion: Lion
var mate: Mate
var sister: Mate
var day: Daytime
var life: Life
var prides: Prides; var realm: Realm; var camp: Camp
var world: Savanna
var known := {}                   # places found so far
var _frame: Control; var _tape: Control; var _sun: Control; var _paw: ColorRect; var _toes: Control
var _doing: Label; var _she: Label; var _tags: HBoxContainer; var _shown := "?"; var _note: Label; var _note_box: PanelContainer; var _note_t := 0.0
var _grip: ProgressBar; var _place: Label; var _place_note: Label; var _place_t := 0.0; var _rep_more: Label; var _hide := 1.0
func _ready() -> void:
	_over = Control.new(); _over.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_over)
	_lions = _canvas(_draw_lions); _frame = _canvas(_draw_lock); _tape = _canvas(_draw_tape); _sun = _canvas(_draw_sun)
	_paw = ColorRect.new(); _paw.size = Vector2(172, 172); _paw.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://ui/paw.gdshader"); _paw.material = m; add_child(_paw); _paw.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, 24)
	for c in [["c0", Look.BLOOD.lightened(0.08)], ["c1", Color("4f93a6")], ["c2", Look.OCHRE], ["c3", Color("83914b")], ["c4", Color("c9683a")]]: m.set_shader_parameter(c[0], c[1])
	_toes = _canvas(_draw_toes)
	_mini = ColorRect.new(); _mini.size = Vector2(WIDE, WIDE); _mini.mouse_filter = Control.MOUSE_FILTER_IGNORE; var mm := ShaderMaterial.new(); mm.shader = load("res://ui/chart.gdshader"); _mini.material = mm; add_child(_mini); _mini.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 24)
	mm.set_shader_parameter("mini", true); mm.set_shader_parameter("span", 2.0 * FAR / Savanna.SIZE); mm.set_shader_parameter("land", world.map_height); mm.set_shader_parameter("paint", world.map_paint); mm.set_shader_parameter("pools", Savanna.pools_now()); _dots = _canvas(_draw_mini)
	var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 0); add_child(col); col.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 30); col.grow_vertical = Control.GROW_DIRECTION_BEGIN; col.position.x += 180
	_doing = _text("", 18, col); _she = _text("ital", 18, col)
	var mid := VBoxContainer.new(); mid.add_theme_constant_override("separation", 12); mid.alignment = BoxContainer.ALIGNMENT_END; add_child(mid); mid.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 54); mid.grow_horizontal = Control.GROW_DIRECTION_BOTH; mid.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sub_box = PanelContainer.new(); var dark := StyleBoxFlat.new(); dark.bg_color = Color(Look.INK, 0.66); dark.set_corner_radius_all(4); dark.set_content_margin_all(8); dark.content_margin_left = 18; dark.content_margin_right = 18; _sub_box.add_theme_stylebox_override("panel", dark); _sub_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; mid.add_child(_sub_box); _sub = Look.label("", "ital", 23, Look.PAPER); _sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _sub_box.add_child(_sub); _sub_box.visible = false
	_note_box = PanelContainer.new(); _note_box.add_theme_stylebox_override("panel", Look.paper(Look.PAPER, 12)); _note_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; mid.add_child(_note_box); _note = Look.label("", "ital", 23); _note_box.add_child(_note); _note_box.modulate.a = 0.0
	_grip = ProgressBar.new(); _grip.show_percentage = false; _grip.max_value = 1.0; _grip.step = 0.001; _grip.custom_minimum_size = Vector2(280, 9); _grip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; var bg := StyleBoxFlat.new(); bg.bg_color = Color(Look.INK, 0.6); var fg := StyleBoxFlat.new(); fg.bg_color = Look.PAPER; _grip.add_theme_stylebox_override("background", bg); _grip.add_theme_stylebox_override("fill", fg); mid.add_child(_grip)
	_tags = HBoxContainer.new(); _tags.alignment = BoxContainer.ALIGNMENT_CENTER; _tags.add_theme_constant_override("separation", 14); _tags.custom_minimum_size.y = 42; mid.add_child(_tags)
	var top := VBoxContainer.new(); top.add_theme_constant_override("separation", 2); add_child(top); top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 150); top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_place = _text("head", 46, top, 8); _place_note = _text("ital", 24, top); for l in [_place, _place_note]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.modulate.a = 0.0
	_make_seal(); _help = _canvas(_draw_help)
	_rate = _text("", 18, self); _rate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 26); _rate.grow_horizontal = Control.GROW_DIRECTION_BEGIN; fresh()
	_eyes_box = PanelContainer.new(); add_child(_eyes_box); _eyes_row = HBoxContainer.new(); _eyes_row.add_theme_constant_override("separation", 10); _eyes_box.add_child(_eyes_row); _eyes_box.modulate.a = 0.0
	if mate: mate.note.connect(say)
	if sister: sister.note.connect(say)
	if life: life.note.connect(say)
	if realm: realm.note.connect(say)
	if prides: prides.note.connect(say); prides.ground.connect(announce)
	lion.hunt.event.connect(say)
# ---------------------------------------------------------------- a paw over each of the family
var _over: Control; var _paws: Array[ColorRect] = []; var _names: Array[Label] = []
const SHADES := [[Color("6fae4a"), Color("eba62f"), Color("dc3b26")], [Color("3a86d4"), Color("f2dc4e"), Color("c2410c")]]      # the second is for eyes that mix up red and green
static func state_colour(x: float) -> Color:
	var s: Array = SHADES[Options.v.colours]; var GOOD: Color = s[0]; var FAIR: Color = s[1]; var POOR: Color = s[2]; return POOR.lerp(FAIR, smoothstep(0.15, 0.32, x)) if x < 0.32 else FAIR.lerp(GOOD, smoothstep(0.38, 0.55, x))
## On another pride's land: a violet face over each of its lions, seen through hills and grass. A mane for a male. Close by, the paw takes over and shows how strong it is.
const FOE := Color("b487dd")
var _lions: Control
func _draw_lions() -> void:
	var c := get_viewport().get_camera_3d(); if c == null or prides == null: return
	var used: Array[Vector2] = []; var full := _view()
	for q in prides.shown():
		var at: Vector3 = q.at + Vector3.UP * 1.9; if c.is_position_behind(at): continue
		var far := c.global_position.distance_to(at); var a := smoothstep(44.0, 58.0, far) if q.body else 1.0; if a < 0.02: continue
		var px := lerpf(40.0, 27.0, smoothstep(50.0, 260.0, far)) * (1.0 if q.male else 0.82); var p := c.unproject_position(at) - Vector2(0, px * 0.6); if not Rect2(Vector2.ZERO, full).grow(-10.0).has_point(p): continue
		for n in 8: if used.any(func(u: Vector2) -> bool: return u.distance_to(p) < px * 0.92): p.x += px * (n + 1) * (1.0 if n % 2 else -1.0)      # side by side, not on top of each other
		used.append(p); var col := FOE; col.a = a; Icons.draw(_lions, "rival" if q.male else "cub", p, px, col, 0.7)
func _draw_family() -> void:
	var all: Array[Lion] = []; var c := get_viewport().get_camera_3d()
	for q in [mate, sister]: if q and not q.gone: all.append(q.me)
	if life: for q in life.cubs: all.append(q.me)
	if realm: for q in realm.brothers(): all.append(q.me)
	if not Options.v.paws: all.clear()
	var ally := all.size(); if prides and prides._near and (prides.hostile() or prides.fight_t > 0.0 or prides._near == prides._inside and not prides._near.yours): for b in prides._near.bodies: if b.me.health > 0.0: all.append(b.me)
	while _paws.size() < all.size():
		var r := ColorRect.new(); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://ui/paw.gdshader"); r.material = m; _over.add_child(r); _paws.append(r); _names.append(_text("bold", 18, _over))
		for k in [["c0", Look.BLOOD.lightened(0.08)], ["c1", Color("4f93a6")], ["c2", Look.OCHRE], ["c3", Color("83914b")]]: m.set_shader_parameter(k[0], k[1])
	var taken: Array[Rect2] = []
	for i in _paws.size():
		var r := _paws[i]; r.visible = false; var tag := _names[i]; tag.visible = false
		if i >= all.size() or c == null: continue
		var l := all[i]; var at := l.global_position + Vector3.UP * (1.42 if l.rig.lie < 0.5 else 0.95) * l.size
		if c.is_position_behind(at): continue
		var worst := minf(minf(l.hunt.food, l.hunt.water), l.health); var fear: bool = l.cub and is_instance_valid(l.mind) and l.mind.threat > 0.0; if fear: worst = 0.0
		var far := c.global_position.distance_to(at); var reach := 320.0 if fear else 170.0 if worst < 0.25 else 60.0; var a := 1.0 - smoothstep(reach * 0.7, reach, far)
		if a <= 0.01: continue
		var sz := lerpf(74.0, 40.0, smoothstep(4.0, 30.0, far)) * (0.82 if l.cub else 1.0); r.visible = true; r.modulate.a = a * (0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.012) if fear else 1.0); r.size = Vector2(sz, sz); r.position = c.unproject_position(at) - Vector2(sz * 0.5, sz)
		var m := r.material as ShaderMaterial; var foe := i >= ally      # a rival: a dark violet print that empties as he weakens
		var cs := [Color("7d4fa8"), Color("7d4fa8"), Color("7d4fa8"), Color("7d4fa8")] if foe else [Look.BLOOD.lightened(0.08), Color("4f93a6"), Look.OCHRE, Color("83914b")]
		for k in 4: m.set_shader_parameter("c%d" % k, cs[k])
		m.set_shader_parameter("toes", Vector4.ONE * l.health if foe else Vector4(l.hunt.food, l.hunt.water, l.stamina, l.health)); m.set_shader_parameter("body", l.health if foe else 1.0); m.set_shader_parameter("c4", Color("7d4fa8") if foe else state_colour(worst))
		taken.append(Rect2(r.position + Vector2(sz * 0.15, sz * 0.2), Vector2(sz * 0.7, sz * 0.7)))
		if foe or not Options.v.names: continue
		var called: String = l.mind.called if l.cub and is_instance_valid(l.mind) else l.get_meta("called", ""); if called == "": continue
		if tag.text != called: tag.text = called
		tag.reset_size(); tag.scale = Vector2.ONE * lerpf(1.0, 0.78, smoothstep(8.0, 40.0, far)); tag.modulate.a = a
		var box := Rect2(r.position + Vector2(sz * 0.98, sz * 0.62 - tag.size.y * tag.scale.y * 0.5), tag.size * tag.scale)
		for n in 6:                                        # close together: write one name under the other
			var hit := taken.filter(func(q: Rect2) -> bool: return q.intersects(box)); if hit.is_empty(): break
			box.position.y = hit[0].end.y
		taken.append(box); tag.position = box.position; tag.visible = true
# ---------------------------------------------------------------- Heshima, and a card for each new badge
var honour_: Heshima; var _rep_t := 0.0; var _rep_new := ""; var _cards: Array = []; var _card: PanelContainer; var _card_t := 0.0
func honour(h: Heshima) -> void:
	honour_ = h; h.gained.connect(func(n: int, why: String) -> void: _rep_new = "%+d  %s" % [n, why]; _rep_t = 5.0; if n > 0: _beat = 1.0)
	h.badge.connect(func(b: Array) -> void: _cards.append(b)); h.rose.connect(func(t: String) -> void: announce(t, "Your name is worth more in this land"))
func _honours(dt: float) -> void:
	if honour_ == null: return
	_rep_t -= dt; _turn_seal(dt)
	if _card == null and _cards.size() and not life.leaping: _show_card(_cards.pop_front())
	if _card:
		_card_t += dt; var x := smoothstep(0.0, 0.45, _card_t) * (1.0 - smoothstep(6.0, 6.5, _card_t)); _card.modulate.a = x; _card.position = Vector2(_view().x - 24.0 - _card.size.x + (1.0 - x) * 60.0, maxf(172.0, _help_y + 40.0))
		if _card_t > 6.6: _card.queue_free(); _card = null
func _show_card(b: Array) -> void:
	_card = PanelContainer.new(); _card.mouse_filter = Control.MOUSE_FILTER_IGNORE; _card.add_theme_stylebox_override("panel", Look.paper(Look.PAPER, 14)); _card.modulate.a = 0.0; _card_t = 0.0; add_child(_card)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 14); _card.add_child(row); row.add_child(medal(b[3], 62.0, true))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", -1); v.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_child(v); v.add_child(Look.label("New badge", "ital", 17, Look.EARTH)); v.add_child(Look.label(b[1], "head", 23)); v.add_child(Look.label("+%d Heshima" % b[4], "", 17)); _card.reset_size()
	if _chime == null: _chime = AudioStreamPlayer.new(); add_child(_chime); _chime.stream = load("res://audio/badge.wav"); _chime.bus = "Sounds"; _chime.volume_db = -8.0
	_chime.play()
var _chime: AudioStreamPlayer
## A round badge with its drawing; pale while it still has to be earned.
static func medal(ic: String, px: float, got: bool) -> Control:
	var c := Control.new(); c.custom_minimum_size = Vector2(px, px); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var o := Vector2(px, px) * 0.5; var r := px * 0.5 - 1.0
		if got:
			c.draw_circle(o + Vector2(0, 2), r, Color(0, 0, 0, 0.22)); c.draw_circle(o, r, Color("8c5a1e")); c.draw_circle(o, r * 0.93, Look.OCHRE)
			for i in 28: var a := TAU * i / 28.0; c.draw_line(o + Vector2.from_angle(a) * r * 0.80, o + Vector2.from_angle(a) * r * 0.90, Color("8c5a1e", 0.8), 1.5, true)
			c.draw_circle(o, r * 0.74, Color("f0cf83")); Icons.draw(c, ic, o, px * 0.46, Look.INK)
		else: c.draw_circle(o, r * 0.93, Color(Look.INK, 0.06)); c.draw_arc(o, r * 0.93, 0.0, TAU, 48, Color(Look.INK, 0.28), 1.5, true); Icons.draw(c, ic, o, px * 0.42, Color(Look.INK, 0.30)))
	return c
# ---------------------------------------------------------------- top left: his seal. Name and age round the edge, Heshima in the middle, and a groove that fills until the next title
const SEAL := 196.0
var _seal: Control; var _disc: ColorRect; var _face: Control; var _beat := 0.0; var _sum := -1.0; var _fill := 0.0; var _step := -1; var _seal_was := ""
const MANE := '<path fill="#5a2413" d="M32.0 1.5L36.2 8.4L42.5 3.6L44.1 11.7L51.6 9.6L50.4 17.7L58.1 18.7L54.2 25.8L61.0 29.6L54.9 34.8L60.0 41.0L52.6 43.4L55.3 51.2L47.5 50.6L47.3 58.9L40.3 55.3L37.4 63.0L32.0 57.0L26.6 63.0L23.7 55.3L16.7 58.9L16.5 50.6L8.7 51.2L11.4 43.4L4.0 41.0L9.1 34.8L3.0 29.6L9.8 25.8L5.9 18.7L13.6 17.7L12.4 9.6L19.9 11.7L21.5 3.6L27.8 8.4z"/><path fill="#a8431f" d="M34.3 6.6L37.7 11.9L43.4 9.7L44.5 16.1L50.6 16.5L49.1 22.8L54.5 25.8L50.8 30.9L54.5 36.0L49.2 39.0L50.7 45.3L44.6 45.8L43.6 52.2L37.9 50.0L34.5 55.4L30.1 50.9L25.0 54.3L22.7 48.4L16.7 49.3L16.8 42.8L11.0 41.1L13.6 35.3L9.0 31.1L13.6 26.9L10.9 21.1L16.7 19.3L16.5 12.9L22.5 13.7L24.8 7.7L29.9 11.1z"/>'
const HEAD := '<circle cx="17.5" cy="16" r="6.3" fill="#c98a2b" stroke="#2a2016" stroke-width="1.6"/><circle cx="46.5" cy="16" r="6.3" fill="#c98a2b" stroke="#2a2016" stroke-width="1.6"/><path fill="#dfae5c" stroke="#2a2016" stroke-width="1.6" d="M18 23C22 13.5 42 13.5 46 23C49 31 45 38 42.5 44C39 53 25 53 21.5 44C19 38 15 31 18 23z"/><path fill="#f3e2bb" d="M32 41C27 38 23.5 41 24 45C25 51 39 51 40 45C40.5 41 37 38 32 41z"/><path fill="#2a2016" d="M26 35.5h12l-4 5.5h-4zM20.5 26.5l8.5 3.200-6.5 1.800zM43.5 26.5l-8.5 3.200 6.5 1.800z"/><path fill="none" stroke="#2a2016" stroke-width="1.7" stroke-linecap="round" d="M32 41v4M32 45c-2 2.6-5 2.4-6 1M32 45c2 2.6 5 2.4 6 1"/>'
var _heads := {}
## A lion's head in ink and earth; a lioness has no mane.
func _head(male: bool) -> Texture2D:
	if not _heads.has(male): var i := Image.new(); i.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="%s">%s</svg>' % ["0 0 64 64" if male else "7 7 50 50", (MANE if male else "") + HEAD], 2.5); i.generate_mipmaps(); _heads[male] = ImageTexture.create_from_image(i)
	return _heads[male]
func _make_seal() -> void:
	_seal = Control.new(); _seal.mouse_filter = Control.MOUSE_FILTER_IGNORE; _seal.position = Vector2(22, 18); _seal.size = Vector2(SEAL, SEAL); _seal.pivot_offset = _seal.size * 0.5; add_child(_seal)
	_disc = ColorRect.new(); _disc.mouse_filter = Control.MOUSE_FILTER_IGNORE; _disc.size = _seal.size; var m := ShaderMaterial.new(); m.shader = load("res://ui/medal.gdshader"); m.set_shader_parameter("earth", Look.EARTH); m.set_shader_parameter("ochre", Look.OCHRE.lightened(0.15)); _disc.material = m; _seal.add_child(_disc)
	_face = Control.new(); _face.mouse_filter = Control.MOUSE_FILTER_IGNORE; _face.size = _seal.size; _face.draw.connect(_draw_seal); _seal.add_child(_face)
	_rep_more = _text("bold", 20, self); _rep_more.add_theme_color_override("font_color", Color("f0c070")); _rep_more.modulate.a = 0.0
static func age_text(y: float) -> String:
	var n := int(y) if y >= 1.0 else maxi(int(y * 12.0), 1); return "%d %s%s" % [n, "year" if y >= 1.0 else "month", "" if n == 1 else "s"]
## How far from one title to the next. The last title has nothing above it: full.
func _part(r: int) -> float: return 1.0 if r >= Heshima.RANKS.size() - 1 else clampf(inverse_lerp(Heshima.RANKS[r][0], Heshima.RANKS[r + 1][0], honour_.total), 0.0, 1.0)
func _turn_seal(dt: float) -> void:
	var r := honour_.rank(); var m := _disc.material as ShaderMaterial; _beat = maxf(_beat - dt * 0.9, 0.0)
	if _step < 0 or r < _step or _rep_t <= 0.0: _step = r; _sum = honour_.points; _fill = _part(r)      # another life, or a loaded one: no show
	var to := _part(r) if r == _step else 1.0      # a new title: first round to the end, then from the start
	_sum = move_toward(lerpf(_sum, honour_.points, 1.0 - exp(-4.0 * dt)), honour_.points, dt * 4.0); if _beat < 0.75: _fill = move_toward(lerpf(_fill, to, 1.0 - exp(-3.0 * dt)), to, dt * 0.05)
	if r > _step and _fill > 0.995: _step += 1; _fill = 0.0; _beat = 1.0
	m.set_shader_parameter("full", _fill); m.set_shader_parameter("goal", to); m.set_shader_parameter("glow", _beat * _beat)
	var up := 1.0 - _beat; _seal.scale = Vector2.ONE * (1.0 + (0.07 * exp(-5.0 * up) * sin(minf(up * 9.0, PI * 2.0)) if Options.v.motion and _beat > 0.0 else 0.0))
	var now := "%d %d %d %s %.0f" % [roundi(_sum), _step, int(life.age * 12.0) if life else 0, life.his_name if life else "", _beat * 200.0]; if now != _seal_was: _seal_was = now; _face.queue_redraw()
	if _rep_more.text != _rep_new: _rep_more.text = _rep_new; _rep_more.reset_size()
	_rep_more.modulate.a = smoothstep(0.0, 0.6, _rep_t) * smoothstep(5.0, 4.7, _rep_t); _rep_more.position = Vector2(maxf(_seal.position.x + (SEAL - _rep_more.size.x) * 0.5, 26.0), _seal.position.y + SEAL + 15.0 + 10.0 * smoothstep(4.5, 5.0, _rep_t))
func _draw_seal() -> void:
	var o := Vector2(SEAL, SEAL) * 0.5; var R := o.x; var c := _face; var ink := Look.INK
	if _beat > 0.0 and Options.v.motion: c.draw_arc(o, R + 3.0 + 20.0 * (1.0 - _beat), 0.0, TAU, 72, Color(0.96, 0.78, 0.42, 0.75 * _beat * _beat), 1.0 + 4.0 * _beat, true)
	c.draw_arc(o, R * 0.535, 0.0, TAU, 72, Color(ink, 0.55), 1.2, true); c.draw_arc(o, R * 0.505, 0.0, TAU, 72, Color(ink, 0.22), 1.0, true)
	for i in 41: var a := lerpf(0.5, TAU - 0.5, i / 40.0) + PI * 0.5; var v := Vector2.from_angle(a); c.draw_line(o + v * R * (0.715 if i % 10 == 0 else 0.735), o + v * R * 0.758, Color(ink, 0.6 if i % 10 == 0 else 0.35), 1.4 if i % 10 == 0 else 1.0, true)
	if life: var top := _round(c, "head", 18, life.his_name.to_upper(), o, R * 0.572, 1.0, ink, 2.0); var low := _round(c, "bold", 18, age_text(life.age), o, R * 0.685, -1.0, Look.EARTH.darkened(0.25), 0.8); for s in [-1.0, 1.0]: c.draw_circle(o + Vector2.from_angle(PI * 0.5 + s * (low * 0.5 + PI - top * 0.5) * 0.5) * R * 0.625, 1.9, Color(Look.EARTH, 0.85), true, -1.0, true)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; c.draw_texture_rect(_head(life == null or life.male), Rect2(o + Vector2(-21, -49), Vector2(42, 42)), false)
	var n := str(roundi(_sum)); var big := 34 if n.length() < 4 else 31 if n.length() < 5 else 25; _centred(c, "head", big, n, o + Vector2(0, 18), ink.lerp(Look.EARTH, _beat), false); _centred(c, "ital", 17, "Heshima", o + Vector2(0, 35), Color(ink, 0.85), false)
	# the title on a ribbon, laid over the open end of the groove
	var t: String = Heshima.RANKS[maxi(_step, 0)][1]; var f := Look.font("head"); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.5 + 13.0; var y := o.y + R * 0.89; var h := 13.0; var red := Look.EARTH.lerp(Look.OCHRE, _beat * 0.5)
	for s: float in [-1.0, 1.0]:
		var e := o.x + s * w; c.draw_colored_polygon(PackedVector2Array([Vector2(e - s * 9.0, y - h + 6.0), Vector2(e + s * 13.0, y - h + 6.0), Vector2(e + s * 7.0, y + 5.0), Vector2(e + s * 13.0, y + h + 4.0), Vector2(e - s * 9.0, y + h + 4.0)]), red.darkened(0.32)); c.draw_colored_polygon(PackedVector2Array([Vector2(e, y + h), Vector2(e - s * 9.0, y + h), Vector2(e - s * 9.0, y + h + 4.0)]), red.darkened(0.6))
	c.draw_rect(Rect2(o.x - w, y - h + 2.0, w * 2.0, h * 2.0), Color(0, 0, 0, 0.22)); c.draw_rect(Rect2(o.x - w, y - h, w * 2.0, h * 2.0), red); for s: float in [-1.0, 1.0]: c.draw_line(Vector2(o.x - w + 3.0, y + s * (h - 3.0)), Vector2(o.x + w - 3.0, y + s * (h - 3.0)), Color(Look.PAPER, 0.45), 1.0, true)
	_centred(c, "head", 16, t, Vector2(o.x, y + 5.5), Color("f6ecd4"), false)
func _long(f: Font, sz: int, t: String, gap: float) -> float:
	var x := -gap; for ch in t: x += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + gap
	return x
## Writing bent round a circle, over the top (1) or along the bottom (-1), smaller if it would run too far. Returns the angle it takes.
func _round(c: Control, kind: String, sz: int, t: String, o: Vector2, r: float, side: float, col: Color, gap := 0.0) -> float:
	var f := Look.font(kind)
	while _long(f, sz, t, gap) / r > 3.7 and sz > 11: sz -= 1; gap = maxf(gap - 0.3, 0.0)
	while _long(f, sz, t, gap) / r > 3.7 and t.length() > 3: t = t.left(-2) + "."
	var all := _long(f, sz, t, gap); var at := -all * 0.5
	for ch in t:
		var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x; var a := (at + w * 0.5) / r * side - PI * 0.5 * side; c.draw_set_transform(o + Vector2.from_angle(a) * r, a + PI * 0.5 * side); c.draw_string(f, Vector2(-w * 0.5, 0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col); at += w + gap
	c.draw_set_transform(Vector2.ZERO); return all / r
# ---------------------------------------------------------------- top right, under the clock: the keys. Folded away to one small sign until it is asked for
const ROW := 27.0
var _help: Control; var _help_on := false; var _help_x := 0.0; var _help_y := 122.0; var _help_key := KEY_I; var _help_rows: Array = []; var _help_was := ""; var _shade: GradientTexture2D
## A key that nothing else uses, also after the player has changed his keys.
func _pick_key() -> void:
	var used := {}; for q in Options.KEYS: used[Options.code(q[0])] = true; for k in q[2]: used[k] = true
	for k: Key in [KEY_I, KEY_Y, KEY_1, KEY_2, KEY_3]: if not used.has(k): _help_key = k; break
	_help_was = ""
func _help_cap() -> String: var k := DisplayServer.keyboard_get_label_from_physical(_help_key) if DisplayServer.get_name() != "headless" else KEY_NONE; return OS.get_keycode_string(k if k != KEY_NONE else _help_key)
func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey; if k == null or not k.pressed or k.echo or k.physical_keycode != _help_key or k.meta_pressed or k.alt_pressed or not visible or life == null or life.over: return
	_help_on = not _help_on; get_viewport().set_input_as_handled()
## Only what makes sense at this moment: [key, what it does, how much it matters when there is little room].
func _orders() -> Array:
	var M := get_parent(); var a := []; var key := func(k: String, t: String, worth: int) -> void: a.append([Options.key(k), t, worth])
	var with: Array = [mate, sister].filter(func(q: Mate) -> bool: return q != null and not q.gone); var kids := life.cubs.filter(func(c: Cub) -> bool: return c.age >= Cub.DEN_AGE)
	key.call("sprint", "run", 5); key.call("stalk", "stalk low", 8); key.call("lock", "choose an animal", 9); key.call("attack", "attack, eat, drink", 10); key.call("roar", "roar", 4)
	if with.size():
		var wait := with.any(func(q: Mate) -> bool: return q.mode == Mate.STAY); var who: String = with[0].me.get_meta("called", "she") if with.size() == 1 else "lionesses"
		key.call("ask", "hunt together", 7); key.call("stay", who + (" follow" if wait else " wait") + ("s" if with.size() == 1 else ""), 3)
	if kids.size(): key.call("cubs", "cubs hide" if kids.any(func(c: Cub) -> bool: return c.order == Cub.WITH_HIM) else "cubs come along", 3)
	if with.size() or life.cubs.size(): key.call("family", "call the family", 2)
	key.call("rest", "stand up" if lion.pose == 2 else "lie down" if lion.pose == 1 else "sit, lie down", 1); key.call("map", "map, set a goal", 6); key.call("drone", "back to %s" % life.his_name if M.drone else "fly the drone", 0)
	if honour_ and honour_.can_skip(): key.call("later", "next season, %d Heshima" % Heshima.SKIP, 1)
	key.call("help", "all keys", 11); return a
func _unfold(dt: float) -> void:
	if life == null: return
	var to := 1.0 if _help_on and _card == null and not life.leaping else 0.0      # it makes room for a new badge
	_help_x = move_toward(_help_x, to, dt * 4.0) if Options.v.motion else to; _help_y = 122.0 + (_eyes_box.size.y + 10.0) * _eyes_box.modulate.a
	if _help_x > 0.0 and (Engine.get_process_frames() % 12 == 0 or _help_rows.is_empty()):
		_help_rows = _orders(); var fits := maxi(int((_view().y - (WIDE + 40.0 if Options.v.mini else 30.0) - _help_y - 34.0) / ROW), 3)
		while _help_rows.size() > fits: var least: Array = _help_rows.reduce(func(p: Array, q: Array) -> Array: return q if q[2] < p[2] else p); _help_rows.erase(least)
	var now := "%s %.3f %.1f %s %s" % [_help_rows, _help_x, _help_y, _view(), Options.v.prompts]; if now != _help_was: _help_was = now; _help.queue_redraw()
func _draw_help() -> void:
	if life == null or not Options.v.prompts and _help_x <= 0.0: return
	var right := _view().x - 26.0; var y := _help_y + 13.0; var x := smoothstep(0.0, 1.0, _help_x); var n := _help_rows.size()
	if x > 0.0:
		if _shade == null: _shade = GradientTexture2D.new(); _shade.fill = GradientTexture2D.FILL_RADIAL; _shade.fill_from = Vector2(0.5, 0.5); _shade.fill_to = Vector2(1.0, 0.5); var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0]); g.colors = PackedColorArray([Color(0.07, 0.05, 0.03, 0.66), Color(0.07, 0.05, 0.03, 0.55), Color(0.07, 0.05, 0.03, 0.2), Color(0.07, 0.05, 0.03, 0.0)]); _shade.gradient = g
		_help.draw_texture_rect(_shade, Rect2(_view().x - 350.0, _help_y - 70.0 - n * 4.0, 700.0, (n * ROW * 1.3 + 190.0) * lerpf(0.4, 1.0, x)), false, Color(1, 1, 1, x))
	var cap := _help_cap(); var wide := _cap_wide(cap); for q in _help_rows: wide = maxf(wide, lerpf(wide, _cap_wide(q[0]), x))
	_key_row(cap, "Controls" if _help_x < 0.5 else "Close", right - wide, y, lerpf(0.85, 1.0, x))
	for i in n: var a := clampf(x * (1.0 + n * 0.12) - i * 0.12, 0.0, 1.0); if a > 0.0: _key_row(_help_rows[i][0], _help_rows[i][1], right - wide + 14.0 * (1.0 - a), y + 34.0 + i * ROW, a)
## One small paper key, and to the left of it what it does.
func _cap_wide(cap: String) -> float: return maxf(Look.font("head").get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14.0, 24.0)
func _key_row(cap: String, t: String, x: float, y: float, a: float) -> void:
	var f := Look.font("head"); var w := _cap_wide(cap); var tw := f.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x; var r := Rect2(x, y - 11.0, w, 21.0)
	for q: Array in [[Rect2(r.position + Vector2(0, 3), r.size), Color(0, 0, 0, 0.35)], [Rect2(r.position + Vector2(0, 2), r.size), Look.PAPER2.darkened(0.42)], [r, Look.PAPER]]: var b := StyleBoxFlat.new(); b.bg_color = Color(q[1], q[1].a * a); b.set_corner_radius_all(4); _help.draw_style_box(b, q[0])
	_help.draw_string(f, Vector2(r.position.x + (w - tw) * 0.5, y + 5.0), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Look.INK, a))
	var g := Look.font(""); var at := Vector2(r.position.x - 10.0 - g.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x, y + 6.0); _help.draw_string_outline(g, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 5, Color(0, 0, 0, 0.72 * a)); _help.draw_string(g, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.965, 0.925, 0.83, a))
# ---------------------------------------------------------------- where he wants to go, set on the map
var goal := Vector2.INF; var goal_name := ""
func _goal(here: Vector2) -> void:
	if not goal.is_finite() or here.distance_to(goal) > 14.0: return
	say("You have arrived" if goal_name == "" else "You have reached %s" % goal_name); goal = Vector2.INF; goal_name = ""
## After a change of settings.
func fresh() -> void: _shown = "?"; _pick_key(); _tape.visible = Options.v.compass; _tags.modulate.a = 1.0 if Options.v.prompts else 0.0; _rate.visible = Options.v.rate; _mini.visible = Options.v.mini; _dots.visible = Options.v.mini; _rate.offset_bottom = -26.0 - (WIDE + 14.0 if Options.v.mini else 0.0); _rate.offset_top = _rate.offset_bottom - 24.0
var _rate: Label
const CAPS := {"E": "attack", "G": "carry", "R": "roar", "B": "court", "L": "mark", "Shift": "sprint"}
func _canvas(f: Callable) -> Control:
	var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.set_anchors_preset(Control.PRESET_FULL_RECT); c.draw.connect(f); add_child(c); return c
func _text(kind: String, sz: int, p: Node, space := 0) -> Label:
	var l := Look.label("", kind, sz, Color("f6ecd4"), space); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75)); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_outline_size", 5); p.add_child(l); return l
## What somebody close by says in Swahili, in English.
var _sub: Label; var _sub_box: PanelContainer; var _sub_t := 0.0
func speech(line: String, secs: float, far: float) -> void:
	if not Options.v.subs or far > 85.0 or not Words.EN.has(line): _sub_t = minf(_sub_t, 0.2); return
	var t: String = Words.EN[line]; if t.length() > 64: var k := t.rfind(" ", int(t.length() * 0.56)); t = t.left(k) + "\n" + t.substr(k + 1)
	_sub.text = t; _sub_t = secs + 0.7; _sub_box.visible = true; _sub_box.reset_size()
func say(t: String) -> void: if life == null or not life.leaping: _note.text = Options.words(t); _note_t = 4.5; _note_box.reset_size()
var _queue: Array = []            # two at once: one after the other
func _next_up() -> void:
	var q: Array = _queue.pop_front(); if str(q[0]).ends_with(" pride") and (prides == null or prides._inside == null or prides._inside.name != q[0]): return      # already left that land
	announce(q[0], q[1])
func announce(t: String, sub: String) -> void:
	if _place_t > 1.0:
		if _queue.size() < 2 and _place.text != t.to_upper(): _queue.append([t, sub])
		return
	_place.text = t.to_upper(); _place_note.text = sub; _place_t = 6.0
func _view() -> Vector2: return get_viewport().get_visible_rect().size

# ---------------------------------------------------------------- the locked animal
func _draw_lock() -> void:
	var m := lion.lock; var c := get_viewport().get_camera_3d()
	if m == null or not is_instance_valid(m) or lion.hunt.state in [Hunt.HOLD, Hunt.FINISH] or c == null: return
	var h := m.rig.back_height * (0.35 if m.down() else 0.62); var at := m.position + Vector3.UP * h
	if c.is_position_behind(at): return
	var p := c.unproject_position(at); var r := clampf(absf(c.unproject_position(at + c.global_basis.y * m.rig.back_height * 0.85).y - p.y), 13.0, 170.0); var gap := m.position.distance_to(lion.position)
	var hot := lion.hunt.prompt.contains("pounce") or lion.hunt.prompt.contains("leap") or lion.hunt.prompt.ends_with("eat"); var col := Color(1.0, 0.62, 0.25) if hot else Color(1, 0.97, 0.9, 0.9); var l := r * 0.42; var w := r * 1.25
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var k := p + Vector2(sx * w, sy * r); var q := PackedVector2Array([k - Vector2(0, sy * l), k - Vector2(sx * 3, sy * 3), k - Vector2(sx * l, 0)]); _frame.draw_polyline(q, Color(0, 0, 0, 0.45), 5.0); _frame.draw_polyline(q, col, 2.5)
	var t := "%s  %d m" % [m.title(), roundi(gap)]
	if m.down(): t += "   meat %d%%" % roundi(100.0 * m.meat / float(m.k.meat))
	elif m.fit * (1.0 - 0.12 * Weather.lean) < 0.91: t += "   slow one"
	elif m.fit > 0.98: t += "   fast one"
	_centred(_frame, "bold", 18, t, p + Vector2(0, -r - 10.0), col)
func _centred(c: Control, kind: String, sz: int, t: String, at: Vector2, col: Color, outline := true) -> void:
	var f := Look.font(kind); var o := at - Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x * 0.5, 0)
	if outline: c.draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 5, Color(0, 0, 0, 0.55 * col.a))
	c.draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

# ---------------------------------------------------------------- the compass tape
func _bearing(to: Vector2) -> float: var v := to - Vector2(lion.position.x, lion.position.z); return atan2(v.x, -v.y)
func _draw_tape() -> void:
	var c := get_viewport().get_camera_3d(); if c == null: return
	var f := -c.global_basis.z; var face := atan2(f.x, -f.z); var mid := Vector2(_view().x * 0.5, 34); var w := 330.0; var cream := Color("f6ecd4")
	_tape.draw_line(mid + Vector2(-w, 14), mid + Vector2(w, 14), Color(0, 0, 0, 0.4), 3.0); _tape.draw_line(mid + Vector2(-w, 14), mid + Vector2(w, 14), Color(cream, 0.7), 1.0)
	for i in 24:
		var d := angle_difference(face, i * TAU / 24.0); if absf(d) > 1.35: continue
		var x := d / 1.35 * w; var a := 1.0 - pow(absf(d) / 1.35, 3.0)
		if i % 6 == 0: _centred(_tape, "head", 21, ["N", "E", "S", "W"][i / 6], mid + Vector2(x, 6), Color(cream, a))
		else: _tape.draw_line(mid + Vector2(x, 14), mid + Vector2(x, 14 - (9 if i % 3 == 0 else 5)), Color(cream, a * 0.8), 1.5)
	_tape.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, 17), mid + Vector2(-6, 26), mid + Vector2(6, 26)]), Color("e07a3a"))
	var here := Vector2(lion.position.x, lion.position.z); var pool := Savanna.pool_at(here); var marks := [[Savanna.DEN, "Den", Color("f0c070"), "den"], [Vector2(pool.x, pool.y), "Water", Color("8fcbdc"), "water"]]
	if camp and camp.raid: marks.append([Camp.CENTRE, "The camp needs help", Color("ff4a33"), "danger"])
	if get_parent().village and get_parent().village.raid: marks.append([Savanna.VILLAGE, "The village needs help", Color("ff4a33"), "danger"])
	if goal.is_finite(): marks.append([goal, "Goal", Color("ff8f5a"), "flag"])
	if mate and not mate.gone: marks.append([Vector2(mate.me.position.x, mate.me.position.z), life.her_name if life else "Companion", Color("f3b48c"), "paw"])
	if sister and not sister.gone: marks.append([Vector2(sister.me.position.x, sister.me.position.z), life.sis_name, Color("f3b48c"), "paw"])
	if realm:
		var lone := realm.stranger(); if lone: marks.append([Vector2(lone.me.position.x, lone.me.position.z), "Young male", Look.OCHRE.lightened(0.3), "rival"])
		for q: Pride in prides.list: if q.yours and q.scent < 0.35 and here.distance_to(q.centre) > q.radius: marks.append([q.centre, "Old scent", Color("c9b98c"), "leaf"])
	var foes: Array = prides.shown() if prides else []; var ch: Pride = prides.chance() if prides and foes.is_empty() else null
	if ch: marks.append([ch.at, ch.name, Color("c39be6"), "paw"])
	for q in [mate, sister]: if q and q.own and q.mode == Mate.FEAST and q.me.hunt.prey: marks.append([q.me.hunt.prey.p2(), "Fresh meat", Color("ff9a7a"), "food"]); break
	for q in (life.cubs if life else []):
		if q.threat > 0.0: marks.append([Vector2(q.me.position.x, q.me.position.z), q.called + " in danger", Color("ff4a33"), "danger"])
		elif q.hungry(): marks.append([Vector2(q.me.position.x, q.me.position.z), q.called + " is hungry", Color("ff9a7a"), "cub"])
	if prides:
		if prides.bearing_t > 0.0: marks.append([prides.bearing, "Strange males", Color("c39be6"), "rival"])
		if foes.size():                                                    # the nearest male, or the nearest of them if there is none
			var best: Dictionary = foes[0]; for q in foes: if q.male == best.male and lion.position.distance_to(q.at) < lion.position.distance_to(best.at): best = q
			marks.append([Vector2(best.at.x, best.at.z), "Rivals", FOE, "rival"])
		var r := prides.rival_near(lion.position, 120.0) if prides.hostile() and foes.is_empty() else null
		if r: marks.append([Vector2(r.position.x, r.position.z), "Rivals", Color("c39be6"), "rival"])
	var used: Array[float] = []
	for m in marks:
		var gap := here.distance_to(m[0]); if gap < 9.0: continue
		var plain: bool = m[3] == "paw" and gap < 60.0 and Options.v.paws      # close by, the paws show who it is
		var d := clampf(angle_difference(face, _bearing(m[0])), -1.35, 1.35); var x := d / 1.35 * w; var y := 46.0
		for u in used: if absf(u - x) < 92.0: y += 19.0
		Icons.draw(_tape, m[3], mid + Vector2(x, 14), 19.0, m[2], 0.55); if plain: continue
		used.append(x); _centred(_tape, "", 16, ("" if m[3] in ["den", "water", "food", "rival", "flag"] else m[1] + "  ") + "%d m" % roundi(gap), mid + Vector2(x, y), m[2])

# ---------------------------------------------------------------- the small map: what is close, seen from above, the way you look is up
const WIDE := 212.0               # points across
const FAR := 120.0                # metres from you to its edge
var _mini: ColorRect; var _dots: Control; var _walk_t := 0.0; var _walk: ImageTexture
func _draw_mini() -> void:
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var M := get_parent(); var f := -cam.global_basis.z; var face := atan2(f.x, -f.z); var here := Vector2(lion.position.x, lion.position.z); var mid := _mini.position + Vector2(WIDE, WIDE) * 0.5; var edge := WIDE * 0.47; var m := _mini.material as ShaderMaterial
	_walk_t -= get_process_delta_time()
	if _walk_t <= 0.0:
		_walk_t = 1.0; m.set_shader_parameter("pools", Savanna.pools_now()); var im := Image.create_from_data(M.CELLS, M.CELLS, false, Image.FORMAT_L8, M.walked)
		if _walk == null: _walk = ImageTexture.create_from_image(im); m.set_shader_parameter("walked", _walk)
		else: _walk.update(im)
	m.set_shader_parameter("centre", here / Savanna.SIZE + Vector2(0.5, 0.5)); m.set_shader_parameter("spin", Transform2D(face, Vector2.ZERO))
	var put := func(w: Vector2) -> Vector2: return mid + (w - here).rotated(-face) / FAR * edge
	var sign := func(nm: String, w: Vector2, px: float, col: Color) -> void:
		var q: Vector2 = put.call(w); if q.distance_to(mid) > edge - px * 0.45: return
		for k in 6: Icons.draw(_dots, nm, q + Vector2.from_angle(TAU * k / 6.0) * 1.6, px, Look.PAPER)
		Icons.draw(_dots, nm, q, px, col)
	if prides:                                                          # borders that cross the circle
		var lands := [[Prides.HOME, Prides.REACH, Look.EARTH]]; for q: Pride in prides.list: if not q.nomads and q.met: lands.append([q.centre, q.radius, (Look.EARTH if q.scent >= 0.35 else Look.BLOOD) if q.yours else Color("6b3f93")])
		for q in lands:
			if absf(here.distance_to(q[0]) - q[1]) > FAR: continue
			var n := int(TAU * q[1] / 9.0)
			for i in n: var a: Vector2 = put.call(q[0] + Vector2.from_angle(TAU * i / n) * q[1]); var b: Vector2 = put.call(q[0] + Vector2.from_angle(TAU * (i + 0.55) / n) * q[1]); if a.distance_to(mid) < edge - 2.0 and b.distance_to(mid) < edge - 2.0: _dots.draw_line(a, b, Color(q[2], 0.85), 2.0, true)
	sign.call("den", Savanna.DEN, 19.0, Look.EARTH)
	if realm: for q in realm.allies: sign.call("rival", Vector2(q.me.position.x, q.me.position.z), 16.0, Color("7a3b1c") if q.joined else Look.OCHRE.darkened(0.15))
	for h: Herd in M.herds: for p in h.members: if p.state == Prey.DEAD and p.meat > 0.05 and here.distance_to(p.p2()) < FAR: sign.call("food", p.p2(), 15.0, Look.BLOOD)
	var foes: Array = prides.shown() if prides else []; var out := 0
	for q in foes:
		var w := Vector2(q.at.x, q.at.z); var v := w - here; var off := v.length() > FAR * 0.90
		if off: out += 1; w = here + v.normalized().rotated((out / 2) * 0.17 * (1.0 if out % 2 else -1.0)) * FAR * 0.90      # beyond the edge: which way to go
		sign.call("rival" if q.male else "cub", w, (18.0 if q.male else 15.0) * (0.86 if off else 1.0), Color("6b3f93"))
	if prides and prides._near and foes.is_empty(): for o in prides._near.bodies.filter(func(b: Rival) -> bool: return b.me.health > 0.0 and b.me.position.distance_to(lion.position) < 75.0).map(func(b: Rival) -> Lion: return b.me): sign.call("rival", Vector2(o.position.x, o.position.z), 16.0, Color("6b3f93"))
	for c in (life.cubs if life else []): sign.call("cub", Vector2(c.me.position.x, c.me.position.z), 13.0, Look.BLOOD if c.threat > 0.0 else Look.OCHRE.darkened(0.15))
	for q in [sister, mate]: if q and not q.gone: sign.call("paw", Vector2(q.me.position.x, q.me.position.z), 16.0, Color("7a3b1c") if q == mate else Color("b3693a"))
	for q: Array in [[camp, Camp.CENTRE], [M.village, Savanna.VILLAGE]]: if q[0] and q[0].raid: var v: Vector2 = q[1] - here; sign.call("danger", here + v.limit_length(FAR * 0.88), 19.0, Look.BLOOD)
	if goal.is_finite(): var v := goal - here; sign.call("flag", here + v.limit_length(FAR * 0.88), 19.0, Look.BLOOD)
	var way := Vector2.UP.rotated(-lion.heading - face); var s := way.orthogonal(); var tri := PackedVector2Array([mid + way * 11, mid - way * 7 + s * 7, mid - way * 3, mid - way * 7 - s * 7]); _dots.draw_colored_polygon(tri, Look.EARTH); tri.append(tri[0]); _dots.draw_polyline(tri, Look.PAPER, 1.4, true)
	var north := mid + Vector2.UP.rotated(-face) * (edge - 9.0); _centred(_dots, "head", 16, "N", north + Vector2(0, 6), Look.INK, false)
# ---------------------------------------------------------------- the sun's path
func _draw_sun() -> void:
	if day == null: return
	var c := Vector2(_view().x - 104, 82); var cream := Color("f6ecd4"); var light := day.hour >= 6.0 and day.hour < 18.0; var t := (day.hour - 6.0) / 12.0 if light else fmod(day.hour + 6.0, 24.0) / 12.0
	_sun.draw_arc(c, 54, PI, TAU, 40, Color(0, 0, 0, 0.4), 4.0, true); _sun.draw_arc(c, 54, PI, TAU, 40, Color(cream, 0.75), 1.5, true); _sun.draw_line(c - Vector2(68, 0), c + Vector2(68, 0), Color(cream, 0.8), 1.5)
	for i in 5: var a := PI + PI * i / 4.0; _sun.draw_line(c + Vector2.from_angle(a) * 50, c + Vector2.from_angle(a) * 58, Color(cream, 0.8), 1.5)
	var p := c + Vector2.from_angle(PI + PI * t) * 54
	if light:
		_sun.draw_circle(p, 8.5, Color("f2b134")); for i in 8: var a := i * TAU / 8.0; _sun.draw_line(p + Vector2.from_angle(a) * 11, p + Vector2.from_angle(a) * 15, Color("f2b134"), 2.0)
	else: _moon(p, 8.0)
	if Weather.grey > 0.45 or Weather.rain > 0.03: _cloud(p + Vector2(0, 5))
	_centred(_sun, "head", 20, day.label(), c + Vector2(0, -10), cream); _centred(_sun, "ital", 17, "Year %d, %s" % [int(day.days / Life.DAYS_PER_YEAR) + 1, day.weather.called(day.days) if day.weather else ""], c + Vector2(0, 21), Color("f0b46a") if Weather.parch > 0.5 else cream)
## The moon as it stands in the sky tonight.
func _moon(p: Vector2, r: float) -> void:
	_sun.draw_circle(p, r, Color(0.13, 0.16, 0.23)); var f: float = day.weather.phase() if day.weather else 0.5; var k := cos(f * TAU); var side := 1.0 if f < 0.5 else -1.0; var q := PackedVector2Array()
	for i in 13: var a := -PI / 2.0 + PI * i / 12.0; q.append(p + Vector2(cos(a) * side, sin(a)) * r)
	for i in range(11, 0, -1): var a := -PI / 2.0 + PI * i / 12.0; q.append(p + Vector2(cos(a) * side * k, sin(a)) * r)
	if Weather.moon > 0.02: _sun.draw_colored_polygon(q, Color("e6ebf4"))
	_sun.draw_arc(p, r, 0.0, TAU, 24, Color(0.87, 0.90, 0.95, 0.55), 1.0, true)
const PUFFS := [[Vector2(-7, 1), 5.5], [Vector2(0, -3), 7.5], [Vector2(8, 1), 5.5], [Vector2(1, 2), 5.5]]
func _cloud(p: Vector2) -> void:
	var col := Color("e9e4d6").lerp(Color("8d96a3"), clampf(Weather.storm + Weather.rain * 0.5, 0.0, 1.0)); for q: Array in PUFFS: _sun.draw_circle(p + q[0], q[1] + 1.2, Color(0, 0, 0, 0.35))
	for q: Array in PUFFS: _sun.draw_circle(p + q[0], q[1], col)
	if Weather.rain > 0.03: for i in 3 + int(Weather.rain > 0.5): var x := -7.0 + i * 5.0; _sun.draw_line(p + Vector2(x, 10), p + Vector2(x - 2.5, 16), Color("9cc9e6"), 2.0, true)
# ---------------------------------------------------------------- night eyes: a sign that is there whenever it is dark
var _eyes_box: PanelContainer; var _eyes_row: HBoxContainer; var _eyes_was := ""; var _eyes_told := false
func _eyes(dt: float) -> void:
	var on := day.night_eyes; var want := str(on) + Options.key("sight"); _eyes_box.modulate.a = move_toward(_eyes_box.modulate.a, 1.0 if day.dim() and not day.frozen or on else 0.0, dt * 2.0); _eyes_box.visible = _eyes_box.modulate.a > 0.0
	if day.dim() and not _eyes_told and not on and life and not day.frozen: _eyes_told = true; say("It is dark. Press %s for night eyes" % Options.key("sight"))
	if want != _eyes_was:
		_eyes_was = want; for c in _eyes_row.get_children(): _eyes_row.remove_child(c); c.queue_free()
		_eyes_box.add_theme_stylebox_override("panel", Look.paper(Look.OCHRE if on else Look.PAPER, 8)); var key := PanelContainer.new(); var sb := StyleBoxFlat.new(); sb.bg_color = Look.INK; sb.set_corner_radius_all(4); sb.content_margin_left = 9; sb.content_margin_right = 9; sb.content_margin_top = 1; sb.content_margin_bottom = 1; key.add_theme_stylebox_override("panel", sb); key.add_child(Look.label(Options.key("sight"), "head", 18, Look.PAPER)); _eyes_row.add_child(key)
		_eyes_row.add_child(Icons.rect("eye", 21, Look.EARTH if not on else Look.INK)); _eyes_row.add_child(Look.label("Night eyes on" if on else "Night eyes", "", 21)); _eyes_box.reset_size()
	_eyes_box.position = Vector2(_view().x - 24.0 - _eyes_box.size.x, 122.0)
func _draw_toes() -> void:
	var o := _paw.position; for l in [["food", Vector2(14, 38)], ["water", Vector2(60, 2)], ["breath", Vector2(114, 2)], ["hidden", Vector2(160, 38)]]: Icons.draw(_toes, l[0], o + l[1], 21.0, Color("f6ecd4"), 0.4)

# ---------------------------------------------------------------- paper tags: "G   put down     Hold E   eat"
func _set_tags(t: String) -> void:
	if t == _shown: return
	_shown = t; for c in _tags.get_children(): c.queue_free()
	for part in t.split("     ", false):
		var k := part.strip_edges().split("   ", false); var box := PanelContainer.new(); box.add_theme_stylebox_override("panel", Look.paper(Look.PAPER, 8)); var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 10); box.add_child(row)
		if k.size() > 1:
			var key := PanelContainer.new(); var sb := StyleBoxFlat.new(); sb.bg_color = Look.INK; sb.set_corner_radius_all(4); sb.content_margin_left = 9; sb.content_margin_right = 9; sb.content_margin_top = 1; sb.content_margin_bottom = 1; key.add_theme_stylebox_override("panel", sb); var cap := k[0]; for w in k[0].split(" "): if CAPS.has(w): cap = k[0].left(k[0].length() - w.length()) + Options.key(CAPS[w])
			key.add_child(Look.label(cap, "head", 18, Look.PAPER)); row.add_child(key)
		var ic := Icons.sign_for(k[-1]); if ic != "": row.add_child(Icons.rect(ic, 21, Look.EARTH))
		row.add_child(Look.label(k[-1], "", 21)); _tags.add_child(box)

var _tense := false              # hyenas within reach
func here_() -> Vector2: return Vector2(lion.position.x, lion.position.z)
func _process(dt: float) -> void:
	for c in [_lions, _frame, _tape, _sun]: c.queue_redraw()
	if _place_t <= 0.4 and _queue.size(): _next_up()
	_eyes(dt)
	if _mini.visible: _dots.queue_redraw()
	_draw_family()
	var h := lion.hunt; var m := _paw.material as ShaderMaterial
	_hide = lerpf(_hide, {"": 1.0, "Hidden": 1.0, "They sense something": 0.6, "Being watched": 0.32, "Spotted": 0.0}.get(h.stealth, 1.0), 1.0 - exp(-4.0 * dt))
	m.set_shader_parameter("toes", Vector4(h.food, h.water, lion.stamina, maxf(_hide, 0.21) if h.stealth != "Spotted" else _hide)); m.set_shader_parameter("body", life.health if life else 1.0)
	# only what the paw, the compass and the names do not already say
	var pace := "%d km/h" % roundi(lion.speed * 3.6) if lion.speed > 0.4 else ""; var seen := h.stealth if h.stealth != "Hidden" else ""
	_doing.text = pace + ("   " if pace != "" and seen != "" else "") + seen; _doing.visible = _doing.text != ""; var does := PackedStringArray()
	for q in [mate, sister]:
		if q == null or q.gone: continue
		var bits := PackedStringArray(); var st: String = q.status(); if not st in ["with you", "in the den", "in the den with the cubs"]: bits.append(st)
		if life and life.due(1 if q == mate else 2) >= 0.0: bits.append("carrying cubs")
		if bits.size(): does.append("%s: %s" % [(life.her_name if q == mate else life.sis_name) if life else "Companion", ", ".join(bits)])
	_she.text = "\n".join(does); _she.visible = does.size() > 0
	var p := h.prompt; if p == "" and life and life.can_court() and lion.lock == null: p = "B   stay with %s" % life.name_of(life.who(life.partner()))
	elif p == "" and realm and realm.offer(): p = "B   go together"
	elif p == "" and life and lion.speed < 0.4 and life.together < 0.0 and life.wild_one(): var w := life.wild_one(); p = "B   choose %s, %d years old" % [w.card.name, int(w.card.age)]
	if p == "" and camp: p = camp.prompt()
	if p == "" and prides and lion.speed < 5.0 and prides.can_mark(): p = "L   mark the border"
	if Engine.get_process_frames() % 12 == 0: _tense = Clan.mobbing(lion) != null; for q: Object in [camp, get_parent().village]: if q and q.raid: var beast: Prey = q.raid.nearest(here_()); if beast and beast.p2().distance_to(here_()) < 12.0: _tense = true
	if _tense and h.state == Hunt.NONE: p = "E   strike     R   roar"
	if (p == "" or p.begins_with("B ") or p.begins_with("L ")) and prides and prides.hostile(): p = "E   strike     R   roar" if prides.rival_near(lion.position, 9.0) else "R   roar     Shift   run away"
	_set_tags(p); _grip.modulate.a = 1.0 if h.state == Hunt.HOLD or h.state == Hunt.FINISH and h.lead() else 0.0; _grip.value = h.grip
	_sub_t -= dt; _sub_box.modulate.a = clampf(_sub_t * 4.0, 0.0, 1.0); if _sub_t <= 0.0 and _sub_box.visible: _sub_box.visible = false
	_note_t -= dt; _note_box.modulate.a = clampf(_note_t * 2.0, 0.0, 1.0); _place_t -= dt; var a := clampf(_place_t, 0.0, 1.0) * clampf((6.0 - _place_t) * 1.2, 0.0, 1.0); _place.modulate.a = a; _place_note.modulate.a = a; _honours(dt); _unfold(dt)
	if Engine.get_process_frames() % 20 == 0:
		if _rate.visible: _rate.text = "%d FPS" % roundi(Engine.get_frames_per_second())
		var here := Vector2(lion.position.x, lion.position.z)
		_goal(here)
		for q in Savanna.PLACES: if not known.has(q[0]) and here.distance_to(q[1]) < q[2]: known[q[0]] = true; announce(q[0], q[3]); if honour_: honour_.found(q[0]); if life: life.tell("Found %s." % q[0])
