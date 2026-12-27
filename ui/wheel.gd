class_name Wheel
extends CanvasLayer
## The one key for the family: a wheel of paper with what he can tell them. Hold the key, move the mouse, let go. Or press it once, and click.
const WHAT := [["attack", "Attack", "claw"], ["follow", "Follow me", "paws"], ["cuddle", "Cuddle", "health"], ["stay", "Stay here", "pin"], ["cubs", "Cubs", "cubs"], ["roar", "Roar", "roar"]]
const OUT := 196.0; const IN := 84.0; const REACH := 120.0
var M: Node
var family: Family
var lion: Lion
var on := false
var pick := -1                    # the slice under the pointer
var whom: Node                    # only this one, or everybody
var _aim := Vector2.ZERO; var _t := 0.0; var _held := false; var _open := 0.0; var _face: Control; var _swell: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; var _was := -1
var _tap: AudioStreamPlayer; var _brush: AudioStreamPlayer

func _ready() -> void:
	layer = 2; _face = Control.new(); _face.set_anchors_preset(Control.PRESET_FULL_RECT); _face.mouse_filter = Control.MOUSE_FILTER_IGNORE; _face.draw.connect(_draw); add_child(_face); visible = false
	_tap = AudioStreamPlayer.new(); _tap.stream = load("res://audio/tap.wav"); _tap.volume_db = -9.0; add_child(_tap); _brush = AudioStreamPlayer.new(); _brush.stream = load("res://audio/brush.wav"); _brush.volume_db = -15.0; add_child(_brush)
	for p in [_tap, _brush]: p.bus = "Sounds"
func open() -> void:
	if on or M.screens == null or family == null or family.life == null or family.life.over or lion.held or Lion.away: return
	on = true; visible = true; pick = -1; _was = -1; _aim = Vector2.ZERO; _t = 0.0; _held = true; lion.menu = true; M.cam.still = true; _swell.fill(0.0)
	if whom != null and (not is_instance_valid(whom) or not family.kin().has(whom)): whom = null
	_brush.play()
func close() -> void: on = false; M.cam.still = false
func choose() -> void:
	if pick < 0: close(); return
	var what: String = WHAT[pick][0]; _tap.play(); close(); family.tell(what, whom)
## The next one, or everybody again.
func turn(by: int) -> void:
	var l: Array = [null] + family.kin(); if l.size() < 3: return
	var i := l.find(whom); whom = l[wrapi(maxi(i, 0) + by, 0, l.size())]; _brush.play()
func _input(e: InputEvent) -> void:
	if not on: return
	if e is InputEventMouseMotion: _aim = (_aim + e.relative).limit_length(REACH)
	elif e is InputEventMouseButton:
		if e.pressed:
			match e.button_index:
				MOUSE_BUTTON_LEFT: choose()
				MOUSE_BUTTON_RIGHT: close()
				MOUSE_BUTTON_WHEEL_UP: turn(-1)
				MOUSE_BUTTON_WHEEL_DOWN: turn(1)
	elif e.is_action_pressed("ui_cancel") and not e.is_action("ask"): close()
	elif e.is_action_pressed("ask"): choose()                 # pressed once more
	elif e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A: choose()
	elif e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]: turn(1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1)
	else: return
	get_viewport().set_input_as_handled()
func _process(dt: float) -> void:
	if lion and lion.menu and not on and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): lion.menu = false      # the click that chose does not also strike
	_open = move_toward(_open, float(on), dt * (9.0 if on else 12.0)) if Options.v.motion else float(on)
	if not on:
		if visible: visible = _open > 0.0; _face.queue_redraw()
		return
	_t += dt; if lion.held or family.life.over or Lion.away or M.screens and M.screens.page != "": close(); return
	var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if rs.length() > 0.5: _aim = rs.normalized() * REACH
	pick = wrapi(roundi((_aim.angle() + PI * 0.5) / (TAU / 6.0)), 0, 6) if _aim.length() > 32.0 else -1
	if pick != _was: _was = pick; if pick >= 0: _brush.pitch_scale = randf_range(0.95, 1.1); _brush.play()
	for i in 6: _swell[i] = move_toward(_swell[i], float(i == pick), dt * 8.0)
	if _held and not Input.is_action_pressed("ask"):
		_held = false; if pick >= 0: choose()
		elif _t > 0.45: close()                                # held, and nothing chosen
	_face.queue_redraw()

func _slice(o: Vector2, a: float, r0: float, r1: float, gap: float) -> PackedVector2Array:
	var p := PackedVector2Array(); var h := TAU / 12.0
	for i in 15: p.append(o + Vector2.from_angle(lerpf(a - h + gap / r1, a + h - gap / r1, i / 14.0)) * r1)
	for i in 15: p.append(o + Vector2.from_angle(lerpf(a + h - gap / r0, a - h + gap / r0, i / 14.0)) * r0)
	return p
func _line(kind: String, sz: int, t: String, at: Vector2, col: Color) -> void:
	var f := Look.font(kind); _face.draw_string(f, at - Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
func _word(i: int) -> String: return ("Cubs, hide" if family.cubs_out() else "Cubs, come") if WHAT[i][0] == "cubs" else WHAT[i][1]
func _draw() -> void:
	if _open <= 0.0 or family == null: return
	var k := smoothstep(0.0, 1.0, _open); var s := Options.hud_scale() * lerpf(0.86, 1.0, k); var view := _face.size; var o := view * 0.5; var ink := Look.INK
	_face.modulate.a = k; _face.draw_set_transform(o - o * s, 0.0, Vector2.ONE * s)
	for i in 6:
		var a := i * TAU / 6.0 - PI * 0.5; var no := family.why(WHAT[i][0], whom) != ""; var w: float = _swell[i]; var v := Vector2.from_angle(a); var push := v * 7.0 * w
		var shape := _slice(o + push, a, IN + 6.0, OUT + 5.0 * w, 3.0); var under := PackedVector2Array(); for q in shape: under.append(q + Vector2(0, 5))
		_face.draw_colored_polygon(under, Color(0, 0, 0, 0.26))
		var red := Look.EARTH if not no else Look.FADED.lerp(Look.PAPER2, 0.45); red.a = 1.0
		_face.draw_colored_polygon(shape, (Look.PAPER if not no else Look.PAPER2.lerp(Color("8f8266"), 0.35)).lerp(red, w)); var rim := shape.duplicate(); rim.append(shape[0]); _face.draw_polyline(rim, Color(ink, 0.45), 1.3, true)
		_face.draw_arc(o + push, OUT - 8.0 + 5.0 * w, a - 0.47, a + 0.47, 20, Color(Look.PAPER if w > 0.5 else ink, 0.28), 1.0, true)
		var at := o + push + v * ((IN + OUT) * 0.5 + 2.0); var col := (Look.EARTH if not no else Color(ink, 0.4)).lerp(Look.PAPER, w); Icons.draw(_face, WHAT[i][2], at - Vector2(0, 13), 36.0, col)
		_line("head", 18, _word(i), at + Vector2(0, 23), (ink if not no else Color(ink, 0.5)).lerp(Look.PAPER, w))
	# the middle: who is meant
	_face.draw_circle(o + Vector2(0, 4), IN - 1.0, Color(0, 0, 0, 0.26), true, -1.0, true); _face.draw_circle(o, IN - 1.0, Look.PAPER, true, -1.0, true); _face.draw_arc(o, IN - 5.0, 0.0, TAU, 64, Color(ink, 0.4), 1.2, true)
	if pick >= 0: var v := _aim.normalized(); var n := v.orthogonal(); _face.draw_colored_polygon(PackedVector2Array([o + v * (IN - 3.0), o + v * (IN - 14.0) + n * 8.0, o + v * (IN - 14.0) - n * 8.0]), Look.EARTH)
	var all := family.kin(); var hear := family.hear(whom)
	if all.is_empty(): _line("head", 18, "Alone", o + Vector2(0, 6), ink)
	elif whom == null:
		_line("head", 18, "Everyone", o + Vector2(0, -14 if all.size() > 1 else 2), ink); _line("ital", 15, "nobody hears you" if hear.is_empty() else "%d of %d hear you" % [hear.size(), all.size()], o + Vector2(0, 6 if all.size() > 1 else 22), Color(ink, 0.8))
	else: _line("head", 18 if Family.called(whom).length() < 10 else 15, Family.called(whom), o + Vector2(0, -14), ink); _line("ital", 15, "%d m away" % roundi(family.far(whom)) if hear.size() else "too far away", o + Vector2(0, 6), Color(ink, 0.8))
	if all.size() > 1: Icons.draw(_face, "mouse", o + Vector2(-37, 27), 16.0, Color(Look.EARTH, 0.9)); _line("ital", 14, "wheel: who", o + Vector2(9, 32), Color(ink, 0.7))
	# what it would do
	var t: String = Options.words(family.means(WHAT[pick][0], whom)) if pick >= 0 else "Move the mouse, then click"; var f := Look.font(""); var wide := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 34.0; var y := o.y + OUT + 26.0
	_face.draw_style_box(Look.paper(Look.PAPER, 6), Rect2(o.x - wide * 0.5, y, wide, 34.0)); _line("", 19, t, Vector2(o.x, y + 23.5), ink)
	_face.draw_set_transform(Vector2.ZERO)
