class_name SettingsPage
extends Control
## The settings: six pages of notebook paper. Every change is heard or seen at once, and kept.
static var now: SettingsPage
static var tab := 0
var U: Screens
var M: Node3D
var back := ""
var _sheet: Control; var _body: Control; var _why: Label; var _wait := ""; var _cap: Button; var _heard := {}
const W := 980.0; const H := 740.0
## [setting, name, kind, choices or [least, most, step, unit], what it does]
const TABS := [
	["Sound", [["all", "Everything", "bar", [0.0, 1.0, 0.05, "%"], "How loud the whole game is."],
		["music_on", "Music", "pick", ["Off", "On"], "Savanna music over the sounds of the plain, and drums when you are about to attack."],
		["music", "Music volume", "bar", [0.0, 1.0, 0.05, "%"], "How loud the music is next to everything else."],
		["sound_on", "Sounds", "pick", ["Off", "On"], "Everything but the music: the plain, lions, animals and steps."],
		["nature", "Nature", "bar", [0.0, 1.0, 0.05, "%"], "Wind, insects and the night."],
		["lions", "Lions", "bar", [0.0, 1.0, 0.05, "%"], "Roars, growls and calls, yours and those of other lions."],
		["animals", "Animals and people", "bar", [0.0, 1.0, 0.05, "%"], "Herds, hyenas, birds, and the people at the edge of your land."],
		["steps", "Steps", "bar", [0.0, 1.0, 0.05, "%"], "Paws, hooves and meat dragged over the ground."],
		["quiet", "In another window", "pick", ["Keep playing", "Go silent"], "What the sound does while you use another window."]]],
	["Picture", [["full", "Show in", "pick", ["A window", "Full screen"], "Full screen hides everything else. The game opens this way next time too. Command F switches as well."],
		["look", "Quality", "look", ["Fast", "Balanced", "Beautiful"], "Sets the next four lines together. Choose Fast if the game stutters."],
		["shadows", "Shadows", "pick", ["Off", "Near", "Medium", "Far"], "How far off things still cast a shadow."],
		["grass", "Grass", "pick", ["Thin", "Medium", "Thick"], "Only how it looks. Tall grass hides you just as well."],
		["edges", "Smooth edges", "pick", ["Off", "On", "Best"], "Softens jagged lines. Best also keeps fine grass and fur crisp."],
		["corners", "Soft shade", "pick", ["Off", "On"], "Darkens hollows and the ground under bodies."],
		["sharp", "Sharpness", "pick", ["Automatic", "Full", "80%", "60%"], "Automatic lowers it only when the game would stutter."],
		["fps", "Highest FPS", "pick", ["30", "60"], "Frames a second. 30 keeps the computer cooler and saves battery."],
		["rate", "Show FPS", "pick", ["Hide", "Show"], "How many frames a second the game reaches, in the corner of the screen."],
		["bright", "Brightness", "bar", [0.7, 1.4, 0.05, "%"], "Lift it if the nights are too dark on your screen."]]],
	["Controls", [["mouse", "Mouse speed", "bar", [0.2, 3.0, 0.1, "x"], "How fast the view turns with the mouse."],
		["stick", "Stick speed", "bar", [0.2, 3.0, 0.1, "x"], "How fast the view turns with a controller."],
		["flip", "Look up and down", "pick", ["Normal", "Turned round"], "Turned round: push forward to look down."],
		["run_once", "Run", "pick", ["Hold the key", "Press once"], "Press once to start running. It ends when you stop, or press again."],
		["stalk_once", "Stalk", "pick", ["Hold the key", "Press once"], "Press once to go low, once more to rise."],
		["follow", "Chosen animal", "pick", ["Look freely", "Keep in view"], "Whether the view swings round to the animal you chose."]]],
	["Keys", []],
	["On screen", [["size", "Text and signs", "pick", ["Small", "Normal", "Large", "Largest"], "The size of everything written on the screen while you play."],
		["colours", "Colours", "pick", ["Green to red", "Blue to orange"], "Blue to orange is easier if red and green look alike to you."],
		["compass", "Compass", "pick", ["Hide", "Show"], "The strip at the top with the den, water and your family."],
		["mini", "Small map", "pick", ["Hide", "Show"], "The round map in the corner. It turns with you and shows what is close."],
		["paws", "Paws over family", "pick", ["Hide", "Show"], "The paw prints that show how your family is doing."],
		["names", "Names by the paws", "pick", ["Hide", "Show"], "Each one's name beside its paw print."],
		["prompts", "Key signs", "pick", ["Hide", "Show"], "The signs that say what you can do now."],
		["shake", "View shakes", "pick", ["Off", "On"], "Roars and running shake the view. Turn it off if it makes you unwell."],
		["motion", "Menu motion", "pick", ["Off", "On"], "Pages slide and fade. Turn it off to have them change at once."],
		["wide", "View width", "bar", [48.0, 75.0, 1.0, "°"], "Wider shows more to the sides. Narrower brings the lion closer."]]],
	["Living", [["need", "Hunger and thirst", "pick", ["Slow", "As in nature", "Fast"], "As in nature: a full belly lasts five days, water two and a half."],
		["wounds", "Wounds", "pick", ["Light", "As in nature", "Heavy"], "How much blows and falls hurt you and your companions."],
		["day", "A day lasts", "pick", ["10 min", "18 min", "30 min", "45 min"], "In real minutes. In a longer day you also age and hunger more slowly."],
		["cars", "Cars and visitors", "pick", ["None", "Few", "More"], "People come to look at the animals. They keep to the tracks and leave at dusk."],
		["natural", "Coats to choose", "pick", ["All four types", "Natural only"], "For your own lion, when you begin a new life. Wild lions always look as in nature."],
		["tips", "Suggestions", "pick", ["Off", "On"], "Hints about what a lion would do. You never have to follow them."],
		["save", "Save by itself", "pick", ["2 min", "4 min", "10 min", "Never"], "The game also saves when you leave."]]]]

func _ready() -> void:
	now = self; mouse_filter = Control.MOUSE_FILTER_IGNORE; var v := U._view(); _sheet = Panel.new(); _sheet.add_theme_stylebox_override("panel", Look.paper()); _sheet.size = Vector2(W, H); _sheet.position = Vector2(56, (v.y - H) * 0.5); add_child(_sheet)
	var lines := Control.new(); lines.set_anchors_preset(Control.PRESET_FULL_RECT); lines.mouse_filter = Control.MOUSE_FILTER_IGNORE; lines.clip_contents = true; _sheet.add_child(lines)
	lines.draw.connect(func() -> void: Screens._contours(lines, Vector2(W * 0.95, H * 0.97), 420.0, 0.06); lines.draw_line(Vector2(48, 148), Vector2(W - 48, 148), Color(Look.EARTH, 0.8), 2.0); lines.draw_line(Vector2(48, H - 118), Vector2(W - 48, H - 118), Color(Look.INK, 0.18), 1.0))
	var t := Look.label("Settings", "head", 38, Look.INK, 2); t.position = Vector2(48, 28); _sheet.add_child(t)
	_why = Look.label("", "ital", 21, Look.INK); _why.position = Vector2(48, H - 108); _sheet.add_child(_why)
	var foot := HBoxContainer.new(); foot.position = Vector2(42, H - 66); foot.add_theme_constant_override("separation", 26); _sheet.add_child(foot); foot.add_child(Look.button("Back", 26, leave)); foot.add_child(Look.button("Put this page back as it was", 22, _reset)); _fill(true)
func _exit_tree() -> void: if now == self: now = null
## The lines of this page. Without music files in the game there is nothing to set for them.
func _rows() -> Array: return TABS[tab][1].filter(func(r: Array) -> bool: return Music.any() or not r[0].begins_with("music"))
func leave() -> void:
	Options.write(); if M.hud: M.hud.fresh()
	U._back(back)
var _from := -1
func _fill(first := false) -> void:
	if _body: _body.queue_free()
	_wait = ""; _body = Control.new(); _sheet.add_child(_body); _why.text = ""
	var bar := HBoxContainer.new(); bar.position = Vector2(42, 92); bar.add_theme_constant_override("separation", 6); _body.add_child(bar); var me: Button
	for i in TABS.size():
		var b := Icons.on(Look.button(TABS[i][0], 23, func() -> void: _from = tab; tab = i; _fill(true)), {"Sound": "roar", "Picture": "picture", "Controls": "mouse", "Keys": "key", "On screen": "eye", "Living": "tree"}.get(TABS[i][0], "paw"), 21); bar.add_child(b)
		if i == tab: me = b; _ink(b, true)
	if TABS[tab][0] == "Keys": _keys()
	else:
		var y := 166.0
		var step := minf(49.0, (H - 128.0 - y) / _rows().size())
		for r in _rows(): _line(r, y); y += step
	if first: me.grab_focus.call_deferred()
	if _from >= 0 and _from != tab and U._moves():          # the lines slide in from the side of the tab you chose
		var way := 46.0 if tab > _from else -46.0; var t := create_tween().set_parallel(); t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		for c: Control in _body.get_children(): if c != bar: var x := c.position.x; c.position.x = x + way; c.modulate.a = 0.0; t.tween_property(c, "position:x", x, 0.28); t.tween_property(c, "modulate:a", 1.0, 0.24)
	_from = -1
func _ink(b: Button, on: bool) -> void:
	var s := StyleBoxFlat.new(); s.bg_color = Color(Look.EARTH, 0.92 if on else 0.0); s.set_corner_radius_all(3); s.set_content_margin_all(5); s.content_margin_left = 11; s.content_margin_right = 11
	var f: StyleBoxFlat = s.duplicate(); f.border_color = Look.INK if on else Look.EARTH; f.border_width_bottom = 3
	for q in ["normal", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(q, s)
	for q in ["focus", "hover"]: b.add_theme_stylebox_override(q, f)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(c, Look.PAPER if on else Look.INK); b.add_theme_color_override(c.replace("font_", "icon_") if c != "font_color" else "icon_normal_color", Look.PAPER if on else Look.EARTH)
func _line(r: Array, y: float) -> void:
	var l := Look.label(r[1], "bold", 23); l.position = Vector2(48, y); _body.add_child(l); var tell := func() -> void: _why.text = r[4] if OS.has_feature("macos") else r[4].replace("Command F", "F11"); _why.add_theme_color_override("font_color", Look.INK)
	if r[2] == "bar":
		var s := HSlider.new(); s.min_value = r[3][0]; s.max_value = r[3][1]; s.step = r[3][2]; s.value = Options.v[r[0]]; s.position = Vector2(312, y + 2); s.size = Vector2(430, 30); U._slider(s); _body.add_child(s)
		var n := Look.label("", "", 22); n.position = Vector2(764, y); _body.add_child(n)
		var say := func(x: float) -> void: n.text = "%d%%" % roundi(x * 100.0) if r[3][3] == "%" else "%.1f times" % x if r[3][3] == "x" else "%d°" % roundi(x)
		var ring := func() -> void: if s.has_focus(): s.draw_rect(Rect2(-8, -1, s.size.x + 16, s.size.y + 2), Color(Look.EARTH, 0.55), false, 2.0)
		s.draw.connect(ring); s.focus_entered.connect(tell); s.mouse_entered.connect(func() -> void: s.grab_focus())
		say.call(s.value); s.value_changed.connect(func(x: float) -> void: say.call(x); _set_to(r[0], x))
		return
	var row := HBoxContainer.new(); row.position = Vector2(300, y - 1); row.add_theme_constant_override("separation", 6); _body.add_child(row); var all: Array[Button] = []
	var on := Options.look() if r[2] == "look" else int(Options.v[r[0]])
	for i in r[3].size():
		var b := Look.button(r[3][i], 21); row.add_child(b); all.append(b); _ink(b, i == on); b.focus_entered.connect(tell)
		b.pressed.connect(func() -> void:
			if r[2] == "look":
				for k in Options.LOOKS[i]: _set_to(k, Options.LOOKS[i][k])
			else: _set_to(r[0], i == 1 if Options.DEF[r[0]] is bool else i)
			_again(r[0], i))
	if r[2] == "look" and on < 0: var o := Look.label("your own mix", "ital", 20, Look.EARTH); row.add_child(o)
## Draws the page again and keeps the chosen button in hand.
func _again(k: String, i: int) -> void:
	var rows: Array = _rows(); _fill(); var y := 166.0; var step := minf(49.0, (H - 128.0 - y) / rows.size())
	for r in rows:
		if r[0] == k: for n in _body.get_children(): if n is HBoxContainer and absf(n.position.y - y + 1.0) < 1.0: (n.get_child(i) as Button).grab_focus()
		y += step
func _set_to(k: String, x: Variant) -> void:
	if typeof(Options.v[k]) == typeof(x) and Options.v[k] == x: return
	Options.v[k] = x; Options.dirty = true; Options.apply(M, k)
	if M.hud: M.hud.fresh()
	if tab == 0 and k in ["all", "lions", "animals", "steps"]: _sample(k)
## A short sound, so that you hear what you are setting.
func _sample(k: String) -> void:
	if Time.get_ticks_msec() - int(_heard.get("t", 0)) < 450: return
	_heard.t = Time.get_ticks_msec(); var p: AudioStreamPlayer = _heard.get("p")
	if p == null: p = AudioStreamPlayer.new(); add_child(p); _heard.p = p
	p.stream = load("res://audio/%s.wav" % {all = "growl", lions = "growl", animals = "zebra", steps = "step2"}[k]); p.bus = "Animals" if k == "animals" else "Steps" if k == "steps" else "Lions"; p.volume_db = -6.0; p.play()
func _reset() -> void:
	if TABS[tab][0] == "Keys": Options.keys = {}; Options.bind(); Options.dirty = true
	else:
		for r in _rows(): if r[2] != "look": _set_to(r[0], Options.DEF[r[0]])
	if M.hud: M.hud.fresh()
	_fill(); _why.text = "This page is as it was when the game was new."

# ---------------------------------------------------------------- keys
func _keys() -> void:
	for i in Options.KEYS.size():
		var r: Array = Options.KEYS[i]; var col := 0 if i < 9 else 1 if i < 17 else 2; var n: int = i - [0, 9, 17][col]; var at := Vector2(48 + col * 300, 168 + n * 49)
		var l := Look.label(r[1], "bold", 20); l.position = at; _body.add_child(l); var b := Button.new(); b.text = Options.key(r[0]); b.position = at + Vector2(186, -4); b.size = Vector2(88, 36); b.clip_text = true; b.add_theme_font_override("font", Look.font("head")); b.add_theme_font_size_override("font_size", 18); b.set_meta("action", r[0]); _capped(b, false); _body.add_child(b)
		b.focus_entered.connect(func() -> void: if _wait == "": _tell("Press Return or click, then the new key."))
		b.mouse_entered.connect(func() -> void: if _wait == "": b.grab_focus())
		b.pressed.connect(func() -> void:
			if _wait != "": _capped(_cap, false); _cap.text = Options.key(_wait)
			_wait = r[0]; _cap = b; _capped(b, true); b.text = "?"; _tell("Press the new key for \"%s\". Esc leaves it as it is." % r[1]))
	_tell("Click a key to change it. The mouse, the arrow keys and a controller always work too.")
func _tell(t: String) -> void: _why.text = t
func _capped(b: Button, on: bool) -> void:
	for q in ["normal", "hover", "focus", "pressed"]:
		var s := StyleBoxFlat.new(); s.bg_color = Look.EARTH if on else Look.INK; s.set_corner_radius_all(5); s.set_content_margin_all(4); if q in ["hover", "focus"]: s.border_color = Look.OCHRE; s.set_border_width_all(3)
		b.add_theme_stylebox_override(q, s)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]: b.add_theme_color_override(c, Look.PAPER)
const FIXED := [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
## While a key is being chosen, every key press comes here first.
func take(e: InputEvent) -> bool:
	if _wait == "" or not (e is InputEventKey) or not e.pressed or e.echo: return _wait != "" and e is InputEventKey
	var a := _wait; var k: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
	if k == KEY_ESCAPE: _wait = ""; _capped(_cap, false); _cap.text = Options.key(a); _tell("Left as it was."); return true
	if k in FIXED: _tell("The arrow keys always walk. Choose another."); return true
	var other := Options.rebind(a, k); if M.hud: M.hud.fresh()
	_fill(); for b in _body.get_children(): if b.has_meta("action") and b.get_meta("action") == a: b.grab_focus()
	_tell("\"%s\" had that key and now has %s." % [other, Options.key(Options.KEYS.filter(func(r: Array) -> bool: return r[1] == other)[0][0])] if other != "" else "Changed to %s." % Options.key(a)); return true
