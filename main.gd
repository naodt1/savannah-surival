extends Node3D
var lion: Lion
var cam: LionCamera
var world: Savanna
var hud: Hud
var mate: Mate
var sister: Mate
var herds: Array[Herd] = []
var day: Daytime
var weather: Weather
var heshima: Heshima
var birds: Birds
var life: Life
var music: Music
var prides: Prides
var realm: Realm
var city: City
var village: Village
var voices: Voices
var family: Family
var wheel: Wheel
var camp: Camp
var drone: Drone
var visitors: Visitors
var crocs: Array[Crocodile] = []

func _enter_tree() -> void:
	var user := OS.get_cmdline_user_args(); if not user.is_empty(): Options.FILE = "user://test_settings.cfg"      # tests never touch the player's own settings
	Options.buses(); if not get_tree().node_added.is_connected(Options.sort_sound): get_tree().node_added.connect(Options.sort_sound)
	Options.read(); Options.levels(); if user.is_empty() and Options.v.full: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)      # before the intro begins
	fit(true)
	var pads := {sprint = JOY_BUTTON_RIGHT_SHOULDER, stalk = JOY_BUTTON_LEFT_SHOULDER, jump = JOY_BUTTON_A, roar = JOY_BUTTON_Y, jog = JOY_BUTTON_LEFT_STICK, rest = JOY_BUTTON_B, attack = JOY_BUTTON_X, ask = JOY_BUTTON_DPAD_UP, stay = JOY_BUTTON_DPAD_DOWN, lock = JOY_BUTTON_RIGHT_STICK, carry = JOY_BUTTON_DPAD_LEFT, family = JOY_BUTTON_DPAD_RIGHT}
	for a in pads:
		if InputMap.action_get_events(a).any(func(q: InputEvent) -> bool: return q is InputEventJoypadButton): continue
		var j := InputEventJoypadButton.new(); j.button_index = pads[a]; InputMap.action_add_event(a, j)
	if InputMap.action_get_events("attack").any(func(q: InputEvent) -> bool: return q is InputEventMouseButton): return
	var mb := InputEventMouseButton.new(); mb.button_index = MOUSE_BUTTON_LEFT; InputMap.action_add_event("attack", mb)
	var rb := InputEventMouseButton.new(); rb.button_index = MOUSE_BUTTON_RIGHT; InputMap.action_add_event("lock", rb)
	for d in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["forward", JOY_AXIS_LEFT_Y, -1.0], ["back", JOY_AXIS_LEFT_Y, 1.0]]:
		var m := InputEventJoypadMotion.new(); m.axis = d[1]; m.axis_value = d[2]; InputMap.action_add_event(d[0], m)

var screens: Screens
var testing := false
## Who lives where: kind, how many, home, how far they spread. Saves go by place in this list, so new herds only ever go at the end.
const ROSTER := [["wildebeest", 13, Vector2(-26, -66), 15.0], ["buffalo", 7, Vector2(78, -30), 9.0], ["zebra", 9, Vector2(-62, -6), 12.0], ["impala", 13, Vector2(4, 62), 12.0], ["warthog", 4, Vector2(-30, 44), 4.0], ["warthog", 3, Vector2(92, 34), 4.0], ["hyena", 5, Vector2(-96, -118), 7.0],
	["buffalo", 11, Vector2(70, -400), 12.0], ["wildebeest", 17, Vector2(270, -270), 18.0], ["zebra", 13, Vector2(350, -370), 14.0], ["impala", 15, Vector2(-330, -230), 13.0], ["warthog", 4, Vector2(-250, 190), 4.0],
	["wildebeest", 15, Vector2(260, 180), 16.0], ["zebra", 11, Vector2(400, 150), 13.0], ["impala", 14, Vector2(110, 330), 12.0], ["buffalo", 9, Vector2(-370, 120), 11.0], ["warthog", 5, Vector2(250, 370), 5.0],
	["hyena", 6, Vector2(430, -60), 8.0], ["zebra", 10, Vector2(-400, 400), 13.0], ["wildebeest", 14, Vector2(-130, 430), 16.0], ["impala", 12, Vector2(-180, -400), 12.0], ["hyena", 4, Vector2(-430, -380), 7.0], ["buffalo", 8, Vector2(470, 420), 11.0],
	["elephant", 7, Vector2(135, -135), 11.0], ["giraffe", 5, Vector2(110, 105), 13.0], ["rhino", 1, Vector2(-185, 85), 6.0], ["leopard", 1, Vector2(-105, 125), 5.0], ["cheetah", 2, Vector2(165, 25), 6.0],
	["elephant", 9, Vector2(-430, -30), 13.0], ["elephant", 6, Vector2(60, 480), 11.0], ["elephant", 1, Vector2(235, -20), 8.0], ["elephant", 1, Vector2(-190, -260), 8.0], ["giraffe", 6, Vector2(-290, -320), 14.0], ["giraffe", 4, Vector2(150, -270), 13.0], ["giraffe", 5, Vector2(400, 290), 13.0], ["giraffe", 4, Vector2(-310, 260), 13.0],
	["rhino", 2, Vector2(-570, -130), 7.0], ["rhino", 1, Vector2(180, -500), 6.0], ["rhino", 2, Vector2(560, 200), 7.0], ["leopard", 1, Vector2(255, 440), 5.0], ["leopard", 1, Vector2(-385, -215), 5.0], ["leopard", 1, Vector2(455, -125), 5.0], ["leopard", 1, Vector2(15, -260), 5.0],
	["cheetah", 3, Vector2(320, -300), 7.0], ["cheetah", 2, Vector2(-200, 340), 6.0], ["cheetah", 1, Vector2(560, -400), 5.0],
	["zebra", 12, Vector2(-190, -40), 14.0], ["wildebeest", 18, Vector2(185, -75), 18.0], ["impala", 14, Vector2(-150, 255), 13.0], ["zebra", 12, Vector2(20, 210), 13.0], ["warthog", 4, Vector2(-150, -190), 4.0], ["impala", 13, Vector2(210, 90), 12.0],
	["wildebeest", 20, Vector2(560, -230), 19.0], ["impala", 13, Vector2(550, 60), 12.0], ["buffalo", 13, Vector2(-560, 250), 13.0], ["zebra", 13, Vector2(170, -520), 14.0], ["wildebeest", 18, Vector2(-250, -470), 18.0], ["impala", 13, Vector2(-560, -300), 12.0], ["impala", 13, Vector2(340, 560), 12.0], ["warthog", 5, Vector2(-70, 570), 5.0], ["warthog", 4, Vector2(430, -500), 4.0], ["zebra", 11, Vector2(-560, 460), 13.0], ["hyena", 5, Vector2(190, 560), 7.0],
	# the north and the forest
	["wildebeest", 16, Vector2(-300, -820), 16.0], ["zebra", 12, Vector2(150, -900), 13.0], ["buffalo", 12, Vector2(-560, -930), 11.0], ["impala", 14, Vector2(-820, -420), 12.0], ["giraffe", 5, Vector2(-900, -300), 13.0], ["giraffe", 5, Vector2(320, -780), 13.0], ["rhino", 2, Vector2(-640, -520), 7.0], ["rhino", 2, Vector2(-1040, -520), 7.0], ["warthog", 4, Vector2(-480, -760), 4.0], ["impala", 13, Vector2(560, -640), 12.0], ["leopard", 1, Vector2(-960, -740), 5.0], ["leopard", 1, Vector2(-720, -640), 5.0], ["hyena", 5, Vector2(-120, -960), 7.0],
	# the eastern plain and the far west
	["zebra", 14, Vector2(770, -330), 15.0], ["wildebeest", 20, Vector2(920, -40), 19.0], ["cheetah", 3, Vector2(880, -170), 7.0], ["hyena", 5, Vector2(1060, 130), 7.0], ["impala", 13, Vector2(1100, 20), 12.0], ["wildebeest", 16, Vector2(720, 260), 16.0], ["zebra", 12, Vector2(830, 430), 13.0], ["giraffe", 5, Vector2(960, 330), 13.0], ["buffalo", 13, Vector2(540, 560), 12.0], ["impala", 13, Vector2(-790, 40), 12.0], ["zebra", 12, Vector2(-930, 200), 13.0], ["wildebeest", 15, Vector2(-1080, 60), 16.0], ["buffalo", 11, Vector2(-1060, 380), 11.0], ["impala", 13, Vector2(-820, 400), 12.0], ["warthog", 4, Vector2(-1010, -120), 4.0], ["leopard", 1, Vector2(420, 640), 5.0],
	# the open land south of the river
	["wildebeest", 24, Vector2(60, 980), 21.0], ["wildebeest", 22, Vector2(370, 1180), 20.0], ["wildebeest", 20, Vector2(690, 990), 19.0], ["zebra", 16, Vector2(-60, 1190), 16.0], ["zebra", 14, Vector2(470, 880), 15.0], ["zebra", 14, Vector2(760, 1240), 15.0], ["giraffe", 6, Vector2(250, 830), 14.0], ["giraffe", 5, Vector2(-930, 1130), 13.0], ["impala", 14, Vector2(-210, 850), 12.0], ["impala", 13, Vector2(1010, 910), 12.0], ["elephant", 8, Vector2(600, 1130), 13.0], ["elephant", 5, Vector2(-1090, 830), 11.0], ["cheetah", 2, Vector2(520, 1040), 6.0], ["hyena", 6, Vector2(140, 1260), 8.0], ["hyena", 5, Vector2(1120, 1230), 7.0], ["buffalo", 13, Vector2(1080, 960), 12.0], ["warthog", 5, Vector2(-330, 780), 5.0], ["warthog", 4, Vector2(850, 900), 4.0], ["leopard", 1, Vector2(960, 1150), 5.0]]
static var CLANS := {hyena = Clan, elephant = Giants, rhino = Giants, leopard = Cats, cheetah = Cats}
const CELLS := 128                 # the map remembers where he has walked, on a grid
var walked := PackedByteArray()
var map_changed := true
func _ready() -> void:
	var args0 := OS.get_cmdline_user_args(); testing = "--shots" in args0 or "--hunt" in args0 or "--perf" in args0; walked.resize(CELLS * CELLS)
	screens = Screens.new(); screens.M = self; add_child(screens)
	if "--intro" in args0: add_child(load(ProjectSettings.globalize_path("res://build_tools/intro_test.gd")).new())
	var intro: Intro = null
	if not testing and Intro.wanted(): intro = Intro.new(); add_child(intro); await intro.shown
	elif not testing: screens.loading(); await get_tree().process_frame; await get_tree().process_frame
	var t0 := Time.get_ticks_msec(); if not testing: get_tree().paused = true
	await _build(intro); if not testing: get_tree().paused = false
	print("world built in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0)) if "--play" in args0 else null; if "--play" in args0: var t: Node = load("res://build_tools/play_test.gd").new(); add_child(t)
	if intro == null: _stands(null, 1.0)
	Options.apply(self); screens.hook(); screens.quiet = intro != null
	if not testing or "title" in args0: screens.title()
	if intro: await get_tree().process_frame; await get_tree().process_frame; screens.quiet = false; intro.go()
## Marks the land around him as walked.
func _walk() -> void:
	var c := Vector2((lion.position.x / Savanna.SIZE + 0.5) * CELLS, (lion.position.z / Savanna.SIZE + 0.5) * CELLS)
	for j in range(maxi(int(c.y) - 6, 0), mini(int(c.y) + 7, CELLS)):
		for i in range(maxi(int(c.x) - 6, 0), mini(int(c.x) + 7, CELLS)):
			var v := int(255.0 * smoothstep(5.6, 3.2, Vector2(i + 0.5, j + 0.5).distance_to(c))); var k := j * CELLS + i
			if v > walked[k]: walked[k] = v; map_changed = true
func _physics_process(_dt: float) -> void: if lion and Engine.get_physics_frames() % 30 == 0: _walk()
## The work is done in small steps, so that the page in front of it keeps moving.
func _step(i: Intro, part: float) -> void:
	_stands(i, part); if not testing: await get_tree().process_frame      # the game is paused meanwhile; tests build it in one go
func _stands(i: Intro, part: float) -> void:
	_part = part
	if i: i.part = part
	elif is_instance_valid(screens.rings): screens.rings.part = part
var _part := 0.0
static var kept: Array[Resource] = []      # stays in memory, so that nothing has to be read from the disk while you play
## Everybody's body and voice, and every sound that is otherwise read the first time it is heard.
func _fetch(i: Intro) -> void:
	if not kept.is_empty(): return
	var l: Array[String] = []; for b: String in Tourist.WOMEN + Tourist.MEN + [Tourist.GUIDE]: l.append(Tourist.DIR + b + ".scn")
	for b in ["moves_f.res", "moves_m.res"]: l.append(Tourist.DIR + b)
	for d in ["res://audio/", "res://audio/people/", "res://audio/people/lines/"]:
		for f in ResourceLoader.list_directory(d): if f.get_extension() in ["wav", "ogg"] or f.get_extension() == "mp3" and d != "res://audio/": l.append(d + f)
	var t := Time.get_ticks_msec()
	for f in l:
		kept.append(load(f)); if Time.get_ticks_msec() - t > 12: await _step(i, minf(_part + 0.0005, 0.92)); t = Time.get_ticks_msec()
	Scars.wild(9.0, true)
func _build(i: Intro = null) -> void:
	_sky(); await _step(i, 0.06)
	world = Savanna.new(); world.gently = not testing; world.rest.connect(func() -> void: _stands(i, minf(_part + 0.03, 0.34))); add_child(world)
	while not world.built: await get_tree().process_frame
	if testing: print("LAND %d ms, %d trees, %d things" % [Time.get_ticks_msec(), world.trees.size(), world.obstacles.size()])
	await _step(i, 0.35)
	city = City.new(); city.world = world; city.day = day; city.fence = Savanna.FENCE; city.gates.assign(Savanna.GATES); city.rail = Savanna.RAIL; add_child(city); await city.build(); await _step(i, 0.38)
	lion = Lion.new(); lion.position = Vector3(0, world.height(0, 0) + 0.05, 0); add_child(lion)
	cam = LionCamera.new(); cam.lion = lion; cam.yaw = 0.6; add_child(cam); lion.cam = cam; city.lion = lion; world.lion = lion; Lion.grass = world.cover; await _step(i, 0.42)
	for h in ROSTER:
		var herd: Herd = CLANS[h[0]].new() if CLANS.has(h[0]) else Herd.new(); herd.kind = h[0]; herd.count = h[1]; herd.home = h[2]; herd.spread = h[3]; herd.world = world; herd.lion = lion; herds.append(herd)
		add_child(herd); await _step(i, 0.42 + 0.4 * herds.size() / float(ROSTER.size()))
	var cattle := Cattle.new(); cattle.kind = "cattle"; cattle.count = 16; cattle.home = Savanna.VILLAGE; cattle.spread = 9.0; cattle.world = world; cattle.lion = lion; cattle.day = day; herds.append(cattle); add_child(cattle)      # stays the last herd: saves count on the order
	var args := OS.get_cmdline_user_args()
	if not args.has("--shots") and (not args.has("--hunt") or args.has("mate")):
		var she := Lion.new(); she.position = Vector3(2.4, world.height(2.4, 1.8) + 0.05, 1.8); she.auto = {x = 0.0}; add_child(she); she.set_male(false); she.set_size(0.88); she.voice = 1.16; she.hunt.power = 0.55; she.sneak = 0.87
		mate = Mate.new(); mate.me = she; mate.boss = lion; mate.world = world; mate.herds = herds; add_child(mate)
		if not args.has("--hunt") or args.has("sister"):
			var two := Lion.new(); two.position = Vector3(-2.4, world.height(-2.4, 2.8) + 0.05, 2.8); two.auto = {x = 0.0}; add_child(two); two.set_male(false); two.voice = 1.2
			sister = Mate.new(); sister.second = true; sister.me = two; sister.boss = lion; sister.world = world; sister.herds = herds; sister.other = mate; mate.other = sister; add_child(sister)
	for h in herds: h.lions.append(lion); if mate: h.lions.append(mate.me); if sister: h.lions.append(sister.me)
	day.lion = lion; birds = Birds.new(); birds.world = world; birds.lions.append(lion); add_child(birds)
	for a in [[0, 0.4], [0, 2.5], [0, 4.3], [1, 0.9], [1, 2.2], [1, 3.6], [1, 5.2], [3, 1.0], [3, 3.9], [7, 0.8], [7, 2.3], [7, 4.0], [7, 5.4]]:
		var c := Crocodile.new(); c.world = world; c.pool = a[0]; c.spot = a[1]; c.lions.append(lion); if mate: c.lions.append(mate.me); if sister: c.lions.append(sister.me)
		add_child(c); crocs.append(c)
	life = Life.new(); life.lion = lion; life.mate = mate; life.sister = sister; life.day = day; life.world = world; life.herds = herds; add_child(life)
	prides = Prides.new(); prides.lion = lion; prides.mate = mate; prides.sister = sister; prides.life = life; prides.day = day; prides.world = world; prides.herds = herds; prides.crocs = crocs; life.prides = prides; if mate: mate.prides = prides; if sister: sister.prides = prides
	if not args.has("--shots") and (not args.has("--hunt") or args.has("rivals")): add_child(prides); realm = Realm.new(); realm.prides = prides; realm.life = life; realm.lion = lion; realm.world = world; realm.herds = herds; realm.day = day; prides.realm = realm; life.realm = realm; add_child(realm)
	family = Family.new(); family.lion = lion; family.mate = mate; family.sister = sister; family.life = life; family.herds = herds; family.realm = realm; if prides.is_inside_tree(): family.prides = prides
	add_child(family)
	if testing: print("ANIMALS %d ms, %d of them" % [Time.get_ticks_msec(), herds.reduce(func(n: int, h: Herd) -> int: return n + h.members.size(), 0)])
	await _step(i, 0.88); village = Village.new(); village.world = world; village.lion = lion; village.lions = cattle.lions; village.day = day; village.centre = Savanna.VILLAGE; village.graze = Savanna.GRAZE; add_child(village); village.herd = cattle; await village.build(); life.skipped.connect(func(_m: int, _c: Array[String]) -> void: village.forget())
	visitors = Visitors.new(); visitors.world = world; visitors.lion = lion; visitors.lions = cattle.lions; visitors.herds = herds; visitors.day = day; visitors.tracks = Savanna.tracks(); visitors.lookouts.assign(Savanna.LOOKOUTS); add_child(visitors); await visitors.build()
	camp = Camp.new(); camp.world = world; camp.city = city; camp.V = visitors; camp.day = day; camp.lion = lion; camp.life = life; add_child(camp); await camp.build(); lion.swiped.connect(camp.struck); life.skipped.connect(func(_m: int, _c: Array[String]) -> void: camp.forget())
	voices = Voices.new(); voices.village = village; voices.camp = camp; voices.visitors = visitors; voices.lion = lion; voices.day = day; voices.life = life; voices.realm = realm if prides.is_inside_tree() else null; add_child(voices)
	await _step(i, 0.9); await _fetch(i); await _step(i, 0.92); hud = Hud.new(); hud.day = day; hud.mate = mate; hud.sister = sister; hud.lion = lion; hud.life = life; hud.world = world; hud.prides = prides if prides.is_inside_tree() else null; hud.realm = realm; village.note.connect(hud.say); camp.note.connect(hud.say); hud.camp = camp; voices.said.connect(hud.speech); hud.known = {"Simba Kopje": true, "The Last Pool": true}; add_child(hud)
	family.note.connect(hud.say); wheel = Wheel.new(); wheel.M = self; wheel.family = family; wheel.lion = lion; add_child(wheel)
	add_child(preload("res://world/dust.gd").new())
	weather = Weather.new(); weather.M = self; weather.day = day; add_child(weather); day.weather = weather; weather.season.connect(hud.announce); weather.note.connect(hud.say)
	heshima = Heshima.new(); heshima.M = self; life.heshima = heshima; add_child(heshima); hud.honour(heshima)
	add_child(Ambience.new()); music = Music.new(); music.M = self; add_child(music)
	var veil := CanvasLayer.new(); veil.layer = 0; var vr := ColorRect.new(); vr.set_anchors_preset(Control.PRESET_FULL_RECT); vr.mouse_filter = Control.MOUSE_FILTER_IGNORE; var vm := ShaderMaterial.new(); vm.shader = load("res://ui/night.gdshader"); vr.material = vm; veil.add_child(vr); add_child(veil); day.veil = vm; day.apply()
	Clan.life = life; Clan.lull = 240.0; camp.saved.connect(heshima.rescued); village.saved.connect(heshima.rescued)
	for h in herds: if h is Clan: h.arrived.connect(func() -> void: hud.say("Hyenas are after the kill. Roar or rush them")); h.after.connect(func(l: Lion) -> void: hud.say("Hyenas are after %s!" % l.mind.called)); h.mobbed.connect(_mobbed.bind(h))
	for h in herds:
		if h is Giants: h.warned.connect(func(k: String) -> void: hud.say("%s warns you. Back away" % ("The elephant" if k == "elephant" else "The rhino")))
		elif h is Cats: h.killed.connect(func(k: String, of: Prey) -> void: if of.position.distance_to(lion.position) < 130.0: hud.say(("A %s has killed %s. You could take it" % [k, "a " + of.kind]).replace(" a impala", " an impala")))
	for c in crocs: c.bit.connect(func(who: Lion) -> void: hud.say("Crocodile!" if who == lion else "A crocodile snapped at %s" % who.get_meta("called", life.her_name)))
	var tests := OS.get_cmdline_user_args(); day.frozen = testing
	if day.frozen: AudioServer.set_bus_mute(0, true)      # test runs are silent
	if tests.has("--shots"): add_child(load(ProjectSettings.globalize_path("res://build_tools/shots.gd")).new())
	elif tests.has("--hunt"): add_child(load(ProjectSettings.globalize_path("res://build_tools/%s.gd" % ("park_test" if tests.has("park") else "people_test" if tests.has("people") else "goal_test" if tests.has("goal") else "hunt_test"))).new())
	elif tests.has("--perf"): add_child(load(ProjectSettings.globalize_path("res://build_tools/perf.gd")).new())

## Hyenas ring him, bite, or leave.
var _bitten := false
func _mobbed(stage: int, c: Clan) -> void:
	match stage:
		0: _bitten = false; hud.say("%d hyenas are closing in on you. Face them, strike, or roar" % c.alive())
		1: _bitten = true; hud.say("They bite from behind. Keep turning" + (", or call your pride (Q)" if (mate and not mate.gone) or (realm and not realm.allies.is_empty()) else ""))
		2: hud.say("The hyenas give up"); heshima.stood(_bitten); if _bitten: life.tell("Stood alone against a clan of hyenas.")

func _sky() -> void:
	var sun := DirectionalLight3D.new(); sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 48.0; sun.directional_shadow_split_1 = 0.16; sun.directional_shadow_fade_start = 0.75; sun.light_angular_distance = 0.6; sun.shadow_bias = 0.06; sun.shadow_normal_bias = 2.6; add_child(sun)
	var e := Environment.new(); var s := Sky.new(); var p := ShaderMaterial.new(); p.shader = load("res://world/sky.gdshader")
	s.sky_material = p; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL; s.radiance_size = Sky.RADIANCE_SIZE_64; e.background_mode = Environment.BG_SKY; e.sky = s; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR      # Daytime sets it: lighting from the sky itself costs far too much every frame
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.15; e.ssao_enabled = true; e.ssao_radius = 0.5; e.ssao_intensity = 1.6; e.glow_enabled = true; e.glow_intensity = 0.35; e.glow_bloom = 0.03
	e.fog_enabled = true; e.fog_density = 0.0016; e.fog_sky_affect = 0.0; e.fog_sun_scatter = 0.15; e.fog_aerial_perspective = 0.35
	e.adjustment_enabled = true; e.adjustment_saturation = 1.22; e.adjustment_contrast = 1.09
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	day = Daytime.new(); day.sun = sun; day.env = e; day.sky = p; add_child(day); day.apply()

## Keeps play smooth: when frames take too long, the 3D picture is drawn slightly smaller and sharpened up again.
var _res := 1.0; var _top := 1.0; var _avg := 0.016; var _wait := 3.0; var _tall := 0; var _fell := false
## The land has a resolution of its own; the writing is always as sharp as the screen. A big screen starts low and works its way up.
func fit(again := false) -> void:
	var h := DisplayServer.window_get_size().y; if h <= 0 or h == _tall and not again or testing and Options.v.res == 0: return
	_tall = h; _wait = 3.0; _avg = 0.016; _fell = false; _top = minf(1.0, (1100.0 if Options.v.res == 0 else float(Options.LINES[Options.v.res])) / h); _scale(_top)
func _process(dt: float) -> void:
	if testing or day == null: return
	fit(); if Options.v.res > 0: return
	var goal := 1.0 / 30.0 if Options.v.fps == 0 else 1.0 / 60.0; var least := clampf(900.0 / _tall, 0.2, 0.6)      # a very large screen may go lower
	_avg = lerpf(_avg, minf(dt, 0.1), 0.05); _wait -= dt
	if _wait > 0.0: return
	var to := _res
	if _avg > goal * 1.17 and _res > least: to = maxf(_res - (0.12 if _avg > goal * 1.68 else 0.06), least); _top = to + 0.03; _wait = 1.0; _fell = true
	elif _avg < goal * 1.032 and _res < _top: to = minf(_res + 0.03, _top); _wait = 4.0
	elif _avg < goal * 1.032 and _top < 1.0: _top = minf(_top + (0.03 if _fell else 0.08), 1.0); _wait = 20.0 if _fell else 5.0
	_scale(to)
func _scale(to: float) -> void:
	if to != _res: _res = to; var v := get_viewport(); v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if to > 0.99 else _sharpener(); v.scaling_3d_scale = to
## On a Mac the graphics chip has its own way to sharpen a smaller picture, four times as quick as the common one on a very large screen.
func _sharpener() -> Viewport.Scaling3DMode:
	var d := RenderingServer.get_rendering_device(); return Viewport.SCALING_3D_MODE_METALFX_SPATIAL if d and d.has_feature(RenderingDevice.SUPPORTS_METALFX_SPATIAL) else Viewport.SCALING_3D_MODE_FSR
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT or w == NOTIFICATION_APPLICATION_FOCUS_IN: Options.away = w == NOTIFICATION_APPLICATION_FOCUS_OUT; if day: Options.apply(self, "quiet")

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("drone") and life and screens and screens.page == "": _fly(); return
	if e.is_action_pressed("steer") and drone and screens.page == "": drone.swap(); return
	if e.is_action_pressed("sight") and life and not life.over: day.night_eyes = not day.night_eyes and Savanna.daylight < 0.6; if not day.night_eyes and Savanna.daylight >= 0.6: hud.say("Night eyes are for the dark")
	if life == null or lion.held or life.over: return
	if e.is_action_pressed("later"): screens.later()
	elif e.is_action_pressed("ask") and screens.page == "": wheel.open()
	elif e.is_action_pressed("family"): family.tell("follow")
	elif e.is_action_pressed("stay"): family.turn()
	elif e.is_action_pressed("cubs"): family.tell("cubs")
	elif e.is_action_pressed("mark"): prides.mark_here()
	elif e.is_action_pressed("court"): life.court()
## The drone goes up, or comes back.
func _fly() -> void:
	if drone:
		if drone._t > 0.5: screens._through(func() -> void: if drone: drone.land())
		return
	var no := Drone.why_not(self)
	if life == null or life.over or lion.held: hud.say(no); return
	drone = Drone.new(); drone.steer = no != ""      # he cannot lie down just now: he goes on, seen from above
	drone.M = self; add_child(drone)
