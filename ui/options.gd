class_name Options
## The player's own settings: kept in a file of their own, apart from any one life, and put to work at once.
static var FILE := "user://settings.cfg"
const DEF := {
	all = 1.0, sounds = 1.0, nature = 1.0, lions = 1.0, animals = 1.0, steps = 1.0, quiet = false, music = 0.7, music_on = true, sound_on = true,
	full = false, res = 0, shadows = 2, grass = 1, edges = 1, corners = true, fps = 1, bright = 1.0,
	mouse = 1.0, stick = 1.0, flip = false, run_once = false, stalk_once = false, follow = true,
	size = 1, colours = 0, subs = true, compass = true, mini = true, paws = true, names = true, motion = true, prompts = true, shake = true, wide = 58.0, rate = false,
	natural = false, cars = 1, tips = true, need = 1, wounds = 1, day = 1, save = 1, updates = true}
## [action, name, its keys: the first can be changed, the others stay as spares]
const KEYS := [["forward", "Walk forward", [KEY_W, KEY_UP]], ["back", "Walk back", [KEY_S, KEY_DOWN]], ["left", "Walk left", [KEY_A, KEY_LEFT]], ["right", "Walk right", [KEY_D, KEY_RIGHT]], ["sprint", "Run", [KEY_SHIFT]], ["jog", "Trot", [KEY_F]], ["stalk", "Stalk low", [KEY_CTRL, KEY_C]], ["jump", "Leap", [KEY_SPACE]], ["rest", "Sit, lie down", [KEY_X]],
	["lock", "Choose an animal", [KEY_TAB]], ["attack", "Attack, eat, drink", [KEY_E]], ["carry", "Carry a kill", [KEY_G]], ["roar", "Roar", [KEY_R]], ["ask", "Family commands", [KEY_Q]], ["stay", "Quick: wait, follow", [KEY_T]], ["family", "Quick: follow me", [KEY_Z]], ["cubs", "Quick: cubs hide", [KEY_K]],
	["court", "Stay together", [KEY_B]], ["mark", "Mark the border", [KEY_L]], ["sight", "Night eyes", [KEY_V]], ["later", "Skip to next season", [KEY_N]], ["map", "Map", [KEY_M]], ["journal", "Journal", [KEY_J]], ["honours", "Heshima and badges", [KEY_U]], ["help", "Help", [KEY_H]], ["quicksave", "Save now", [KEY_F5]], ["drone", "Fly the drone", [KEY_P]], ["steer", "Lead from the drone", [KEY_O]]]
## No longer in the menu: these always keep the value above, whatever an older settings file says.
const GONE := ["nature", "lions", "animals", "steps", "music_on", "sound_on", "follow", "compass", "paws", "names", "motion", "wounds", "cars", "natural", "save"]
## Two that are set together: the first is in the menu, the second follows it.
const WITH := {run_once = "stalk_once", prompts = "tips"}
## How many lines the land is drawn with. 0: the game finds out by itself. The last one: as many as the screen has.
const LINES := [0, 720, 900, 1080, 1440, 2160, 100000]
const LOOKS := [{shadows = 1, grass = 0, edges = 0, corners = false}, {shadows = 2, grass = 1, edges = 1, corners = true}, {shadows = 3, grass = 2, edges = 2, corners = true}]
const BUSES := {nature = "Nature", lions = "Lions", animals = "Animals", steps = "Steps"}
static var v := DEF.duplicate()
static var keys := {}             # only those that were changed: action -> physical key
static var away := false          # another window is in front
static var dirty := false

static func read() -> void:
	v = DEF.duplicate(); keys = {}; var f := ConfigFile.new()
	if f.load(FILE) == OK:
		for k in DEF:
			if k in GONE: continue
			var x: Variant = f.get_value("settings", k, DEF[k])
			if typeof(x) == typeof(DEF[k]): v[k] = x
		_clamp(); for k in WITH: v[WITH[k]] = v[k]
		if f.get_value("settings", "music_on", true) == false: v.music = 0.0      # from the time when each had a switch of its own
		if f.get_value("settings", "sound_on", true) == false: v.sounds = 0.0
		if look() < 0: v.merge(LOOKS[1], true)
		for a in KEYS: var n: Variant = f.get_value("keys", a[0], 0); if n is int and n > 0: keys[a[0]] = n
	bind()
const LIMITS := {all = [0.0, 1.0], sounds = [0.0, 1.0], nature = [0.0, 1.0], lions = [0.0, 1.0], animals = [0.0, 1.0], steps = [0.0, 1.0], music = [0.0, 1.0], bright = [0.7, 1.4], mouse = [0.2, 3.0], stick = [0.2, 3.0], wide = [48.0, 75.0], cars = [0, 2], res = [0, 6], shadows = [0, 3], grass = [0, 2], edges = [0, 2], fps = [0, 1], size = [0, 3], colours = [0, 1], need = [0, 2], wounds = [0, 2], day = [0, 3], save = [0, 3]}
static func _clamp() -> void: for k in LIMITS: v[k] = clamp(v[k], LIMITS[k][0], LIMITS[k][1])
static func write() -> void:
	dirty = false; var f := ConfigFile.new()
	for k in DEF: if not k in GONE: f.set_value("settings", k, v[k])
	for a in keys: f.set_value("keys", a, keys[a])
	if f.save(FILE) != OK: push_warning("Settings could not be saved")

# ---------------------------------------------------------------- what the numbers mean
static func hunger() -> float: return [0.6, 1.0, 1.5][v.need]
static func harm() -> float: return [0.5, 1.0, 1.5][v.wounds]
static func day_minutes() -> float: return [10.0, 18.0, 30.0, 45.0][v.day]
static func save_every() -> float: return [120.0, 240.0, 600.0, INF][v.save]
static func hud_scale() -> float: return [0.85, 1.0, 1.2, 1.4][v.size]
static func grass(d: float) -> float: return ([0.55, 0.3, 0.16] if v.grass == 0 else [1.0, 0.62, 0.36] if v.grass == 1 else [1.0, 0.85, 0.55])[0 if d < 2.3 else 1 if d < 3.6 else 2]
## Which of the three looks this is, or -1 when mixed by hand.
static func look() -> int:
	for i in LOOKS.size(): if LOOKS[i].keys().all(func(k: String) -> bool: return v[k] == LOOKS[i][k]): return i
	return -1

# ---------------------------------------------------------------- sound
## Music and sounds each have a channel of their own; the four kinds of sound run through "Sounds".
static func buses() -> void:
	if AudioServer.get_bus_effect_count(0) == 0: var top := AudioEffectHardLimiter.new(); top.ceiling_db = -0.5; AudioServer.add_bus_effect(0, top)      # a roar over drums must not crackle
	for nm: String in ["Music", "Sounds"] + BUSES.values():
		if AudioServer.get_bus_index(nm) >= 0: continue
		AudioServer.add_bus(); var i := AudioServer.bus_count - 1; AudioServer.set_bus_name(i, nm); AudioServer.set_bus_send(i, "Sounds" if nm in BUSES.values() else "Master")
static func levels() -> void:
	AudioServer.set_bus_volume_linear(0, 0.0 if v.quiet and away else v.all * v.all)
	for k in BUSES: AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(BUSES[k]), v[k] * v[k])
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Sounds"), v.sounds * v.sounds); var mu := AudioServer.get_bus_index("Music"); AudioServer.set_bus_volume_linear(mu, v.music * v.music); AudioServer.set_bus_mute(mu, not v.music_on); AudioServer.set_bus_mute(AudioServer.get_bus_index("Sounds"), not v.sound_on)
## Every sound finds its own channel when it is added to the world.
static func sort_sound(n: Node) -> void:
	if not (n is AudioStreamPlayer3D or n is AudioStreamPlayer) or n.get_parent() is Music: return
	var f: String = n.stream.resource_path.get_file() if n.stream else ""; var p := n.get_parent()
	n.bus = "Steps" if f.begins_with("step") or f.begins_with("drag") else "Nature" if p is Ambience or p is Weather else "Lions" if p is Lion or p is Prides else "Animals"

# ---------------------------------------------------------------- putting them to work
static func whole() -> bool: return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
static func apply(M: Node, only := "") -> void:
	var on := func(ks: Array) -> bool: return only == "" or only in ks
	levels()
	Engine.max_fps = 30 if v.fps == 0 else 0
	if on.call(["full"]) and not M.testing and (only != "" or v.full) and v.full != whole(): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v.full else DisplayServer.WINDOW_MODE_WINDOWED)
	if on.call(["edges"]): var w := M.get_viewport(); w.screen_space_aa = [Viewport.SCREEN_SPACE_AA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_SMAA][v.edges]      # multisampling halves the frame rate in all this grass
	if on.call(["res", "full"]): M.fit(true)
	if M.day == null: return
	var e: Environment = M.day.env; e.ssao_enabled = v.corners; e.adjustment_brightness = v.bright; var s: DirectionalLight3D = M.day.sun
	if on.call(["shadows"]):
		s.shadow_enabled = v.shadows > 0; RenderingServer.directional_shadow_atlas_set_size([1024, 1024, 2048, 4096][v.shadows], true); s.directional_shadow_max_distance = [30.0, 30.0, 48.0, 75.0][v.shadows]
		s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if v.shadows == 3 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; s.directional_shadow_split_1 = 0.08 if v.shadows == 3 else 0.16
	if on.call(["grass"]) and M.world: for k in M.world._cells: M.world._thin(k)
	if on.call(["wide"]) and M.cam and not M.cam.locked: M.cam.fov = v.wide

# ---------------------------------------------------------------- keys
static func _row(a: String) -> Array:
	for r in KEYS: if r[0] == a: return r
	return []
static func code(a: String) -> int: return keys.get(a, _row(a)[2][0])
static func bind() -> void:
	var used := {}; for r in KEYS: used[code(r[0])] = true
	for r in KEYS:
		if not InputMap.has_action(r[0]): InputMap.add_action(r[0])
		for e in InputMap.action_get_events(r[0]): if e is InputEventKey: InputMap.action_erase_event(r[0], e)
		var all := [code(r[0])]; for k in (r[2] as Array).slice(1): if not used.has(k): all.append(k)
		for k in all: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(r[0], e)
## Gives an action a new key. If another action had it, the two change places: returns that one's name.
static func rebind(a: String, k: int) -> String:
	var old := code(a); var other := ""; if k == old: return ""
	for r in KEYS: if r[0] != a and code(r[0]) == k: keys[r[0]] = old; other = r[1]
	keys[a] = k
	for r in KEYS: if keys.get(r[0], 0) == r[2][0]: keys.erase(r[0])
	bind(); dirty = true; return other
static func key(a: String) -> String:
	var k := code(a); if DisplayServer.get_name() != "headless": var l := DisplayServer.keyboard_get_label_from_physical(k); if l != 0: k = l
	return {KEY_META: "Cmd", KEY_ALT: "Option", KEY_ENTER: "Return", KEY_QUOTELEFT: "`", KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/", KEY_SEMICOLON: ";", KEY_APOSTROPHE: "'", KEY_MINUS: "-", KEY_EQUAL: "=", KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]", KEY_BACKSLASH: "\\"}.get(k, OS.get_keycode_string(k))
## Texts are written with the keys the game comes with; this puts in the player's own.
static var _find: RegEx; static var _names := {}
static func words(t: String) -> String:
	if keys.is_empty(): return t
	if _find == null:
		_find = RegEx.create_from_string("\\(([A-Z])\\)|press ([A-Z])\\b")
		for r in KEYS: _names[OS.get_keycode_string(r[2][0])] = r[0]
	var out := ""; var at := 0
	for m in _find.search_all(t):
		var i := 1 if m.get_start(1) >= 0 else 2; out += t.substr(at, m.get_start(i) - at) + key(_names[m.get_string(i)]); at = m.get_end(i)
	return out + t.substr(at)
